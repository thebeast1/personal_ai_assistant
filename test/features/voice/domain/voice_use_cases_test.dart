import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_ai_assistant/core/network/error/failure.dart';
import 'package:personal_ai_assistant/core/use_cases/use_cases.dart';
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

class _FakeVoiceRepository implements VoiceRepository {
  final calls = <String>[];
  VoiceMode? startedMode;
  void Function(int percent)? startedProgress;
  Uint8List? turnPcm;
  VoiceMode? savedTo;
  final activity = Stream<VoiceActivity>.value(const SpeechStarted());
  final turn = Stream<VoiceTurnEvent>.value(const VoiceReplyText('hi'));
  final Either<Failure, Unit> result = Left(CacheFailure());

  @override
  Future<Either<Failure, Unit>> start({
    required VoiceMode mode,
    void Function(int percent)? onProgress,
  }) async {
    calls.add('start');
    startedMode = mode;
    startedProgress = onProgress;
    return result;
  }

  @override
  Stream<VoiceActivity> listen() {
    calls.add('listen');
    return activity;
  }

  @override
  Stream<VoiceTurnEvent> runTurn(Uint8List pcm) {
    calls.add('runTurn');
    turnPcm = pcm;
    return turn;
  }

  @override
  Future<Either<Failure, Unit>> interrupt() async {
    calls.add('interrupt');
    return result;
  }

  @override
  Future<Either<Failure, Unit>> end() async {
    calls.add('end');
    return result;
  }

  @override
  VoiceMode get savedMode => VoiceMode.practice;

  @override
  Future<Either<Failure, Unit>> saveMode(VoiceMode mode) async {
    calls.add('saveMode');
    savedTo = mode;
    return result;
  }
}

void main() {
  late _FakeVoiceRepository repo;

  setUp(() => repo = _FakeVoiceRepository());

  test('start forwards the mode and progress callback', () async {
    void progress(int _) {}
    final result = await StartVoiceSessionUseCase(voiceRepository: repo)(
      StartVoiceParams(mode: VoiceMode.practice, onProgress: progress),
    );
    expect(repo.startedMode, VoiceMode.practice);
    expect(repo.startedProgress, same(progress));
    expect(result, same(repo.result));
  });

  test('listen returns the repository stream', () {
    expect(ListenUseCase(voiceRepository: repo)(), same(repo.activity));
  });

  test('run turn passes the same pcm', () {
    final pcm = Uint8List.fromList([1, 2, 3, 4]);
    expect(RunVoiceTurnUseCase(voiceRepository: repo)(pcm), same(repo.turn));
    expect(repo.turnPcm, same(pcm));
  });

  test('interrupt and end forward', () async {
    expect(
      await InterruptVoiceTurnUseCase(voiceRepository: repo)(const NoParams()),
      same(repo.result),
    );
    expect(
      await EndVoiceSessionUseCase(voiceRepository: repo)(const NoParams()),
      same(repo.result),
    );
    expect(repo.calls, ['interrupt', 'end']);
  });

  test('get and change the saved mode', () async {
    expect(GetVoiceModeUseCase(voiceRepository: repo)(), VoiceMode.practice);
    expect(
      await ChangeVoiceModeUseCase(voiceRepository: repo)(VoiceMode.practice),
      same(repo.result),
    );
    expect(repo.savedTo, VoiceMode.practice);
  });
}
