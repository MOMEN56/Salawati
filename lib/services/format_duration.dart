String formatDuration(Duration duration) {
  if (duration <= Duration.zero) return '00:00:00';
  // Keep the last second visible until the event actually starts.
  final seconds =
      (duration.inMicroseconds / Duration.microsecondsPerSecond).ceil();
  String twoDigits(int value) => value.toString().padLeft(2, '0');
  final hours = seconds ~/ Duration.secondsPerHour;
  final minutes = seconds ~/ Duration.secondsPerMinute % 60;
  return '${twoDigits(hours)}:${twoDigits(minutes)}:${twoDigits(seconds % 60)}';
}
