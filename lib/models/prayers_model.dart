import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:salawati/services/convert_to_arabic_number.dart';

class Prayers extends StatelessWidget {
  final List<Map<String, String>> prayerTimes;

  const Prayers({super.key, required this.prayerTimes});

  String formatTime12Hour(String time) {
    try {
      DateTime dateTime = DateFormat("HH:mm").parse(time);
      String formattedTime = DateFormat("h:mm a").format(dateTime);

      formattedTime = formattedTime.replaceAll('AM', 'ص').replaceAll('PM', 'م');

      return formattedTime;
    } catch (e) {
      print("Error formatting time: $e");
      return time;
    }
  }

  @override
  Widget build(BuildContext context) {
    final unit = MediaQuery.sizeOf(context).height.clamp(600.0, 1200.0);
    return Column(
      children: [
        for (final prayer in prayerTimes)
          Expanded(
            child: LayoutBuilder(
              builder: (context, row) {
                // Give text priority over the original vertical spacing.
                final textHeight =
                    MediaQuery.textScalerOf(context).scale(unit * .033) * 1.8;
                final gap = ((row.maxHeight - textHeight) / 2).clamp(
                  0.0,
                  unit * .03,
                );
                final line = (unit * .003).clamp(0.0, row.maxHeight * .04);
                return Column(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          _cell(
                            convertToArabicNumber(
                              formatTime12Hour(prayer['time']!),
                            ),
                            unit * .03,
                            Alignment.centerLeft,
                          ),
                          _cell(
                            prayer['prayerName']!,
                            unit * .033,
                            Alignment.centerRight,
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: gap * .9),
                    Container(height: line, color: Colors.grey),
                    SizedBox(height: gap),
                  ],
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _cell(String text, double size, Alignment alignment) {
    return Expanded(
      child: SizedBox.expand(
        child: FittedBox(
          alignment: alignment,
          fit: BoxFit.scaleDown,
          child: Text(text, style: TextStyle(fontSize: size)),
        ),
      ),
    );
  }
}
