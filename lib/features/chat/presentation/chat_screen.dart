import 'package:flutter_edge_ai_agent/flutter_edge_ai_agent.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_ai_assistant/core/localization/app_strings.dart';
import 'package:personal_ai_assistant/core/services/injection.dart';
import 'package:personal_ai_assistant/core/utils/app_constants.dart';
import 'package:personal_ai_assistant/features/app_settings/domain/enums/speech_rate.dart';
import 'package:personal_ai_assistant/features/app_settings/presentation/provider/app_settings_provider.dart';
import 'package:personal_ai_assistant/features/chat/presentation/provider/chat_provider.dart';
import 'package:personal_ai_assistant/features/chat/presentation/widgets/chat_widget.dart';
import 'package:personal_ai_assistant/features/chat/presentation/widgets/loading_widget.dart';
import 'package:personal_ai_assistant/features/mcp/data/mcp_hub.dart';
import 'package:personal_ai_assistant/features/mcp/presentation/mcp_notes_sheet.dart';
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

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(strings.assistantName),
        centerTitle: true,
        leading: const _ClearChatButton(),
        actions: const [
          if (AppConstants.useAgentSkills) _McpServersButton(),
          _ThinkingToggle(),
          _SpeechRateButton(),
          _LanguageButton(),
          SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Selector<ChatProvider, (bool, int)>(
          selector: (_, p) => (p.isInitializing, p.installProgress),
          builder: (context, data, _) {
            final (loading, percent) = data;
            if (loading) return LoadingWidget(percent: percent);
            return ChatWidget();
          },
        ),
      ),
    );
  }
}

enum _McpMenu { servers, notes }

/// The MCP menu: open the server manager (add a server with its URL and an
/// optional auth header, turn tools on or off, always allow one), or write
/// notes the assistant uses with each server.
class _McpServersButton extends StatelessWidget {
  const _McpServersButton();

  Future<void> _open(BuildContext context, _McpMenu choice) async {
    final strings = AppStrings.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final hub = sl<McpHub>();
    await hub.load();
    if (!context.mounted) return;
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
    return PopupMenuButton<_McpMenu>(
      tooltip: strings.mcpServers,
      icon: const Icon(Icons.hub_outlined),
      onSelected: (choice) => _open(context, choice),
      itemBuilder: (_) => [
        PopupMenuItem(
          value: _McpMenu.servers,
          child: Text(strings.mcpManageServers),
        ),
        PopupMenuItem(value: _McpMenu.notes, child: Text(strings.mcpNotes)),
      ],
    );
  }
}

/// Turns thinking mode on or off. Lit while on, a spinner while the chat
/// reopens with the new setting, disabled while a reply is generating.
class _ThinkingToggle extends StatelessWidget {
  const _ThinkingToggle();

  Future<void> _toggle(BuildContext context) async {
    final strings = AppStrings.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final provider = context.read<ChatProvider>();
    final switched = await provider.toggleThinking();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            !switched
                ? strings.thinkingSwitchFailed
                : provider.isThinkingEnabled
                ? strings.thinkingTurnedOn
                : strings.thinkingTurnedOff,
          ),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final (enabled, switching, canToggle) = context
        .select<ChatProvider, (bool, bool, bool)>(
          (p) =>
              (p.isThinkingEnabled, p.isSwitchingThinking, p.canToggleThinking),
        );

    if (switching) {
      return const Padding(
        padding: EdgeInsets.all(14),
        child: SizedBox.square(
          dimension: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    return IconButton(
      isSelected: enabled,
      onPressed: canToggle ? () => _toggle(context) : null,
      tooltip: enabled ? strings.thinkingOnTooltip : strings.thinkingOffTooltip,
      icon: const Icon(Icons.psychology_outlined),
      selectedIcon: const Icon(Icons.psychology_rounded),
    );
  }
}

/// Picks how fast replies are read aloud: slow, normal or fast. Saved, and
/// used from the next message read.
class _SpeechRateButton extends StatelessWidget {
  const _SpeechRateButton();

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    // Absent only in tests that build the screen without app settings.
    final settings = context.watch<AppSettingsProvider?>();
    if (settings == null) return const SizedBox.shrink();
    final current = settings.speechRate;
    return PopupMenuButton<SpeechRate>(
      tooltip: strings.readingSpeed,
      icon: const Icon(Icons.speed_rounded),
      initialValue: current,
      onSelected: settings.setSpeechRate,
      itemBuilder: (_) => [
        for (final rate in SpeechRate.values)
          CheckedPopupMenuItem(
            value: rate,
            checked: rate == current,
            child: Text(
              '${strings.readingSpeedName(rate.name)} · ${rate.playbackRate}×',
            ),
          ),
      ],
    );
  }
}

/// Switches the app between English and Arabic. Shows the name of the
/// language it switches to, written in that language.
class _LanguageButton extends StatelessWidget {
  const _LanguageButton();

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Tooltip(
      message: strings.switchLanguageTooltip,
      child: TextButton.icon(
        onPressed: () => context.read<AppSettingsProvider>().toggleLanguage(
          Localizations.localeOf(context),
        ),
        icon: const Icon(Icons.translate_rounded, size: 20),
        label: Text(strings.switchLanguage),
      ),
    );
  }
}

/// Clears the conversation after the user confirms. Disabled while there's
/// nothing to clear, the model is loading or replying, or a clear is running.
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
