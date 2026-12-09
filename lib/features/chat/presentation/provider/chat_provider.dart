import 'dart:async';
import 'dart:developer';

import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_ai_assistant/core/services/injection.dart';
import 'package:personal_ai_assistant/core/tools/tool_result.dart';
import 'package:personal_ai_assistant/core/use_cases/use_cases.dart';
import 'package:personal_ai_assistant/features/chat/domain/entities/chat_entry.dart';
import 'package:personal_ai_assistant/features/chat/domain/entities/chat_event.dart';
import 'package:personal_ai_assistant/features/chat/domain/params/init_chat_params.dart';
import 'package:personal_ai_assistant/features/chat/domain/use_cases/clear_chat_use_case.dart';
import 'package:personal_ai_assistant/features/chat/domain/use_cases/init_chat_use_case.dart';
import 'package:personal_ai_assistant/features/chat/domain/use_cases/send_message_use_case.dart';
import 'package:personal_ai_assistant/features/chat/domain/use_cases/set_thinking_use_case.dart';

class ChatProvider extends ChangeNotifier {
  /// Use cases come from [sl] in the app. Tests pass mocks instead.
  ChatProvider({
    InitChatUseCase? initChatUseCase,
    SendMessageUseCase? sendMessageUseCase,
    ClearChatUseCase? clearChatUseCase,
    SetThinkingUseCase? setThinkingUseCase,
  }) : _initChatUseCase = initChatUseCase ?? sl<InitChatUseCase>(),
       _sendMessageUseCase = sendMessageUseCase ?? sl<SendMessageUseCase>(),
       _clearChatUseCase = clearChatUseCase ?? sl<ClearChatUseCase>(),
       _setThinkingUseCase = setThinkingUseCase ?? sl<SetThinkingUseCase>();

  final InitChatUseCase _initChatUseCase;
  final SendMessageUseCase _sendMessageUseCase;
  final ClearChatUseCase _clearChatUseCase;
  final SetThinkingUseCase _setThinkingUseCase;

  bool _disposed = false;

  int get installProgress => _installProgress;
  int _installProgress = 0;

  bool get isInitializing => _isInitializing;
  bool _isInitializing = true;

  bool get isGeneratingRespond => _isGeneratingRespond;
  bool _isGeneratingRespond = false;

  bool get isClearing => _isClearing;
  bool _isClearing = false;

  /// Thinking mode: the model reasons before it answers, and the reasoning
  /// is shown above the reply. Off by default: it is slower.
  bool get isThinkingEnabled => _isThinkingEnabled;
  bool _isThinkingEnabled = false;

  /// True while the chat reopens with the new thinking setting.
  bool get isSwitchingThinking => _isSwitchingThinking;
  bool _isSwitchingThinking = false;

  /// Thinking can be switched only between replies, once the model is loaded.
  bool get canToggleThinking =>
      !_isInitializing &&
      !_isGeneratingRespond &&
      !_isClearing &&
      !_isSwitchingThinking;

  final _chatList = <ChatEntry>[];

  List<ChatEntry> get chatList => _chatList;

  Future<void> init() async {
    final result = await _initChatUseCase(
      InitChatParams(
        onProgress: (p) {
          _installProgress = p;
          notifyListeners();
        },
      ),
    );
    result.fold((failure) => log('error in init: ${failure.message}'), (_) {
      _isInitializing = false;
      notifyListeners();
    });
  }

  /// The reply being streamed, token by token. Empty until the first token.
  final StringBuffer draftMessage = StringBuffer();

  /// The reasoning being streamed before the reply, in thinking mode.
  final StringBuffer draftThinking = StringBuffer();

  /// Times the reply, from sending to the last token.
  final Stopwatch _responseTimer = Stopwatch();

  Future<void> send(Message userMessage) async {
    _responseTimer
      ..reset()
      ..start();
    _chatList.add(MessageEntry(userMessage));
    draftMessage.clear();
    draftThinking.clear();
    _isGeneratingRespond = true;
    notifyListeners();

    final entriesBefore = _chatList.length;
    try {
      // Awaited so `finally` runs only after the last event has arrived.
      await for (final event in _sendMessageUseCase(userMessage)) {
        switch (event) {
          case TextChunk(:final text):
            draftMessage.write(text);
          case ThinkingChunk(:final text):
            draftThinking.write(text);
          case ToolExecuted(:final toolName, result: ToolSuccess(:final data)):
            _chatList.add(ToolResultEntry(toolName, data));
          case ToolExecuted():
            // A failed tool shows no card: Gemma explains it in the reply.
            break;
        }
        notifyListeners();
      }
    } catch (e, stack) {
      debugPrint('Error in send: $e\n$stack');
    } finally {
      _finishGenerationHandler();
      // Nothing came back: no text, no card. Say so instead of nothing.
      if (_chatList.length == entriesBefore) {
        _chatList.add(const NoReplyEntry());
        notifyListeners();
      }
    }
  }

  /// Moves the streamed draft into the chat list and ends generation.
  void _finishGenerationHandler() {
    _responseTimer.stop();
    if (draftMessage.isNotEmpty || draftThinking.isNotEmpty) {
      _chatList.add(
        MessageEntry(
          Message(text: draftMessage.toString(), isUser: false),
          thinking: draftThinking.isEmpty ? null : draftThinking.toString(),
          responseTime: _responseTimer.elapsed,
        ),
      );
      draftMessage.clear();
      draftThinking.clear();
    }
    _isGeneratingRespond = false;
    notifyListeners();
  }

  /// Switches thinking mode. Returns false when the switch failed; the
  /// setting then stays as it was.
  Future<bool> toggleThinking() async {
    if (!canToggleThinking) return false;

    _isSwitchingThinking = true;
    notifyListeners();

    final enabled = !_isThinkingEnabled;
    final result = await _setThinkingUseCase(enabled);
    final switched = result.fold(
      (failure) {
        log('Error in toggleThinking: ${failure.message}');
        return false;
      },
      (_) {
        _isThinkingEnabled = enabled;
        return true;
      },
    );

    _isSwitchingThinking = false;
    notifyListeners();
    return switched;
  }

  Future<void> clear() async {
    if (_isClearing || isGeneratingRespond || _isSwitchingThinking) return;

    _isClearing = true;
    notifyListeners();

    final result = await _clearChatUseCase(const NoParams());
    result.fold((failure) => log("Error in clear: ${failure.message}"), (_) {
      _chatList.clear();
      draftMessage.clear();
      draftThinking.clear();
    });

    _isClearing = false;
    notifyListeners();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
