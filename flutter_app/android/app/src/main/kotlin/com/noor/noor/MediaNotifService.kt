package com.noor.noor

import android.app.*
import android.content.*
import android.graphics.Bitmap
import android.graphics.Canvas
import android.media.MediaMetadata
import android.media.session.MediaSession
import android.media.session.PlaybackState
import android.os.Build
import android.os.IBinder

class MediaNotifService : Service() {
    companion object {
        const val CH = "noor_media_ch"
        const val ID = 9002
        const val A_TOGGLE = "com.noor.noor.MEDIA_TOGGLE"
        const val A_STOP = "com.noor.noor.MEDIA_STOP"
        const val A_NEXT = "com.noor.noor.MEDIA_NEXT"
        const val A_PREV = "com.noor.noor.MEDIA_PREV"
        var listener: ((String, Long) -> Unit)? = null
    }

    private var session: MediaSession? = null
    private var art: Bitmap? = null

    private val rx = object : BroadcastReceiver() {
        override fun onReceive(c: Context, i: Intent) {
            listener?.invoke(when (i.action) {
                A_STOP -> "stop"; A_NEXT -> "next"; A_PREV -> "prev"; else -> "toggle"
            }, 0)
        }
    }

    override fun onCreate() {
        super.onCreate()
        if (Build.VERSION.SDK_INT >= 26) {
            getSystemService(NotificationManager::class.java).createNotificationChannel(
                NotificationChannel(CH, "تشغيل القرآن", NotificationManager.IMPORTANCE_LOW))
        }
        val f = IntentFilter().apply {
            addAction(A_TOGGLE); addAction(A_STOP); addAction(A_NEXT); addAction(A_PREV)
        }
        if (Build.VERSION.SDK_INT >= 33) registerReceiver(rx, f, Context.RECEIVER_NOT_EXPORTED)
        else registerReceiver(rx, f)
        session = MediaSession(this, "NoorQuran").apply {
            setCallback(object : MediaSession.Callback() {
                override fun onPlay() { listener?.invoke("play", 0) }
                override fun onPause() { listener?.invoke("pause", 0) }
                override fun onSkipToNext() { listener?.invoke("next", 0) }
                override fun onSkipToPrevious() { listener?.invoke("prev", 0) }
                override fun onStop() { listener?.invoke("stop", 0) }
                override fun onSeekTo(pos: Long) { listener?.invoke("seek", pos) }
            })
            isActive = true
        }
        art = try {
            val d = packageManager.getApplicationIcon(packageName)
            val b = Bitmap.createBitmap(512, 512, Bitmap.Config.ARGB_8888)
            val c = Canvas(b); d.setBounds(0, 0, 512, 512); d.draw(c); b
        } catch (_: Exception) { null }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val title = intent?.getStringExtra("title") ?: "نُور"
        val sub = intent?.getStringExtra("sub") ?: ""
        val playing = intent?.getBooleanExtra("playing", true) ?: true
        val pos = intent?.getLongExtra("pos", 0L) ?: 0L
        val dur = intent?.getLongExtra("dur", 0L) ?: 0L
        val s = session!!
        s.setMetadata(MediaMetadata.Builder()
            .putString(MediaMetadata.METADATA_KEY_TITLE, title)
            .putString(MediaMetadata.METADATA_KEY_ARTIST, sub)
            .putString(MediaMetadata.METADATA_KEY_ALBUM, "نُور - القرآن الكريم")
            .putLong(MediaMetadata.METADATA_KEY_DURATION, dur)
            .apply { art?.let { putBitmap(MediaMetadata.METADATA_KEY_ALBUM_ART, it); putBitmap(MediaMetadata.METADATA_KEY_ART, it) } }
            .build())
        s.setPlaybackState(PlaybackState.Builder()
            .setActions(PlaybackState.ACTION_PLAY or PlaybackState.ACTION_PAUSE or
                PlaybackState.ACTION_PLAY_PAUSE or PlaybackState.ACTION_SKIP_TO_NEXT or
                PlaybackState.ACTION_SKIP_TO_PREVIOUS or PlaybackState.ACTION_SEEK_TO or
                PlaybackState.ACTION_STOP)
            .setState(if (playing) PlaybackState.STATE_PLAYING else PlaybackState.STATE_PAUSED,
                pos, if (playing) 1f else 0f)
            .build())

        fun pi(a: String, code: Int) = PendingIntent.getBroadcast(
            this, code, Intent(a).setPackage(packageName),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val open = PendingIntent.getActivity(
            this, 0, Intent(this, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        fun act(icon: Int, label: String, p: PendingIntent) =
            Notification.Action.Builder(android.graphics.drawable.Icon.createWithResource(this, icon), label, p).build()
        val b = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, CH) else Notification.Builder(this)
        b.setSmallIcon(R.drawable.ic_stat_noor)
            .setContentTitle(title).setContentText(sub)
            .setLargeIcon(art)
            .setContentIntent(open).setOngoing(playing).setOnlyAlertOnce(true)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .addAction(act(android.R.drawable.ic_media_previous, "السابق", pi(A_PREV, 3)))
            .addAction(act(if (playing) android.R.drawable.ic_media_pause else android.R.drawable.ic_media_play,
                if (playing) "إيقاف مؤقت" else "تشغيل", pi(A_TOGGLE, 1)))
            .addAction(act(android.R.drawable.ic_media_next, "التالي", pi(A_NEXT, 4)))
            .setStyle(Notification.MediaStyle()
                .setMediaSession(s.sessionToken).setShowActionsInCompactView(0, 1, 2))
        val n = b.build()
        if (Build.VERSION.SDK_INT >= 29)
            startForeground(ID, n, android.content.pm.ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
        else startForeground(ID, n)
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        try { unregisterReceiver(rx) } catch (_: Exception) {}
        session?.isActive = false
        session?.release()
        super.onDestroy()
    }

    override fun onBind(i: Intent?): IBinder? = null
}
