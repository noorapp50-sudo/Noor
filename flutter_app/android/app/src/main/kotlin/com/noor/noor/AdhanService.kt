package com.noor.noor

import android.app.*
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.res.AssetFileDescriptor
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import android.util.Log

/**
 * Plays the full adhan in a foreground service, so it keeps playing with the
 * screen locked and can be stopped.
 *
 * The notification channel is silent on purpose: the sound comes from the
 * MediaPlayer below, not from the notification, because a channel sound is
 * fixed at creation time and gets cut off by the system.
 */
class AdhanService : Service() {
    companion object {
        const val TAG = "NoorAdhan"
        const val CH = "noor_adhan_ch"
        // high importance + silent: only a channel like this is allowed to
        // carry the full-screen intent that opens the adhan screen
        const val CH_FULL = "noor_adhan_full_v2"
        @Volatile var playing = false
        const val ID = 9003
        const val A_STOP = "com.noor.noor.ADHAN_STOP"
        const val A_PLAY = "com.noor.noor.ADHAN_PLAY"

        fun start(ctx: Context, voice: String, label: String, prayer: String = "") {
            val i = Intent(ctx, AdhanService::class.java)
                .setAction(A_PLAY)
                .putExtra("voice", voice)
                .putExtra("label", label)
                .putExtra("prayer", prayer)
            try {
                androidx.core.content.ContextCompat.startForegroundService(ctx, i)
            } catch (e: Exception) {
                Log.e(TAG, "start failed", e)
            }
        }
    }

    private var player: MediaPlayer? = null
    private var focus: AudioFocusRequest? = null
    private var lock: PowerManager.WakeLock? = null
    private var am: AudioManager? = null

    private val stopper = object : BroadcastReceiver() {
        override fun onReceive(c: Context, i: Intent) {
            Log.i(TAG, "stop broadcast")
            finish()
        }
    }

    override fun onCreate() {
        super.onCreate()
        if (Build.VERSION.SDK_INT >= 26) {
            val nm = getSystemService(NotificationManager::class.java)
            nm.createNotificationChannel(
                NotificationChannel(CH, "الأذان", NotificationManager.IMPORTANCE_LOW).apply {
                    setSound(null, null)
                    enableVibration(false)
                    lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                })
            nm.createNotificationChannel(
                NotificationChannel(CH_FULL, "شاشة الأذان", NotificationManager.IMPORTANCE_HIGH).apply {
                    setSound(null, null)
                    enableVibration(false)
                    lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                })
        }
        val f = IntentFilter(A_STOP)
        if (Build.VERSION.SDK_INT >= 33) registerReceiver(stopper, f, Context.RECEIVER_EXPORTED)
        else registerReceiver(stopper, f)
        am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
    }

    private fun notification(label: String, prayer: String): Notification {
        val stop = PendingIntent.getBroadcast(
            this, 11, Intent(A_STOP).setPackage(packageName),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val open = PendingIntent.getActivity(
            this, 12, Intent(this, MainActivity::class.java)
                .putExtra("open_adhan", prayer)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val b = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, CH_FULL)
        else Notification.Builder(this)
        return b.setSmallIcon(R.drawable.ic_stat_noor)
            .setContentTitle(label)
            .setContentText("اضغط لإيقاف الأذان")
            .setContentIntent(open)
            // opens the adhan screen by itself when the phone is locked or the
            // screen is off; with the screen on Android shows a heads-up instead
            .setFullScreenIntent(open, true)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setShowWhen(false)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setCategory(Notification.CATEGORY_ALARM)
            .addAction(Notification.Action.Builder(
                android.graphics.drawable.Icon.createWithResource(this, android.R.drawable.ic_menu_close_clear_cancel),
                "إيقاف", stop).build())
            .build()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == A_STOP) { finish(); return START_NOT_STICKY }
        val voice = intent?.getStringExtra("voice") ?: "qatami"
        val label = intent?.getStringExtra("label") ?: "الأذان"
        val prayer = intent?.getStringExtra("prayer") ?: ""

        val n = notification(label, prayer)
        if (Build.VERSION.SDK_INT >= 29)
            startForeground(ID, n, android.content.pm.ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
        else startForeground(ID, n)

        // keep the CPU alive while the screen is off
        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
        lock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "noor:adhan").apply {
            setReferenceCounted(false); acquire(15 * 60 * 1000L)
        }

        // alarm stream: an adhan should be heard even when the phone is on silent
        val attrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ALARM)
            .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
            .build()
        val a = am
        if (a != null) {
            if (Build.VERSION.SDK_INT >= 26) {
                val r = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
                    .setAudioAttributes(attrs).build()
                focus = r
                a.requestAudioFocus(r)
            } else {
                @Suppress("DEPRECATION")
                a.requestAudioFocus(null, AudioManager.STREAM_ALARM, AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
            }
        }

        try {
            val res = resources.getIdentifier("adhan_$voice", "raw", packageName)
                .let { if (it == 0) resources.getIdentifier("adhan_qatami", "raw", packageName) else it }
            if (res == 0) { Log.e(TAG, "no adhan asset for $voice"); finish(); return START_NOT_STICKY }
            val afd: AssetFileDescriptor = resources.openRawResourceFd(res)
            val p = MediaPlayer()
            p.setAudioAttributes(attrs)
            afd.use { p.setDataSource(it.fileDescriptor, it.startOffset, it.length) }
            p.setOnCompletionListener { Log.i(TAG, "completed"); finish() }
            p.setOnErrorListener { _, w, e -> Log.e(TAG, "player error $w/$e"); finish(); true }
            p.prepare()
            p.start()
            player = p
            Log.i(TAG, "playing voice=$voice duration=${p.duration}")
        } catch (e: Exception) {
            Log.e(TAG, "play failed", e)
            finish()
        }
        return START_NOT_STICKY
    }

    private fun finish() {
        try { player?.let { if (it.isPlaying) it.stop(); it.release() } } catch (_: Exception) {}
        player = null
        try { lock?.let { if (it.isHeld) it.release() } } catch (_: Exception) {}
        lock = null
        try {
            val a = am
            if (a != null) {
                if (Build.VERSION.SDK_INT >= 26) focus?.let { a.abandonAudioFocusRequest(it) }
                else @Suppress("DEPRECATION") a.abandonAudioFocus(null)
            }
        } catch (_: Exception) {}
        focus = null
        if (Build.VERSION.SDK_INT >= 24) stopForeground(STOP_FOREGROUND_REMOVE)
        else @Suppress("DEPRECATION") stopForeground(true)
        stopSelf()
    }

    override fun onDestroy() {
        try { unregisterReceiver(stopper) } catch (_: Exception) {}
        try { player?.release() } catch (_: Exception) {}
        player = null
        try { lock?.let { if (it.isHeld) it.release() } } catch (_: Exception) {}
        super.onDestroy()
    }

    override fun onBind(i: Intent?): IBinder? = null
}
