import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/app_settings/data/data_sources/app_settings_local_data_source.dart';
import '../../features/mcp/data/data_sources/mcp_servers_local_data_source.dart';
import '../../features/model_choice/data/answer_source_repository_impl.dart';
import '../../features/voice/data/data_sources/voice_settings_local_data_source.dart';

/// Every key the app reads or writes in SharedPreferences. Reading one that's
/// missing here throws, and at startup that leaves the app stuck on the
/// splash screen. Top-level (not in [StorageInjection]) so the generated
/// injection code can use it.
const prefsKeys = {
  AppSettingsLocalDataSourceImpl.languageKey,
  AppSettingsLocalDataSourceImpl.themeModeKey,
  AppSettingsLocalDataSourceImpl.speechRateKey,
  McpServersLocalDataSourceImpl.serversKey,
  McpServersLocalDataSourceImpl.notesKey,
  VoiceSettingsLocalDataSourceImpl.voiceModeKey,
  AnswerSourceRepositoryImpl.answerSourceKey,
};

/// Loaded once before `runApp`, so the first frame already uses the saved
/// language and theme. Add a key to [prefsKeys] before reading or writing it.
@module
abstract class StorageInjection {
  @preResolve
  @singleton
  Future<SharedPreferencesWithCache> get prefs =>
      SharedPreferencesWithCache.create(
        cacheOptions: const SharedPreferencesWithCacheOptions(
          allowList: prefsKeys,
        ),
      );

  /// Where secrets live (MCP auth tokens). On macOS the plain keychain, so
  /// the app needs no Keychain Sharing entitlement.
  @lazySingleton
  FlutterSecureStorage get secureStorage => const FlutterSecureStorage(
    mOptions: MacOsOptions(usesDataProtectionKeychain: false),
  );
}
