import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/network/error/failure.dart';
import '../../../../core/use_cases/use_cases.dart';
import '../repositories/chat_repository.dart';

/// Turns thinking mode on (`true`) or off (`false`).
@injectable
class SetThinkingUseCase extends UseCase<Unit, bool> {
  SetThinkingUseCase({required this.chatRepository});

  final ChatRepository chatRepository;

  @override
  Future<Either<Failure, Unit>> call(bool enabled) async =>
      await chatRepository.setThinking(enabled: enabled);
}
