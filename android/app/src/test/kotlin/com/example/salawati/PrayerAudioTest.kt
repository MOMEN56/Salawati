package com.example.salawati

import org.junit.Assert.*
import org.junit.Test

class PrayerAudioTest {
    private val all = PrayerSettings(dua = true)
    private val event = PrayerEvent(Prayer.Asr, 12_000L)
    private val schedule = PrayerSchedule(all, setOf(event.key), emptySet())

    @Test fun defaultsAndAllEightCombinations() {
        assertEquals(PrayerSettings("Alexandria", true, true, false), PrayerSettings.read(emptyMap<String, Any>()))
        val expected = listOf(
            emptyList(), emptyList(),
            listOf(Stage.ADHAN), listOf(Stage.ADHAN, Stage.DUA),
            listOf(Stage.REMINDER), listOf(Stage.REMINDER),
            listOf(Stage.REMINDER, Stage.ADHAN), listOf(Stage.REMINDER, Stage.ADHAN, Stage.DUA)
        )
        for (mask in 0..7) {
            val settings = PrayerSettings.read(mapOf(
                PrayerSettings.REMINDER to (mask and 4 != 0),
                PrayerSettings.ADHAN to (mask and 2 != 0),
                PrayerSettings.DUA to (mask and 1 != 0)
            ))
            assertEquals(mask and 3 == 3, settings.dua)
            assertEquals(settings, PrayerSettings.read(settings.toMap()))
            val queue = PrayerAudioQueue(settings)
            assertEquals(expected[mask], queue.playlist())
            for (stage in expected[mask]) {
                assertEquals(stage, queue.current)
                queue.finish(stage, true, settings)
            }
            assertNull(queue.current)
        }
    }

    @Test fun cancelledOrObsoleteEventsIgnoreLateCompletion() {
        val queue = PrayerAudioQueue(all)
        queue.cancel()
        queue.finish(Stage.REMINDER, true, all)
        assertNull(queue.current)
        val changed = PrayerAudioQueue(all)
        changed.update(all.copy(governorate = "Cairo"))
        assertNull(changed.current)
        assertFalse(schedule.canStart("Cairo", event, event.at))
    }

    @Test fun onlyNaturalAdhanCompletionEnablesDua() {
        val queue = PrayerAudioQueue(all)
        queue.finish(Stage.ADHAN, true, all)
        assertEquals(Stage.REMINDER, queue.current)
        queue.finish(Stage.REMINDER, false, all)
        assertEquals(Stage.ADHAN, queue.current)
        queue.finish(Stage.REMINDER, true, all)
        assertEquals(Stage.ADHAN, queue.current)
        queue.finish(Stage.ADHAN, false, all)
        assertNull(queue.current)
        queue.finish(Stage.ADHAN, true, all)
        assertNull(queue.current)
    }

    @Test fun pendingAndPlayingDuaCanBeCancelled() {
        val queue = PrayerAudioQueue(all)
        queue.finish(Stage.REMINDER, true, all)
        queue.update(all.copy(dua = false))
        assertEquals(Stage.ADHAN, queue.current)
        queue.finish(Stage.ADHAN, true, all)
        assertNull(queue.current)
        for (off in listOf(all.copy(dua = false), all.copy(adhan = false))) {
            val playing = PrayerAudioQueue(all)
            playing.finish(Stage.REMINDER, true, all)
            playing.finish(Stage.ADHAN, true, all)
            playing.update(off)
            assertNull(playing.current)
        }
    }

    @Test fun disablingReminderDoesNotInterruptAdhanAndDisablingAdhanStopsIt() {
        val queue = PrayerAudioQueue(all)
        queue.finish(Stage.REMINDER, true, all)
        queue.update(all.copy(reminder = false))
        assertEquals(Stage.ADHAN, queue.current)
        queue.update(all.copy(adhan = false))
        assertNull(queue.current)
        queue.finish(Stage.ADHAN, true, all)
        assertNull(queue.current)
    }

    @Test fun disablingAdhanDuringReminderDoesNotRequeueIt() {
        val queue = PrayerAudioQueue(all)
        queue.update(all.copy(adhan = false))
        assertEquals(Stage.REMINDER, queue.current)
        queue.finish(Stage.REMINDER, true, all)
        assertNull(queue.current)
    }

    @Test fun restorationSkipsMissedSunriseAndPreviouslyDeliveredAlarms() {
        val future = PrayerEvent(Prayer.Maghrib, event.at + 100_000)
        val events = setOf("Sunrise:1000", "bad", event.key, future.key)
        assertNull(PrayerEvent.parse("Sunrise:1000"))
        assertEquals(event, PrayerSchedule(all, events, emptySet()).next(0))
        assertEquals(future, PrayerSchedule(all, events, emptySet()).next(event.at))
        val reopened = PrayerSchedule(all, events, setOf(event.key))
        assertFalse(reopened.canStart(all.governorate, event, event.at))
        assertEquals(future, reopened.next(0))
        assertFalse(schedule.canStart(all.governorate, event, event.at - 1))
        assertFalse(schedule.canStart(all.governorate, event, event.at + 90_001))
        assertTrue(schedule.canStart(all.governorate, event, event.at))
        assertNull(PrayerSchedule(all.copy(reminder = false, adhan = false), events, emptySet()).next(0))
    }

    @Test fun allFivePrayersUseTheBundledAssets() {
        val path = "flutter_assets/assets/payers%20sounds/"
        for (prayer in Prayer.values()) {
            val item = event.copy(prayer = prayer)
            assertEquals("$path${prayer.name}.mp3", item.asset(Stage.REMINDER))
            assertEquals("${path}adhan.mp3", item.asset(Stage.ADHAN))
            assertEquals("${path}pray%20after%20adhan.mp3", item.asset(Stage.DUA))
        }
    }
}
