# -*- coding: utf-8 -*-
# 받은 시트 → 한 마리씩 배경 제거, 한 배율 Nearest 축소, 자체 팔레트 48색. 그림은 새로 그리지 않는다.
import sys,os,json,numpy as np; from PIL import Image
H0=os.path.dirname(os.path.abspath(__file__)); ROOT=os.path.dirname(H0); sys.path[:0]=[ROOT,H0]
from data import R; from pal import pack,palette,snap
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from clean import opened
F=json.load(open(sys.argv[1])); OUT=sys.argv[2]; os.makedirs(OUT,exist_ok=True)
N4=((0,1),(0,-1),(1,0),(-1,0))
def sh(m,y,x): p=np.pad(m,1); return p[1+y:1+y+m.shape[0],1+x:1+x+m.shape[1]]
def grow(m): return m|sh(m,0,1)|sh(m,0,-1)|sh(m,1,0)|sh(m,-1,0)
def label(m):
    lab=np.zeros(m.shape,int); k=0; H,W=m.shape; P=m.tolist(); out=[]
    for y0,x0 in np.argwhere(m):
        if lab[y0,x0]: continue
        k+=1; st=[(y0,x0)]; lab[y0,x0]=k; c=[]
        while st:
            y,x=st.pop(); c.append((y,x))
            for u in(y-1,y,y+1):
                for v in(x-1,x,x+1):
                    if 0<=u<H and 0<=v<W and P[u][v] and not lab[u,v]: lab[u,v]=k; st.append((u,v))
        out.append(np.array(c))
    return out
def key(im,mag):
    a=im.astype(int); r,g,b=a[...,0],a[...,1],a[...,2]
    k=np.minimum(r,b)-g if mag else g-np.maximum(r,b)
    bg=k>128
    soft=(k>48)&((np.minimum(r,b)>150)|(k>90)) if mag else (k>62)   # 번짐: 배경과 이어진 곳만
    for _ in range(60):
        n=bg|(grow(bg)&soft)
        if (n==bg).all(): break
        bg=n
    rim=bg.copy()
    for _ in range(2): rim=grow(rim)
    o=a.copy(); e=np.clip(k,0,None)*(rim&~bg)*(k>10)
    if mag: o[...,0]-=e; o[...,2]-=e
    else: o[...,1]-=e
    return np.dstack([np.clip(o,0,255),np.where(bg,0,255)]).astype(np.uint8)
G=[[0,1,2,3,5],[7,8,10,12,13],[4,6,9,11,14]]; B=[r for r in R if r[6]]
def figs(name,cols,rows,mag,n):
    A=key(opened(F,name),mag); H,W=A.shape[:2]; res={}
    ye=[0,190,379,569,756] if rows==4 else [0,250,503,756]; xe=np.linspace(0,W,cols+1)
    cs=label(A[...,3]>0); big=[c for c in cs if len(c)>1500]; 
    cell=lambda c:(int(np.clip(np.searchsorted(ye,(c[:,0].min()+c[:,0].max())/2)-1,0,rows-1)),int(np.clip((c[:,1].min()+c[:,1].max())/2//(W/cols),0,cols-1)))
    own={}
    for c in big: own.setdefault(cell(c),[]).append(c)
    ctr={q:np.concatenate(v) for q,v in own.items()}
    for c in cs:
        if len(c)>1500: continue
        if len(c)<6: continue
        m=c.mean(0); d=sorted((np.abs(v[::7]-m).sum(1).min(),q) for q,v in ctr.items())
        if d and d[0][0]<45: own[d[0][1]].append(c)
    for q,v in own.items():
        i=q[0]*cols+q[1]
        if i>=n: continue
        z=np.zeros_like(A); c=np.concatenate(v); z[c[:,0],c[:,1]]=A[c[:,0],c[:,1]]
        if mag or (name[:4]=='mon3' and i not in(10,16,19,15)) or (name[:4]=='boss' and i not in(0,2,4,5)):   # 이 캐릭터에 없는 배경색이 구멍 안에 남은 곳
            q=z.astype(int); k=np.minimum(q[...,0],q[...,2])-q[...,1] if mag else q[...,1]-np.maximum(q[...,0],q[...,2]); z[k>75]=0; e=np.clip(k-6,0,None)*(k<=75)
            if mag: q[...,0]-=e; q[...,2]-=e
            else: q[...,1]-=e
            on=z[...,3]>0; z[on]=np.clip(q,0,255).astype(np.uint8)[on]
        res[i]=z
    print(name,len(res),'/',n); return res,ye,W/cols
def cells(z,K,x0,foot,CW,CH,PX,PY):
    y=np.floor(foot+1+(np.arange(CH)-PY+.5)*K).astype(int); x=np.floor(x0+(np.arange(CW)-PX+.5)*K).astype(int)
    g=np.zeros((CH,CW,4),np.uint8); v=(y>=0)&(y<z.shape[0]); h=(x>=0)&(x<z.shape[1]); g[np.ix_(v,h)]=z[np.ix_(y[v],x[h])]; return g
META={}
def do(kind,names,sheets,cols,rows,mag,K,geo):
    S={k:figs(f,cols,rows,mag,len(names)) for k,f in sheets.items()}
    for i,(nm,room) in enumerate(names):
        k0=next(iter(S)); fs,ye,cw=S[k0]; z=fs[i]; al=z[...,3]>0; foot=int(np.nonzero(al.sum(1)>=3)[0].max()); xs=np.nonzero(al.any(0))[0]
        low=al[max(0,foot-14):foot+1]; lx=np.nonzero(low.any(0))[0]; x0=(lx.min()+lx.max())/2
        if not(xs.min()+.2*np.ptp(xs)<x0<xs.max()-.2*np.ptp(xs)): x0=(xs.min()+xs.max())/2
        fr={}; info={}
        for k,(f,_,_) in S.items():
            dx=dy=0
            fr[k]=cells(f[i],K,x0-dx,foot-dy,*geo); info[k]=(dx,dy)
        al=np.concatenate([v for v in fr.values()],1); on=al[...,3]>0; pal=palette(pack(al[on]).ravel(),48); 
        for k in fr: fr[k]=snap(fr[k],pal); Image.fromarray(fr[k]).save(f'{OUT}/{kind}{i:02d}_{k}.png')
        a0,a1=list(fr.values())[:2]; dif=float((np.abs(a0.astype(int)-a1.astype(int)).sum(-1)>60).sum()/(a0[...,3]>0).sum())
        hh=np.nonzero(fr[k0][...,3].any(1))[0]; META[f'{kind}{i:02d}']=dict(name=nm,room=room,h=int(geo[3]-hh.min()),diff=round(dif,2),shift=info)
WHO=sys.argv[3]      # a b c z 를 따로 동시에 돌린다
for s,g in enumerate(G):
    if 'abc'[s]!=WHO: continue
    names=[(R[g[c]][5][r][0],g[c]) for r in range(4) for c in range(5)]
    do('abc'[s],names,dict(idle=f'mon{s+1}_idle',atk=f'mon{s+1}_atk'),5,4,s<2,1.5,(240,144,120,134))
if WHO=='z': do('z',[(r[6][0],R.index(r)) for r in B],dict(idle='boss1_idle',atk='boss1_atk',idle2='boss2_idle',atk2='boss2_atk'),5,3,False,1.34,(400,216,200,202))
json.dump(META,open(OUT+'/meta_'+WHO+'.json','w'),ensure_ascii=False,indent=0)
for k,v in META.items(): print(k,v['name'],v['h'],v['diff'],v['shift'])
