import 'dart:async';
import 'dart:developer';

import 'package:flutter/foundation.dart';

import '../../../../core/network/error/failure.dart';
import '../../../../core/services/injection.dart';
import '../../../../core/use_cases/use_cases.dart';
import '../../../../core/utils/pcm_wav.dart';
import '../../../app_settings/domain/repositories/app_settings_repository.dart';
import '../../domain/entities/voice_activity.dart';
import '../../domain/entities/voice_turn_event.dart';
import '../../domain/enums/voice_mode.dart';
import '../../domain/use_cases/change_voice_mode_use_case.dart';
import '../../domain/use_cases/end_voice_session_use_case.dart';
import '../../domain/use_cases/get_voice_mode_use_case.dart';
import '../../domain/use_cases/interrupt_voice_turn_use_case.dart';
import '../../domain/use_cases/listen_use_case.dart';
import '../../domain/use_cases/run_voice_turn_use_case.dart';
import '../../domain/use_cases/start_voice_session_use_case.dart';
import '../player/voice_audio_player.dart';

enum VoiceStatus { idle, preparing, listening, thinking, speaking }

/// Runs a voice conversation: listen until the user stops talking, let
/// Khadeja answer aloud, listen again. The microphone is off from the end of
/// what the user said until the last piece of her answer has played, so she
/// never hears herself.
class VoiceProvider extends ChangeNotifier {
  /// Use cases come from [sl] and playback from [VoiceAudioPlayer] in the
  /// app. Tests pass fakes.
  VoiceProvider({
    StartVoiceSessionUseCase? startSession,
    ListenUseCase? listen,
    RunVoiceTurnUseCase? runTurn,
    InterruptVoiceTurnUseCase? interruptTurn,
    EndVoiceSessionUseCase? endSession,
    GetVoiceModeUseCase? getMode,
    ChangeVoiceModeUseCase? changeMode,
    double Function()? playbackRate,
    Future<void> Function(Uint8List wav, double rate)? play,
    Future<void> Function()? stopPlayback,
    Future<void> Function()? releasePlayback,
  }) : _startSessionArg = startSession,
       _listenArg = listen,
       _runTurnArg = runTurn,
       _interruptTurnArg = interruptTurn,
       _endSessionArg = endSession,
       _getModeArg = getMode,
       _changeModeArg = changeMode,
       _playbackRate =
           playbackRate ??
           (() => sl<AppSettingsRepository>().current.speechRate.playbackRate),
       _playArg = play,
       _stopPlaybackArg = stopPlayback,
       _releasePlaybackArg = releasePlayback;

  // Looked up on first use, so a subclass that overrides the public methods
  // (a test double) needs nothing registered.
  final StartVoiceSessionUseCase? _startSessionArg;
  final ListenUseCase? _listenArg;
  final RunVoiceTurnUseCase? _runTurnArg;
  final InterruptVoiceTurnUseCase? _interruptTurnArg;
  final EndVoiceSessionUseCase? _endSessionArg;
  final GetVoiceModeUseCase? _getModeArg;
  final ChangeVoiceModeUseCase? _changeModeArg;
  final Future<void> Function(Uint8List wav, double rate)? _playArg;
  final Future<void> Function()? _stopPlaybackArg;

  late final StartVoiceSessionUseCase _startSession = _startSessionArg ?? sl();
  late final ListenUseCase _listenUseCase = _listenArg ?? sl();
  late final RunVoiceTurnUseCase _runTurn = _runTurnArg ?? sl();
  late final InterruptVoiceTurnUseCase _interruptTurn =
      _interruptTurnArg ?? sl();
  late final EndVoiceSessionUseCase _endSession = _endSessionArg ?? sl();
  late final ChangeVoiceModeUseCase _changeMode = _changeModeArg ?? sl();
  late final Future<void> Function(Uint8List wav, double rate) _play =
      _playArg ?? _player.play;
  late final Future<void> Function() _stopPlayback =
      _stopPlaybackArg ?? _player.stop;
  late final VoiceAudioPlayer _player = _ownPlayer = VoiceAudioPlayer();

  final double Function() _playbackRate;
  final Future<void> Function()? _releasePlaybackArg;
  VoiceAudioPlayer? _ownPlayer;

  /// The End in progress, so playback is released only once it has stopped.
  Future<void>? _ending;

  VoiceStatus get status => _status;
  VoiceStatus _status = VoiceStatus.idle;

  VoiceMode get mode => _mode;
  late VoiceMode _mode = (_getModeArg ?? sl<GetVoiceModeUseCase>())();

  /// Voice download progress (0–100) while the first use downloads it.
  int? get downloadProgress => _downloadProgress;
  int? _downloadProgress;

  /// Khadeja's current answer, as it streams.
  String get captions => _captions;
  String _captions = '';

  /// What went wrong last; cleared when the next turn starts.
  Failure? get failure => _failure;
  Failure? _failure;

  /// Bumped by [start] and [end], so a start that finishes after End does
  /// nothing.
  int _session = 0;

  /// Bumped when a turn starts or is abandoned, so its late events and
  /// clips are ignored.
  int _turn = 0;

  StreamSubscription<VoiceActivity>? _listenSub;
  StreamSubscription<VoiceTurnEvent>? _turnSub;
  final _queue = <Uint8List>[];
  bool _playing = false;
  bool _turnDone = false;
  bool _disposed = false;
  bool _interrupting = false;

  Future<void> start() async {
    final session = ++_session;
    _status = VoiceStatus.preparing;
    _failure = null;
    _downloadProgress = null;
    _notify();
    final result = await _startSession(
      StartVoiceParams(
        mode: _mode,
        onProgress: (percent) {
          if (session != _session) return;
          _downloadProgress = percent;
          _notify();
        },
      ),
    );
    if (session != _session) {
      // Ended while preparing: close what has just opened.
      if (result.isRight()) await _endSession(const NoParams());
      return;
    }
    result.fold((failure) {
      _failure = failure;
      _status = VoiceStatus.idle;
      _downloadProgress = null;
      _notify();
    }, (_) => _listen());
  }

  Future<void> interrupt() async {
    if (_interrupting || !_answering) return;
    _interrupting = true;
    try {
      // Drop the turn first: the session ends it with an event of its own
      // while interrupting, which must not count as a finished answer.
      await _abandonTurn();
      await _interruptTurn(const NoParams());
      if (!_disposed) _listen();
    } finally {
      _interrupting = false;
    }
  }

  Future<void> end() => _ending = _end();

  Future<void> _end() async {
    _session++;
    final answering = _answering;
    await _stopListening();
    await _abandonTurn();
    if (answering) await _interruptTurn(const NoParams());
    await _endSession(const NoParams());
    _status = VoiceStatus.idle;
    _downloadProgress = null;
    _notify();
  }

  /// Switches mode while listening: saves it and starts a new conversation.
  Future<void> setMode(VoiceMode mode) async {
    if (_status != VoiceStatus.listening || mode == _mode) return;
    await _changeMode(mode);
    _mode = mode;
    await end();
    await start();
  }

  bool get _answering =>
      _status == VoiceStatus.thinking || _status == VoiceStatus.speaking;

  /// Opens the mic, unless it is already open.
  void _listen() {
    if (_listenSub != null || _disposed) return;
    _status = VoiceStatus.listening;
    _downloadProgress = null;
    _notify();
    _listenSub = _listenUseCase().listen(
      (activity) {
        if (_status != VoiceStatus.listening) return;
        if (activity case SpeechEnded(:final pcm)) _startTurn(pcm);
      },
      onError: (Object e, StackTrace s) {
        log('Voice mode stopped listening', error: e, stackTrace: s);
        _listenSub = null;
        _failure = VoiceSetupFailure(error: e.toString());
        _status = VoiceStatus.idle;
        _notify();
      },
    );
  }

  Future<void> _stopListening() async {
    final sub = _listenSub;
    _listenSub = null;
    await sub?.cancel();
  }

  void _startTurn(Uint8List pcm) {
    final turn = ++_turn;
    unawaited(_stopListening());
    _status = VoiceStatus.thinking;
    _captions = '';
    _failure = null;
    _turnDone = false;
    _notify();
    _turnSub = _runTurn(pcm).listen(
      (event) {
        if (turn != _turn) return;
        switch (event) {
          case VoiceReplyText(:final text):
            _captions += text;
            _notify();
          case VoiceReplyAudio(:final pcm, :final sampleRate)
              when pcm.isNotEmpty:
            _queue.add(pcmToWav(pcm, sampleRate: sampleRate));
            if (_status == VoiceStatus.thinking) {
              _status = VoiceStatus.speaking;
              _notify();
            }
            unawaited(_playQueue(turn));
          case VoiceTurnEnded():
            _endTurn(turn);
          case VoiceReplyAudio():
            break;
        }
      },
      onError: (Object e, StackTrace s) async {
        if (turn != _turn) return;
        log('Voice turn failed', error: e, stackTrace: s);
        _failure = VoiceSetupFailure(error: e.toString());
        await _abandonTurn();
        _listen();
      },
      onDone: () => _endTurn(turn),
    );
  }

  void _endTurn(int turn) {
    if (turn != _turn || _turnDone) return;
    _turnDone = true;
    _listenWhenPlayed(turn);
  }

  Future<void> _playQueue(int turn) async {
    if (_playing) return;
    _playing = true;
    try {
      while (_queue.isNotEmpty && turn == _turn) {
        await _play(_queue.removeAt(0), _playbackRate());
      }
    } catch (e, s) {
      if (turn != _turn) return;
      log('Voice reply playback failed', error: e, stackTrace: s);
      _failure = VoiceSetupFailure(error: e.toString());
      // Drop the turn before stopping the session, as interrupt() does.
      await _abandonTurn();
      unawaited(_interruptTurn(const NoParams()));
      _listen();
      return;
    }
    if (turn != _turn) return;
    _playing = false;
    _listenWhenPlayed(turn);
  }

  void _listenWhenPlayed(int turn) {
    if (turn != _turn || !_turnDone || _playing || _queue.isNotEmpty) return;
    _turnSub = null;
    _turn++;
    _listen();
  }

  /// Drops the current turn: its events, its queued clips and what plays.
  Future<void> _abandonTurn() async {
    _turn++;
    final sub = _turnSub;
    _turnSub = null;
    _queue.clear();
    final wasPlaying = _playing;
    _playing = false;
    unawaited(sub?.cancel());
    if (wasPlaying || _status == VoiceStatus.speaking) await _stopPlayback();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _session++;
    _turn++;
    _queue.clear();
    unawaited(_listenSub?.cancel());
    unawaited(_turnSub?.cancel());
    final release = _releasePlaybackArg ?? () async => _ownPlayer?.dispose();
    // An End still stopping playback must finish before the player goes.
    unawaited((_ending ?? Future<void>.value()).whenComplete(release));
    super.dispose();
  }
}
