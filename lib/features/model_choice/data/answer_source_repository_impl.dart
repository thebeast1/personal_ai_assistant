import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/utils/app_constants.dart';
import '../domain/enums/answer_source.dart';
import '../domain/repositories/answer_source_repository.dart';

@LazySingleton(as: AnswerSourceRepository)
class AnswerSourceRepositoryImpl implements AnswerSourceRepository {
  AnswerSourceRepositoryImpl(
    this._prefs, {
    @ignoreParam Future<bool> Function(String fileName)? isInstalled,
  }) : _isInstalled = isInstalled ?? FlutterEdgeAi.isModelInstalled;

  /// Listed in `prefsKeys`: a key missing there throws when read.
  static const answerSourceKey = 'answer_source';

  final SharedPreferencesWithCache _prefs;
  final Future<bool> Function(String fileName) _isInstalled;

  @override
  Future<AnswerSource?> resolve() async {
    final saved = AnswerSource.parse(_prefs.getString(answerSourceKey));
    if (saved != null) return saved;
    return await isLocalModelInstalled() ? AnswerSource.onDevice : null;
  }

  @override
  Future<bool> isLocalModelInstalled() =>
      _isInstalled(Uri.parse(AppConstants.gemmaURL).pathSegments.last);

  @override
  Future<void> save(AnswerSource source) =>
      _prefs.setString(answerSourceKey, source.name);
}
