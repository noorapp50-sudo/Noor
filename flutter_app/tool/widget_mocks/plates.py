"""Bake the widget background plates: photograph + the tint/veil that the
widget's type needs, with no text drawn. These are the PNGs that ship in
res/drawable-nodpi and that the RemoteViews draw behind the text."""
from PIL import Image, ImageDraw, ImageFilter

S = 4
OUT = 'android/app/src/main/res/drawable-nodpi/'

INK_D = (30, 23, 16, 255)
INK_L = (251, 246, 234, 255)
WASH = [(251, 246, 234, 0x4D), (251, 246, 234, 0x66), (251, 246, 234, 0x99)]
SHADE = [(0, 0, 0, 0x33), (0, 0, 0, 0x59), (0, 0, 0, 0x4D)]
TIMES_WASH = [(251, 246, 234, 0x2E), (251, 246, 234, 0x3D), (251, 246, 234, 0x5C)]


def vgrad(w, h, stops):
    g = Image.new('L', (1, h))
    for y in range(h):
        t = y / max(1, h - 1)
        a = (stops[0][3] + (stops[1][3] - stops[0][3]) * (t / 0.45)) if t <= 0.45 \
            else (stops[1][3] + (stops[2][3] - stops[1][3]) * ((t - 0.45) / 0.55))
        g.putpixel((0, y), int(a))
    return g.resize((w, h))


def plate(bg, w, h, scrim, out, foot_veil=0, mid_veil=0):
    src = Image.open(bg).convert('RGB')
    src = src.resize((w, int(src.height * w / src.width)), Image.LANCZOS)
    top = max(0, (src.height - h) // 2)
    tile = src.crop((0, top, w, min(src.height, top + h)))
    if tile.height < h:
        tile = tile.resize((w, h), Image.LANCZOS)
    a = vgrad(w, h, scrim).convert('L')
    tile = Image.composite(Image.new('RGB', (w, h), scrim[0][:3]), tile, a).convert('RGBA')
    if foot_veil:
        vh = int(h * 0.42)
        prof = Image.new('L', (1, vh))
        for y in range(vh):
            prof.putpixel((0, y), int(foot_veil * ((y / max(1, vh - 1)) ** 1.7)))
        ve = Image.new('RGBA', (w, vh), (251, 246, 234, 255))
        ve.putalpha(prof.resize((w, vh)))
        tile.alpha_composite(ve, (0, h - vh))
    if mid_veil:
        vh = int(h * 0.62)
        prof = Image.new('L', (1, vh))
        for y in range(vh):
            t = y / max(1, vh - 1)
            prof.putpixel((0, y), int(mid_veil * (1 - abs(2 * t - 1)) ** 0.65))
        ve = Image.new('RGBA', (w, vh), (251, 246, 234, 255))
        ve.putalpha(prof.resize((w, vh)))
        tile.alpha_composite(ve, (0, (h - vh) // 2))
    tile.convert('RGB').save(OUT + out, optimize=True)
    print('wrote', out, tile.size)


SQ = 620
WIDE = (1000, 440)
for key, bg, scrim in (
        ('fajr', '/downloads/widget_bg_fajr_graded.png', WASH),
        ('dhuhr', '/downloads/widget_bg_dhuhr_v2.png', SHADE),
        ('asr', '/downloads/widget_bg_asr_v2.png', WASH),
        ('maghrib', '/downloads/widget_bg_maghrib_v2.png', SHADE),
        ('isha', '/downloads/widget_bg_isha_v2.png', SHADE)):
    plate(bg, SQ, SQ, scrim, f'nw_bg_next_{key}.png')
plate('/downloads/widget_bg_times_v3.png', WIDE[0], WIDE[1], TIMES_WASH,
      'nw_bg_times.png', foot_veil=118)
plate('/downloads/widget_bg_ayah_v2.png', WIDE[0], WIDE[1], WASH,
      'nw_bg_ayah.png', mid_veil=132)
plate('/downloads/widget_bg_tasbih_v2.png', SQ, SQ, SHADE, 'nw_bg_tasbih.png')
