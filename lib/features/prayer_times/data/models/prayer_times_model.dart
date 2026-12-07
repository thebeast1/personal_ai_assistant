/// The five daily prayers, plus sunrise (shown, but not a prayer).
enum Prayer { fajr, sunrise, dhuhr, asr, maghrib, isha }

/// What the prayer-times skill returns: every prayer of the day, or only the
/// one the user asked about. Built from the JSON its script sends back.
class PrayerTimesModel {
  /// The skill whose results this reads; also the key of its chat card.
  static const skillName = 'prayer-times';

  const PrayerTimesModel({
    required this.location,
    required this.timings,
    this.date,
    this.hijriAr,
    this.hijriEn,
    this.method,
    this.nextPrayer,
    this.nextInMinutes,
  });

  /// The city ("Cairo, Egypt"), or the coordinates when there's no name.
  final String location;

  /// Minutes after midnight for each prayer, in the order of the day. Holds
  /// one entry when the user asked about one prayer.
  final Map<Prayer, int> timings;

  final DateTime? date;

  /// "27 جُمادى الآخرة 1448" and "27 Jumādá al-ākhirah 1448".
  final String? hijriAr;
  final String? hijriEn;

  /// The calculation authority, e.g. "Egyptian General Authority of Survey".
  final String? method;

  /// The next prayer and how far away it is. Only sent with all prayers.
  final Prayer? nextPrayer;
  final int? nextInMinutes;

  bool get isSinglePrayer => timings.length == 1;

  factory PrayerTimesModel.fromJson(Map<String, dynamic> json) {
    final raw = json['timings'];
    final timings = <Prayer, int>{
      if (raw is Map)
        for (final prayer in Prayer.values) prayer: ?_minutes(raw[prayer.name]),
    };
    final next = json['next_prayer'];
    final (hijriAr, hijriEn) = _hijri(json['hijri_date']);
    return PrayerTimesModel(
      location: (json['location'] as String?)?.trim() ?? '',
      timings: timings,
      date: _date(json['date']),
      hijriAr: hijriAr,
      hijriEn: hijriEn,
      method: json['method'] as String?,
      nextPrayer: next is Map ? _prayer(next['name']) : null,
      nextInMinutes: next is Map ? (next['in_minutes'] as num?)?.toInt() : null,
    );
  }

  /// "05:06" (or "05:06 (EET)") → 306.
  static int? _minutes(Object? value) {
    if (value is! String) return null;
    final match = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(value.trim());
    if (match == null) return null;
    final hour = int.parse(match[1]!);
    final minute = int.parse(match[2]!);
    if (hour > 23 || minute > 59) return null;
    return hour * 60 + minute;
  }

  static Prayer? _prayer(Object? name) =>
      Prayer.values.where((p) => p.name == name).firstOrNull;

  /// "07-12-2026" (day first) → 7 Dec 2026.
  static DateTime? _date(Object? value) {
    if (value is! String) return null;
    final match = RegExp(r'^(\d{2})-(\d{2})-(\d{4})$').firstMatch(value);
    if (match == null) return null;
    return DateTime(
      int.parse(match[3]!),
      int.parse(match[2]!),
      int.parse(match[1]!),
    );
  }

  /// "27 جُمادى الآخرة 1448 (Jumādá al-ākhirah)" → the Arabic and English
  /// forms of the same date.
  static (String?, String?) _hijri(Object? value) {
    if (value is! String) return (null, null);
    final match = RegExp(r'^(\d+)\s+(.+?)\s+(\d+)\s*\((.+)\)$')
        .firstMatch(value.trim());
    if (match == null) return (value, value);
    final (day, ar, year, en) = (match[1], match[2], match[3], match[4]);
    return ('$day $ar $year', '$day $en $year');
  }
}
