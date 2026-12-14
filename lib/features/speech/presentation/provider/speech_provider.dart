import 'dart:async';
import 'dart:developer';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_ai_assistant/core/services/injection.dart';
import 'package:personal_ai_assistant/features/app_settings/domain/repositories/app_settings_repository.dart';
import 'package:personal_ai_assistant/features/speech/data/tts_data_source.dart';

enum SpeechStatus { idle, preparing, playing }

/// Reads one message aloud at a time. Starting another message, or tapping
/// the same one again, stops the current one.
class SpeechProvider extends ChangeNotifier {
  /// The voice, the speed setting and the player come from [sl] and
  /// audioplayers in the app. Tests pass fakes.
  SpeechProvider({
    TtsDataSource? tts,
    double Function()? playbackRate,
    Future<void> Function(Uint8List wav, double rate)? play,
  }) : _tts = tts ?? sl<TtsDataSource>(),
       _playbackRate =
           playbackRate ??
           (() => sl<AppSettingsRepository>().current.speechRate.playbackRate),
       _play = play {
    if (play == null) {
      _completeSub = _player.onPlayerComplete.listen((_) => _reset());
    }
  }

  final TtsDataSource _tts;

  /// Read when each message starts, so a new setting applies to the next one.
  final double Function() _playbackRate;
  final Future<void> Function(Uint8List wav, double rate)? _play;
  late final AudioPlayer _player = AudioPlayer();
  StreamSubscription<void>? _completeSub;
  bool _disposed = false;

  /// Bumped on every start and stop, so a synthesis that finishes after the
  /// user moved on is not played.
  int _request = 0;

  /// The message being prepared or read, or null.
  String? get activeText => _activeText;
  String? _activeText;

  SpeechStatus get status => _status;
  SpeechStatus _status = SpeechStatus.idle;

  /// Voice download progress (0–100) while the first use downloads it.
  int? get downloadProgress => _downloadProgress;
  int? _downloadProgress;

  SpeechStatus statusOf(String text) =>
      text == _activeText ? _status : SpeechStatus.idle;

  /// Reads [text] aloud, or stops it if it is the message being read.
  /// Returns false when the voice could not be loaded or played.
  Future<bool> toggle(String text) async {
    if (text == _activeText) {
      await stop();
      return true;
    }
    // The new message takes over before any await, so a quick second tap
    // already sees it as the active one.
    final request = ++_request;
    final wasPlaying = _status == SpeechStatus.playing;
    _activeText = text;
    _status = SpeechStatus.preparing;
    _downloadProgress = null;
    _notify();
    try {
      if (wasPlaying && _play == null) await _player.stop();
      final wav = await _tts.synthesizeWav(
        text,
        onProgress: (percent) {
          if (request != _request) return;
          _downloadProgress = percent;
          _notify();
        },
      );
      if (request != _request) return true; // stopped meanwhile
      _downloadProgress = null;
      _status = SpeechStatus.playing;
      _notify();
      final rate = _playbackRate();
      final play = _play;
      if (play != null) {
        await play(wav, rate);
        if (request == _request) _reset();
      } else {
        await _player.play(BytesSource(wav, mimeType: 'audio/wav'));
        // After play: some platforms start playback when the rate is set on
        // a player that hasn't started yet.
        await _player.setPlaybackRate(rate);
      }
      return true;
    } catch (e, s) {
      log('Text-to-speech failed', error: e, stackTrace: s);
      if (request == _request) _reset();
      return false;
    }
  }

  Future<void> stop() async {
    _request++;
    if (_play == null && _status == SpeechStatus.playing) await _player.stop();
    _reset();
  }

  void _reset() {
    if (_activeText == null && _status == SpeechStatus.idle) return;
    _activeText = null;
    _status = SpeechStatus.idle;
    _downloadProgress = null;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _completeSub?.cancel();
    if (_play == null) _player.dispose();
    super.dispose();
  }
}
