import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salawati/services/format_duration.dart';
import 'package:salawati/services/prayer_controller.dart';
import 'package:salawati/services/prayer_times.dart';
import 'package:salawati/services/prayer_times_service.dart';
import 'package:salawati/widgits/prayers_section.dart';

PrayerTime _day(String date) => PrayerTime.parse(date, {
      'Fajr': '${date}T05:00:00+02:00',
      'Sunrise': '${date}T06:30:00+02:00',
      'Dhuhr': '${date}T12:00:00+02:00',
      'Asr': '${date}T15:00:00+02:00',
      'Maghrib': '${date}T17:00:00+02:00',
      'Isha': '${date}T18:30:00+02:00',
    });

class _Calendar extends Fake implements PrayerTimesService {
  _Calendar(this.hasTomorrow);

  final bool hasTomorrow;

  @override
  Future<List<PrayerTime>> month(String city, DateTime month) async {
    if (month == DateTime.utc(2026, 12)) return [_day('2026-12-31')];
    if (!hasTomorrow) throw StateError('Offline');
    return [_day('2027-01-01')];
  }
}

Future<PrayerController> _showCountdown(WidgetTester tester, DateTime start,
    {bool hasTomorrow = true}) async {
  const channel = MethodChannel('salawati/prayers');
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(channel, (_) async => 'ready');
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

  final clock = tester.binding.clock;
  final opened = clock.now();
  final controller = PrayerController(
    now: () => start.add(clock.now().difference(opened)),
    calendar: _Calendar(hasTomorrow),
  );
  addTearDown(controller.dispose);
  await controller.refresh();
  await tester
      .pumpWidget(MaterialApp(home: PrayersSection(controller: controller)));
  return controller;
}

void main() {
  test('remaining time uses Arabic hours and minutes', () {
    expect(
        formatDuration(const Duration(hours: 1, minutes: 5)), 'ساعة و 5 دقائق');
    expect(formatDuration(const Duration(hours: 2)), 'ساعتان');
    expect(formatDuration(const Duration(minutes: 2)), 'دقيقتان');
    expect(formatDuration(const Duration(minutes: 1)), 'دقيقة');
    expect(formatDuration(const Duration(seconds: 59)), 'أقل من دقيقة');
  });

  testWidgets('the last minute updates before the prayer starts',
      (tester) async {
    final controller =
        await _showCountdown(tester, DateTime.utc(2026, 12, 31, 12, 59));
    expect(find.text('الوقت المتبقي على صلاة العصر: دقيقة'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('أقل من دقيقة'), findsOneWidget);
    await tester.pump(const Duration(seconds: 59));
    expect(find.text('حان الآن موعد صلاة العصر'), findsOneWidget);
    controller.pause();
  });

  const announcements = {
    'Fajr': 'حان الآن موعد صلاة الفجر',
    'Sunrise': 'موعد شروق الشمس',
    'Dhuhr': 'حان الآن موعد صلاة الظهر',
    'Asr': 'حان الآن موعد صلاة العصر',
    'Maghrib': 'حان الآن موعد صلاة المغرب',
    'Isha': 'حان الآن موعد صلاة العشاء',
  };
  for (final entry in announcements.entries) {
    testWidgets('${entry.key} stays visible for its full scheduled minute',
        (tester) async {
      final time = _day('2026-12-31').events[entry.key]!;
      const before = Duration(seconds: 30, milliseconds: 250);
      final controller = await _showCountdown(tester, time.subtract(before));
      expect(find.textContaining('أقل من دقيقة'), findsOneWidget);

      await tester.pump(before);
      expect(find.text(entry.value), findsOneWidget);
      expect(find.textContaining('الوقت المتبقي'), findsNothing);
      await tester.pump(const Duration(seconds: 59, milliseconds: 999));
      expect(find.text(entry.value), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 1));
      expect(find.text(entry.value), findsNothing);
      expect(find.textContaining('الوقت المتبقي'), findsOneWidget);
      if (entry.key == 'Isha') {
        expect(find.textContaining('10 ساعات و 29 دقيقة'), findsOneWidget);
      }
      controller.pause();
    });
  }

  testWidgets('opening during Isha works without tomorrow’s calendar',
      (tester) async {
    final controller = await _showCountdown(
        tester, DateTime.utc(2026, 12, 31, 16, 30, 45),
        hasTomorrow: false);
    expect(find.text('حان الآن موعد صلاة العشاء'), findsOneWidget);
    await tester.pump(const Duration(seconds: 15));
    expect(find.textContaining('فجر الغد'), findsOneWidget);
    expect(find.textContaining('الوقت المتبقي'), findsNothing);
    controller.pause();
  });
}
