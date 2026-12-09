package com.noor.noor

import android.app.Activity
import android.graphics.Color
import android.os.Bundle
import android.view.Gravity
import android.widget.LinearLayout
import android.widget.TextView
import com.noor.noor.widget.WidgetCore

/**
 * Nothing but a page that says where to look. The widgets are the whole point
 * of this build; this activity exists because the widgets open it on a tap.
 */
class MainActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        seed()
        val pad = (24 * resources.displayMetrics.density).toInt()
        val box = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setPadding(pad, pad, pad, pad)
            setBackgroundColor(Color.parseColor("#FBF6EA"))
        }
        fun line(t: String, size: Float, colour: String) = box.addView(TextView(this).apply {
            text = t
            textSize = size
            setTextColor(Color.parseColor(colour))
            gravity = Gravity.CENTER
        })
        line("نُور — الويدجت", 26f, "#1E1710")
        line("اضغط مطولاً على الشاشة الرئيسية، ثم اختيار الأدوات، ثم نور.", 16f, "#3A2E22")
        line("أربع أدوات: المواقيت، الصلاة القادمة، الآية، التسبيح.", 14f, "#8B7961")
        setContentView(box)
    }

    /**
     * The app is what normally fills in the widget's stored state. This build has
     * no app, so it seeds the one thing the widgets cannot work out for
     * themselves: where the phone is. Cairo, and the date, so the cards draw
     * with real times instead of the "open Noor" placeholder.
     */
    private fun seed() {
        val p = getSharedPreferences("NoorWidget", MODE_PRIVATE)
        if (!p.contains("lat")) {
            val months = arrayOf("محرم", "صفر", "ربيع الأول", "ربيع الآخر", "جمادى الأولى",
                "جمادى الآخرة", "رجب", "شعبان", "رمضان", "شوال", "ذو القعدة", "ذو الحجة")
            val hd = java.time.chrono.HijrahDate.now()
            fun ar(n: Int) = n.toString().map { if (it in '0'..'9') ('\u0660' + (it - '0')) else it }
                .joinToString("")
            val hijri = "${ar(hd.get(java.time.temporal.ChronoField.DAY_OF_MONTH))} " +
                "${months[hd.get(java.time.temporal.ChronoField.MONTH_OF_YEAR) - 1]} " +
                ar(hd.get(java.time.temporal.ChronoField.YEAR))
            p.edit()
                .putFloat("lat", 30.0444f)
                .putFloat("lng", 31.2357f)
                .putString("cityName", "القاهرة")
                .putString("hijriDate", hijri)
                .apply()
        }
        WidgetCore.refreshAll(this)
    }
}
