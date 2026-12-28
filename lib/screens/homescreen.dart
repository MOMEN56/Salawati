import 'package:flutter/material.dart';
import 'package:salawati/services/prayer_controller.dart';
import 'package:salawati/widgits/prayers_section.dart';

class Homescreen extends StatefulWidget {
  const Homescreen({super.key});

  @override
  State<Homescreen> createState() => _HomescreenState();
}

class _HomescreenState extends State<Homescreen> {
  final controller = PrayerController();
  late final AppLifecycleListener lifecycle;

  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(
      onPause: controller.pause,
      onResume: controller.resume,
    );
    controller.initialize();
  }

  @override
  void dispose() {
    lifecycle.dispose();
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => PrayersSection(controller: controller),
    );
  }
}
