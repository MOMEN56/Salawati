package com.example.salawati

class WidgetUpdatePlan(
    val countdownIds: IntArray,
    allDailyIds: IntArray,
    calendar: WidgetCalendar?,
    clock: WidgetTimeCalculator,
    lastDailyDate: String?
) {
    val dailyIds = if (lastDailyDate == clock.today) intArrayOf() else allDailyIds
    val day = calendar?.day(clock.today)
    val next = if (countdownIds.isNotEmpty() && day != null && calendar != null) {
        clock.nextEvent(day, calendar)
    } else null

    val refreshAt: Long? = when {
        countdownIds.isEmpty() && allDailyIds.isEmpty() -> null
        calendar == null || (day == null && !calendar.hasDatesAfter(clock.today)) -> null
        next == null -> clock.midnight
        else -> minOf(clock.midnight, next.refreshAt)
    }
}
