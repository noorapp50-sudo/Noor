import json, numpy as np
from PIL import Image as I
from scipy import ndimage
kx=2691/345.0; s=4248/550.0; off={'003':0,'118':94,'604':43}
api={'003':'/tmp/q3.json','118':'/tmp/q118.json','604':'/tmp/q604.json'}
def code_map(p):
    j=json.load(open(p)); verses=j.get('verses') or j['data']['verses']
    m={}
    for v in verses:
        for w in v['words']:
            if w.get('char_type_name')=='end': m[v['verse_key']]=w['code_v2']
    return m
def discs(pg):
    a=np.array(I.open(f'/tmp/p1441/{pg}.jpg').convert('RGB')).astype(int)
    r,g,b=a[:,:,0],a[:,:,1],a[:,:,2]
    cream=(np.abs(r-243)<7)&(np.abs(g-230)<9)&(np.abs(b-221)<9)
    lab,n=ndimage.label(cream); sizes=ndimage.sum(cream,lab,range(1,n+1)); objs=ndimage.find_objects(lab)
    out=[]
    for sz,sl in zip(sizes,objs):
        if sl is None or sz<2500: continue
        h=sl[0].stop-sl[0].start; w=sl[1].stop-sl[1].start
        if 60<h<110 and 95<w<150:
            out.append(((sl[1].start+sl[1].stop)/2,(sl[0].start+sl[0].stop)/2))
    return out
for pg in ('003','118','604'):
    p=f'/tmp/mainchk/flutter_app/assets/mushaf/{pg}.json'
    d=json.load(open(p)); cm=code_map(api[pg])
    W=json.load(open(f'/tmp/qws/quran-svg-elements-hafs-kfgqpc/index/by-page/{pg}.json'))['words']
    new=[]
    for (cx,cy) in discs(pg):
        x=(cx-254)/kx; y=(cy-259-off[pg])/s
        cands=[w for w in W if abs((w['box'][1]+w['box'][3])/2-y)<14 and w['box'][0]>x]
        w=min(cands,key=lambda w:w['box'][0])
        a=w['ayah_key']; c=cm.get(a)
        assert c, (pg,a)
        new.append({'a':a,'x':round(x,2),'y':round(y,2),'n':int(a.split(':')[1]),'c':c})
    new.sort(key=lambda m:(m['y'],-m['x']))
    d['markers']=new
    json.dump(d,open(p,'w'),ensure_ascii=False)
    print(pg,[m['a'] for m in new])
