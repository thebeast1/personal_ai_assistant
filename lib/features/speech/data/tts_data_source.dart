import 'dart:typed_data';

import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_speech/flutter_edge_ai_speech.dart';
import 'package:injectable/injectable.dart';
import 'package:personal_ai_assistant/core/utils/pcm_wav.dart';

/// Reads text aloud with the on-device Inflect-Nano-v2 voice (English only).
abstract class TtsDataSource {
  /// [text] spoken, as a playable WAV file. The first call downloads the
  /// voice (about 50 MB) and reports it through [onProgress] (0–100).
  Future<Uint8List> synthesizeWav(
    String text, {
    void Function(int percent)? onProgress,
  });

  /// The loaded voice itself, for callers that play its PCM their own way
  /// (voice mode). The same one [synthesizeWav] uses: Inflect loads once.
  Future<SpeechSynthesizer> loadSynthesizer({
    void Function(int percent)? onProgress,
  });
}

@LazySingleton(as: TtsDataSource)
class TtsDataSourceImpl implements TtsDataSource {
  Future<SpeechSynthesizer>? _synthesizer;
  void Function(int percent)? _onProgress;

  @override
  Future<Uint8List> synthesizeWav(
    String text, {
    void Function(int percent)? onProgress,
  }) async {
    final synthesizer = await loadSynthesizer(onProgress: onProgress);
    final pcm = await synthesizer.synthesize(text);
    return pcmToWav(pcm, sampleRate: synthesizer.sampleRate);
  }

  @override
  Future<SpeechSynthesizer> loadSynthesizer({
    void Function(int percent)? onProgress,
  }) async {
    _onProgress = onProgress;
    try {
      return await (_synthesizer ??= _load());
    } on Object {
      // A failed download or load is tried again on the next call.
      _synthesizer = null;
      rethrow;
    } finally {
      _onProgress = null;
    }
  }

  /// Installs the voice (skipped once it is on disk) and opens it.
  Future<SpeechSynthesizer> _load() async {
    await FlutterEdgeAi.installTts()
        .fromCatalog(LiteRtSpeechModels.inflectNanoV2.bundle)
        .withProgress((percent) => _onProgress?.call(percent))
        .install();
    return FlutterEdgeAi.getActiveTts();
  }
}
