import '../../../../core/utils/app_constants.dart';
import '../../domain/enums/voice_mode.dart';

/// Added to the agent prompt in both voice modes: the reply is heard, not read.
const _spoken = '''

# Voice mode
Everything you write is read aloud by an English-only voice.
- Always reply in English, even if the user speaks another language.
- Reply in one to three short spoken sentences.
- Plain text only: no markdown, no lists, no headings, no emoji, no symbols.''';

const _practice = '''

# English practice
The user is practising spoken English with you.
- Be a friendly conversation partner and keep the conversation going: end most replies with a question about what the user said or a new everyday topic.
- When the user makes a grammar or word mistake, use the correct form naturally in your reply (for example, after "I goed to the gym", say "Oh nice, you went to the gym!") and carry on. Do not explain the mistake unless the user asks.
- Match the user's level: simple words and short sentences if they find English hard.''';

/// The agent's system prompt for [mode]. Keeps the `__SKILLS__` slot the
/// agent fills in.
String voiceSystemPrompt(VoiceMode mode, {bool cloud = false}) {
  const base = AppConstants.agentSystemPrompt;
  final prompt = cloud ? AppConstants.forCloud(base) : base;
  return switch (mode) {
    VoiceMode.conversation => prompt + _spoken,
    VoiceMode.practice => prompt + _spoken + _practice,
  };
}
