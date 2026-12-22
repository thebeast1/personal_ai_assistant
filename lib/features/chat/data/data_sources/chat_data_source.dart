import 'package:flutter_edge_ai/engine.dart';

import '../../../../core/tools/tool_registry.dart';
import '../../../../core/utils/app_constants.dart';
import '../../../model_choice/data/active_model.dart';
import '../../../model_choice/domain/enums/answer_source.dart';
import '../../domain/entities/chat_event.dart';
import 'tool_loop.dart';

abstract class ChatDataSource {
  /// Opens a new chat on [source]'s model. Called again to switch models; a
  /// start still running is stopped first.
  Future<void> init({
    required AnswerSource source,
    required void Function(int percent) onProgress,
  });

  Stream<ChatEvent> send({required Message message});

  Future<void> reset();

  /// Reopens the chat with thinking on or off, replaying the conversation
  /// into it: `enableThinking` can only be set when a chat opens.
  Future<void> setThinking({required bool enabled});
}

/// Runs one start at a time. A new one cancels all those before it, running
/// or still waiting, and starts when they have ended, so two models never open
/// together.
class StartQueue {
  Future<void> _last = Future.value();
  CancelToken? _token;

  Future<void> run(Future<void> Function(CancelToken cancelToken) start) {
    _token?.cancel('Another start replaced it');
    final token = _token = CancelToken();
    final run = _last.then((_) {
      token.throwIfCancelled();
      return start(token);
    });
    _last = run.then((_) {}, onError: (_) {});
    return run;
  }
}

/// The plain chat: Gemma calls the app's tools directly. A singleton (see
/// `ChatInjection`): it holds the loaded model and the open chat.
class ChatDataSourceImpl implements ChatDataSource {
  ChatDataSourceImpl({required this.toolRegistry, required this.activeModel});

  final ToolRegistry toolRegistry;
  final ActiveModel activeModel;

  /// Safety cap on model ↔ tool round-trips for one reply.
  static const _kMaxToolTurns = 4;

  /// Reply length cap. Reasoning counts toward it, so thinking mode gets
  /// more room or a long thought would leave no tokens for the answer.
  static const _kMaxOutputTokens = 1024;
  static const _kMaxOutputTokensThinking = 2048;

  final _starts = StartQueue();
  InferenceChat? _open;
  InferenceChat get _chat =>
      _open ?? (throw StateError('The chat is not open.'));
  set _chat(InferenceChat value) => _open = value;
  bool _thinkingEnabled = false;

  @override
  Future<void> init({
    required AnswerSource source,
    required void Function(int percent) onProgress,
  }) => _starts.run((cancelToken) async {
    await _open?.close();
    _open = null;
    _thinkingEnabled = false;
    await activeModel.open(
      source,
      onProgress: onProgress,
      cancelToken: cancelToken,
    );
    _chat = await _openChat();
  });

  @override
  Stream<ChatEvent> send({required Message message}) async* {
    await _chat.addQuery(message);
    yield* runToolLoop(
      generate: (onToolCall) => _chat.generateChatResponseWithTools(
        onToolCall: onToolCall,
        maxToolTurns: _kMaxToolTurns,
      ),
      registry: toolRegistry,
    );
  }

  @override
  Future<void> reset() async {
    await _chat.close();
    _chat = await _openChat();
  }

  @override
  Future<void> setThinking({required bool enabled}) async {
    if (enabled == _thinkingEnabled) return;
    final history = _chat.fullHistory;
    // Closed before the new chat opens, so a phone never holds two sessions.
    await _chat.close();
    try {
      _chat = await _reopen(thinking: enabled, history: history);
    } catch (_) {
      // Put the old setting back so the chat keeps working, then report.
      _chat = await _reopen(thinking: !enabled, history: history);
      rethrow;
    }
  }

  Future<InferenceChat> _reopen({
    required bool thinking,
    required List<Message> history,
  }) async {
    _thinkingEnabled = thinking;
    final chat = await _openChat();
    if (history.isNotEmpty) await chat.clearHistory(replayHistory: history);
    return chat;
  }

  /// TODO:: switch between built in models and gemma model in on chat.
  /// TODO:: add swtich in the app to enable using tools or not.
  Future<InferenceChat> _openChat() {
    final tools = toolRegistry.definitions;
    return activeModel.model.openChat(
      supportImage: true,
      supportAudio: true,
      temperature: 1.0,
      topK: 64,
      topP: 0.95,
      maxOutputTokens: _thinkingEnabled
          ? _kMaxOutputTokensThinking
          : _kMaxOutputTokens,
      enableThinking: _thinkingEnabled,
      modelType: ModelType.gemma4,
      systemInstruction: activeModel.isCloud
          ? AppConstants.forCloud(AppConstants.systemInstruction)
          : AppConstants.systemInstruction,
      tools: tools,
      supportsFunctionCalls: tools.isNotEmpty,
    );
  }
}
