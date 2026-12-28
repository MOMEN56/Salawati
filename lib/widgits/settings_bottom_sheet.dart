import 'package:flutter/material.dart';
import 'package:salawati/core/app_strings.dart';
import 'package:salawati/core/app_style.dart';
import 'package:salawati/models/prayer_settings.dart';
import 'package:salawati/widgits/governorate_selector.dart';

class SettingsBottomSheet extends StatelessWidget {
  const SettingsBottomSheet({
    super.key,
    required this.settings,
    required this.onChanged,
    this.footer,
  });

  final PrayerSettings settings;
  final ValueChanged<PrayerSettings> onChanged;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final gap = AppStyle.spacing(context);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(gap, 0, gap, gap),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                AppStrings.settings,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: gap),
              GovernorateSelector(
                value: settings.governorate,
                onChanged: (city) =>
                    onChanged(settings.copyWith(governorate: city)),
              ),
              SizedBox(height: gap),
              _option(
                  AppStrings.reminder,
                  settings.prayerReminderEnabled,
                  (value) => onChanged(
                      settings.copyWith(prayerReminderEnabled: value))),
              const Divider(height: 1, color: Colors.black12),
              _option(AppStrings.adhan, settings.adhanEnabled,
                  (value) => onChanged(settings.copyWith(adhanEnabled: value))),
              const Divider(height: 1, color: Colors.black12),
              _option(
                  AppStrings.dua,
                  settings.duaAfterAdhanEnabled,
                  settings.adhanEnabled
                      ? (value) => onChanged(
                          settings.copyWith(duaAfterAdhanEnabled: value))
                      : null),
              if (footer != null) footer!,
            ],
          ),
        ),
      ),
    );
  }

  Widget _option(String label, bool value, ValueChanged<bool>? onChanged) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label,
          style: TextStyle(
              fontSize: 18,
              color: onChanged == null ? Colors.grey.shade500 : null)),
      controlAffinity: ListTileControlAffinity.trailing,
      activeTrackColor: AppStyle.gold,
      activeColor: Colors.white,
      inactiveTrackColor: Colors.grey.shade200,
      inactiveThumbColor:
          onChanged == null ? Colors.grey.shade400 : Colors.grey.shade500,
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      value: value,
      onChanged: onChanged,
    );
  }
}
