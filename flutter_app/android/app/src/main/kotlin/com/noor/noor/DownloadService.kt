package com.noor.noor

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Intent
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat

/**
 * Keeps the app process alive while surahs are being saved, and says so in the
 * notification shade. Android stops a background process whenever it wants the
 * memory back, which would cut a download in half; a foreground service is the
 * only supported way to keep it running while the user is in another app.
 */
class DownloadService : Service() {
    companion object {
        const val CH = "noor_dl_ch"
        // 9003 is AdhanService's: sharing it made a finished download replace
        // the adhan notification while the adhan was playing.
        const val ID = 9004
    }

    override fun onCreate() {
        super.onCreate()
        if (Build.VERSION.SDK_INT >= 26) {
            getSystemService(NotificationManager::class.java).createNotificationChannel(
                NotificationChannel(CH, "تحميل التلاوات", NotificationManager.IMPORTANCE_LOW))
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == "stop") {
            stopForeground(true)
            stopSelf()
            return START_NOT_STICKY
        }
        val title = intent?.getStringExtra("title") ?: "جارٍ تحميل التلاوات"
        val sub = intent?.getStringExtra("sub") ?: ""
        val pct = intent?.getIntExtra("pct", -1) ?: -1
        val b = NotificationCompat.Builder(this, CH)
            .setContentTitle(title)
            .setContentText(sub)
            .setSmallIcon(android.R.drawable.stat_sys_download)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
        if (pct in 0..100) b.setProgress(100, pct, false) else b.setProgress(0, 0, true)
        startForeground(ID, b.build())
        return START_NOT_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? = null
}
