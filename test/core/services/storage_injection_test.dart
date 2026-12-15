import 'package:flutter_test/flutter_test.dart';
import 'package:personal_ai_assistant/core/services/storage_injection.dart';
import 'package:personal_ai_assistant/features/app_settings/data/data_sources/app_settings_local_data_source.dart';
import 'package:personal_ai_assistant/features/app_settings/domain/enums/app_language.dart';
import 'package:personal_ai_assistant/features/app_settings/domain/enums/app_theme_mode.dart';
import 'package:personal_ai_assistant/features/app_settings/domain/enums/speech_rate.dart';
import 'package:personal_ai_assistant/features/voice/data/data_sources/voice_settings_local_data_source.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// Real SharedPreferencesWithCache with the app's allow-list: a key the
/// settings use but the list misses throws here, as it does at app start.
void main() {
  late SharedPreferencesWithCache prefs;

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    prefs = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(
        allowList: prefsKeys,
      ),
    );
  });

  test('every app setting can be saved and read back', () async {
    final dataSource = AppSettingsLocalDataSourceImpl(prefs);

    await dataSource.saveLanguage(AppLanguage.ar);
    await dataSource.saveThemeMode(AppThemeMode.dark);
    await dataSource.saveSpeechRate(SpeechRate.fast);
    final settings = dataSource.read();

    expect(settings.language, AppLanguage.ar);
    expect(settings.themeMode, AppThemeMode.dark);
    expect(settings.speechRate, SpeechRate.fast);
  });

  test('the voice mode key is allowed', () {
    expect(
      () => prefs.getString(VoiceSettingsLocalDataSourceImpl.voiceModeKey),
      returnsNormally,
    );
  });
}
