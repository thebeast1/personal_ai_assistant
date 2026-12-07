import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:injectable/injectable.dart';

import '../../../core/network/error/failure.dart';
import '../../../core/tools/app_tool.dart';
import '../../../core/tools/tool_result.dart';
import '../../../core/use_cases/use_cases.dart';
import '../domain/use_cases/get_current_location_use_case.dart';

/// Where the user is: coordinates plus city and country. Location permission
/// is asked the first time this runs. Skills use it through `run_intent`
/// (the prayer-times skill passes the coordinates on to its script).
@injectable
class GetCurrentLocationTool extends AppTool {
  GetCurrentLocationTool({required this.getCurrentLocationUseCase});

  final GetCurrentLocationUseCase getCurrentLocationUseCase;

  static const toolName = 'get_current_location';

  @override
  Tool get definition => const Tool(
    name: toolName,
    description:
        "Get the user's current location: latitude, longitude, city and "
        'country. Use when another step needs to know where the user is.',
    parameters: {'type': 'object', 'properties': {}, 'required': []},
  );

  @override
  Future<ToolResult> execute(Map<String, dynamic> args) async {
    final result = await getCurrentLocationUseCase(const NoParams());
    return result.fold(
      (failure) => failure is LocationFailure
          ? const ToolFailure(
              code: 'location_unavailable',
              message:
                  "Could not get the user's location. Ask the user which "
                  'city they are in.',
            )
          : ToolFailure(code: 'location_error', message: failure.message),
      (location) => ToolSuccess({
        'latitude': location.latitude,
        'longitude': location.longitude,
        'city': location.name,
        'country': location.country,
      }),
    );
  }
}
