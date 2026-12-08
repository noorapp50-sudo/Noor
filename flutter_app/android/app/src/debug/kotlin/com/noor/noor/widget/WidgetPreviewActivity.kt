package com.noor.noor.widget

import android.app.Activity
import android.graphics.Color
import android.os.Bundle
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.RemoteViews

/** Debug-only: inflates each widget's RemoteViews so CI can screenshot them. */
class WidgetPreviewActivity : Activity() {
    override fun onCreate(b: Bundle?) {
        super.onCreate(b)
        if (intent.getBooleanExtra("guard", false)) {
            setContentView(layoutInflater.inflate(com.noor.noor.R.layout.overlay_prayer_guard, null))
            return
        }
        val p = WidgetCore.prefs(this)
        p.edit().putFloat("lat", 30.0444f).putFloat("lng", 31.2357f)
            .putString("cityName", "القاهرة").putString("hijriDate", "٢٥ جمادى الأولى ١٤٤٨").putInt("tasbih_count", 33).apply()
        val root = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setBackgroundColor(Color.parseColor("#6B7F8E")); setPadding(24, 60, 24, 24) }
        fun add(rv: RemoteViews, wDp: Int, hDp: Int) {
            val d = resources.displayMetrics.density
            val box = FrameLayout(this)
            box.addView(rv.apply(this, box))
            root.addView(box, LinearLayout.LayoutParams((wDp * d).toInt(), (hDp * d).toInt()).apply { bottomMargin = 24 })
        }
        add(PrayerTimesWidget().build(this), 360, 140)
        add(AyahWidget().build(this), 360, 140)
        val row = LinearLayout(this)
        root.addView(row)
        val d = resources.displayMetrics.density
        for (rv in listOf(NextPrayerWidget().build(this), TasbihWidget().build(this))) {
            val box = FrameLayout(this)
            box.addView(rv.apply(this, box))
            row.addView(box, LinearLayout.LayoutParams((170 * d).toInt(), (150 * d).toInt()).apply { rightMargin = 20 })
        }
        setContentView(root)
    }
}
