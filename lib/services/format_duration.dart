import 'package:salawati/core/app_strings.dart';
import 'package:salawati/services/time_calculator.dart';

String formatCountdown(PrayerCountdown? countdown) {
  if (countdown == null) return AppStrings.nextFajrUnavailable;
  if (countdown.remaining == Duration.zero) {
    return AppStrings.eventNow(countdown.event);
  }
  final duration = formatDuration(countdown.remaining);
  return '${AppStrings.countdown(countdown.event)}: $duration';
}

String formatDuration(Duration duration) {
  if (duration.inMinutes < 1) return AppStrings.lessThanMinute;
  final hours = duration.inHours;
  final minutes = duration.inMinutes % Duration.minutesPerHour;
  return [
    if (hours > 0) AppStrings.hours(hours),
    if (minutes > 0) AppStrings.minutes(minutes),
  ].join(AppStrings.durationSeparator);
}
