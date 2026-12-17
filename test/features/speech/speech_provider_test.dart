import 'package:flutter_edge_ai/flutter_edge_ai.dart' show SpeechSynthesizer;

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:personal_ai_assistant/features/speech/data/tts_data_source.dart';
import 'package:personal_ai_assistant/features/speech/presentation/provider/speech_provider.dart';

class _FakeTts implements TtsDataSource {
  @override
  Future<SpeechSynthesizer> loadSynthesizer({
    void Function(int percent)? onProgress,
  }) => throw UnimplementedError();

  final requests = <String>[];
  Completer<Uint8List>? pending;
  Object? error;

  @override
  Future<Uint8List> synthesizeWav(
    String text, {
    void Function(int percent)? onProgress,
  }) {
    requests.add(text);
    if (error case final e?) return Future.error(e);
    onProgress?.call(40);
    pending = Completer<Uint8List>();
    return pending!.future;
  }
}

void main() {
  late _FakeTts tts;
  late List<Uint8List> played;
  late List<double> rates;
  var rate = 1.0;
  late Completer<void> playback;
  late SpeechProvider speech;

  setUp(() {
    tts = _FakeTts();
    played = [];
    rates = [];
    rate = 1.0;
    playback = Completer<void>();
    speech = SpeechProvider(
      tts: tts,
      playbackRate: () => rate,
      play: (wav, r) {
        played.add(wav);
        rates.add(r);
        return playback.future;
      },
    );
  });

  tearDown(() => speech.dispose());

  test('prepares, plays, then goes back to idle', () async {
    final done = speech.toggle('Hello');
    expect(speech.statusOf('Hello'), SpeechStatus.preparing);
    expect(speech.downloadProgress, 40);

    tts.pending!.complete(Uint8List(4));
    await pumpEventQueue();
    expect(speech.statusOf('Hello'), SpeechStatus.playing);
    expect(played, hasLength(1));

    playback.complete();
    expect(await done, isTrue);
    expect(speech.statusOf('Hello'), SpeechStatus.idle);
    expect(speech.activeText, isNull);
  });

  test('tapping the same message while preparing stops it', () async {
    final first = speech.toggle('Hello');
    await speech.toggle('Hello');
    expect(speech.status, SpeechStatus.idle);

    tts.pending!.complete(Uint8List(4));
    expect(await first, isTrue);
    expect(played, isEmpty, reason: 'a stopped request is never played');
  });

  test('another message replaces the one being prepared', () async {
    final first = speech.toggle('One');
    final firstPending = tts.pending!;
    unawaited(speech.toggle('Two'));
    expect(speech.activeText, 'Two');

    firstPending.complete(Uint8List(4));
    await first;
    expect(played, isEmpty);
    expect(speech.statusOf('Two'), SpeechStatus.preparing);
  });

  test('plays at the speed set when the message starts', () async {
    rate = 1.25;
    final done = speech.toggle('Hello');
    rate = 0.8; // a change during synthesis applies from the next message
    tts.pending!.complete(Uint8List(4));
    await pumpEventQueue();
    expect(rates, [0.8]);
    playback.complete();
    await done;
  });

  test('a failure returns false and resets', () async {
    tts.error = StateError('no voice');
    expect(await speech.toggle('Hello'), isFalse);
    expect(speech.status, SpeechStatus.idle);
  });
}
