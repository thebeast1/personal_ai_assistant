import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';

import '../../features/app_settings/tool/change_language_tool.dart';
import '../../features/chat/data/data_sources/agent_chat_data_source.dart';
import '../../features/chat/data/data_sources/chat_data_source.dart';
import '../../features/app_settings/tool/change_theme_tool.dart';
import '../../features/location/tool/get_current_location_tool.dart';
import '../../features/mcp/data/mcp_hub.dart';
import '../../features/mcp/data/mcp_tool_selector.dart';
import '../../features/model_choice/data/active_model.dart';
import '../../features/prayer_times/data/models/prayer_times_model.dart';
import '../../features/prayer_times/presentation/widgets/prayer_times_card.dart';
import '../../features/time/tool/get_current_time_tool.dart';
import '../../features/weather/presentation/widgets/weather_card.dart';
import '../../features/weather/tool/get_local_weather_tool.dart';
import '../../features/weather/tool/get_weather_tool.dart';
import '../tools/tool_registry.dart';
import '../tools/tool_result_views.dart';
import '../utils/app_constants.dart';
import '../embeddings/text_embedder.dart';
import 'injection.config.dart';

final sl = GetIt.instance;

/// Registers every `@injectable` / `@lazySingleton` class.
/// After adding or changing one, regenerate `injection.config.dart` with:
/// `dart run build_runner build --delete-conflicting-outputs`
@InjectableInit(
  initializerName: 'init', // default
  preferRelativeImports: true, // default
  asExtension: true, // default
)
Future<void> configureInjection() => sl.init();

/// The toolbox. This is the one place that knows every tool: add a feature's
/// tool to the list and its card to the map.
@module
abstract class ToolsInjection {
  @lazySingleton
  ToolRegistry toolRegistry(
    GetWeatherTool getWeatherTool,
    GetLocalWeatherTool getLocalWeatherTool,
    GetCurrentTimeTool getCurrentTimeTool,
    ChangeLanguageTool changeLanguageTool,
    ChangeThemeTool changeThemeTool,
    GetCurrentLocationTool getCurrentLocationTool,
  ) => ToolRegistry([
    getWeatherTool,
    getLocalWeatherTool,
    getCurrentTimeTool,
    changeLanguageTool,
    changeThemeTool,
    getCurrentLocationTool,
  ]);

  @lazySingleton
  ToolResultViews get toolResultViews => ToolResultViews({
    GetWeatherTool.toolName: (context, data) => WeatherCard(data: data),
    GetLocalWeatherTool.toolName: (context, data) => WeatherCard(data: data),
    PrayerTimesModel.skillName: (context, data) => PrayerTimesCard(data: data),
  });
}

/// Picks how the assistant answers: the agent with skills, or plain tool calling.
/// Switch with [AppConstants.useAgentSkills].
@module
abstract class ChatInjection {
  @lazySingleton
  ChatDataSource chatDataSource(
    ToolRegistry toolRegistry,
    McpHub mcpHub,
    ActiveModel activeModel,
  ) => AppConstants.useAgentSkills
      ? AgentChatDataSourceImpl(
          activeModel: activeModel,
          toolRegistry: toolRegistry,
          mcpHub: mcpHub,
          mcpToolSelector: McpToolSelector(EdgeTextEmbedder()),
        )
      : ChatDataSourceImpl(
          toolRegistry: toolRegistry,
          activeModel: activeModel,
        );
}
