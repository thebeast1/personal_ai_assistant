import 'package:flutter_test/flutter_test.dart';
import 'package:personal_ai_assistant/features/voice/data/prompts/voice_prompts.dart';
import 'package:personal_ai_assistant/features/voice/domain/enums/voice_mode.dart';

void main() {
  for (final mode in VoiceMode.values) {
    test(
      'the ${mode.name} prompt keeps the skills slot and asks for English',
      () {
        final prompt = voiceSystemPrompt(mode);
        expect(prompt, contains('__SKILLS__'));
        expect(prompt, contains('English'));
      },
    );
  }

  test('practice has its own rules', () {
    expect(
      voiceSystemPrompt(VoiceMode.practice),
      isNot(voiceSystemPrompt(VoiceMode.conversation)),
    );
  });
}
