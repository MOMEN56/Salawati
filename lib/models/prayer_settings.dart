import 'package:salawati/core/app_strings.dart';

class PrayerSettings {
  const PrayerSettings({
    this.governorate = 'Alexandria',
    this.prayerReminderEnabled = true,
    this.adhanEnabled = true,
    bool duaAfterAdhanEnabled = false,
  }) : duaAfterAdhanEnabled = adhanEnabled && duaAfterAdhanEnabled;

  final String governorate;
  final bool prayerReminderEnabled;
  final bool adhanEnabled;
  final bool duaAfterAdhanEnabled;

  bool get hasAudio => prayerReminderEnabled || adhanEnabled;

  PrayerSettings copyWith({
    String? governorate,
    bool? prayerReminderEnabled,
    bool? adhanEnabled,
    bool? duaAfterAdhanEnabled,
  }) {
    return PrayerSettings(
      governorate: governorate ?? this.governorate,
      prayerReminderEnabled:
          prayerReminderEnabled ?? this.prayerReminderEnabled,
      adhanEnabled: adhanEnabled ?? this.adhanEnabled,
      duaAfterAdhanEnabled: this.adhanEnabled &&
          (duaAfterAdhanEnabled ?? this.duaAfterAdhanEnabled),
    );
  }

  static const _city = 'governorate';
  static const _reminder = 'prayer_reminder_enabled';
  static const _adhan = 'adhan_enabled';
  static const _dua = 'dua_after_adhan_enabled';

  factory PrayerSettings.fromMap(Map values) {
    final city = values[_city];
    return PrayerSettings(
      governorate: city is String && AppStrings.governorates.containsKey(city)
          ? city
          : const PrayerSettings().governorate,
      prayerReminderEnabled: values[_reminder] != false,
      adhanEnabled: values[_adhan] != false,
      duaAfterAdhanEnabled: values[_dua] == true,
    );
  }

  Map<String, Object> toMap() => {
        _city: governorate,
        _reminder: prayerReminderEnabled,
        _adhan: adhanEnabled,
        _dua: duaAfterAdhanEnabled,
      };
}
