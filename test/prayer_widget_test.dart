import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:salawati/models/prayer_settings.dart';
import 'package:salawati/services/prayer_api.dart';
import 'package:salawati/services/prayer_audio.dart';
import 'package:salawati/services/prayer_channel.dart';
import 'package:salawati/services/prayer_controller.dart';
import 'package:salawati/services/prayer_times.dart';
import 'package:salawati/services/prayer_times_service.dart';
import 'package:salawati/services/prayer_widget_service.dart';

PrayerTime _day(String date, {String fajr = '05:00'}) =>
    PrayerTime.parse(date, {
      'Fajr': '${date}T$fajr:00+02:00',
      'Sunrise': '${date}T06:30:00+02:00',
      'Dhuhr': '${date}T12:00:00+02:00',
      'Asr': '${date}T15:00:00+02:00',
      'Maghrib': '${date}T17:00:00+02:00',
      'Isha': '${date}T18:30:00+02:00',
    });

class _Offline extends Fake implements PrayerApi {
  @override
  Future<List<PrayerTime>> fetchMonth(String city, DateTime month) {
    fail('The widget must reuse the Hive calendar');
  }
}

class _Calendar extends Fake implements PrayerTimesService {
  final pending = Completer<List<PrayerTime>>();

  @override
  Future<List<PrayerTime>> month(String city, DateTime month) async {
    if (city == 'Cairo') return pending.future;
    if (month.month == 12) return [_day('2026-12-31')];
    return [_day('2027-01-01')];
  }
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = binding.defaultBinaryMessenger;
  late List<Map> syncs;
  late List<Map> alarms;
  late bool failSync;

  setUp(() {
    syncs = [];
    alarms = [];
    failSync = false;
    messenger.setMockMethodCallHandler(prayerChannel, (call) async {
      if (call.method == 'syncWidgetCalendar') {
        syncs.add(call.arguments as Map);
        if (failSync) throw PlatformException(code: 'unavailable');
        return true;
      }
      if (call.method == 'schedule') alarms.add(call.arguments as Map);
      return 'ready';
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(prayerChannel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  PrayerController controller(PrayerTimesService service) {
    final controller = PrayerController(
      now: () => DateTime.utc(2026, 12, 31, 12),
      calendar: service,
    )
      ..initialized = true
      ..pause();
    addTearDown(controller.dispose);
    return controller;
  }

  test('offline Hive loads both months with sunrise while audio is disabled',
      () async {
    final directory = await Directory.systemTemp.createTemp('salawati_test');
    Hive.init(directory.path);
    if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(PrayerTimeAdapter());
    final box = await Hive.openBox<List>('prayer_calendars');
    addTearDown(() async {
      await Hive.deleteFromDisk();
      await directory.delete();
    });
    await box.put('Alexandria-2026-12', [_day('2026-12-31')]);
    await box.put('Alexandria-2027-1', [_day('2027-01-01')]);
    await box.close();

    final app = controller(PrayerTimesService(_Offline()))
      ..settings = const PrayerSettings(
        adhanEnabled: false,
        prayerReminderEnabled: false,
      );
    await app.refresh();
    expect(app.hasError, isFalse);
    expect(syncs.map((sync) => (sync['days'] as List).length), [1, 2]);
    final days = syncs.last['days'] as List;
    expect(days.map((day) => day['date']), ['2026-12-31', '2027-01-01']);
    final events = days.first['events'] as Map;
    expect(events.keys, ['Fajr', 'Sunrise', 'Dhuhr', 'Asr', 'Maghrib', 'Isha']);
    expect(events['Sunrise'],
        DateTime.utc(2026, 12, 31, 4, 30).millisecondsSinceEpoch);
    final scheduled = alarms.last['events'] as List;
    expect(scheduled, hasLength(10));
    expect(scheduled.any((key) => key.startsWith('Sunrise:')), isFalse);
    await app.refresh();
    expect(syncs, hasLength(2));
  });

  test('same content is skipped but same-date corrections are sent', () async {
    final service = PrayerWidgetService();
    await service.sync('Cairo', [_day('2026-12-31')]);
    await service.sync('Cairo', [_day('2026-12-31')]);
    await service.sync('Cairo', [_day('2026-12-31', fajr: '05:01')]);
    expect(syncs, hasLength(2));
  });

  test('late governorate data cannot replace a newer selection', () async {
    final calendar = _Calendar();
    final app = controller(calendar);
    final loading = app.change(const PrayerSettings(governorate: 'Cairo'));
    await Future<void>.delayed(Duration.zero);
    await app.change(const PrayerSettings(governorate: 'Giza'));
    calendar.pending.complete([_day('2026-12-31')]);
    await loading;
    expect(syncs.map((data) => data['governorate']), ['Giza', 'Giza']);
    expect(alarms.map((data) => data['governorate']), ['Giza', 'Giza']);
  });

  test(
      'a failed sync is retried on resume without breaking the screen or audio',
      () async {
    final app = controller(_Calendar());
    failSync = true;
    await app.refresh();
    await Future<void>.delayed(Duration.zero);
    expect(app.rows, hasLength(6));
    expect(app.isLoading || app.hasError, isFalse);
    expect(app.access, AudioAccess.ready);
    expect(alarms, hasLength(2));
    failSync = false;
    app.resume();
    await Future<void>.delayed(Duration.zero);
    app.pause();
    expect(syncs, hasLength(3));
    expect(syncs.last['days'], hasLength(2));
  });

  test('unsupported platforms do not invoke the widget channel', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await PrayerWidgetService().sync('Cairo', [_day('2026-12-31')]);
    expect(syncs, isEmpty);
  });
}
