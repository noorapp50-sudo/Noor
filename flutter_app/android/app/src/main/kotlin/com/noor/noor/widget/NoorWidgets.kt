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
import android.os.Build
import android.text.SpannableString
import android.text.Spanned
import android.text.style.TypefaceSpan
import android.util.JsonReader
import android.util.Log
import android.util.TypedValue
import android.view.Gravity
import android.view.View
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

/** Arabic-Indic digits, for every number the widgets print. */
object Ar {
    private const val D = "٠١٢٣٤٥٦٧٨٩"

    fun digits(s: String): String = buildString(s.length) {
        for (ch in s) append(if (ch in '0'..'9') D[ch - '0'] else ch)
    }

    fun num(n: Int): String = digits(n.toString())

    fun two(n: Int): String = digits(if (n < 10) "0$n" else n.toString())
}

/**
 * What the launcher reports for one widget instance, in dp.
 *
 * A widget is a fixed set of RemoteViews: nothing inside it re-flows or re-sizes
 * by itself, so the type has to be re-applied on every draw from the cell size
 * Android reports for that instance. [k] is the factor every text size and
 * padding is multiplied by: 1.0 on the phone card the design was drawn for, up
 * to [MAX] on a tablet card, and it is driven by whichever side is tighter so a
 * wide card cannot push its rows out of the bottom.
 */
class Cell(val wDp: Int, val hDp: Int) {
    val known get() = wDp > 0 && hDp > 0
    val square get() = known && hDp > 0 && (wDp.toFloat() / hDp) in 0.8f..1.25f

    fun k(baseW: Int = 160, baseH: Int = 160): Float {
        if (!known) return 1f
        val f = minOf(wDp / baseW.toFloat(), hDp / baseH.toFloat())
        return f.coerceIn(1f, MAX)
    }

    companion object { const val MAX = 2.1f }
}

private fun RemoteViews.sp(id: Int, base: Float, k: Float) =
    setTextViewTextSize(id, TypedValue.COMPLEX_UNIT_SP, base * k)

/**
 * Set a widget's text with its typeface carried inside the string.
 *
 * android:fontFamily in the layout is honoured by some launchers and quietly
 * ignored by others, and RemoteViews has no setTypeface. A TypefaceSpan naming
 * the same font resource travels with the CharSequence, so the host draws the
 * real face however it inflates the layout. Below API 28 the span cannot name a
 * resource, so the XML attribute is left to do the work.
 */
private val FONT_IDS = mapOf(
    "font/plex_bold" to R.font.plex_bold,
    "font/plex_regular" to R.font.plex_regular,
    "font/aref_ruqaa_bold" to R.font.aref_ruqaa_bold,
)

/**
 * Set a widget's text with its typeface carried inside the string.
 *
 * android:fontFamily in the layout is honoured by some launchers and ignored by
 * others, and RemoteViews has no setTypeface. The span has to carry the loaded
 * Typeface itself: the TypefaceSpan(String) form takes a *family name* such as
 * "serif", so naming a font resource there resolves to nothing and every card
 * fell back to the system face.
 */
private fun RemoteViews.ft(c: Context, id: Int, text: CharSequence, font: String) {
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
        val tf = try { c.resources.getFont(FONT_IDS.getValue(font)) } catch (_: Exception) { null }
        val sp = SpannableString(text)
        if (tf != null && sp.isNotEmpty()) {
            sp.setSpan(TypefaceSpan(tf), 0, sp.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        }
        setTextViewText(id, sp)
    } else {
        setTextViewText(id, text)
    }
}

private fun Context.dp(v: Int): Int =
    (v * resources.displayMetrics.density + 0.5f).toInt()

/** Padding of the inner page, in the same proportion as its type. */
private fun RemoteViews.pad(c: Context, k: Float, l: Int, t: Int, r: Int, b: Int) =
    setViewPadding(R.id.page, c.dp((l * k).toInt()), c.dp((t * k).toInt()),
        c.dp((r * k).toInt()), c.dp((b * k).toInt()))

/** Shared logic for the four Noor home-screen widgets. */
object WidgetCore {
    const val PREFS = "NoorWidget"
    const val ACTION_REFRESH = "com.noor.noor.widget.REFRESH"
    val NAMES = arrayOf("الفجر", "الظهر", "العصر", "المغرب", "العشاء")

    // Paper-and-ink palette (1A), matching lib theme + the approved mockup.
    const val INK = 0xFF1E1710.toInt()
    const val BODY = 0xFF3A2E22.toInt()
    const val MUTED = 0xFF8B7961.toInt()
    const val SOFT = 0xFF9C8A70.toInt()

    // The widgets now sit on photographs, and a photograph picks its own ink:
    // a pale scene takes the dark paper ink, a dark scene takes cream. This is
    // chosen per background, never per prayer name.
    const val INK_L = 0xFFFBF6EA.toInt()
    const val BODY_L = 0xFFF0E6D2.toInt()
    const val MUTED_L = 0xFFE4D5BC.toInt()
    const val SOFT_L = 0xFFCDBCA0.toInt()

    /** The scene each prayer wears on the next-prayer widget. */
    val NEXT_BG = intArrayOf(
        R.drawable.nw_bg_next_fajr,
        R.drawable.nw_bg_next_dhuhr,
        R.drawable.nw_bg_next_asr,
        R.drawable.nw_bg_next_maghrib,
        R.drawable.nw_bg_next_isha,
    )

    /** Which of those scenes are pale enough to need the dark ink. */
    val NEXT_DARK_INK = booleanArrayOf(true, false, true, false, false)

    class Day(val times: LongArray, val next: Int, val nextAt: Long)

    fun prefs(c: Context) = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    /**
     * Debug harness only: draw as if the card were this cell. The preview
     * activity sets it so CI can screenshot the tablet-size layout on any AVD.
     */
    object DebugCell { @Volatile var w = 0; @Volatile var h = 0 }

    /**
     * The cell this instance currently occupies.
     *
     * Launcher3 hands over the two orientations' cell metrics crossed: MIN
     * carries the portrait cell width with the landscape cell height, MAX
     * carries the landscape cell width with the portrait cell height. Measured
     * on the emulator launcher, against the bounds it actually laid out: a 2x2
     * shown at 146x275dp reported min 145x134 / max 266x275 in portrait, and a
     * 2x2 shown at 304x224dp reported min 220x224 / max 304x304 in landscape.
     * Reading MIN alone drew every card at half the height it was shown at, and
     * the launcher then stretched that picture into the cell, which is what
     * bent the type and pushed the prayer table onto the card's edge. So the
     * real cell is the MIN width with the MAX height in portrait, and the MAX
     * width with the MIN height in landscape. A launcher that reports the same
     * figure twice (min == max, the normal case for a widget that cannot be
     * resized) is taken at its word, so a healthy launcher is unaffected.
     */
    fun cell(c: Context, id: Int): Cell {
        if (DebugCell.w > 0 && DebugCell.h > 0) return Cell(DebugCell.w, DebugCell.h)
        return try {
            val o = AppWidgetManager.getInstance(c).getAppWidgetOptions(id)
            val minW = o?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0) ?: 0
            val minH = o?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 0) ?: 0
            val maxW = o?.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, 0) ?: 0
            val maxH = o?.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0) ?: 0
            if (minW == maxW && minH == maxH) return Cell(minW, minH)
            val portrait = c.resources.configuration.orientation ==
                android.content.res.Configuration.ORIENTATION_PORTRAIT
            val w = if (portrait) (if (minW > 0) minW else maxW) else (if (maxW > 0) maxW else minW)
            val h = if (portrait) (if (maxH > 0) maxH else minH) else (if (minH > 0) minH else maxH)
            Cell(w, h)
        } catch (_: Exception) { Cell(0, 0) }
    }

    /** This instance's card size in pixels, at the device's own density. */
    fun px(c: Context, id: Int, defW: Int, defH: Int): IntArray {
        val cell = cell(c, id)
        val wDp = if (cell.wDp > 0) cell.wDp else defW
        val hDp = if (cell.hDp > 0) cell.hDp else defH
        val d = c.resources.displayMetrics.density
        return intArrayOf((wDp * d).toInt().coerceIn(180, 2400),
                          (hDp * d).toInt().coerceIn(120, 1400))
    }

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

    /** Clock time as printed on the page: Arabic digits, then ص/م. */
    fun time12(ms: Long): Pair<String, String> {
        val d = Date(ms)
        val cal = Calendar.getInstance().apply { time = d }
        val s = SimpleDateFormat("h:mm", Locale.ENGLISH).format(d)
        return Pair(Ar.digits(s), if (cal.get(Calendar.AM_PM) == Calendar.AM) "ص" else "م")
    }

    class Cd(val h: Int, val m: Int, val s: Int)

    /** Whole seconds left, rounded up, so the cells read 00:00:00 at the adhan. */
    fun countdown(leftMs: Long): Cd {
        val t = ((leftMs.coerceAtLeast(0L) + 999L) / 1000L).toInt()
        return Cd(t / 3600, (t / 60) % 60, t % 60)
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
        try { am.setExact(AlarmManager.RTC, at, pi) } catch (_: Exception) { am.set(AlarmManager.RTC, at, pi) }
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
        p.getString(key, null)?.let { return Pair(it, "$name  ${Ar.num(a)}") }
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
                    Pair(found, "$name  ${Ar.num(a)}")
                }
            }
        } catch (_: Exception) { null }
    }

    fun toArabic(n: Int): String = Ar.num(n)
}

/**
 * Draw a card. If the drawing throws, the card keeps its own photograph and
 * prints the exception on its face, so a screenshot of the widget names the
 * cause instead of showing the host's generic "problem loading widget" box.
 */
private fun why(t: Throwable): String =
    (t.javaClass.simpleName + ": " + (t.message ?: "")).replace("\n", " ")

private fun remember(c: Context, t: Throwable) {
    try {
        WidgetCore.prefs(c).edit().putString("lastError", android.util.Log.getStackTraceString(t)).apply()
    } catch (_: Throwable) { }
}

internal fun safeArt(c: Context, w: Int, h: Int, plate: Int, dark: Boolean,
                    block: () -> android.graphics.Bitmap): android.graphics.Bitmap =
    try {
        WidgetArt.fit(block())
    } catch (t: Throwable) {
        remember(c, t)
        WidgetArt.fit(WidgetArt.failure(c, w, h, plate, why(t), dark))
    }

abstract class BaseWidget : AppWidgetProvider() {
    /** One RemoteViews per instance, because each instance has its own cell size. */
    abstract fun build(c: Context, id: Int): RemoteViews

    /**
     * Print the cell the launcher says this instance occupies, so the real size
     * on a real tablet can be read instead of guessed. Read it with
     * `adb logcat -s NoorWidgetSize`.
     */
    private fun logSize(c: Context, m: AppWidgetManager, id: Int, whenIt: String) {
        try {
            val o = m.getAppWidgetOptions(id)
            val minW = o?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0) ?: 0
            val minH = o?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 0) ?: 0
            val maxW = o?.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, 0) ?: 0
            val maxH = o?.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0) ?: 0
            val dm = c.resources.displayMetrics
            val cfg = c.resources.configuration
            // The API reports dp, not a grid. These are the cells Android's own
            // 73dp rule implies for the reported width and height.
            val cols = if (minW > 0) (minW + 16) / 73 else 0
            val rows = if (minH > 0) (minH + 16) / 73 else 0
            Log.i("NoorWidgetSize", "$whenIt id=$id minDp=${minW}x$minH maxDp=${maxW}x$maxH " +
                "impliedCells=${cols}x$rows density=${dm.density} " +
                "screen=${cfg.screenWidthDp}x${cfg.screenHeightDp}dp")
        } catch (t: Throwable) {
            Log.w("NoorWidgetSize", "could not read the options: $t")
        }
    }

    override fun onUpdate(c: Context, m: AppWidgetManager, ids: IntArray) {
        for (id in ids) {
            // The options callback does not fire again for a widget that is
            // already placed, so the first build of each instance logs too.
            if (loggedSizes.add(id)) logSize(c, m, id, "first-build")
            val rv = try {
                build(c, id)
            } catch (t: Throwable) {
                remember(c, t)
                val px = WidgetCore.px(c, id, 250, 110)
                RemoteViews(c.packageName, R.layout.widget_art).apply {
                    setImageViewBitmap(R.id.art, WidgetArt.fit(WidgetArt.failure(c, px[0], px[1],
                        R.drawable.nw_bg_times, why(t), true)))
                }
            }
            // Apply it here first. If the views themselves are wrong the host
            // would only show its own error box; this way the failure lands in
            // our own log and on the card.
            try {
                rv.apply(c, android.widget.FrameLayout(c))
            } catch (e: Throwable) {
                remember(c, e)
                val px = WidgetCore.px(c, id, 250, 110)
                val bad = RemoteViews(c.packageName, R.layout.widget_art).apply {
                    setImageViewBitmap(R.id.art, WidgetArt.fit(WidgetArt.failure(c, px[0], px[1],
                        R.drawable.nw_bg_times, "apply: " + why(e), true)))
                }
                m.updateAppWidget(id, bad)
                continue
            }
            m.updateAppWidget(id, rv)
        }
        WidgetCore.scheduleNext(c)
    }
    /** The user resized the card: redraw at the new size. */
    override fun onAppWidgetOptionsChanged(
        c: Context, m: AppWidgetManager, id: Int, options: android.os.Bundle) {
        logSize(c, m, id, "resize")
        m.updateAppWidget(id, build(c, id))
    }
    override fun onEnabled(c: Context) { WidgetCore.scheduleNext(c) }

    private companion object {
        /** Instances already logged in this process, so the log stays readable. */
        val loggedSizes: MutableSet<Int> = java.util.Collections.synchronizedSet(HashSet<Int>())
    }
}

/** The five times, printed as a ruled table with dotted leaders. */
class PrayerTimesWidget : BaseWidget() {
    override fun build(c: Context, id: Int): RemoteViews {
        val px = WidgetCore.px(c, id, 250, 110)
        val rv = RemoteViews(c.packageName, R.layout.widget_art)
        rv.setOnClickPendingIntent(R.id.root, WidgetCore.openApp(c))
        val day = WidgetCore.compute(c)
        if (day == null) {
            rv.setImageViewBitmap(R.id.art, WidgetArt.fit(WidgetArt.placeholder(c, px[0], px[1],
                R.drawable.nw_bg_times, "افتح نُور لتحديد موقعك", true)))
            return rv
        }
        val times = Array(5) { WidgetCore.time12(day.times[it]).first }
        val ampm = Array(5) { WidgetCore.time12(day.times[it]).second }
        val marks = BooleanArray(5) { it == day.next }
        val hijri = WidgetCore.prefs(c).getString("hijriDate", null) ?: ""
        rv.setImageViewBitmap(R.id.art, safeArt(c, px[0], px[1], R.drawable.nw_bg_times, true) { WidgetArt.times(c, px[0], px[1], WidgetCore.NAMES,
            times, ampm, day.next, hijri, marks) })
        return rv
    }
}

/**
 * Next prayer with a printed countdown. The countdown cells are plain
 * TextViews that [NoorTicker] rewrites once a second: a Chronometer is the only
 * self-ticking RemoteViews view, but it prints Latin digits and cannot be split
 * into three labelled cells.
 */
class NextPrayerWidget : BaseWidget() {
    override fun build(c: Context, id: Int): RemoteViews {
        val px = WidgetCore.px(c, id, 110, 110)
        val rv = RemoteViews(c.packageName, R.layout.widget_art)
        rv.setOnClickPendingIntent(R.id.root, WidgetCore.openApp(c))
        val day = WidgetCore.compute(c)
        if (day == null) {
            rv.setImageViewBitmap(R.id.art, WidgetArt.fit(WidgetArt.placeholder(c, px[0], px[1],
                R.drawable.nw_bg_next_isha, "افتح التطبيق", false)))
            return rv
        }
        rv.setImageViewBitmap(R.id.art, safeArt(c, px[0], px[1], WidgetCore.NEXT_BG[day.next], WidgetCore.NEXT_DARK_INK[day.next]) { face(c, day, px[0], px[1]) })
        return rv
    }

    companion object {
        /** The whole face, redrawn for the once-a-second partial update. */
        fun face(c: Context, day: WidgetCore.Day, w: Int, h: Int): android.graphics.Bitmap {
            val p = day.next
            val (t, ap) = WidgetCore.time12(day.nextAt)
            val cd = WidgetCore.countdown(day.nextAt - System.currentTimeMillis())
            return WidgetArt.next(c, w, h, WidgetCore.NAMES[p], cd.h, cd.m, cd.s,
                // The time is isolated as a left-to-right run: without the
                // isolate the bidi pass can move the colon off the digits in an
                // Arabic paragraph and the time reads wrong.
                "الأذان \u2066$t\u2069 $ap", WidgetCore.NEXT_DARK_INK[p], WidgetCore.NEXT_BG[p])
        }

        fun cells(c: Context, leftMs: Long): RemoteViews {
            val ids = AppWidgetManager.getInstance(c)
                .getAppWidgetIds(ComponentName(c, NextPrayerWidget::class.java))
            val px = WidgetCore.px(c, if (ids.isEmpty()) 0 else ids[0], 110, 110)
            val rv = RemoteViews(c.packageName, R.layout.widget_art)
            val day = WidgetCore.compute(c)
            if (day != null) rv.setImageViewBitmap(R.id.art, safeArt(c, px[0], px[1], WidgetCore.NEXT_BG[day.next], WidgetCore.NEXT_DARK_INK[day.next]) { face(c, day, px[0], px[1]) })
            return rv
        }
    }

    override fun onUpdate(c: Context, m: AppWidgetManager, ids: IntArray) {
        super.onUpdate(c, m, ids)
        if (ids.isEmpty()) NoorTicker.stop(c) else NoorTicker.start(c)
    }

    override fun onDeleted(c: Context, ids: IntArray) {
        super.onDeleted(c, ids)
        val left = AppWidgetManager.getInstance(c)
            .getAppWidgetIds(ComponentName(c, NextPrayerWidget::class.java))
        if (left.isEmpty()) NoorTicker.stop(c)
    }

}

class AyahWidget : BaseWidget() {
    override fun build(c: Context, id: Int): RemoteViews {
        val px = WidgetCore.px(c, id, 250, 110)
        val rv = RemoteViews(c.packageName, R.layout.widget_art)
        rv.setOnClickPendingIntent(R.id.root, WidgetCore.openApp(c))
        val p = WidgetCore.prefs(c)
        val a = WidgetCore.ayahOfToday(c)
        rv.setImageViewBitmap(R.id.art, safeArt(c, px[0], px[1], R.drawable.nw_bg_ayah, true) { WidgetArt.ayah(c, px[0], px[1],
            a?.first ?: "أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ", a?.second ?: "",
            p.getString("hijriDate", null) ?: "", p.getString("cityName", null) ?: "") })
        return rv
    }
}

class TasbihWidget : BaseWidget() {
    companion object {
        const val ACTION_ADD = "com.noor.noor.widget.TASBIH_ADD"
        const val ACTION_RESET = "com.noor.noor.widget.TASBIH_RESET"
        const val ACTION_NEXT = "com.noor.noor.widget.TASBIH_NEXT"
        const val ACTION_PREV = "com.noor.noor.widget.TASBIH_PREV"
        const val ACTION_CHANGED = "com.noor.noor.widget.TASBIH_CHANGED"
    }

    override fun onReceive(c: Context, intent: Intent) {
        when (intent.action) {
            ACTION_ADD -> TasbihStore.add(c)
            ACTION_RESET -> TasbihStore.reset(c)
            ACTION_NEXT -> TasbihStore.next(c)
            ACTION_PREV -> TasbihStore.prev(c)
            else -> { super.onReceive(c, intent); return }
        }
        val m = AppWidgetManager.getInstance(c)
        onUpdate(c, m, m.getAppWidgetIds(ComponentName(c, TasbihWidget::class.java)))
        // Any other surface showing the counter (the debug preview) can redraw.
        c.sendBroadcast(Intent(ACTION_CHANGED).setPackage(c.packageName))
    }

    private fun pi(c: Context, action: String, code: Int) = PendingIntent.getBroadcast(c, code,
        Intent(c, TasbihWidget::class.java).setAction(action),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)

    /**
     * The card is the bead.
     *
     * This card was the only one the host refused, and it was the only one whose
     * RemoteViews carried a second view and a second click handler: a bare
     * transparent View over the button, with the root also clickable. It now
     * uses the same layout as the three cards that work, with one click on the
     * card itself, so a tap anywhere on the face adds a bead. The «سبّح» plate
     * is still drawn where the button sits.
     */
    override fun build(c: Context, id: Int): RemoteViews {
        val px = WidgetCore.px(c, id, 110, 110)
        // Not widget_art: that face has no click targets of its own, so the two
        // chevrons drawn on it could only add a bead. This layout lays two
        // targets over the arrows and leaves the rest of the face to the counter.
        val rv = RemoteViews(c.packageName, R.layout.widget_art_tasbih)
        val t = try {
            TasbihStore.current(c)
        } catch (e: Throwable) {
            remember(c, e)
            null
        }
        val shown = try { Ar.num(TasbihStore.shown(c)) } catch (e: Throwable) { remember(c, e); "!" }
        val limit = try { Ar.num(t!!.limit) } catch (e: Throwable) { remember(c, e); "" }
        val target = if (limit.isEmpty()) "" else "الهدف $limit"
        val dhikr = t?.text ?: "سُبْحَانَ اللَّهِ"
        rv.setImageViewBitmap(R.id.art, safeArt(c, px[0], px[1], R.drawable.nw_bg_tasbih, false) {
            WidgetArt.tasbih(c, px[0], px[1], dhikr, shown, target)
        })
        rv.setOnClickPendingIntent(R.id.art, pi(c, ACTION_ADD, 1))
        rv.setOnClickPendingIntent(R.id.next, pi(c, ACTION_NEXT, 2))
        rv.setOnClickPendingIntent(R.id.prev, pi(c, ACTION_PREV, 3))
        // The drawing centres a square of the cell's short side; the two targets
        // sit in that square, so give the square the same size here.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val density = c.resources.displayMetrics.density
            val side = minOf(px[0], px[1]) / density
            rv.setViewLayoutWidth(R.id.square, side, android.view.ViewGroup.LayoutParams.MATCH_PARENT)
            rv.setViewLayoutHeight(R.id.square, side, android.view.ViewGroup.LayoutParams.MATCH_PARENT)
        }
        return rv
    }
}

class WidgetRefreshReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, intent: Intent) {
        WidgetCore.refreshAll(c)
    }
}

/**
 * Second-by-second redraw of the next-prayer cells.
 *
 * RemoteViews can only tick by itself through a Chronometer, which prints Latin
 * digits and cannot be split into three cells, so the countdown is rewritten
 * from here. While the screen is on it fires once a second; while it is off it
 * backs off to one probe every 10s (and the system defers those in Doze), so the
 * widget costs nothing overnight and catches up within a second of waking.
 */
class NoorTickReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, intent: Intent) {
        if (intent.action == NoorTicker.ACTION_TICK) NoorTicker.tick(c)
    }
}

object NoorTicker {
    const val ACTION_TICK = "com.noor.noor.widget.TICK"
    private const val REQ = 91

    private val handler = android.os.Handler(android.os.Looper.getMainLooper())
    private var appCtx: Context? = null
    private val ticker = object : Runnable {
        override fun run() {
            val c = appCtx ?: return
            tick(c)
        }
    }

    private fun ids(c: Context): IntArray = AppWidgetManager.getInstance(c)
        .getAppWidgetIds(ComponentName(c, NextPrayerWidget::class.java))

    private fun pi(c: Context) = PendingIntent.getBroadcast(c, REQ,
        Intent(c, NoorTickReceiver::class.java).setAction(ACTION_TICK),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)

    private fun alarm(c: Context) = c.getSystemService(Context.ALARM_SERVICE) as AlarmManager

    private fun schedule(c: Context, delayMs: Long) {
        val am = alarm(c)
        val at = System.currentTimeMillis() + delayMs
        try {
            if (android.os.Build.VERSION.SDK_INT >= 31 && !am.canScheduleExactAlarms()) {
                am.set(AlarmManager.RTC, at, pi(c))
            } else {
                am.setExact(AlarmManager.RTC, at, pi(c))
            }
        } catch (_: Exception) {
            try { am.set(AlarmManager.RTC, at, pi(c)) } catch (_: Exception) { }
        }
    }

    fun start(c: Context) {
        if (ids(c).isEmpty()) return
        appCtx = c.applicationContext
        schedule(c, 250L)
        handler.removeCallbacks(ticker)
        handler.postDelayed(ticker, 250L)
    }

    fun stop(c: Context) {
        try { alarm(c).cancel(pi(c)) } catch (_: Exception) { }
        handler.removeCallbacks(ticker)
    }

    fun tick(c: Context) {
        val ids = ids(c)
        if (ids.isEmpty()) return
        val now = System.currentTimeMillis()
        val day = WidgetCore.compute(c, now)
        if (day == null) {
            stop(c)
            return
        }
        if (day.nextAt <= now) {
            // The adhan passed (or the day rolled over): full redraw, then stop.
            WidgetCore.refreshAll(c)
            return
        }
        val rv = NextPrayerWidget.cells(c, day.nextAt - now)
        AppWidgetManager.getInstance(c).partiallyUpdateAppWidget(ids, rv)
        val pm = c.getSystemService(Context.POWER_SERVICE) as android.os.PowerManager
        val on = try { pm.isInteractive } catch (_: Exception) { true }
        schedule(c, if (on) (1000L - (now % 1000L) + 40L).coerceAtLeast(150L) else 10_000L)
        // the alarm is only a backstop: on Android 12+ it can be batched to five
        // or ten seconds, so the visible second is driven from here
        appCtx = c.applicationContext
        handler.removeCallbacks(ticker)
        if (on) handler.postDelayed(ticker, (1000L - (now % 1000L) + 30L).coerceAtLeast(120L))
    }
}

