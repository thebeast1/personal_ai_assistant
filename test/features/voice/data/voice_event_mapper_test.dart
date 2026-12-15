import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_edge_ai_agent/flutter_edge_ai_agent.dart';
import 'package:flutter_edge_ai_speech/flutter_edge_ai_speech.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_ai_assistant/features/voice/data/mappers/voice_event_mapper.dart';
import 'package:personal_ai_assistant/features/voice/domain/entities/voice_turn_event.dart';

void main() {
  group('toVoiceTurnEvents', () {
    Future<List<VoiceTurnEvent>> map(List<VoiceEvent> events) =>
        toVoiceTurnEvents(Stream.fromIterable(events)).toList();

    test('reply text becomes VoiceReplyText', () async {
      final out = await map([const VoiceReplyTextEvent('Hi')]);
      expect((out.single as VoiceReplyText).text, 'Hi');
    });

    test('reply audio keeps its bytes, rate and finality', () async {
      final pcm = Uint8List.fromList([1, 2]);
      final out = await map([
        VoiceReplyAudioEvent(pcm, sampleRate: 24000, isFinal: false),
      ]);
      final audio = out.single as VoiceReplyAudio;
      expect(audio.pcm, same(pcm));
      expect(audio.sampleRate, 24000);
      expect(audio.isFinal, isFalse);
    });

    test('a completed turn ends without interruption', () async {
      final out = await map([const VoiceTurnCompleteEvent('', 'Hi')]);
      expect((out.single as VoiceTurnEnded).interrupted, isFalse);
    });

    test('an interrupted turn ends interrupted', () async {
      final out = await map([
        const VoiceTurnInterruptedEvent(transcript: '', partialReplyText: 'H'),
      ]);
      expect((out.single as VoiceTurnEnded).interrupted, isTrue);
    });

    test('transcripts are dropped', () async {
      final out = await map([
        const VoiceTranscriptEvent('hello', isFinal: true),
      ]);
      expect(out, isEmpty);
    });
  });

  test('agentReplyText keeps the non-empty text in order', () async {
    final text = await agentReplyText(
      Stream.fromIterable(const [
        TextChunkEvent('Hel'),
        ToolCallEvent(toolName: 'loadSkill', args: {}),
        TextChunkEvent(''),
        TextChunkEvent('lo'),
      ]),
    ).toList();
    expect(text, ['Hel', 'lo']);
  });

  test('cancelling a quiet turn lets go of it', () async {
    var released = false;
    final turn = StreamController<VoiceEvent>(onCancel: () => released = true);
    final sub = toVoiceTurnEvents(turn.stream).listen((_) {});
    await Future<void>.delayed(Duration.zero);
    await sub.cancel().timeout(const Duration(seconds: 1));
    expect(released, isTrue);
  });
}
