// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:flutter_secure_storage/flutter_secure_storage.dart' as _i558;
import 'package:get_it/get_it.dart' as _i174;
import 'package:injectable/injectable.dart' as _i526;
import 'package:shared_preferences/shared_preferences.dart' as _i460;

import '../../features/app_settings/data/data_sources/app_settings_local_data_source.dart'
    as _i256;
import '../../features/app_settings/data/repositories/app_settings_repository_impl.dart'
    as _i683;
import '../../features/app_settings/domain/repositories/app_settings_repository.dart'
    as _i709;
import '../../features/app_settings/domain/use_cases/change_language_use_case.dart'
    as _i880;
import '../../features/app_settings/domain/use_cases/change_speech_rate_use_case.dart'
    as _i776;
import '../../features/app_settings/domain/use_cases/change_theme_mode_use_case.dart'
    as _i142;
import '../../features/app_settings/domain/use_cases/get_speech_rate_use_case.dart'
    as _i846;
import '../../features/app_settings/tool/change_language_tool.dart' as _i118;
import '../../features/app_settings/tool/change_theme_tool.dart' as _i701;
import '../../features/chat/data/data_sources/chat_data_source.dart' as _i665;
import '../../features/chat/data/repositories/chat_repository_impl.dart'
    as _i504;
import '../../features/chat/domain/repositories/chat_repository.dart' as _i420;
import '../../features/chat/domain/use_cases/clear_chat_use_case.dart' as _i417;
import '../../features/chat/domain/use_cases/init_chat_use_case.dart' as _i15;
import '../../features/chat/domain/use_cases/send_message_use_case.dart'
    as _i462;
import '../../features/chat/domain/use_cases/set_thinking_use_case.dart'
    as _i306;
import '../../features/location/data/data_sources/location_data_source.dart'
    as _i396;
import '../../features/location/data/repositories/location_repository_impl.dart'
    as _i115;
import '../../features/location/domain/repositories/location_repository.dart'
    as _i332;
import '../../features/location/domain/use_cases/get_current_location_use_case.dart'
    as _i31;
import '../../features/location/tool/get_current_location_tool.dart' as _i316;
import '../../features/mcp/data/data_sources/mcp_servers_local_data_source.dart'
    as _i864;
import '../../features/mcp/data/mcp_hub.dart' as _i41;
import '../../features/model_choice/data/active_model.dart' as _i253;
import '../../features/model_choice/data/answer_source_repository_impl.dart'
    as _i446;
import '../../features/model_choice/domain/repositories/answer_source_repository.dart'
    as _i221;
import '../../features/speech/data/stt_data_source.dart' as _i587;
import '../../features/speech/data/tts_data_source.dart' as _i1005;
import '../../features/time/domain/use_cases/get_current_time_use_case.dart'
    as _i248;
import '../../features/time/tool/get_current_time_tool.dart' as _i14;
import '../../features/voice/data/data_sources/microphone_data_source.dart'
    as _i466;
import '../../features/voice/data/data_sources/voice_activity_data_source.dart'
    as _i439;
import '../../features/voice/data/data_sources/voice_session_data_source.dart'
    as _i339;
import '../../features/voice/data/data_sources/voice_settings_local_data_source.dart'
    as _i24;
import '../../features/voice/data/repositories/voice_repository_impl.dart'
    as _i379;
import '../../features/voice/domain/repositories/voice_repository.dart'
    as _i103;
import '../../features/voice/domain/use_cases/change_voice_mode_use_case.dart'
    as _i605;
import '../../features/voice/domain/use_cases/end_voice_session_use_case.dart'
    as _i461;
import '../../features/voice/domain/use_cases/get_voice_mode_use_case.dart'
    as _i622;
import '../../features/voice/domain/use_cases/interrupt_voice_turn_use_case.dart'
    as _i341;
import '../../features/voice/domain/use_cases/listen_use_case.dart' as _i425;
import '../../features/voice/domain/use_cases/run_voice_turn_use_case.dart'
    as _i904;
import '../../features/voice/domain/use_cases/start_voice_session_use_case.dart'
    as _i979;
import '../../features/weather/data/data_sources/weather_remote_data_source.dart'
    as _i1054;
import '../../features/weather/data/repositories/weather_repository_impl.dart'
    as _i231;
import '../../features/weather/domain/repositories/weather_repository.dart'
    as _i956;
import '../../features/weather/domain/use_cases/get_current_weather_use_case.dart'
    as _i664;
import '../../features/weather/domain/use_cases/get_local_weather_use_case.dart'
    as _i576;
import '../../features/weather/tool/get_local_weather_tool.dart' as _i329;
import '../../features/weather/tool/get_weather_tool.dart' as _i663;
import '../network/web_service/dio_impl.dart' as _i1033;
import '../network/web_service/network_helper.dart' as _i873;
import '../tools/tool_registry.dart' as _i258;
import '../tools/tool_result_views.dart' as _i476;
import 'injection.dart' as _i464;
import 'storage_injection.dart' as _i483;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  Future<_i174.GetIt> init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) async {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    final storageInjection = _$StorageInjection();
    final toolsInjection = _$ToolsInjection();
    final chatInjection = _$ChatInjection();
    gh.factory<_i248.GetCurrentTimeUseCase>(
      () => _i248.GetCurrentTimeUseCase(),
    );
    await gh.singletonAsync<_i460.SharedPreferencesWithCache>(
      () => storageInjection.prefs,
      preResolve: true,
    );
    gh.lazySingleton<_i476.ToolResultViews>(
      () => toolsInjection.toolResultViews,
    );
    gh.lazySingleton<_i558.FlutterSecureStorage>(
      () => storageInjection.secureStorage,
    );
    gh.lazySingleton<_i253.ActiveModel>(() => _i253.ActiveModel());
    gh.lazySingleton<_i439.VoiceActivityDataSource>(
      () => _i439.VoiceActivityDataSourceImpl(),
    );
    gh.lazySingleton<_i1005.TtsDataSource>(() => _i1005.TtsDataSourceImpl());
    gh.lazySingleton<_i466.MicrophoneDataSource>(
      () => _i466.MicrophoneDataSourceImpl(),
    );
    gh.lazySingleton<_i873.NetworkHelper>(() => _i1033.DioImpl());
    gh.factory<_i396.LocationDataSource>(() => _i396.LocationDataSourceImpl());
    gh.factory<_i14.GetCurrentTimeTool>(
      () => _i14.GetCurrentTimeTool(
        getCurrentTimeUseCase: gh<_i248.GetCurrentTimeUseCase>(),
      ),
    );
    gh.lazySingleton<_i587.SttDataSource>(() => _i587.SttDataSourceImpl());
    gh.factory<_i332.LocationRepository>(
      () => _i115.LocationRepositoryImpl(
        locationDataSource: gh<_i396.LocationDataSource>(),
      ),
    );
    gh.lazySingleton<_i864.McpServersLocalDataSource>(
      () => _i864.McpServersLocalDataSourceImpl(
        gh<_i460.SharedPreferencesWithCache>(),
        gh<_i558.FlutterSecureStorage>(),
      ),
    );
    gh.lazySingleton<_i24.VoiceSettingsLocalDataSource>(
      () => _i24.VoiceSettingsLocalDataSourceImpl(
        gh<_i460.SharedPreferencesWithCache>(),
      ),
    );
    gh.lazySingleton<_i256.AppSettingsLocalDataSource>(
      () => _i256.AppSettingsLocalDataSourceImpl(
        gh<_i460.SharedPreferencesWithCache>(),
      ),
    );
    gh.lazySingleton<_i41.McpHub>(
      () => _i41.McpHub(gh<_i864.McpServersLocalDataSource>()),
    );
    gh.lazySingleton<_i221.AnswerSourceRepository>(
      () => _i446.AnswerSourceRepositoryImpl(
        gh<_i460.SharedPreferencesWithCache>(),
      ),
    );
    gh.factory<_i1054.WeatherRemoteDataSource>(
      () => _i1054.WeatherRemoteDataSourceImpl(
        networkHelper: gh<_i873.NetworkHelper>(),
      ),
    );
    gh.factory<_i31.GetCurrentLocationUseCase>(
      () => _i31.GetCurrentLocationUseCase(
        locationRepository: gh<_i332.LocationRepository>(),
      ),
    );
    gh.lazySingleton<_i709.AppSettingsRepository>(
      () => _i683.AppSettingsRepositoryImpl(
        gh<_i256.AppSettingsLocalDataSource>(),
      ),
    );
    gh.factory<_i956.WeatherRepository>(
      () => _i231.WeatherRepositoryImpl(
        weatherRemoteDataSource: gh<_i1054.WeatherRemoteDataSource>(),
      ),
    );
    gh.factory<_i664.GetCurrentWeatherUseCase>(
      () => _i664.GetCurrentWeatherUseCase(
        weatherRepository: gh<_i956.WeatherRepository>(),
      ),
    );
    gh.factory<_i316.GetCurrentLocationTool>(
      () => _i316.GetCurrentLocationTool(
        getCurrentLocationUseCase: gh<_i31.GetCurrentLocationUseCase>(),
      ),
    );
    gh.factory<_i880.ChangeLanguageUseCase>(
      () => _i880.ChangeLanguageUseCase(
        appSettingsRepository: gh<_i709.AppSettingsRepository>(),
      ),
    );
    gh.factory<_i776.ChangeSpeechRateUseCase>(
      () => _i776.ChangeSpeechRateUseCase(
        appSettingsRepository: gh<_i709.AppSettingsRepository>(),
      ),
    );
    gh.factory<_i142.ChangeThemeModeUseCase>(
      () => _i142.ChangeThemeModeUseCase(
        appSettingsRepository: gh<_i709.AppSettingsRepository>(),
      ),
    );
    gh.factory<_i846.GetSpeechRateUseCase>(
      () => _i846.GetSpeechRateUseCase(
        appSettingsRepository: gh<_i709.AppSettingsRepository>(),
      ),
    );
    gh.factory<_i576.GetLocalWeatherUseCase>(
      () => _i576.GetLocalWeatherUseCase(
        getCurrentLocationUseCase: gh<_i31.GetCurrentLocationUseCase>(),
        weatherRepository: gh<_i956.WeatherRepository>(),
      ),
    );
    gh.factory<_i663.GetWeatherTool>(
      () => _i663.GetWeatherTool(
        getCurrentWeatherUseCase: gh<_i664.GetCurrentWeatherUseCase>(),
      ),
    );
    gh.factory<_i118.ChangeLanguageTool>(
      () => _i118.ChangeLanguageTool(
        changeLanguageUseCase: gh<_i880.ChangeLanguageUseCase>(),
      ),
    );
    gh.factory<_i701.ChangeThemeTool>(
      () => _i701.ChangeThemeTool(
        changeThemeModeUseCase: gh<_i142.ChangeThemeModeUseCase>(),
      ),
    );
    gh.factory<_i329.GetLocalWeatherTool>(
      () => _i329.GetLocalWeatherTool(
        getLocalWeatherUseCase: gh<_i576.GetLocalWeatherUseCase>(),
      ),
    );
    gh.lazySingleton<_i258.ToolRegistry>(
      () => toolsInjection.toolRegistry(
        gh<_i663.GetWeatherTool>(),
        gh<_i329.GetLocalWeatherTool>(),
        gh<_i14.GetCurrentTimeTool>(),
        gh<_i118.ChangeLanguageTool>(),
        gh<_i701.ChangeThemeTool>(),
        gh<_i316.GetCurrentLocationTool>(),
      ),
    );
    gh.lazySingleton<_i665.ChatDataSource>(
      () => chatInjection.chatDataSource(
        gh<_i258.ToolRegistry>(),
        gh<_i41.McpHub>(),
        gh<_i253.ActiveModel>(),
      ),
    );
    gh.lazySingleton<_i339.VoiceSessionDataSource>(
      () => _i339.VoiceSessionDataSourceImpl(
        tts: gh<_i1005.TtsDataSource>(),
        toolRegistry: gh<_i258.ToolRegistry>(),
        activeModel: gh<_i253.ActiveModel>(),
      ),
    );
    gh.lazySingleton<_i420.ChatRepository>(
      () =>
          _i504.ChatRepositoryImpl(chatDataSource: gh<_i665.ChatDataSource>()),
    );
    gh.lazySingleton<_i103.VoiceRepository>(
      () => _i379.VoiceRepositoryImpl(
        microphone: gh<_i466.MicrophoneDataSource>(),
        voiceActivity: gh<_i439.VoiceActivityDataSource>(),
        session: gh<_i339.VoiceSessionDataSource>(),
        settings: gh<_i24.VoiceSettingsLocalDataSource>(),
      ),
    );
    gh.factory<_i605.ChangeVoiceModeUseCase>(
      () => _i605.ChangeVoiceModeUseCase(
        voiceRepository: gh<_i103.VoiceRepository>(),
      ),
    );
    gh.factory<_i461.EndVoiceSessionUseCase>(
      () => _i461.EndVoiceSessionUseCase(
        voiceRepository: gh<_i103.VoiceRepository>(),
      ),
    );
    gh.factory<_i622.GetVoiceModeUseCase>(
      () => _i622.GetVoiceModeUseCase(
        voiceRepository: gh<_i103.VoiceRepository>(),
      ),
    );
    gh.factory<_i341.InterruptVoiceTurnUseCase>(
      () => _i341.InterruptVoiceTurnUseCase(
        voiceRepository: gh<_i103.VoiceRepository>(),
      ),
    );
    gh.factory<_i425.ListenUseCase>(
      () => _i425.ListenUseCase(voiceRepository: gh<_i103.VoiceRepository>()),
    );
    gh.factory<_i904.RunVoiceTurnUseCase>(
      () => _i904.RunVoiceTurnUseCase(
        voiceRepository: gh<_i103.VoiceRepository>(),
      ),
    );
    gh.factory<_i979.StartVoiceSessionUseCase>(
      () => _i979.StartVoiceSessionUseCase(
        voiceRepository: gh<_i103.VoiceRepository>(),
      ),
    );
    gh.factory<_i417.ClearChatUseCase>(
      () => _i417.ClearChatUseCase(chatRepository: gh<_i420.ChatRepository>()),
    );
    gh.factory<_i15.InitChatUseCase>(
      () => _i15.InitChatUseCase(chatRepository: gh<_i420.ChatRepository>()),
    );
    gh.factory<_i462.SendMessageUseCase>(
      () =>
          _i462.SendMessageUseCase(chatRepository: gh<_i420.ChatRepository>()),
    );
    gh.factory<_i306.SetThinkingUseCase>(
      () =>
          _i306.SetThinkingUseCase(chatRepository: gh<_i420.ChatRepository>()),
    );
    return this;
  }
}

class _$StorageInjection extends _i483.StorageInjection {}

class _$ToolsInjection extends _i464.ToolsInjection {}

class _$ChatInjection extends _i464.ChatInjection {}
