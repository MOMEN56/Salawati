import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:salawati/services/convert_to_arabic_number.dart';
import 'package:salawati/widgits/privacy.dart';

const ink = Color(0xff102f45);
const gold = Color(0xffd5ae63);

class CustomAppBar extends StatelessWidget {
  const CustomAppBar({super.key, required this.day});
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final date = convertToArabicNumber(
      DateFormat('EEEE، d MMMM yyyy', 'ar').format(day),
    );
    final title = Row(
      children: [
        const Expanded(
          child: Text(
            'صلواتي',
            style: TextStyle(
              color: ink,
              fontSize: 32,
              height: 1.4,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        IconButton(
          tooltip: 'عن التطبيق وسياسة الخصوصية',
          icon: const Icon(Icons.info_outline_rounded, color: ink),
          onPressed: () => showDialog<void>(
            context: context,
            builder: (_) => const PrivacyDialog(),
          ),
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        title,
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            const Text.rich(
              TextSpan(
                children: [
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Icon(
                      Icons.location_on_outlined,
                      size: 19,
                      color: Color(0xff88682f),
                    ),
                  ),
                  TextSpan(text: ' الإسكندرية، مصر'),
                ],
              ),
              style: TextStyle(
                color: ink,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              date,
              style: const TextStyle(color: Color(0xff455f6a), fontSize: 16),
            ),
          ],
        ),
      ],
    );
  }
}
