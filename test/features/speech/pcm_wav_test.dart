import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:personal_ai_assistant/core/utils/wav_info.dart';
import 'package:personal_ai_assistant/features/speech/data/pcm_wav.dart';

void main() {
  test('pcmToWav makes a WAV the app can read back', () {
    // One second of silence at 24 kHz, 16-bit mono.
    final pcm = Uint8List(24000 * 2);

    final wav = pcmToWav(pcm, sampleRate: 24000);

    expect(wav.length, 44 + pcm.length);
    expect(String.fromCharCodes(wav, 0, 4), 'RIFF');
    expect(String.fromCharCodes(wav, 8, 12), 'WAVE');
    expect(WavInfo.parse(wav)?.duration, const Duration(seconds: 1));
  });
}
