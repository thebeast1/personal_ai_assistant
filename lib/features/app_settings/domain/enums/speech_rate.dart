/// How fast Khadeja reads a reply aloud.
enum SpeechRate {
  slow(0.8),
  normal(1.0),
  fast(1.25);

  const SpeechRate(this.playbackRate);

  /// The audio player's speed for this setting (1.0 is the voice as made).
  final double playbackRate;

  /// Case-insensitive name ("Fast" → [fast]). Unknown → `null`.
  static SpeechRate? parse(String? value) {
    final v = value?.trim().toLowerCase();
    for (final rate in values) {
      if (v == rate.name) return rate;
    }
    return null;
  }
}
