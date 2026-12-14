import 'dart:typed_data';

import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_speech/flutter_edge_ai_speech.dart';
import 'package:injectable/injectable.dart';
import 'package:personal_ai_assistant/core/utils/wav_info.dart';

/// Turns a voice recording into text with the on-device Whisper Tiny model
/// (int8, about 41 MB), in Arabic or English.
abstract class SttDataSource {
  /// The words spoken in [wav] (16 kHz mono 16-bit, what the chat's recorder
  /// writes), written in [language] (`'ar'` or `'en'`). The first call
  /// downloads the model and reports it through [onProgress] (0–100).
  ///
  /// Whisper writes in [language] whatever was spoken: English speech with
  /// `'ar'` comes back translated into Arabic.
  Future<String> transcribeWav(
    Uint8List wav, {
    required String language,
    void Function(int percent)? onProgress,
  });
}

@LazySingleton(as: SttDataSource)
class SttDataSourceImpl implements SttDataSource {
  /// Whisper reads 30 s at a time and silently drops anything past that,
  /// so longer clips are sent window by window.
  static const windowBytes = 30 * 16000 * 2;

  Future<SpeechRecognizer>? _recognizer;
  void Function(int percent)? _onProgress;

  @override
  Future<String> transcribeWav(
    Uint8List wav, {
    required String language,
    void Function(int percent)? onProgress,
  }) async {
    final pcm = pcm16kMono(wav);
    _onProgress = onProgress;
    try {
      final recognizer = await (_recognizer ??= _load());
      final parts = <String>[];
      for (final window in windows(pcm)) {
        final text = await recognizer.transcribe(window, language: language);
        if (text.trim().isNotEmpty) parts.add(text.trim());
      }
      return parts.join(' ');
    } on Object {
      // A failed download or load is tried again on the next call.
      _recognizer = null;
      rethrow;
    } finally {
      _onProgress = null;
    }
  }

  /// Installs the model (skipped once it is on disk) and opens it.
  Future<SpeechRecognizer> _load() async {
    await FlutterEdgeAi.installStt()
        .fromCatalog(LiteRtSpeechModels.whisperTiny.i8)
        .withProgress((percent) => _onProgress?.call(percent))
        .install();
    return FlutterEdgeAi.getActiveStt();
  }

  /// The samples of [wav], which Whisper needs as 16 kHz mono 16-bit PCM.
  static Uint8List pcm16kMono(Uint8List wav) {
    final info = WavInfo.parse(wav);
    if (info == null) throw const FormatException('Not a WAV recording');
    if (info.sampleRate != 16000 ||
        info.channels != 1 ||
        info.bitsPerSample != 16) {
      throw FormatException(
        'Speech-to-text needs 16 kHz mono 16-bit audio, got '
        '${info.sampleRate} Hz, ${info.channels} channel(s), '
        '${info.bitsPerSample}-bit',
      );
    }
    return info.pcm;
  }

  /// [pcm] cut into Whisper's 30 s windows. A last window under a second is
  /// dropped when it follows another: Whisper tends to invent words for a
  /// scrap of near-silence.
  static Iterable<Uint8List> windows(Uint8List pcm) sync* {
    const minTailBytes = 16000 * 2;
    for (var start = 0; start < pcm.length; start += windowBytes) {
      final end = start + windowBytes;
      if (start > 0 && pcm.length - start < minTailBytes) return;
      yield Uint8List.sublistView(pcm, start, end < pcm.length ? end : null);
    }
  }
}
