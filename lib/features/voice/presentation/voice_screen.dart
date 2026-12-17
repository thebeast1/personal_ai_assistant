import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../core/localization/app_strings.dart';
import '../../../core/network/error/failure.dart';
import 'provider/voice_provider.dart';
import 'widgets/voice_captions.dart';
import 'widgets/voice_controls.dart';
import 'widgets/voice_mode_switch.dart';
import 'widgets/voice_orb.dart';

/// Hands-free conversation with Khadeja. Starts listening when it opens;
/// closing it, or the app going to the background, ends voice mode.
class VoiceScreen extends StatefulWidget {
  const VoiceScreen({super.key, this.create, this.setAwake});

  /// Makes the provider; tests pass a fake.
  final VoiceProvider Function()? create;

  /// Keeps the screen on (or lets it sleep); tests pass a fake.
  final Future<void> Function(bool on)? setAwake;

  @override
  State<VoiceScreen> createState() => _VoiceScreenState();
}

class _VoiceScreenState extends State<VoiceScreen> with WidgetsBindingObserver {
  late final VoiceProvider _voice = (widget.create ?? VoiceProvider.new)();
  late final Future<void> Function(bool on) _setAwake =
      widget.setAwake ?? ((on) => WakelockPlus.toggle(enable: on));
  bool _ended = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setAwake(true);
    _voice.start();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _close();
    }
  }

  /// Ends voice mode once and leaves the screen.
  Future<void> _close() async {
    if (_ended) return;
    _ended = true;
    await _voice.end();
    if (mounted) Navigator.of(context).maybePop();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (!_ended) _voice.end();
    _setAwake(false);
    _voice.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop && !_ended) {
          _ended = true;
          _voice.end();
        }
      },
      child: ChangeNotifierProvider.value(
        value: _voice,
        child: Scaffold(
          appBar: AppBar(title: Text(AppStrings.of(context).voiceMode)),
          body: SafeArea(
            child: Consumer<VoiceProvider>(
              builder: (context, voice, _) =>
                  _VoiceBody(voice: voice, onEnd: _close),
            ),
          ),
        ),
      ),
    );
  }
}

class _VoiceBody extends StatelessWidget {
  const _VoiceBody({required this.voice, required this.onEnd});

  final VoiceProvider voice;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final status = voice.status;
    final failure = voice.failure;
    final answering =
        status == VoiceStatus.thinking || status == VoiceStatus.speaking;
    final failedToStart = status == VoiceStatus.idle && failure != null;
    final label = switch (status) {
      VoiceStatus.preparing => strings.preparingVoice(voice.downloadProgress),
      VoiceStatus.listening => strings.voiceListening,
      VoiceStatus.thinking => strings.voiceThinking,
      VoiceStatus.speaking => strings.voiceSpeaking,
      VoiceStatus.idle => '',
    };
    final caption = failure != null && status == VoiceStatus.listening
        ? strings.voiceTurnFailed
        : voice.captions;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        spacing: 16,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: VoiceModeSwitch(
              mode: voice.mode,
              onChanged: status == VoiceStatus.listening ? voice.setMode : null,
            ),
          ),
          const Spacer(),
          VoiceOrb(status: status, progress: voice.downloadProgress),
          if (failedToStart) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                failure is MicrophoneFailure
                    ? strings.voiceMicDenied
                    : strings.voiceFailed,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
            ),
            FilledButton(
              onPressed: voice.start,
              child: Text(strings.voiceRetry),
            ),
          ] else
            Text(label, style: theme.textTheme.titleLarge),
          Expanded(flex: 2, child: VoiceCaptions(text: caption)),
          VoiceControls(
            onStop: answering ? voice.interrupt : null,
            onEnd: onEnd,
          ),
        ],
      ),
    );
  }
}
