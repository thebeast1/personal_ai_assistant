import 'package:material_ui/material_ui.dart';
import 'package:personal_ai_assistant/core/localization/app_strings.dart';
import 'package:personal_ai_assistant/features/chat/presentation/provider/chat_provider.dart';
import 'package:personal_ai_assistant/features/model_choice/domain/enums/answer_source.dart';
import 'package:provider/provider.dart';

/// Switches where answers come from, first asking when it matters: messages
/// will go to Google, the model must be downloaded, or the chat has messages.
/// Returns whether it switched.
Future<bool> confirmAndSwitchSource(
  BuildContext context,
  AnswerSource source,
) async {
  final provider = context.read<ChatProvider>();
  final strings = AppStrings.of(context);
  final toCloud = source == AnswerSource.cloud;
  final downloads = !toCloud && !await provider.isLocalModelInstalled();
  final notes = [
    if (toCloud) strings.cloudPrivacy,
    if (downloads) strings.switchDownloads,
    if (provider.chatList.isNotEmpty) strings.switchClearsChat,
  ];
  if (notes.isNotEmpty) {
    if (!context.mounted) return false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(
          toCloud ? Icons.cloud_outlined : Icons.phone_android_rounded,
        ),
        title: Text(
          toCloud ? strings.switchToCloudTitle : strings.switchToPhoneTitle,
        ),
        content: Text(notes.join('\n\n')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings.switchAction),
          ),
        ],
      ),
    );
    if (confirmed != true) return false;
  }
  // Not awaited: the chat screen shows the start's progress.
  provider.chooseSource(source).ignore();
  return true;
}
