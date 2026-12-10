package com.noor.noor.widget

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Shader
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

        /**
         * Type and spacing follow the cell's SHORT side, so a card is never
         * stretched to fill a wide cell and never crowded in a small one. The
         * reference is 110dp, the short side of the 4x2 phone cell where the
         * card already read right, so that cell is unchanged.
         */
        // The card's own short side sets the type, with no ceiling worth the
        // name: a tablet cell is three times the reference, and the old 1.85 cap
        // left its type a third of the size the cell could carry. A widget has
        // no scrolling, so the type must grow with the cell rather than stay
        // legible-at-small and lost-at-large.
        val scale = ((minOf(w, h) / density) / 110f).coerceIn(0.70f, 3.40f)

        fun dp(v: Float) = v * scale * density
        fun sp(v: Float) = v * scale * density   // a drawn card is a picture: the user font scale must not overflow it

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
            // The photo COVERS the cell and is centre-cropped. Stretching it to
            // the bitmap squashed it into a band on a wide cell, which is what a
            // tablet cell showed.
            val d = c.getDrawable(plate)
            if (d != null) {
                val iw = d.intrinsicWidth.coerceAtLeast(1)
                val ih = d.intrinsicHeight.coerceAtLeast(1)
                val s = maxOf(w.toFloat() / iw, h.toFloat() / ih)
                val dw = Math.round(iw * s).toInt()
                val dh = Math.round(ih * s).toInt()
                val l = (w - dw) / 2
                val t = (h - dh) / 2
                d.setBounds(l, t, l + dw, t + dh)
                cv.save()
                cv.clipRect(0, 0, w, h)
                d.draw(cv)
                cv.restore()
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

        /**
         * The scrim behind the type: a deepening of the photo, never a surface
         * over it. It has no boundary anywhere, so the picture still reads as
         * the card and the card never looks like it has a panel on it.
         */
        fun scrim(l: Float, t: Float, r: Float, b: Float, pale: Boolean) {
            // No boundary anywhere. The alpha is the product of two one
            // dimensional cosine windows, one across the card and one down it.
            // Each is exactly zero on the card's own edge and climbs to full
            // over a fraction of the card's own width and height, so the
            // falloff scales with the cell instead of sitting at a fixed
            // inset. Nothing the eye can find: no rectangle, no tone step, at
            // any size. The type zone only sets the peak.
            val cw = cv.width.toFloat()
            val ch = cv.height.toFloat()
            val base = if (pale) 0x120E0A else 0xFBF6EA
            val peak = if (pale) 0xA8 else 0xB4
            val n = 25
            fun ramp(scale: Float, withPeak: Boolean): Pair<IntArray, FloatArray> {
                val cols = IntArray(n)
                val pos = FloatArray(n)
                for (i in 0 until n) {
                    val d = i.toFloat() / (n - 1)
                    val w = 0.5 - 0.5 * Math.cos(Math.PI * d)
                    val a = (if (withPeak) peak * w else 255f * w).toInt().coerceIn(0, 255)
                    cols[i] = (a shl 24) or (if (withPeak) base else 0)
                    pos[i] = d * scale + (1f - scale) * 0.5f
                }
                return cols to pos
            }
            val p = Paint(Paint.ANTI_ALIAS_FLAG)
            val layer = cv.saveLayer(0f, 0f, cw, ch, null)
            // Down the card: full in the middle, zero on the top and bottom edge.
            val fx = 0.60f  // 30% of the height fades on each side
            val (vc, vp) = ramp(fx, true)
            p.shader = LinearGradient(0f, 0f, 0f, ch, vc, vp, Shader.TileMode.CLAMP)
            cv.drawRect(0f, 0f, cw, ch, p)
            // Across the card, multiplied in: zero on the left and right edge.
            val fy = 0.36f  // 18% of the width fades on each side
            val (hc, hp) = ramp(fy, false)
            p.shader = LinearGradient(0f, 0f, cw, 0f, hc, hp, Shader.TileMode.CLAMP)
            p.xfermode = PorterDuffXfermode(PorterDuff.Mode.DST_IN)
            cv.drawRect(0f, 0f, cw, ch, p)
            p.xfermode = null
            p.shader = null
            cv.restoreToCount(layer)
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
        // The table takes the card's real width: a cap made a wide short card
        // hold a narrow table hugging the middle with its leaders gone.
        val padX = k.dp(13f)
        val inner = w - 2 * padX
        val left = padX
        val right = left + inner
        var y = k.dp(13f)

        val cap = k.paint(k.plexB, 8f, INK)
        val hij = k.paint(k.plexR, 7f, MUTED, Paint.Align.LEFT)
        val head = maxOf(cap.fontMetrics.let { it.descent - it.ascent },
            hij.fontMetrics.let { it.descent - it.ascent })
        k.text("مَوَاقِيتُ الصَّلَاة", right, k.baseline(cap, y), cap)
        k.text(hijri, left, k.baseline(hij, y), hij)
        y += head + k.dp(2f)
        k.line(left, y, right, INK, k.dp(1.5f))
        y += k.dp(2.5f)

        // A wide short card holds the five prayers as two columns of three and
        // two. One column on a card that wide is five rows stranded at the two
        // edges with the width unused.
        val twoCol = (w.toFloat() / h.toFloat()) >= 2.0f &&
            (inner / k.density / k.scale) >= 190f
        val nRows = if (twoCol) 3 else 5
        // 6dp of air under the last row: at the smallest card it sat on the
        // bottom edge
        val rowH = (h - y - k.dp(6f)) / nRows

        // the type is sized from the row it has to sit in, so a wide short card
        // carries its width instead of keeping the phone's type in a big card
        val rh = rowH / k.density / k.scale
        val nameSp = (rh * 0.42f).coerceIn(9f, 17f)
        val timeSp = (rh * 0.52f).coerceIn(10f, 19f)
        val perSp = (rh * 0.34f).coerceIn(7f, 12f)
        val name = k.paint(k.plexB, nameSp, MUTED)
        val time = k.paint(k.plexB, timeSp, BODY)
        val per = k.paint(k.plexR, perSp, SOFT, Paint.Align.LEFT)

        fun row(colL: Float, colR: Float, cy: Float, i: Int) {
            val pName = if (i == next) k.paint(k.plexB, nameSp, INK) else name
            k.text(names[i], colR, cy + pName.textSize * 0.36f, pName)
            k.text(ampm[i], colL, cy + per.textSize * 0.36f, per)
            val tw = time.measureText(times[i])
            val tx = colL + k.dp(4f) + per.measureText(ampm[i]) + tw
            k.text(times[i], tx, cy + time.textSize * 0.36f, time)
            if (marks[i]) {
                val p = Paint().apply { color = INK; isAntiAlias = true }
                k.cv.drawCircle(colR + k.dp(2f), cy, k.dp(1.6f), p)
            }
            // dotted leader between the name and the time
            val lp = Paint().apply {
                color = if (i == next) MUTED else SOFT
                strokeWidth = k.dp(1f)
                isAntiAlias = true
            }
            val lx0 = tx + k.dp(7f)
            val lx1 = colR - pName.measureText(names[i]) - k.dp(10f)
            if (lx1 > lx0) {
                var x = lx0
                while (x < lx1) {
                    k.cv.drawPoint(x, cy, lp)
                    x += k.dp(3f)
                }
            }
        }

        if (twoCol) {
            val gap = k.dp(18f)
            val colW = (inner - gap) / 2f
            for (col in 0..1) {
                val colR = right - col * (colW + gap)
                val colL = colR - colW
                val from = if (col == 0) 0 else 3
                val to = if (col == 0) 3 else 5
                for (i in from until to) {
                    row(colL, colR, y + rowH * (i - from) + rowH / 2f, i)
                }
            }
            k.vline(left + inner / 2f, y + k.dp(2f), y + rowH * nRows - k.dp(2f), SOFT)
        } else {
            for (i in 0..4) row(left, right, y + rowH * (i + 0.5f), i)
        }
        return k.bmp
    }

    // ----------------------------------------------------------------- next

    /**
     * The next-prayer card, laid out for the cell it is given.
     *
     * Four size classes, read off the cell's own aspect ratio: compact (square,
     * 2x2 and 4x4), normal (about 2:1, the phone 4x2), wide (over 2.4:1, a
     * tablet landscape) and tall (under 0.8:1, 2x4). Type and spacing come from
     * the short side through Card.scale, so a wide cell cannot stretch them.
     *
     * On every class but the phone's, the type sits on a soft scrim: the photo
     * is centre-cropped, so which part of the scene lands behind the type
     * changes with the cell and the ink cannot rely on it. The scrim deepens
     * the type zone and fades into the photo; it never covers the card, because
     * the photo is the card.
     */
    fun next(c: Context, w: Int, h: Int, name: String, hours: Int, minutes: Int, seconds: Int,
             at: String, pale: Boolean, plate: Int): Bitmap {
        val k = Card(c, w, h, plate)
        val ink = if (pale) INK else CREAM
        val muted = if (pale) MUTED else CREAM_MUTED
        val ruleC = if (pale) 0x4D1E1710 else 0x4DFBF6EA.toInt()
        val hairC = if (pale) 0x291E1710 else 0x29FBF6EA

        val ratio = w.toFloat() / h.toFloat()
        val wide = ratio >= 2.4f
        val tall = ratio <= 0.80f
        val compact = !wide && !tall && ratio <= 1.35f

        val lab = k.paint(k.plexB, 8f, muted)
        val nm = k.paint(k.aref, if (tall || wide) 27f else 24f, ink)
        val numSp = if (tall) 24f else 21f
        val numC = k.paint(k.plexB, numSp, ink, Paint.Align.CENTER)
        val capC = k.paint(k.plexR, 7f, muted, Paint.Align.CENTER)
        val foot = k.paint(k.plexB, 8.5f, muted)
        val footC = k.paint(k.plexB, 8.5f, muted, Paint.Align.CENTER)
        fun hOf(p: Paint) = p.fontMetrics.descent - p.fontMetrics.ascent

        val vals = intArrayOf(hours, minutes, seconds)
        val labels = arrayOf("ساعة", "دقيقة", "ثانية")

        if (wide) {
            // One group: the scrim sits behind every line of type, the name and
            // its label included, so the card reads as one block instead of a
            // protected half and a bare half. The name is centred on the
            // countdown row rather than floating above it, and the gap between
            // the columns is a fixed 26dp, not a leftover hole.
            val padX = k.dp(22f)
            val colW = w * 0.30f
            val gap = k.dp(26f)
            val grpW = w - 2 * padX - colW - gap
            val cellW = grpW / 3f
            val rowH = hOf(numC) + k.dp(2f) + hOf(capC)
            val ruleGap = k.dp(8f)
            val grpH = rowH + 1f + ruleGap + hOf(foot)
            val top = (h - grpH) / 2f
            val textH = hOf(lab) + k.dp(8f) + hOf(nm)
            val textTop = top + rowH / 2f - textH / 2f
            k.scrim(padX, minOf(top, textTop), w - padX,
                maxOf(top + grpH, textTop + textH), pale)
            for (i in 0..2) {
                val cx = padX + cellW * i + cellW / 2f
                k.text(two(vals[i]), cx, top - numC.fontMetrics.ascent, numC)
                k.text(labels[i], cx, top + hOf(numC) + k.dp(2f) - capC.fontMetrics.ascent, capC)
                if (i > 0) k.vline(padX + cellW * i, top, top + rowH, hairC)
            }
            k.line(padX, top + rowH, padX + grpW, ruleC)
            k.text(at, padX + grpW / 2f, top + rowH + 1f + ruleGap - footC.fontMetrics.ascent, footC)
            k.text("الصلاة القادمة", w - padX, textTop - lab.fontMetrics.ascent, lab)
            k.text(name, w - padX, textTop + hOf(lab) + k.dp(8f) - nm.fontMetrics.ascent, nm)
            return k.bmp
        }

        // stacked: compact, normal and tall share one column, sized by the class
        val padX = k.dp(15f)
        val left = padX
        val right = w - padX
        val inner = right - left
        // The stack fills the card. Every ink height is measured, so nothing can
        // collide; the slack between the card's height and the stack goes into
        // the gaps, which is what makes a big cell read as a big card instead of
        // a small block floating in the middle of one.
        val cellH = minOf(k.dp(if (tall) 38f else if (compact) 30f else 33f).toFloat(), h * 0.26f)
        val topGap = k.dp(if (tall) 10f else 8f)
        val cellIn = hOf(numC) + k.dp(2f) + hOf(capC)
        val inkH = hOf(lab) + hOf(nm) + 1f + cellH + 1f + hOf(foot)
        val padV = k.dp(9f)
        val gapBase = topGap + k.dp(4f) + k.dp(6f)
        val room = h - 2f * padV - inkH
        // a gap may open up, but never into a dead band that separates the
        // count from the name it belongs to
        val grow = (if (gapBase > 0f && room > gapBase) room / gapBase else 1f)
            .coerceAtMost(if (tall) 2.2f else 3.2f)
        val g1 = topGap * grow
        val g2 = k.dp(4f) * grow
        val g3 = k.dp(6f) * grow
        val blockH = inkH + g1 + g2 + g3
        val top = (h - blockH) / 2f
        if (compact || tall) {
            // not the phone card: the crop can land anywhere, so the type gets
            // its own scrim instead of trusting the photo
            k.scrim(left, top, right, top + blockH, pale)
        }
        var y = top
        k.text("الصلاة القادمة", right, y - lab.fontMetrics.ascent, lab)
        y += hOf(lab) + topGap
        k.text(name, right, y - nm.fontMetrics.ascent, nm)
        y += hOf(nm) + g2
        k.line(left, y, right, ruleC)
        y += 1f
        val cellW = inner / 3f
        for (i in 0..2) {
            val cx = left + cellW * i + cellW / 2f
            val cellTop = y + (cellH - cellIn) / 2f
            k.text(two(vals[i]), cx, cellTop - numC.fontMetrics.ascent, numC)
            k.text(labels[i], cx, cellTop + hOf(numC) + k.dp(2f) - capC.fontMetrics.ascent, capC)
            if (i > 0) k.vline(left + cellW * i, y + k.dp(3f), y + cellH - k.dp(3f), hairC)
        }
        y += cellH
        k.line(left, y, right, ruleC)
        y += 1f + g3
        val fx = (left + right) / 2f
        val fw = foot.measureText(at)
        val lEnd = fx - fw / 2f - k.dp(6f)
        val rStart = fx + fw / 2f + k.dp(6f)
        if (lEnd > left) k.line(left, y + hOf(foot) / 2f, lEnd, hairC)
        if (rStart < right) k.line(rStart, y + hOf(foot) / 2f, right, hairC)
        k.text(at, fx, y - footC.fontMetrics.ascent, footC)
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
        val cityPaint = k.paint(k.plexB, 8.5f, MUTED)
        val foot = footPaint.fontMetrics.let { it.descent - it.ascent }
        // the date and the city are drawn from opposite edges, so on a card
        // that cannot hold both they printed over each other; when that
        // happens the city takes its own line
        val stackFoot = footPaint.measureText(hijri) + cityPaint.measureText(city) +
            k.dp(24f) > (right - left)
        val footH = if (stackFoot) foot * 2f + k.dp(2f) else foot
        val blockTop = y
        val blockBottom = h - k.dp(19f) - footH
        val inner = (right - left).toInt().coerceAtLeast(40)
        // The verse takes the largest size that fits the block in two lines.
        // A fixed size cannot: the same card is drawn for every font scale and
        // every cell, and a verse that overflows gets clipped by the host.
        // The verse is sized to the card: grow until it fills the width it is
        // given, and keep the largest size that still fits in two lines inside
        // the block. A fixed size left a wide card holding a small verse.
        var sizeSp = 9f
        var layout = verseLayout(k, verse, sizeSp, inner)
        while (sizeSp < 40f) {
            val bigger = verseLayout(k, verse, sizeSp + 1f, inner)
            if (bigger.lineCount > 2 || bigger.height > (blockBottom - blockTop)) break
            sizeSp += 1f
            layout = bigger
        }
        k.cv.save()
        k.cv.translate(left, blockTop + ((blockBottom - blockTop) - layout.height) / 2f)
        layout.draw(k.cv)
        k.cv.restore()

        if (stackFoot) {
            k.text(hijri, right, h - k.dp(19f) - cityPaint.fontMetrics.descent - foot - k.dp(2f), cityPaint)
            k.text(city, right, h - k.dp(19f) - cityPaint.fontMetrics.descent, cityPaint)
        } else {
            k.text(hijri, left, h - k.dp(19f) - footPaint.fontMetrics.descent, footPaint)
            k.text(city, right, h - k.dp(19f) - cityPaint.fontMetrics.descent, cityPaint)
        }
        return k.bmp
    }

    // --------------------------------------------------------------- tasbih

    fun tasbih(c: Context, w: Int, h: Int, dhikr: String, count: String, target: String): Bitmap {
        val k = Card(c, w, h, R.drawable.nw_bg_tasbih)
        val padX = k.dp(15f)
        val left = padX
        val right = w - padX
        var y = k.dp(14f)

        // The two chevrons read as controls, not decoration: a filled disc with
        // a chevron inside, clear of the dhikr, and dropped rather than touching
        // it when the cell is narrow.
        val dh = k.paint(k.aref, 12f, CREAM, Paint.Align.CENTER)
        val cy = y + k.dp(9f)
        val discR = k.dp(6.5f)
        val dhikrW = dh.measureText(dhikr)
        if (right - left > dhikrW + 4f * discR + k.dp(30f)) {
            val disc = Paint().apply { color = 0x24FFFFFF; isAntiAlias = true }
            val ring = Paint().apply {
                color = 0x96FBF6EA.toInt(); style = Paint.Style.STROKE
                strokeWidth = k.dp(1f); isAntiAlias = true
            }
            val glyph = Paint().apply {
                color = CREAM; style = Paint.Style.STROKE
                strokeWidth = k.dp(1.2f); isAntiAlias = true
                strokeCap = Paint.Cap.ROUND
            }
            val gx = discR * 0.34f
            val gy = discR * 0.42f
            // right disc points left, the direction the strip advances in RTL
            val rcx = right - discR
            k.cv.drawCircle(rcx, cy, discR, disc)
            k.cv.drawCircle(rcx, cy, discR, ring)
            k.cv.drawLine(rcx + gx, cy - gy, rcx - gx, cy, glyph)
            k.cv.drawLine(rcx - gx, cy, rcx + gx, cy + gy, glyph)
            val lcx = left + discR
            k.cv.drawCircle(lcx, cy, discR, disc)
            k.cv.drawCircle(lcx, cy, discR, ring)
            k.cv.drawLine(lcx - gx, cy - gy, lcx + gx, cy, glyph)
            k.cv.drawLine(lcx + gx, cy, lcx - gx, cy + gy, glyph)
        }

        k.text(dhikr, (left + right) / 2f, cy + dh.textSize * 0.34f, dh)
        y += maxOf(k.dp(19f), dh.fontMetrics.let { it.descent - it.ascent }) + k.dp(4f)

        val btn = k.dp(24f)
        val boxTop = y + k.dp(2f)
        val boxBottom = h - k.dp(16f) - btn - k.dp(4f)
        // a hairline that follows the card: a dark rule on a dark plate was
        // invisible, which is how the count came to look like it had no box
        k.box(left, boxTop, right, boxBottom, stroke = 0x59FBF6EA, radius = 0f)

        // the count is sized to the box it sits in instead of spilling out of it
        var countSp = 24f
        var countPaint = k.paint(k.plexB, countSp, CREAM, Paint.Align.CENTER)
        val boxH = boxBottom - boxTop
        while (countSp > 9f &&
            countPaint.fontMetrics.let { it.descent - it.ascent } > boxH - k.dp(6f)) {
            countSp -= 1f
            countPaint = k.paint(k.plexB, countSp, CREAM, Paint.Align.CENTER)
        }
        val countBaseline = (boxTop + boxBottom) / 2f + countPaint.textSize * 0.36f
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
