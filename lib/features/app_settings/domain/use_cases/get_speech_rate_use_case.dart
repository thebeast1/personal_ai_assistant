import 'package:injectable/injectable.dart';

import '../enums/speech_rate.dart';
import '../repositories/app_settings_repository.dart';

/// The saved reading speed, read each time so a change applies at once.
@injectable
class GetSpeechRateUseCase {
  GetSpeechRateUseCase({required this.appSettingsRepository});

  final AppSettingsRepository appSettingsRepository;

  SpeechRate call() => appSettingsRepository.current.speechRate;
}
