package com.example.salawati

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.UserManager
import android.util.Log
import android.widget.RemoteViews
import java.util.concurrent.Executors

object WidgetUpdater {
    // Keep preference writes and launcher updates in channel/broadcast order off the UI thread.
    private val worker = Executors.newSingleThreadExecutor()

    fun select(context: Context, city: String) {
        submit(context) { store ->
            store.select(city)
            true
        }
    }

    fun sync(context: Context, arguments: Any?, done: (Boolean) -> Unit) {
        submit(context, done = done) { it.replace(arguments) }
    }

    fun refresh(context: Context, forceDaily: Boolean, done: () -> Unit) {
        submit(context, forceDaily, { done() }) { true }
    }

    private fun submit(
        context: Context,
        forceDaily: Boolean = true,
        done: (Boolean) -> Unit = {},
        update: (WidgetStore) -> Boolean
    ) {
        worker.execute {
            var success = false
            try {
                val store = WidgetStore(context)
                if (update(store)) {
                    render(context, store, forceDaily)
                    success = true
                }
            } catch (error: RuntimeException) {
                Log.w("PrayerWidgets", "Widget update failed (${error.javaClass.simpleName})")
            } finally {
                done(success)
            }
        }
    }

    private fun render(context: Context, store: WidgetStore, forceDaily: Boolean) {
        // The launcher is unavailable during Direct Boot. BOOT_COMPLETED retries after unlock.
        if (Build.VERSION.SDK_INT >= 24 &&
            !context.getSystemService(UserManager::class.java).isUserUnlocked) return

        val manager = AppWidgetManager.getInstance(context)
        val small = manager.getAppWidgetIds(ComponentName(context, NextPrayerWidget::class.java))
        val large = manager.getAppWidgetIds(ComponentName(context, PrayerTimesWidget::class.java))
        val clock = WidgetTimeCalculator(System.currentTimeMillis())
        val plan = WidgetUpdatePlan(small, large, store.read(), clock,
            if (forceDaily) null else store.lastDailyDate)
        schedule(context, plan.refreshAt)
        if (plan.countdownIds.isEmpty() && plan.dailyIds.isEmpty()) return

        val views = WidgetViews(context)
        val open = PendingIntent.getActivity(context, 0,
            Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            PendingIntent.FLAG_IMMUTABLE)
        fun publish(ids: IntArray, layout: RemoteViews) {
            layout.setOnClickPendingIntent(android.R.id.background, open)
            manager.updateAppWidget(ids, layout)
        }
        if (plan.countdownIds.isNotEmpty()) {
            publish(plan.countdownIds, views.countdown(plan.day != null, plan.next))
        }
        if (plan.dailyIds.isNotEmpty()) {
            publish(plan.dailyIds, views.daily(plan.day))
            store.lastDailyDate = clock.today
        }
    }

    private fun schedule(context: Context, at: Long?) {
        val alarms = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, WidgetUpdateReceiver::class.java)
            .setAction(WidgetUpdateReceiver.REFRESH)
        val flags = if (at == null) PendingIntent.FLAG_NO_CREATE else PendingIntent.FLAG_UPDATE_CURRENT
        val operation = PendingIntent.getBroadcast(context, 1, intent,
            flags or PendingIntent.FLAG_IMMUTABLE) ?: return
        if (at == null) alarms.cancel(operation)
        else alarms.set(AlarmManager.RTC, at, operation)
    }
}
