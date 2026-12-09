package com.noor.noor.widget

import android.app.Activity
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.Color
import android.os.Build
import android.os.Bundle
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.RemoteViews

/**
 * Debug-only: inflates each widget's RemoteViews so CI can screenshot them.
 * It also listens to the live ticker, so the countdown in the shot is the one
 * the widget would be showing this second.
 */
class WidgetPreviewActivity : Activity() {
    private var nextBox: FrameLayout? = null
    private var tasbihBox: FrameLayout? = null
    private var receiver: BroadcastReceiver? = null

    override fun onCreate(b: Bundle?) {
        super.onCreate(b)
        if (intent.getBooleanExtra("guard", false)) {
            setContentView(layoutInflater.inflate(com.noor.noor.R.layout.overlay_prayer_guard, null))
            return
        }
        seed()
        build()
        val r = object : BroadcastReceiver() {
            override fun onReceive(c: Context, i: Intent) {
                when (i.action) {
                    NoorTicker.ACTION_TICK -> fill(nextBox, NextPrayerWidget().build(c))
                    TasbihWidget.ACTION_CHANGED -> fill(tasbihBox, TasbihWidget().build(c))
                }
            }
        }
        receiver = r
        val f = IntentFilter().apply {
            addAction(NoorTicker.ACTION_TICK)
            addAction(TasbihWidget.ACTION_CHANGED)
        }
        if (Build.VERSION.SDK_INT >= 33) {
            registerReceiver(r, f, Context.RECEIVER_NOT_EXPORTED)
        } else {
            @Suppress("UnspecifiedRegisterReceiverFlag")
            registerReceiver(r, f)
        }
    }

    override fun onDestroy() {
        receiver?.let { try { unregisterReceiver(it) } catch (_: Exception) { } }
        receiver = null
        super.onDestroy()
    }

    private fun fill(box: FrameLayout?, rv: RemoteViews) {
        if (box == null) return
        box.removeAllViews()
        box.addView(rv.apply(this, box))
    }

    private fun seed() {
        WidgetCore.prefs(this).edit()
            .putFloat("lat", 30.0444f).putFloat("lng", 31.2357f)
            .putString("cityName", "القاهرة")
            .putString("hijriDate", "٢٠ جمادى الآخرة ١٤٤٨")
            .apply()
        // A profile, so a CI launch of the app itself lands on the home screen
        // instead of onboarding (the app reads these same keys).
        TasbihStore.prefs(this).edit()
            .putString("flutter.noor_name", "سيف")
            .putString("flutter.noor_gender", "male")
            .putString("flutter.noor_gov", "cairo")
            .apply()
    }

    private fun build() {
        val d = resources.displayMetrics.density
        val r = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setBackgroundColor(Color.parseColor("#6B7F8E"))
            setPadding(24, 60, 24, 24)
        }
        fun add(rv: RemoteViews, wDp: Int, hDp: Int) {
            val box = FrameLayout(this)
            box.addView(rv.apply(this, box))
            r.addView(box, LinearLayout.LayoutParams((wDp * d).toInt(), (hDp * d).toInt())
                .apply { bottomMargin = 24 })
        }
        add(AyahWidget().build(this), 340, 150)
        add(PrayerTimesWidget().build(this), 340, 175)
        val row = LinearLayout(this)
        r.addView(row)
        val nb = FrameLayout(this)
        nb.addView(NextPrayerWidget().build(this).apply(this, nb))
        row.addView(nb, LinearLayout.LayoutParams((160 * d).toInt(), (155 * d).toInt())
            .apply { rightMargin = 20 })
        val tb = FrameLayout(this)
        tb.addView(TasbihWidget().build(this).apply(this, tb))
        row.addView(tb, LinearLayout.LayoutParams((160 * d).toInt(), (155 * d).toInt()))
        nextBox = nb
        tasbihBox = tb
        setContentView(r)
    }
}
