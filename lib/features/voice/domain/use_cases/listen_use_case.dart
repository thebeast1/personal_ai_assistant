import 'package:injectable/injectable.dart';

import '../entities/voice_activity.dart';
import '../repositories/voice_repository.dart';

/// Streams instead of returning an `Either`, like `SendMessageUseCase`.
@injectable
class ListenUseCase {
  ListenUseCase({required this.voiceRepository});

  final VoiceRepository voiceRepository;

  Stream<VoiceActivity> call() => voiceRepository.listen();
}
