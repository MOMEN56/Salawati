package com.example.salawati

import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale
import java.util.TimeZone

data class WidgetCountdown(val event: WidgetEvent, val remainingMillis: Long, val refreshAt: Long)

class WidgetTimeCalculator(private val now: Long) {
    val today: String
    val tomorrow: String
    val midnight: Long

    init {
        val date = SimpleDateFormat("yyyy-MM-dd", Locale.US).apply { timeZone = cairo }
        today = date.format(now)
        val calendar = Calendar.getInstance(cairo, Locale.US).apply {
            timeInMillis = now
            // Advance by calendar date. Cairo can skip midnight or repeat the last hour.
            set(Calendar.HOUR_OF_DAY, 12)
            add(Calendar.DAY_OF_MONTH, 1)
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        midnight = calendar.timeInMillis
        tomorrow = date.format(midnight)
    }

    fun nextEvent(day: WidgetDay, calendar: WidgetCalendar): WidgetCountdown? {
        for ((event, at) in day) {
            if (at > now) return upcoming(event, at)
            if (now - at < MINUTE) return WidgetCountdown(event, 0L, at + MINUTE)
        }
        val fajr = calendar.day(tomorrow)?.get(WidgetEvent.Fajr) ?: return null
        return if (fajr > now) upcoming(WidgetEvent.Fajr, fajr) else null
    }

    private fun upcoming(event: WidgetEvent, at: Long): WidgetCountdown {
        val remaining = at - now
        // At exactly N minutes the label is still N. It drops a millisecond later.
        val change = if (remaining < MINUTE) at else now + remaining % MINUTE + 1
        return WidgetCountdown(event, remaining, change)
    }

    companion object {
        const val MINUTE = 60_000L
        val cairo: TimeZone = TimeZone.getTimeZone("Africa/Cairo")

        fun formatTime(at: Long): String {
            val local = Calendar.getInstance(cairo, Locale.US).apply { timeInMillis = at }
            val hour = local.get(Calendar.HOUR_OF_DAY)
            val minute = local.get(Calendar.MINUTE).toString().padStart(2, '0')
            val period = if (hour < 12) "ص" else "م"
            return buildString {
                for (char in "${(hour + 11) % 12 + 1}:$minute $period") {
                    append(if (char in '0'..'9') '٠' + (char - '0') else char)
                }
            }
        }
    }
}
