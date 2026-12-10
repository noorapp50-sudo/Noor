package com.noor.noor.widget

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Typeface
import android.os.Build
import android.text.Layout
import android.text.StaticLayout
import android.text.TextPaint
import com.noor.noor.R

/**
 * Draws a widget's whole face into a bitmap.
 *
 * RemoteViews gives a launcher no way to load a typeface: the layout attribute
 * is ignored by some launchers and a TypefaceSpan is dropped by others, so the
 * cards came out in the system Arabic face on the phone no matter what the app
 * asked for. Drawing the card here and handing the launcher a picture takes the
 * launcher out of the decision: what is drawn with these fonts is what shows.
 */
object WidgetArt {

    // Paper-and-ink palette, the same values the layouts use.
    private const val INK = 0xFF1E1710.toInt()
    private const val BODY = 0xFF3A2E22.toInt()
    private const val MUTED = 0xFF8B7961.toInt()
    private const val SOFT = 0xFF9C8A70.toInt()
    private const val CREAM = 0xFFFBF6EA.toInt()
    private const val CREAM_BODY = 0xFFF0E6D2.toInt()
    private const val CREAM_MUTED = 0xFFE4D5BC.toInt()
    private const val PLATE = 0xFFFBF6EA.toInt()

    private fun typeface(c: Context, id: Int): Typeface =
        try {
            if (Build.VERSION.SDK_INT >= 26) c.resources.getFont(id) else Typeface.DEFAULT
        } catch (_: Exception) {
            Typeface.DEFAULT
        }

    /** One card being drawn: a canvas, its pixel size, and the paints it needs. */
    private class Card(val c: Context, val w: Int, val h: Int, plate: Int) {
        val bmp: Bitmap = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val cv = Canvas(bmp)
        val density = c.resources.displayMetrics.density
        val plexB = typeface(c, R.font.plex_bold)
        val plexR = typeface(c, R.font.plex_regular)
        val aref = typeface(c, R.font.aref_ruqaa_bold)

        fun dp(v: Float) = v * density
        fun sp(v: Float) = v * density   // a drawn card is a picture: the user font scale must not overflow it

        fun paint(tf: Typeface, sizeSp: Float, colour: Int, align: Paint.Align = Paint.Align.RIGHT) =
            TextPaint().apply {
                typeface = tf
                textSize = sp(sizeSp)
                color = colour
                textAlign = align
                isAntiAlias = true
                isSubpixelText = true
            }

        init {
            // the plate is already cut to the card's shape, so it fills the bitmap
            val d = c.getDrawable(plate)
            if (d != null) {
                d.setBounds(0, 0, w, h)
                d.draw(cv)
            }
        }

        /** Baseline for text of this paint sitting with its top at [top]. */
        fun baseline(p: Paint, top: Float) = top - p.fontMetrics.ascent

        fun text(s: CharSequence, x: Float, baseline: Float, p: Paint) =
            cv.drawText(s.toString(), x, baseline, p)

        fun line(x0: Float, y: Float, x1: Float, colour: Int, width: Float = dp(1f)) {
            val p = Paint().apply { color = colour; strokeWidth = width; isAntiAlias = true }
            cv.drawLine(x0, y, x1, y, p)
        }

        fun vline(x: Float, y0: Float, y1: Float, colour: Int, width: Float = dp(1f)) {
            val p = Paint().apply { color = colour; strokeWidth = width; isAntiAlias = true }
            cv.drawLine(x, y0, x, y1, p)
        }

        fun box(l: Float, t: Float, r: Float, b: Float, fill: Int? = null, stroke: Int? = null, radius: Float = 0f) {
            val p = Paint().apply { isAntiAlias = true; style = Paint.Style.FILL }
            if (fill != null) {
                p.color = fill
                cv.drawRoundRect(RectF(l, t, r, b), radius, radius, p)
            }
            if (stroke != null) {
                p.style = Paint.Style.STROKE
                p.strokeWidth = dp(1f)
                p.color = stroke
                cv.drawRoundRect(RectF(l, t, r, b), radius, radius, p)
            }
        }
    }

    /**
     * Keep a drawn card inside the size RemoteViews can carry.
     *
     * A widget update travels as a binder transaction, and a bitmap past that
     * cap does not fail gracefully: the host drops the whole update and shows
     * its own "problem loading widget" box. The card is drawn at the device's
     * density, so this only bites on a very large cell.
     */
    fun fit(b: Bitmap): Bitmap {
        val bytes = b.width.toLong() * b.height.toLong() * 4L
        val cap = 850_000L
        if (bytes <= cap) return b
        val s = Math.sqrt(cap.toDouble() / bytes).toFloat()
        val w = (b.width * s).toInt().coerceAtLeast(1)
        val h = (b.height * s).toInt().coerceAtLeast(1)
        val out = Bitmap.createScaledBitmap(b, w, h, true)
        if (out !== b) b.recycle()
        return out
    }

    /** A card whose drawing failed: its own photograph, and the exception on it. */
    fun failure(c: Context, w: Int, h: Int, plate: Int, message: String, pale: Boolean): Bitmap {
        val k = Card(c, w, h, plate)
        val ink = if (pale) INK else CREAM
        val p = k.paint(k.plexR, 10f, ink, Paint.Align.CENTER)
        val padX = k.dp(12f)
        val layout = StaticLayout.Builder.obtain(message, 0, message.length, p, (w - padX * 2).toInt())
            .setAlignment(Layout.Alignment.ALIGN_CENTER)
            .setLineSpacing(0f, 1.1f)
            .setIncludePad(false)
            .build()
        val boxH = layout.height + k.dp(14f)
        val top = ((h - boxH) / 2f).coerceAtLeast(k.dp(4f))
        k.box(k.dp(6f), top, w - k.dp(6f), top + boxH,
            fill = if (pale) 0xF2FBF6EA.toInt() else 0xF21E1710.toInt(), radius = k.dp(5f))
        k.cv.save()
        k.cv.translate(padX, top + k.dp(7f))
        layout.draw(k.cv)
        k.cv.restore()
        return k.bmp
    }

    /** One verse laid out for the card's inner width, paint left-aligned so the
     *  layout alone decides where the line sits. */
    private fun verseLayout(k: Card, verse: String, sizeSp: Float, inner: Int): StaticLayout {
        val vp = k.paint(k.aref, sizeSp, INK, Paint.Align.LEFT)
        return StaticLayout.Builder.obtain(verse, 0, verse.length, vp, inner)
            .setAlignment(Layout.Alignment.ALIGN_CENTER)
            .setLineSpacing(0f, 1.15f)
            .setIncludePad(false)
            .build()
    }

    /** Arabic-Indic digits, the way the app writes numbers. */
    private fun ar(n: Int): String = n.toString().map { if (it in '0'..'9') ('\u0660' + (it - '0')) else it }
        .joinToString("")

    private fun two(n: Int) = ar(n).let { if (n < 10) "\u0660$it" else it }

    // ---------------------------------------------------------------- times

    fun times(c: Context, w: Int, h: Int, names: Array<String>, times: Array<String>,
              ampm: Array<String>, next: Int, hijri: String, marks: BooleanArray): Bitmap {
        val k = Card(c, w, h, R.drawable.nw_bg_times)
        val padX = k.dp(13f)
        val left = padX
        val right = w - padX
        var y = k.dp(13f)

        val cap = k.paint(k.plexB, 8f, INK)
        val hij = k.paint(k.plexR, 7f, MUTED, Paint.Align.LEFT)
        val head = maxOf(cap.fontMetrics.let { it.descent - it.ascent }, hij.fontMetrics.let { it.descent - it.ascent })
        k.text("مَوَاقِيتُ الصَّلَاة", right, k.baseline(cap, y), cap)
        k.text(hijri, left, k.baseline(hij, y), hij)
        y += head + k.dp(2f)
        k.line(left, y, right, INK, k.dp(1.5f))
        y += k.dp(1.5f) + k.dp(1f)

        val rowH = (h - k.dp(16f) - y) / 5f
        val name = k.paint(k.plexB, 10f, MUTED)
        val time = k.paint(k.plexB, 10.5f, BODY)
        val per = k.paint(k.plexR, 7f, SOFT, Paint.Align.LEFT)
        for (i in 0..4) {
            val cy = y + rowH * (i + 0.5f)
            val pName = if (i == next) k.paint(k.plexB, 10f, INK) else name
            k.text(names[i], right, cy + (pName.textSize * 0.36f), pName)
            k.text(ampm[i], left, cy + (per.textSize * 0.36f), per)
            val tw = time.measureText(times[i])
            val tx = left + k.dp(14f) + tw
            k.text(times[i], tx, cy + (time.textSize * 0.36f), time)
            if (marks[i]) {
                val p = Paint().apply { color = INK; isAntiAlias = true }
                k.cv.drawCircle(right + k.dp(2f), cy, k.dp(1.6f), p)
            }
            // dotted leader between the name and the time
            val lp = Paint().apply {
                color = if (i == next) MUTED else SOFT
                strokeWidth = k.dp(1f)
                isAntiAlias = true
            }
            val lx0 = tx + k.dp(8f)
            val lx1 = right - pName.measureText(names[i]) - k.dp(8f)
            if (lx1 > lx0) {
                var x = lx0
                while (x < lx1) {
                    k.cv.drawPoint(x, cy, lp)
                    x += k.dp(3f)
                }
            }
        }
        return k.bmp
    }

    // ----------------------------------------------------------------- next

    fun next(c: Context, w: Int, h: Int, name: String, hours: Int, minutes: Int, seconds: Int,
             at: String, pale: Boolean, plate: Int): Bitmap {
        val k = Card(c, w, h, plate)
        val padX = k.dp(15f)
        val left = padX
        val right = w - padX
        val ink = if (pale) INK else CREAM
        val body = if (pale) BODY else CREAM_BODY
        val muted = if (pale) MUTED else CREAM_MUTED
        var y = k.dp(12f)

        val lab = k.paint(k.plexB, 8f, muted)
        k.text("الصلاة القادمة", right, k.baseline(lab, y), lab)
        y += (lab.fontMetrics.descent - lab.fontMetrics.ascent) + k.dp(6f)

        val nm = k.paint(k.aref, 24f, ink)
        k.text(name, right, k.baseline(nm, y), nm)
        y += (nm.fontMetrics.descent - nm.fontMetrics.ascent) + k.dp(3f)

        k.line(left, y, right, if (pale) 0x4D1E1710 else 0x4DFBF6EA.toInt(), k.dp(1f))
        y += k.dp(4f)

        // three cells: seconds, minutes, hours, right to left
        val cellW = (right - left) / 3f
        val num = k.paint(k.plexB, 21f, ink)
        val cap = k.paint(k.plexR, 7f, muted)
        val vals = intArrayOf(seconds, minutes, hours)
        val labels = arrayOf("ثانية", "دقيقة", "ساعة")
        for (i in 0..2) {
            val cx = right - cellW * i - cellW / 2f
            val numText = two(vals[i])
            k.text(numText, cx + num.measureText(numText) / 2f, k.baseline(num, y), num)
            val ly = y + (num.fontMetrics.descent - num.fontMetrics.ascent) + k.dp(1f)
            k.text(labels[i], cx + cap.measureText(labels[i]) / 2f, k.baseline(cap, ly), cap)
            if (i < 2) {
                val dx = right - cellW * (i + 1)
                k.vline(dx, y, y + k.dp(30f), if (pale) 0x291E1710 else 0x29FBF6EA, k.dp(1f))
            }
        }
        val foot = k.paint(k.plexB, 8.5f, muted)
        k.text(at, right, h - k.dp(12f) - foot.fontMetrics.descent, foot)
        return k.bmp
    }

    // ----------------------------------------------------------------- ayah

    fun ayah(c: Context, w: Int, h: Int, verse: String, ref: String, hijri: String, city: String): Bitmap {
        val k = Card(c, w, h, R.drawable.nw_bg_ayah)
        // the host clips the card to a rounded rectangle, so nothing may sit in
        // the corners: the date and the label were being cut by that curve
        val padX = k.dp(26f)
        val left = padX
        val right = w - padX
        var y = k.dp(19f)

        val cap = k.paint(k.plexB, 8.5f, MUTED)
        val rf = k.paint(k.plexB, 8.5f, 0xFF5C4A36.toInt(), Paint.Align.LEFT)
        val head = maxOf(cap.fontMetrics.let { it.descent - it.ascent }, rf.fontMetrics.let { it.descent - it.ascent })
        k.text("آيَةُ اليَوم", right, k.baseline(cap, y), cap)
        // ref arrives as "<surah>  <ayah>". Drawn as one right-to-left run the
        // gap between the two collapses and the number ends up on the last
        // letter of the name, so the number and the name are measured and
        // placed separately with a real gap between them.
        val refParts = ref.trim().split(" ").filter { it.isNotEmpty() }
        val refNum = if (refParts.size > 1) refParts.last() else ""
        val refName = if (refParts.size > 1) refParts.dropLast(1).joinToString(" ") else ref
        if (refNum.isNotEmpty()) {
            k.text(refNum, left, k.baseline(rf, y), rf)
            val numW = rf.measureText(refNum)
            if (refName.isNotEmpty()) {
                k.text(refName, left + numW + k.dp(6f), k.baseline(rf, y), rf)
            }
        } else {
            k.text(refName, left, k.baseline(rf, y), rf)
        }
        y += head

        // LEFT, not the default: paint() defaults to RIGHT, and a right-aligned
        // paint draws its text ENDING at the x it is given. The date sat at
        // x = left that way, so it was drawn entirely off the left edge.
        val footPaint = k.paint(k.plexB, 8.5f, MUTED, Paint.Align.LEFT)
        val foot = footPaint.fontMetrics.let { it.descent - it.ascent }
        val blockTop = y
        val blockBottom = h - k.dp(19f) - foot
        val inner = (right - left).toInt().coerceAtLeast(40)
        // The verse takes the largest size that fits the block in two lines.
        // A fixed size cannot: the same card is drawn for every font scale and
        // every cell, and a verse that overflows gets clipped by the host.
        var sizeSp = 18f
        var layout = verseLayout(k, verse, sizeSp, inner)
        while (sizeSp > 9f && (layout.lineCount > 2 || layout.height > (blockBottom - blockTop))) {
            sizeSp -= 1f
            layout = verseLayout(k, verse, sizeSp, inner)
        }
        k.cv.save()
        k.cv.translate(left, blockTop + ((blockBottom - blockTop) - layout.height) / 2f)
        layout.draw(k.cv)
        k.cv.restore()

        k.text(hijri, left, h - k.dp(19f) - footPaint.fontMetrics.descent, footPaint)
        val cityPaint = k.paint(k.plexB, 8.5f, MUTED)
        k.text(city, right, h - k.dp(19f) - cityPaint.fontMetrics.descent, cityPaint)
        return k.bmp
    }

    // --------------------------------------------------------------- tasbih

    fun tasbih(c: Context, w: Int, h: Int, dhikr: String, count: String, target: String): Bitmap {
        val k = Card(c, w, h, R.drawable.nw_bg_tasbih)
        val padX = k.dp(15f)
        val left = padX
        val right = w - padX
        var y = k.dp(14f)

        // the two chevrons, as they sit in the layout
        val chev = Paint().apply {
            color = CREAM_MUTED; style = Paint.Style.STROKE
            strokeWidth = k.dp(1.4f); isAntiAlias = true
        }
        val cy = y + k.dp(9f)
        val r = k.dp(4.5f)
        k.cv.drawLine(right - k.dp(9f) - r, cy - r, right - k.dp(9f), cy, chev)
        k.cv.drawLine(right - k.dp(9f), cy, right - k.dp(9f) - r, cy + r, chev)
        k.cv.drawLine(left + k.dp(9f) + r, cy - r, left + k.dp(9f), cy, chev)
        k.cv.drawLine(left + k.dp(9f), cy, left + k.dp(9f) + r, cy + r, chev)

        val dh = k.paint(k.aref, 12f, CREAM, Paint.Align.CENTER)
        k.text(dhikr, (left + right) / 2f, cy + dh.textSize * 0.34f, dh)
        y += maxOf(k.dp(19f), dh.fontMetrics.let { it.descent - it.ascent }) + k.dp(4f)

        val btn = k.dp(24f)
        val boxBottom = h - k.dp(16f) - btn - k.dp(4f)
        k.box(left, y + k.dp(2f), right, boxBottom, stroke = 0x6B1E1710, radius = 0f)

        val countPaint = k.paint(k.plexB, 24f, CREAM, Paint.Align.CENTER)
        val countBaseline = (y + boxBottom) / 2f + countPaint.textSize * 0.36f
        k.text(count, (left + right) / 2f, countBaseline, countPaint)

        // the target label sits on its own cream plate at the top of the frame
        val tp = k.paint(k.plexB, 8f, MUTED, Paint.Align.CENTER)
        val tw = tp.measureText(target) + k.dp(14f)
        val th = (tp.fontMetrics.descent - tp.fontMetrics.ascent) + k.dp(2f)
        val plateLeft = (left + right) / 2f - tw / 2f
        k.box(plateLeft, y + k.dp(2f), plateLeft + tw, y + k.dp(2f) + th, fill = PLATE)
        k.text(target, (left + right) / 2f, k.baseline(tp, y + k.dp(2f) + k.dp(1f)), tp)

        // the button plate and its label
        val by = h - k.dp(16f) - btn
        k.box(left, by, right, by + btn, fill = 0x33FFFFFF, stroke = 0x55FBF6EA, radius = k.dp(6f))
        val bp = k.paint(k.plexB, 12f, CREAM, Paint.Align.CENTER)
        k.text("سبّح", (left + right) / 2f, by + btn / 2f + bp.textSize * 0.36f, bp)
        return k.bmp
    }

    /** A blank card, for the "open the app to set your location" state. */
    fun placeholder(c: Context, w: Int, h: Int, plate: Int, message: String, pale: Boolean): Bitmap {
        val k = Card(c, w, h, plate)
        val p = k.paint(k.plexB, 11f, if (pale) INK else CREAM, Paint.Align.CENTER)
        k.text(message, w / 2f, h / 2f + p.textSize * 0.36f, p)
        return k.bmp
    }
}
