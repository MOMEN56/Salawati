package com.example.salawati

import android.app.AlarmManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import androidx.core.app.NotificationManagerCompat

class PrayerAlarms(private val context: Context) {
    private val alarms = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
    private val store = PrayerStore(context)

    fun access(): String {
        val notifications = NotificationManagerCompat.from(context)
        if (!notifications.areNotificationsEnabled() ||
            (Build.VERSION.SDK_INT >= 26 && notifications.getNotificationChannel(
                PlaybackNotification.CHANNEL
            )?.importance == NotificationManager.IMPORTANCE_NONE)
        ) return "notifications"
        if (Build.VERSION.SDK_INT >= 31 && !alarms.canScheduleExactAlarms()) return "exact"
        return "ready"
    }

    fun restore(): String {
        val access = access()
        val schedule = store.schedule()
        val next = schedule.next(System.currentTimeMillis())
        val intent = Intent(context, PrayerAlarmReceiver::class.java)
        if (next == null || access != "ready") {
            PendingIntent.getBroadcast(context, 0, intent,
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
            )?.let { alarms.cancel(it) }
            return access
        }

        // One stable PendingIntent replaces the old alarm when the schedule changes.
        intent.putExtra(EVENT, next.key).putExtra(CITY, schedule.settings.governorate)
        val operation = PendingIntent.getBroadcast(context, 0, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        try {
            if (Build.VERSION.SDK_INT >= 23) {
                alarms.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next.at, operation)
            } else {
                alarms.setExact(AlarmManager.RTC_WAKEUP, next.at, operation)
            }
        } catch (error: SecurityException) {
            Log.w(TAG, "Exact alarm access unavailable", error)
            return "exact"
        }
        return access
    }

    companion object {
        const val CITY = "city"
        const val EVENT = "event"
        const val TAG = "PrayerAudio"
    }
}
