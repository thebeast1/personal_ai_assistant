/// What voice mode is for.
enum VoiceMode {
  /// Short spoken answers, with the app's tools.
  conversation,

  /// English practice: she leads and gently corrects mistakes.
  practice;

  /// Case-insensitive name ("Practice" → [practice]). Unknown → `null`.
  static VoiceMode? parse(String? value) {
    final v = value?.trim().toLowerCase();
    for (final mode in values) {
      if (v == mode.name) return mode;
    }
    return null;
  }
}
