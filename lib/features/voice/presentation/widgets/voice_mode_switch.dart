import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../domain/enums/voice_mode.dart';

/// Conversation or English practice. Changeable only while she listens.
class VoiceModeSwitch extends StatelessWidget {
  const VoiceModeSwitch({
    super.key,
    required this.mode,
    required this.onChanged,
  });

  final VoiceMode mode;

  /// Null disables the switch.
  final ValueChanged<VoiceMode>? onChanged;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final onChanged = this.onChanged;
    return SegmentedButton<VoiceMode>(
      segments: [
        ButtonSegment(
          value: VoiceMode.conversation,
          label: Text(strings.voiceConversation),
          icon: const Icon(Icons.forum_outlined),
        ),
        ButtonSegment(
          value: VoiceMode.practice,
          label: Text(strings.voicePractice),
          icon: const Icon(Icons.school_outlined),
        ),
      ],
      selected: {mode},
      onSelectionChanged: onChanged == null
          ? null
          : (selection) => onChanged(selection.single),
    );
  }
}
