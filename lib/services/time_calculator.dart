import 'package:salawati/services/prayer_times.dart';

class TimeCalculator {
  static int today(List<PrayerTime> days, DateTime now) {
    for (var index = days.length - 1; index >= 0; index--) {
      final previous = index == 0 ? null : days[index - 1];
      if (!days[index].startUtc(previous).isAfter(now)) return index;
    }
    return -1;
  }

  static Duration? remaining(List<PrayerTime> days, int index, DateTime now) {
    for (final day in days.skip(index).take(2)) {
      for (final value in day.times.values) {
        final time = DateTime.parse(value);
        if (time.isAfter(now)) return time.difference(now);
      }
    }
    return null;
  }
}
