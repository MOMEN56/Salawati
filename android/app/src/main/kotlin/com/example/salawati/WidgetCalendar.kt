package com.example.salawati

import java.text.SimpleDateFormat
import java.util.Locale

// Sunrise belongs to the calendar but must never become an audio Prayer.
enum class WidgetEvent(val label: Int) {
    Fajr(R.string.fajr), Sunrise(R.string.sunrise), Dhuhr(R.string.dhuhr),
    Asr(R.string.asr), Maghrib(R.string.maghrib), Isha(R.string.isha)
}

typealias WidgetDay = Map<WidgetEvent, Long>

class WidgetCalendar private constructor(val entries: Map<String, String>) {
    val city get() = entries.getValue(CITY)

    fun hasDatesAfter(date: String) = entries.keys.any { it.firstOrNull()?.isDigit() == true && it > date }

    fun day(date: String): WidgetDay? {
        val encoded = entries[date] ?: return null
        val events = encoded.split(',').associate {
            it.substringBefore(':') to it.substringAfter(':').toLongOrNull()
        }
        return ordered(events)
    }

    companion object {
        const val CITY = "governorate"
        private val names = WidgetEvent.values()

        fun parse(arguments: Any?, selected: String): WidgetCalendar? {
            val data = arguments as? Map<*, *> ?: return null
            if (data[CITY] != selected || selected.isBlank()) return null
            val days = data["days"] as? List<*> ?: return null
            if (days.size !in 1..62) return null
            val dates = SimpleDateFormat("yyyy-MM-dd", Locale.US).apply {
                timeZone = WidgetTimeCalculator.cairo
            }
            val entries = mutableMapOf(CITY to selected)
            var previous = 0L
            for (item in days) {
                val day = item as? Map<*, *> ?: return null
                val date = day["date"] as? String ?: return null
                val events = ordered(day["events"] as? Map<*, *> ?: return null) ?: return null
                val first = events.getValue(WidgetEvent.Fajr)
                val last = events.getValue(WidgetEvent.Isha)
                if (first <= previous || dates.format(first) != date || dates.format(last) != date) {
                    return null
                }
                entries[date] = events.entries.joinToString(",") { "${it.key}:${it.value}" }
                previous = last
            }
            return WidgetCalendar(entries)
        }

        fun restore(entries: Map<String, *>, selected: String): WidgetCalendar? {
            if (entries[CITY] != selected) return null
            return WidgetCalendar(entries.mapValues { it.value as? String ?: return null })
        }

        private fun ordered(events: Map<*, *>): WidgetDay? {
            if (events.size != names.size) return null
            var previous = 0L
            return names.associateWith { event ->
                val at = events[event.name] as? Long ?: return null
                if (at <= previous) return null
                previous = at
                at
            }
        }
    }
}
