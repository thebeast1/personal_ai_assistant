import 'package:material_ui/material_ui.dart';
import 'package:personal_ai_assistant/core/localization/app_strings.dart';
import 'package:personal_ai_assistant/features/mcp/data/mcp_hub.dart';

/// Lets the user write a note for each MCP server, such as their username or
/// main repository. Each note goes into that server's skill, so a request
/// like "my repo" can be answered without asking.
class McpNotesSheet extends StatefulWidget {
  const McpNotesSheet({super.key, required this.hub});

  final McpHub hub;

  /// The most characters a note may have: it is part of a skill that must
  /// fit the on-device model's small context.
  static const maxLength = 300;

  /// Shows the sheet. Resolves to true when the user saved a change.
  static Future<bool> show(BuildContext context, McpHub hub) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => McpNotesSheet(hub: hub),
    );
    return saved ?? false;
  }

  @override
  State<McpNotesSheet> createState() => _McpNotesSheetState();
}

class _McpNotesSheetState extends State<McpNotesSheet> {
  late final Map<String, TextEditingController> _controllers = {
    for (final server in widget.hub.servers)
      server.url: TextEditingController(text: widget.hub.notes[server.url]),
  };

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    var changed = false;
    for (final MapEntry(key: url, value: controller) in _controllers.entries) {
      final note = controller.text.trim();
      if (note == (widget.hub.notes[url] ?? '')) continue;
      changed = true;
      await widget.hub.setNote(url, note);
    }
    if (mounted) Navigator.of(context).pop(changed);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final servers = widget.hub.servers;
    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(strings.mcpNotes, style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(strings.mcpNotesIntro, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 16),
            if (servers.isEmpty)
              Text(strings.mcpNotesNoServers)
            else
              for (final server in servers) ...[
                TextField(
                  controller: _controllers[server.url],
                  minLines: 2,
                  maxLines: 4,
                  maxLength: McpNotesSheet.maxLength,
                  decoration: InputDecoration(
                    labelText: server.name.trim().isNotEmpty
                        ? server.name
                        : server.url,
                    helperText: server.url,
                    hintText: strings.mcpNotesHint,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text(strings.cancel),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: servers.isEmpty ? null : _save,
                  child: Text(strings.save),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
