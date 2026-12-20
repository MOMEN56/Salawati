import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class PrivacyDialog extends StatelessWidget {
  const PrivacyDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('عن صلواتي'),
      content: SizedBox(
        width: 440,
        child: FutureBuilder<String>(
          future: rootBundle.loadString('PRIVACY.md'),
          builder: (context, snapshot) {
            if (!snapshot.hasData) return const LinearProgressIndicator();
            final policy = snapshot.data!.replaceAll(
              RegExp(r'^#+ ', multiLine: true),
              '',
            );
            return SelectableText(
              'المواقيت بتوقيت مصر، وفق طريقة الهيئة المصرية العامة للمساحة عبر AlAdhan. اسحب لأسفل لتحديث المواقيت.\n\n$policy',
              style: const TextStyle(fontSize: 17, height: 1.65),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('إغلاق'),
        ),
      ],
    );
  }
}
