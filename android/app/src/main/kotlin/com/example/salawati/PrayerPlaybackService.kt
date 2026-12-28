package com.example.salawati

import android.app.Service
import android.content.Intent
import android.content.SharedPreferences
import android.net.Uri
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.util.Log
import androidx.media3.common.AudioAttributes
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.PlaybackException
import androidx.media3.common.Player
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.ExoPlayer

@UnstableApi
class PrayerPlaybackService : Service(), Player.Listener,
    SharedPreferences.OnSharedPreferenceChangeListener {
    private val store by lazy { PrayerStore(this) }
    private val handler = Handler(Looper.getMainLooper())
    private var player: ExoPlayer? = null
    private var notification: PlaybackNotification? = null
    private var focus: PlaybackFocus? = null
    private var wake: PowerManager.WakeLock? = null
    private var queue: PrayerAudioQueue? = null
    private lateinit var event: PrayerEvent
    private lateinit var city: String

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        try {
            if (intent == null || intent.action == PlaybackNotification.STOP) {
                stop()
            } else if (queue == null) {
                start(intent)
            }
        } catch (error: RuntimeException) {
            Log.w(PrayerAlarms.TAG, "Playback unavailable", error)
            stop()
        } finally {
            PrayerAlarmReceiver.releaseHandoff()
        }
        return START_NOT_STICKY
    }

    private fun start(intent: Intent) {
        city = intent.getStringExtra(PrayerAlarms.CITY) ?: return stop()
        event = PrayerEvent.parse(intent.getStringExtra(PrayerAlarms.EVENT) ?: return stop())
            ?: return stop()
        val schedule = store.schedule()
        if (!valid(schedule) || event.key !in schedule.delivered ||
            System.currentTimeMillis() - event.at > PrayerSchedule.MAX_DELIVERY_DELAY
        ) return stop()
        val sequence = PrayerAudioQueue(schedule.settings)
        val stage = sequence.current ?: return stop()
        queue = sequence
        notification = PlaybackNotification(this, ::stop)
        notification?.show(event.prayer, stage)
        val power = getSystemService(POWER_SERVICE) as PowerManager
        wake = power.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "Salawati:playback")
            .apply { acquire(SAFETY_TIMEOUT_MS) }
        handler.postDelayed({ stop() }, SAFETY_TIMEOUT_MS)
        store.preferences.registerOnSharedPreferenceChangeListener(this)
        player = ExoPlayer.Builder(this).build().apply {
            setAudioAttributes(AudioAttributes.Builder().setUsage(C.USAGE_MEDIA)
                .setContentType(C.AUDIO_CONTENT_TYPE_SPEECH).build(), false)
            setHandleAudioBecomingNoisy(true)
            repeatMode = Player.REPEAT_MODE_OFF
            // Allow buffering, but require an explicit decision at every track boundary.
            setPauseAtEndOfMediaItems(true)
            addListener(this@PrayerPlaybackService)
        }
        load(sequence)
    }

    private fun load(sequence: PrayerAudioQueue) {
        val items = sequence.playlist().map { stage ->
            val uri = Uri.Builder().scheme("asset").authority("").path("/" + event.asset(stage)).build()
            MediaItem.Builder().setMediaId(stage.name).setUri(uri).build()
        }
        player?.apply {
            setMediaItems(items)
            prepare()
        }
    }

    private fun valid(schedule: PrayerSchedule) = schedule.isCurrent(city, event) &&
        System.currentTimeMillis() >= event.at && PrayerAlarms(this).access() == "ready"

    override fun onSharedPreferenceChanged(prefs: SharedPreferences, key: String?) {
        advance(null)
    }

    override fun onPlayWhenReadyChanged(playWhenReady: Boolean, reason: Int) {
        if (playWhenReady) return
        if (reason == Player.PLAY_WHEN_READY_CHANGE_REASON_END_OF_MEDIA_ITEM) advance(true)
        else stop()
    }

    override fun onPlaybackStateChanged(playbackState: Int) {
        val audio = player ?: return
        if (playbackState != audio.playbackState) return
        when (playbackState) {
            Player.STATE_READY -> {
                // Request focus after foreground promotion, just before the first sample.
                if (focus == null) {
                    focus = PlaybackFocus(this, ::stop)
                    if (focus?.acquire() != true) {
                        Log.w(PrayerAlarms.TAG, "Audio focus unavailable")
                        return stop()
                    }
                }
                if (!audio.playWhenReady) audio.play()
            }
            Player.STATE_ENDED -> advance(true)
        }
    }

    override fun onIsPlayingChanged(isPlaying: Boolean) {
        if (BuildConfig.DEBUG && isPlaying) Log.d(PrayerAlarms.TAG, "Playing ${queue?.current}")
    }

    override fun onPlayerError(error: PlaybackException) {
        Log.w(PrayerAlarms.TAG, "Audio playback failed: ${error.errorCodeName}")
        advance(false)
    }

    private fun advance(completed: Boolean?) {
        val sequence = queue ?: return
        val previous = sequence.current ?: return
        if (BuildConfig.DEBUG && completed == true) Log.d(PrayerAlarms.TAG, "Completed $previous")
        val schedule = store.schedule()
        if (!valid(schedule)) return stop()
        if (completed == null) sequence.update(schedule.settings)
        else sequence.finish(previous, completed, schedule.settings)
        val next = sequence.current ?: return stop()
        if (previous == next) return
        val audio = player ?: return stop()
        notification?.show(event.prayer, next)
        if (completed == true && audio.hasNextMediaItem() &&
            audio.getMediaItemAt(audio.nextMediaItemIndex).mediaId == next.name
        ) {
            audio.seekToNextMediaItem()
            audio.play()
        } else {
            load(sequence)
        }
    }

    private fun stop() {
        release()
        stopSelf()
    }

    @Suppress("DEPRECATION")
    private fun release() {
        queue?.cancel()
        queue = null
        handler.removeCallbacksAndMessages(null)
        store.preferences.unregisterOnSharedPreferenceChangeListener(this)
        player?.removeListener(this)
        player?.release()
        player = null
        focus?.release()
        focus = null
        notification?.release()
        notification = null
        wake?.let { if (it.isHeld) it.release() }
        wake = null
        stopForeground(true)
    }

    override fun onDestroy() {
        release()
        super.onDestroy()
    }

    companion object {
        // Safety cutoff for a stuck decoder, never used to advance the playlist.
        private const val SAFETY_TIMEOUT_MS = 10 * 60_000L
    }
}
