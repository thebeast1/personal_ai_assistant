import 'package:flutter_test/flutter_test.dart';
import 'package:personal_ai_assistant/features/voice/domain/enums/voice_mode.dart';

void main() {
  group('VoiceMode.parse', () {
    test('reads each mode by name', () {
      expect(VoiceMode.parse('practice'), VoiceMode.practice);
      expect(VoiceMode.parse('conversation'), VoiceMode.conversation);
    });

    test('null or unknown is null', () {
      expect(VoiceMode.parse(null), isNull);
      expect(VoiceMode.parse('nope'), isNull);
    });
  });
}
