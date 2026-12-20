# صلواتي | Salawati

An Arabic prayer timetable for Alexandria, Egypt. The dashboard uses the AlAdhan city endpoint and Egyptian calculation method, with dates and countdowns in Africa/Cairo time. Sunrise is shown for reference. The next prayer after Isha uses the next day's Fajr.

Phone and split-screen windows use a scrollable layout. At 700 logical pixels and wider, the countdown and schedule appear side by side when the system text size permits. Pull down to refresh. The information button opens the bundled [privacy policy](PRIVACY.md).

## Development

Tested with Flutter 3.38.9, Dart 3.10.8, JDK 17 and Android SDK 36.

```sh
flutter pub get
flutter analyze
flutter test
flutter run
```

## Android release

The application ID is `com.momen56.salawati`. Use the existing upload key for updates. Keep the keystore and credentials outside version control.

1. Copy `android/key.properties.example` to `android/key.properties` and supply the keystore path and credentials. A relative path is resolved from `android/`.
2. Increment the build number in `pubspec.yaml` for each subsequent Play upload.
3. Run `flutter build appbundle --release`. The signed file is written to `build/app/outputs/bundle/release/app-release.aab`.

The release build deliberately fails when upload credentials are missing. Debug runs do not require these credentials.
