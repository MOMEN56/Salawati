package com.example.salawati

import android.content.Context
import android.os.Build

class PrayerStore(context: Context) {
    private val storage = if (Build.VERSION.SDK_INT >= 24) {
        context.createDeviceProtectedStorageContext()
    } else context

    val preferences = storage.getSharedPreferences("prayer_audio", Context.MODE_PRIVATE)

    fun settings(): PrayerSettings {
        val values = preferences.all
        val settings = PrayerSettings.read(values)
        if (!settings.adhan && values[PrayerSettings.DUA] == true) {
            preferences.edit().putBoolean(PrayerSettings.DUA, false).apply()
        }
        return settings
    }

    fun save(settings: PrayerSettings) {
        val old = settings()
        val editor = preferences.edit()
        if (settings.governorate != old.governorate) editor.remove(EVENTS)
        editor.putString(PrayerSettings.GOVERNORATE, settings.governorate)
            .putBoolean(PrayerSettings.REMINDER, settings.reminder)
            .putBoolean(PrayerSettings.ADHAN, settings.adhan)
            .putBoolean(PrayerSettings.DUA, old.adhan && settings.adhan && settings.dua)
            .apply()
    }

    fun schedule() = PrayerSchedule(
        settings(),
        preferences.getStringSet(EVENTS, null).orEmpty(),
        preferences.getStringSet(DELIVERED, null).orEmpty()
    )

    fun replace(governorate: String, keys: List<String>) {
        if (settings().governorate != governorate) return
        val events = keys.mapNotNull(PrayerEvent::parse).map { it.key }.toSet()
        val delivered = schedule().delivered.filterTo(mutableSetOf()) {
            val event = PrayerEvent.parse(it)
            event != null && event.at >= System.currentTimeMillis() - DAY_MS
        }
        preferences.edit().putStringSet(EVENTS, events)
            .putStringSet(DELIVERED, delivered).apply()
    }

    fun markDelivered(event: PrayerEvent) {
        preferences.edit().putStringSet(DELIVERED, schedule().delivered + event.key).apply()
    }

    companion object {
        private const val EVENTS = "events"
        private const val DELIVERED = "delivered"
        private const val DAY_MS = 86_400_000L
    }
}
