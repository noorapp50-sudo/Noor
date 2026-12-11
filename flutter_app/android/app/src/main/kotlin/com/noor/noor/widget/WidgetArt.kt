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
        // The title and the date are drawn from opposite edges. On a narrow
        // card the two printed over each other, so the date takes its own line
        // when they cannot share one.
        val title = "مَوَاقِيتُ الصَّلَاة"
        k.text(title, right, k.baseline(cap, y), cap)
        if (cap.measureText(title) + hij.measureText(hijri) + k.dp(10f) <= inner) {
            k.text(hijri, left, k.baseline(hij, y), hij)
        } else {
            y += head
            k.text(hijri, left, k.baseline(hij, y), hij)
        }
        // The rule has to clear the date's descenders: at 2dp the tails of
        // جمادى crossed it, and on a small card they were cut by it.
        y += head + k.dp(7f)
        k.line(left, y, right, INK, k.dp(1.5f))
        y += k.dp(3f)

        // A wide short card holds the five prayers as two columns of three and
        // two. One column on a card that wide is five rows stranded at the two
        // edges with the width unused.
        val twoCol = (w.toFloat() / h.toFloat()) >= 2.0f &&
            (inner / k.density / k.scale) >= 190f
        val nRows = if (twoCol) 3 else 5
        // A real margin under the last row. At 6dp the tail of العشاء sat on
        // the card's bottom edge, and on a small cell it hung over it.
        val rowH = (h - k.dp(14f) - y) / nRows

        // The type is sized from the band it has to sit in, then shrunk until
        // the tallest line fits that band. A floor on the size is what pushed
        // the last prayer past the card on a small cell.
        val rh = rowH / k.density / k.scale
        var nameSp = (rh * 0.42f).coerceIn(7f, 17f)
        var timeSp = (rh * 0.52f).coerceIn(8f, 19f)
        var perSp = (rh * 0.34f).coerceIn(6f, 12f)
        fun faces() = arrayOf(
            k.paint(k.plexB, nameSp, MUTED),
            k.paint(k.plexB, timeSp, BODY),
            k.paint(k.plexR, perSp, SOFT, Paint.Align.LEFT))
        var f = faces()
        while (timeSp > 6f &&
            maxOf(f[0].fontMetrics.let { it.descent - it.ascent },
                f[1].fontMetrics.let { it.descent - it.ascent }) > rowH * 0.90f) {
            nameSp -= 0.5f; timeSp -= 0.5f; perSp -= 0.4f
            f = faces()
        }
        val name = f[0]
        val time = f[1]
        val per = f[2]

        // A line sits in the middle of its band by its own metrics, so the
        // descenders of one row cannot reach into the next.
        fun mid(p: Paint, cy: Float) = cy - (p.fontMetrics.ascent + p.fontMetrics.descent) / 2f

        fun row(colL: Float, colR: Float, cy: Float, i: Int) {
            val pName = if (i == next) k.paint(k.plexB, nameSp, INK) else name
            k.text(names[i], colR, mid(pName, cy), pName)
            k.text(ampm[i], colL, mid(per, cy), per)
            val tw = time.measureText(times[i])
            val tx = colL + k.dp(4f) + per.measureText(ampm[i]) + tw
            k.text(times[i], tx, mid(time, cy), time)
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
        // Two designed cards, picked by the space the launcher actually hands
        // over. The phone lock is 2x2 cells (110dp minimum, the size this
        // widget has carried since it was created), the tablet lock is 4x2
        // (250x110dp). A tablet cell is wide in absolute terms even when its
        // ratio sits near the phone's, so the width picks the design too, not
        // only the ratio. Anything larger than either design still has to draw
        // cleanly, because a launcher may hand over more than was asked for.
        val wDp = w / k.density
        val hDp = h / k.density
        val tablet = wDp >= 240f && hDp >= 100f
        val wide = ratio >= 2.4f || tablet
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

            // Type follows the countdown's own column on a wide card. Card's
            // scale comes from the short side, and on a 660x110 banner that
            // left the countdown a small island in a card six times its
            // height: the digits carried a fifth of the width the column had
            // room for. Grow them to the column, and stop where the stack
            // would eat the card's height.
            val padY = k.dp(10f)
            val digBase = k.paint(k.plexB, numSp, ink, Paint.Align.CENTER)
                .measureText("٣٣").coerceAtLeast(1f)
            fun wBand(f: Float): FloatArray {
                fun hh(q: Paint) = q.fontMetrics.descent - q.fontMetrics.ascent
                return floatArrayOf(
                    hh(k.paint(k.plexB, numSp * f, ink, Paint.Align.CENTER)),
                    hh(k.paint(k.plexB, 7.5f * f, ink, Paint.Align.CENTER)),
                    hh(k.paint(k.plexB, 9f * f, ink, Paint.Align.CENTER)))
            }
            fun wGrpH(f: Float): Float {
                val b = wBand(f)
                return b[0] + k.dp(2f) + b[1] + k.dp(4f) + 1f + k.dp(8f) + b[2] + k.dp(2f)
            }
            var mul = (cellW * 0.58f) / digBase
            while (mul > 1f && wGrpH(mul) > h - 2f * padY) mul -= 0.05f
            if (mul < 1f) mul = 1f

            val numW = k.paint(k.plexB, numSp * mul, ink, Paint.Align.CENTER)
            val capW = k.paint(k.plexB, 7.5f * mul, ink, Paint.Align.CENTER)
            val footW = k.paint(k.plexB, 9f * mul, ink, Paint.Align.CENTER)
            var labSp = 8f * mul
            var labW = k.paint(k.plexB, labSp, muted)
            while (labSp > 5f && labW.measureText("الصلاة القادمة") > colW * 0.98f) {
                labSp -= 0.25f
                labW = k.paint(k.plexB, labSp, muted)
            }
            var nmSp = 27f * mul
            var nmW = k.paint(k.aref, nmSp, ink)
            while (nmSp > 12f && nmW.measureText(name) > colW * 0.92f) {
                nmSp -= 0.5f
                nmW = k.paint(k.aref, nmSp, ink)
            }

            val rowH = hOf(numW) + k.dp(2f) + hOf(capW) + k.dp(4f)
            val ruleGap = k.dp(8f)
            val grpH = rowH + 1f + ruleGap + hOf(footW) + k.dp(2f)
            val top = (h - grpH) / 2f
            val textH = hOf(labW) + k.dp(8f) + hOf(nmW)
            val textTop = top + rowH / 2f - textH / 2f
            k.scrim(padX, minOf(top, textTop), w - padX,
                maxOf(top + grpH, textTop + textH), pale)
            for (i in 0..2) {
                val cx = padX + cellW * i + cellW / 2f
                k.text(two(vals[i]), cx, top - numW.fontMetrics.ascent, numW)
                k.text(labels[i], cx, top + hOf(numW) + k.dp(2f) - capW.fontMetrics.ascent, capW)
                // the divider stays beside the digits, it never runs down through the labels
                if (i > 0) k.vline(padX + cellW * i, top + k.dp(2f), top + hOf(numW) - k.dp(2f), hairC)
            }
            k.line(padX, top + rowH, padX + grpW, ruleC)
            val fcx = padX + grpW / 2f
            val fyTop = top + rowH + 1f + ruleGap
            val fwid = footW.measureText(at)
            k.box(fcx - fwid / 2f - k.dp(6f), fyTop - k.dp(2f), fcx + fwid / 2f + k.dp(6f),
                fyTop + hOf(footW) + k.dp(2f),
                fill = if (pale) 0xC8FBF6EA.toInt() else 0xB3121008.toInt(), radius = k.dp(5f))
            k.text(at, fcx, fyTop - footW.fontMetrics.ascent, footW)
            k.text("الصلاة القادمة", w - padX, textTop - labW.fontMetrics.ascent, labW)
            k.text(name, w - padX, textTop + hOf(labW) + k.dp(8f) - nmW.fontMetrics.ascent, nmW)
            return k.bmp
        }

        // stacked: compact, normal and tall share one column, sized by the class
        val padX = k.dp(15f)
        val left = padX
        val right = w - padX
        val inner = right - left
        val padV = k.dp(if (tall) 13f else 9f)
        val baseNum = if (tall) 24f else 21f
        val baseNm = if (tall || wide) 27f else 24f

        // The stack is measured, then fitted into the card. The cell height is
        // what the digits and their labels actually need, so the rule under the
        // countdown can never be drawn through the labels; when a small cell
        // cannot carry the type, the type shrinks instead of overflowing.
        fun band(f: Float): FloatArray {
            val n = k.paint(k.plexB, baseNum * f, ink, Paint.Align.CENTER)
            val cp = k.paint(k.plexB, 7.5f * f, ink, Paint.Align.CENTER)
            val lb = k.paint(k.plexB, 8f * f, muted)
            val nm2 = k.paint(k.aref, baseNm * f, ink)
            val ft = k.paint(k.plexB, 8.5f * f, muted, Paint.Align.CENTER)
            fun hh(q: Paint) = q.fontMetrics.descent - q.fontMetrics.ascent
            val cell = hh(n) + k.dp(2f) * f + hh(cp) + k.dp(5f) * f
            return floatArrayOf(hh(lb), hh(nm2), cell, hh(ft), hh(n), hh(cp))
        }
        fun total(f: Float): Float {
            val b = band(f)
            // The stack keeps two gaps of its own: the rule under the countdown
            // must clear the name's descender (the ruqaa ج drops below its
            // font metrics), and the adhan pill must not be stamped onto that
            // same rule. Both are part of what has to fit, so a short cell
            // shrinks the type instead of closing them up.
            return b[0] + b[1] + 1f + b[2] + 1f + b[3] + k.dp(3f) * f + k.dp(4f) * f
        }
        val avail = (h - 2f * padV).coerceAtLeast(1f)
        var fit = 1f
        while (fit > 0.45f && total(fit) > avail) fit -= 0.05f

        val digW = k.paint(k.plexB, baseNum, ink, Paint.Align.CENTER).measureText("٣٣")
        val fitW = ((inner / 3f) - k.dp(12f)) / digW
        if (fitW < fit) fit = fitW.coerceAtLeast(0.4f)

        val m = band(fit)
        val hLab = m[0]
        val hNm = m[1]
        val cellH = m[2]
        val hFoot = m[3]
        val hNum = m[4]
        // the caption keeps the muted tint only while it is drawn at full size;
        // once a cell has to shrink it, the tint washes out over the skyline
        val labP = k.paint(k.plexB, 8f * fit, if (fit < 0.98f) ink else muted)
        val nmP = k.paint(k.aref, baseNm * fit, ink)
        val numP = k.paint(k.plexB, baseNum * fit, ink, Paint.Align.CENTER)
        // labels: bold, full ink (the muted tint vanished over the skyline) and
        // shrunk until the widest one fits its own third of the card
        var capSp = 7.5f * fit
        var capP = k.paint(k.plexB, capSp, ink, Paint.Align.CENTER)
        while (capSp > 4f && labels.maxOf { capP.measureText(it) } > (inner / 3f) - k.dp(6f)) {
            capSp -= 0.25f
            capP = k.paint(k.plexB, capSp, ink, Paint.Align.CENTER)
        }
        val footP = k.paint(k.plexB, 9f * fit, ink, Paint.Align.CENTER)

        val slack = (avail - total(fit)).coerceAtLeast(0f)
        val g1 = slack * (8f / 18f)
        val g2 = slack * (4f / 18f)
        val g3 = slack * (6f / 18f)
        val blockH = total(fit) + slack
        val top = padV + (avail - blockH) / 2f
        if (compact || tall) {
            // not the phone card: the crop can land anywhere, so the type gets
            // its own scrim instead of trusting the photo
            k.scrim(left, top, right, top + blockH, pale)
        }
        var y = top
        k.text("الصلاة القادمة", right, y - labP.fontMetrics.ascent, labP)
        y += hLab + g1
        k.text(name, right, y - nmP.fontMetrics.ascent, nmP)
        y += hNm + g2 + k.dp(3f) * fit
        k.line(left, y, right, ruleC)
        y += 1f
        val cellW = inner / 3f
        for (i in 0..2) {
            val cx = left + cellW * i + cellW / 2f
            k.text(two(vals[i]), cx, y - numP.fontMetrics.ascent, numP)
            k.text(labels[i], cx, y + hNum + k.dp(2f) * fit - capP.fontMetrics.ascent, capP)
            // A real colon between the cells instead of a hairline: the line
            // ran down through the labels, and with an empty hour its two zero
            // dots next to a rule read like a colon in the wrong place.
            if (i > 0) {
                val cp = k.paint(k.plexB, baseNum * fit * 0.85f, ink, Paint.Align.CENTER)
                k.text(":", left + cellW * i, y + hNum * 0.74f, cp)
            }
        }
        y += cellH
        k.line(left, y, right, ruleC)
        y += 1f + g3 + k.dp(4f) * fit
        val fx = (left + right) / 2f
        // the adhan line sat faint on the dark skyline: it gets its own scrim
        // and full ink, behind and inside the same band
        val fw = footP.measureText(at)
        val pillPad = k.dp(6f) * fit
        k.box((left + right) / 2f - fw / 2f - pillPad, y - k.dp(2f) * fit,
            (left + right) / 2f + fw / 2f + pillPad, y + hFoot + k.dp(2f) * fit,
            fill = if (pale) 0xC8FBF6EA.toInt() else 0xB3121008.toInt(), radius = k.dp(5f) * fit)
        val gapW = k.dp(10f) * fit + pillPad
        // the hairlines either side of the pill are a second rule on the same
        // row: on a cell with no slack they landed on the rule above it and the
        // pill read as stamped across it, so they only appear when the stack has
        // room to separate them
        if (g3 >= k.dp(6f) * fit && fw + 2f * gapW < inner) {
            k.line(left, y + hFoot / 2f, fx - fw / 2f - gapW, hairC)
            k.line(fx + fw / 2f + gapW, y + hFoot / 2f, right, hairC)
        }
        k.text(at, fx, y - footP.fontMetrics.ascent, footP)
        return k.bmp
    }

    // ----------------------------------------------------------------- ayah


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
        // The card is drawn in a square of the cell's short side and centred on
        // a transparent card, so a cell that is not square (2x2 on a phone, 2x3
        // on a tablet) shows the card at its own proportions instead of being
        // stretched to the cell.
        val side = minOf(w, h)
        val k = Card(c, side, side, R.drawable.nw_bg_tasbih)
        val padX = k.dp(13f)
        val left = padX
        val right = side - padX
        var y = k.dp(12f)

        // The two chevrons read as controls, not decoration. They point OUTWARD
        // now: an RTL strip advances to the left, so the left disc steps forward
        // and the right disc steps back. Drawn inward they faced each other and
        // read as the wrong pair.
        val discR = k.dp(7f)
        val lcx = left + discR
        val rcx = right - discR
        // the dhikr is sized to the gap between the discs, so the arrows stay on
        // every cell instead of being dropped when the name is wide
        val gap = (rcx - discR) - (lcx + discR) - k.dp(10f)
        var dhSp = 12f
        var dh = k.paint(k.aref, dhSp, CREAM, Paint.Align.CENTER)
        while (dhSp > 7f && dh.measureText(dhikr) > gap) {
            dhSp -= 0.5f
            dh = k.paint(k.aref, dhSp, CREAM, Paint.Align.CENTER)
        }
        val dhH = dh.fontMetrics.let { it.descent - it.ascent }
        val cy = y + maxOf(dhH, discR * 2f) / 2f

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
        // left disc: apex to the left, the way the strip advances
        k.cv.drawCircle(lcx, cy, discR, disc)
        k.cv.drawCircle(lcx, cy, discR, ring)
        k.cv.drawLine(lcx + gx, cy - gy, lcx - gx, cy, glyph)
        k.cv.drawLine(lcx - gx, cy, lcx + gx, cy + gy, glyph)
        // right disc: apex to the right, back towards the start
        k.cv.drawCircle(rcx, cy, discR, disc)
        k.cv.drawCircle(rcx, cy, discR, ring)
        k.cv.drawLine(rcx - gx, cy - gy, rcx + gx, cy, glyph)
        k.cv.drawLine(rcx + gx, cy, rcx - gx, cy + gy, glyph)

        k.text(dhikr, (left + right) / 2f, cy - (dh.fontMetrics.ascent + dh.fontMetrics.descent) / 2f, dh)
        y = cy + maxOf(dhH, discR * 2f) / 2f + k.dp(6f)

        // The target plate is gone. It carried one short number and took the
        // height the count needs, so the count box now runs from under the dhikr
        // to the button and the count is sized to fill it.
        val btn = k.dp(26f)
        val boxTop = y
        val boxBottom = side - k.dp(13f) - btn - k.dp(7f)
        val boxH = boxBottom - boxTop
        val boxW = right - left
        k.box(left, boxTop, right, boxBottom, fill = 0x1CFFFFFF, stroke = 0x66FBF6EA, radius = k.dp(9f))

        // Sized by the ink of the digits, not by the font's line box: the line
        // box is about twice the height of the digits, which is why the first
        // pass left a large box with a small number floating in the middle.
        var countSp = 10f
        var cp = k.paint(k.plexB, countSp, CREAM, Paint.Align.CENTER)
        val ink = Rect()
        val inkH = boxH * 0.56f
        val inkW = boxW - k.dp(16f)
        while (countSp < 200f) {
            val nx = k.paint(k.plexB, countSp + 1f, CREAM, Paint.Align.CENTER)
            nx.getTextBounds(count, 0, count.length, ink)
            if (ink.height() > inkH || nx.measureText(count) > inkW) break
            countSp += 1f
            cp = nx
        }
        while (countSp > 8f && cp.measureText(count) > inkW) {
            countSp -= 1f
            cp = k.paint(k.plexB, countSp, CREAM, Paint.Align.CENTER)
        }
        cp.getTextBounds(count, 0, count.length, ink)
        k.text(count, (left + right) / 2f,
            (boxTop + boxBottom) / 2f - (ink.top + ink.bottom) / 2f, cp)

        // the button plate and its label
        val by = side - k.dp(13f) - btn
        k.box(left, by, right, by + btn, fill = 0x33FFFFFF, stroke = 0x55FBF6EA, radius = k.dp(7f))
        val bp = k.paint(k.plexB, 13f, CREAM, Paint.Align.CENTER)
        k.text("سبّح", (left + right) / 2f,
            by + btn / 2f - (bp.fontMetrics.ascent + bp.fontMetrics.descent) / 2f, bp)
        // Centre the square card on the full cell. Outside the square the
        // bitmap stays transparent, so the launcher's own background shows.
        if (side == w && side == h) return k.bmp
        val out = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        Canvas(out).drawBitmap(k.bmp, (w - side) / 2f, (h - side) / 2f, null)
        return out
    }

    /**
     * The character's face on a cream tile.
     *
     * The sprite is the whole bust on a fixed canvas, so swapping the file
     * changes the expression and nothing else: the body cannot shift because
     * every face shares the same canvas and the same fit.
     */
    fun character(c: Context, w: Int, h: Int, gender: String, face: String): Bitmap {
        val out = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val cv = Canvas(out)
        val d = c.resources.displayMetrics.density
        val plate = Paint().apply { isAntiAlias = true; color = 0xFFFBF5EA.toInt() }
        val r = 18f * d
        cv.drawRoundRect(RectF(0f, 0f, w.toFloat(), h.toFloat()), r, r, plate)
        val folder = if (gender == "female") "girl" else "boy"
        val path = "flutter_assets/assets/images/char/$folder/$face.png"
        val sprite = try {
            c.assets.open(path).use { android.graphics.BitmapFactory.decodeStream(it) }
        } catch (t: Throwable) { null }
        if (sprite != null && sprite.width > 0 && sprite.height > 0) {
            val pad = 5f * d
            val aw = w - pad * 2
            val ah = h - pad * 2
            val s = minOf(aw / sprite.width, ah / sprite.height)
            val dw = sprite.width * s
            val dh = sprite.height * s
            val dx = (w - dw) / 2f
            val dy = (h - dh) / 2f
            val ink = Paint().apply { isAntiAlias = true; isFilterBitmap = true }
            cv.drawBitmap(sprite, null, RectF(dx, dy, dx + dw, dy + dh), ink)
        } else {
            val t = Paint().apply {
                isAntiAlias = true; color = 0xFF33241A.toInt()
                textSize = 12f * d; textAlign = Paint.Align.CENTER
            }
            cv.drawText("نور", w / 2f, h / 2f, t)
        }
        return out
    }

    /** A blank card, for the "open the app to set your location" state. */
    fun placeholder(c: Context, w: Int, h: Int, plate: Int, message: String, pale: Boolean): Bitmap {
        val k = Card(c, w, h, plate)
        val p = k.paint(k.plexB, 11f, if (pale) INK else CREAM, Paint.Align.CENTER)
        k.text(message, w / 2f, h / 2f + p.textSize * 0.36f, p)
        return k.bmp
    }
}

