package com.example.salawati

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.os.Bundle

class NextPrayerWidget : PrayerWidgetProvider()
class PrayerTimesWidget : PrayerWidgetProvider()

abstract class PrayerWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        updateWidgets(context)
    }

    override fun onAppWidgetOptionsChanged(
        context: Context, manager: AppWidgetManager, id: Int, options: Bundle
    ) {
        updateWidgets(context)
    }

    override fun onDisabled(context: Context) {
        // The other provider may still have instances on the home screen.
        updateWidgets(context)
    }
}
