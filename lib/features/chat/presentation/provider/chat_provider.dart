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
import 'package:personal_ai_assistant/features/model_choice/domain/cloud_model_exception.dart';
import 'package:personal_ai_assistant/features/model_choice/domain/enums/answer_source.dart';
import 'package:personal_ai_assistant/features/model_choice/domain/repositories/answer_source_repository.dart';

class ChatProvider extends ChangeNotifier {
  /// Use cases come from [sl] in the app. Tests pass mocks instead.
  ChatProvider({
    InitChatUseCase? initChatUseCase,
    SendMessageUseCase? sendMessageUseCase,
    ClearChatUseCase? clearChatUseCase,
    SetThinkingUseCase? setThinkingUseCase,
    AnswerSourceRepository? answerSources,
  }) : _initChatUseCase = initChatUseCase ?? sl<InitChatUseCase>(),
       _sendMessageUseCase = sendMessageUseCase ?? sl<SendMessageUseCase>(),
       _clearChatUseCase = clearChatUseCase ?? sl<ClearChatUseCase>(),
       _setThinkingUseCase = setThinkingUseCase ?? sl<SetThinkingUseCase>(),
       _givenAnswerSources = answerSources;

  final InitChatUseCase _initChatUseCase;
  final SendMessageUseCase _sendMessageUseCase;
  final ClearChatUseCase _clearChatUseCase;
  final SetThinkingUseCase _setThinkingUseCase;

  final AnswerSourceRepository? _givenAnswerSources;
  late final AnswerSourceRepository _answerSources =
      _givenAnswerSources ?? sl<AnswerSourceRepository>();

  bool _disposed = false;

  /// Where the answers come from. Null until the user has chosen.
  AnswerSource? get source => _source;
  AnswerSource? _source;

  /// True when the user has to pick a [source] first. Nothing is downloaded
  /// before that.
  bool get needsSource => _needsSource;
  bool _needsSource = false;

  /// True when [source]'s model couldn't start. [isInitializing] stays true.
  bool get startFailed => _startFailed;
  bool _startFailed = false;

  /// Counts starts, so one the user moved on from can't touch the new one.
  int _start = 0;

  /// The source can change while a model is starting, but not mid-reply.
  bool get canChangeSource =>
      !_isGeneratingRespond && !_isClearing && !_isSwitchingThinking;

  Future<bool> isLocalModelInstalled() =>
      _answerSources.isLocalModelInstalled();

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

  /// Starts the model the user chose, or asks for a choice.
  Future<void> init() async {
    AnswerSource? saved;
    try {
      saved = await _answerSources.resolve();
    } on Object catch (e) {
      log('Error reading the answer source: $e');
    }
    if (saved == null) {
      _needsSource = true;
      notifyListeners();
      return;
    }
    await _startModel(saved);
  }

  /// Switches to [source] (or tries it again after a failed start) and
  /// remembers it. The conversation starts over: one held on the phone must
  /// not be sent to the cloud.
  Future<void> chooseSource(AnswerSource source) async {
    if (!canChangeSource) return;
    if (source == _source && !_startFailed) return;
    _chatList.clear();
    draftMessage.clear();
    draftThinking.clear();
    _isThinkingEnabled = false;
    final started = _startModel(source);
    try {
      await _answerSources.save(source);
    } on Object catch (e) {
      log('Error saving the answer source: $e');
    }
    await started;
  }

  Future<void> _startModel(AnswerSource source) async {
    final start = ++_start;
    _source = source;
    _needsSource = false;
    _startFailed = false;
    _isInitializing = true;
    _installProgress = 0;
    notifyListeners();

    final result = await _initChatUseCase(
      InitChatParams(
        source: source,
        onProgress: (p) {
          if (start != _start) return;
          _installProgress = p;
          notifyListeners();
        },
      ),
    );
    if (start != _start) return;
    result.fold((failure) {
      log('error in init: ${failure.message}');
      _startFailed = true;
    }, (_) => _isInitializing = false);
    notifyListeners();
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
    CloudErrorKind? cloudError;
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
    } on CloudModelException catch (e) {
      debugPrint('Error in send: $e');
      cloudError = e.kind;
    } catch (e, stack) {
      debugPrint('Error in send: $e\n$stack');
    } finally {
      _finishGenerationHandler();
      // Nothing came back (no text, no card), or the cloud cut the reply
      // short: say so.
      if (_chatList.length == entriesBefore || cloudError != null) {
        _chatList.add(NoReplyEntry(cloudError: cloudError));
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
