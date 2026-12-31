import 'package:salawati/services/prayer_times.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

typedef PrayerCountdown = ({String event, Duration remaining});

class TimeCalculator {
  static const zoneName = 'Africa/Cairo';
  static final _zone = _loadZone();

  static tz.Location _loadZone() {
    tzdata.initializeTimeZones();
    return tz.getLocation(zoneName);
  }

  // This key represents a calendar date, not the instant of local midnight.
  static DateTime calendarDate(DateTime now) {
    final local = tz.TZDateTime.from(now, _zone);
    return DateTime.utc(local.year, local.month, local.day);
  }

  static int today(List<PrayerTime> days, DateTime now) {
    final date = calendarDate(now);
    return days.indexWhere((day) => day.calendarDate == date);
  }

  static PrayerCountdown? nextEvent(
      List<PrayerTime> days, int index, DateTime now) {
    if (index < 0 || index >= days.length) return null;
    final day = days[index];
    for (final event in day.events.entries) {
      if (event.value.isAfter(now)) {
        return (event: event.key, remaining: event.value.difference(now));
      }
      // Keep the current event visible until its scheduled minute ends.
      if (now.difference(event.value) < const Duration(minutes: 1)) {
        return (event: event.key, remaining: Duration.zero);
      }
    }

    if (index + 1 >= days.length) return null;
    final tomorrow = days[index + 1];
    if (tomorrow.calendarDate.difference(day.calendarDate).inDays != 1) {
      return null;
    }
    final fajr = tomorrow.events['Fajr']!;
    if (!fajr.isAfter(now)) return null;
    return (event: 'Fajr', remaining: fajr.difference(now));
  }

  static Duration? remaining(List<PrayerTime> days, int index, DateTime now) =>
      nextEvent(days, index, now)?.remaining;
}
