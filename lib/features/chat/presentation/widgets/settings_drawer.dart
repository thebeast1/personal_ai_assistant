import 'package:material_ui/material_ui.dart';
import 'package:personal_ai_assistant/core/localization/app_strings.dart';
import 'package:personal_ai_assistant/features/app_settings/domain/enums/app_language.dart';
import 'package:personal_ai_assistant/features/app_settings/domain/enums/app_theme_mode.dart';
import 'package:personal_ai_assistant/features/app_settings/domain/enums/speech_rate.dart';
import 'package:personal_ai_assistant/features/app_settings/presentation/provider/app_settings_provider.dart';
import 'package:personal_ai_assistant/features/chat/presentation/provider/chat_provider.dart';
import 'package:personal_ai_assistant/features/model_choice/domain/enums/answer_source.dart';
import 'package:personal_ai_assistant/features/model_choice/presentation/widgets/switch_source_dialog.dart';
import 'package:provider/provider.dart';

/// The side menu with the app's settings: where answers come from, thinking mode, reading speed,
/// language, theme and (when given) the MCP servers and notes. Opens from the
/// start side, so it comes from the right in Arabic.
class SettingsDrawer extends StatelessWidget {
  const SettingsDrawer({super.key, this.onManageMcpServers, this.onMcpNotes});

  /// Run after the drawer closes, with the screen's context. Null hides the
  /// MCP section.
  final VoidCallback? onManageMcpServers;
  final VoidCallback? onMcpNotes;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final text = Theme.of(context).textTheme;
    // Absent only in tests that build the screen without app settings.
    final settings = context.watch<AppSettingsProvider?>();
    final hasMcp = onManageMcpServers != null || onMcpNotes != null;

    void closeThen(VoidCallback action) {
      Navigator.pop(context);
      action();
    }

    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(24, 16, 16, 16),
              child: Text(strings.settings, style: text.titleLarge),
            ),
            const _AnswerSourceSection(),
            const Divider(),
            const _ThinkingTile(),
            if (settings != null) ...[
              const Divider(),
              _SectionTitle(strings.readAloudSection),
              _Padded(
                SegmentedButton<SpeechRate>(
                  showSelectedIcon: false,
                  segments: [
                    for (final rate in SpeechRate.values)
                      ButtonSegment(
                        value: rate,
                        label: Text(strings.readingSpeedName(rate.name)),
                        tooltip: '${rate.playbackRate}×',
                      ),
                  ],
                  selected: {settings.speechRate},
                  onSelectionChanged: (picked) =>
                      settings.setSpeechRate(picked.single),
                ),
              ),
              const Divider(),
              _SectionTitle(strings.language),
              _Padded(
                SegmentedButton<AppLanguage>(
                  showSelectedIcon: false,
                  segments: const [
                    // Each language in its own script.
                    ButtonSegment(
                      value: AppLanguage.en,
                      label: Text('English'),
                    ),
                    ButtonSegment(
                      value: AppLanguage.ar,
                      label: Text('العربية'),
                    ),
                  ],
                  selected: {
                    AppLanguage.parse(
                          Localizations.localeOf(context).languageCode,
                        ) ??
                        AppLanguage.en,
                  },
                  onSelectionChanged: (picked) =>
                      settings.setLanguage(picked.single),
                ),
              ),
              const Divider(),
              _SectionTitle(strings.theme),
              _Padded(
                SegmentedButton<AppThemeMode>(
                  showSelectedIcon: false,
                  segments: [
                    for (final (mode, icon) in const [
                      (AppThemeMode.light, Icons.light_mode_outlined),
                      (AppThemeMode.dark, Icons.dark_mode_outlined),
                      (AppThemeMode.system, Icons.brightness_auto_outlined),
                    ])
                      ButtonSegment(
                        value: mode,
                        icon: Icon(icon),
                        label: Text(strings.themeName(mode.name)),
                      ),
                  ],
                  selected: {settings.appThemeMode},
                  onSelectionChanged: (picked) =>
                      settings.setThemeMode(picked.single),
                ),
              ),
            ],
            if (hasMcp) ...[
              const Divider(),
              _SectionTitle(strings.mcpServers),
              if (onManageMcpServers case final open?)
                ListTile(
                  leading: const Icon(Icons.hub_outlined),
                  title: Text(strings.mcpManageServers),
                  onTap: () => closeThen(open),
                ),
              if (onMcpNotes case final open?)
                ListTile(
                  leading: const Icon(Icons.sticky_note_2_outlined),
                  title: Text(strings.mcpNotes),
                  onTap: () => closeThen(open),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// On this phone or the cloud. Hidden until the first choice, which the chat
/// screen asks for; disabled while a reply is generating.
class _AnswerSourceSection extends StatelessWidget {
  const _AnswerSourceSection();

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final (source, canChange) = context
        .select<ChatProvider, (AnswerSource?, bool)>(
          (p) => (p.source, p.canChangeSource),
        );
    if (source == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(strings.answersFrom),
        _Padded(
          SegmentedButton<AnswerSource>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: AnswerSource.onDevice,
                icon: const Icon(Icons.phone_android_rounded),
                label: Text(strings.onThisPhone),
              ),
              ButtonSegment(
                value: AnswerSource.cloud,
                icon: const Icon(Icons.cloud_outlined),
                label: Text(strings.cloud),
              ),
            ],
            selected: {source},
            onSelectionChanged: canChange
                ? (picked) async {
                    final drawer = Scaffold.maybeOf(context);
                    final switched = await confirmAndSwitchSource(
                      context,
                      picked.single,
                    );
                    if (switched) drawer?.closeDrawer();
                  }
                : null,
          ),
        ),
      ],
    );
  }
}

/// Thinking mode on or off. A spinner while the chat reopens with the new
/// setting; disabled while a reply is generating.
class _ThinkingTile extends StatelessWidget {
  const _ThinkingTile();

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

    return SwitchListTile(
      value: enabled,
      onChanged: canToggle && !switching ? (_) => _toggle(context) : null,
      secondary: switching
          ? const SizedBox.square(
              dimension: 24,
              child: Padding(
                padding: EdgeInsets.all(2),
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          : Icon(
              enabled ? Icons.psychology_rounded : Icons.psychology_outlined,
            ),
      title: Text(strings.thinkingMode),
      subtitle: Text(strings.thinkingModeHint),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(24, 12, 16, 8),
      child: Text(
        title,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}

class _Padded extends StatelessWidget {
  const _Padded(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
    child: SizedBox(width: double.infinity, child: child),
  );
}
