import 'package:flutter/material.dart';
import 'package:salawati/services/format_duration.dart';
import 'package:salawati/services/prayer_api.dart';
import 'package:salawati/widgits/custom_app_bar.dart';

class Prayers extends StatelessWidget {
  const Prayers({
    super.key,
    required this.prayerTimes,
    required this.next,
    required this.compact,
  });

  final Schedule prayerTimes;
  final Prayer? next;
  final bool compact;

  static const _icons = {
    Prayer.fajr: Icons.nights_stay_outlined,
    Prayer.sunrise: Icons.wb_twilight,
    Prayer.dhuhr: Icons.wb_sunny_outlined,
    Prayer.asr: Icons.wb_cloudy_outlined,
    Prayer.maghrib: Icons.wb_twilight_outlined,
    Prayer.isha: Icons.bedtime_outlined,
  };

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xffe3e5df)),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Column(
          children: [
            for (final prayer in Prayer.values) ...[
              if (prayer != Prayer.fajr)
                const Divider(
                  height: 1,
                  indent: 14,
                  endIndent: 14,
                  color: Color(0xffedf0ed),
                ),
              _entry(prayer),
            ],
          ],
        ),
      ),
    );
  }

  Widget _entry(Prayer prayer) {
    final active = next == prayer;
    final color = active ? const Color(0xff795219) : ink;
    final style = TextStyle(
      fontSize: compact ? 20 : 22,
      color: color,
      height: 1.5,
      fontWeight: active ? FontWeight.bold : FontWeight.normal,
    );
    return Semantics(
      selected: active,
      container: true,
      child: Container(
        key: ValueKey(prayer),
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: 12,
          vertical: compact ? 7 : 10,
        ),
        decoration: BoxDecoration(
          color: active ? const Color(0xfffff3d9) : null,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          children: [
            Text.rich(
              TextSpan(
                children: [
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(end: 12),
                      child: Icon(
                        _icons[prayer],
                        size: 22,
                        color: active ? color : const Color(0xff4c7181),
                      ),
                    ),
                  ),
                  TextSpan(text: prayer.label),
                ],
              ),
              style: style,
            ),
            Text(formatClock(prayerTimes[prayer]!), style: style),
          ],
        ),
      ),
    );
  }
}
