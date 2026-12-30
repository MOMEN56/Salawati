import 'package:flutter/material.dart';
import 'package:salawati/core/app_strings.dart';
import 'package:salawati/core/app_style.dart';
import 'package:salawati/models/prayers_model.dart';
import 'package:salawati/services/format_duration.dart';
import 'package:salawati/services/prayer_controller.dart';
import 'package:salawati/services/time_calculator.dart';
import 'package:salawati/widgits/audio_access_button.dart';
import 'package:salawati/widgits/custom_app_bar.dart';
import 'package:salawati/widgits/no_connection_widget.dart';
import 'package:salawati/widgits/quranic_verse.dart';

class PrayersSection extends StatelessWidget {
  const PrayersSection({super.key, required this.controller});

  final PrayerController controller;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(controller: controller),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, bounds) {
            final height = bounds.maxHeight;
            final unit = MediaQuery.sizeOf(context).height.clamp(600.0, 1200.0);
            final side = (unit * .02).clamp(0.0, bounds.maxWidth * .05);
            final gap = (unit * .02).clamp(0.0, height * .025);

            return Padding(
              padding: EdgeInsets.fromLTRB(side, gap * 2, side, gap),
              child: Column(
                children: [
                  ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: height * .16),
                    child: SingleChildScrollView(
                      child: AudioAccessButton(controller: controller),
                    ),
                  ),
                  Expanded(
                    child: controller.isLoading
                        ? const Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: CircularProgressIndicator(
                                color: AppStyle.gold,
                              ),
                            ),
                          )
                        : controller.hasError
                            ? NoConnectionWidget(onRetry: controller.retry)
                            : Prayers(prayerTimes: controller.rows),
                  ),
                  if (!controller.isLoading && !controller.hasError)
                    ValueListenableBuilder(
                      valueListenable: controller.countdown,
                      builder: (context, countdown, _) {
                        if (countdown == null) return const SizedBox.shrink();
                        return _Countdown(
                          countdown: countdown,
                          fontSize: unit * .021,
                          maxHeight: height * .12,
                          gap: gap,
                        );
                      },
                    ),
                  SizedBox(height: gap * .95),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: height * .10),
                    child: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: QuranicVerse(),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Countdown extends StatelessWidget {
  const _Countdown({
    required this.countdown,
    required this.fontSize,
    required this.maxHeight,
    required this.gap,
  });

  final PrayerCountdown countdown;
  final double fontSize;
  final double maxHeight;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: fontSize, fontWeight: FontWeight.bold);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              textDirection: TextDirection.rtl,
              children: [
                Text(AppStrings.countdown(countdown.event) + " :",
                    textDirection: TextDirection.rtl, style: style),
                SizedBox(width: gap * .5),
                Text(formatDuration(countdown.remaining),
                    textDirection: TextDirection.ltr, style: style),
              ],
            ),
          ),
        ),
        SizedBox(height: gap * .3),
        Container(height: gap * .15, color: Colors.grey),
      ],
    );
  }
}
