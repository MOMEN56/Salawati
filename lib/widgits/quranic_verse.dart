import 'package:flutter/material.dart';

class QuranicVerse extends StatelessWidget {
  const QuranicVerse({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        Text(
          '﴿ إِنَّ الصَّلَاةَ كَانَتْ عَلَى الْمُؤْمِنِينَ كِتَابًا مَوْقُوتًا ﴾',
          textAlign: TextAlign.center,
          style: TextStyle(color: Color(0xff294a58), fontSize: 17, height: 1.8),
        ),
        Text(
          'سورة النساء · ١٠٣',
          style: TextStyle(color: Color(0xff74572b), fontSize: 14),
        ),
      ],
    );
  }
}
