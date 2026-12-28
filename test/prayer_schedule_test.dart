import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:salawati/services/prayer_api.dart';
import 'package:salawati/services/prayer_times.dart';
import 'package:salawati/services/prayer_times_service.dart';
import 'package:salawati/services/time_calculator.dart';

PrayerTime day(String date, {String offset = '+02:00', String fajr = '05:00'}) {
  return PrayerTime.parse(date, {
    'Fajr': '${date}T$fajr:00$offset',
    'Sunrise': '${date}T06:30:00$offset',
    'Dhuhr': '${date}T12:00:00$offset',
    'Asr': '${date}T15:00:00$offset',
    'Maghrib': '${date}T17:00:00$offset',
    'Isha': '${date}T18:30:00$offset',
  });
}

class _CalendarApi extends PrayerApi {
  _CalendarApi() : super(Dio());

  bool offline = false;

  @override
  Future<List<PrayerTime>> fetchMonth(String city, DateTime month) async {
    if (offline) throw const SocketException('Offline');
    final length = DateTime.utc(month.year, month.month + 1, 0).day;
    return List.generate(length, (index) {
      final date = DateTime.utc(month.year, month.month, index + 1);
      return day(date.toIso8601String().substring(0, 10));
    });
  }
}

void main() {
  test('offline restart reads persisted dates only for the selected city',
      () async {
    final directory = await Directory.systemTemp.createTemp('salawati-cache-');
    Hive.init(directory.path);
    Hive.registerAdapter(PrayerTimeAdapter());
    final api = _CalendarApi();
    addTearDown(() async {
      api.dio.close();
      await Hive.close();
      await directory.delete(recursive: true);
    });
    final december = DateTime.utc(2026, 12);
    final online = PrayerTimesService(api);
    await online.month('Alexandria', december);
    await Hive.close();
    api.offline = true;
    final offline = PrayerTimesService(api);
    final cached = await offline.month('Alexandria', december);
    expect(cached.length, 31);
    expect(cached.last.date, '2026-12-31');
    await expectLater(
        offline.month('Cairo', december), throwsA(isA<SocketException>()));
    await expectLater(offline.month('Alexandria', DateTime.utc(2027)),
        throwsA(isA<SocketException>()));
  });

  test('Sunrise is visible and counted down but never scheduled', () {
    final today = day('2026-12-28');
    expect(today.rows[1]['prayerName'], 'الشروق');
    expect(today.alarms.length, 5);
    expect(today.alarms.any((key) => key.startsWith('Sunrise')), isFalse);
    expect(TimeCalculator.remaining([today], 0, DateTime.utc(2026, 12, 28, 4)),
        const Duration(minutes: 30));
  });

  test(
      'next Fajr uses tomorrow and Egypt DST offsets independently of device zone',
      () {
    final days = [
      day('2026-04-23'),
      day('2026-04-24', offset: '+03:00', fajr: '04:48')
    ];
    expect(TimeCalculator.today(days, DateTime.utc(2026, 4, 23, 21, 59)), 0);
    expect(TimeCalculator.today(days, DateTime.utc(2026, 4, 23, 22)), 1);
    expect(TimeCalculator.remaining(days, 0, DateTime.utc(2026, 4, 23, 21)),
        const Duration(hours: 4, minutes: 48));
    final autumn = [day('2026-10-29', offset: '+03:00'), day('2026-10-30')];
    expect(TimeCalculator.today(autumn, DateTime.utc(2026, 10, 29, 21, 30)), 0);
    expect(TimeCalculator.today(autumn, DateTime.utc(2026, 10, 29, 22)), 1);
  });

  test('calendar rejects missing, malformed, unordered or wrong-date data', () {
    final month = DateTime.utc(2026, 12);
    expect(
        () => PrayerApi.parseMonth({'data': []}, month), throwsFormatException);
    final timings = day('2026-12-28').times;
    for (final value in [
      null,
      5,
      'garbage',
      timings['Asr'],
      '2026-12-29T05:00:00+02:00'
    ]) {
      expect(() => PrayerTime.parse('2026-12-28', {...timings, 'Fajr': value}),
          throwsFormatException);
    }
  });
}
