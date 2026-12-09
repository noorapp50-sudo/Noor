package com.noor.noor.widget

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.SystemClock
import android.util.JsonReader
import android.widget.RemoteViews
import com.batoulapps.adhan.CalculationMethod
import com.batoulapps.adhan.Coordinates
import com.batoulapps.adhan.PrayerTimes
import com.batoulapps.adhan.data.DateComponents
import com.noor.noor.MainActivity
import com.noor.noor.R
import java.io.InputStreamReader
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

/** Shared logic for the four Noor home-screen widgets. */
object WidgetCore {
    const val PREFS = "NoorWidget"
    const val ACTION_REFRESH = "com.noor.noor.widget.REFRESH"
    val NAMES = arrayOf("الفجر", "الظهر", "العصر", "المغرب", "العشاء")

    class Day(val times: LongArray, val next: Int, val nextAt: Long)

    fun prefs(c: Context) = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun hasLocation(c: Context) = prefs(c).contains("lat") && prefs(c).contains("lng")

    fun compute(c: Context, now: Long = System.currentTimeMillis()): Day? {
        if (!hasLocation(c)) return null
        val p = prefs(c)
        // Instants pushed by the app are exact and already never precede the
        // prayer; they win over our own calculation so the widget countdown and
        // the notification fire at the same moment.
        pushedDay(p, now)?.let { return it }
        return try {
            val coords = Coordinates(p.getFloat("lat", 0f).toDouble(), p.getFloat("lng", 0f).toDouble())
            val params = CalculationMethod.EGYPTIAN.parameters
            val pt = PrayerTimes(coords, DateComponents.from(Date(now)), params)
            val t = longArrayOf(pt.fajr.time, pt.dhuhr.time, pt.asr.time, pt.maghrib.time, pt.isha.time)
            var next = -1
            for (i in t.indices) if (t[i] > now) { next = i; break }
            if (next >= 0) return Day(t, next, t[next])
            val tm = PrayerTimes(coords, DateComponents.from(Date(now + 86_400_000L)), params)
            Day(t, 0, tm.fajr.time)
        } catch (_: Exception) { null }
    }

    /** Times the Flutter side pushed for today, if they are still current. */
    private fun pushedDay(p: SharedPreferences, now: Long): Day? {
        val day = p.getInt("timesDay", 0)
        val cal = Calendar.getInstance().apply { timeInMillis = now }
        val today = cal.get(Calendar.YEAR) * 10000 +
            (cal.get(Calendar.MONTH) + 1) * 100 + cal.get(Calendar.DAY_OF_MONTH)
        if (day != today) return null
        val t = p.getString("timesMs", null)
            ?.split(",")?.mapNotNull { it.trim().toLongOrNull() }?.toLongArray() ?: return null
        if (t.size != 5) return null
        for (i in t.indices) if (t[i] > now) return Day(t, i, t[i])
        val next = p.getLong("nextAtMs", 0L)
        if (next <= now) return null
        return Day(t, 0, next)
    }

    fun time12(ms: Long): Pair<String, String> {
        val d = Date(ms)
        val cal = Calendar.getInstance().apply { time = d }
        val s = SimpleDateFormat("h:mm", Locale.ENGLISH).format(d)
        return Pair(s, if (cal.get(Calendar.AM_PM) == Calendar.AM) "ص" else "م")
    }

    fun openApp(c: Context): PendingIntent = PendingIntent.getActivity(
        c, 0, Intent(c, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)

    fun refreshAll(c: Context) {
        val m = AppWidgetManager.getInstance(c)
        for (cls in listOf(PrayerTimesWidget::class.java, NextPrayerWidget::class.java,
            AyahWidget::class.java, TasbihWidget::class.java)) {
            val ids = m.getAppWidgetIds(ComponentName(c, cls))
            if (ids.isEmpty()) continue
            val inst = cls.getDeclaredConstructor().newInstance()
            inst.onUpdate(c, m, ids)
        }
    }

    /** Wake once at the next prayer (or just after midnight) to redraw. */
    fun scheduleNext(c: Context) {
        val day = compute(c)
        val cal = Calendar.getInstance().apply {
            add(Calendar.DAY_OF_YEAR, 1)
            set(Calendar.HOUR_OF_DAY, 0); set(Calendar.MINUTE, 1); set(Calendar.SECOND, 0)
        }
        val at = minOf(day?.nextAt ?: Long.MAX_VALUE, cal.timeInMillis) + 2000
        val am = c.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pi = PendingIntent.getBroadcast(c, 77,
            Intent(c, WidgetRefreshReceiver::class.java).setAction(ACTION_REFRESH),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        am.set(AlarmManager.RTC, at, pi)
    }

    // ── daily ayah ──
    private val AYAT = arrayOf(
        Triple(94, 6, "الشرح"), Triple(93, 3, "الضحى"), Triple(65, 3, "الطلاق"),
        Triple(13, 28, "الرعد"), Triple(3, 139, "آل عمران"), Triple(2, 152, "البقرة"),
        Triple(39, 53, "الزمر"), Triple(20, 46, "طه"), Triple(2, 153, "البقرة"),
        Triple(2, 186, "البقرة"), Triple(29, 45, "العنكبوت"), Triple(14, 7, "إبراهيم"),
        Triple(40, 60, "غافر"), Triple(33, 56, "الأحزاب"), Triple(55, 13, "الرحمن"))

    fun ayahOfToday(c: Context): Pair<String, String>? {
        val day = Calendar.getInstance().get(Calendar.DAY_OF_YEAR)
        val (s, a, name) = AYAT[day % AYAT.size]
        val p = prefs(c)
        val key = "ayah_$day"
        p.getString(key, null)?.let { return Pair(it, "$name  ${toArabic(a)}") }
        return try {
            c.assets.open("flutter_assets/assets/data/quran-search.json").use { ins ->
                val r = JsonReader(InputStreamReader(ins, "UTF-8"))
                r.beginArray()
                var found: String? = null
                while (r.hasNext()) {
                    r.beginObject()
                    var ss = 0; var aa = 0; var tt = ""
                    while (r.hasNext()) {
                        when (r.nextName()) { "s" -> ss = r.nextInt(); "a" -> aa = r.nextInt(); "t" -> tt = r.nextString(); else -> r.skipValue() }
                    }
                    r.endObject()
                    if (ss == s && aa == a) { found = tt.replace("\uFEFF", "").trim(); break }
                }
                if (found == null) null else {
                    p.edit().putString(key, found).apply()
                    Pair(found, "$name  ${toArabic(a)}")
                }
            }
        } catch (_: Exception) { null }
    }

    fun toArabic(n: Int): String = n.toString().map { "٠١٢٣٤٥٦٧٨٩"[it - '0'] }.joinToString("")
}

abstract class BaseWidget : AppWidgetProvider() {
    abstract fun build(c: Context): RemoteViews
    override fun onUpdate(c: Context, m: AppWidgetManager, ids: IntArray) {
        val rv = build(c)
        for (id in ids) m.updateAppWidget(id, rv)
        WidgetCore.scheduleNext(c)
    }
    override fun onEnabled(c: Context) { WidgetCore.scheduleNext(c) }
}

class PrayerTimesWidget : BaseWidget() {
    override fun build(c: Context): RemoteViews {
        val rv = RemoteViews(c.packageName, R.layout.widget_times)
        rv.setOnClickPendingIntent(R.id.root, WidgetCore.openApp(c))
        val p = WidgetCore.prefs(c)
        rv.setTextViewText(R.id.city, p.getString("cityName", null) ?: "نُور")
        val h = p.getString("hijriDate", null)
        rv.setTextViewText(R.id.hijri, h ?: "")
        val day = WidgetCore.compute(c)
        val cells = intArrayOf(R.id.c0, R.id.c1, R.id.c2, R.id.c3, R.id.c4)
        val ns = intArrayOf(R.id.n0, R.id.n1, R.id.n2, R.id.n3, R.id.n4)
        val ts = intArrayOf(R.id.t0, R.id.t1, R.id.t2, R.id.t3, R.id.t4)
        val ps = intArrayOf(R.id.p0, R.id.p1, R.id.p2, R.id.p3, R.id.p4)
        if (day == null) {
            for (i in 0..4) {
                rv.setTextViewText(ts[i], "--:--")
                rv.setInt(cells[i], "setBackgroundResource", R.drawable.nw_cell)
            }
            rv.setTextViewText(R.id.nextLabel, "افتح نُور لتحديد موقعك")
            rv.setViewVisibility(R.id.countdown, android.view.View.GONE)
            return rv
        }
        for (i in 0..4) {
            val (t, ap) = WidgetCore.time12(day.times[i])
            val active = i == day.next
            val sp = android.text.SpannableString("$t $ap")
            sp.setSpan(android.text.style.RelativeSizeSpan(0.62f), t.length, sp.length, 0)
            rv.setTextViewText(ts[i], sp)
            rv.setInt(cells[i], "setBackgroundResource", if (active) R.drawable.nw_cell_active else R.drawable.nw_cell)
            rv.setTextColor(ns[i], if (active) 0xFF2A1A08.toInt() else 0xFFE8C98F.toInt())
            rv.setTextColor(ts[i], if (active) 0xFF2A1A08.toInt() else 0xFFF6EBD3.toInt())
            rv.setTextColor(ps[i], if (active) 0xFF4A3416.toInt() else 0xFFD9C8A4.toInt())
        }
        rv.setTextViewText(R.id.nextLabel, "${WidgetCore.NAMES[day.next]} بعد")
        rv.setViewVisibility(R.id.countdown, android.view.View.VISIBLE)
        val base = SystemClock.elapsedRealtime() + (day.nextAt - System.currentTimeMillis())
        rv.setChronometerCountDown(R.id.countdown, true)
        rv.setChronometer(R.id.countdown, base, null, true)
        return rv
    }
}

class NextPrayerWidget : BaseWidget() {
    override fun build(c: Context): RemoteViews {
        val rv = RemoteViews(c.packageName, R.layout.widget_next)
        rv.setOnClickPendingIntent(R.id.root, WidgetCore.openApp(c))
        val day = WidgetCore.compute(c)
        if (day == null) {
            rv.setTextViewText(R.id.name, "نُور")
            rv.setTextViewText(R.id.at, "افتح التطبيق")
            rv.setViewVisibility(R.id.countdown, android.view.View.GONE)
            return rv
        }
        val (t, ap) = WidgetCore.time12(day.nextAt)
        rv.setTextViewText(R.id.name, WidgetCore.NAMES[day.next])
        rv.setTextViewText(R.id.at, "$t $ap")
        rv.setViewVisibility(R.id.countdown, android.view.View.VISIBLE)
        val base = SystemClock.elapsedRealtime() + (day.nextAt - System.currentTimeMillis())
        rv.setChronometerCountDown(R.id.countdown, true)
        rv.setChronometer(R.id.countdown, base, null, true)
        return rv
    }
}

class AyahWidget : BaseWidget() {
    override fun build(c: Context): RemoteViews {
        val rv = RemoteViews(c.packageName, R.layout.widget_ayah)
        rv.setOnClickPendingIntent(R.id.root, WidgetCore.openApp(c))
        val a = WidgetCore.ayahOfToday(c)
        if (a != null) {
            rv.setTextViewText(R.id.ayah, a.first)
            rv.setTextViewText(R.id.ref, a.second)
        }
        return rv
    }
}

class TasbihWidget : BaseWidget() {
    companion object {
        const val ACTION_ADD = "com.noor.noor.widget.TASBIH_ADD"
        const val ACTION_RESET = "com.noor.noor.widget.TASBIH_RESET"
        const val ACTION_NEXT = "com.noor.noor.widget.TASBIH_NEXT"
        val DHIKR = arrayOf("سبحان الله", "الحمد لله", "الله أكبر", "لا إله إلا الله", "أستغفر الله")
    }

    override fun onReceive(c: Context, intent: Intent) {
        val p = WidgetCore.prefs(c)
        when (intent.action) {
            ACTION_ADD -> p.edit().putInt("tasbih_count", p.getInt("tasbih_count", 0) + 1).apply()
            ACTION_RESET -> p.edit().putInt("tasbih_count", 0).apply()
            ACTION_NEXT -> p.edit().putInt("tasbih_idx", (p.getInt("tasbih_idx", 0) + 1) % DHIKR.size)
                .putInt("tasbih_count", 0).apply()
            else -> { super.onReceive(c, intent); return }
        }
        val m = AppWidgetManager.getInstance(c)
        onUpdate(c, m, m.getAppWidgetIds(ComponentName(c, TasbihWidget::class.java)))
    }

    private fun pi(c: Context, action: String, code: Int) = PendingIntent.getBroadcast(c, code,
        Intent(c, TasbihWidget::class.java).setAction(action),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)

    override fun build(c: Context): RemoteViews {
        val rv = RemoteViews(c.packageName, R.layout.widget_tasbih)
        val p = WidgetCore.prefs(c)
        rv.setTextViewText(R.id.count, p.getInt("tasbih_count", 0).toString())
        rv.setTextViewText(R.id.dhikr, DHIKR[p.getInt("tasbih_idx", 0) % DHIKR.size])
        rv.setOnClickPendingIntent(R.id.add, pi(c, ACTION_ADD, 1))
        rv.setOnClickPendingIntent(R.id.count, pi(c, ACTION_ADD, 1))
        rv.setOnClickPendingIntent(R.id.reset, pi(c, ACTION_RESET, 2))
        rv.setOnClickPendingIntent(R.id.dhikr, pi(c, ACTION_NEXT, 3))
        return rv
    }
}

class WidgetRefreshReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, intent: Intent) {
        WidgetCore.refreshAll(c)
    }
}
