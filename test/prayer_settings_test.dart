import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salawati/core/app_strings.dart';
import 'package:salawati/models/prayer_settings.dart';
import 'package:salawati/screens/homescreen.dart';
import 'package:salawati/services/prayer_audio.dart';
import 'package:salawati/services/prayer_controller.dart';
import 'package:salawati/widgits/custom_app_bar.dart';
import 'package:salawati/widgits/prayers_section.dart';
import 'package:salawati/widgits/settings_bottom_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('defaults and eight saved switch combinations', () {
    final defaults = PrayerSettings.fromMap({});
    expect(defaults.governorate, 'Alexandria');
    expect(defaults.prayerReminderEnabled, isTrue);
    expect(defaults.adhanEnabled, isTrue);
    expect(defaults.duaAfterAdhanEnabled, isFalse);
    for (var mask = 0; mask < 8; mask++) {
      final restored = PrayerSettings.fromMap({
        'prayer_reminder_enabled': mask & 4 != 0,
        'adhan_enabled': mask & 2 != 0,
        'dua_after_adhan_enabled': mask & 1 != 0,
      });
      expect(restored.prayerReminderEnabled, mask & 4 != 0);
      expect(restored.adhanEnabled, mask & 2 != 0);
      expect(restored.duaAfterAdhanEnabled, mask & 3 == 3);
    }
  });

  test('save, restart, invalid storage repair, and no startup overwrite',
      () async {
    const channel = MethodChannel('salawati/prayers');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var stored = <String, Object>{
      ...const PrayerSettings().toMap(),
      'adhan_enabled': false,
      'dua_after_adhan_enabled': true
    };
    var writes = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'settings') return stored;
      expect(call.method, 'save');
      stored = Map<String, Object>.from(call.arguments as Map);
      writes++;
      return 'ready';
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final disabled = await PrayerAudio().read();
    expect(stored['dua_after_adhan_enabled'], isFalse);
    expect(disabled.copyWith(duaAfterAdhanEnabled: true).duaAfterAdhanEnabled,
        isFalse);
    expect(writes, 1);
    final enabled = disabled.copyWith(adhanEnabled: true);
    expect(enabled.duaAfterAdhanEnabled, isFalse);
    await PrayerAudio().save(enabled.copyWith(duaAfterAdhanEnabled: true));
    final afterRestart = await PrayerAudio().read();
    expect(afterRestart.duaAfterAdhanEnabled, isTrue);
    expect(writes, 2);
    await PrayerAudio().save(afterRestart.copyWith(adhanEnabled: false));
    expect(stored['prayer_reminder_enabled'], isTrue);
    expect(stored['adhan_enabled'], isFalse);
    expect(stored['dua_after_adhan_enabled'], isFalse);
    expect(writes, 3);
  });

  testWidgets('home shares one controller with the prayer list and settings',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Homescreen()));
    final section = tester.widget<PrayersSection>(find.byType(PrayersSection));
    final appBar = tester.widget<CustomAppBar>(find.byType(CustomAppBar));
    expect(appBar.controller, same(section.controller));
  });

  testWidgets('app bar settings update the prayer section controller',
      (tester) async {
    const channel = MethodChannel('salawati/prayers');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'save');
      return 'ready';
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final controller = PrayerController()
      ..initialized = true
      ..isLoading = false;
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(home: PrayersSection(controller: controller)),
    );
    await tester.tap(find.byTooltip(AppStrings.settings));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.adhan));
    await tester.pumpAndSettle();
    expect(controller.settings.adhanEnabled, isFalse);
    expect(controller.settings.prayerReminderEnabled, isTrue);
  });

  testWidgets('RTL, disabled Dua, and scrolling under tight constraints',
      (tester) async {
    tester.view.physicalSize = const Size(280, 310);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var settings = const PrayerSettings(duaAfterAdhanEnabled: true);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: StatefulBuilder(
      builder: (context, setState) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: const TextScaler.linear(1.6)),
        child: SettingsBottomSheet(
          settings: settings,
          onChanged: (value) => setState(() => settings = value),
        ),
      ),
    ))));
    expect(find.byType(Switch), findsNWidgets(3));
    expect(find.byType(Divider), findsNWidgets(2));
    final labels = [AppStrings.reminder, AppStrings.adhan, AppStrings.dua];
    double last = tester.getCenter(find.text(AppStrings.governorate)).dy;
    for (var i = 0; i < labels.length; i++) {
      final position = tester.getCenter(find.text(labels[i]));
      expect(position.dy, greaterThan(last));
      expect(position.dx,
          greaterThan(tester.getCenter(find.byType(Switch).at(i)).dx));
      last = position.dy;
    }
    await tester.ensureVisible(find.text(AppStrings.dua));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.adhan));
    await tester.pumpAndSettle();
    Switch dua() => tester.widget<Switch>(find.byType(Switch).last);
    expect(dua().onChanged, isNull);
    expect(dua().value, isFalse);
    expect(settings.prayerReminderEnabled, isTrue);
    await tester.tap(find.text(AppStrings.adhan));
    await tester.pumpAndSettle();
    expect(dua().onChanged, isNotNull);
    expect(dua().value, isFalse);
    expect(tester.takeException(), isNull);
  });
}
