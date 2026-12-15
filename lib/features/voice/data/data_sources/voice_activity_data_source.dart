import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_edge_ai_speech/flutter_edge_ai_speech.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/voice_activity.dart';
import 'utterance_buffer.dart';

/// Runs the voice detector over 16 kHz mono PCM16.
typedef VadDetect = Stream<VadEvent> Function(Stream<Uint8List> pcm16kMono);

abstract class VoiceActivityDataSource {
  /// When the user starts and stops talking in [pcm], with what they said.
  /// Cancelling the subscription cancels [pcm] too (stopping the mic).
  Stream<VoiceActivity> listen(Stream<Uint8List> pcm);
}

@LazySingleton(as: VoiceActivityDataSource)
class VoiceActivityDataSourceImpl implements VoiceActivityDataSource {
  VoiceActivityDataSourceImpl({
    @ignoreParam Future<VadDetect> Function()? detectorFactory,
  }) : _detectorFactory = detectorFactory ?? _silero;

  final Future<VadDetect> Function() _detectorFactory;
  Future<VadDetect>? _detect;

  /// The Silero model bundled with the package, loaded once.
  static Future<VadDetect> _silero() async =>
      (await VoiceActivityDetector.create()).detect;

  @override
  Stream<VoiceActivity> listen(Stream<Uint8List> pcm) async* {
    final VadDetect detect;
    try {
      detect = await (_detect ??= _detectorFactory());
    } on Object {
      _detect = null;
      rethrow;
    }
    final buffer = UtteranceBuffer();
    // The detector sees each chunk only after the buffer holds it, so every
    // position it reports can be cut out.
    final kept = pcm.map((chunk) {
      buffer.add(chunk);
      return chunk;
    });
    await for (final event in detect(kept)) {
      switch (event) {
        case VadSpeechStart():
          yield const SpeechStarted();
        case VadSpeechEnd(:final startSample, :final endSample):
          yield SpeechEnded(buffer.take(startSample, endSample));
      }
    }
  }
}
