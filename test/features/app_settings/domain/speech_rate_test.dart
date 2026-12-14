import 'package:flutter_test/flutter_test.dart';
import 'package:personal_ai_assistant/features/app_settings/domain/enums/speech_rate.dart';

void main() {
  test('parse reads saved names, case-insensitively', () {
    expect(SpeechRate.parse('fast'), SpeechRate.fast);
    expect(SpeechRate.parse(' Slow '), SpeechRate.slow);
    expect(SpeechRate.parse('warp'), isNull);
    expect(SpeechRate.parse(null), isNull);
  });

  test('normal plays the voice as made', () {
    expect(SpeechRate.normal.playbackRate, 1.0);
    expect(SpeechRate.slow.playbackRate, lessThan(1));
    expect(SpeechRate.fast.playbackRate, greaterThan(1));
  });
}
