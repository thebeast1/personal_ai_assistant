import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/app_settings/data/data_sources/app_settings_local_data_source.dart';
import '../../features/mcp/data/data_sources/mcp_servers_local_data_source.dart';

/// Loaded once before `runApp`, so the first frame already uses the saved
/// language and theme. Add a key to [allowList] before reading or writing it.
@module
abstract class StorageInjection {
  @preResolve
  @singleton
  Future<SharedPreferencesWithCache> get prefs =>
      SharedPreferencesWithCache.create(
        cacheOptions: const SharedPreferencesWithCacheOptions(
          allowList: {
            AppSettingsLocalDataSourceImpl.languageKey,
            AppSettingsLocalDataSourceImpl.themeModeKey,
            McpServersLocalDataSourceImpl.serversKey,
            McpServersLocalDataSourceImpl.notesKey,
          },
        ),
      );

  /// Where secrets live (MCP auth tokens). On macOS the plain keychain, so
  /// the app needs no Keychain Sharing entitlement.
  @lazySingleton
  FlutterSecureStorage get secureStorage => const FlutterSecureStorage(
    mOptions: MacOsOptions(usesDataProtectionKeychain: false),
  );
}
