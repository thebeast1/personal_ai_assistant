import 'package:flutter_test/flutter_test.dart';
import 'package:personal_ai_assistant/features/prayer_times/data/models/prayer_times_model.dart';

import '../../../helpers/fixture.dart';

void main() {
  test('all prayers: every time, the dates and the next prayer', () {
    final times = PrayerTimesModel.fromJson(fixture('prayer_times_all.json'));

    expect(times.location, 'القاهرة، مصر');
    expect(times.isSinglePrayer, isFalse);
    expect(times.timings.keys, Prayer.values);
    expect(times.timings[Prayer.fajr], 5 * 60 + 6);
    expect(times.timings[Prayer.isha], 18 * 60 + 18);
    expect(times.date, DateTime(2026, 12, 7));
    expect(times.hijriAr, '27 جُمادى الآخرة 1448');
    expect(times.hijriEn, '27 Jumādá al-ākhirah 1448');
    expect(times.method, 'Egyptian General Authority of Survey');
    expect(times.nextPrayer, Prayer.dhuhr);
    expect(times.nextInMinutes, 255);
  });

  test('one prayer: only that time, no next prayer', () {
    final times = PrayerTimesModel.fromJson(fixture('prayer_times_one.json'));

    expect(times.isSinglePrayer, isTrue);
    expect(times.timings, {Prayer.asr: 14 * 60 + 39});
    expect(times.nextPrayer, isNull);
  });

  test('bad or missing values are left out instead of throwing', () {
    final times = PrayerTimesModel.fromJson({
      'timings': {'fajr': '5:06 (EET)', 'asr': 'soon', 'isha': '25:00'},
      'date': '2026/12/07',
      'hijri_date': 'not a date',
      'next_prayer': {'name': 'lunch'},
    });

    expect(times.location, '');
    expect(times.timings, {Prayer.fajr: 5 * 60 + 6});
    expect(times.date, isNull);
    expect(times.hijriAr, 'not a date');
    expect(times.nextPrayer, isNull);
  });
}
