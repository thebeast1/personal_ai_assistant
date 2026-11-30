import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_ai_assistant/core/localization/app_strings.dart';
import 'package:personal_ai_assistant/core/utils/text_direction_detector.dart';

/// The model's reasoning, shown above its reply. A header with an arrow
/// folds it up so a long thought doesn't push the answer off screen.
///
/// While [isLive] the reasoning is still streaming: the header reads
/// "Thinking…" and the panel stays open, unless the user folds it. It folds
/// itself once the live reasoning ends, so the answer takes its place.
class ThinkingPanel extends StatefulWidget {
  const ThinkingPanel({super.key, required this.text, this.isLive = false});

  final String text;
  final bool isLive;

  @override
  State<ThinkingPanel> createState() => _ThinkingPanelState();
}

class _ThinkingPanelState extends State<ThinkingPanel> {
  late bool _expanded = widget.isLive;

  @override
  void didUpdateWidget(ThinkingPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isLive && !widget.isLive) _expanded = false;
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final muted = colors.onSurfaceVariant;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Semantics(
              button: true,
              expanded: _expanded,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    Icon(Icons.psychology_outlined, size: 18, color: muted),
                    Flexible(
                      child: Text(
                        widget.isLive ? strings.thinking : strings.thoughts,
                        style: textTheme.labelLarge?.copyWith(color: muted),
                      ),
                    ),
                    AnimatedRotation(
                      turns: _expanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 20,
                        color: muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            alignment: AlignmentDirectional.topStart,
            child: _expanded
                ? Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      12,
                      0,
                      12,
                      10,
                    ),
                    // The model writes its reasoning in markdown (bold
                    // step titles, `tool_names`), so it's rendered like the
                    // replies, in smaller, muted text.
                    child: Directionality(
                      textDirection:
                          detectTextDirection(widget.text) ??
                          Directionality.of(context),
                      child: MarkdownBody(
                        data: widget.text.trim(),
                        selectable: true,
                        styleSheet: _thoughtsStyle(context),
                      ),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

/// Smaller and muted next to the reply's markdown, so the thoughts read as
/// a side note. Colours come from the theme, for light and dark mode.
MarkdownStyleSheet _thoughtsStyle(BuildContext context) {
  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  final body = theme.textTheme.bodyMedium?.copyWith(
    color: colors.onSurfaceVariant,
    height: 1.4,
  );

  // Built directly, not with MarkdownStyleSheet.fromTheme: the app's
  // ThemeData comes from material_ui, which that constructor doesn't take.
  return MarkdownStyleSheet(
    p: body,
    pPadding: EdgeInsets.zero,
    strong: const TextStyle(fontWeight: FontWeight.w700),
    em: const TextStyle(fontStyle: FontStyle.italic),
    listBullet: body,
    listIndent: 20,
    blockSpacing: 8,
    h1: body?.copyWith(fontWeight: FontWeight.w700),
    h2: body?.copyWith(fontWeight: FontWeight.w700),
    h3: body?.copyWith(fontWeight: FontWeight.w700),
    h4: body?.copyWith(fontWeight: FontWeight.w700),
    blockquote: body,
    code: body?.copyWith(
      fontFamily: 'monospace',
      fontSize: (body.fontSize ?? 14) * 0.9,
      backgroundColor: colors.surfaceContainerHighest,
    ),
    codeblockPadding: const EdgeInsets.all(10),
    codeblockDecoration: BoxDecoration(
      color: colors.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(10),
    ),
  );
}
