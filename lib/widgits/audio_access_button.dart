import 'package:flutter/material.dart';
import 'package:salawati/core/app_strings.dart';
import 'package:salawati/services/prayer_audio.dart';
import 'package:salawati/services/prayer_controller.dart';

class AudioAccessButton extends StatelessWidget {
  const AudioAccessButton(
      {super.key, required this.controller, this.showPlatform = false});

  final PrayerController controller;
  final bool showPlatform;

  @override
  Widget build(BuildContext context) {
    final message = switch (controller.access) {
      AudioAccess.exact => AppStrings.exact,
      AudioAccess.notifications => AppStrings.notifications,
      AudioAccess.failed => AppStrings.audioError,
      AudioAccess.unsupported when showPlatform => AppStrings.androidOnly,
      _ => null,
    };
    final showAccess = message != null && controller.settings.hasAudio;
    if (!showAccess && !controller.partialCalendar) {
      return const SizedBox.shrink();
    }
    return TextButton(
      onPressed: !showAccess
          ? controller.retry
          : controller.access == AudioAccess.unsupported
              ? null
              : controller.requestAccess,
      child: Text(showAccess ? message : AppStrings.cacheWarning,
          textAlign: TextAlign.center, textDirection: TextDirection.rtl),
    );
  }
}
