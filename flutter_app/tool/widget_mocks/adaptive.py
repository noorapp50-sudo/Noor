"""Size-class renders of the four widgets.

The cards are drawn in Kotlin (WidgetArt) as bitmaps, so there is no launcher to
screenshot and no emulator to boot. This mirrors the same layout maths at 4 px
per dp, with the real font files, so the reflow can be judged at each size the
launcher can give a cell:

    compact   square-ish (2x2, 4x4)
    normal    about 2:1 (4x2 on a phone), the layout the phone already had
    wide      over about 2.4:1 (tablet landscape)
    tall      under about 0.8:1 (2x4)

Every size is a real dp cell, and type and spacing come from the cell's short
side, so nothing stretches to fill the width.

    cd flutter_app && python3 tool/widget_mocks/adaptive.py
"""
from PIL import Image, ImageDraw, ImageFont, ImageFilter

S = 4                      # px per dp
R = 'android/app/src/main/res/font/'
CANVAS_BG = (42, 33, 24)
PLEXB, PLEXR, RUQAA = 'plex_bold.ttf', 'plex_regular.ttf', 'aref_ruqaa_bold.ttf'

INK = (30, 23, 16, 255)
MUTED = (111, 99, 80, 255)
RULE = (30, 23, 16, 77)
HAIR = (30, 23, 16, 41)
CREAM = (251, 246, 234, 255)
CREAM_MUT = (228, 213, 188, 255)
CREAM_RULE = (251, 246, 234, 102)
CREAM_HAIR = (251, 246, 234, 61)

WASH = [(251, 246, 234, 0x4D), (251, 246, 234, 0x66), (251, 246, 234, 0x99)]
SHADE = [(0, 0, 0, 0x33), (0, 0, 0, 0x59), (0, 0, 0, 0x4D)]


def clamp(v, lo, hi):
    return lo if v < lo else (hi if v > hi else v)


class M:
    """The metrics one cell gives the card."""

    def __init__(self, w_dp, h_dp):
        self.w, self.h = w_dp, h_dp
        self.short = min(w_dp, h_dp)
        self.ratio = w_dp / h_dp
        # same ceiling as the widget: a tablet cell is three times the reference
        self.scale = clamp(self.short / 110.0, 0.70, 3.40)
        if self.ratio >= 2.4:
            self.cls = 'wide'
        elif self.ratio <= 0.80:
            self.cls = 'tall'
        elif self.ratio <= 1.35:
            self.cls = 'compact'
        else:
            self.cls = 'normal'

    def dp(self, v):
        return int(round(v * self.scale * S))

    def padx(self):
        return self.dp(15)

    def __repr__(self):
        return 'M(%gx%g %s scale %.2f)' % (self.w, self.h, self.cls, self.scale)


def F(name, sp, m):
    return ImageFont.truetype(R + name, max(1, int(round(sp * m.scale * S))))


def ink(text, font, fill):
    """The tight ink box of one RTL run, so gaps are real gaps and the tallest
    ascender is accounted for instead of a guessed line box."""
    tmp = Image.new('RGBA', (3000, 800), (0, 0, 0, 0))
    ImageDraw.Draw(tmp).text((1500, 400), text, font=font, fill=fill,
                             anchor='mm', direction='rtl', language='ar')
    bb = tmp.getbbox()
    return tmp.crop(bb)


def vgrad(w, h, stops):
    g = Image.new('L', (1, h))
    for y in range(h):
        t = y / max(1, h - 1)
        a = (stops[0][3] + (stops[1][3] - stops[0][3]) * (t / 0.45)) if t <= 0.45 \
            else (stops[1][3] + (stops[2][3] - stops[1][3]) * ((t - 0.45) / 0.55))
        g.putpixel((0, y), int(a))
    return g.resize((w, h))


def frame(bg, m, scrim, crop_from, ink_c, radius_dp=9):
    """The card: the photo drawn to cover the cell (never stretched), the scrim
    that the ink needs, the rounded crop and a hairline edge."""
    W, H = m.w * S, m.h * S
    PAD = 40
    canvas = Image.new('RGBA', (W + 2 * PAD, H + 2 * PAD), CANVAS_BG + (255,))
    sh = Image.new('RGBA', (W + 2 * PAD, H + 2 * PAD), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle([PAD, PAD + 5 * S, PAD + W, PAD + H + 5 * S],
                                         radius=radius_dp * S, fill=(0, 0, 0, 120))
    canvas = Image.alpha_composite(canvas, sh.filter(ImageFilter.GaussianBlur(6 * S)))

    src = Image.open(bg).convert('RGB')
    k = max(W / src.width, H / src.height)          # cover, not stretch
    cov = src.resize((max(W, int(src.width * k)), max(H, int(src.height * k))), Image.LANCZOS)
    left = (cov.width - W) // 2
    top = int(crop_from * (cov.height - H))
    tile = cov.crop((left, top, left + W, top + H))
    a = vgrad(W, H, scrim).convert('L')
    tile = Image.composite(Image.new('RGB', (W, H), scrim[0][:3]), tile, a)

    mask = Image.new('L', (W, H), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, W - 1, H - 1], radius=radius_dp * S, fill=255)
    layer = Image.new('RGBA', (W + 2 * PAD, H + 2 * PAD), (0, 0, 0, 0))
    layer.paste(tile, (PAD, PAD), mask)
    canvas = Image.alpha_composite(canvas, layer)
    ImageDraw.Draw(canvas, 'RGBA').rounded_rectangle(
        [PAD, PAD, PAD + W - 1, PAD + H - 1], radius=radius_dp * S,
        outline=(30, 23, 16, 40) if ink_c[0] < 128 else (251, 246, 234, 51), width=S)
    return canvas, (PAD, PAD), (W, H)


def soft_scrim(canvas, box, light, mm, peak=None):
    """The scrim behind the type, with no boundary anywhere.

    The alpha is the product of two one-dimensional cosine windows, one across
    the card and one down it. Each window reaches exactly zero on the card's own
    edge and rises to full over a fraction of the card's own width or height,
    so the falloff is long in proportion to the card and there is no edge to
    see at any size: no rectangle, no inset, no tone step. The type zone only
    supplies the peak; the geometry comes from the card.
    """
    import numpy as np

    W, H = canvas.size
    fx = max(1.0, W * 0.18)
    fy = max(1.0, H * 0.30)
    col = (18, 14, 10) if light else (251, 246, 234)
    pk = peak if peak is not None else (0xA8 if light else 0xB4)

    def window(n, fade):
        d = np.clip(np.minimum(np.arange(n), n - 1 - np.arange(n)) / fade, 0.0, 1.0)
        return 0.5 - 0.5 * np.cos(np.pi * d)

    wx = window(W, fx)
    wy = window(H, fy)
    a = np.round(pk * np.outer(wy, wx)).astype(np.uint8)
    a[0, :] = 0
    a[-1, :] = 0
    a[:, 0] = 0
    a[:, -1] = 0
    layer = Image.new('RGBA', (W, H), col + (255,))
    layer.putalpha(Image.fromarray(a, 'L'))
    return Image.alpha_composite(canvas, layer)


def plate(canvas, box, light, radius):
    """A translucent plate behind the type. The crop changes with the cell, so
    the ink cannot rely on the photo being dark (or pale) where it lands."""
    l, t, r, b = box
    fill = (251, 246, 234, 0x80) if not light else (18, 14, 10, 0x59)
    layer = Image.new('RGBA', canvas.size, (0, 0, 0, 0))
    ImageDraw.Draw(layer, 'RGBA').rounded_rectangle([l, t, r, b], radius=radius, fill=fill)
    return Image.alpha_composite(canvas, layer)


def save(canvas, content, at, out):
    canvas.alpha_composite(content, at)
    canvas.convert('RGB').save(out)
    print('wrote', out)


def block(items, width):
    """Stack (image, gap_after) rows centred in a block of this width."""
    h = sum(i.height + g for i, g in items)
    out = Image.new('RGBA', (width, h), (0, 0, 0, 0))
    y = 0
    for im, g in items:
        out.alpha_composite(im, ((width - im.width) // 2, y))
        y += im.height + g
    return out


# --------------------------------------------------------------- next prayer
def next_card(out, w_dp, h_dp, name, h, mnt, sec, at, bg, crop_from, scrim, light=False):
    """The next-prayer card as a measured stack of slots.

    Every element gets its own height from its real ink box and every gap is a
    fixed number of dp, so nothing can overlap anything: the rules sit in the
    gaps between slots, never across a glyph. If the stack is taller than the
    cell, the type shrinks until it fits instead of colliding.
    """
    mm = M(w_dp, h_dp)
    ink_c = CREAM if light else INK
    muted = CREAM_MUT if light else MUTED
    rule = CREAM_RULE if light else RULE
    hair = CREAM_HAIR if light else HAIR
    canvas, (x0, y0), (W, H) = frame(bg, mm, scrim, crop_from, ink_c)

    padx = mm.dp(22) if mm.cls == 'wide' else mm.padx()
    inner = W - 2 * padx
    avail = H - 2 * mm.dp(9)

    g_lab_nm, g_nm_rule, g_rule_num, g_num_unit, g_unit_rule, g_rule_foot = (
        mm.dp(6), mm.dp(7), mm.dp(7), mm.dp(3), mm.dp(7), mm.dp(7))
    if mm.cls == 'tall':
        g_lab_nm, g_nm_rule, g_rule_num, g_unit_rule, g_rule_foot = (
            mm.dp(5), mm.dp(6), mm.dp(6), mm.dp(6), mm.dp(6))

    nm_sp = 27 if mm.cls in ('tall', 'wide') else 24
    num_sp = 24 if mm.cls == 'tall' else 21
    t = 1.0
    for _ in range(8):
        lab = ink('الصلاة القادمة', F(PLEXB, 8 * t, mm), muted)
        nm = ink(name, F(RUQAA, nm_sp * t, mm), ink_c)
        dig = [ink(v, F(PLEXB, num_sp * t, mm), ink_c) for v in (h, mnt, sec)]
        unit = [ink(u, F(PLEXR, 7 * t, mm), muted) for u in ('ساعة', 'دقيقة', 'ثانية')]
        foot = ink(at, F(PLEXB, 8.5 * t, mm), muted)
        num_h = max(d.height for d in dig)
        unit_h = max(u.height for u in unit)
        grp_h = num_h + g_num_unit + unit_h
        stack = (lab.height + g_lab_nm + nm.height + g_nm_rule + 1 + g_rule_num
                 + grp_h + g_unit_rule + 1 + g_rule_foot + foot.height)
        if stack <= avail or t < 0.55:
            break
        t = max(0.55, t * min(0.97, (avail / stack) ** 0.5))

    # The stack fills the card: whatever height is left over goes into the three
    # gaps that carry it (label to name, name to rule, rule to adhan), so a big
    # cell gets a big block rather than a small one floating in the middle.
    ink_h = stack - (g_lab_nm + g_nm_rule + g_rule_foot)
    room = avail - ink_h
    gap_base = g_lab_nm + g_nm_rule + g_rule_foot
    grow = (room / gap_base) if (gap_base > 0 and room > gap_base) else 1.0
    # a gap may open up, but never into a dead band that separates the count
    # from the name it belongs to
    grow = min(grow, 2.2 if mm.cls == 'tall' else 3.2)
    g_lab_nm = int(round(g_lab_nm * grow))
    g_nm_rule = int(round(g_nm_rule * grow))
    g_rule_foot = int(round(g_rule_foot * grow))
    stack = ink_h + g_lab_nm + g_nm_rule + g_rule_foot

    if mm.cls == 'wide':
        colw = int(W * 0.30)
        gapc = mm.dp(26)
        grpW = inner - colw - gapc
        # The countdown block is its own band: top rule, numbers, unit labels,
        # bottom rule, adhan line. It is centred on the card, and العصر is
        # centred on the band, so the two halves read as one row across it.
        blk_h = 1 + g_rule_num + grp_h + g_unit_rule + 1 + g_rule_foot + foot.height
        top = y0 + (H - blk_h) // 2
        num_top = top + 1 + g_rule_num
        blk_c = top + blk_h / 2
        nm_top = int(blk_c - nm.height / 2)
        lab_top = nm_top - g_lab_nm - lab.height
        box_top = min(top, lab_top)
        box_bot = max(top + blk_h, nm_top + nm.height)
        canvas = soft_scrim(canvas, (x0 + padx, y0 + box_top - mm.dp(2),
                                     x0 + W - padx, y0 + box_bot + mm.dp(2)), light, mm)
        gd = ImageDraw.Draw(canvas, 'RGBA')
        gx = x0 + padx
        cw = grpW // 3
        gd.rectangle([gx, top, gx + grpW - 1, top], fill=rule)
        for i, d in enumerate(dig):
            cx = gx + i * cw + cw // 2
            canvas.alpha_composite(d, (cx - d.width // 2, y0 + num_top + (num_h - d.height) // 2))
            u = unit[i]
            canvas.alpha_composite(u, (cx - u.width // 2,
                                       y0 + num_top + num_h + g_num_unit + (unit_h - u.height) // 2))
        for i in (1, 2):
            xx = gx + i * cw
            gd.rectangle([xx, y0 + num_top, xx, y0 + num_top + grp_h - 1], fill=hair)
        ry = y0 + num_top + grp_h + g_unit_rule
        gd.rectangle([gx, ry, gx + grpW - 1, ry], fill=rule)
        fy = ry + 1 + g_rule_foot
        canvas.alpha_composite(foot, (gx + (grpW - foot.width) // 2, fy))
        rx = x0 + W - padx
        canvas.alpha_composite(nm, (rx - nm.width, y0 + nm_top))
        canvas.alpha_composite(lab, (rx - lab.width, y0 + lab_top))
        save(canvas, Image.new('RGBA', (1, 1), (0, 0, 0, 0)), (0, 0), out)
        return

    top = y0 + (H - stack) // 2
    if (w_dp, h_dp) != (250, 110):   # the phone 4x2 card stays exactly as it was
        canvas = soft_scrim(canvas, (x0 + padx, top - mm.dp(2), x0 + W - padx,
                                     top + stack + mm.dp(2)), light, mm)
    gd = ImageDraw.Draw(canvas, 'RGBA')
    left = x0 + padx
    right = x0 + W - padx
    y = top
    canvas.alpha_composite(lab, (right - lab.width, y))
    y += lab.height + g_lab_nm
    canvas.alpha_composite(nm, (right - nm.width, y))
    y += nm.height + g_nm_rule
    gd.rectangle([left, y, right - 1, y], fill=rule)
    y += 1 + g_rule_num
    num_top = y
    cw = inner // 3
    for i, d in enumerate(dig):
        cx = left + i * cw + cw // 2
        canvas.alpha_composite(d, (cx - d.width // 2, num_top + (num_h - d.height) // 2))
        u = unit[i]
        canvas.alpha_composite(u, (cx - u.width // 2,
                                   num_top + num_h + g_num_unit + (unit_h - u.height) // 2))
        if i < 2:
            xx = left + (i + 1) * cw
            gd.rectangle([xx, num_top, xx, num_top + grp_h - 1], fill=hair)
    y = num_top + grp_h + g_unit_rule
    gd.rectangle([left, y, right - 1, y], fill=rule)
    y += 1 + g_rule_foot
    fx = (inner - foot.width) // 2
    gd.rectangle([left, y + foot.height // 2, max(left, left + fx - mm.dp(6)),
                  y + foot.height // 2], fill=hair)
    # A cell narrower than the footer text leaves no room for this rule; draw
    # it only when there is a gap, and never invert the rectangle.
    fr = left + fx + foot.width + mm.dp(6)
    if fr < right - 1:
        gd.rectangle([fr, y + foot.height // 2, right - 1,
                      y + foot.height // 2], fill=hair)
    canvas.alpha_composite(foot, (left + fx, y))
    save(canvas, Image.new('RGBA', (1, 1), (0, 0, 0, 0)), (0, 0), out)


ASR = 'android/app/src/main/res/drawable-nodpi/nw_bg_next_asr.webp'

next_card('/downloads/adapt_next_2x2.png', 155, 155, 'العصر', '٠١', '٠٧', '١٢',
          'الأذان ٣:٢٣ م', ASR, 0.66, SHADE, light=True)
next_card('/downloads/adapt_next_4x2.png', 250, 110, 'العصر', '٠١', '٠٧', '١٢',
          'الأذان ٣:٢٣ م', ASR, 0.34, SHADE, light=True)
next_card('/downloads/adapt_next_4x4.png', 250, 250, 'العصر', '٠١', '٠٧', '١٢',
          'الأذان ٣:٢٣ م', ASR, 0.66, SHADE, light=True)
next_card('/downloads/adapt_next_wide.png', 420, 150, 'العصر', '٠١', '٠٧', '١٢',
          'الأذان ٣:٢٣ م', ASR, 0.66, SHADE, light=True)
next_card('/downloads/adapt_next_tall.png', 155, 310, 'العصر', '٠١', '٠٧', '١٢',
          'الأذان ٣:٢٣ م', ASR, 0.66, SHADE, light=True)


# ------------------------------------------------------- times, ayah, tasbih
RES = 'android/app/src/main/res/drawable-nodpi/'
ASR = 'android/app/src/main/res/drawable-nodpi/nw_bg_next_asr.webp'
TB = RES + 'nw_bg_times.webp'
AB = RES + 'nw_bg_ayah.webp'
SB = RES + 'nw_bg_tasbih.webp'

# Android's own sizing rule for a launcher cell: 73dp per cell on a phone,
# 96dp on a tablet, minus the 16dp the launcher keeps for itself.
CELL = {'phone': 73, 'tablet': 96}


def cells_dp(n, cell):
    return n * cell - 16



def _plate_if(canvas, box, mm, light):
    """The type plate, on the whole inner area: the same box the Kotlin draws."""
    pp = mm.dp(10)
    return plate(canvas, (box[0] - pp, box[1] - pp, box[2] + pp, box[3] + pp),
                 light, mm.dp(10))


def times_card(out, w_dp, h_dp, bg, crop_from, scrim, light=True):
    mm = M(w_dp, h_dp)
    ink_c = CREAM if light else INK
    mut = CREAM_MUT if light else MUTED
    canvas, (x0, y0), (W, H) = frame(bg, mm, scrim, crop_from, ink_c)
    padx, padt, padb = mm.dp(14), mm.dp(11), mm.dp(12)
    iw = W - 2 * padx
    title = ink('مَوَاقِيتُ الصَّلَاة', F(PLEXB, 10.5, mm), ink_c)
    hijri = ink('٢٠ جمادى الآخرة ١٤٤٨', F(PLEXR, 9, mm), mut)
    rows = [('الفجر', '٥:٠٤', 'ص'), ('الظهر', '١١:٤٤', 'ص'), ('العصر', '٢:٣٠', 'م'),
            ('المغرب', '٤:٤٥', 'م'), ('العشاء', '٦:١٢', 'م')]
    stacked = mm.cls == 'tall' or iw < mm.dp(170)
    hh = (title.height + mm.dp(2) + hijri.height) if stacked else max(title.height, hijri.height)
    rule_h = max(1, mm.dp(1.5))
    avail = H - padt - padb

    # A wide short card holds the five prayers as two columns of three and two.
    # One column on a card that wide is five rows stranded at the two edges with
    # the width unused, which is what it looked like.
    two_col = (W / float(H)) >= 2.0 and (iw / float(mm.dp(1))) >= 190
    nrows = 3 if two_col else 5
    row_h = (avail - hh - mm.dp(6) - rule_h - mm.dp(4) - mm.dp(6)) // nrows
    block_h = hh + mm.dp(6) + rule_h + mm.dp(4) + row_h * nrows + mm.dp(6)
    top = y0 + max(0, (H - block_h) // 2)
    content = Image.new('RGBA', (iw, block_h), (0, 0, 0, 0))
    d = ImageDraw.Draw(content, 'RGBA')
    if stacked:
        content.alpha_composite(title, (iw - title.width, 0))
        content.alpha_composite(hijri, (0, title.height + mm.dp(2)))
    else:
        content.alpha_composite(title, (iw - title.width, (hh - title.height) // 2))
        content.alpha_composite(hijri, (0, (hh - hijri.height) // 2))
    y = hh + mm.dp(6)
    d.rectangle([0, y, iw - 1, y + rule_h - 1], fill=ink_c)
    y += rule_h + mm.dp(4)

    # the type is sized from the row it has to sit in, so a wide short card
    # carries its width instead of keeping the phone's type in a big card
    rh_dp = row_h / float(mm.dp(1))
    name_sp = max(9.0, min(17.0, rh_dp * 0.42))
    time_sp = max(10.0, min(19.0, rh_dp * 0.52))
    per_sp = max(7.0, min(12.0, rh_dp * 0.34))
    fname, ftime, fper = F(PLEXB, name_sp, mm), F(PLEXB, time_sp, mm), F(PLEXR, per_sp, mm)

    def draw_row(col_l, col_r, cy, nm, tm, pr):
        n, t, p = ink(nm, fname, mut), ink(tm, ftime, ink_c), ink(pr, fper, mut)
        content.alpha_composite(n, (col_r - n.width, cy - n.height // 2))
        content.alpha_composite(p, (col_l, cy - p.height // 2))
        tx = col_l + p.width + mm.dp(4)
        content.alpha_composite(t, (tx, cy - t.height // 2))
        lx0, lx1 = tx + t.width + mm.dp(7), col_r - n.width - mm.dp(10)
        if lx1 > lx0:
            d.rectangle([lx0, cy, lx1, cy], fill=mut[:3] + (110,))

    if two_col:
        gap = mm.dp(18)
        col_w = (iw - gap) // 2
        for col, (i0, i1) in enumerate(((0, 3), (3, 5))):
            col_r = iw - col * (col_w + gap)
            col_l = col_r - col_w
            for j, i in enumerate(range(i0, i1)):
                draw_row(col_l, col_r, y + row_h * j + row_h // 2, *rows[i])
        if gap > 0:
            d.rectangle([iw // 2, y + mm.dp(2), iw // 2, y + row_h * nrows - mm.dp(2)],
                        fill=mut[:3] + (60,))
    else:
        for i, (nm, tm, pr) in enumerate(rows):
            draw_row(0, iw, y + i * row_h + row_h // 2, nm, tm, pr)
    canvas.alpha_composite(content, (x0 + padx, top))
    save(canvas, Image.new('RGBA', (1, 1), (0, 0, 0, 0)), (0, 0), out)


def ayah_card(out, w_dp, h_dp, bg, crop_from, scrim, light=True):
    mm = M(w_dp, h_dp)
    ink_c = CREAM if light else INK
    canvas, (x0, y0), (W, H) = frame(bg, mm, scrim, crop_from, ink_c)
    padx = mm.dp(16)
    iw = W - 2 * padx
    head = ink('آيَةُ اليَوم', F(PLEXB, 9, mm), ink_c)
    ref = ink('الأحزاب ٥٦', F(PLEXB, 9, mm), ink_c)
    hij = ink('٢٠ جمادى الآخرة ١٤٤٨', F(PLEXB, 9, mm), ink_c)
    city = ink('القاهرة', F(PLEXB, 9, mm), ink_c)
    stacked = mm.cls == 'tall' or iw < mm.dp(170)
    head_h = (head.height + mm.dp(2) + ref.height) if stacked else max(head.height, ref.height)
    # the footer only sits on one line when the date, the city and a rule all
    # fit between the margins; otherwise the two stack, right-aligned
    foot_stacked = (city.width + hij.width + mm.dp(24)) > iw
    foot_h = (hij.height + mm.dp(2) + city.height) if foot_stacked else max(hij.height, city.height)
    avail = H - mm.dp(16)
    # start big and let the fit loop shrink: on a wide card the verse has the
    # room to carry the width instead of sitting small in the middle
    # The verse is sized to the card: grow until it fills the width it is given
    # (a wide card should carry the width) and stop at whatever still leaves
    # room for the header and the footer.
    verse_sp = 10
    body = ink('أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ', F(RUQAA, verse_sp, mm), ink_c)
    while verse_sp < 40:
        nxt = ink('أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ', F(RUQAA, verse_sp + 1, mm), ink_c)
        if nxt.width > iw * 0.96 or (head_h + mm.dp(10) + nxt.height + mm.dp(10) + foot_h) > avail:
            break
        verse_sp += 1
        body = nxt
    block_h = head_h + mm.dp(10) + body.height + mm.dp(10) + foot_h
    top = y0 + max(mm.dp(6), (H - block_h) // 2)
    content = Image.new('RGBA', (iw, block_h), (0, 0, 0, 0))
    d = ImageDraw.Draw(content, 'RGBA')
    content.alpha_composite(head, (iw - head.width, 0))
    content.alpha_composite(ref, (0, head.height + mm.dp(2) if stacked else 0))
    by = head_h + mm.dp(10)
    content.alpha_composite(body, ((iw - body.width) // 2, by))
    fy = by + body.height + mm.dp(10)
    if foot_stacked:
        content.alpha_composite(hij, (iw - hij.width, fy))
        content.alpha_composite(city, (iw - city.width, fy + hij.height + mm.dp(2)))
    else:
        content.alpha_composite(hij, (iw - hij.width, fy))
        content.alpha_composite(city, (0, fy))
        ly = fy + hij.height // 2
        ax0, ax1 = city.width + mm.dp(7), iw - hij.width - mm.dp(7)
        if ax1 > ax0:
            d.rectangle([ax0, ly, ax1, ly],
                        fill=(228, 213, 188, 90) if light else (111, 99, 80, 90))
    canvas.alpha_composite(content, (x0 + padx, top))
    save(canvas, Image.new('RGBA', (1, 1), (0, 0, 0, 0)), (0, 0), out)


def tasbih_card(out, w_dp, h_dp, bg, crop_from, scrim, light=True):
    """Mirrors WidgetArt.tasbih: dhikr and chevrons, the ruled count box with the
    target chip on its top edge, then the «سبّح» row."""
    mm = M(w_dp, h_dp)
    ink_c = CREAM if light else INK
    mut = CREAM_MUT if light else MUTED
    canvas, (x0, y0), (W, H) = frame(bg, mm, scrim, crop_from, ink_c)
    padx = mm.dp(15)
    iw = W - 2 * padx
    canvas = _plate_if(canvas, (x0 + padx, y0 + mm.dp(6), x0 + padx + iw, y0 + H - mm.dp(6)),
                       mm, light)
    content = Image.new('RGBA', (iw, H - mm.dp(28)), (0, 0, 0, 0))
    d = ImageDraw.Draw(content, 'RGBA')
    # The box is derived from the height that is left after the button, and the
    # count is centred inside it. Small cells drop the dhikr line and the target
    # chip instead of letting the count fall out of its own box.
    btn = mm.dp(24)
    dhikr = ink('سُبْحَانَ اللَّهِ', F(RUQAA, 12, mm), ink_c)
    chev = mm.dp(9)
    head_h = max(mm.dp(19), dhikr.height) + mm.dp(4)
    box_top = head_h
    box_bottom = content.height - mm.dp(16) - btn - mm.dp(4)
    # the dhikr line is the widget's identity, so it always stays; only the
    # target chip and the chevrons drop when the cell is short
    show_chip = box_bottom - box_top >= mm.dp(46)
    show_head = True
    if show_head:
        cy = mm.dp(9)
        content.alpha_composite(dhikr, ((iw - dhikr.width) // 2, cy - dhikr.height // 2))
        if iw > dhikr.width + 2 * chev + mm.dp(30):
            for cx, right in ((0, False), (iw - chev, True)):
                d.ellipse([cx, cy - chev // 2, cx + chev, cy + chev // 2],
                          fill=(255, 255, 255, 0x24), outline=mut[:3] + (150,), width=1)
                g = ink('\u2039' if right else '\u203a', F(PLEXB, 9, mm), ink_c)
                content.alpha_composite(g, (cx + (chev - g.width) // 2,
                                            cy - g.height // 2))
    box_h = max(mm.dp(26), box_bottom - box_top)
    box_bottom = box_top + box_h
    # a dark rule on a dark plate is invisible: the hairline has to follow the theme
    box_line = (30, 23, 16, 0x6B) if light else (251, 246, 234, 0x59)
    d.rectangle([0, box_top, iw - 1, box_bottom], outline=box_line, width=1)
    # the count shrinks to fit its box rather than spilling out of it
    size = 24
    while size > 9:
        count = ink('٣٣', F(PLEXB, size, mm), ink_c)
        if count.height <= box_h - mm.dp(6) and count.width <= iw - mm.dp(10):
            break
        size -= 1
    count = ink('٣٣', F(PLEXB, size, mm), ink_c)
    content.alpha_composite(count, ((iw - count.width) // 2,
                                    box_top + (box_h - count.height) // 2))
    if show_chip:
        target = ink('الهدف ٣٣', F(PLEXB, 8, mm), mut)
        tw = target.width + mm.dp(14)
        th = target.height + mm.dp(2)
        px = (iw - tw) // 2
        d.rectangle([px, box_top, px + tw, box_top + th], fill=(251, 246, 234, 255))
        content.alpha_composite(target, (px + mm.dp(7), box_top + mm.dp(1)))
    canvas.alpha_composite(content, (x0 + padx, y0 + mm.dp(14)))
    # the «سبّح» row
    by = y0 + H - mm.dp(16) - btn
    b = Image.new('RGBA', (iw, btn), (0, 0, 0, 0))
    ImageDraw.Draw(b, 'RGBA').rounded_rectangle(
        [0, 0, iw - 1, btn - 1], radius=mm.dp(6), fill=(255, 255, 255, 0x33),
        outline=(251, 246, 234, 0x55), width=1)
    canvas.alpha_composite(b, (x0 + padx, by))
    word = ink('سبّح', F(PLEXB, 12, mm), ink_c)
    canvas.alpha_composite(word, (x0 + padx + (iw - word.width) // 2,
                                  by + (btn - word.height) // 2))
    save(canvas, Image.new('RGBA', (1, 1), (0, 0, 0, 0)), (0, 0), out)


if __name__ == '__main__':   # the demo set; importing this module renders nothing
    SIZES = [(250, 110, '4x2'), (250, 250, '4x4'), (420, 150, 'wide'), (155, 310, 'tall')]
    for _w, _h, _t in SIZES:
        times_card('/downloads/adapt_times_%s.png' % _t, _w, _h, TB, 0.20, WASH, light=False)
    for _w, _h, _t in SIZES:
        ayah_card('/downloads/adapt_ayah_%s.png' % _t, _w, _h, AB, 0.40, WASH, light=False)
    for _w, _h, _t in [(155, 155, '2x2')] + SIZES:
        tasbih_card('/downloads/adapt_tasbih_%s.png' % _t, _w, _h, SB, 0.45, SHADE)


    # ------------------------------------------------- every size, both classes
    # Android's own sizing rule for a launcher cell: 73dp per cell on a phone,
    # 96dp on a tablet, minus the 16dp the launcher keeps for itself.


    def labelled(path, w_dp, h_dp, caption):
        tmp = '/tmp/_wm.png'
        next_card(tmp, w_dp, h_dp, 'العصر', '٠١', '٠٧', '١٢', 'الأذان ٣:٢٣ م',
                  ASR, 0.66, SHADE, light=True)
        im = Image.open(tmp).convert('RGBA')
        bar = 46
        out = Image.new('RGBA', (im.width, im.height + bar), CANVAS_BG + (255,))
        out.alpha_composite(im, (0, 0))
        f = ImageFont.truetype(R + PLEXB, 30)
        ImageDraw.Draw(out).text((im.width / 2, im.height + bar / 2), caption,
                                 font=f, fill=(228, 213, 188, 255), anchor='mm')
        out.save(path)


    def matrix():
        for dev, maxn in (('phone', 5), ('tablet', 6)):
            for cw in range(2, maxn + 1):
                for ch in range(2, maxn + 1):
                    wd = cells_dp(cw, CELL[dev])
                    hd = cells_dp(ch, CELL[dev])
                    labelled('/downloads/wm_%s_%dx%d.png' % (dev, cw, ch), wd, hd,
                             '%s  %dx%d  %dx%ddp' % (dev, cw, ch, wd, hd))


    matrix()
