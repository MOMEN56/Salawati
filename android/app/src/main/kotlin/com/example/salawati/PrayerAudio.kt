package com.example.salawati

enum class Prayer { Fajr, Dhuhr, Asr, Maghrib, Isha }

enum class Stage { REMINDER, ADHAN, DUA }

data class PrayerSettings(
    val governorate: String = "Alexandria",
    val reminder: Boolean = true,
    val adhan: Boolean = true,
    val dua: Boolean = false
) {
    val enabled get() = reminder || adhan

    fun toMap() = mapOf(
        GOVERNORATE to governorate,
        REMINDER to reminder,
        ADHAN to adhan,
        DUA to (adhan && dua)
    )

    companion object {
        const val GOVERNORATE = "governorate"
        const val REMINDER = "prayer_reminder_enabled"
        const val ADHAN = "adhan_enabled"
        const val DUA = "dua_after_adhan_enabled"

        fun read(values: Map<*, *>): PrayerSettings {
            val defaults = PrayerSettings()
            val adhan = values[ADHAN] as? Boolean ?: defaults.adhan
            return PrayerSettings(
                values[GOVERNORATE] as? String ?: defaults.governorate,
                values[REMINDER] as? Boolean ?: defaults.reminder,
                adhan,
                adhan && values[DUA] == true
            )
        }
    }
}

class PrayerAudioQueue(settings: PrayerSettings) {
    private val governorate = settings.governorate
    private var pendingAdhan = settings.adhan
    private var pendingDua = settings.adhan && settings.dua
    var current: Stage? = when {
        settings.reminder -> Stage.REMINDER
        settings.adhan -> Stage.ADHAN
        else -> null
    }
        private set

    fun cancel() {
        current = null
    }

    fun playlist() = buildList {
        val first = current ?: return@buildList
        add(first)
        if (first == Stage.REMINDER && pendingAdhan) add(Stage.ADHAN)
        if (first != Stage.DUA && pendingDua) add(Stage.DUA)
    }

    fun update(settings: PrayerSettings) {
        if (settings.governorate != governorate) return cancel()
        pendingAdhan = pendingAdhan && settings.adhan
        pendingDua = pendingDua && pendingAdhan && settings.dua
        when (current) {
            Stage.REMINDER -> if (!settings.reminder) current = nextAdhan()
            Stage.ADHAN -> if (!pendingAdhan) cancel()
            Stage.DUA -> if (!pendingDua) cancel()
            null -> Unit
        }
    }

    fun finish(stage: Stage, completed: Boolean, settings: PrayerSettings) {
        if (current != stage) return
        update(settings)
        if (current != stage) return
        current = when (stage) {
            Stage.REMINDER -> nextAdhan()
            Stage.ADHAN -> if (completed && pendingDua) Stage.DUA else null
            Stage.DUA -> null
        }
    }

    private fun nextAdhan() = if (pendingAdhan) Stage.ADHAN else null
}
