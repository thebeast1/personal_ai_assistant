import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/network/error/failure.dart';
import '../../../../core/use_cases/use_cases.dart';
import '../repositories/voice_repository.dart';
import '../enums/voice_mode.dart';

class StartVoiceParams {
  const StartVoiceParams({required this.mode, this.onProgress});

  final VoiceMode mode;
  final void Function(int percent)? onProgress;
}

@injectable
class StartVoiceSessionUseCase extends UseCase<Unit, StartVoiceParams> {
  StartVoiceSessionUseCase({required this.voiceRepository});

  final VoiceRepository voiceRepository;

  @override
  Future<Either<Failure, Unit>> call(StartVoiceParams params) =>
      voiceRepository.start(mode: params.mode, onProgress: params.onProgress);
}
