# Testing prayer audio on Android

## One-minute check

1. Install the debug APK and open Salawati. Choose a governorate and wait for its prayer times.
2. Grant the notification and exact alarm access requested in the app. Enable all three switches.
3. With USB debugging authorized, run the command below once. It adds one Asr event to the current device schedule. The receiver exists only in the debug source set.

```shell
adb shell am broadcast -n com.example.salawati/.TestPrayerReceiver
```

4. After the command reports `ready`, go Home, remove the task from Recents and lock the screen. Avoid Force stop, which disables alarm delivery. Leave the app closed until playback ends.
5. Check that the reminder, Adhan and Dua each play once in order. One silent notification should update its title and disappear at the end. Check the debug callbacks with the command below.

```shell
adb logcat -d -s PrayerAudio:D
```

## Follow-up checks

- Repeat with the app open and with it minimized. For an offline test, load the schedule first, then disconnect the network.
- Tap **إيقاف الصوت** during Adhan. No Dua should start. The switches and future alarms should remain unchanged.
- For live switch tests, leave Settings open while scheduling the test. Returning to the app refreshes the real calendar and can replace the synthetic event. Disable Dua during Adhan, then repeat and disable Adhan during Dua. Check that the first action allows Adhan to finish and the second stops Dua immediately.
- Change governorate while audio plays. The old queue should stop and the next alarm should belong to the new schedule.
- With a cached schedule, reboot and inspect the next alarm before and after first unlock on a Direct Boot device. A reboot should restore future events without playing missed prayers. Repeat after changing the clock or time zone.
- Check delivery with battery saver and Doze on a test device. Use a fresh run for each scenario and allow for Android's idle alarm quotas.

The calendar uses Egyptian local time and each prayer's UTC offset. Opening or resuming the app loads this month and the following month. Reopen online before the cached calendar runs out. Sunrise appears in the countdown and has no audio alarm.

When Android denies audio focus, playback stops and the next prayer stays scheduled. An early Android 15 emulator image (September 2024) exhibited this during cold starts from deep idle. Check on an updated physical device before release. Power off, Force stop, denied access and manufacturer battery restrictions can also prevent delivery.
