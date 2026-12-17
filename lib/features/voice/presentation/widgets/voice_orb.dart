import 'package:material_ui/material_ui.dart';

import '../provider/voice_provider.dart';

/// A large circle that shows what she is doing: it breathes while
/// listening, shrinks while thinking and grows while speaking.
class VoiceOrb extends StatefulWidget {
  const VoiceOrb({super.key, required this.status, this.progress});

  final VoiceStatus status;

  /// Voice download progress (0–100) while preparing.
  final int? progress;

  @override
  State<VoiceOrb> createState() => _VoiceOrbState();
}

class _VoiceOrbState extends State<VoiceOrb>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final size = switch (widget.status) {
      VoiceStatus.speaking => 200.0,
      VoiceStatus.thinking => 140.0,
      _ => 170.0,
    };
    return SizedBox.square(
      dimension: 220,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ScaleTransition(
            scale: Tween(
              begin: 0.94,
              end: 1.04,
            ).animate(CurvedAnimation(parent: _pulse, curve: Curves.easeInOut)),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeOut,
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.status == VoiceStatus.idle
                    ? colors.surfaceContainerHighest
                    : colors.primaryContainer,
              ),
            ),
          ),
          if (widget.status == VoiceStatus.preparing)
            SizedBox.square(
              dimension: 210,
              child: CircularProgressIndicator(
                value: widget.progress == null ? null : widget.progress! / 100,
              ),
            ),
          Icon(
            switch (widget.status) {
              VoiceStatus.speaking => Icons.graphic_eq,
              VoiceStatus.thinking => Icons.more_horiz,
              _ => Icons.mic_none,
            },
            size: 56,
            color: colors.onPrimaryContainer,
          ),
        ],
      ),
    );
  }
}
