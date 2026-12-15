import 'dart:async';
import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_ai_assistant/core/network/error/failure.dart';
import 'package:personal_ai_assistant/features/voice/domain/entities/voice_activity.dart';
import 'package:personal_ai_assistant/features/voice/domain/entities/voice_turn_event.dart';
import 'package:personal_ai_assistant/features/voice/domain/enums/voice_mode.dart';
import 'package:personal_ai_assistant/features/voice/domain/repositories/voice_repository.dart';
import 'package:personal_ai_assistant/features/voice/domain/use_cases/change_voice_mode_use_case.dart';
import 'package:personal_ai_assistant/features/voice/domain/use_cases/end_voice_session_use_case.dart';
import 'package:personal_ai_assistant/features/voice/domain/use_cases/get_voice_mode_use_case.dart';
import 'package:personal_ai_assistant/features/voice/domain/use_cases/interrupt_voice_turn_use_case.dart';
import 'package:personal_ai_assistant/features/voice/domain/use_cases/listen_use_case.dart';
import 'package:personal_ai_assistant/features/voice/domain/use_cases/run_voice_turn_use_case.dart';
import 'package:personal_ai_assistant/features/voice/domain/use_cases/start_voice_session_use_case.dart';
import 'package:personal_ai_assistant/features/voice/presentation/provider/voice_provider.dart';

class _Repo implements VoiceRepository {
  final calls = <String>[];
  Completer<Either<Failure, Unit>> startResult = Completer();
  VoiceMode? startedIn;
  VoiceMode saved = VoiceMode.conversation;
  StreamController<VoiceActivity>? mic;
  StreamController<VoiceTurnEvent>? turn;
  Uint8List? turnPcm;
  int listens = 0;

  bool get micOn => mic != null && mic!.hasListener;

  @override
  Future<Either<Failure, Unit>> start({
    required VoiceMode mode,
    void Function(int percent)? onProgress,
  }) {
    calls.add('start');
    startedIn = mode;
    return startResult.future;
  }

  @override
  Stream<VoiceActivity> listen() {
    listens++;
    mic = StreamController<VoiceActivity>();
    return mic!.stream;
  }

  @override
  Stream<VoiceTurnEvent> runTurn(Uint8List pcm) {
    calls.add('runTurn');
    turnPcm = pcm;
    turn = StreamController<VoiceTurnEvent>();
    return turn!.stream;
  }

  /// Like the real VoiceSession: the turn ends with an interrupted event
  /// before interrupt() returns.
  @override
  Future<Either<Failure, Unit>> interrupt() async {
    calls.add('interrupt');
    final turn = this.turn;
    if (turn != null && !turn.isClosed) {
      turn.add(const VoiceTurnEnded(interrupted: true));
      unawaited(turn.close());
      await Future<void>.delayed(Duration.zero);
    }
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> end() async {
    calls.add('end');
    return const Right(unit);
  }

  @override
  VoiceMode get savedMode => saved;

  @override
  Future<Either<Failure, Unit>> saveMode(VoiceMode mode) async {
    calls.add('saveMode');
    saved = mode;
    return const Right(unit);
  }
}

/// A player whose clips finish when the test says so.
class _Player {
  final played = <(Uint8List, double)>[];
  final _pending = <Completer<void>>[];
  int stops = 0;

  Future<void> play(Uint8List wav, double rate) {
    played.add((wav, rate));
    final done = Completer<void>();
    _pending.add(done);
    return done.future;
  }

  Future<void> stop() async {
    stops++;
    for (final c in _pending) {
      if (!c.isCompleted) c.complete();
    }
    _pending.clear();
  }

  void finishCurrent() => _pending.removeAt(0).complete();
}

void main() {
  late _Repo repo;
  late _Player player;
  late VoiceProvider provider;

  VoiceProvider build() => VoiceProvider(
    startSession: StartVoiceSessionUseCase(voiceRepository: repo),
    listen: ListenUseCase(voiceRepository: repo),
    runTurn: RunVoiceTurnUseCase(voiceRepository: repo),
    interruptTurn: InterruptVoiceTurnUseCase(voiceRepository: repo),
    endSession: EndVoiceSessionUseCase(voiceRepository: repo),
    getMode: GetVoiceModeUseCase(voiceRepository: repo),
    changeMode: ChangeVoiceModeUseCase(voiceRepository: repo),
    playbackRate: () => 1.25,
    play: player.play,
    stopPlayback: player.stop,
  );

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  Future<void> listening() async {
    final starting = provider.start();
    repo.startResult.complete(const Right(unit));
    await starting;
  }

  Future<void> speak() async {
    repo.mic!.add(SpeechEnded(Uint8List.fromList([7, 7])));
    await settle();
  }

  Uint8List pcm(int n) => Uint8List.fromList(List.filled(n, 1));

  setUp(() {
    repo = _Repo();
    player = _Player();
    provider = build();
  });

  test('start goes preparing then listening', () async {
    repo.saved = VoiceMode.practice;
    provider = build();
    final starting = provider.start();
    expect(provider.status, VoiceStatus.preparing);
    repo.startResult.complete(const Right(unit));
    await starting;
    expect(provider.status, VoiceStatus.listening);
    expect(repo.startedIn, VoiceMode.practice);
    expect(repo.micOn, isTrue);
  });

  test('start failure returns to idle with the failure', () async {
    final starting = provider.start();
    repo.startResult.complete(Left(MicrophoneFailure()));
    await starting;
    expect(provider.status, VoiceStatus.idle);
    expect(provider.failure, isA<MicrophoneFailure>());
    expect(repo.listens, 0);
  });

  test('speech end stops listening and starts a turn', () async {
    await listening();
    await speak();
    expect(provider.status, VoiceStatus.thinking);
    expect(repo.micOn, isFalse);
    expect(repo.turnPcm, [7, 7]);
  });

  test('ignores speech outside listening', () async {
    await listening();
    final staleMic = repo.mic!;
    await speak();
    expect(() => staleMic.add(SpeechEnded(pcm(2))), returnsNormally);
    await settle();
    expect(repo.calls.where((c) => c == 'runTurn'), hasLength(1));
  });

  test('reply text builds captions', () async {
    await listening();
    await speak();
    repo.turn!
      ..add(const VoiceReplyText('Oh nice, '))
      ..add(const VoiceReplyText('you went!'));
    await settle();
    expect(provider.captions, 'Oh nice, you went!');
  });

  test('audio chunks play in order at the saved rate', () async {
    await listening();
    await speak();
    repo.turn!
      ..add(VoiceReplyAudio(pcm(4), sampleRate: 24000, isFinal: false))
      ..add(VoiceReplyAudio(pcm(6), sampleRate: 24000, isFinal: false));
    await settle();
    expect(provider.status, VoiceStatus.speaking);
    expect(player.played, hasLength(1));
    expect(player.played.first.$2, 1.25);
    player.finishCurrent();
    await settle();
    expect(player.played, hasLength(2));
    expect(player.played[0].$1.length, 44 + 4);
    expect(player.played[1].$1.length, 44 + 6);
  });

  test('turn end after playback returns to listening', () async {
    await listening();
    await speak();
    repo.turn!
      ..add(VoiceReplyAudio(pcm(4), sampleRate: 24000, isFinal: false))
      ..add(VoiceReplyAudio(Uint8List(0), sampleRate: 24000, isFinal: true))
      ..add(const VoiceTurnEnded(interrupted: false));
    await repo.turn!.close();
    await settle();
    expect(provider.status, VoiceStatus.speaking);
    expect(player.played, hasLength(1), reason: 'the empty final marker');
    player.finishCurrent();
    await settle();
    expect(provider.status, VoiceStatus.listening);
    expect(repo.micOn, isTrue);
  });

  test('empty reply returns to listening', () async {
    await listening();
    await speak();
    repo.turn!.add(const VoiceTurnEnded(interrupted: false));
    await repo.turn!.close();
    await settle();
    expect(provider.status, VoiceStatus.listening);
    expect(repo.listens, 2);
  });

  test('turn error clears queue and listens again', () async {
    await listening();
    await speak();
    repo.turn!
      ..add(VoiceReplyAudio(pcm(4), sampleRate: 24000, isFinal: false))
      ..add(VoiceReplyAudio(pcm(4), sampleRate: 24000, isFinal: false))
      ..addError(StateError('engine'));
    await settle();
    expect(player.stops, 1);
    expect(provider.failure, isNotNull);
    expect(provider.status, VoiceStatus.listening);
    expect(player.played, hasLength(1));
  });

  test('interrupt while speaking stops playback and listens', () async {
    await listening();
    await speak();
    repo.turn!.add(VoiceReplyAudio(pcm(4), sampleRate: 24000, isFinal: false));
    await settle();
    await provider.interrupt();
    expect(repo.calls, contains('interrupt'));
    expect(player.stops, 1);
    expect(provider.status, VoiceStatus.listening);
    expect(repo.micOn, isTrue);
  });

  test('end during thinking interrupts and closes', () async {
    await listening();
    await speak();
    await provider.end();
    expect(repo.calls, containsAllInOrder(['interrupt', 'end']));
    expect(provider.status, VoiceStatus.idle);
    expect(repo.micOn, isFalse);
    expect(repo.turn!.hasListener, isFalse);
  });

  test('end while preparing never listens', () async {
    final starting = provider.start();
    await provider.end();
    repo.startResult.complete(const Right(unit));
    await starting;
    expect(provider.status, VoiceStatus.idle);
    expect(repo.listens, 0);
    expect(
      repo.calls.where((c) => c == 'end'),
      hasLength(2),
      reason: 'a session that opened after End is closed again',
    );
  });

  test('setMode only while listening', () async {
    await listening();
    await speak();
    await provider.setMode(VoiceMode.practice);
    expect(repo.calls, isNot(contains('saveMode')));

    repo.turn!.add(const VoiceTurnEnded(interrupted: false));
    await repo.turn!.close();
    await settle();
    repo.startResult = Completer()..complete(const Right(unit));
    await provider.setMode(VoiceMode.practice);
    expect(repo.saved, VoiceMode.practice);
    expect(provider.mode, VoiceMode.practice);
    expect(repo.startedIn, VoiceMode.practice);
    expect(provider.status, VoiceStatus.listening);
  });

  test('Stop while thinking opens the mic only once', () async {
    await listening();
    await speak();
    await provider.interrupt();
    await settle();
    expect(repo.listens, 2);
    expect(provider.status, VoiceStatus.listening);
  });

  test('a double tap on Stop opens the mic only once', () async {
    await listening();
    await speak();
    await Future.wait([provider.interrupt(), provider.interrupt()]);
    await settle();
    expect(repo.listens, 2);
  });

  test('a playback error shows the error and listens again', () async {
    provider = VoiceProvider(
      startSession: StartVoiceSessionUseCase(voiceRepository: repo),
      listen: ListenUseCase(voiceRepository: repo),
      runTurn: RunVoiceTurnUseCase(voiceRepository: repo),
      interruptTurn: InterruptVoiceTurnUseCase(voiceRepository: repo),
      endSession: EndVoiceSessionUseCase(voiceRepository: repo),
      getMode: GetVoiceModeUseCase(voiceRepository: repo),
      changeMode: ChangeVoiceModeUseCase(voiceRepository: repo),
      playbackRate: () => 1,
      play: (_, _) async => throw StateError('decoder'),
      stopPlayback: () async {},
    );
    await listening();
    await speak();
    repo.turn!
      ..add(VoiceReplyAudio(pcm(4), sampleRate: 24000, isFinal: false))
      ..add(const VoiceTurnEnded(interrupted: false));
    await settle();
    await settle();
    expect(provider.failure, isNotNull);
    expect(provider.status, VoiceStatus.listening);
  });

  test(
    'closing the screen mid-answer releases playback after End stops it',
    () async {
      final order = <String>[];
      provider = VoiceProvider(
        startSession: StartVoiceSessionUseCase(voiceRepository: repo),
        listen: ListenUseCase(voiceRepository: repo),
        runTurn: RunVoiceTurnUseCase(voiceRepository: repo),
        interruptTurn: InterruptVoiceTurnUseCase(voiceRepository: repo),
        endSession: EndVoiceSessionUseCase(voiceRepository: repo),
        getMode: GetVoiceModeUseCase(voiceRepository: repo),
        changeMode: ChangeVoiceModeUseCase(voiceRepository: repo),
        playbackRate: () => 1,
        play: (_, _) => Completer<void>().future,
        stopPlayback: () async => order.add('stop'),
        releasePlayback: () async => order.add('release'),
      );
      await listening();
      await speak();
      repo.turn!.add(
        VoiceReplyAudio(pcm(4), sampleRate: 24000, isFinal: false),
      );
      await settle();

      unawaited(provider.end());
      provider.dispose();
      await settle();
      await settle();

      expect(order, ['stop', 'release']);
    },
  );
}
