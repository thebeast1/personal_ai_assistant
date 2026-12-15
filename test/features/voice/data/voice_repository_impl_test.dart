import 'dart:typed_data';

import 'package:flutter_edge_ai_speech/flutter_edge_ai_speech.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_ai_assistant/core/network/error/failure.dart';
import 'package:personal_ai_assistant/features/voice/data/data_sources/microphone_data_source.dart';
import 'package:personal_ai_assistant/features/voice/data/data_sources/voice_activity_data_source.dart';
import 'package:personal_ai_assistant/features/voice/data/data_sources/voice_session_data_source.dart';
import 'package:personal_ai_assistant/features/voice/data/data_sources/voice_settings_local_data_source.dart';
import 'package:personal_ai_assistant/features/voice/data/repositories/voice_repository_impl.dart';
import 'package:personal_ai_assistant/features/voice/domain/entities/voice_activity.dart';
import 'package:personal_ai_assistant/features/voice/domain/entities/voice_turn_event.dart';
import 'package:personal_ai_assistant/features/voice/domain/enums/voice_mode.dart';

class _Mic implements MicrophoneDataSource {
  bool permission = true;
  final pcm = Stream<Uint8List>.value(Uint8List(4));

  @override
  Future<bool> hasPermission() async => permission;

  @override
  Stream<Uint8List> stream() => pcm;
}

class _Vad implements VoiceActivityDataSource {
  Stream<Uint8List>? heard;

  @override
  Stream<VoiceActivity> listen(Stream<Uint8List> pcm) {
    heard = pcm;
    return Stream.value(const SpeechStarted());
  }
}

class _Session implements VoiceSessionDataSource {
  Object? openError;
  Object? closeError;
  VoiceMode? openedIn;
  int closes = 0;

  @override
  Future<void> open(VoiceMode mode, {void Function(int)? onProgress}) async {
    if (openError case final e?) throw e;
    openedIn = mode;
  }

  @override
  Stream<VoiceEvent> runTurn(Uint8List pcm) =>
      Stream.value(const VoiceReplyTextEvent('Hi'));

  @override
  Future<void> interrupt() async {}

  @override
  Future<void> close() async {
    closes++;
    if (closeError case final e?) throw e;
  }
}

class _Settings implements VoiceSettingsLocalDataSource {
  VoiceMode mode = VoiceMode.practice;
  bool failSave = false;

  @override
  VoiceMode read() => mode;

  @override
  Future<void> save(VoiceMode mode) async {
    if (failSave) throw Exception('disk full');
    this.mode = mode;
  }
}

void main() {
  late _Mic mic;
  late _Vad vad;
  late _Session session;
  late _Settings settings;
  late VoiceRepositoryImpl repo;

  setUp(() {
    mic = _Mic();
    vad = _Vad();
    session = _Session();
    settings = _Settings();
    repo = VoiceRepositoryImpl(
      microphone: mic,
      voiceActivity: vad,
      session: session,
      settings: settings,
    );
  });

  test('start without the mic permission is a MicrophoneFailure', () async {
    mic.permission = false;
    final result = await repo.start(mode: VoiceMode.conversation);
    expect(result.fold((f) => f, (_) => null), isA<MicrophoneFailure>());
    expect(session.openedIn, isNull);
  });

  test('start opens the session in the mode', () async {
    final result = await repo.start(mode: VoiceMode.practice);
    expect(result.isRight(), isTrue);
    expect(session.openedIn, VoiceMode.practice);
  });

  test('a failed open is a VoiceSetupFailure with the error', () async {
    session.openError = Exception('no space');
    final result = await repo.start(mode: VoiceMode.conversation);
    final failure = result.fold((f) => f, (_) => null);
    expect(failure, isA<VoiceSetupFailure>());
    expect(failure!.message, contains('no space'));
  });

  test('listen runs the detector over the mic', () async {
    expect(await repo.listen().toList(), [isA<SpeechStarted>()]);
    expect(vad.heard, same(mic.pcm));
  });

  test('runTurn maps the session events', () async {
    final events = await repo.runTurn(Uint8List(2)).toList();
    expect((events.single as VoiceReplyText).text, 'Hi');
  });

  test('end can be called twice and reports a failing close', () async {
    expect((await repo.end()).isRight(), isTrue);
    session.closeError = Exception('boom');
    final failure = (await repo.end()).fold((f) => f, (_) => null);
    expect(failure, isA<VoiceSetupFailure>());
    expect(session.closes, 2);
  });

  test('the saved mode reads and saves through the settings', () async {
    expect(repo.savedMode, VoiceMode.practice);
    expect((await repo.saveMode(VoiceMode.conversation)).isRight(), isTrue);
    expect(settings.mode, VoiceMode.conversation);
  });

  test('a failed save is a CacheFailure', () async {
    settings.failSave = true;
    final failure = (await repo.saveMode(VoiceMode.conversation)).fold(
      (f) => f,
      (_) => null,
    );
    expect(failure, isA<CacheFailure>());
  });
}
