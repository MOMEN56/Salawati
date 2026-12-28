package com.example.salawati

data class PrayerEvent(val prayer: Prayer, val at: Long) {
    val key get() = "${prayer.name}:$at"

    fun asset(stage: Stage): String {
        val name = when (stage) {
            Stage.REMINDER -> prayer.name
            Stage.ADHAN -> "adhan"
            Stage.DUA -> "pray after adhan"
        }
        // Flutter stores spaces as literal %20 in the APK's AssetManager keys.
        return "flutter_assets/assets/payers sounds/$name.mp3".replace(" ", "%20")
    }

    companion object {
        fun parse(key: String): PrayerEvent? {
            val name = key.substringBefore(':')
            val prayer = Prayer.values().firstOrNull { it.name == name } ?: return null
            val at = key.substringAfter(':').toLongOrNull() ?: return null
            return PrayerEvent(prayer, at)
        }
    }
}

class PrayerSchedule(
    val settings: PrayerSettings,
    val events: Set<String>,
    val delivered: Set<String>
) {
    fun next(now: Long): PrayerEvent? {
        if (!settings.enabled) return null
        return events.asSequence()
            .filterNot { it in delivered }
            .mapNotNull(PrayerEvent::parse)
            .filter { it.at > now }
            .minByOrNull { it.at }
    }

    fun isCurrent(governorate: String, event: PrayerEvent) =
        settings.enabled && settings.governorate == governorate && event.key in events

    fun canStart(governorate: String, event: PrayerEvent, now: Long) =
        isCurrent(governorate, event) && event.key !in delivered &&
            now - event.at in 0..MAX_DELIVERY_DELAY

    companion object {
        // Ignore a late broadcast after a clock jump or a long system suspension.
        const val MAX_DELIVERY_DELAY = 90_000L
    }
}
