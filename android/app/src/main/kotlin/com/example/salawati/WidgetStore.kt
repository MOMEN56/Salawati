package com.example.salawati

import android.content.Context
import android.os.Build

class WidgetStore(context: Context) {
    private val storage = if (Build.VERSION.SDK_INT >= 24) {
        context.createDeviceProtectedStorageContext()
    } else context

    private val preferences = storage.getSharedPreferences("prayer_widgets", Context.MODE_PRIVATE)
    private val settings = PrayerStore(context).preferences

    // Read only the selection. Widget updates never restore alarms or change audio settings.
    val selected: String
        get() = settings.getString(PrayerSettings.GOVERNORATE, null) ?: PrayerSettings().governorate

    var lastDailyDate: String?
        get() = preferences.getString("lastDailyDate", null)
        set(date) { preferences.edit().putString("lastDailyDate", date).apply() }

    fun select(city: String) {
        preferences.edit().clear().putString(WidgetCalendar.CITY, city).apply()
    }

    fun read() = WidgetCalendar.restore(preferences.all, selected)

    fun replace(arguments: Any?): Boolean {
        val calendar = WidgetCalendar.parse(arguments, selected) ?: return false
        if (calendar.city != selected) return false
        val stored = preferences.all
        // A cold start sends the current month first. Keep any cached following month.
        if (calendar.entries.all { stored[it.key] == it.value }) return true
        val editor = preferences.edit().clear()
        calendar.entries.forEach { (key, value) -> editor.putString(key, value) }
        editor.apply()
        return true
    }
}
