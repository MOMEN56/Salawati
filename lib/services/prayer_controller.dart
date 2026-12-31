import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:salawati/models/prayer_settings.dart';
import 'package:salawati/services/prayer_api.dart';
import 'package:salawati/services/prayer_audio.dart';
import 'package:salawati/services/prayer_times.dart';
import 'package:salawati/services/prayer_times_service.dart';
import 'package:salawati/services/prayer_widget_service.dart';
import 'package:salawati/services/time_calculator.dart';

class PrayerController extends ChangeNotifier {
  PrayerController({DateTime Function()? now, PrayerTimesService? calendar})
      : _now = now ?? DateTime.now {
    _calendar = calendar ?? PrayerTimesService(PrayerApi(_dio));
  }

  final DateTime Function() _now;
  late final PrayerTimesService _calendar;
  final _audio = PrayerAudio();
  final _widgets = PrayerWidgetService();
  final _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 15),
  ));
  PrayerSettings settings = const PrayerSettings();
  AudioAccess access = AudioAccess.ready;
  List<Map<String, String>> rows = [];
  final _countdown = ValueNotifier<PrayerCountdown?>(null);
  ValueListenable<PrayerCountdown?> get countdown => _countdown;
  bool initialized = false;
  bool isLoading = true;
  bool hasError = false;
  bool partialCalendar = false;

  List<PrayerTime> _days = [];
  String? _date;
  int _request = 0;
  int _revision = 0;
  bool _active = true;
  bool _disposed = false;
  Timer? _clock;

  Future<void> initialize() async {
    try {
      await Hive.initFlutter();
      if (!Hive.isAdapterRegistered(0)) {
        Hive.registerAdapter(PrayerTimeAdapter());
      }
      settings = await _audio.read();
      initialized = true;
      await _checkAccess();
      if (!_disposed) await refresh();
    } catch (error) {
      _report(error);
      hasError = true;
      isLoading = false;
      _notify();
    }
  }

  Future<void> change(PrayerSettings next) async {
    if (!initialized) return;
    final revision = ++_revision;
    final changedCity = next.governorate != settings.governorate;
    settings = next;
    if (changedCity) {
      _request++;
      _widgets.invalidate();
      _clock?.cancel();
      _days = [];
      rows = [];
      _date = null;
      _countdown.value = null;
      isLoading = true;
      hasError = partialCalendar = false;
    }
    _notify();
    try {
      final result = await _audio.save(next);
      if (_disposed) return;
      if (_revision == revision) access = result;
      if (changedCity && settings.governorate == next.governorate) {
        await refresh();
      }
    } catch (error) {
      _report(error);
      if (revision != _revision || _disposed) return;
      access = AudioAccess.failed;
      initialized = false;
      await initialize();
      access = AudioAccess.failed;
    }
    _notify();
  }

  Future<void> requestAccess() async {
    try {
      if (access == AudioAccess.failed) {
        await retry();
      } else {
        await _audio.requestAccess();
      }
    } catch (error) {
      _report(error);
      access = AudioAccess.failed;
      _notify();
    }
  }

  Future<void> _checkAccess() async {
    try {
      access = await _audio.restore();
    } catch (error) {
      _report(error);
      access = AudioAccess.failed;
    }
    _notify();
  }

  Future<void> retry() => initialized ? refresh() : initialize();

  Future<void> refresh() async {
    final request = ++_request;
    final city = settings.governorate;
    final current = TimeCalculator.calendarDate(_now());
    isLoading = rows.isEmpty;
    hasError = partialCalendar = false;
    _notify();
    final months = <PrayerTime>[];
    final hadCalendar = _days.isNotEmpty;
    for (var offset = 0; offset <= 1; offset++) {
      final month = DateTime.utc(current.year, current.month + offset);
      try {
        months.addAll(await _calendar.month(city, month));
      } catch (error) {
        _report(error);
        if (_disposed || request != _request) return;
        isLoading = false;
        hasError = months.isEmpty;
        partialCalendar = !hasError;
        if (partialCalendar && hadCalendar) await _schedule(city, request);
        _notify();
        return;
      }
      if (_disposed || request != _request) return;
      // Keep tomorrow's Fajr and scheduled alarms during a background refresh.
      if (offset == 0 && hadCalendar) continue;
      _days = List.of(months);
      unawaited(_widgets.sync(city, _days));
      _tick();
      await _schedule(city, request);
      if (_disposed || request != _request) return;
    }
  }

  Future<void> _schedule(String city, int request) async {
    try {
      final today = TimeCalculator.today(_days, _now());
      if (today < 0) return;
      final events = _days.skip(today).expand((day) => day.alarms).toList();
      final result = await _audio.schedule(city, events);
      if (request != _request) return;
      access = result;
    } catch (error) {
      _report(error);
      access = AudioAccess.failed;
    }
    _notify();
  }

  void _tick() {
    _clock?.cancel();
    final now = _now().toUtc();
    final index = TimeCalculator.today(_days, now);
    if (index < 0) {
      _days = [];
      _date = null;
      rows = [];
      _countdown.value = null;
      return;
    }
    final today = _days[index];
    _countdown.value = TimeCalculator.nextEvent(_days, index, now);
    if (today.date != _date) {
      rows = today.rows;
      _date = today.date;
      isLoading = false;
      _notify();
    }
    if (_active && !_disposed) {
      // At exactly one minute left the label changes again a second later.
      final delay = _countdown.value?.remaining == const Duration(minutes: 1)
          ? const Duration(seconds: 1)
          : Duration(
              seconds: Duration.secondsPerMinute - now.second,
              milliseconds: -now.millisecond,
            );
      _clock = Timer(delay, () {
        final previousDate = _date;
        _tick();
        if (_date != previousDate) refresh();
      });
    }
  }

  void pause() {
    _active = false;
    _clock?.cancel();
  }

  void resume() {
    _active = true;
    if (initialized) {
      _tick();
      unawaited(_widgets.sync(settings.governorate, _days));
      _checkAccess();
      refresh();
    }
  }

  void _report(Object error) {
    if (kDebugMode) {
      debugPrint('Prayer data unavailable (${error.runtimeType})');
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _clock?.cancel();
    _countdown.dispose();
    _dio.close(force: true);
    super.dispose();
  }
}
