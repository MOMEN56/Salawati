import 'package:hive/hive.dart';
import 'package:salawati/services/prayer_api.dart';
import 'package:salawati/services/prayer_times.dart';

class PrayerTimesService {
  PrayerTimesService(this.api);
  final PrayerApi api;

  Future<List<PrayerTime>> month(String city, DateTime month) async {
    final box = await Hive.openBox<List>('prayer_calendars');
    final key = '$city-${month.year}-${month.month}';
    final cached = box.get(key);
    if (cached != null &&
        cached.isNotEmpty &&
        cached.every((day) => day is PrayerTime)) {
      return cached.cast<PrayerTime>();
    }
    final days = await api.fetchMonth(city, month);
    await box.put(key, days);
    final previous = DateTime.utc(month.year, month.month - 2);
    await box.delete('$city-${previous.year}-${previous.month}');
    return days;
  }
}
