import 'package:flutter/material.dart';
import 'package:salawati/services/format_duration.dart';
import 'package:salawati/services/prayer_api.dart';
import 'package:salawati/widgits/custom_app_bar.dart';

class NextPrayer extends StatelessWidget {
  const NextPrayer({
    super.key,
    required this.now,
    required this.prayer,
    required this.time,
    required this.tomorrow,
    required this.failed,
    required this.onRetry,
  });

  final DateTime now;
  final Prayer prayer;
  final DateTime? time;
  final bool tomorrow;
  final bool failed;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final at = time;
    final compact = MediaQuery.sizeOf(context).height < 720;
    final label = tomorrow ? 'فجر الغد' : prayer.label;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xff0b273e), Color(0xff194a5a)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: CustomPaint(
          painter: MediaQuery.textScalerOf(context).scale(20) > 24
              ? null
              : const _Skyline(),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              14,
              compact ? 12 : 20,
              14,
              compact ? 30 : 42,
            ),
            child: Center(
              child: at == null
                  ? (failed
                        ? RetryMessage(onRetry: onRetry, dark: true)
                        : const Padding(
                            padding: EdgeInsets.all(24),
                            child: CircularProgressIndicator(color: gold),
                          ))
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'باقي على صلاة $label',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xffffdda0),
                            fontSize: 21,
                            height: 1.45,
                          ),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            formatDuration(at.difference(now)),
                            textDirection: TextDirection.ltr,
                            key: const ValueKey('countdown'),
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: compact ? 44 : 54,
                              height: 1.3,
                              fontFamily: 'Roboto',
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        Text(
                          'موعد الصلاة  ${formatClock(at).replaceAll(' ', '\u00a0')}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class RetryMessage extends StatelessWidget {
  const RetryMessage({super.key, required this.onRetry, this.dark = false});
  final VoidCallback onRetry;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.cloud_off_outlined, color: dark ? gold : ink, size: 34),
        const SizedBox(height: 8),
        Text(
          'تعذّر تحديث المواقيت. تحقّق من اتصال الإنترنت.',
          textAlign: TextAlign.center,
          style: TextStyle(color: dark ? Colors.white : ink, fontSize: 18),
        ),
        const SizedBox(height: 12),
        FilledButton.tonal(
          onPressed: onRetry,
          child: const Text('إعادة المحاولة'),
        ),
      ],
    );
  }
}

// Decorative silhouettes stay anchored to the card when text grows.
class _Skyline extends CustomPainter {
  const _Skyline();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final light = Paint()..color = const Color(0xffedce89);
    final moon = Offset(w * .105, 29);
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addOval(Rect.fromCircle(center: moon, radius: 12)),
        Path()..addOval(
          Rect.fromCircle(center: moon + const Offset(5, -4), radius: 11),
        ),
      ),
      light,
    );
    for (final point in const [
      Offset(.19, .17),
      Offset(.88, .21),
      Offset(.94, .42),
      Offset(.07, .52),
      Offset(.79, .08),
      Offset(.16, .37),
    ]) {
      canvas.drawCircle(Offset(w * point.dx, h * point.dy), 1, light);
    }
    final silhouette = Paint()..color = const Color(0xff09253a);
    canvas.drawRect(Rect.fromLTRB(0, h - 9, w, h), silhouette);
    for (final x in [w * .065, w * .94]) {
      canvas.drawRect(Rect.fromLTRB(x - 3, h - 47, x + 3, h - 8), silhouette);
      canvas.drawRect(Rect.fromLTRB(x - 5, h - 43, x + 5, h - 40), silhouette);
      canvas.drawPath(
        Path()
          ..moveTo(x - 4, h - 47)
          ..lineTo(x, h - 62)
          ..lineTo(x + 4, h - 47)
          ..close(),
        silhouette,
      );
    }
    for (final x in [w * .16, w * .84]) {
      canvas.drawPath(
        Path()
          ..moveTo(x - 20, h - 8)
          ..quadraticBezierTo(x - 20, h - 24, x, h - 34)
          ..quadraticBezierTo(x + 20, h - 24, x + 20, h - 8)
          ..close(),
        silhouette,
      );
      canvas.drawCircle(Offset(x, h - 35), 1.6, light);
    }
    canvas.drawLine(
      Offset(w * .35, h - 9),
      Offset(w * .65, h - 9),
      light..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(_Skyline oldDelegate) => false;
}
