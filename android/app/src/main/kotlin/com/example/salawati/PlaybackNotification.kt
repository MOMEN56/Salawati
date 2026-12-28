package com.example.salawati

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Intent
import android.media.MediaMetadata
import android.media.session.MediaSession
import android.media.session.PlaybackState
import android.os.Build

class PlaybackNotification(private val service: PrayerPlaybackService, stop: () -> Unit) {
    private val session = MediaSession(service, PrayerAlarms.TAG)
    private val stopLabel = service.getString(R.string.audio_stop)
    private val stopIntent = PendingIntent.getService(
        service, 0, Intent(service, PrayerPlaybackService::class.java).setAction(STOP),
        PendingIntent.FLAG_IMMUTABLE
    )

    init {
        if (Build.VERSION.SDK_INT >= 26) {
            val channel = NotificationChannel(
                CHANNEL, service.getString(R.string.audio_channel), NotificationManager.IMPORTANCE_LOW
            ).apply {
                setSound(null, null)
                enableVibration(false)
                setShowBadge(false)
            }
            service.getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
        }
        session.setCallback(object : MediaSession.Callback() {
            override fun onStop() = stop()
            override fun onPause() = stop()
            override fun onCustomAction(action: String, extras: android.os.Bundle?) {
                if (action == STOP) stop()
            }
        })
    }

    @Suppress("DEPRECATION")
    fun show(prayer: Prayer, stage: Stage) {
        val name = service.getString(when (prayer) {
            Prayer.Fajr -> R.string.fajr
            Prayer.Dhuhr -> R.string.dhuhr
            Prayer.Asr -> R.string.asr
            Prayer.Maghrib -> R.string.maghrib
            Prayer.Isha -> R.string.isha
        })
        val title = when (stage) {
            Stage.REMINDER -> service.getString(R.string.audio_reminder, name)
            Stage.ADHAN -> service.getString(R.string.audio_adhan, name)
            Stage.DUA -> service.getString(R.string.audio_dua)
        }
        session.setMetadata(MediaMetadata.Builder()
            .putString(MediaMetadata.METADATA_KEY_TITLE, title).build())
        session.setPlaybackState(PlaybackState.Builder()
            .setState(PlaybackState.STATE_PLAYING, 0L, 1f)
            .setActions(PlaybackState.ACTION_STOP or PlaybackState.ACTION_PAUSE)
            .addCustomAction(STOP, stopLabel, R.drawable.ic_audio_stop)
            .build())
        session.isActive = true
        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(service, CHANNEL)
            else Notification.Builder(service)
        if (Build.VERSION.SDK_INT >= 31) {
            builder.setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
        }
        service.startForeground(ID, builder
            .setSmallIcon(R.drawable.ic_prayer_audio)
            .setContentTitle(title)
            .setCategory(Notification.CATEGORY_TRANSPORT)
            .setOnlyAlertOnce(true)
            .setOngoing(true)
            .setSound(null)
            .setDeleteIntent(stopIntent)
            .addAction(R.drawable.ic_audio_stop, stopLabel, stopIntent)
            .setStyle(Notification.MediaStyle().setMediaSession(session.sessionToken)
                .setShowActionsInCompactView(0))
            .build())
    }

    fun release() {
        session.isActive = false
        session.release()
    }

    companion object {
        const val CHANNEL = "prayer_playback"
        const val STOP = "com.example.salawati.STOP"
        private const val ID = 47
    }
}
