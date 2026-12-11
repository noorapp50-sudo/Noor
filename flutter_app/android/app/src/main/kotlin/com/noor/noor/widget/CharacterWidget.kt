package com.noor.noor.widget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import com.noor.noor.R

/**
 * The character, on the home screen.
 *
 * Tapping the card steps to the next expression. The eight faces are drawn on
 * one fixed canvas, so the body stays exactly where it was: only the face in
 * the sprite changes. The same face index is shared with the app through
 * FlutterSharedPreferences, so the widget and the quiz screens agree on which
 * expression the character is wearing.
 */
class CharacterWidget : BaseWidget() {
    companion object {
        const val ACTION_NEXT = "com.noor.noor.widget.CHAR_NEXT"
        const val ACTION_CHANGED = "com.noor.noor.widget.CHAR_CHANGED"
        private const val K_FACE = "flutter.noor_char_face"
        private const val K_GENDER = "flutter.noor_gender"
        val FACES = listOf(
            "face-1-happy", "face-2-laugh", "face-3-calm", "face-4-curious",
            "face-5-thinking", "face-6-surprised", "face-7-sad", "face-8-confident",
        )
    }

    override fun onReceive(c: Context, intent: Intent) {
        if (intent.action == ACTION_NEXT) {
            val p = WidgetCore.prefs(c)
            val next = ((p.getInt(K_FACE, 0)) + 1) % FACES.size
            p.edit().putInt(K_FACE, next).apply()
            val m = AppWidgetManager.getInstance(c)
            onUpdate(c, m, m.getAppWidgetIds(ComponentName(c, CharacterWidget::class.java)))
            c.sendBroadcast(Intent(ACTION_CHANGED).setPackage(c.packageName))
            return
        }
        super.onReceive(c, intent)
    }

    private fun pi(c: Context) = PendingIntent.getBroadcast(
        c, 11, Intent(c, CharacterWidget::class.java).setAction(ACTION_NEXT),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )

    override fun build(c: Context, id: Int): RemoteViews {
        val px = WidgetCore.px(c, id, 110, 110)
        val rv = RemoteViews(c.packageName, R.layout.widget_art)
        val p = WidgetCore.prefs(c)
        val gender = p.getString(K_GENDER, "male") ?: "male"
        val folder = if (gender == "female") "girl" else "boy"
        val idx = p.getInt(K_FACE, 0).coerceIn(0, FACES.size - 1)
        val face = FACES[idx]
        // The full-body batch ships each of the eight common faces on the
        // welcome pose, so the widget uses that and falls back to the plain
        // expression, then to the older head-only file, if a name is missing.
        val mood = face.removePrefix("face-${idx + 1}-")
        val candidates = listOf(
            "flutter_assets/assets/images/char/$folder/extra/welcome-${idx + 1}-$mood.png",
            "flutter_assets/assets/images/char/$folder/expressions/$face.png",
            "flutter_assets/assets/images/char/$folder/$face.png",
        )
        val asset = candidates.firstOrNull {
            try { c.assets.open(it).close(); true } catch (e: Throwable) { false }
        } ?: candidates.last()
        rv.setOnClickPendingIntent(R.id.art, pi(c))
        rv.setOnClickPendingIntent(R.id.root, WidgetCore.openApp(c))
        rv.setImageViewBitmap(
            R.id.art,
            safeArt(c, px[0], px[1], R.drawable.nw_bg_tasbih, false) {
                WidgetArt.character(c, px[0], px[1], asset)
            },
        )
        return rv
    }
}
