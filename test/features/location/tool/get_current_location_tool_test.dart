import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:personal_ai_assistant/core/network/error/failure.dart';
import 'package:personal_ai_assistant/core/tools/tool_result.dart';
import 'package:personal_ai_assistant/core/use_cases/use_cases.dart';
import 'package:personal_ai_assistant/features/location/data/models/location_model.dart';
import 'package:personal_ai_assistant/features/location/domain/use_cases/get_current_location_use_case.dart';
import 'package:personal_ai_assistant/features/location/tool/get_current_location_tool.dart';

class _MockGetCurrentLocation extends Mock
    implements GetCurrentLocationUseCase {}

void main() {
  late _MockGetCurrentLocation useCase;
  late GetCurrentLocationTool tool;

  setUpAll(() => registerFallbackValue(const NoParams()));

  setUp(() {
    useCase = _MockGetCurrentLocation();
    tool = GetCurrentLocationTool(getCurrentLocationUseCase: useCase);
  });

  test('the definition takes no arguments', () {
    expect(tool.name, 'get_current_location');
    expect(tool.definition.parameters['required'], isEmpty);
  });

  test('success returns coordinates, city and country', () async {
    when(() => useCase(any())).thenAnswer(
      (_) async => const Right(
        LocationModel(
          latitude: 30.01,
          longitude: 31.21,
          name: 'Giza',
          country: 'Egypt',
        ),
      ),
    );

    final result = await tool.execute({}) as ToolSuccess;

    expect(result.data, {
      'latitude': 30.01,
      'longitude': 31.21,
      'city': 'Giza',
      'country': 'Egypt',
    });
  });

  test('no location tells Gemma to ask for the city', () async {
    when(() => useCase(any())).thenAnswer((_) async => Left(LocationFailure()));

    final result = await tool.execute({}) as ToolFailure;

    expect(result.code, 'location_unavailable');
    expect(result.message, contains('city'));
  });
}
