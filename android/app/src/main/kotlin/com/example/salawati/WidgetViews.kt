package com.example.salawati

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Rect
import android.graphics.Typeface
import android.view.View
import android.widget.RemoteViews
import kotlin.math.ceil

class WidgetViews(private val context: Context) {
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        typeface = Typeface.createFromAsset(context.assets, "flutter_assets/assets/fonts/Amiri-Regular.ttf")
        color = Color.BLACK
        textAlign = Paint.Align.CENTER
    }

    private fun noCalendar() = WidgetText(
        context.getString(R.string.widget_open), context.getString(R.string.widget_refresh)
    )

    fun daily(today: WidgetDay?) = RemoteViews(context.packageName, R.layout.widget_prayer_times).apply {
        label(R.id.widget_heading, context.getString(R.string.widget_title), R.dimen.widget_heading)
        removeAllViews(R.id.widget_right)
        removeAllViews(R.id.widget_left)
        setViewVisibility(R.id.widget_columns, if (today == null) View.GONE else View.VISIBLE)
        setViewVisibility(R.id.widget_empty, if (today == null) View.VISIBLE else View.GONE)
        if (today == null) {
            val message = noCalendar().description
            label(R.id.widget_empty, message, R.dimen.widget_cell)
            setContentDescription(R.id.widget_empty, message)
        } else {
            WidgetEvent.values().forEachIndexed { index, event ->
                val name = context.getString(event.label)
                val time = WidgetTimeCalculator.formatTime(today.getValue(event))
                val row = RemoteViews(context.packageName, R.layout.widget_prayer_row)
                row.label(R.id.widget_name, name, R.dimen.widget_cell)
                row.label(R.id.widget_time, time, R.dimen.widget_cell)
                row.setContentDescription(R.id.widget_row, context.getString(R.string.widget_row, name, time))
                addView(if (index < 3) R.id.widget_right else R.id.widget_left, row)
            }
        }
    }

    fun countdown(hasToday: Boolean, next: WidgetCountdown?): RemoteViews {
        val text = when {
            !hasToday -> noCalendar()
            next == null -> WidgetText.missingFajr
            else -> WidgetText.countdown(next, context.getString(next.event.label))
        }
        return RemoteViews(context.packageName, R.layout.widget_next_prayer).apply {
            label(R.id.widget_heading, text.title, R.dimen.widget_heading)
            label(R.id.widget_duration, text.body, R.dimen.widget_duration)
            setContentDescription(android.R.id.background, text.description)
        }
    }

    private fun RemoteViews.label(id: Int, text: String, size: Int) {
        // Launcher RemoteViews can block font resources. Fit Amiri inside each cell instead.
        paint.textSize = context.resources.getDimension(size)
        val metrics = paint.fontMetrics
        val bounds = Rect()
        paint.getTextBounds(text, 0, text.length, bounds)
        val width = ceil(paint.measureText(text) + paint.textSize * 0.12f).toInt()
        val height = ceil(metrics.descent - metrics.ascent).toInt()
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val baseline = height / 2f - bounds.exactCenterY()
        Canvas(bitmap).drawText(text, width / 2f, baseline, paint)
        setImageViewBitmap(id, bitmap)
    }
}
