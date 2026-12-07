package com.noor.noor.widget

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent

class PrayerWidget : AppWidgetProvider() {
    companion object {
        const val ACTION_TOGGLE_THEME = "com.noor.noor.widget.TOGGLE_THEME"
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == ACTION_TOGGLE_THEME) {
            val prefs = context.getSharedPreferences(
                PrayerWidgetService.PREFS_NAME, Context.MODE_PRIVATE)
            val cur = prefs.getString(PrayerWidgetService.KEY_WIDGET_THEME, "dark")
            prefs.edit().putString(PrayerWidgetService.KEY_WIDGET_THEME,
                if (cur == "light") "dark" else "light").apply()
            PrayerWidgetService.start(context)
            return
        }
        super.onReceive(context, intent)
    }

    override fun onUpdate(context: Context, m: AppWidgetManager, ids: IntArray) {
        PrayerWidgetService.start(context)
    }

    override fun onEnabled(context: Context) {
        PrayerWidgetService.start(context)
    }

    override fun onDisabled(context: Context) {
        context.stopService(Intent(context, PrayerWidgetService::class.java))
    }
}
