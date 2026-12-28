import 'package:salawati/core/app_strings.dart';

String formatDuration(Duration duration) {
  final hours = duration.inHours;
  final minutes = duration.inMinutes % 60;
  if (hours == 0 && minutes == 0) return AppStrings.lessThanMinute;
  return [
    if (hours != 0)
      switch (hours) {
        1 => 'ساعة',
        2 => 'ساعتان',
        <= 10 => '$hours ساعات',
        _ => '$hours ساعة',
      },
    if (minutes != 0)
      switch (minutes) {
        1 => 'دقيقة',
        2 => 'دقيقتان',
        <= 10 => '$minutes دقائق',
        _ => '$minutes دقيقة',
      },
  ].join(' و ');
}
