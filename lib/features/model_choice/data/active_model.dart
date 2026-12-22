import 'package:flutter_edge_ai/engine.dart';
import 'package:injectable/injectable.dart';

import '../../../core/utils/app_constants.dart';
import '../domain/enums/answer_source.dart';
import 'cloud/cloud_model.dart';

/// The model that answers, shared by the chat and voice mode. The one place
/// that opens it, so only one is ever in memory.
@lazySingleton
class ActiveModel {
  InferenceModel? _model;

  /// Which model is open. Null until [open] succeeds.
  AnswerSource? get source => _source;
  AnswerSource? _source;

  bool get isCloud => _source == AnswerSource.cloud;

  InferenceModel get model =>
      _model ?? (throw StateError('No model is open yet.'));

  /// Opens [source]'s model, closing the other one. Only
  /// [AnswerSource.onDevice] downloads anything, the first time, and reports
  /// it through [onProgress] (0–100). Throws once [cancelToken] is cancelled.
  Future<InferenceModel> open(
    AnswerSource source, {
    required void Function(int percent) onProgress,
    required CancelToken cancelToken,
  }) async {
    if (_model case final open? when source == _source) return open;
    final previous = _model;
    _model = null;
    _source = null;
    await previous?.close();
    final model = switch (source) {
      AnswerSource.onDevice => await _openGemma(onProgress, cancelToken),
      AnswerSource.cloud => await _openGemini(),
    };
    _source = source;
    return _model = model;
  }

  Future<InferenceModel> _openGemma(
    void Function(int percent) onProgress,
    CancelToken cancelToken,
  ) async {
    cancelToken.throwIfCancelled();
    await FlutterEdgeAi.installModel(
          modelType: ModelType.gemma4,
          fileType: ModelFileType.litertlm,
        )
        .fromNetwork(AppConstants.gemmaURL, foreground: true)
        .withProgress(onProgress)
        .withCancelToken(cancelToken)
        .install();
    return FlutterEdgeAi.getActiveModel(
      supportImage: true,
      supportAudio: true,
      maxTokens: 4096, // context window: prompt + history + reply
    );
  }

  Future<InferenceModel> _openGemini() async {
    await activateAppCheck();
    return CloudInferenceModel();
  }
}
