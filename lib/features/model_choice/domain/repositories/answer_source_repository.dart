import '../enums/answer_source.dart';

abstract class AnswerSourceRepository {
  /// The user's choice. Without a saved one, [AnswerSource.onDevice] when the
  /// phone already has the model (it was installed before there was a choice),
  /// else null: ask.
  Future<AnswerSource?> resolve();

  Future<bool> isLocalModelInstalled();

  Future<void> save(AnswerSource source);
}
