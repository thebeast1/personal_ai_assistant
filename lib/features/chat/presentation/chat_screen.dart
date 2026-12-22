import 'package:flutter_edge_ai_agent/flutter_edge_ai_agent.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_ai_assistant/core/localization/app_strings.dart';
import 'package:personal_ai_assistant/core/services/injection.dart';
import 'package:personal_ai_assistant/core/utils/app_constants.dart';
import 'package:personal_ai_assistant/features/chat/presentation/provider/chat_provider.dart';
import 'package:personal_ai_assistant/features/chat/presentation/widgets/chat_widget.dart';
import 'package:personal_ai_assistant/features/chat/presentation/widgets/loading_widget.dart';
import 'package:personal_ai_assistant/features/chat/presentation/widgets/settings_drawer.dart';
import 'package:personal_ai_assistant/features/mcp/data/mcp_hub.dart';
import 'package:personal_ai_assistant/features/mcp/presentation/mcp_notes_sheet.dart';
import 'package:personal_ai_assistant/features/model_choice/domain/enums/answer_source.dart';
import 'package:personal_ai_assistant/features/model_choice/presentation/widgets/model_choice_view.dart';
import 'package:personal_ai_assistant/features/model_choice/presentation/widgets/switch_source_dialog.dart';
import 'package:provider/provider.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  McpHub? _mcpHub;

  @override
  void initState() {
    super.initState();
    // While this screen is up, the model's MCP tool calls ask here first.
    if (AppConstants.useAgentSkills) {
      _mcpHub = sl<McpHub>()..permissionPrompt = _askMcpPermission;
    }
  }

  @override
  void dispose() {
    if (_mcpHub?.permissionPrompt == _askMcpPermission) {
      _mcpHub?.permissionPrompt = null;
    }
    super.dispose();
  }

  Future<McpPermissionResult> _askMcpPermission(
    McpPermissionRequest request, {
    String? serverName,
  }) async {
    if (!mounted) return McpPermissionResult.deny;
    return McpToolCallPermissionDialog.show(
      context,
      toolName: request.toolName,
      argumentJson: request.input,
      serverName: serverName,
    );
  }

  /// The MCP server manager (add a server with its URL and an optional auth
  /// header, turn tools on or off, always allow one), or the notes the
  /// assistant uses with each server. Opened from the settings drawer.
  Future<void> _openMcp(_McpMenu choice) async {
    final strings = AppStrings.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final hub = sl<McpHub>();
    await hub.load();
    if (!mounted) return;
    final String? saved;
    switch (choice) {
      case _McpMenu.servers:
        var changed = false;
        await McpManagerView.showAdaptive(
          context,
          servers: hub.servers,
          onChanged: (servers) {
            changed = true;
            hub.update(servers);
          },
        );
        saved = changed ? strings.mcpChangesNextChat : null;
      case _McpMenu.notes:
        final changed = await McpNotesSheet.show(context, hub);
        saved = changed ? strings.mcpNotesSaved : null;
    }
    if (saved == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(saved)));
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(strings.assistantName),
        centerTitle: true,
        // The drawer adds the menu button at the start.
        actions: const [_ClearChatButton(), SizedBox(width: 4)],
      ),
      drawer: SettingsDrawer(
        onManageMcpServers: AppConstants.useAgentSkills
            ? () => _openMcp(_McpMenu.servers)
            : null,
        onMcpNotes: AppConstants.useAgentSkills
            ? () => _openMcp(_McpMenu.notes)
            : null,
      ),
      body: SafeArea(
        child: Selector<ChatProvider, (bool, bool, bool, int, AnswerSource?)>(
          selector: (_, p) => (
            p.needsSource,
            p.startFailed,
            p.isInitializing,
            p.installProgress,
            p.source,
          ),
          builder: (context, data, _) {
            final (needsSource, failed, loading, percent, source) = data;
            final choose = context.read<ChatProvider>().chooseSource;
            if (needsSource) return ModelChoiceView(onChoose: choose);
            if (failed && source != null) {
              return StartFailedView(source: source, onChoose: choose);
            }
            if (!loading) return const ChatWidget();
            if (source == AnswerSource.cloud) return const _GettingReady();
            return LoadingWidget(
              percent: percent,
              onUseCloud: source == null
                  ? null
                  : () => confirmAndSwitchSource(context, AnswerSource.cloud),
            );
          },
        ),
      ),
    );
  }
}

/// While the cloud model starts: a moment, with nothing to download.
class _GettingReady extends StatelessWidget {
  const _GettingReady();

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 16,
      children: [
        const CircularProgressIndicator(),
        Text(AppStrings.of(context).gettingReady),
      ],
    ),
  );
}

/// Clears the conversation after the user confirms. Disabled while there's
/// nothing to clear, the model is loading or replying, or a clear is running.
enum _McpMenu { servers, notes }

class _ClearChatButton extends StatelessWidget {
  const _ClearChatButton();

  Future<void> _confirmAndClear(BuildContext context) async {
    final provider = context.read<ChatProvider>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => const _ClearChatDialog(),
    );
    if (confirmed ?? false) await provider.clear();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final canClear = context.select<ChatProvider, bool>(
      (p) =>
          p.chatList.isNotEmpty &&
          !p.isInitializing &&
          !p.isGeneratingRespond &&
          !p.isClearing &&
          !p.isSwitchingThinking,
    );

    return IconButton(
      onPressed: canClear ? () => _confirmAndClear(context) : null,
      tooltip: strings.clearChat,
      icon: const Icon(Icons.delete_outline_rounded),
    );
  }
}

class _ClearChatDialog extends StatelessWidget {
  const _ClearChatDialog();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final strings = AppStrings.of(context);

    return AlertDialog(
      icon: Icon(Icons.delete_outline_rounded, color: colors.error),
      title: Text(strings.clearChatTitle),
      content: Text(strings.clearChatMessage, textAlign: TextAlign.center),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(strings.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: colors.error,
            foregroundColor: colors.onError,
          ),
          onPressed: () => Navigator.pop(context, true),
          child: Text(strings.clear),
        ),
      ],
    );
  }
}
