import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:personal_ai_assistant/features/chat/presentation/provider/chat_composer_provider.dart';
import 'package:personal_ai_assistant/features/speech/data/stt_data_source.dart';

class _FakeStt implements SttDataSource {
  final calls = <String>[];
  Completer<String> result = Completer<String>();

  @override
  Future<String> transcribeWav(
    Uint8List wav, {
    required String language,
    void Function(int percent)? onProgress,
  }) {
    calls.add(language);
    onProgress?.call(25);
    return result.future;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeStt stt;
  late ChatComposerProvider composer;

  setUp(() async {
    // The provider makes an AudioRecorder, which talks to the native plugin.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('com.llfbandit.record/messages'),
          (_) async => null,
        );
    stt = _FakeStt();
    composer = ChatComposerProvider(stt: stt);
    await composer.updateAudio(XFile.fromData(Uint8List(10)));
  });

  tearDown(() => composer.dispose());

  test('replaces the recording with its words after the typed text', () async {
    composer.textController.text = 'Note:';
    final done = composer.transcribeAudio(language: 'ar');
    expect(composer.isTranscribing, isTrue);
    expect(composer.transcribeProgress, 25);

    stt.result.complete(' مرحبا ');
    expect(await done, isTrue);
    expect(stt.calls, ['ar']);
    expect(composer.textController.text, 'Note: مرحبا');
    expect(composer.audioBytes, isNull);
    expect(composer.isTranscribing, isFalse);
  });

  test('keeps the recording when transcription fails', () async {
    final done = composer.transcribeAudio(language: 'en');
    stt.result.completeError(StateError('no model'));
    expect(await done, isFalse);
    expect(composer.audioBytes, isNotNull);
    expect(composer.isTranscribing, isFalse);
  });

  test('a recording deleted meanwhile is not replaced', () async {
    final done = composer.transcribeAudio(language: 'en');
    composer.clearAudio();
    stt.result.complete('hello');
    await done;
    expect(composer.textController.text, isEmpty);
  });
}
