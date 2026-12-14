import '../enums/app_language.dart';
import '../enums/app_theme_mode.dart';
import '../enums/speech_rate.dart';

class AppSettings {
  const AppSettings({
    this.language,
    this.themeMode = AppThemeMode.system,
    this.speechRate = SpeechRate.normal,
  });

  /// `null` means the user never picked one: follow the phone's language.
  final AppLanguage? language;
  final AppThemeMode themeMode;

  /// How fast replies are read aloud.
  final SpeechRate speechRate;

  AppSettings copyWith({
    AppLanguage? language,
    AppThemeMode? themeMode,
    SpeechRate? speechRate,
  }) => AppSettings(
    language: language ?? this.language,
    themeMode: themeMode ?? this.themeMode,
    speechRate: speechRate ?? this.speechRate,
  );

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.language == language &&
      other.themeMode == themeMode &&
      other.speechRate == speechRate;

  @override
  int get hashCode => Object.hash(language, themeMode, speechRate);

  @override
  String toString() => 'AppSettings($language, $themeMode, $speechRate)';
}
