import 'dart:typed_data';

import 'package:injectable/injectable.dart';

import '../entities/voice_turn_event.dart';
import '../repositories/voice_repository.dart';

/// Streams instead of returning an `Either`, like `SendMessageUseCase`.
@injectable
class RunVoiceTurnUseCase {
  RunVoiceTurnUseCase({required this.voiceRepository});

  final VoiceRepository voiceRepository;

  Stream<VoiceTurnEvent> call(Uint8List pcm) => voiceRepository.runTurn(pcm);
}
