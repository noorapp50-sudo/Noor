import sys, subprocess, os, glob
# usage: flip_analyze.py video label  -> prints frames, blank frames
v, label = sys.argv[1], sys.argv[2]
d = f"/tmp/frames_{label}"; os.makedirs(d, exist_ok=True)
subprocess.run(["ffmpeg","-loglevel","error","-i",v,"-vf","fps=15,scale=108:-1,format=gray",f"{d}/f%04d.pgm"],check=True)
fr = sorted(glob.glob(d+"/f*.pgm"))
def read(p):
    b=open(p,'rb').read()
    # P5 header: magic, w h, maxval
    parts=b.split(b"\n",3); w,h=map(int,parts[1].split()); return w,h,parts[3]
res=[]
for p in fr:
    w,h,px=read(p)
    srt=sorted(px[::3]); med=srt[len(srt)//2]
    ink=sum(1 for x in px if abs(x-med)>60)/len(px)
    res.append(ink)
blank=[i for i,x in enumerate(res) if x<0.004]
print(f"{label}: frames={len(res)} blank_frames(ink<0.4%)={len(blank)} max_run={max((len(list(g)) for k,g in __import__('itertools').groupby([x<0.004 for x in res]) if k),default=0)}")
open(f"out_{label}_ink.txt","w").write("\n".join(f"{i} {x:.4f}" for i,x in enumerate(res)))
