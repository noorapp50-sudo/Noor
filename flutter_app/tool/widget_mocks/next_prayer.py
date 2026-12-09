from PIL import Image, ImageDraw, ImageFont, ImageFilter

S = 4                      # px per dp
WD = 155                   # widget side in dp (2x2 cells)
W = WD * S
MARGIN = 80
CAN = W + MARGIN
CANVAS_BG = (42, 33, 24)
R = 'android/app/src/main/res/font/'
F_CAP = ImageFont.truetype(R + 'plex_bold.ttf', 8 * S)
F_NAME = ImageFont.truetype(R + 'aref_ruqaa_bold.ttf', 24 * S)
F_DIG = ImageFont.truetype(R + 'plex_bold.ttf', 21 * S)
F_UNIT = ImageFont.truetype(R + 'plex_regular.ttf', 7 * S)
F_FOOT = ImageFont.truetype(R + 'plex_bold.ttf', 8 * S)


def ink(text, font, fill):
    """The tight ink box of one RTL run, so gaps are real gaps and the tallest
    ascender is accounted for instead of a guessed line box."""
    tmp = Image.new('RGBA', (2400, 600), (0, 0, 0, 0))
    ImageDraw.Draw(tmp).text((1200, 300), text, font=font, fill=fill,
                             anchor='mm', direction='rtl', language='ar')
    bb = tmp.getbbox()
    return tmp.crop(bb)


def vgrad(w, h, stops):
    g = Image.new('L', (1, h))
    for y in range(h):
        t = y / max(1, h - 1)
        if t <= 0.45:
            a = stops[0][3] + (stops[1][3] - stops[0][3]) * (t / 0.45)
        else:
            a = stops[1][3] + (stops[2][3] - stops[1][3]) * ((t - 0.45) / 0.55)
        g.putpixel((0, y), int(a))
    return g.resize((w, h))


def widget(bg_path, ink_c, muted, rule, hair, scrim, crop_from, name, h, m, s, at, out,
           cap_gap=8):
    padx = 15 * S
    inner = W - 2 * padx

    cap = ink('الصلاة القادمة', F_CAP, muted)
    nm = ink(name, F_NAME, ink_c)
    foot = ink(at, F_FOOT, muted)

    cellh = 33 * S
    dig_imgs = [ink(t, F_DIG, ink_c) for t in (h, m, s)]
    unit_imgs = [ink(u, F_UNIT, muted) for u in ('ساعة', 'دقيقة', 'ثانية')]

    heights = [cap.height, cap_gap * S, nm.height, 4 * S, 1, cellh, 1, 6 * S, foot.height]
    H = sum(heights)
    content = Image.new('RGBA', (inner, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(content, 'RGBA')
    y = 0
    content.alpha_composite(cap, ((inner - cap.width) // 2, y)); y += heights[0]
    y += heights[1]
    content.alpha_composite(nm, ((inner - nm.width) // 2, y)); y += heights[2]
    y += heights[3]
    d.rectangle([0, y, inner - 1, y], fill=rule); y += 1
    # cells: rtl, first (hours) on the right
    cw = inner // 3
    for i in range(3):
        # hours left, minutes middle, seconds right
        ccx = i * cw + cw // 2
        dy = dig_imgs[i]
        du = unit_imgs[i]
        gap = 2 * S
        block_h = dy.height + gap + du.height
        top = y + (cellh - block_h) // 2
        content.alpha_composite(dy, (ccx - dy.width // 2, top))
        content.alpha_composite(du, (ccx - du.width // 2, top + dy.height + gap))
        if i < 2:
            xx = (i + 1) * cw
            d.rectangle([xx, y + 2 * S, xx, y + cellh - 2 * S], fill=hair)
    y += cellh
    d.rectangle([0, y, inner - 1, y], fill=rule); y += 1
    y += heights[7]
    # footer: hairlines either side of the adhan line
    fx = (inner - foot.width) // 2
    d.rectangle([0, y + foot.height // 2, fx - 6 * S, y + foot.height // 2], fill=hair)
    d.rectangle([fx + foot.width + 6 * S, y + foot.height // 2, inner - 1,
                 y + foot.height // 2], fill=hair)
    content.alpha_composite(foot, (fx, y))

    # ---- the widget
    canvas = Image.new('RGBA', (CAN, CAN), CANVAS_BG + (255,))
    sh = Image.new('RGBA', (CAN, CAN), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle(
        [(CAN - W) // 2, (CAN - W) // 2 + 5 * S, (CAN + W) // 2, (CAN + W) // 2 + 5 * S],
        radius=9 * S, fill=(0, 0, 0, 120))
    canvas = Image.alpha_composite(canvas, sh.filter(ImageFilter.GaussianBlur(6 * S)))

    src = Image.open(bg_path).convert('RGB')
    src = src.resize((W, int(src.height * W / src.width)), Image.LANCZOS)
    top = int(crop_from * (src.height - W))
    tile = src.crop((0, top, W, top + W))
    a = vgrad(W, W, scrim).convert('L')
    tile = Image.composite(Image.new('RGB', (W, W), scrim[0][:3]), tile, a)
    mask = Image.new('L', (W, W), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, W - 1, W - 1], radius=9 * S, fill=255)
    layer = Image.new('RGBA', (CAN, CAN), (0, 0, 0, 0))
    layer.paste(tile, ((CAN - W) // 2, (CAN - W) // 2), mask)
    canvas = Image.alpha_composite(canvas, layer)

    x0 = y0 = (CAN - W) // 2
    d = ImageDraw.Draw(canvas, 'RGBA')
    d.rounded_rectangle([x0, y0, x0 + W - 1, y0 + W - 1], radius=9 * S,
                        outline=(30, 23, 16, 40) if ink_c[0] < 128 else (251, 246, 234, 51),
                        width=1 * S)
    content.putalpha(content.getchannel('A'))
    canvas.alpha_composite(content, (x0 + padx, y0 + (W - H) // 2))
    canvas.convert('RGB').save(out)
    print('wrote', out, 'block', H // S, 'dp of', WD)


DARK = dict(ink_c=(30, 23, 16, 255), muted=(111, 99, 80, 255),
            rule=(30, 23, 16, 77), hair=(30, 23, 16, 41))
LIGHT = dict(ink_c=(251, 246, 234, 255), muted=(228, 213, 188, 255),
             rule=(251, 246, 234, 102), hair=(251, 246, 234, 61))
WASH = [(251, 246, 234, 0x4D), (251, 246, 234, 0x66), (251, 246, 234, 0x99)]
SHADE = [(0, 0, 0, 0x33), (0, 0, 0, 0x59), (0, 0, 0, 0x4D)]

widget('assets/images/adhan/p15_02.png', crop_from=0.34, scrim=WASH, name='الفجر',
       h='٠٦', m='٥٦', s='٠٣', at='الأذان ٥:١٢ ص',
       out='/downloads/widget_next_fajr.png', **DARK)
widget('assets/images/adhan/p15_05.png', crop_from=0.30, scrim=WASH, name='الظهر',
       h='٠٢', m='١٤', s='٤٠', at='الأذان ١٢:٠٤ م',
       out='/downloads/widget_next_dhuhr.png', **DARK)
widget('assets/images/adhan/p15_07.png', crop_from=0.34, scrim=SHADE, name='العصر',
       h='٠١', m='٠٧', s='١٢', at='الأذان ٣:٢٣ م',
       out='/downloads/widget_next_asr.png', **LIGHT)
widget('assets/images/adhan/p15_10.png', crop_from=0.34, scrim=SHADE, name='المغرب',
       h='٠٠', m='٤٢', s='٥٥', at='الأذان ٤:٤٥ م',
       out='/downloads/widget_next_maghrib.png', **LIGHT)
widget('assets/images/adhan/p15_13.png', crop_from=0.35, scrim=SHADE, name='العشاء',
       h='٠٣', m='١٨', s='٠٩', at='الأذان ٦:٥٣ م',
       out='/downloads/widget_next_isha.png', **LIGHT)
