import 'package:injectable/injectable.dart';

import '../enums/voice_mode.dart';
import '../repositories/voice_repository.dart';

@injectable
class GetVoiceModeUseCase {
  GetVoiceModeUseCase({required this.voiceRepository});

  final VoiceRepository voiceRepository;

  VoiceMode call() => voiceRepository.savedMode;
}
