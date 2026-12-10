"""Every cell size, both device classes, all four widgets.

The launcher hands a widget a rectangle in dp, so the honest sweep is over the
dp rectangle, not over a handful of named sizes. This renders each widget at
every cell count a launcher can give it, on a phone and on a tablet, and lays
the results out on one sheet per widget so a whole class can be read at once.

    cd flutter_app && python3 tool/widget_mocks/sweep.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import adaptive as A
from PIL import Image, ImageDraw, ImageFont

OUT = '/downloads/wsweep'
os.makedirs(OUT, exist_ok=True)

# Each widget's declared minimum, from res/xml/widget_*_info.xml, decides where
# the sweep starts: that is the smallest box a launcher will hand it.
MIN_DP = {'next': (110, 110), 'tasbih': (110, 110), 'ayah': (250, 110), 'times': (250, 110)}
CELLS = {'phone': range(1, 6), 'tablet': range(1, 7)}
CARDS = {
    'next': lambda p, w, h: A.next_card(p, w, h, 'العصر', '٠١', '٠٧', '١٢',
                                       'الأذان ٣:٢٣ م', A.ASR, 0.66, A.SHADE,
                                       light=True),
    'times': lambda p, w, h: A.times_card(p, w, h, A.TB, 0.55, A.SHADE, light=True),
    'ayah': lambda p, w, h: A.ayah_card(p, w, h, A.AB, 0.40, A.WASH, light=False),
    'tasbih': lambda p, w, h: A.tasbih_card(p, w, h, A.SB, 0.45, A.SHADE),
}


def edge_ink(path):
    """Share of drawn pixels sitting on the outermost 2 px: content that runs
    into the card's own edge instead of keeping its padding."""
    im = Image.open(path).convert('RGB')
    w, h = im.size
    px = im.load()
    border = 0
    for x in range(w):
        for y in (0, 1, h - 2, h - 1):
            if px[x, y] != px[0, 0]:
                border += 1
    for y in range(h):
        for x in (0, 1, w - 2, w - 1):
            if px[x, y] != px[0, 0]:
                border += 1
    return border / float(2 * (w + h))


def sheet(dev, card, tiles, path):
    tw = 260
    pad, lab = 10, 22
    cols = 5
    rows = (len(tiles) + cols - 1) // cols
    ims = []
    for (cw, ch, p) in tiles:
        im = Image.open(p).convert('RGB')
        scale = tw / float(im.width)
        im = im.resize((tw, max(1, int(im.height * scale))), Image.LANCZOS)
        ims.append((cw, ch, im))
    rowh = max(im.height for _, _, im in ims) + lab
    out = Image.new('RGB', (cols * (tw + pad) + pad, rows * (rowh + pad) + pad),
                    (42, 33, 24))
    d = ImageDraw.Draw(out)
    f = ImageFont.truetype(A.R + A.PLEXB, 13)
    for i, (cw, ch, im) in enumerate(ims):
        cx = pad + (i % cols) * (tw + pad)
        cy = pad + (i // cols) * (rowh + pad)
        out.paste(im, (cx, cy))
        d.text((cx + tw / 2, cy + im.height + 4), '%dx%d' % (cw, ch),
               font=f, fill=(228, 213, 188), anchor='ma')
    out.save(path)


report = []
total = 0
for dev, cells in CELLS.items():
    for card, draw in CARDS.items():
        tiles = []
        mnw, mnh = MIN_DP[card]
        for cw in cells:
            for ch in cells:
                w = A.cells_dp(cw, A.CELL[dev])
                h = A.cells_dp(ch, A.CELL[dev])
                if w < mnw or h < mnh:
                    continue
                p = '%s/%s_%s_%dx%d.png' % (OUT, dev, card, cw, ch)
                draw(p, w, h)
                total += 1
                e = edge_ink(p)
                if e > 0.02:
                    report.append((dev, card, cw, ch, w, h, e))
                tiles.append((cw, ch, p))
        sheet(dev, card, tiles, '%s/sheet_%s_%s.png' % (OUT, dev, card))

print('edge-ink suspects:')
for r in report:
    print('  %-6s %-6s %dx%d  %dx%ddp  %.3f' % r)
print('%d renders' % total)
