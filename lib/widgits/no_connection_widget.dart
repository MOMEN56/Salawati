import 'package:flutter/material.dart';
import 'package:salawati/core/app_strings.dart';
import 'package:salawati/core/app_style.dart';

class NoConnectionWidget extends StatelessWidget {
  const NoConnectionWidget({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final fontSize = AppStyle.spacing(context);

    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off, color: Colors.red, size: 80),
            const SizedBox(height: 20),
            Text(
              AppStrings.noConnection,
              style: TextStyle(fontSize: fontSize, color: Colors.red),
            ),
            ElevatedButton(
              onPressed: onRetry,
              child: Text(
                AppStrings.retry,
                style: TextStyle(fontSize: fontSize),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
