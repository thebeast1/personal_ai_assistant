import 'package:flutter_test/flutter_test.dart';
import 'package:personal_ai_assistant/core/services/storage_injection.dart';
import 'package:personal_ai_assistant/features/voice/data/data_sources/voice_settings_local_data_source.dart';
import 'package:personal_ai_assistant/features/voice/domain/enums/voice_mode.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  Future<SharedPreferencesWithCache> prefsWith(Map<String, Object> data) {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData(data);
    return SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(
        allowList: prefsKeys,
      ),
    );
  }

  test('defaults to conversation when nothing is saved', () async {
    final source = VoiceSettingsLocalDataSourceImpl(await prefsWith({}));
    expect(source.read(), VoiceMode.conversation);
  });

  test('reads back the saved mode', () async {
    final source = VoiceSettingsLocalDataSourceImpl(await prefsWith({}));
    await source.save(VoiceMode.practice);
    expect(source.read(), VoiceMode.practice);
  });

  test('an unknown stored value falls back to conversation', () async {
    final source = VoiceSettingsLocalDataSourceImpl(
      await prefsWith({
        VoiceSettingsLocalDataSourceImpl.voiceModeKey: 'garbage',
      }),
    );
    expect(source.read(), VoiceMode.conversation);
  });
}
