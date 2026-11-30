import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

abstract final class AppUtil {
  static Future<void> copy(String text) =>
      Clipboard.setData(ClipboardData(text: text));

  /// Opens the system share sheet. [origin] is where the sheet points from on
  /// iPad (required there); phones ignore it.
  static Future<void> share(String text, {Rect? origin}) => SharePlus.instance
      .share(ShareParams(text: text, sharePositionOrigin: origin));

  /// A short elapsed time: `<1s`, `34s`, `1m 23s`, `1h 5m`. Seconds are
  /// rounded down; the units come in so the caller can translate them.
  static String formatElapsed(
    Duration elapsed, {
    String hours = 'h',
    String minutes = 'm',
    String seconds = 's',
  }) {
    if (elapsed < const Duration(seconds: 1)) return '<1$seconds';
    final h = elapsed.inHours;
    final m = elapsed.inMinutes.remainder(60);
    final s = elapsed.inSeconds.remainder(60);
    if (h > 0) return m == 0 ? '$h$hours' : '$h$hours $m$minutes';
    if (m > 0) return s == 0 ? '$m$minutes' : '$m$minutes $s$seconds';
    return '$s$seconds';
  }

  /// Strips basic markdown so a shared reply reads cleanly in other apps,
  /// where `**bold**` or `# heading` would show as raw symbols.
  static String plainText(String markdown) {
    final lines = <String>[];
    for (final line in markdown.split('\n')) {
      if (line.trimLeft().startsWith('```')) continue; // code fences
      lines.add(
        line
            .replaceFirst(RegExp(r'^\s{0,3}#{1,6}\s+'), '') // headings
            .replaceFirst(RegExp(r'^\s*>\s?'), '') // quotes
            .replaceFirstMapped(
              RegExp(r'^(\s*)[*-]\s+'), // bullets
              (m) => '${m[1]}• ',
            ),
      );
    }
    return lines
        .join('\n')
        .replaceAllMapped(
          RegExp(r'\[([^\]]+)\]\(([^)]+)\)'), // links
          (m) => '${m[1]} (${m[2]})',
        )
        .replaceAll(RegExp(r'\*\*|__'), '') // bold
        .replaceAll('`', '') // inline code
        .trim();
  }
}
