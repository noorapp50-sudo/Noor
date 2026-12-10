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
        self.scale = clamp(self.short / 110.0, 0.70, 1.85)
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
    """A soft scrim behind the type zone: full where the type sits, faded out
    over the margin around it, so the photo still reads as the card."""
    pad = max(2, mm.dp(14))
    l, t = int(box[0]) - pad, int(box[1]) - pad
    r, b = int(box[2]) + pad, int(box[3]) + pad
    w, h = max(2, r - l), max(2, b - t)
    col = (18, 14, 10) if light else (251, 246, 234)
    pk = peak if peak is not None else (0xA8 if light else 0xB4)
    ins = int(pad * 0.35)
    mask = Image.new('L', (w, h), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        [ins, ins, w - ins, h - ins], radius=mm.dp(12), fill=pk)
    mask = mask.filter(ImageFilter.GaussianBlur(pad * 0.62))
    layer = Image.new('RGBA', (w, h), col + (255,))
    layer.putalpha(mask)
    out = Image.new('RGBA', canvas.size, (0, 0, 0, 0))
    out.paste(layer, (l, t), layer)
    return Image.alpha_composite(canvas, out)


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
    mm = M(w_dp, h_dp)
    ink_c = CREAM if light else INK
    muted = CREAM_MUT if light else MUTED
    rule = CREAM_RULE if light else RULE
    hair = CREAM_HAIR if light else HAIR
    canvas, (x0, y0), (W, H) = frame(bg, mm, scrim, crop_from, ink_c)

    label = ink('الصلاة القادمة', F(PLEXB, 8, mm), muted)
    nm = ink(name, F(RUQAA, 24 if mm.cls not in ('tall', 'wide') else 27, mm), ink_c)
    foot = ink(at, F(PLEXB, 8.5, mm), muted)
    dig = [ink(t, F(PLEXB, 21 if mm.cls != 'tall' else 24, mm), ink_c) for t in (h, mnt, sec)]
    unit = [ink(u, F(PLEXR, 7, mm), muted) for u in ('ساعة', 'دقيقة', 'ثانية')]

    def cell(i, cw):
        """One countdown cell: the number over its unit, centred, never stretched."""
        gap = mm.dp(2)
        c = Image.new('RGBA', (cw, max(dig[i].height, 1) + gap + unit[i].height), (0, 0, 0, 0))
        c.alpha_composite(dig[i], ((cw - dig[i].width) // 2, 0))
        c.alpha_composite(unit[i], ((cw - unit[i].width) // 2, dig[i].height + gap))
        return c

    if mm.cls == 'wide':
        # One surface: the plate covers every line of type, العصر and its label
        # included, so the card reads as one group rather than two halves. العصر
        # is centred on the countdown row instead of floating above it, and the
        # gap between the columns is a fixed 26dp, not a leftover hole.
        padx = mm.dp(22)
        colw = int(W * 0.30)
        gap = mm.dp(26)
        grpW = W - 2 * padx - colw - gap
        cwid = max(max(dig[i].width, unit[i].width) for i in range(3))
        cells = [cell(i, cwid) for i in range(3)]
        cw = grpW // 3
        row_h = max(c.height for c in cells)
        rule_gap = mm.dp(8)
        grp_h = row_h + 1 + rule_gap + foot.height
        top = (H - grp_h) // 2
        text_h = label.height + mm.dp(8) + nm.height
        text_top = int(top + row_h / 2 - text_h / 2)
        canvas = soft_scrim(canvas,
                       (x0 + padx, y0 + min(top, text_top),
                        x0 + W - padx, y0 + max(top + grp_h, text_top + text_h)), light, mm)
        gd = ImageDraw.Draw(canvas, 'RGBA')
        for i, c in enumerate(cells):
            canvas.alpha_composite(c, (x0 + padx + i * cw + (cw - c.width) // 2,
                                       y0 + top + (row_h - c.height) // 2))
        for i in (1, 2):
            gd.rectangle([x0 + padx + i * cw, y0 + top, x0 + padx + i * cw, y0 + top + row_h - 1],
                         fill=hair)
        gd.rectangle([x0 + padx, y0 + top + row_h, x0 + padx + cw * 3 - 1, y0 + top + row_h],
                     fill=rule)
        canvas.alpha_composite(foot, (x0 + padx + (cw * 3 - foot.width) // 2,
                                      y0 + top + row_h + 1 + rule_gap))
        canvas.alpha_composite(label, (x0 + W - padx - label.width, y0 + text_top))
        canvas.alpha_composite(nm, (x0 + W - padx - nm.width,
                                    y0 + text_top + label.height + mm.dp(8)))
        save(canvas, Image.new('RGBA', (1, 1), (0, 0, 0, 0)), (0, 0), out)
        return

    # stacked classes: compact, normal, tall
    padx = mm.padx()
    inner = W - 2 * padx
    cellh = mm.dp(33 if mm.cls == 'normal' else (38 if mm.cls == 'tall' else 30))
    cells = [cell(i, inner // 3) for i in range(3)]
    row_h = max(c.height for c in cells)
    top_gap = mm.dp(8 if mm.cls != 'tall' else 10)
    head = Image.new('RGBA', (inner, label.height + top_gap + nm.height), (0, 0, 0, 0))
    head.alpha_composite(label, (inner - label.width, 0))
    head.alpha_composite(nm, (inner - nm.width, label.height + top_gap))
    body_h = head.height + 1 + cellh + 1 + mm.dp(6) + foot.height
    content = Image.new('RGBA', (inner, body_h), (0, 0, 0, 0))
    content.alpha_composite(head, (0, 0))
    y = head.height
    dd = ImageDraw.Draw(content, 'RGBA')
    dd.rectangle([0, y, inner - 1, y], fill=rule)
    y += 1
    cw = inner // 3
    for i, c in enumerate(cells):
        content.alpha_composite(c, (i * cw + (cw - c.width) // 2, y + (cellh - c.height) // 2))
        if i < 2:
            xx = (i + 1) * cw
            dd.rectangle([xx, y + mm.dp(3), xx, y + cellh - mm.dp(3)], fill=hair)
    y += cellh
    dd.rectangle([0, y, inner - 1, y], fill=rule)
    y += 1 + mm.dp(6)
    fx = (inner - foot.width) // 2
    dd.rectangle([0, y + foot.height // 2, max(0, fx - mm.dp(6)), y + foot.height // 2], fill=hair)
    dd.rectangle([fx + foot.width + mm.dp(6), y + foot.height // 2, inner - 1,
                  y + foot.height // 2], fill=hair)
    content.alpha_composite(foot, (fx, y))
    if mm.cls != 'normal':
        canvas = soft_scrim(canvas, (x0 + padx, y0 + (H - body_h) // 2,
                                x0 + W - padx, y0 + (H + body_h) // 2), light, mm)
    canvas.alpha_composite(content, (x0 + padx, y0 + (H - body_h) // 2))
    save(canvas, Image.new('RGBA', (1, 1), (0, 0, 0, 0)), (0, 0), out)


ASR = 'android/app/src/main/res/drawable-nodpi/nw_bg_next_asr.webp'

next_card('/downloads/adapt_next_2x2.png', 155, 155, 'العصر', '٠١', '٠٧', '١٢',
          'الأذان ٣:٢٣ م', ASR, 0.34, SHADE, light=True)
next_card('/downloads/adapt_next_4x2.png', 250, 110, 'العصر', '٠١', '٠٧', '١٢',
          'الأذان ٣:٢٣ م', ASR, 0.34, SHADE, light=True)
next_card('/downloads/adapt_next_4x4.png', 250, 250, 'العصر', '٠١', '٠٧', '١٢',
          'الأذان ٣:٢٣ م', ASR, 0.34, SHADE, light=True)
next_card('/downloads/adapt_next_wide.png', 420, 150, 'العصر', '٠١', '٠٧', '١٢',
          'الأذان ٣:٢٣ م', ASR, 0.34, SHADE, light=True)
next_card('/downloads/adapt_next_tall.png', 155, 310, 'العصر', '٠١', '٠٧', '١٢',
          'الأذان ٣:٢٣ م', ASR, 0.34, SHADE, light=True)


# ------------------------------------------------------- times, ayah, tasbih
RES = 'android/app/src/main/res/drawable-nodpi/'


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
    # a ruled table stretched across a tablet's width turns its leaders into
    # empty lines: the table keeps a width it can carry and is centred
    iw = min(W - 2 * padx, int(mm.h * 2.2 * S))
    padx = (W - iw) // 2
    title = ink('مَوَاقِيتُ الصَّلَاة', F(PLEXB, 10.5, mm), ink_c)
    hijri = ink('٢٠ جمادى الآخرة ١٤٤٨', F(PLEXR, 9, mm), mut)
    rows = [('الفجر', '٥:٠٤', 'ص'), ('الظهر', '١١:٤٤', 'ص'), ('العصر', '٢:٣٠', 'م'),
            ('المغرب', '٤:٤٥', 'م'), ('العشاء', '٦:١٢', 'م')]
    fname, ftime, fper = F(PLEXB, 11.5, mm), F(PLEXB, 13, mm), F(PLEXR, 8.5, mm)
    # a narrow cell cannot hold the title and the date side by side: they go on
    # two lines instead of printing over each other
    stacked = mm.cls == 'tall' or iw < mm.dp(170)
    hh = (title.height + mm.dp(2) + hijri.height) if stacked else max(title.height, hijri.height)
    body_h = H - padt - padb
    rule_h = max(1, mm.dp(1.5))
    row_h = (body_h - hh - mm.dp(6) - rule_h - mm.dp(4)) // 5
    block_h = hh + mm.dp(6) + rule_h + mm.dp(4) + row_h * 5
    top = y0 + (H - block_h) // 2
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
    for i, (nm, tm, pr) in enumerate(rows):
        cy = y + i * row_h + row_h // 2
        n, t, p = ink(nm, fname, mut), ink(tm, ftime, ink_c), ink(pr, fper, mut)
        content.alpha_composite(n, (iw - n.width, cy - n.height // 2))
        content.alpha_composite(p, (0, cy - p.height // 2))
        tx = mm.dp(14)
        content.alpha_composite(t, (tx, cy - t.height // 2))
        lx0, lx1 = tx + t.width + mm.dp(7), iw - n.width - mm.dp(13)
        if lx1 > lx0:
            d.rectangle([lx0, cy, lx1, cy], fill=mut[:3] + (90,))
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
    verse_sp = 17 if mm.cls != 'tall' else 19
    body = ink('أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ', F(RUQAA, verse_sp, mm), ink_c)
    if body.width > iw:                      # one line has to fit the cell
        k = iw / body.width
        body = body.resize((max(1, int(body.width * k)), max(1, int(body.height * k))),
                           Image.LANCZOS)
    stacked = mm.cls == 'tall' or iw < mm.dp(170)
    head_h = (head.height + mm.dp(2) + ref.height) if stacked else max(head.height, ref.height)
    foot_h = max(hij.height, city.height)
    block_h = head_h + mm.dp(10) + body.height + mm.dp(10) + foot_h
    top = y0 + (H - block_h) // 2
    content = Image.new('RGBA', (iw, block_h), (0, 0, 0, 0))
    d = ImageDraw.Draw(content, 'RGBA')
    content.alpha_composite(head, (iw - head.width, 0))
    content.alpha_composite(ref, (0, head.height + mm.dp(2) if stacked else 0))
    by = head_h + mm.dp(10)
    content.alpha_composite(body, ((iw - body.width) // 2, by))
    fy = by + body.height + mm.dp(10)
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
    dhikr = ink('سُبْحَانَ اللَّهِ', F(RUQAA, 12, mm), ink_c)
    cy = mm.dp(9)
    content.alpha_composite(dhikr, ((iw - dhikr.width) // 2, cy - dhikr.height // 2))
    chev = mm.dp(9)
    for cx in (0, iw - chev):
        d.ellipse([cx, cy - chev // 2, cx + chev, cy + chev // 2],
                  outline=mut[:3] + (130,), width=1)
    y = max(mm.dp(19), dhikr.height) + mm.dp(4)
    btn = mm.dp(24)
    box_bottom = content.height - mm.dp(16) - btn - mm.dp(4)
    d.rectangle([0, y + mm.dp(2), iw - 1, box_bottom], outline=(30, 23, 16, 0x6B), width=1)
    count = ink('٣٣', F(PLEXB, 24, mm), ink_c)
    cyy = (y + mm.dp(2) + box_bottom) // 2
    content.alpha_composite(count, ((iw - count.width) // 2, cyy - count.height // 2))
    target = ink('الهدف ٣٣', F(PLEXB, 8, mm), mut)
    tw = target.width + mm.dp(14)
    th = target.height + mm.dp(2)
    px = (iw - tw) // 2
    d.rectangle([px, y + mm.dp(2), px + tw, y + mm.dp(2) + th], fill=(251, 246, 234, 255))
    content.alpha_composite(target, (px + mm.dp(7), y + mm.dp(3)))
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


TB = RES + 'nw_bg_times.webp'
AB = RES + 'nw_bg_ayah.webp'
SB = RES + 'nw_bg_tasbih.webp'
SIZES = [(250, 110, '4x2'), (250, 250, '4x4'), (420, 150, 'wide'), (155, 310, 'tall')]
for _w, _h, _t in SIZES:
    times_card('/downloads/adapt_times_%s.png' % _t, _w, _h, TB, 0.20, WASH, light=False)
for _w, _h, _t in SIZES:
    ayah_card('/downloads/adapt_ayah_%s.png' % _t, _w, _h, AB, 0.40, WASH, light=False)
for _w, _h, _t in [(155, 155, '2x2')] + SIZES:
    tasbih_card('/downloads/adapt_tasbih_%s.png' % _t, _w, _h, SB, 0.45, SHADE)
