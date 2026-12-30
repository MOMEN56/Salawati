import 'package:dio/dio.dart';
import 'package:salawati/services/prayer_times.dart';
import 'package:salawati/services/time_calculator.dart';

class PrayerApi {
  PrayerApi(this.dio);

  final Dio dio;

  Future<List<PrayerTime>> fetchMonth(String city, DateTime month) async {
    final response = await dio.get<Object>(
      'https://api.aladhan.com/v1/calendarByCity/${month.year}/${month.month}',
      queryParameters: {
        'city': city,
        'country': 'Egypt',
        'method': 5,
        'timezonestring': TimeCalculator.zoneName,
        'iso8601': true,
      },
    );
    return parseMonth(response.data, month);
  }

  static List<PrayerTime> parseMonth(Object? response, DateTime month) {
    final days = DateTime.utc(month.year, month.month + 1, 0).day;
    final data = response is Map ? response['data'] : null;
    if (data is! List || data.length != days) {
      throw const FormatException('Incomplete prayer calendar');
    }
    return List.generate(days, (index) {
      final item = data[index];
      final timings = item is Map ? item['timings'] : null;
      if (timings is! Map) throw const FormatException('Missing prayer times');
      final date = DateTime.utc(month.year, month.month, index + 1);
      return PrayerTime.parse(date.toIso8601String().substring(0, 10), timings);
    });
  }
}
