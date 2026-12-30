import 'package:flutter/material.dart';
import 'package:salawati/core/app_strings.dart';
import 'package:salawati/core/app_style.dart';
import 'package:salawati/services/prayer_controller.dart';
import 'package:salawati/widgits/audio_access_button.dart';
import 'package:salawati/widgits/settings_bottom_sheet.dart';

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  const CustomAppBar({super.key, required this.controller});

  final PrayerController controller;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  void _openSettings(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) => SettingsBottomSheet(
          settings: controller.settings,
          onChanged: controller.change,
          footer: AudioAccessButton(controller: controller, showPlatform: true),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final isArabic =
        View.of(context).platformDispatcher.locale.languageCode == 'ar';
    final settings = IconButton(
      onPressed: controller.initialized ? () => _openSettings(context) : null,
      tooltip: AppStrings.settings,
      icon: const Icon(Icons.settings, color: Colors.black),
    );
    // Reserve equal space on both sides so the title stays centered.
    const spacer = SizedBox(width: kMinInteractiveDimension);

    return Container(
      decoration: const BoxDecoration(
        color: AppStyle.gold,
        boxShadow: [
          BoxShadow(
            color: Color(0x4D000000),
            blurRadius: 8,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 5,
        leadingWidth: kMinInteractiveDimension,
        leading: isRtl ? spacer : settings,
        actions: [isRtl ? settings : spacer],
        centerTitle: true,
        titleSpacing: 0,
        title: SizedBox(
          height: kToolbarHeight,
          child: Align(
            alignment: Alignment.topCenter,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  isArabic ? AppStrings.arabicAppName : AppStrings.appTitle,
                  style: const TextStyle(
                      fontSize: 30, fontFamily: 'Amiri-Regular'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
