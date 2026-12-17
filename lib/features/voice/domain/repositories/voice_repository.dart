import 'dart:typed_data';

import 'package:dartz/dartz.dart';

import '../../../../core/network/error/failure.dart';
import '../entities/voice_activity.dart';
import '../entities/voice_turn_event.dart';
import '../enums/voice_mode.dart';

abstract class VoiceRepository {
  /// Checks the microphone permission, gets the voice ready (downloading it
  /// the first time, reported through [onProgress]) and opens a conversation
  /// in [mode].
  Future<Either<Failure, Unit>> start({
    required VoiceMode mode,
    void Function(int percent)? onProgress,
  });

  /// Starts the microphone. Cancelling the subscription stops it.
  Stream<VoiceActivity> listen();

  /// Answers what the user said ([pcm], 16 kHz mono 16-bit). Errors come
  /// through the stream.
  Stream<VoiceTurnEvent> runTurn(Uint8List pcm);

  /// Cuts the current answer short.
  Future<Either<Failure, Unit>> interrupt();

  /// Closes the conversation. Safe to call more than once.
  Future<Either<Failure, Unit>> end();

  /// The mode used last time.
  VoiceMode get savedMode;

  Future<Either<Failure, Unit>> saveMode(VoiceMode mode);
}
