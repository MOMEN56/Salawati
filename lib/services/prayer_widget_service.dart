import 'package:flutter/foundation.dart';
import 'package:salawati/services/prayer_channel.dart';
import 'package:salawati/services/prayer_times.dart';

class PrayerWidgetService {
  String? _city;
  List<PrayerTime> _sent = const [];

  void invalidate() {
    _city = null;
    _sent = const [];
  }

  Future<void> sync(String city, List<PrayerTime> days) async {
    if (!supportsPrayerChannel || days.isEmpty) return;
    try {
      if (_city == city && _unchanged(days)) return;
      _city = city;
      _sent = days;
      final accepted = await prayerChannel.invokeMethod<Object?>(
        'syncWidgetCalendar',
        {
          'governorate': city,
          'days': [
            for (final day in days)
              {
                'date': day.date,
                'events': day.events.map(
                  (name, time) => MapEntry(name, time.millisecondsSinceEpoch),
                ),
              },
          ],
        },
      );
      if (accepted != true && identical(_sent, days)) invalidate();
    } catch (error) {
      // Allow the next refresh to retry without affecting the prayer screen.
      if (identical(_sent, days)) invalidate();
      if (kDebugMode) {
        debugPrint('Widget sync unavailable (${error.runtimeType})');
      }
    }
  }

  bool _unchanged(List<PrayerTime> days) {
    if (days.length != _sent.length) return false;
    for (var i = 0; i < days.length; i++) {
      if (identical(days[i], _sent[i])) continue;
      if (days[i].date != _sent[i].date ||
          !mapEquals(days[i].events, _sent[i].events)) {
        return false;
      }
    }
    return true;
  }
}
