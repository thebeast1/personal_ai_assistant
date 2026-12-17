import 'dart:typed_data';

import 'package:injectable/injectable.dart';
import 'package:record/record.dart';

/// The microphone as a live stream, for voice mode.
abstract class MicrophoneDataSource {
  Future<bool> hasPermission();

  /// 16 kHz mono 16-bit PCM as it is recorded. Cancelling the subscription
  /// stops the recorder.
  Stream<Uint8List> stream();
}

@LazySingleton(as: MicrophoneDataSource)
class MicrophoneDataSourceImpl implements MicrophoneDataSource {
  MicrophoneDataSourceImpl({@ignoreParam AudioRecorder? recorder})
    : _recorder = recorder ?? AudioRecorder();

  final AudioRecorder _recorder;

  static const _config = RecordConfig(
    encoder: AudioEncoder.pcm16bits,
    sampleRate: 16000,
    numChannels: 1,
    echoCancel: true,
    noiseSuppress: true,
    autoGain: true,
  );

  @override
  Future<bool> hasPermission() => _recorder.hasPermission();

  @override
  Stream<Uint8List> stream() async* {
    try {
      yield* await _recorder.startStream(_config);
    } finally {
      await _recorder.stop();
    }
  }
}
