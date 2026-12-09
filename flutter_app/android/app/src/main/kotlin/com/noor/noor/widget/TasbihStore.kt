package com.noor.noor.widget

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar
import java.util.Locale

/**
 * The tasbih counter as one store, shared with the Flutter app.
 *
 * The app keeps its tasbih state in shared_preferences, which on Android is the
 * `FlutterSharedPreferences` file with a `flutter.` prefix on every key. The
 * widget reads and writes those exact keys, so the count the widget shows is the
 * count the app holds - there is no second counter to drift.
 *
 * The dhikr set lives in lib/tasbih_types.dart and is mirrored into
 * assets/data/tasbih_types.json (see tool/gen_tasbih_types.py); the widget reads
 * the JSON so the list cannot fork.
 */
object TasbihStore {
    private const val PREFS = "FlutterSharedPreferences"
    private const val K_IDX = "flutter.noor_tasbih_type_idx"
    private const val K_COUNTS = "flutter.noor_tasbih_counts"
    private const val K_TOTALS = "flutter.noor_tasbih_totals"
    private const val K_DAILY = "flutter.noor_tasbih_daily/"

    data class Dhikr(val id: String, val label: String, val text: String, val limit: Int)

    private var cached: List<Dhikr>? = null

    fun types(c: Context): List<Dhikr> {
        cached?.let { return it }
        val list = ArrayList<Dhikr>()
        try {
            c.assets.open("flutter_assets/assets/data/tasbih_types.json").use { ins ->
                val arr = JSONArray(ins.reader(Charsets.UTF_8).readText())
                for (i in 0 until arr.length()) {
                    val o = arr.getJSONObject(i)
                    list.add(Dhikr(
                        o.getString("id"),
                        o.optString("label", ""),
                        o.getString("text"),
                        o.optInt("limit", 33).coerceAtLeast(1)))
                }
            }
        } catch (_: Exception) {
        }
        if (list.isEmpty()) {
            list.add(Dhikr("subhan", "التسبيح", "سُبْحَانَ اللَّهِ", 33))
        }
        cached = list
        return list
    }

    fun prefs(c: Context): SharedPreferences = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun index(c: Context): Int {
        val n = types(c).size
        val p = prefs(c)
        val v = try {
            p.getLong(K_IDX, 0L)
        } catch (_: Exception) {
            try { p.getInt(K_IDX, 0).toLong() } catch (_: Exception) { 0L }
        }
        return if (v >= 0 && v < n) v.toInt() else 0
    }

    fun current(c: Context): Dhikr = types(c)[index(c)]

    private fun map(raw: String?): LinkedHashMap<String, Int> {
        val out = LinkedHashMap<String, Int>()
        if (raw.isNullOrBlank()) return out
        try {
            val o = JSONObject(raw)
            for (k in o.keys()) out[k] = o.optInt(k, 0)
        } catch (_: Exception) {
        }
        return out
    }

    private fun json(m: Map<String, Int>): String {
        val o = JSONObject()
        for ((k, v) in m) o.put(k, v)
        return o.toString()
    }

    fun counts(c: Context): LinkedHashMap<String, Int> = map(prefs(c).getString(K_COUNTS, null))

    fun totals(c: Context): LinkedHashMap<String, Int> = map(prefs(c).getString(K_TOTALS, null))

    /** The number the app shows for this dhikr: the count inside the current round. */
    fun shown(c: Context): Int {
        val t = current(c)
        return (counts(c)[t.id] ?: 0) % t.limit
    }

    /** One tap of the bead: same three writes the app's _tap() makes. */
    fun add(c: Context) {
        val t = current(c)
        val p = prefs(c)
        val counts = counts(c)
        val totals = totals(c)
        counts[t.id] = (counts[t.id] ?: 0) + 1
        totals[t.id] = (totals[t.id] ?: 0) + 1
        val dayKey = K_DAILY + dayKey()
        val daily = try { p.getLong(dayKey, 0L) } catch (_: Exception) { 0L }
        p.edit()
            .putString(K_COUNTS, json(counts))
            .putString(K_TOTALS, json(totals))
            .putLong(dayKey, daily + 1)
            .apply()
    }

    /** Same as the app's reset: the round starts over, the lifetime total stays. */
    fun reset(c: Context) {
        val t = current(c)
        val counts = counts(c)
        counts[t.id] = 0
        prefs(c).edit().putString(K_COUNTS, json(counts)).apply()
    }

    /** Next dhikr in the app's set; the app opens on the one picked here. */
    fun next(c: Context) {
        val n = types(c).size
        val i = (index(c) + 1) % n
        // The app writes this key with setInt, which lands as a long.
        prefs(c).edit().putLong(K_IDX, i.toLong()).apply()
    }

    /** Previous dhikr in the app's set (the back square on the card). */
    fun prev(c: Context) {
        val n = types(c).size
        val i = ((index(c) - 1) % n + n) % n
        prefs(c).edit().putLong(K_IDX, i.toLong()).apply()
    }

    private fun dayKey(): String {
        val n = Calendar.getInstance()
        return String.format(Locale.US, "%04d-%02d-%02d",
            n.get(Calendar.YEAR), n.get(Calendar.MONTH) + 1, n.get(Calendar.DAY_OF_MONTH))
    }
}
