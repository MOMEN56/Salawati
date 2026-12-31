package com.example.salawati

object ArabicDurationFormatter {
    fun format(remainingMillis: Long): String {
        if (remainingMillis <= 0) return ""
        val total = remainingMillis / WidgetTimeCalculator.MINUTE
        if (total == 0L) return "أقل من دقيقة"
        val hours = when (val count = total / 60) {
            0L -> null
            1L -> "ساعة"
            2L -> "ساعتان"
            in 3..10 -> "$count ساعات"
            else -> "$count ساعة"
        }
        val minutes = when (val count = total % 60) {
            0L -> null
            1L -> "دقيقة"
            2L -> "دقيقتان"
            in 3..10 -> "$count دقائق"
            else -> "$count دقيقة"
        }
        return listOfNotNull(hours, minutes).joinToString(" و ")
    }
}

data class WidgetText(val title: String, val body: String) {
    val description get() = "$title $body"

    companion object {
        val missingFajr = WidgetText("لم يتوفر موعد", "فجر الغد بعد")

        fun countdown(next: WidgetCountdown, name: String): WidgetText {
            val sunrise = next.event == WidgetEvent.Sunrise
            if (next.remainingMillis == 0L) {
                return if (sunrise) WidgetText("موعد", "شروق الشمس")
                else WidgetText("حان الآن موعد", "صلاة $name")
            }
            val title = if (sunrise) "متبقي على شروق الشمس" else "متبقي على صلاة $name"
            return WidgetText(title, ArabicDurationFormatter.format(next.remainingMillis))
        }
    }
}
