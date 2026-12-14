import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:personal_ai_assistant/features/speech/data/pcm_wav.dart';
import 'package:personal_ai_assistant/features/speech/data/stt_data_source.dart';

Uint8List _seconds(num s) => Uint8List((s * 16000).round() * 2);

void main() {
  group('pcm16kMono', () {
    test('returns the samples of a 16 kHz mono WAV', () {
      final pcm = _seconds(2);
      final out = SttDataSourceImpl.pcm16kMono(
        pcmToWav(pcm, sampleRate: 16000),
      );
      expect(out.length, pcm.length);
    });

    test('rejects other sample rates and non-WAV bytes', () {
      expect(
        () => SttDataSourceImpl.pcm16kMono(
          pcmToWav(_seconds(1), sampleRate: 24000),
        ),
        throwsFormatException,
      );
      expect(
        () => SttDataSourceImpl.pcm16kMono(Uint8List(100)),
        throwsFormatException,
      );
    });
  });

  group('windows', () {
    List<int> lengths(num seconds) => [
      for (final w in SttDataSourceImpl.windows(_seconds(seconds))) w.length,
    ];

    test('a short clip is one window', () {
      expect(lengths(5), [_seconds(5).length]);
    });

    test('a 60 s clip is two 30 s windows', () {
      expect(lengths(60), [
        SttDataSourceImpl.windowBytes,
        SttDataSourceImpl.windowBytes,
      ]);
    });

    test('a tail under a second after a full window is dropped', () {
      expect(lengths(30.5), [SttDataSourceImpl.windowBytes]);
      expect(lengths(32), [SttDataSourceImpl.windowBytes, _seconds(2).length]);
    });
  });
}
