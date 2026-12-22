import '../../../model_choice/domain/enums/answer_source.dart';

class InitChatParams {
  InitChatParams({required this.source, required this.onProgress});

  /// Which model to open the chat on. Replaces the one that is open.
  final AnswerSource source;

  /// Model download progress, 0 to 100. Only for [AnswerSource.onDevice].
  final void Function(int percent) onProgress;
}
