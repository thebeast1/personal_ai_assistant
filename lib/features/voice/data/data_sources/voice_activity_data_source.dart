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

  /// Not `async*`: a generator cancelled while it waits in `await for` only
  /// stops at its next `yield`, and the detector yields nothing while the
  /// user is silent, so the microphone would stay on.
  @override
  Stream<VoiceActivity> listen(Stream<Uint8List> pcm) =>
      Stream.fromFuture(_loadDetector()).asyncExpand((detect) {
        final buffer = UtteranceBuffer();
        // The detector sees each chunk only after the buffer holds it, so
        // every position it reports can be cut out.
        final kept = pcm.map((chunk) {
          buffer.add(chunk);
          return chunk;
        });
        return detect(kept).map(
          (event) => switch (event) {
            VadSpeechStart() => const SpeechStarted(),
            VadSpeechEnd(:final startSample, :final endSample) => SpeechEnded(
              buffer.take(startSample, endSample),
            ),
          },
        );
      });

  Future<VadDetect> _loadDetector() async {
    try {
      return await (_detect ??= _detectorFactory());
    } on Object {
      _detect = null;
      rethrow;
    }
  }
}
