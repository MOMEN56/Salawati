package com.example.salawati

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.PowerManager
import android.util.Log
import androidx.core.content.ContextCompat

class RestoreAlarmsReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        PrayerAlarms(context).restore()
    }
}

class PrayerAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val city = intent.getStringExtra(PrayerAlarms.CITY) ?: return
        val event = PrayerEvent.parse(intent.getStringExtra(PrayerAlarms.EVENT) ?: return) ?: return
        val store = PrayerStore(context)
        val schedule = store.schedule()
        val alarms = PrayerAlarms(context)
        if (schedule.canStart(city, event, System.currentTimeMillis()) &&
            alarms.access() == "ready"
        ) {
            store.markDelivered(event)
            val service = Intent(context, PrayerPlaybackService::class.java)
                .putExtra(PrayerAlarms.CITY, city)
                .putExtra(PrayerAlarms.EVENT, event.key)
            val power = context.getSystemService(Context.POWER_SERVICE) as PowerManager
            handoff?.let { if (it.isHeld) it.release() }
            handoff = power.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "Salawati:alarm")
                .apply { acquire(15_000L) }
            try {
                ContextCompat.startForegroundService(context, service)
            } catch (error: RuntimeException) {
                releaseHandoff()
                Log.w(PrayerAlarms.TAG, "Android denied playback startup", error)
            }
        }
        alarms.restore()
        updateWidgets(context, forceDaily = false)
    }

    companion object {
        // Bridge the time between onReceive returning and the service owning playback.
        private var handoff: PowerManager.WakeLock? = null

        fun releaseHandoff() {
            handoff?.let { if (it.isHeld) it.release() }
            handoff = null
        }
    }
}
