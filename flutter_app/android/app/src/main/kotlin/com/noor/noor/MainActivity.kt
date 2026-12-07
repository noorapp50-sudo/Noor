package com.noor.noor

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import com.noor.noor.widget.PrayerWidget
import com.noor.noor.widget.PrayerWidgetService
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        mediaChannel(flutterEngine)
        guardChannel(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "noor/widget")
            .setMethodCallHandler { call, result ->
                val prefs = getSharedPreferences(
                    PrayerWidgetService.PREFS_NAME, Context.MODE_PRIVATE)
                when (call.method) {
                    "setPrayerTimes" -> {
                        val e = prefs.edit()
                        (call.argument<Double>("lat"))?.let { e.putFloat(PrayerWidgetService.KEY_LAT, it.toFloat()) }
                        (call.argument<Double>("lng"))?.let { e.putFloat(PrayerWidgetService.KEY_LNG, it.toFloat()) }
                        call.argument<String>("city")?.let { e.putString(PrayerWidgetService.KEY_CITY, it) }
                        call.argument<String>("username")?.let { e.putString(PrayerWidgetService.KEY_USERNAME, it) }
                        call.argument<String>("hijriDate")?.let { e.putString(PrayerWidgetService.KEY_HIJRI_DATE, it) }
                        e.apply()
                        kick()
                        result.success(null)
                    }
                    "setTheme" -> {
                        val t = call.argument<String>("theme") ?: "dark"
                        prefs.edit().putString(PrayerWidgetService.KEY_THEME, t)
                            .putString(PrayerWidgetService.KEY_WIDGET_THEME, t).apply()
                        kick()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun mediaChannel(flutterEngine: FlutterEngine) {
        val ch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "noor/media")
        MediaNotifService.listener = { a, v -> runOnUiThread { ch.invokeMethod("action", mapOf("a" to a, "v" to v)) } }
        ch.setMethodCallHandler { call, result ->
            when (call.method) {
                "show" -> {
                    val i = android.content.Intent(this, MediaNotifService::class.java)
                        .putExtra("title", call.argument<String>("title"))
                        .putExtra("sub", call.argument<String>("sub"))
                        .putExtra("playing", call.argument<Boolean>("playing") ?: true)
                        .putExtra("pos", (call.argument<Number>("pos") ?: 0).toLong())
                        .putExtra("dur", (call.argument<Number>("dur") ?: 0).toLong())
                    androidx.core.content.ContextCompat.startForegroundService(this, i)
                    result.success(null)
                }
                "hide" -> { stopService(android.content.Intent(this, MediaNotifService::class.java)); result.success(null) }
                else -> result.notImplemented()
            }
        }
    }

    private var previewOverlayObj: com.noor.noor.guard.PrayerGuardOverlay? = null
    private fun previewGuard() {
        val o = com.noor.noor.guard.PrayerGuardOverlay(applicationContext) { _, _ -> }
        previewOverlayObj = o
        o.show("العصر", "Asr", "preview")
    }

    override fun onNewIntent(intent: android.content.Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
    }

    override fun onResume() {
        super.onResume()
        if (intent?.getBooleanExtra("preview_guard", false) == true) {
            intent.removeExtra("preview_guard")
            window.decorView.postDelayed({ previewGuard() }, 2500)
        }
    }

    private fun guardChannel(flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "noor/guard")
            .setMethodCallHandler { call, result ->
                val ctx = applicationContext
                when (call.method) {
                    "setEnabled" -> { com.noor.noor.guard.PrayerGuardPrefs.setEnabled(ctx, call.argument<Boolean>("enabled") == true); result.success(null) }
                    "previewOverlay" -> { previewGuard(); result.success(null) }
                    "isEnabled" -> result.success(com.noor.noor.guard.PrayerGuardPrefs.isEnabled(ctx))
                    "setPrayedStatus" -> {
                        val d = call.argument<String>("date"); val p = call.argument<String>("prayer")
                        if (d != null && p != null) com.noor.noor.guard.PrayerGuardPrefs.setPrayed(ctx, d, p, call.argument<Boolean>("prayed") == true)
                        result.success(null)
                    }
                    "checkPermissions" -> result.success(mapOf(
                        "overlay" to android.provider.Settings.canDrawOverlays(ctx),
                        "accessibility" to hasAccessibility()))
                    "requestOverlayPermission" -> {
                        try {
                            startActivity(android.content.Intent(android.provider.Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                android.net.Uri.parse("package:" + packageName)))
                        } catch (_: Exception) {}
                        result.success(null)
                    }
                    "requestAccessibilityPermission" -> {
                        try { startActivity(android.content.Intent(android.provider.Settings.ACTION_ACCESSIBILITY_SETTINGS)) } catch (_: Exception) {}
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun hasAccessibility(): Boolean {
        return try {
            val en = android.provider.Settings.Secure.getString(contentResolver,
                android.provider.Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES) ?: return false
            val flat = ComponentName(packageName, com.noor.noor.guard.PrayerGuardService::class.java.name).flattenToString()
            en.split(":").any { it.trim().equals(flat, ignoreCase = true) }
        } catch (_: Exception) { false }
    }

    private fun kick() {
        val awm = AppWidgetManager.getInstance(this)
        val ids = awm.getAppWidgetIds(ComponentName(this, PrayerWidget::class.java))
        if (ids.isNotEmpty()) PrayerWidgetService.start(this)
    }
}
