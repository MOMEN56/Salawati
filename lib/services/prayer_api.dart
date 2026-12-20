import 'package:dio/dio.dart';
import 'package:intl/intl.dart';
import 'package:timezone/timezone.dart' as tz;

enum Prayer {
  fajr('Fajr', 'الفجر'),
  sunrise('Sunrise', 'الشروق'),
  dhuhr('Dhuhr', 'الظهر'),
  asr('Asr', 'العصر'),
  maghrib('Maghrib', 'المغرب'),
  isha('Isha', 'العشاء');

  const Prayer(this.apiKey, this.label);
  final String apiKey;
  final String label;
}

typedef Schedule = Map<Prayer, tz.TZDateTime>;
typedef FetchDay = Future<Schedule> Function(tz.TZDateTime day);

tz.Location get cairo => tz.getLocation('Africa/Cairo');

tz.TZDateTime egyptDate(DateTime instant) => tz.TZDateTime.from(instant, cairo);

tz.TZDateTime nextDay(tz.TZDateTime day) =>
    tz.TZDateTime(cairo, day.year, day.month, day.day + 1);

Prayer? nextPrayer(Schedule times, DateTime now) {
  for (final prayer in Prayer.values) {
    if (prayer != Prayer.sunrise && times[prayer]!.isAfter(now)) {
      return prayer;
    }
  }
  return null;
}

class PrayerApi {
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: 'https://api.aladhan.com/v1/',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 12),
    ),
  );

  void close() => _dio.close(force: true);

  Future<Schedule> fetchDay(tz.TZDateTime day) async {
    final date = DateFormat('dd-MM-yyyy', 'en').format(day);
    final response = await _dio.get<Map<String, dynamic>>(
      'timingsByCity/$date',
      queryParameters: const {
        'city': 'Alexandria',
        'country': 'Egypt',
        'method': 5,
      },
    );
    final data = response.data?['data'];
    if (data?['date']?['gregorian']?['date'] != date) {
      throw const FormatException('Unexpected prayer date');
    }
    return parseTimes(day, data['timings'] as Map<String, dynamic>);
  }

  static Schedule parseTimes(tz.TZDateTime day, Map<String, dynamic> raw) {
    final times = <Prayer, tz.TZDateTime>{};
    for (final prayer in Prayer.values) {
      final value = raw[prayer.apiKey];
      final match = RegExp(
        r'^([01]\d|2[0-3]):([0-5]\d)(?:\s|$)',
      ).firstMatch(value is String ? value : '');
      if (match == null) {
        throw FormatException('Invalid time for ${prayer.apiKey}');
      }
      final instant = tz.TZDateTime(
        cairo,
        day.year,
        day.month,
        day.day,
        int.parse(match[1]!),
        int.parse(match[2]!),
      );
      if (times.isNotEmpty && !instant.isAfter(times.values.last)) {
        throw const FormatException('Unexpected schedule order');
      }
      times[prayer] = instant;
    }
    return times;
  }
}
