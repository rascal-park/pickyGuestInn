import re,sys,json
import numpy as np
from PIL import Image
from collections import deque
import os; R=os.path.abspath(os.path.dirname(os.path.abspath(__file__))+'/../../..')+'/'
rows={}
for s,c,i,n in re.findall(r'^\| ([RC]\d+) \| (\d) \| `(\w+)` \| ([^|]+) \|',open(R+'docs/art/05_EFFECT_ICON_REQUESTS.md').read(),re.M): rows.setdefault(s,[]).append((i,n.strip()))
def load(s): return np.asarray(Image.open(f"{R}assets/incoming/{'relic' if s[0]=='R' else 'card'}-dot/{s}.png").convert('RGB')).astype(int)
def bgmask(a):
    bg=np.median(a[:40].reshape(-1,3),0); d=np.abs(a-bg).sum(2); return bg,d
def pitch(a,m,ax):
    g=np.abs(np.diff(a,axis=ax)).sum(2); g=np.minimum(g,200)*1.0
    mm=m[1:]|m[:-1] if ax==0 else m[:,1:]|m[:,:-1]
    p=(g*mm).sum(1-ax); n=len(p); p=p-np.convolve(p,np.ones(41)/41,'same')
    best=[]
    x=np.arange(n)+1
    for P in np.arange(8,32,.02):
        z=(p*np.exp(-2j*np.pi*x/P)).sum(); best.append((abs(z),P,np.angle(z)))
    b=max(best); off=(-b[2]/(2*np.pi)*b[1])%b[1]
    # ratio versus second harmonic candidates
    return b[1],off,b[0]/(np.abs(p).sum()+1e-9)
def boxes(s):
    a=load(s); bg,d=bgmask(a); H,W,_=a.shape; m=d>150; out=[]
    m[1200:1345,2395:2530]&=(np.abs(a[1200:1345,2395:2530]-bg).max(2)>150)       # the sparkle
    n=len(rows[s])
    # columns split by empties per row half
    prof=m.sum(1); mid=int(np.argmin(np.convolve(prof,np.ones(9),'same')[600:900])+600)
    for r,(y0,y1) in enumerate(((0,mid),(mid,H))):
        p=m[y0:y1].sum(0)>3; runs=[]; x=0
        while x<W:
            if p[x]:
                e=x
                while e<W and p[e:e+25].any(): e+=1
                runs.append([x,e]); x=e
            else: x+=1
        k=min(3,n-r*3)
        while len(runs)>k and k>0:
            gaps=[runs[i+1][0]-runs[i][1] for i in range(len(runs)-1)]; i=int(np.argmin(gaps)); runs[i][1]=runs[i+1][1]; runs.pop(i+1)
        for x0,x1 in runs[:max(k,0)]:
            q=np.where(m[y0:y1,x0:x1].sum(1)>1)[0]; out.append((x0,y0+q[0],x1,y0+q[-1]+1))
    return a,bg,d,m,out
if __name__=='__main__':
    for s in rows:
        a,bg,d,m,bs=boxes(s)
        print(s,bg.astype(int).tolist(),len(bs),len(rows[s]))
        for (i,n),(x0,y0,x1,y1) in zip(rows[s],bs):
            c=a[y0:y1,x0:x1];k=m[y0:y1,x0:x1]; px=pitch(c,k,1); py=pitch(c,k,0)
            print(f'  {i:12} box {x0,y0,x1-x0,y1-y0} px {px[0]:.2f} q{px[2]:.2f} py {py[0]:.2f} q{py[2]:.2f} -> {(x1-x0)/px[0]:.0f}x{(y1-y0)/py[0]:.0f}')
