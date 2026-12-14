import 'dart:async';
import 'dart:developer';

import 'package:material_ui/material_ui.dart';

import '../../../../core/services/injection.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/enums/app_language.dart';
import '../../domain/enums/app_theme_mode.dart';
import '../../domain/enums/speech_rate.dart';
import '../../domain/repositories/app_settings_repository.dart';
import '../../domain/use_cases/change_language_use_case.dart';
import '../../domain/use_cases/change_speech_rate_use_case.dart';
import '../../domain/use_cases/change_theme_mode_use_case.dart';

/// Gives `MaterialApp` the language and theme, and the settings drawer every
/// setting. Follows the repository, so a change from a tool or from the
/// drawer shows up right away.
class AppSettingsProvider extends ChangeNotifier {
  /// Dependencies come from [sl] in the app. Tests pass mocks instead.
  AppSettingsProvider({
    AppSettingsRepository? repository,
    ChangeLanguageUseCase? changeLanguageUseCase,
    this._changeSpeechRateUseCase,
    this._changeThemeModeUseCase,
  }) : _changeLanguageUseCase =
           changeLanguageUseCase ?? sl<ChangeLanguageUseCase>() {
    final repo = repository ?? sl<AppSettingsRepository>();
    _settings = repo.current;
    _subscription = repo.changes.listen((settings) {
      _settings = settings;
      notifyListeners();
    });
  }

  static final supportedLocales = [
    for (final language in AppLanguage.values) Locale(language.code),
  ];

  final ChangeLanguageUseCase _changeLanguageUseCase;

  /// Looked up in [sl] on first use when not passed.
  final ChangeSpeechRateUseCase? _changeSpeechRateUseCase;
  final ChangeThemeModeUseCase? _changeThemeModeUseCase;
  late final StreamSubscription<AppSettings> _subscription;
  late AppSettings _settings;

  /// `null` follows the phone's language.
  Locale? get locale {
    final language = _settings.language;
    return language == null ? null : Locale(language.code);
  }

  ThemeMode get themeMode => switch (_settings.themeMode) {
    AppThemeMode.light => ThemeMode.light,
    AppThemeMode.dark => ThemeMode.dark,
    AppThemeMode.system => ThemeMode.system,
  };

  /// The saved theme choice, as the drawer shows it.
  AppThemeMode get appThemeMode => _settings.themeMode;

  Future<void> setThemeMode(AppThemeMode mode) async {
    final result =
        await (_changeThemeModeUseCase ?? sl<ChangeThemeModeUseCase>())(mode);
    result.fold((failure) => log('setThemeMode: ${failure.message}'), (_) {});
  }

  /// How fast replies are read aloud.
  SpeechRate get speechRate => _settings.speechRate;

  Future<void> setSpeechRate(SpeechRate rate) async {
    final result =
        await (_changeSpeechRateUseCase ?? sl<ChangeSpeechRateUseCase>())(rate);
    result.fold((failure) => log('setSpeechRate: ${failure.message}'), (_) {});
  }

  /// The settings drawer's language choice (also what change_language does).
  Future<void> setLanguage(AppLanguage language) async {
    final result = await _changeLanguageUseCase(language);
    result.fold((failure) => log('setLanguage: ${failure.message}'), (_) {});
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
