package com.noor.noor

import android.app.*
import android.content.*
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat

class MediaNotifService : Service() {
    companion object {
        const val CH = "noor_media_ch"
        const val ID = 9002
        const val A_TOGGLE = "com.noor.noor.MEDIA_TOGGLE"
        const val A_STOP = "com.noor.noor.MEDIA_STOP"
        var listener: ((String) -> Unit)? = null
    }

    private val rx = object : BroadcastReceiver() {
        override fun onReceive(c: Context, i: Intent) {
            listener?.invoke(if (i.action == A_STOP) "stop" else "toggle")
        }
    }

    override fun onCreate() {
        super.onCreate()
        if (Build.VERSION.SDK_INT >= 26) {
            val nm = getSystemService(NotificationManager::class.java)
            nm.createNotificationChannel(
                NotificationChannel(CH, "تشغيل القرآن", NotificationManager.IMPORTANCE_LOW))
        }
        val f = IntentFilter().apply { addAction(A_TOGGLE); addAction(A_STOP) }
        if (Build.VERSION.SDK_INT >= 33) registerReceiver(rx, f, Context.RECEIVER_NOT_EXPORTED)
        else registerReceiver(rx, f)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val title = intent?.getStringExtra("title") ?: "نُور"
        val sub = intent?.getStringExtra("sub") ?: ""
        val playing = intent?.getBooleanExtra("playing", true) ?: true
        fun pi(a: String, code: Int) = PendingIntent.getBroadcast(
            this, code, Intent(a).setPackage(packageName),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val open = PendingIntent.getActivity(
            this, 0, Intent(this, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val n = NotificationCompat.Builder(this, CH)
            .setSmallIcon(R.drawable.ic_stat_noor)
            .setContentTitle(title).setContentText(sub)
            .setContentIntent(open).setOngoing(playing).setOnlyAlertOnce(true)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .addAction(0, if (playing) "إيقاف مؤقت" else "تشغيل", pi(A_TOGGLE, 1))
            .addAction(0, "إغلاق", pi(A_STOP, 2))
            .build()
        if (Build.VERSION.SDK_INT >= 29)
            startForeground(ID, n, android.content.pm.ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
        else startForeground(ID, n)
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        try { unregisterReceiver(rx) } catch (_: Exception) {}
        super.onDestroy()
    }

    override fun onBind(i: Intent?): IBinder? = null
}
