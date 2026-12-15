import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/network/error/failure.dart';
import '../../../../core/use_cases/use_cases.dart';
import '../enums/voice_mode.dart';
import '../repositories/voice_repository.dart';

@injectable
class ChangeVoiceModeUseCase extends UseCase<Unit, VoiceMode> {
  ChangeVoiceModeUseCase({required this.voiceRepository});

  final VoiceRepository voiceRepository;

  @override
  Future<Either<Failure, Unit>> call(VoiceMode params) =>
      voiceRepository.saveMode(params);
}
