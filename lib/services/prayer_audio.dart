import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:hive/hive.dart';
import 'package:salawati/models/prayer_settings.dart';

enum AudioAccess { ready, notifications, exact, unsupported, failed }

class PrayerAudio {
  static const _channel = MethodChannel('salawati/prayers');
  bool get _android =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<PrayerSettings> read() async {
    final values = _android
        ? await _channel.invokeMapMethod<String, Object>('settings')
        : (await Hive.openBox<Map>('audio')).get('settings');
    final settings = PrayerSettings.fromMap(values ?? const {});
    if (values != null && !mapEquals(values, settings.toMap())) {
      await save(settings);
    }
    return settings;
  }

  Future<AudioAccess> save(PrayerSettings settings) async {
    if (_android) return _invoke('save', settings.toMap());
    await Hive.box<Map>('audio').put('settings', settings.toMap());
    return AudioAccess.unsupported;
  }

  Future<AudioAccess> restore() => _invoke('restore');

  Future<AudioAccess> schedule(String city, List<String> events) =>
      _invoke('schedule', {'governorate': city, 'events': events});

  Future<void> requestAccess() => _channel.invokeMethod<void>('requestAccess');

  Future<AudioAccess> _invoke(String method, [Object? arguments]) async {
    if (!_android) return AudioAccess.unsupported;
    final result = await _channel.invokeMethod<String>(method, arguments);
    return AudioAccess.values.firstWhere(
      (access) => access.name == result,
      orElse: () => AudioAccess.failed,
    );
  }
}
