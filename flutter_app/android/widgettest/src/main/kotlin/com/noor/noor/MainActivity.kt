package com.noor.noor

import android.app.Activity
import android.graphics.Color
import android.os.Bundle
import android.view.Gravity
import android.widget.LinearLayout
import android.widget.TextView

/**
 * Nothing but a page that says where to look. The widgets are the whole point
 * of this build; this activity exists because the widgets open it on a tap.
 */
class MainActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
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
}
