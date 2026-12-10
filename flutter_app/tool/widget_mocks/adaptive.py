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
        # One group on the left: the three cells, their labels, complete dividers
        # and the adhan line under them. The name keeps a column on the right,
        # and the gap between the two is a fixed gap, not a hole left over.
        padx = mm.dp(22)
        colw = int(W * 0.32)
        gap = mm.dp(26)
        lw = W - 2 * padx - colw - gap
        cwid = max(max(dig[i].width, unit[i].width) for i in range(3))
        cells = [cell(i, cwid) for i in range(3)]
        cw = lw // 3
        row_h = max(c.height for c in cells)
        rule_h = mm.dp(8)
        grp_h = row_h + 1 + rule_h + foot.height
        grp = Image.new('RGBA', (cw * 3, grp_h), (0, 0, 0, 0))
        gd = ImageDraw.Draw(grp, 'RGBA')
        for i, c in enumerate(cells):
            grp.alpha_composite(c, (i * cw + (cw - c.width) // 2, (row_h - c.height) // 2))
        for i in (1, 2):                      # both dividers, full row height
            gd.rectangle([i * cw, 0, i * cw, row_h - 1], fill=hair)
        gd.rectangle([0, row_h, cw * 3 - 1, row_h], fill=rule)
        grp.alpha_composite(foot, ((cw * 3 - foot.width) // 2, row_h + 1 + rule_h))

        text_h = label.height + mm.dp(8) + nm.height
        text = Image.new('RGBA', (colw, text_h), (0, 0, 0, 0))
        text.alpha_composite(label, (colw - label.width, 0))
        text.alpha_composite(nm, (colw - nm.width, label.height + mm.dp(8)))

        pp = mm.dp(10)
        canvas = plate(canvas, (x0 + padx - pp, y0 + (H - grp_h) // 2 - pp,
                                x0 + padx + cw * 3 + pp, y0 + (H + grp_h) // 2 + pp),
                       light, mm.dp(10))
        canvas.alpha_composite(grp, (x0 + padx, y0 + (H - grp_h) // 2))
        canvas.alpha_composite(text, (x0 + W - padx - colw, y0 + (H - text_h) // 2))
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
        pp = mm.dp(10)
        canvas = plate(canvas, (x0 + padx - pp, y0 + (H - body_h) // 2 - pp,
                                x0 + W - padx + pp, y0 + (H + body_h) // 2 + pp),
                       light, mm.dp(10))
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
