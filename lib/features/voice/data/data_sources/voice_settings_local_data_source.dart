import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/enums/voice_mode.dart';

abstract class VoiceSettingsLocalDataSource {
  /// The saved mode, or [VoiceMode.conversation] when none is saved.
  VoiceMode read();

  Future<void> save(VoiceMode mode);
}

@LazySingleton(as: VoiceSettingsLocalDataSource)
class VoiceSettingsLocalDataSourceImpl implements VoiceSettingsLocalDataSource {
  VoiceSettingsLocalDataSourceImpl(this._prefs);

  /// Listed in `prefsKeys`: a key missing there throws when read.
  static const voiceModeKey = 'voice_mode';

  final SharedPreferencesWithCache _prefs;

  @override
  VoiceMode read() =>
      VoiceMode.parse(_prefs.getString(voiceModeKey)) ?? VoiceMode.conversation;

  @override
  Future<void> save(VoiceMode mode) =>
      _prefs.setString(voiceModeKey, mode.name);
}
