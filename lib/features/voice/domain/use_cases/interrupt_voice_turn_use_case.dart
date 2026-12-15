import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/network/error/failure.dart';
import '../../../../core/use_cases/use_cases.dart';
import '../repositories/voice_repository.dart';

@injectable
class InterruptVoiceTurnUseCase extends UseCase<Unit, NoParams> {
  InterruptVoiceTurnUseCase({required this.voiceRepository});

  final VoiceRepository voiceRepository;

  @override
  Future<Either<Failure, Unit>> call(NoParams params) =>
      voiceRepository.interrupt();
}
