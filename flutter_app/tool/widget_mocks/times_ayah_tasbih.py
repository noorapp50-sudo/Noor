from PIL import Image, ImageDraw, ImageFont, ImageFilter

S = 4
R = 'android/app/src/main/res/font/'
def F(name, sp): return ImageFont.truetype(R + name, int(sp * S))

PLEXB, PLEXR, RUQAA = 'plex_bold.ttf', 'plex_regular.ttf', 'aref_ruqaa_bold.ttf'

INK_D = (30, 23, 16, 255)
INK_L = (251, 246, 234, 255)
MUT_D = (111, 99, 80, 255)
MUT_L = (228, 213, 188, 255)
TIME_D = (58, 46, 34, 255)
TIME_L = (251, 246, 234, 255)


def ink(text, font, fill):
    tmp = Image.new('RGBA', (2600, 700), (0, 0, 0, 0))
    ImageDraw.Draw(tmp).text((1300, 350), text, font=font, fill=fill,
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


def frame(bg, wdp, hdp, scrim, crop_from):
    W, H = wdp * S, hdp * S
    CANW, CANH = W + 80, H + 80
    canvas = Image.new('RGBA', (CANW, CANH), (42, 33, 24, 255))
    sh = Image.new('RGBA', (CANW, CANH), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle([40, 45, 40 + W, 45 + H], radius=9 * S, fill=(0, 0, 0, 120))
    canvas = Image.alpha_composite(canvas, sh.filter(ImageFilter.GaussianBlur(6 * S)))
    src = Image.open(bg).convert('RGB')
    src = src.resize((W, int(src.height * W / src.width)), Image.LANCZOS)
    top = int(crop_from * (src.height - H)) if src.height > H else 0
    tile = src.crop((0, top, W, min(src.height, top + H)))
    if tile.height < H:
        tile = tile.resize((W, H), Image.LANCZOS)
    a = vgrad(W, H, scrim).convert('L')
    tile = Image.composite(Image.new('RGB', (W, H), scrim[0][:3]), tile, a)
    mask = Image.new('L', (W, H), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, W - 1, H - 1], radius=9 * S, fill=255)
    layer = Image.new('RGBA', (CANW, CANH), (0, 0, 0, 0))
    layer.paste(tile, (40, 40), mask)
    canvas = Image.alpha_composite(canvas, layer)
    d = ImageDraw.Draw(canvas, 'RGBA')
    d.rounded_rectangle([40, 40, 40 + W - 1, 40 + H - 1], radius=9 * S,
                        outline=(30, 23, 16, 40), width=1 * S)
    return canvas, (40, 40), (W, H)


def save(canvas, content, at, out):
    canvas.alpha_composite(content, at)
    canvas.convert('RGB').save(out)
    print('wrote', out)


WASH = [(251, 246, 234, 0x4D), (251, 246, 234, 0x66), (251, 246, 234, 0x99)]
SHADE = [(0, 0, 0, 0x33), (0, 0, 0, 0x59), (0, 0, 0, 0x4D)]

# ---------------- times: 250x110dp, the whole day -------------------------
def times(bg, crop_from, scrim, ink_c, mut, tcol, out, foot_veil=None):
    wdp, hdp = 250, 110
    canvas, (x0, y0), (W, H) = frame(bg, wdp, hdp, scrim, crop_from)
    padx, padt, padb = 14 * S, 11 * S, 12 * S
    iw = W - 2 * padx
    title = ink('مَوَاقِيتُ الصَّلَاة', F(PLEXB, 10.5), ink_c)
    hijri = ink('٢٠ جمادى الآخرة ١٤٤٨', F(PLEXR, 9), mut)
    hh = max(title.height, hijri.height)
    rows = [('الفجر', '٥:٠٤', 'ص'), ('الظهر', '١١:٤٤', 'ص'), ('العصر', '٢:٣٠', 'م'),
            ('المغرب', '٤:٤٥', 'م'), ('العشاء', '٦:١٢', 'م')]
    fname, ftime, fper = F(PLEXB, 11.5), F(PLEXB, 13), F(PLEXR, 8.5)
    content = Image.new('RGBA', (iw, H - padt - padb), (0, 0, 0, 0))
    d = ImageDraw.Draw(content, 'RGBA')
    content.alpha_composite(title, (iw - title.width, (hh - title.height) // 2))
    content.alpha_composite(hijri, (0, (hh - hijri.height) // 2))
    y = hh + 6 * S
    d.rectangle([0, y, iw - 1, y + 2 * S - 1], fill=ink_c)
    y += 2 * S + 2 * S
    rh = (content.height - y) // 5
    for i, (nm, tm, pr) in enumerate(rows):
        cy = y + i * rh + rh // 2
        n = ink(nm, fname, mut)
        t = ink(tm, ftime, tcol)
        p = ink(pr, fper, mut)
        content.alpha_composite(n, (iw - n.width, cy - n.height // 2))
        content.alpha_composite(p, (0, cy - p.height // 2))
        tx = 11 * S + 3 * S
        content.alpha_composite(t, (tx, cy - t.height // 2))
        ly = cy
        d.rectangle([tx + t.width + 7 * S, ly, iw - n.width - 7 * S - 6 * S, ly], fill=mut[:3] + (90,))
    if foot_veil:
        # the last rows of the list sit over the rooftops; a pale veil that
        # fades upward clears them without touching the sky above
        vh = int(H * 0.42)
        prof = Image.new('L', (1, vh))
        for _y in range(vh):
            _t = _y / max(1, vh - 1)
            prof.putpixel((0, _y), int(foot_veil * (_t ** 1.7)))
        ve = Image.new('RGBA', (W, vh), (251, 246, 234, 255))
        ve.putalpha(prof.resize((W, vh)))
        canvas.alpha_composite(ve, (x0, y0 + H - vh))
    save(canvas, content, (x0 + padx, y0 + padt), out)


# ---------------- ayah: 250x110dp -----------------------------------------
def ayah(bg, crop_from, scrim, ink_c, mut, out):
    wdp, hdp = 250, 110
    canvas, (x0, y0), (W, H) = frame(bg, wdp, hdp, scrim, crop_from)
    padx, padt, padb = 16 * S, 13 * S, 12 * S
    iw = W - 2 * padx
    # every label carries full ink, not the muted tone: at 9sp over pale
    # marble the muted tone disappeared
    head = ink('آيَةُ اليَوم', F(PLEXB, 9), ink_c)
    ref = ink('الأحزاب ٥٦', F(PLEXB, 9), ink_c)
    body = ink('أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ', F(RUQAA, 17), ink_c)
    hij = ink('٢٠ جمادى الآخرة ١٤٤٨', F(PLEXB, 9), ink_c)
    city = ink('القاهرة', F(PLEXB, 9), ink_c)
    content = Image.new('RGBA', (iw, H - padt - padb), (0, 0, 0, 0))
    d = ImageDraw.Draw(content, 'RGBA')
    content.alpha_composite(head, (iw - head.width, 0))
    content.alpha_composite(ref, (0, 0))
    bh = body.height
    bx, by = (iw - body.width) // 2, (content.height - bh) // 2 - 2 * S
    # a pale veil that fades in and out vertically across the verse band, so
    # the calligraphy clears the skyline without leaving a visible box edge
    band_h = bh + 34 * S
    prof = Image.new('L', (1, band_h))
    for _y in range(band_h):
        _t = _y / max(1, band_h - 1)
        prof.putpixel((0, _y), int(132 * (1 - abs(2 * _t - 1)) ** 0.65))
    veil = Image.new('RGBA', (W, band_h), (251, 246, 234, 255))
    veil.putalpha(prof.resize((W, band_h)))
    canvas.alpha_composite(veil, (x0, y0 + padt + by - 17 * S))
    content.alpha_composite(body, (bx, by))
    fy = content.height - hij.height
    content.alpha_composite(hij, (iw - hij.width, fy))
    content.alpha_composite(city, (0, fy))
    ly = fy + hij.height // 2
    d.rectangle([city.width + 7 * S, ly, iw - hij.width - 7 * S, ly], fill=mut[:3] + (90,))
    save(canvas, content, (x0 + padx, y0 + padt), out)


# ---------------- tasbih: 155x155dp ---------------------------------------
def tasbih(bg, crop_from, scrim, ink_c, mut, out, btn_ink=None, btn_round=False):
    wdp = hdp = 155
    canvas, (x0, y0), (W, H) = frame(bg, wdp, hdp, scrim, crop_from)
    padx, padt, padb = 15 * S, 11 * S, 10 * S
    iw = W - 2 * padx
    btn_h, gap = 27 * S, 6 * S
    body_h = H - padt - padb - btn_h - gap
    dhikr = ink('سُبْحَانَ اللَّهِ', F(RUQAA, 15), ink_c)
    count = ink('٣٣', F(PLEXB, 42), ink_c)
    target = ink('الهدف ٣٣', F(PLEXB, 8), mut)
    content = Image.new('RGBA', (iw, body_h), (0, 0, 0, 0))
    d = ImageDraw.Draw(content, 'RGBA')
    content.alpha_composite(dhikr, ((iw - dhikr.width) // 2, 0))
    chev = 19 * S
    for side, cx in ((0, 0), (1, iw - chev)):
        d.ellipse([cx, 0, cx + chev - 1, chev - 1], outline=mut[:3] + (130,), width=1 * S)
        mx, my = cx + chev // 2, chev // 2
        w = 3 * S
        tipx = mx - w // 2 if side == 0 else mx + w // 2
        backx = tipx + w if side == 0 else tipx - w
        d.line([(backx, my - w), (tipx, my), (backx, my + w)],
               fill=mut[:3] + (220,), width=1 * S, joint='curve')
    cy = body_h // 2 + 4 * S
    content.alpha_composite(count, ((iw - count.width) // 2, cy - count.height // 2))
    chip_h = target.height + 2 * S
    cw = target.width + 14 * S
    bx, by = (iw - cw) // 2, cy + count.height // 2 + 3 * S
    d.rounded_rectangle([bx, by, bx + cw, by + chip_h], radius=chip_h // 2,
                        outline=mut[:3] + (110,), width=1 * S)
    content.alpha_composite(target, (bx + 7 * S, by + 1 * S))
    save(canvas, content, (x0 + padx, y0 + padt), out) if False else None
    canvas.alpha_composite(content, (x0 + padx, y0 + padt))
    # the «سبّح» row: id add, 27dp, full width, on the nw_go rectangle
    bx0, by0 = x0 + padx, y0 + padt + body_h + gap
    btn = Image.new('RGBA', (iw, btn_h), (0, 0, 0, 0))
    if btn_round:
        ImageDraw.Draw(btn, 'RGBA').rounded_rectangle(
            [0, 0, iw - 1, btn_h - 1], radius=8 * S, fill=(30, 23, 16, 150),
            outline=(251, 246, 234, 70), width=1 * S)
    else:
        ImageDraw.Draw(btn, 'RGBA').rectangle(
            [0, 0, iw - 1, btn_h - 1], fill=(30, 23, 16, 10),
            outline=(30, 23, 16, 140), width=1 * S)
    canvas.alpha_composite(btn, (bx0, by0))
    word = ink('سبّح', F(PLEXB, 12), btn_ink or ink_c)
    canvas.alpha_composite(word, (bx0 + (iw - word.width) // 2,
                                  by0 + (btn_h - word.height) // 2))
    canvas.convert('RGB').save(out)
    print('wrote', out)


tasbih("/downloads/widget_bg_tasbih_v2.png", 0.50, SHADE, INK_L, MUT_L,
       '/downloads/widget_tasbih.png')
tasbih("/downloads/widget_bg_tasbih_v2.png", 0.50, SHADE, INK_L, MUT_L,
       '/downloads/widget_tasbih_proposed.png', btn_round=True)

# ---------------- the two wide widgets -------------------------------------
import numpy as _np


def _lum(p):
    a = _np.asarray(Image.open(p).convert('RGB'), float) / 255.0
    return float((0.299 * a[..., 0] + 0.587 * a[..., 1] + 0.114 * a[..., 2]).mean())


for _bg, _out, _kind in (
        ('/downloads/widget_bg_times_v3.png', '/downloads/widget_times_v3.png', 'times'),
        ('/downloads/widget_bg_ayah_v2.png', '/downloads/widget_ayah_v2.png', 'ayah')):
    _L = _lum(_bg)
    # the times widget carries five rows of small type across the frame, so it
    # goes to dark ink as soon as the scene is not clearly dark
    _cut = 0.45 if _kind == 'times' else 0.55
    _ink = INK_D if _L > _cut else INK_L
    _mut = MUT_D if _L > _cut else MUT_L
    _scrim = WASH if _L > _cut else SHADE
    print(_kind, 'lum', round(_L, 3), 'ink', 'dark' if _L > _cut else 'light')
    if _kind == 'times':
        # a light wash only: the rows of type carry themselves on dark ink, and
        # the city underneath should still be visible
        _t = [(251, 246, 234, 0x2E), (251, 246, 234, 0x3D), (251, 246, 234, 0x5C)]
        # framed from the top of the plate so the last row lands on sky
        times(_bg, 0.0, _t if _L > _cut else _scrim, _ink, _mut, _ink, _out,
              foot_veil=118 if _L > _cut else None)
    else:
        ayah(_bg, 0.50, _scrim, _ink, _mut, _out)
