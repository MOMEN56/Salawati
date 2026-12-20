import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salawati/main.dart';
import 'package:salawati/screens/homescreen.dart';
import 'package:salawati/services/format_duration.dart';
import 'package:salawati/services/prayer_api.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

const timings = {
  'Fajr': '05:20',
  'Sunrise': '06:54',
  'Dhuhr': '11:58',
  'Asr': '14:43',
  'Maghrib': '17:02',
  'Isha': '18:26',
};

Schedule sample(tz.TZDateTime day) =>
    PrayerApi.parseTimes(day, {...timings, if (day.day == 21) 'Fajr': '05:21'});

tz.TZDateTime at(int hour, [int minute = 0, int second = 0]) =>
    tz.TZDateTime(cairo, 2026, 12, 20, hour, minute, second);

void main() {
  setUpAll(tzdata.initializeTimeZones);

  test('Egypt time, sunrise, boundaries and midnight', () {
    final day = sample(at(0));
    expect(nextPrayer(day, at(5, 19)), Prayer.fajr);
    expect(nextPrayer(day, at(5, 20)), Prayer.dhuhr);
    expect(nextPrayer(day, at(11, 58)), Prayer.asr);
    expect(nextPrayer(day, at(18, 26)), isNull);
    expect(egyptDate(DateTime.utc(2026, 12, 19, 22)), at(0));
    expect(nextDay(at(23)).day, 21);
    expect(formatClock(at(0)), '١٢:٠٠ ص');
    expect(formatClock(at(12)), '١٢:٠٠ م');
    expect(formatDuration(const Duration(hours: 2)), '٠٢:٠٠:٠٠');
    expect(formatDuration(const Duration(milliseconds: 500)), '٠٠:٠٠:٠١');
    expect(formatDuration(const Duration(seconds: -1)), '٠٠:٠٠:٠٠');
  });

  test('invalid schedules do not result in an incorrect countdown', () {
    for (final time in ['25:12', '12:60', '', '03:12', '12:10xyz']) {
      expect(
        () => PrayerApi.parseTimes(at(0), {...timings, 'Dhuhr': time}),
        throwsFormatException,
      );
    }
    expect(() => PrayerApi.parseTimes(at(0), {}), throwsFormatException);
  });

  for (final size in const [
    Size(320, 480),
    Size(360, 800),
    Size(568, 320),
    Size(800, 360),
    Size(768, 1024),
    Size(1280, 800),
    Size(280, 450),
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('Responsive timetable $size at $scale', (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpWidget(
          Salawati(
            home: Homescreen(
              fetchDay: (day) async => sample(day),
              clock: () => at(14),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          Directionality.of(tester.element(find.text('صلواتي'))),
          TextDirection.rtl,
        );
        expect(
          find.byKey(const ValueKey('two-columns')),
          size.width >= 700 && scale <= 1.5 ? findsOneWidget : findsNothing,
        );
        expect(find.text('باقي على صلاة العصر'), findsOneWidget);
        expect(find.text('٠٠:٤٣:٠٠'), findsOneWidget);
        for (final value in Prayer.values) {
          expect(find.byKey(ValueKey(value)), findsOneWidget);
          expect(
            find.text(formatClock(sample(at(14))[value]!)),
            findsOneWidget,
          );
        }
        await tester.ensureVisible(find.text('سورة النساء · ١٠٣'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }

  testWidgets(
    'countdown advances, changes prayer and uses next day after Isha',
    (tester) async {
      var now = at(18, 25, 58);
      final dates = <int>[];
      await tester.pumpWidget(
        Salawati(
          home: Homescreen(
            clock: () => now,
            fetchDay: (day) async {
              dates.add(day.day);
              return sample(day);
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('٠٠:٠٠:٠٢'), findsOneWidget);
      now = at(18, 25, 59);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('٠٠:٠٠:٠١'), findsOneWidget);
      now = at(18, 26);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(dates.last, 21);
      expect(find.text('باقي على صلاة فجر الغد'), findsOneWidget);
      expect(find.text('١٠:٥٥:٠٠'), findsOneWidget);
      now = nextDay(now);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('باقي على صلاة الفجر'), findsOneWidget);
      expect(find.text('٠٥:٢١:٠٠'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('retry and privacy dialog on short screen', (tester) async {
    tester.view.physicalSize = const Size(320, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var retry = false;
    await tester.pumpWidget(
      Salawati(
        home: Homescreen(
          clock: () => at(9),
          fetchDay: (day) async {
            if (!retry) throw Exception('offline');
            return sample(day);
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    retry = true;
    await tester.ensureVisible(find.text('إعادة المحاولة'));
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.text('باقي على صلاة الظهر'), findsOneWidget);
    await tester.ensureVisible(find.byIcon(Icons.info_outline_rounded));
    await tester.tap(find.byIcon(Icons.info_outline_rounded));
    await tester.pumpAndSettle();
    expect(find.text('عن صلواتي'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a delayed response after closing the page is ignored', (
    tester,
  ) async {
    final response = Completer<Schedule>();
    await tester.pumpWidget(
      Salawati(
        home: Homescreen(clock: () => at(10), fetchDay: (_) => response.future),
      ),
    );
    await tester.pumpWidget(const SizedBox.shrink());
    response.complete(sample(at(10)));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
