import 'dart:async';

import 'package:firebase_ai/firebase_ai.dart' as fb;
import 'package:flutter_edge_ai/engine.dart';

import 'cloud_converters.dart';
import 'cloud_errors.dart';

/// Sends a whole conversation to Gemini and streams the answer.
typedef GeminiStream = Stream<fb.GenerateContentResponse> Function(
  List<fb.Content> conversation,
);

/// One conversation with Gemini, behind flutter_edge_ai's session interface.
///
/// It keeps its own history of Gemini's contents, exactly as received: the
/// thought signatures in them must be sent back while tools are running.
final class CloudSession extends InferenceModelSession
    with RawSdkResponseSession {
  CloudSession(
    this._gemini, {
    this.onClosed,
    this.replyTimeout = const Duration(seconds: 30),
  });

  final GeminiStream _gemini;
  final void Function(CloudSession)? onClosed;

  /// The longest wait for the reply to start, or for its next part. An
  /// overloaded Gemini can otherwise stay silent for minutes.
  final Duration replyTimeout;

  final _history = <fb.Content>[];

  /// Where the latest question sits in [_history]. Its tool calls and their
  /// results follow it.
  int _exchangeStart = 0;

  /// What was added since the last reply: the next user turn.
  final _pending = <fb.Part>[];

  StreamSubscription<fb.GenerateContentResponse>? _generation;
  StreamController<String>? _output;
  void Function()? _finish;

  @override
  String? lastRawResponse;

  @override
  Future<void> addQueryChunk(Message message) async {
    // Only a replayed history (a chat that outgrew its window) carries these.
    if (!message.isUser) {
      _flushPending();
      final parts = message.type == MessageType.toolCall
          ? [
              for (final call in toolCallsOf(message))
                fb.FunctionCall(call.name, call.args, id: call.id),
            ]
          : toParts(message);
      if (parts.isNotEmpty) _history.add(fb.Content.model(parts));
      return;
    }
    _pending.addAll(toParts(message));
  }

  /// Moves what was added into the history as one user turn.
  void _flushPending() {
    if (_pending.isEmpty) return;
    final answersTools = _pending.any((p) => p is fb.FunctionResponse);
    if (!answersTools) {
      // Gemini refuses a tool call that never got its result (a reply stopped
      // while a tool ran), so that whole exchange is dropped.
      final unanswered =
          _history.lastOrNull?.parts.any((p) => p is fb.FunctionCall) ?? false;
      if (unanswered) _history.length = _exchangeStart;
      _exchangeStart = _history.length;
    }
    _history.add(fb.Content.multi(_pending));
    _pending.clear();
  }

  @override
  Stream<String> getResponseAsync() {
    final output = StreamController<String>();
    final text = StringBuffer();
    final parts = <fb.Part>[];
    var ended = false;
    lastRawResponse = null;

    /// Ends the turn once. One that failed, or gave nothing, is taken back
    /// with its question and any tool calls it made.
    void end({Object? error}) {
      if (ended) return;
      ended = true;
      final empty = text.isEmpty && !parts.any((p) => p is fb.FunctionCall);
      if (error != null || empty) {
        _history.length = _exchangeStart;
      } else {
        _history.add(fb.Content.model(parts));
        lastRawResponse = toRawResponse(
          text.toString(),
          parts.whereType<fb.FunctionCall>(),
        );
      }
      if (error != null) output.addError(toCloudException(error));
      unawaited(output.close());
      _generation = null;
      _output = null;
      _finish = null;
    }

    output.onListen = () {
      _flushPending();
      _finish = end;
      _generation = _gemini(List.of(_history))
          .timeout(replyTimeout)
          .listen(
            (response) {
              final content = response.candidates.firstOrNull?.content;
              if (content != null) parts.addAll(content.parts);
              try {
                final chunk = response.text;
                if (chunk == null || chunk.isEmpty) return;
                text.write(chunk);
                output.add(chunk);
              } on fb.FirebaseAIException catch (e) {
                // The reply was blocked.
                unawaited(_generation?.cancel());
                end(error: e);
              }
            },
            onError: (Object e) {
              unawaited(_generation?.cancel());
              end(error: e);
            },
            onDone: end,
          );
    };
    output.onCancel = stopGeneration;
    _output = output;
    return output.stream;
  }

  @override
  Future<String> getResponse() => getResponseAsync().join();

  @override
  Future<void> stopGeneration() async {
    final generation = _generation;
    final finish = _finish;
    await generation?.cancel();
    finish?.call();
  }

  /// A rough guess (about 4 characters a token): it only decides when a chat
  /// is long enough to trim, and Gemini's window is far bigger than ours.
  @override
  Future<int> sizeInTokens(String text) async => (text.length / 4).ceil();

  @override
  SessionMetrics getSessionMetrics() => SessionMetrics();

  @override
  Future<void> closeSession() async {
    await stopGeneration();
    unawaited(_output?.close());
    onClosed?.call(this);
  }
}
