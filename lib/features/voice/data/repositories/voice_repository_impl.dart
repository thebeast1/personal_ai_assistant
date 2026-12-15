import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/network/error/failure.dart';
import '../../domain/entities/voice_activity.dart';
import '../../domain/entities/voice_turn_event.dart';
import '../../domain/enums/voice_mode.dart';
import '../../domain/repositories/voice_repository.dart';
import '../data_sources/microphone_data_source.dart';
import '../data_sources/voice_activity_data_source.dart';
import '../data_sources/voice_session_data_source.dart';
import '../data_sources/voice_settings_local_data_source.dart';
import '../mappers/voice_event_mapper.dart';

@LazySingleton(as: VoiceRepository)
class VoiceRepositoryImpl implements VoiceRepository {
  VoiceRepositoryImpl({
    required this.microphone,
    required this.voiceActivity,
    required this.session,
    required this.settings,
  });

  final MicrophoneDataSource microphone;
  final VoiceActivityDataSource voiceActivity;
  final VoiceSessionDataSource session;
  final VoiceSettingsLocalDataSource settings;

  @override
  Future<Either<Failure, Unit>> start({
    required VoiceMode mode,
    void Function(int percent)? onProgress,
  }) async {
    try {
      if (!await microphone.hasPermission()) return Left(MicrophoneFailure());
      await session.open(mode, onProgress: onProgress);
      return const Right(unit);
    } on Object catch (e) {
      return Left(VoiceSetupFailure(error: e.toString()));
    }
  }

  @override
  Stream<VoiceActivity> listen() => voiceActivity.listen(microphone.stream());

  @override
  Stream<VoiceTurnEvent> runTurn(Uint8List pcm) =>
      toVoiceTurnEvents(session.runTurn(pcm));

  @override
  Future<Either<Failure, Unit>> interrupt() => _guard(session.interrupt);

  @override
  Future<Either<Failure, Unit>> end() => _guard(session.close);

  @override
  VoiceMode get savedMode => settings.read();

  @override
  Future<Either<Failure, Unit>> saveMode(VoiceMode mode) async {
    try {
      await settings.save(mode);
      return const Right(unit);
    } on Object {
      return Left(CacheFailure());
    }
  }

  static Future<Either<Failure, Unit>> _guard(
    Future<void> Function() action,
  ) async {
    try {
      await action();
      return const Right(unit);
    } on Object catch (e) {
      return Left(VoiceSetupFailure(error: e.toString()));
    }
  }
}
