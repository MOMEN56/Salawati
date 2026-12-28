import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:salawati/models/prayer_settings.dart';
import 'package:salawati/services/format_duration.dart';
import 'package:salawati/services/prayer_api.dart';
import 'package:salawati/services/prayer_audio.dart';
import 'package:salawati/services/prayer_times.dart';
import 'package:salawati/services/prayer_times_service.dart';
import 'package:salawati/services/time_calculator.dart';

class PrayerController extends ChangeNotifier {
  final _audio = PrayerAudio();
  final _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 15),
  ));
  late final _calendar = PrayerTimesService(PrayerApi(_dio));
  PrayerSettings settings = const PrayerSettings();
  AudioAccess access = AudioAccess.ready;
  List<Map<String, String>> rows = [];
  String remainingTime = '';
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
      _clock?.cancel();
      _days = [];
      rows = [];
      _date = null;
      remainingTime = '';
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
    final now = DateTime.now().toUtc().add(const Duration(hours: 2));
    final current = DateTime.utc(now.year, now.month);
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
      _days = List.of(months);
      _tick();
      // Retain next month's previously scheduled alarms while its cache is loading.
      if (offset == 0 && hadCalendar) continue;
      await _schedule(city, request);
      if (_disposed || request != _request) return;
    }
  }

  Future<void> _schedule(String city, int request) async {
    try {
      final today = TimeCalculator.today(_days, DateTime.now().toUtc());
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
    final now = DateTime.now().toUtc();
    final index = TimeCalculator.today(_days, now);
    if (index < 0) return;
    final today = _days[index];
    if (today.date != _date) {
      rows = today.rows;
      _date = today.date;
    }
    final left = TimeCalculator.remaining(_days, index, now);
    remainingTime = left == null ? '' : formatDuration(left);
    isLoading = false;
    _notify();
    if (_active && !_disposed) {
      // This timer only updates the visible countdown. Android owns all alarms.
      _clock = Timer(Duration(seconds: 60 - now.second), () {
        final next = TimeCalculator.today(_days, DateTime.now().toUtc());
        if (next < 0 || _days[next].date != _date) {
          refresh();
        } else {
          _tick();
        }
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
    _dio.close(force: true);
    super.dispose();
  }
}
