from PIL import Image as I
import sys
pg=sys.argv[1]; off=int(sys.argv[2])
EXTRA={'604':[(285,592),(1415,1722),(2817,3126),(630,835),(1746,1950),(3139,3342)]}
frame=I.open('/tmp/frame1441.webp').convert('RGBA'); pr=I.open(f'/tmp/p1441/{pg}.jpg').convert('RGB')
pl=I.open(f'/tmp/mainchk/flutter_app/test/golden/goldens/mushaf_plate/print-{int(pg)}.png').convert('RGB')
s=4248/pl.height; crop=pl.resize((int(round(pl.width*s)),int(round(pl.height*s))),I.LANCZOS)
c=I.new('RGB',(3200,4751),(255,255,255)); c.paste(crop,(254,259+off))
c.paste(frame,(0,0),frame)
for a,b in EXTRA.get(pg,[]): c.paste(pr.crop((0,a,3200,b)),(0,a))
c.paste(pr.crop((0,0,3200,240)),(0,0)); c.paste(pr.crop((0,4520,3200,4751)),(0,4520))
c.save(f'/downloads/page{int(pg)}-1441.png')
c.resize((760,1128),I.LANCZOS).save(f'/tmp/s{int(pg)}.png')
print(pg,off,'ok')
