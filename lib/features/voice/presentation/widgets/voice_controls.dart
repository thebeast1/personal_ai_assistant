import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';

/// Big buttons that are easy to hit without looking: Stop cuts her off,
/// End closes voice mode.
class VoiceControls extends StatelessWidget {
  const VoiceControls({super.key, required this.onStop, required this.onEnd});

  /// Null disables Stop.
  final VoidCallback? onStop;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    const size = Size(140, 64);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 16,
      children: [
        FilledButton(
          onPressed: onStop,
          style: FilledButton.styleFrom(minimumSize: size),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [const Icon(Icons.stop_rounded), Text(strings.voiceStop)],
          ),
        ),
        OutlinedButton(
          onPressed: onEnd,
          style: OutlinedButton.styleFrom(minimumSize: size),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [const Icon(Icons.close_rounded), Text(strings.voiceEnd)],
          ),
        ),
      ],
    );
  }
}
