import 'package:flutter_edge_ai_agent/flutter_edge_ai_agent.dart';
import 'package:flutter_edge_ai_speech/flutter_edge_ai_speech.dart';

import '../../domain/entities/voice_turn_event.dart';

/// The package's [VoiceEvent]s as the domain's [VoiceTurnEvent]s. The
/// transcript is dropped: Gemma hears the audio itself.
Stream<VoiceTurnEvent> toVoiceTurnEvents(Stream<VoiceEvent> events) async* {
  await for (final event in events) {
    switch (event) {
      case VoiceReplyTextEvent(:final chunk):
        yield VoiceReplyText(chunk);
      case VoiceReplyAudioEvent(:final pcm, :final sampleRate, :final isFinal):
        yield VoiceReplyAudio(pcm, sampleRate: sampleRate, isFinal: isFinal);
      case VoiceTurnCompleteEvent():
        yield const VoiceTurnEnded(interrupted: false);
      case VoiceTurnInterruptedEvent():
        yield const VoiceTurnEnded(interrupted: true);
      default:
        break;
    }
  }
}

/// The text of an agent's answer, as it streams. Tool calls are dropped.
Stream<String> agentReplyText(Stream<AgentEvent> events) async* {
  await for (final event in events) {
    if (event case TextChunkEvent(:final text) when text.isNotEmpty) {
      yield text;
    }
  }
}
