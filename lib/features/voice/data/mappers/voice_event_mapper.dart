import 'package:flutter_edge_ai_agent/flutter_edge_ai_agent.dart';
import 'package:flutter_edge_ai_speech/flutter_edge_ai_speech.dart';

import '../../domain/entities/voice_turn_event.dart';

/// The package's [VoiceEvent]s as the domain's [VoiceTurnEvent]s. The
/// transcript is dropped: Gemma hears the audio itself.
///
/// Not generators: an `async*` cancelled inside `await for` only stops at its
/// next `yield`, so cancelling a quiet turn would hang.
Stream<VoiceTurnEvent> toVoiceTurnEvents(Stream<VoiceEvent> events) => events
    .map<VoiceTurnEvent?>(
      (event) => switch (event) {
        VoiceReplyTextEvent(:final chunk) => VoiceReplyText(chunk),
        VoiceReplyAudioEvent(:final pcm, :final sampleRate, :final isFinal) =>
          VoiceReplyAudio(pcm, sampleRate: sampleRate, isFinal: isFinal),
        VoiceTurnCompleteEvent() => const VoiceTurnEnded(interrupted: false),
        VoiceTurnInterruptedEvent() => const VoiceTurnEnded(interrupted: true),
        _ => null,
      },
    )
    .where((event) => event != null)
    .cast<VoiceTurnEvent>();

/// The text of an agent's answer, as it streams. Tool calls are dropped.
Stream<String> agentReplyText(Stream<AgentEvent> events) => events
    .where((event) => event is TextChunkEvent && event.text.isNotEmpty)
    .map((event) => (event as TextChunkEvent).text);
