package com.example.salawati

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

// Only the debug APK accepts this explicit ADB broadcast.
class TestPrayerReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val store = PrayerStore(context)
        val alarms = PrayerAlarms(context)
        val settings = store.settings()
        if (intent.hasExtra("dua")) {
            store.save(settings.copy(dua = intent.getBooleanExtra("dua", false)))
        }
        if (intent.action == "settings") {
            resultData = store.settings().toString()
            return
        }
        if (!settings.enabled || alarms.access() != "ready") {
            resultData = "Check audio settings and access: ${alarms.access()}"
            return
        }
        val event = PrayerEvent(Prayer.Asr, System.currentTimeMillis() + 60_000L)
        val keys = store.schedule().events + event.key
        store.replace(settings.governorate, keys.toList())
        resultData = "Asr in 60 seconds: ${alarms.restore()}"
    }
}
