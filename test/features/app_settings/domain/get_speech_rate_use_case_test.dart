import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:personal_ai_assistant/features/app_settings/domain/entities/app_settings.dart';
import 'package:personal_ai_assistant/features/app_settings/domain/enums/speech_rate.dart';
import 'package:personal_ai_assistant/features/app_settings/domain/repositories/app_settings_repository.dart';
import 'package:personal_ai_assistant/features/app_settings/domain/use_cases/get_speech_rate_use_case.dart';

class _MockRepository extends Mock implements AppSettingsRepository {}

void main() {
  test('returns the saved reading speed', () {
    final repo = _MockRepository();
    when(() => repo.current)
        .thenReturn(const AppSettings(speechRate: SpeechRate.fast));
    expect(
      GetSpeechRateUseCase(appSettingsRepository: repo)(),
      SpeechRate.fast,
    );
  });
}
