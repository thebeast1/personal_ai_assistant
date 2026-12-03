import 'package:flutter_edge_ai/engine.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/tools/tool_registry.dart';
import '../../../../core/utils/app_constants.dart';
import '../../domain/entities/chat_event.dart';
import 'tool_loop.dart';

abstract class ChatDataSource {
  Future<void> init({required void Function(int percent) onProgress});

  Stream<ChatEvent> send({required Message message});

  Future<void> reset();

  /// Reopens the chat with thinking on or off, replaying the conversation
  /// into it: `enableThinking` can only be set when a chat opens.
  Future<void> setThinking({required bool enabled});
}

/// The only class that talks to flutter_edge_ai's engine. A singleton: it
/// holds the loaded model and the open chat.
@LazySingleton(as: ChatDataSource)
class ChatDataSourceImpl implements ChatDataSource {
  ChatDataSourceImpl({required this.toolRegistry});

  final ToolRegistry toolRegistry;

  /// Safety cap on model ↔ tool round-trips for one reply.
  static const _kMaxToolTurns = 4;

  /// Reply length cap. Reasoning counts toward it, so thinking mode gets
  /// more room or a long thought would leave no tokens for the answer.
  static const _kMaxOutputTokens = 1024;
  static const _kMaxOutputTokensThinking = 2048;

  late InferenceModel _model;
  late InferenceChat _chat;
  bool _thinkingEnabled = false;

  @override
  Future<void> init({required void Function(int percent) onProgress}) async {
    await FlutterEdgeAi.installModel(
          modelType: ModelType.gemma4,
          fileType: ModelFileType.litertlm,
        )
        .fromNetwork(AppConstants.gemmaURL, foreground: true)
        .withProgress(onProgress)
        .install();

    _model = await FlutterEdgeAi.getActiveModel(
      supportImage: true,
      supportAudio: true,
      maxTokens: 4096, // context window: prompt + history + reply
    );
    _chat = await _openChat();
  }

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
    return _model.openChat(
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
      systemInstruction: AppConstants.systemInstruction,
      tools: tools,
      supportsFunctionCalls: tools.isNotEmpty,
    );
  }
}
