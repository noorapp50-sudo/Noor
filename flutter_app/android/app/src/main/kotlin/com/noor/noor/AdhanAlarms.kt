package com.noor.noor

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log

/** Fires the adhan at the next prayer time, from the times the app already stores. */
object AdhanAlarms {
    private const val REQ = 7101

    private fun pending(ctx: Context): PendingIntent = PendingIntent.getBroadcast(
        ctx, REQ, Intent(ctx, AdhanAlarmReceiver::class.java),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)

    fun cancel(ctx: Context) {
        try {
            (ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager).cancel(pending(ctx))
        } catch (_: Exception) {}
    }

    /** Reads the stored prayer times and arms the next one. Safe to call any time. */
    fun reschedule(ctx: Context) {
        val fp = ctx.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        if ((fp.getString("flutter.adhan_sound", "on") ?: "on") != "on") {
            cancel(ctx); Log.i(AdhanService.TAG, "adhan sound off, not arming"); return
        }
        val raw = ctx.getSharedPreferences(com.noor.noor.widget.WidgetCore.PREFS, Context.MODE_PRIVATE)
            .getString("timesMs", null)
        if (raw.isNullOrBlank()) { Log.i(AdhanService.TAG, "no prayer times stored"); return }
        val times = raw.split(',').mapNotNull { it.trim().toLongOrNull() }
        if (times.isEmpty()) return
        val now = System.currentTimeMillis()
        val idx = times.indices.filter { times[it] > now + 2000 }.minByOrNull { times[it] } ?: run {
            Log.i(AdhanService.TAG, "all prayer times are in the past, not arming"); return
        }
        val at = times[idx]
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pi = pending(ctx)
        try {
            if (Build.VERSION.SDK_INT >= 31 && !am.canScheduleExactAlarms()) {
                am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
                Log.i(AdhanService.TAG, "no exact-alarm grant, inexact alarm at $at")
            } else {
                am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
                Log.i(AdhanService.TAG, "exact alarm armed at $at (prayer index $idx)")
            }
        } catch (e: Exception) {
            Log.e(AdhanService.TAG, "arm failed", e)
        }
    }

    /** Arms the real alarm path a few seconds out, so the trigger can be
     *  tested tonight without waiting for the next prayer. */
    fun armIn(ctx: Context, seconds: Int) {
        val at = System.currentTimeMillis() + seconds * 1000L
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        try {
            if (Build.VERSION.SDK_INT >= 31 && !am.canScheduleExactAlarms()) {
                am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pending(ctx))
                Log.i(AdhanService.TAG, "test alarm (inexact) at $at")
            } else {
                am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pending(ctx))
                Log.i(AdhanService.TAG, "test alarm (exact) at $at")
            }
        } catch (e: Exception) {
            Log.e(AdhanService.TAG, "test arm failed", e)
        }
    }

    /** Voice for a prayer index: Fajr has its own, the rest share one. */
    fun voiceFor(ctx: Context, idx: Int): String {
        val fp = ctx.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        return if (idx == 0)
            fp.getString("flutter.adhan_fajr_voice", "fajr_cairo") ?: "fajr_cairo"
        else
            fp.getString("flutter.adhan_voice", "qatami") ?: "qatami"
    }
}

/**
 * Receives the prayer-time alarm. Starting a foreground service from an exact
 * alarm is one of the documented exemptions to the background-start rules.
 */
class AdhanAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(ctx: Context, intent: Intent) {
        try {
            val raw = ctx.getSharedPreferences(com.noor.noor.widget.WidgetCore.PREFS, Context.MODE_PRIVATE)
                .getString("timesMs", null)
            val times = raw?.split(',')?.mapNotNull { it.trim().toLongOrNull() } ?: emptyList()
            val now = System.currentTimeMillis()
            // the alarm that just fired is the nearest stored time that has passed
            val idx = times.indices.filter { times[it] <= now + 5000 }
                .maxByOrNull { times[it] } ?: 0
            // the list holds two days, so the prayer is its position within the
            // day, not its position in the whole list
            val p = idx % 5
            val voice = AdhanAlarms.voiceFor(ctx, p)
            Log.i(AdhanService.TAG, "alarm fired, prayer $p voice $voice")
            val names = listOf("Fajr", "Dhuhr", "Asr", "Maghrib", "Isha")
            AdhanService.start(ctx, voice, "الأذان", names.getOrElse(p) { "Maghrib" })
            AdhanAlarms.reschedule(ctx)
        } catch (e: Exception) {
            Log.e(AdhanService.TAG, "alarm handling failed", e)
        }
    }
}
