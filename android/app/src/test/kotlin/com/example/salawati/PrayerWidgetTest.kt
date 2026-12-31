package com.example.salawati

import java.time.Instant
import org.junit.Assert.*
import org.junit.Test

class PrayerWidgetTest {
    private val city = "Alexandria"
    private val last = "2026-12-31"
    private val first = "2027-01-01"
    private val minute = WidgetTimeCalculator.MINUTE
    private fun utc(time: String) = Instant.parse("${time}Z").toEpochMilli()

    private fun payload(vararg dates: String, city: String = this.city): Map<String, Any> {
        val times = listOf("03:00", "04:30", "10:00", "13:00", "15:00", "16:30")
        val days = dates.map { date ->
            val events = WidgetEvent.values().mapIndexed { index, event ->
                event.name to utc("${date}T${times[index]}:00")
            }.toMap()
            mapOf("date" to date, "events" to events)
        }
        return mapOf("governorate" to city, "days" to days)
    }

    private val calendar = WidgetCalendar.parse(payload(last, first), city)!!
    private fun plan(
        time: String,
        data: WidgetCalendar? = calendar,
        small: IntArray = intArrayOf(1),
        large: IntArray = intArrayOf(2),
        shown: String? = null
    ) = WidgetUpdatePlan(small, large, data, WidgetTimeCalculator(utc(time)), shown)

    @Test fun arabicDurationsUseWholeMinutesAndWesternDigits() {
        val cases = mapOf(
            1 to "دقيقة", 2 to "دقيقتان", 3 to "3 دقائق", 10 to "10 دقائق",
            11 to "11 دقيقة", 15 to "15 دقيقة", 30 to "30 دقيقة", 60 to "ساعة",
            61 to "ساعة و دقيقة", 62 to "ساعة و دقيقتان", 65 to "ساعة و 5 دقائق",
            90 to "ساعة و 30 دقيقة", 120 to "ساعتان", 125 to "ساعتان و 5 دقائق",
            180 to "3 ساعات", 195 to "3 ساعات و 15 دقيقة",
            600 to "10 ساعات", 660 to "11 ساعة"
        )
        cases.forEach { (count, text) ->
            assertEquals(text, ArabicDurationFormatter.format(count * minute))
            assertEquals(text, ArabicDurationFormatter.format(count * minute + 59_999))
        }
        assertEquals("أقل من دقيقة", ArabicDurationFormatter.format(30_000))
        assertEquals("", ArabicDurationFormatter.format(0))
        assertEquals("", ArabicDurationFormatter.format(-minute))
    }

    @Test fun sunriseHasItsOwnTitleAndLastMinuteBoundary() {
        val before = plan("2026-12-31T04:29:00").next!!
        assertEquals("متبقي على شروق الشمس", WidgetText.countdown(before, "الشروق").title)
        assertEquals("دقيقة", WidgetText.countdown(before, "الشروق").body)
        assertEquals(utc("2026-12-31T04:29:00.001"), before.refreshAt)
        val near = plan("2026-12-31T04:29:00.001").next!!
        assertEquals("أقل من دقيقة", WidgetText.countdown(near, "الشروق").body)
        assertEquals(utc("2026-12-31T04:30:00"), near.refreshAt)
        val now = plan("2026-12-31T04:30:12").next!!
        assertEquals("موعد شروق الشمس", WidgetText.countdown(now, "الشروق").description)
        assertEquals(WidgetEvent.Dhuhr, plan("2026-12-31T04:31:00").next!!.event)
    }

    @Test fun eventNowLastsOneMinuteAndLateUpdatesUseTheActualClock() {
        for (time in listOf("13:00:00", "13:00:59.999")) {
            val now = plan("2026-12-31T$time").next!!
            assertEquals(0L, now.remainingMillis)
            assertEquals("حان الآن موعد صلاة العصر", WidgetText.countdown(now, "العصر").description)
            assertEquals(utc("2026-12-31T13:01:00"), now.refreshAt)
        }
        val late = plan("2026-12-31T13:17:43").next!!
        assertEquals(WidgetEvent.Maghrib, late.event)
        assertEquals(102 * minute + 17_000, late.remainingMillis)
        assertEquals(utc("2026-12-31T13:18:00.001"), late.refreshAt)
    }

    @Test fun ishaRollsIntoTheFollowingYearAndMidnightRefreshesBothWidgets() {
        val evening = plan("2026-12-31T16:31:00").next!!
        assertEquals(WidgetEvent.Fajr, evening.event)
        assertEquals(629 * minute, evening.remainingMillis)
        val before = plan("2026-12-31T21:59:40", shown = last)
        assertEquals(utc("2026-12-31T22:00:00"), before.refreshAt)
        assertTrue(before.dailyIds.isEmpty())
        val midnight = plan("2026-12-31T22:00:00", shown = last)
        assertArrayEquals(intArrayOf(2), midnight.dailyIds)
        assertEquals(calendar.day(first), midnight.day)
        assertEquals(5 * 60 * minute, midnight.next!!.remainingMillis)
    }

    @Test fun missingDatesNeverReuseTodayOrSkipAhead() {
        val gap = WidgetCalendar.parse(payload(last, "2027-01-02"), city)
        assertEquals(WidgetEvent.Isha, plan("2026-12-31T16:30:45", gap).next!!.event)
        assertNull(plan("2026-12-31T16:31:00", gap).next)
        assertEquals("لم يتوفر موعد فجر الغد بعد", WidgetText.missingFajr.description)
        assertNull(plan("2026-12-31T22:00:00", gap).day)
        assertNull(plan("2026-12-31T12:00:00", null).refreshAt)
    }

    @Test fun cairoSpringGapAndRepeatedAutumnHourDoNotAssume24HourDays() {
        val spring = WidgetTimeCalculator(utc("2026-04-23T21:59:59"))
        assertEquals("2026-04-24", spring.tomorrow)
        assertEquals(utc("2026-04-23T22:00:00"), spring.midnight)
        assertEquals("١:٠٠ ص", WidgetTimeCalculator.formatTime(spring.midnight))
        assertEquals(23 * 60 * minute, WidgetTimeCalculator(spring.midnight).midnight - spring.midnight)
        val fall = WidgetTimeCalculator(utc("2026-10-28T21:00:00"))
        assertEquals(25 * 60 * minute, fall.midnight - utc("2026-10-28T21:00:00"))
        assertEquals("2026-10-29", WidgetTimeCalculator(utc("2026-10-29T21:30:00")).today)
        assertEquals("2026-10-30", WidgetTimeCalculator(fall.midnight).today)
        assertEquals("١٢:٠٠ ص", WidgetTimeCalculator.formatTime(fall.midnight))
        assertEquals("١٢:١١ م", WidgetTimeCalculator.formatTime(utc("2026-12-31T10:11:00")))
    }

    @Test fun offlineSnapshotIsScopedToTheSelectedCity() {
        val stored = calendar.entries.toMap()
        val restored = WidgetCalendar.restore(stored, city)!!
        assertEquals(calendar.day(last), restored.day(last))
        assertEquals(WidgetEvent.Sunrise, plan("2026-12-31T04:00:00", restored).next!!.event)
        assertNull(WidgetCalendar.restore(stored, "Cairo"))
        assertNull(WidgetCalendar.parse(payload(last), "Cairo"))
        assertNotNull(WidgetCalendar.parse(payload(last, city = "Cairo"), "Cairo"))
    }

    @Test fun malformedOrUnorderedCalendarsAreRejected() {
        assertNull(WidgetCalendar.parse(payload(first, last), city))
        assertNull(WidgetCalendar.parse(payload(last, last), city))
        val invalid = payload(last) + ("days" to listOf(mapOf("date" to last, "events" to mapOf("Fajr" to -1))))
        assertNull(WidgetCalendar.parse(invalid, city))
        assertNull(WidgetCalendar.restore(calendar.entries + (last to "broken"), city)!!.day(last))
    }

    @Test fun disabledAudioAndTheFivePrayerScheduleStayIndependent() {
        val muted = PrayerSettings(reminder = false, adhan = false)
        val day = calendar.day(last)!!
        val entries = day.map { "${it.key}:${it.value}" }.toSet()
        assertNull(PrayerSchedule(muted, entries, emptySet()).next(0))
        assertEquals(WidgetEvent.Sunrise, plan("2026-12-31T04:00:00").next!!.event)
        assertEquals(5, entries.mapNotNull(PrayerEvent::parse).size)
        assertNull(PrayerEvent.parse("Sunrise:${day[WidgetEvent.Sunrise]}"))
    }

    @Test fun multipleInstancesShareOneAlarmAndRemovalCancelsUnneededWork() {
        val time = "2026-12-31T12:45:30"
        val small = intArrayOf(12, 13)
        val large = intArrayOf(41, 43)
        val all = plan(time, small = small, large = large)
        assertArrayEquals(small, all.countdownIds)
        assertArrayEquals(large, all.dailyIds)
        assertEquals(plan(time).refreshAt, all.refreshAt)
        assertTrue(plan(time, shown = last).dailyIds.isEmpty())
        val dailyOnly = plan(time, small = intArrayOf(), shown = last)
        assertEquals(utc("2026-12-31T22:00:00"), dailyOnly.refreshAt)
        assertNull(plan(time, small = intArrayOf(), large = intArrayOf()).refreshAt)
    }
}
