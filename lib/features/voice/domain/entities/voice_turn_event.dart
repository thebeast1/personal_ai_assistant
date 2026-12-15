import 'dart:typed_data';

/// What arrives while Khadeja answers one spoken turn.
sealed class VoiceTurnEvent {
  const VoiceTurnEvent();
}

/// A streamed piece of the reply text.
final class VoiceReplyText extends VoiceTurnEvent {
  const VoiceReplyText(this.text);

  final String text;
}

/// A piece of the spoken reply: 16-bit mono PCM at [sampleRate]. Pieces come
/// in the order they are to be played; the last has [isFinal] and may be empty.
final class VoiceReplyAudio extends VoiceTurnEvent {
  const VoiceReplyAudio(
    this.pcm, {
    required this.sampleRate,
    required this.isFinal,
  });

  final Uint8List pcm;
  final int sampleRate;
  final bool isFinal;
}

/// The turn is over: finished, or cut short by an interrupt.
final class VoiceTurnEnded extends VoiceTurnEvent {
  const VoiceTurnEnded({required this.interrupted});

  final bool interrupted;
}
