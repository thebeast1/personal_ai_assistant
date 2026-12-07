import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_ai_assistant/features/prayer_times/presentation/widgets/prayer_times_card.dart';

import '../../../helpers/fixture.dart';

Widget _app(
  Map<String, dynamic> data, {
  Locale locale = const Locale('en'),
  ThemeData? theme,
}) => MaterialApp(
  locale: locale,
  supportedLocales: const [Locale('en'), Locale('ar')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  theme: theme,
  home: Scaffold(body: PrayerTimesCard(data: data)),
);

void main() {
  final all = fixture('prayer_times_all.json');
  final one = fixture('prayer_times_one.json');

  testWidgets('all prayers: the city, six rows and the next prayer', (
    tester,
  ) async {
    await tester.pumpWidget(_app(all));

    expect(find.text('القاهرة، مصر'), findsOneWidget);
    for (final name in ['Fajr', 'Sunrise', 'Asr', 'Maghrib', 'Isha']) {
      expect(find.text(name), findsOneWidget);
    }
    // Dhuhr is the next prayer: in the banner and in its row.
    expect(find.text('Next: Dhuhr · 11:46 AM'), findsOneWidget);
    expect(find.text('in 4 h 15 min'), findsOneWidget);
    expect(find.text('Dhuhr'), findsOneWidget);
    expect(find.text('5:06 AM'), findsOneWidget);
    expect(find.text('6:18 PM'), findsOneWidget);
    expect(find.textContaining('Jumādá al-ākhirah'), findsOneWidget);
    expect(find.text('Egyptian General Authority of Survey'), findsOneWidget);
  });

  testWidgets('one prayer: only that prayer, large, with the city', (
    tester,
  ) async {
    await tester.pumpWidget(_app(one));

    expect(find.text('الإسكندرية، مصر'), findsOneWidget);
    expect(find.text('Asr'), findsOneWidget);
    expect(find.text('2:39 PM'), findsOneWidget);
    expect(find.text('Fajr'), findsNothing);
    expect(find.textContaining('Next'), findsNothing);
  });

  testWidgets('Arabic: Arabic names and Hijri date, right to left', (
    tester,
  ) async {
    await tester.pumpWidget(_app(all, locale: const Locale('ar')));

    for (final name in ['الفجر', 'الشروق', 'العصر', 'المغرب', 'العشاء']) {
      expect(find.text(name), findsOneWidget);
    }
    expect(find.textContaining('القادمة: الظهر'), findsOneWidget);
    expect(find.text('بعد 4 س 15 د'), findsOneWidget);
    expect(find.textContaining('جُمادى الآخرة'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(PrayerTimesCard))),
      TextDirection.rtl,
    );
  });

  testWidgets('24-hour phones get 24-hour times', (tester) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(alwaysUse24HourFormat: true),
        child: _app(one),
      ),
    );

    expect(find.text('14:39'), findsOneWidget);
  });

  testWidgets('renders in dark mode, both layouts', (tester) async {
    for (final data in [all, one]) {
      await tester.pumpWidget(
        _app(data, theme: ThemeData(brightness: Brightness.dark)),
      );
      expect(tester.takeException(), isNull);
    }
  });
}
