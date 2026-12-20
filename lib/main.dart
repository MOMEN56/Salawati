import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:salawati/screens/homescreen.dart';
import 'package:timezone/data/latest.dart' as tz;

void main() {
  tz.initializeTimeZones();
  runApp(const Salawati());
}

class Salawati extends StatelessWidget {
  const Salawati({super.key, this.home = const Homescreen()});
  final Widget home;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'صلواتي',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff143e59)),
        scaffoldBackgroundColor: const Color(0xfff8f7f3),
        fontFamily: 'Amiri-Regular',
      ),
      home: home,
    );
  }
}
