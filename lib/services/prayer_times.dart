import 'package:hive/hive.dart';
import 'package:salawati/core/app_strings.dart';

part 'prayer_times.g.dart';

@HiveType(typeId: 0)
class PrayerTime {
  @HiveField(0)
  final String date;
  @HiveField(1)
  final String fajr;
  @HiveField(2)
  final String sunrise;
  @HiveField(3)
  final String dhuhr;
  @HiveField(4)
  final String asr;
  @HiveField(5)
  final String maghrib;
  @HiveField(6)
  final String isha;

  PrayerTime({
    required this.date,
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
  });

  factory PrayerTime.parse(String date, Map timings) {
    final values = <String>[];
    DateTime? previous;
    for (final name in AppStrings.prayers.keys) {
      final value = timings[name];
      if (value is! String ||
          !value.startsWith('${date}T') ||
          !_timestamp.hasMatch(value)) {
        throw const FormatException('Invalid prayer time');
      }
      final instant = DateTime.parse(value);
      if (previous != null && !instant.isAfter(previous)) {
        throw const FormatException('Unordered prayer times');
      }
      previous = instant;
      values.add(value);
    }
    return PrayerTime(
        date: date,
        fajr: values[0],
        sunrise: values[1],
        dhuhr: values[2],
        asr: values[3],
        maghrib: values[4],
        isha: values[5]);
  }

  static final _timestamp = RegExp(
    r'^\d{4}-\d{2}-\d{2}T(?:[01]\d|2[0-3]):[0-5]\d:00\+0[23]:00$',
  );

  Map<String, String> get times => {
        'Fajr': fajr,
        'Sunrise': sunrise,
        'Dhuhr': dhuhr,
        'Asr': asr,
        'Maghrib': maghrib,
        'Isha': isha,
      };

  List<Map<String, String>> get rows => [
        for (final time in times.entries)
          {
            'time': time.value.substring(11, 16),
            'prayerName': AppStrings.prayers[time.key]!
          },
      ];

  Iterable<String> get alarms sync* {
    for (final time in times.entries) {
      if (time.key != 'Sunrise') {
        yield '${time.key}:${DateTime.parse(time.value).millisecondsSinceEpoch}';
      }
    }
  }

  DateTime startUtc(PrayerTime? previous) {
    // At the spring transition the first Egyptian wall time is 01:00.
    final offset = previous?.isha.endsWith('+02:00') == true
        ? '+02:00'
        : fajr.substring(19);
    return DateTime.parse('${date}T00:00:00$offset');
  }
}
