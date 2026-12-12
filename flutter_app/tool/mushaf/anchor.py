from PIL import Image as I
import numpy as np, json, sys
from scipy import ndimage
pg=sys.argv[1]; off=int(sys.argv[2])
path=f'/tmp/mainchk/flutter_app/assets/mushaf/{pg}.json'
d=json.load(open(path))
pr=np.array(I.open(f'/tmp/p1441/{pg}.jpg').convert('RGB')).astype(int)
sub=pr[260:4506,256:2946]
r,g,b=sub[:,:,0],sub[:,:,1],sub[:,:,2]
cream=(np.abs(r-243)<7)&(np.abs(g-230)<9)&(np.abs(b-221)<9)
lab,n=ndimage.label(cream)
sizes=ndimage.sum(cream,lab,range(1,n+1)); objs=ndimage.find_objects(lab)
discs=[]
for sz,sl in zip(sizes,objs):
    if sz is None or sl is None or sz<2500: continue
    h=sl[0].stop-sl[0].start; w=sl[1].stop-sl[1].start
    if not (60<h<110 and 95<w<150): continue
    discs.append(((sl[0].start+sl[0].stop)/2+260, (sl[1].start+sl[1].stop)/2+256))
discs.sort()
mk=sorted(d['markers'], key=lambda m:(m['y'], -m['x']))
print(pg,'discs',len(discs),'markers',len(mk))
if len(discs)!=len(mk):
    print('COUNT MISMATCH - aborting'); sys.exit(1)
kx=2691/345.0; s=4248/550.0
for m,(cy,cx) in zip(mk,discs):
    m['y']=round((cy-259-off)/s,2); m['x']=round((cx-254)/kx,2)
json.dump(d,open(path,'w'),ensure_ascii=False)
print('anchored',pg)
