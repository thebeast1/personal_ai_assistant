import 'package:material_ui/material_ui.dart';
import 'package:personal_ai_assistant/core/localization/app_strings.dart';
import 'package:personal_ai_assistant/features/model_choice/domain/enums/answer_source.dart';
import 'package:personal_ai_assistant/features/model_choice/presentation/widgets/switch_source_dialog.dart';

/// First launch: the user picks where answers come from. Nothing is
/// downloaded before that.
class ModelChoiceView extends StatelessWidget {
  const ModelChoiceView({super.key, required this.onChoose});

  final void Function(AnswerSource source) onChoose;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return _CenteredColumn(
      children: [
        Icon(
          Icons.auto_awesome_rounded,
          size: 40,
          color: theme.colorScheme.primary,
        ),
        const SizedBox(height: 16),
        Text(
          strings.chooseSourceTitle,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 24),
        _SourceCard(
          icon: Icons.phone_android_rounded,
          title: strings.onThisPhone,
          hint: strings.onThisPhoneHint,
          onTap: () => onChoose(AnswerSource.onDevice),
        ),
        const SizedBox(height: 12),
        _SourceCard(
          icon: Icons.cloud_outlined,
          title: strings.cloud,
          hint: '${strings.cloudHint} ${strings.cloudPrivacy}',
          onTap: () => onChoose(AnswerSource.cloud),
        ),
        const SizedBox(height: 20),
        Text(
          strings.changeLater,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// [source]'s model didn't start: try again, or use the other one.
class StartFailedView extends StatelessWidget {
  const StartFailedView({
    super.key,
    required this.source,
    required this.onChoose,
  });

  final AnswerSource source;
  final void Function(AnswerSource source) onChoose;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final isCloud = source == AnswerSource.cloud;
    final other = isCloud ? AnswerSource.onDevice : AnswerSource.cloud;
    return _CenteredColumn(
      children: [
        Icon(
          Icons.error_outline_rounded,
          size: 40,
          color: theme.colorScheme.error,
        ),
        const SizedBox(height: 16),
        Text(
          strings.startFailedTitle,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        Text(
          isCloud ? strings.cloudStartFailed : strings.localStartFailed,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: () => onChoose(source),
          child: Text(strings.tryAgain),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => confirmAndSwitchSource(context, other),
          child: Text(
            isCloud ? strings.usePhoneInstead : strings.useCloudInstead,
          ),
        ),
      ],
    );
  }
}

class _CenteredColumn extends StatelessWidget {
  const _CenteredColumn({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Column(mainAxisSize: MainAxisSize.min, children: children),
      ),
    ),
  );
}

class _SourceCard extends StatelessWidget {
  const _SourceCard({
    required this.icon,
    required this.title,
    required this.hint,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card.outlined(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            spacing: 16,
            children: [
              Icon(icon, color: colors.primary),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(title, style: theme.textTheme.titleMedium),
                    Text(
                      hint,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: colors.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
