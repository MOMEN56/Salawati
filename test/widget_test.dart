import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salawati/screens/homescreen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader('Amiri-Regular')
      ..addFont(rootBundle.load('assets/fonts/Amiri-Regular.ttf'))).load();
  });

  const names = ['الفجر', 'الشروق', 'الظهر', 'العصر', 'المغرب', 'العشاء'];
  for (final size in const [
    Size(280, 450),
    Size(320, 480),
    Size(360, 844),
    Size(430, 932),
    Size(568, 320),
    Size(800, 360),
    Size(768, 1024),
    Size(1280, 800),
    Size(240, 320),
    Size(480, 240),
  ]) {
    for (final scale in [1.0, 2.0, 3.0]) {
      testWidgets('Prayer screen $size at $scale', (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var retried = false;
        Future<void> show({bool loading = false, bool error = false}) async {
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(fontFamily: 'Amiri-Regular'),
              home: MediaQuery(
                data: MediaQueryData(
                  size: size,
                  padding: const EdgeInsets.fromLTRB(12, 32, 12, 24),
                  textScaler: TextScaler.linear(scale),
                ),
                child: PrayerScreen(
                  isLoading: loading,
                  hasError: error,
                  prayerTimes: [
                    for (final name in names)
                      {'time': '12:59', 'prayerName': name},
                  ],
                  remainingTime: loading || error ? '' : '١١ ساعات و ٥٩ دقيقة',
                  onRetry: () => retried = true,
                ),
              ),
            ),
          );
          expect(tester.takeException(), isNull);
          expect(find.byType(Scrollable), findsNothing);
          expect(find.text('صلوات المسلم'), findsOneWidget);
          expect(find.text('قال تعالى'), findsOneWidget);
          for (final text in find.byType(Text).evaluate()) {
            final box = text.renderObject! as RenderBox;
            final start = box.localToGlobal(Offset.zero);
            final end = box.localToGlobal(box.size.bottomRight(Offset.zero));
            expect(start.dx, greaterThanOrEqualTo(11.99));
            expect(start.dy, greaterThanOrEqualTo(31.99));
            expect(end.dx, lessThanOrEqualTo(size.width - 11.99));
            expect(end.dy, lessThanOrEqualTo(size.height - 23.99));
            expect(end.dy, greaterThan(start.dy));
          }
        }

        await show(loading: true);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        await show();
        for (final name in names) {
          expect(find.text(name), findsOneWidget);
        }
        expect(find.textContaining('الوقت المتبقي'), findsOneWidget);
        await show(error: true);
        await tester.tap(find.text('إعادة المحاولة'));
        expect(retried, isTrue);
      });
    }
  }
}
