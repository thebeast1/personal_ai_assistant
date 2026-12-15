import 'dart:typed_data';

/// What the microphone hears while voice mode listens.
sealed class VoiceActivity {
  const VoiceActivity();
}

/// The user started talking.
final class SpeechStarted extends VoiceActivity {
  const SpeechStarted();
}

/// The user stopped talking. [pcm] is what they said: 16 kHz mono 16-bit PCM.
final class SpeechEnded extends VoiceActivity {
  const SpeechEnded(this.pcm);

  final Uint8List pcm;
}
