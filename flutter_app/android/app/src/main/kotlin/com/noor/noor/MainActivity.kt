package com.noor.noor

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import com.noor.noor.widget.WidgetCore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var engineRef: FlutterEngine? = null
    private var openChannel: MethodChannel? = null
    private var pendingAdhan: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        engineRef = flutterEngine
        migrationTestHooks()
        mediaChannel(flutterEngine)
        downloadChannel(flutterEngine)
        adhanChannel(flutterEngine)
        // a full-screen intent may have launched us before Dart was ready
        openChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "noor/open_adhan")
        pendingAdhan?.let { p -> pendingAdhan = null; openChannel?.invokeMethod("open", p) }
        migrateChannel(flutterEngine)
        sysChannel(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "noor/widget")
            .setMethodCallHandler { call, result ->
                val prefs = getSharedPreferences(
                    WidgetCore.PREFS, Context.MODE_PRIVATE)
                when (call.method) {
                    "setPrayerTimes" -> {
                        val e = prefs.edit()
                        (call.argument<Double>("lat"))?.let { e.putFloat("lat", it.toFloat()) }
                        (call.argument<Double>("lng"))?.let { e.putFloat("lng", it.toFloat()) }
                        call.argument<String>("city")?.let { e.putString("cityName", it) }
                        call.argument<String>("username")?.let { e.putString("username", it) }
                        call.argument<String>("hijriDate")?.let { e.putString("hijriDate", it) }
                        call.argument<String>("timesMs")?.let { e.putString("timesMs", it) }
                        call.argument<Int>("timesDay")?.let { e.putInt("timesDay", it) }
                        (call.argument<Any>("nextAtMs") as? Number)?.let { e.putLong("nextAtMs", it.toLong()) }
                        e.apply()
                        AdhanAlarms.reschedule(this)
                        kick()
                        result.success(null)
                    }
                    "refresh" -> {
                        // The tasbih page wrote its counter; redraw the widget
                        // from the same store.
                        kick()
                        result.success(null)
                    }
                    "setTheme" -> {
                        val t = call.argument<String>("theme") ?: "dark"
                        prefs.edit().putString("theme", t)
                            .putString("widgetTheme", t).apply()
                        kick()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }


    private fun downloadChannel(flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "noor/download")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "start", "update" -> {
                        val i = android.content.Intent(this, DownloadService::class.java)
                            .putExtra("title", call.argument<String>("title"))
                            .putExtra("sub", call.argument<String>("sub"))
                            .putExtra("pct", (call.argument<Number>("pct") ?: -1).toInt())
                        androidx.core.content.ContextCompat.startForegroundService(this, i)
                        result.success(null)
                    }
                    "stop" -> {
                        stopService(android.content.Intent(this, DownloadService::class.java))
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

    private fun adhanChannel(flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "noor/adhan")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "play" -> {
                        AdhanService.start(
                            this,
                            call.argument<String>("voice") ?: "qatami",
                            call.argument<String>("label") ?: "الأذان")
                        result.success(null)
                    }
                    "stop" -> {
                        sendBroadcast(android.content.Intent(AdhanService.A_STOP).setPackage(packageName))
                        result.success(null)
                    }
                    "isPlaying" -> result.success(AdhanService.playing)
                    "testIn" -> {
                        AdhanAlarms.armIn(this, (call.argument<Int>("seconds") ?: 120))
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /** A full-screen intent or a tap on the adhan notification names the prayer. */
    private fun handleAdhanIntent(intent: android.content.Intent?) {
        val prayer = intent?.getStringExtra("open_adhan") ?: return
        intent.removeExtra("open_adhan")
        val ch = openChannel
        if (ch == null) pendingAdhan = prayer else ch.invokeMethod("open", prayer)
    }

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        super.onCreate(savedInstanceState)
        if (android.os.Build.VERSION.SDK_INT >= 27) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        }
        handleAdhanIntent(intent)
        // an alarm can be lost to a force-stop or an OEM killer; re-arm on
        // every launch so the next prayer is always covered
        AdhanAlarms.reschedule(this)
    }

    override fun onNewIntent(intent: android.content.Intent) {
        // CI diagnostics: prove (or disprove) that a warm second launch fires
        // onNewIntent, before anything can swallow it.
        try {
            java.io.File(getExternalFilesDir(null), "hooks_seen.txt")
                .appendText(System.currentTimeMillis().toString() + " onNewIntent extras=" + (intent.extras?.keySet()?.toString() ?: "null") + "\n")
        } catch (_: Exception) {}
        android.util.Log.e("NoorMig", "onNewIntent fired extras=" + (intent.extras?.keySet()?.toString() ?: "null"))
        super.onNewIntent(intent)
        setIntent(intent)
        handleAdhanIntent(intent)
        // CI-only: a warm second launch lands here (singleTop), not in
        // onCreate, so the migration test hooks must run here too.
        migrationTestHooks("newIntent")
    }

    override fun onResume() {
        super.onResume()
    }

    private fun sysChannel(flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "noor/sys")
            .setMethodCallHandler { call, result ->
                fun open(i: android.content.Intent) {
                    try { startActivity(i.addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)) }
                    catch (_: Exception) {
                        try { startActivity(android.content.Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                            android.net.Uri.parse("package:" + packageName)).addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)) } catch (_: Exception) {}
                    }
                }
                when (call.method) {
                    "batteryExempt" -> {
                        val pm = getSystemService(Context.POWER_SERVICE) as android.os.PowerManager
                        result.success(pm.isIgnoringBatteryOptimizations(packageName))
                    }
                    "requestBattery" -> {
                        open(android.content.Intent(android.provider.Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                            android.net.Uri.parse("package:" + packageName)))
                        result.success(null)
                    }
                    "openAppSettings" -> {
                        open(android.content.Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                            android.net.Uri.parse("package:" + packageName)))
                        result.success(null)
                    }
                    "openNotifSettings" -> {
                        open(android.content.Intent(android.provider.Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                            .putExtra(android.provider.Settings.EXTRA_APP_PACKAGE, packageName))
                        result.success(null)
                    }
                    "canFsi" -> {
                        val nm = getSystemService(android.app.NotificationManager::class.java)
                        result.success(
                            if (android.os.Build.VERSION.SDK_INT >= 34) nm.canUseFullScreenIntent() else true)
                    }
                    "openFsi" -> {
                        if (android.os.Build.VERSION.SDK_INT >= 34) {
                            open(android.content.Intent(
                                "android.settings.MANAGE_APP_USE_FULL_SCREEN_INTENT",
                                android.net.Uri.parse("package:" + packageName)))
                        } else {
                            open(android.content.Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                                android.net.Uri.parse("package:" + packageName)))
                        }
                        result.success(null)
                    }
                    "rawAudioFile" -> {
                        // One copy of each adhan sound ships in res/raw, for the
                        // notification and the foreground service. The in-app
                        // player needs a file path, so hand it a cache copy.
                        val name = call.argument<String>("name") ?: ""
                        val id = resources.getIdentifier(name, "raw", packageName)
                        if (id == 0) {
                            result.success(null)
                        } else {
                            try {
                                val dir = java.io.File(cacheDir, "sounds").apply { mkdirs() }
                                val out = java.io.File(dir, "$name.ogg")
                                if (!out.exists() || out.length() == 0L) {
                                    resources.openRawResource(id).use { inp ->
                                        out.outputStream().use { o -> inp.copyTo(o) }
                                    }
                                }
                                result.success(out.absolutePath)
                            } catch (e: Exception) {
                                result.success(null)
                            }
                        }
                    }
                    "notifEnabled" -> result.success(
                        androidx.core.app.NotificationManagerCompat.from(this).areNotificationsEnabled())
                    "openExactAlarm" -> {
                        if (android.os.Build.VERSION.SDK_INT >= 31) {
                            open(android.content.Intent(android.provider.Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM,
                                android.net.Uri.parse("package:" + packageName)))
                        } else {
                            open(android.content.Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                                android.net.Uri.parse("package:" + packageName)))
                        }
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun migrateChannel(flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "noor/migrate")
            .setMethodCallHandler { call, result ->
                if (call.method != "readLegacy") { result.notImplemented(); return@setMethodCallHandler }
                // One-shot bridge: the original Capacitor app kept user data in the
                // WebView localStorage of origin https://localhost. That storage
                // survives the in-place update (same package + signature), so an
                // offscreen WebView on the same origin can read it once.
                var replied = false
                var wv: android.webkit.WebView? = null
                fun done(v: String?) {
                    if (replied) return
                    replied = true
                    try { wv?.destroy() } catch (_: Exception) {}
                    result.success(v)
                }
                try {
                    val view = android.webkit.WebView(this)
                    wv = view
                    view.settings.javaScriptEnabled = true
                    view.settings.domStorageEnabled = true
                    view.addJavascriptInterface(object {
                        @android.webkit.JavascriptInterface
                        fun postResult(v: String) { android.os.Handler(android.os.Looper.getMainLooper()).post { done(v.ifEmpty { null }) } }
                    }, "NoorMigrate")
                    view.webViewClient = object : android.webkit.WebViewClient() {
                        override fun shouldInterceptRequest(
                            v: android.webkit.WebView,
                            req: android.webkit.WebResourceRequest
                        ): android.webkit.WebResourceResponse? {
                            if (req.url.scheme == "https" && req.url.host == "localhost") {
                                return android.webkit.WebResourceResponse(
                                    "text/html", "utf-8",
                                    "<!doctype html><html><body></body></html>".byteInputStream(Charsets.UTF_8))
                            }
                            return super.shouldInterceptRequest(v, req)
                        }
                        override fun onPageFinished(v: android.webkit.WebView, url: String) {
                            v.evaluateJavascript(
                                "(function(){try{" +
                                "var cache=null;var clen=-1;" +
                                "for(var i=0;i<localStorage.length;i++){var k=localStorage.key(i);" +
                                "if(k&&k.indexOf('noor_rtdb_cache_')===0){var val=localStorage.getItem(k);" +
                                "if(val&&val.length>clen){clen=val.length;cache=val;}}}" +
                                "var out={cache:cache," +
                                "autoplay:localStorage.getItem('noor_autoplay')," +
                                "bgCustom:localStorage.getItem('app_bg_custom')," +
                                "hijriAdjust:localStorage.getItem('noor_hijri_adjust')," +
                                "hifzReciter:localStorage.getItem('noor_hifz_reciter_id')};" +
                                "NoorMigrate.postResult(JSON.stringify(out));" +
                                "}catch(e){NoorMigrate.postResult('');}})();", null)
                        }
                    }
                    view.loadUrl("https://localhost/legacy_migrate.html")
                    android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({ done(null) }, 8000)
                } catch (e: Exception) {
                    done(null)
                }
            }
    }

    /// CI-only hooks (intent extras; never set in production builds):
    /// noor_seed_legacy: write a fixture into the https://localhost WebView
    ///   localStorage, exactly where the Capacitor original kept it, and mark
    ///   the migration done so this first launch does not consume it.
    /// noor_unmigrate: clear the migration flag so the next launch migrates.
    /// noor_run_migration: ask the running Dart isolate to re-run the
    ///   migration (needed on warm launches, which skip Dart main()).
    /// noor_dump_prefs: 15s after launch, dump FlutterSharedPreferences to
    ///   files/migration_dump.json for adb pull.
    private fun migrationTestHooks(from: String = "configure") {
        val i = intent ?: return
        if (i.getBooleanExtra("noor_adhan_test", false)) {
            AdhanService.start(this, i.getStringExtra("noor_adhan_voice") ?: "qatami", "الأذان")
            android.util.Log.i(AdhanService.TAG, "ci hook started adhan")
        }
        val seen = listOf("noor_unmigrate", "noor_seed_legacy", "noor_run_migration", "noor_dump_prefs")
            .filter { i.getBooleanExtra(it, false) }
        if (seen.isNotEmpty()) {
            // CI diagnostics: prove the hooks ran, where, and with what extras.
            try {
                java.io.File(getExternalFilesDir(null), "hooks_seen.txt")
                    .appendText(System.currentTimeMillis().toString() + " from=" + from + " hooks=" + seen.joinToString(",") + "\n")
                android.util.Log.i("NoorMig", "hooks seen from=" + from + ": " + seen.joinToString(","))
            } catch (e: Exception) {
                android.util.Log.e("NoorMig", "marker write failed", e)
            }
        }
        if (i.getBooleanExtra("noor_unmigrate", false)) {
            getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                .edit()
                .remove("flutter.legacy_migrated_v1")
                .remove("flutter.legacy_migrate_attempts")
                .apply()
        }
        if (i.getBooleanExtra("noor_seed_legacy", false)) {
            seedLegacyLocalStorage()
        }
        if (i.getBooleanExtra("noor_run_migration", false)) {
            // Warm launches never re-execute Dart main(), so ask the running
            // isolate to re-run the migration after the flag was cleared.
            // On a cold launch the handler is not registered yet and Dart
            // main() runs the migration itself; the error is swallowed.
            android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                try {
                    engineRef?.let {
                        MethodChannel(it.dartExecutor.binaryMessenger, "noor/migrate_ctl")
                            .invokeMethod("run", null)
                    }
                } catch (_: Exception) {}
            }, 400)
        }
        if (i.getBooleanExtra("noor_dump_prefs", false)) {
            // Staggered dumps: a cold launch runs the migration from Dart main
            // with a bridge read that can take seconds; repeated overwrites
            // guarantee the pulled file reflects the settled state.
            val h = android.os.Handler(android.os.Looper.getMainLooper())
            for (delay in longArrayOf(15000, 20000, 25000, 30000, 35000, 40000)) {
                h.postDelayed({
                    try {
                        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                        val out = org.json.JSONObject()
                        // Flutter stores doubles as a prefixed string; decode
                        // it so the dump carries plain numbers.
                        val dprefix = "VGhpcyBpcyB0aGUgcHJlZml4IGZvciBEb3VibGUu"
                        for ((k, v) in prefs.all) {
                            if (!k.startsWith("flutter.")) continue
                            val v2 = if (v is String && v.startsWith(dprefix))
                                (v.removePrefix(dprefix).toDoubleOrNull() ?: v) else v
                            out.put(k.removePrefix("flutter."), v2)
                        }
                        java.io.File(getExternalFilesDir(null), "migration_dump.json").writeText(out.toString())
                        android.util.Log.i("NoorMig", "dump written at " + delay)
                    } catch (e: Exception) {
                        android.util.Log.e("NoorMig", "dump failed", e)
                        try {
                            java.io.File(getExternalFilesDir(null), "dump_error.txt")
                                .writeText(e.toString())
                        } catch (_: Exception) {}
                    }
                }, delay)
            }
        }
    }

    private fun seedLegacyLocalStorage() {
        // Fixture mirroring the original app's blob (rtdb cache + direct keys).
        val cache = """
            {"settings":{"app_bg_preset":"bg9","app_bg_type":"preset",
             "app_card_opacity":0.85,"app_font_scale":1.2,"quran_font_size":1.9,
             "theme":"light","notif_fajr":true,"notif_isha":false,
             "notif_daily":true,"notif_daily_hour":14,
             "tadabbur_last_date":"2026-11-30",
             "quran_bookmark":{"surah":2,"ayah":255},
             "favorite_surahs":[1,18,36],"favorite_reciters":["afs","basit"]},
             "daily_tracker":{"2026-12-01":{"prayers":{"fajr":true,"dhuhr":true},"quranWird":true}},
             "azkar":{"2026-12-01":{"27":{"2001":3,"2003":1},"9001":{"3002":3}}},
             "tasbih_daily":{"2026-12-01":250},
             "tasbih_totals":{"subhan":500},"tasbih_counts":{"subhan":12},
             "tasbih_type_idx":4,"hifz_results":{"2_0":"excellent"},
             "last_surah":18,"quran_completions":2,"tadabbur_streak":5}
        """.trimIndent().filter { !it.isWhitespace() }
        val js = "try{" +
            "localStorage.setItem('noor_uid','test-uid');" +
            "localStorage.setItem('noor_rtdb_cache_test-uid'," + org.json.JSONObject.quote(cache) + ");" +
            "localStorage.setItem('noor_autoplay','true');" +
            "NoorSeed.postResult('ok');" +
            "}catch(e){NoorSeed.postResult('');}"
        try {
            val view = android.webkit.WebView(this)
            view.settings.javaScriptEnabled = true
            view.settings.domStorageEnabled = true
            view.addJavascriptInterface(object {
                @android.webkit.JavascriptInterface
                fun postResult(v: String) {
                    // mark migration done so the seed launch itself skips it
                    getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                        .edit().putBoolean("flutter.legacy_migrated_v1", true).apply()
                    try {
                        java.io.File(getExternalFilesDir(null), "seed_done.txt").writeText("ok " + v.length)
                    } catch (_: Exception) {}
                    android.os.Handler(android.os.Looper.getMainLooper()).post {
                        try { view.destroy() } catch (_: Exception) {}
                    }
                }
            }, "NoorSeed")
            view.webViewClient = object : android.webkit.WebViewClient() {
                override fun shouldInterceptRequest(
                    v: android.webkit.WebView,
                    req: android.webkit.WebResourceRequest
                ): android.webkit.WebResourceResponse? {
                    if (req.url.scheme == "https" && req.url.host == "localhost") {
                        return android.webkit.WebResourceResponse(
                            "text/html", "utf-8",
                            "<!doctype html><html><body></body></html>".byteInputStream(Charsets.UTF_8))
                    }
                    return super.shouldInterceptRequest(v, req)
                }
                override fun onPageFinished(v: android.webkit.WebView, url: String) {
                    v.evaluateJavascript(js, null)
                }
            }
            view.loadUrl("https://localhost/legacy_seed.html")
        } catch (_: Exception) {}
    }


    private fun kick() { WidgetCore.refreshAll(this) }
}
