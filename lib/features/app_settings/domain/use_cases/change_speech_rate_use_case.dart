import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/network/error/failure.dart';
import '../../../../core/use_cases/use_cases.dart';
import '../enums/speech_rate.dart';
import '../repositories/app_settings_repository.dart';

/// Returns `true` when the reading speed changed.
@injectable
class ChangeSpeechRateUseCase extends UseCase<bool, SpeechRate> {
  ChangeSpeechRateUseCase({required this.appSettingsRepository});

  final AppSettingsRepository appSettingsRepository;

  @override
  Future<Either<Failure, bool>> call(SpeechRate params) =>
      appSettingsRepository.setSpeechRate(params);
}
