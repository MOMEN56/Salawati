import 'package:flutter/material.dart';

class QuranicVerse extends StatelessWidget {
  const QuranicVerse({super.key});

  @override
  Widget build(BuildContext context) {
    double fontSize =
        MediaQuery.sizeOf(context).height.clamp(600.0, 1200.0) * 0.017;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("﴾", style: TextStyle(fontSize: fontSize)),
            const SizedBox(width: 4),
            Text(
              "إِنَّ الصَّلَاةَ كَانَتْ عَلَى الْمُؤْمِنِينَ كِتَابًا مَوْقُوتًا",
              style: TextStyle(fontSize: fontSize),
            ),
            const SizedBox(width: 4),
            Text("﴿", style: TextStyle(fontSize: fontSize)),
            const SizedBox(width: 2),
            Text(":", style: TextStyle(fontSize: fontSize)),
            const SizedBox(width: 2),
            Text("قال تعالى", style: TextStyle(fontSize: fontSize)),
          ],
        ),
      ],
    );
  }
}
