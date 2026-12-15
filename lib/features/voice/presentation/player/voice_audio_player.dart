import 'dart:async';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

/// Plays voice mode's reply clips one at a time: [play] completes when the
/// clip has finished, or when [stop] cuts it off.
class VoiceAudioPlayer {
  final _player = AudioPlayer();
  StreamSubscription<void>? _completeSub;
  Completer<void>? _current;

  Future<void> play(Uint8List wav, double rate) async {
    _completeSub ??= _player.onPlayerComplete.listen((_) => _finish());
    final done = _current = Completer<void>();
    await _player.play(BytesSource(wav, mimeType: 'audio/wav'));
    // After play: some platforms start playback when the rate is set on a
    // player that hasn't started yet.
    await _player.setPlaybackRate(rate);
    return done.future;
  }

  Future<void> stop() async {
    await _player.stop();
    _finish();
  }

  void _finish() {
    final current = _current;
    _current = null;
    if (current != null && !current.isCompleted) current.complete();
  }

  Future<void> dispose() async {
    _finish();
    await _completeSub?.cancel();
    await _player.dispose();
  }
}
