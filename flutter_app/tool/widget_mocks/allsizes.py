"""One sheet per widget type: every cell size it can be given, phone and tablet,
smallest first, each tile labelled with its cells and its dp rectangle."""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from PIL import Image, ImageDraw, ImageFont

OUT = '/downloads/wsweep'
FONT = '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
CARD = {'next': 'NextPrayer', 'times': 'PrayerTimes', 'ayah': 'Ayah', 'tasbih': 'Tasbih'}
MIN_DP = {'next': (110, 110), 'tasbih': (110, 110), 'ayah': (250, 110), 'times': (250, 110)}
CELL = {'phone': 73, 'tablet': 96}
MAXN = {'phone': 5, 'tablet': 6}
TILE = 280          # the box each card is fitted into
CAP = 30            # caption strip under each card
PAD = 18
BG = (26, 26, 28, 255)
INK = (232, 222, 205, 255)
DIM = (150, 142, 130, 255)


def cells_dp(n, cell):
    return n * cell - 16


def tiles(card):
    out = []
    for dev in ('phone', 'tablet'):
        mnw, mnh = MIN_DP[card]
        for cw in range(2, MAXN[dev] + 1):
            for ch in range(2, MAXN[dev] + 1):
                w, h = cells_dp(cw, CELL[dev]), cells_dp(ch, CELL[dev])
                if w < mnw or h < mnh:
                    continue
                p = '%s/%s_%s_%dx%d.png' % (OUT, dev, card, cw, ch)
                if os.path.exists(p):
                    out.append((w * h, dev, cw, ch, w, h, p))
    out.sort()
    return out


def sheet(card):
    ts = tiles(card)
    cols = 5
    rows = (len(ts) + cols - 1) // cols
    W = cols * (TILE + PAD) + PAD
    H = rows * (TILE + CAP + PAD) + PAD + 60
    im = Image.new('RGBA', (W, H), BG)
    d = ImageDraw.Draw(im)
    f = ImageFont.truetype(FONT, 17)
    ft = ImageFont.truetype(FONT, 26)
    d.text((PAD, 18), '%s widget: every size, phone and tablet, smallest first'
           % CARD[card], font=ft, fill=INK)
    for i, (_, dev, cw, ch, w, h, p) in enumerate(ts):
        cx = PAD + (i % cols) * (TILE + PAD)
        cy = 60 + PAD + (i // cols) * (TILE + CAP + PAD)
        src = Image.open(p).convert('RGBA')
        s = min(TILE / src.width, TILE / src.height)
        t = src.resize((max(1, int(src.width * s)), max(1, int(src.height * s))), Image.LANCZOS)
        im.alpha_composite(t, (cx + (TILE - t.width) // 2, cy + (TILE - t.height) // 2))
        d.text((cx + TILE // 2, cy + TILE + 4), '%s %dx%d' % (dev, cw, ch),
               font=f, fill=INK, anchor='ma')
        d.text((cx + TILE // 2, cy + TILE + 4 + 20), '%dx%d dp' % (w, h),
               font=f, fill=DIM, anchor='ma')
    out = '/downloads/widget_all_%s.png' % card
    im.convert('RGB').save(out)
    print(out, im.size, len(ts), 'sizes')


for c in ('next', 'times', 'ayah', 'tasbih'):
    sheet(c)
