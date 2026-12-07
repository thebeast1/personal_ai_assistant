import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../data/models/prayer_times_model.dart';

/// Today's prayer times, shown in the chat above Gemma's reply. [data] is
/// what the prayer-times skill returned: all prayers, with the next one
/// highlighted, or the one prayer the user asked about.
class PrayerTimesCard extends StatelessWidget {
  const PrayerTimesCard({super.key, required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final times = PrayerTimesModel.fromJson(data);
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 320),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              _Header(times: times),
              if (times.isSinglePrayer)
                _SinglePrayer(
                  prayer: times.timings.keys.single,
                  minutes: times.timings.values.single,
                )
              else ...[
                if (times.nextPrayer case final next?
                    when times.timings.containsKey(next))
                  _NextPrayer(
                    prayer: next,
                    minutes: times.timings[next]!,
                    inMinutes: times.nextInMinutes,
                  ),
                _Timetable(times: times),
              ],
              if (times.method case final method? when method.isNotEmpty)
                Text(
                  method,
                  style: text.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Mosque icon, the city and the Gregorian and Hijri dates.
class _Header extends StatelessWidget {
  const _Header({required this.times});

  final PrayerTimesModel times;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final hijri = strings.isArabic ? times.hijriAr : times.hijriEn;
    // Western digits, like the times and the Hijri date ("٧" → "7").
    final gregorian = switch (times.date) {
      final date? => _westernDigits(
        MaterialLocalizations.of(context).formatMediumDate(date),
      ),
      null => null,
    };
    final dateStyle = text.bodySmall?.copyWith(color: colors.onSurfaceVariant);

    return Row(
      spacing: 12,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.primaryContainer,
            shape: BoxShape.circle,
          ),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Icon(
              Icons.mosque_rounded,
              size: 24,
              color: colors.onPrimaryContainer,
            ),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                times.location.isEmpty ? strings.prayerTimes : times.location,
                style: text.titleMedium?.copyWith(color: colors.onSurface),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              // The Hijri date moves to its own line, whole, when both
              // don't fit on one.
              if (gregorian != null || hijri != null)
                Wrap(
                  children: [
                    if (gregorian != null)
                      Text(
                        hijri == null ? gregorian : '$gregorian · ',
                        style: dateStyle,
                      ),
                    if (hijri != null) Text(hijri, style: dateStyle),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The prayer the user asked about, large.
class _SinglePrayer extends StatelessWidget {
  const _SinglePrayer({required this.prayer, required this.minutes});

  final Prayer prayer;
  final int minutes;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          spacing: 14,
          children: [
            Icon(
              prayerIcon(prayer),
              size: 36,
              color: colors.onPrimaryContainer,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.prayerName(prayer.name),
                    style: text.titleMedium?.copyWith(
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                  Text(
                    formatPrayerTime(context, minutes),
                    style: text.headlineMedium?.copyWith(
                      color: colors.onPrimaryContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Next: Dhuhr at 11:46 AM · in 5 h 13 min".
class _NextPrayer extends StatelessWidget {
  const _NextPrayer({
    required this.prayer,
    required this.minutes,
    required this.inMinutes,
  });

  final Prayer prayer;
  final int minutes;
  final int? inMinutes;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          spacing: 10,
          children: [
            Icon(
              Icons.schedule_rounded,
              size: 20,
              color: colors.onPrimaryContainer,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${strings.nextPrayer}: ${strings.prayerName(prayer.name)}'
                    ' · ${formatPrayerTime(context, minutes)}',
                    style: text.labelLarge?.copyWith(
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                  if (inMinutes case final remaining? when remaining >= 0)
                    Text(
                      strings.timeLeft(remaining ~/ 60, remaining % 60),
                      style: text.bodySmall?.copyWith(
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One row per prayer, in the order of the day.
class _Timetable extends StatelessWidget {
  const _Timetable({required this.times});

  final PrayerTimesModel times;

  @override
  Widget build(BuildContext context) => Column(
    spacing: 2,
    children: [
      for (final MapEntry(key: prayer, value: minutes) in times.timings.entries)
        _PrayerRow(
          prayer: prayer,
          minutes: minutes,
          isNext: prayer == times.nextPrayer,
        ),
    ],
  );
}

class _PrayerRow extends StatelessWidget {
  const _PrayerRow({
    required this.prayer,
    required this.minutes,
    required this.isNext,
  });

  final Prayer prayer;
  final int minutes;
  final bool isNext;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    // Sunrise ends Fajr's time; it isn't a prayer, so it's quieter.
    final quiet = prayer == Prayer.sunrise;
    final color = isNext
        ? colors.primary
        : quiet
        ? colors.onSurfaceVariant
        : colors.onSurface;
    final style = (quiet ? text.bodyMedium : text.bodyLarge)?.copyWith(
      color: color,
      fontWeight: isNext ? FontWeight.w700 : null,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: isNext ? colors.primary.withValues(alpha: 0.08) : null,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Row(
          spacing: 12,
          children: [
            Icon(prayerIcon(prayer), size: 20, color: color),
            Expanded(
              child: Text(strings.prayerName(prayer.name), style: style),
            ),
            Text(formatPrayerTime(context, minutes), style: style),
          ],
        ),
      ),
    );
  }
}

String _westernDigits(String text) => text.replaceAllMapped(
  RegExp('[٠-٩]'),
  (m) => '${m[0]!.codeUnitAt(0) - 0x0660}',
);

/// The sun's place in the sky at each prayer.
IconData prayerIcon(Prayer prayer) => switch (prayer) {
  Prayer.fajr => Icons.nights_stay_rounded,
  Prayer.sunrise => Icons.wb_twilight_rounded,
  Prayer.dhuhr => Icons.wb_sunny_rounded,
  Prayer.asr => Icons.light_mode_outlined,
  Prayer.maghrib => Icons.brightness_6_rounded,
  Prayer.isha => Icons.dark_mode_rounded,
};

/// 306 → "5:06 AM" (or "05:06" when the phone uses 24-hour time), in the
/// app's language.
String formatPrayerTime(BuildContext context, int minutes) =>
    MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
