import 'package:salawati/services/convert_to_arabic_number.dart';

String formatDuration(Duration duration) {
  final seconds = duration.isNegative
      ? 0
      : (duration.inMilliseconds / 1000).ceil();
  final fields = [seconds ~/ 3600, seconds ~/ 60 % 60, seconds % 60];
  return convertToArabicNumber(
    fields.map((n) => n.toString().padLeft(2, '0')).join(':'),
  );
}

String formatClock(DateTime time) {
  final hour = time.hour % 12;
  final minute = time.minute.toString().padLeft(2, '0');
  return convertToArabicNumber(
    '${hour == 0 ? 12 : hour}:$minute ${time.hour < 12 ? "ص" : "م"}',
  );
}
