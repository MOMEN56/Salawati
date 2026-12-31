package com.example.salawati

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class WidgetUpdateReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        updateWidgets(context, forceDaily = intent.action != REFRESH)
    }

    companion object {
        const val REFRESH = "com.example.salawati.WIDGET_REFRESH"
    }
}

internal fun BroadcastReceiver.updateWidgets(context: Context, forceDaily: Boolean = true) {
    val pending = goAsync()
    WidgetUpdater.refresh(context.applicationContext, forceDaily) { pending.finish() }
}
