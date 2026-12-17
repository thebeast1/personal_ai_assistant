import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_edge_ai_speech/flutter_edge_ai_speech.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_ai_assistant/features/voice/data/data_sources/voice_activity_data_source.dart';
import 'package:personal_ai_assistant/features/voice/domain/entities/voice_activity.dart';

import 'utterance_buffer_test.dart' show samples, values;

void main() {
  test(
    'speech start and end become activities with the spoken samples',
    () async {
      final source = VoiceActivityDataSourceImpl(
        detectorFactory: () async => (pcm) async* {
          await pcm.first;
          yield const VadSpeechStart(2);
          yield const VadSpeechEnd(2, 6, VadEndReason.silence);
        },
      );

      final events = await source.listen(Stream.value(samples(0, 10))).toList();

      expect(events.first, isA<SpeechStarted>());
      final end = events.last as SpeechEnded;
      expect(values(end.pcm), [2, 3, 4, 5]);
    },
  );

  test('cancelling while nobody speaks stops the microphone', () async {
    var micStopped = false;
    final mic = StreamController<Uint8List>(onCancel: () => micStopped = true);
    final source = VoiceActivityDataSourceImpl(
      // Silence: the detector reads the mic but reports nothing.
      detectorFactory: () async =>
          (Stream<Uint8List> pcm) => pcm.where((_) => false).cast<VadEvent>(),
    );

    final sub = source.listen(mic.stream).listen((_) {});
    await Future<void>.delayed(Duration.zero);
    mic.add(samples(0, 4));
    await sub.cancel().timeout(const Duration(seconds: 1));

    expect(micStopped, isTrue);
  });
}
