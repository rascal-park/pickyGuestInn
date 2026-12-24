# -*- coding: utf-8 -*-
# 받은 두 자세(보스 네 자세)를 움직여 빠진 모션을 만든다. 색을 새로 만들지 않고 Nearest 로 자리만 옮긴다.
import sys,os,json,numpy as np; from PIL import Image
H0=os.path.dirname(os.path.abspath(__file__)); sys.path[:0]=[os.path.dirname(H0)]; from data import R; sys.path.insert(0,H0); import acts
IN,OUT,WHO=sys.argv[1:4]; UP=60 if WHO=='z' else 40; FY=UP+(202 if WHO=='z' else 134); os.makedirs(OUT,exist_ok=True); META=json.load(open(f'{IN}/meta_{WHO}.json'))
TYPE=dict(a='blob biped many quad biped blob biped many quad biped blob float float float biped blob biped many quad biped',
 b='biped biped blob wave biped biped biped quad biped quad biped biped biped glide biped many biped biped biped quad',
 c='biped biped biped biped biped biped quad wave box biped biped quad float biped float biped biped biped biped glide',
 z='blob biped glide quad biped biped biped biped biped glide quad biped glide biped')[WHO].split()
# 무기나 팔처럼 몸 밖으로 나온 부분: 상자, 축, (서기 흔들림, 준비 각도, 공격 각도), 준비 때 올림
PART={'a05':[((163,48,200,112),(163,98),(2,-30,50),0)],'a09':[((146,46,208,118),(148,92),(2,-30,24),0)],'a10':[((158,32,194,132),(164,95),(2,-18,24),0)],
'a14':[((149,18,184,134),(158,87),(1,-14,22),0)],'a11':[((160,77,184,120),(168,79),(8,18,-32),0)],'a12':[((80,28,134,82),(136,81),(14,18,-12),0)],
'b02':[((147,64,174,97),(147,93),(5,-40,35),0)],'b05':[((152,46,196,108),(153,95),(2,-34,30),0)],'b19':[((148,26,196,96),(153,88),(3,-24,50),0)],
'c04':[((124,90,177,136),(124,103),(2,-62,-12),0)],'c15':[((149,34,188,135),(158,93),(2,-14,20),0)],'c16':[((158,44,198,92),(158,90),(3,-25,35),0)],
'z01':[((253,124,326,194),(250,132),(1,-62,8),0)],'z02':[((258,20,300,206),(266,108),(1,-4,4),12)],'z05':[((250,45,304,154),(256,112),(1,-28,52),0)],'z12':[((252,30,300,200),(262,119),(1,-13,20),0)],
'z04':[((247,38,292,206),(255,137),(1,-6,8),12)],
'z11':[((225,76,270,110),(226,86),(3,-28,24),0),((133,74,168,110),(168,86),(-3,28,-24),0)]}
LEGR={'b06':.15,'b12':.17,'b14':.2,'a16':.2,'c15':.15,'c19':.15}      # 다리 옆의 창·관이 함께 끌려가지 않게
FLAP={'a13':(16,9),'c14':(17,8),'z06':(30,7),'z02':(26,5)}
def lump(m,least=None):                   # 가장 큰 덩어리만(무기). least 를 주면 그보다 작은 덩어리를 뺀 전부
    left=m.copy(); best=np.zeros_like(m); keep=np.zeros_like(m)
    while left.any():
        y,x=np.argwhere(left)[0]; q=np.zeros_like(m); st=[(y,x)]; left[y,x]=False
        while st:
            v,u=st.pop(); q[v,u]=1
            for a in range(max(0,v-1),min(m.shape[0],v+2)):
                for b in range(max(0,u-1),min(m.shape[1],u+2)):
                    if left[a,b]: left[a,b]=False; st.append((a,b))
        n=q.sum(); best=q if n>best.sum() else best
        if least and n>=least: keep|=q
    return keep if least else best
def rot(img,box,piv,deg,ty=0):
    x0,y0,x1,y1=box; b=np.zeros(img.shape[:2],bool); b[y0:y1,x0:x1]=1; m=lump(b&(img[...,3]>0)); src=np.zeros_like(img); src[m]=img[m]; o=img.copy(); o[m]=0; H,W=img.shape[:2]
    yy,xx=np.mgrid[0:H,0:W]; t=np.radians(deg); X=xx-piv[0]; Y=yy-piv[1]-ty; u=np.rint(np.cos(t)*X+np.sin(t)*Y+piv[0]).astype(int); v=np.rint(-np.sin(t)*X+np.cos(t)*Y+piv[1]).astype(int)
    ok=(u>=0)&(u<W)&(v>=0)&(v<H); g=np.zeros_like(img); g[ok]=src[v[ok],u[ok]]; m=g[...,3]>0; o[m]=g[m]; return o
class Fig:
    def __init__(s,key,typ):
        s.key,s.typ=key,typ
    def warp(s,img,tx=0,ty=0,lean=0,sy=1,sx=1,deg=0,legA=(0,0),legB=(0,0),gait=None,wave=0,ph=0,fold=0,flap=0,ground=False):
        up0=(90 if WHO=='z' else 60) if ground else 0; ty-=up0
        H,W=img.shape[:2]; PX,PY=W//2,FY; on=img[...,3]>0; h=PY-np.nonzero(on.any(1))[0].min()+1
        yy,xx=np.mgrid[0:H,0:W].astype(float); x=xx-tx; y=yy-ty; piv=PY
        if deg:
            t=np.radians(deg); X,Y=x-PX,y-piv; x,y=np.cos(t)*X+np.sin(t)*Y+PX,-np.sin(t)*X+np.cos(t)*Y+piv
        y=PY-(PY-y)/sy; up=np.clip((PY-y)/h,0,1.3); x=PX+(x-lean*up**1.2-PX)/sx
        hip=s.hip*h
        if fold:                                  # 다리를 접어 몸을 내린다
            d=PY-y; a=hip*(1-fold); d=np.where(d<a,d/max(a,1)*hip,d+hip*fold); y=PY-d
        d=np.clip((hip-(PY-y))/hip,0,1)           # 0 엉덩이, 1 발
        if any(legA)or any(legB):
            r=h*LEGR.get(s.key,.3); w=np.clip((r-np.abs(x-s.split))/8,0,1)*d; L=x<s.split
            x2=x-np.where(L,legA[0],legB[0])*w; y2=y+np.where(L,legA[1],legB[1])*w; x,y=x2,np.where(y<=PY,y2,y)
        if gait:
            a,k,lift=gait; q=ph*2*np.pi+k*(x-PX)/h*2*np.pi; x=x-a*np.sin(q)*d; y=np.where(y<=PY,y+lift*np.clip(np.cos(q),0,1)*d,y)
        if wave: x=x-wave*np.sin(ph*2*np.pi-up*3.2)*up; 
        if flap:
            r0,am=FLAP[s.key]; e=np.clip(np.abs(x-PX)-r0,0,None); y=y+flap*am*(e/50)**1.1
        u=np.rint(x).astype(int); v=np.rint(y).astype(int); ok=(u>=0)&(u<W)&(v>=0)&(v<H); o=np.zeros_like(img); o[ok]=img[v[ok],u[ok]]
        if ground:
            b=np.nonzero((o[...,3]>0).sum(1)>=3)[0].max(); k=PY+2-b; q=np.zeros_like(o); q[max(0,k):H]=o[:H-max(0,k)]; o=q if k>=0 else np.roll(o,k,0)
        if any(legA)or any(legB)or gait:         # 다리를 옮기며 떨어져 나온 잔점
            y0=int(PY-h*.3); a=o[...,3]>0
            for _ in range(2):
                q=np.pad(a,1).astype(int); nb=sum(np.roll(np.roll(q,i,0),j,1) for i in(-1,0,1) for j in(-1,0,1))[1:-1,1:-1]-a; a=a&~((nb<=2)&(np.arange(H)[:,None]>y0))
            if s.key in('b14','b16','c04','z04','z06','z08','z13'): a&=lump(a,70)      # 두 다리가 붙어 있어 갈라질 때 조각이 생긴다
            o[~a]=0
        return o
    def parts(s,img,i=0,extra=0):                # i: 각도 목록에서 고를 값(실수 배율)
        o=40
        for box,p,ang,up in PART.get(s.key,[]):
            box=(box[0]+o,box[1]+UP,box[2]+o,box[3]+UP); p=(p[0]+o,p[1]+UP)
            a=[0,ang[0]*extra][i==0] if i==0 else ang[i]*extra; img=rot(img,box,p,a,-up*extra if i==1 else 0) if a or up else img
        return img
    def setup(s,I):
        on=I[...,3]>0; H,W=on.shape; PX,PY=W//2,FY; h=PY-np.nonzero(on.any(1))[0].min()+1
        s.hip={'biped':.27,'quad':.34,'many':.38}.get(s.typ,.2)
        if s.key[0]=='c' and s.key[1:] in('00','05','10','15'): s.hip=.2
        lo=on[int(PY-h*.13):PY+1].sum(0); k=int(h*.16); c=range(PX-k,PX+k+1); s.split=min(c,key=lambda x:lo[x-1:x+2].sum()+abs(x-PX)*.12); s.h=h
def clips(f,I,A,rng,big,swap=False):
    m=1.5 if big else 1; t=f.typ; w=f.warp; out={}; blob=t in('blob','box'); fl=t=='float'; n=6; s=lambda i,n=n:np.sin(2*np.pi*i/n); c=lambda i,n=n:(1-np.cos(2*np.pi*i/n))/2
    fk=lambda i,n=n:dict(flap=s(i,n)) if FLAP.get(f.key) else {}
    # 서기
    out['idle']=[(w(f.parts(I,0,s(i)),sy=1-(.045 if blob else .02)*c(i),sx=1+(.03 if t=='blob' else 0)*c(i),lean=.8*m*s(i),ty=round(-3*c(i)) if fl else 0,wave=(1.6*m if t in('wave','glide') else 0),ph=i/n,**fk(i)),150) for i in range(n)]
    # 걷기
    W=[]
    for i in range(8):
        p=i/8; q=np.sin(2*np.pi*p); r=np.cos(2*np.pi*p); im=f.parts(I,0,q)
        if blob:
            z=[(.90,1.06,0),(.84,1.1,0),(1.03,.98,-4),(1.08,.95,-9),(1.05,.97,-10),(1.0,1,-5),(.88,1.08,0),(.95,1.03,0)][i]; g=dict(sy=z[0],sx=z[1] if t=='blob' else 1,ty=z[2]*m,lean=(3 if 2<=i<=4 else -1)*m)
        elif t=='biped': g=dict(legA=(7*m*q,6*m*max(r,0)),legB=(-7*m*q,6*m*max(-r,0)),ty=-round(2*m*abs(r)),lean=3*m+2*m*r,sy=1-.018*abs(q))
        elif t=='quad': g=dict(gait=(6.5*m,1.6,5*m),ph=p,ty=-round(2*m*abs(r)),deg=2.2*q)
        elif t=='many': g=dict(gait=(5*m,3.2,4*m),ph=p,ty=-round(1.4*abs(r)),deg=1.2*q)
        elif fl: g=dict(ty=round(-4+3*q),lean=5*m,**fk(i*2,8))
        else: g=dict(wave=3*m,ph=p,sy=1-.03*abs(q),lean=3*m,ty=0)
        W.append((w(im,**g),95))
    out['walk']=W
    # 공격: 0~2 준비, 3 휘두름, 4 맞음, 5 버팀, 6 되돌림, 7 거두기. 몸 생김새마다 다르게 움직인다
    q=1 if f.low else 0; P=f.parts; d=(13+5*q)*m
    if f.key in('c12','c14'): L=[(I,1,.5,dict(sy=.95,sx=.95)),(I,1,1,dict(sy=.88,sx=.88,lean=-4)),(I,1,1,dict(sy=.84,sx=.84,lean=-6,ty=-2)),(A,2,.6,dict(sy=1.12,sx=1.12,tx=4,**fk(1,4))),(A,2,1,dict(sy=1.16,sx=1.16,tx=2)),(A,2,1,dict(sy=1.08,sx=1.08)),(A,2,.5,dict(sy=1.03,sx=1.03)),(I,2,.2,{})]      # 눈은 몸을 움츠렸다 크게 부릅뜬다
    elif f.key=='c07': L=[(I,1,.5,dict(lean=-10,wave=2)),(I,1,1,dict(lean=-24,sy=1.04)),(I,1,1,dict(lean=-32,sy=1.06)),(A,2,1,dict(lean=26,sy=.95)),(A,2,1,dict(lean=58,sy=.62)),(A,2,1,dict(lean=54,sy=.66)),(A,2,1,dict(lean=26,sy=.88)),(I,2,.2,dict(lean=4))]      # 촉수는 뒤로 젖혔다 바닥을 내리친다
    elif rng: L=[(I,1,.4,dict(lean=-3*m)),(I,1,.85,dict(lean=-7*m,sy=.96,tx=-2*m,**fk(1,4))),(I,1,1,dict(lean=-9*m,sy=.94,tx=-3*m,**fk(1,4))),(A,2,.7,dict(lean=5*m,tx=3*m,sy=1.02,**fk(3,4))),(A,2,1,dict(lean=-6*m,tx=-4*m,sy=.96)),(A,2,.95,dict(lean=-4*m,tx=-3*m,sy=.98)),(A,2,.6,dict(lean=-1*m,tx=-1)),(I,2,.2,{})]      # 쏘고 뒤로 밀린다
    elif t=='blob': L=[(I,1,.5,dict(sy=.9,sx=1.06)),(I,1,1,dict(sy=.78,sx=1.14,tx=-4*m)),(I,1,1,dict(sy=.72,sx=1.18,tx=-5*m)),(A,2,.6,dict(sy=1.1,sx=.94,ty=-15*m,tx=d*.6,lean=6*m)),(A,2,1,dict(sy=.8,sx=1.14,tx=d*1.2,lean=5*m)),(A,2,1,dict(sy=.92,sx=1.05,tx=d*1.1)),(I,2,.5,dict(sy=1.07,sx=.96,ty=-6*m,tx=d*.5)),(I,2,.2,dict(sy=.95,sx=1.03))]
    elif t=='box': L=[(I,1,.5,dict(sy=.9)),(I,1,1,dict(sy=.78,lean=-5)),(I,1,1,dict(sy=.72,lean=-7)),(A,2,1,dict(sy=1.2,lean=16,tx=4)),(A,2,1,dict(sy=1.08,lean=30,tx=8)),(A,2,1,dict(sy=.96,lean=22,tx=7)),(A,2,.5,dict(sy=1.04,lean=6,tx=3)),(I,2,.2,dict(sy=.98))]      # 용수철이 눌렸다 튀어나온다
    elif t=='quad' and f.key not in('b19','b09'): L=[(I,1,.5,dict(fold=.12,tx=-3*m)),(I,1,1,dict(fold=.28,tx=-7*m,deg=-2)),(I,1,1,dict(fold=.34,tx=-9*m,deg=-3)),(A,2,.6,dict(tx=d*.5,ty=-14*m,deg=-9)),(A,2,1,dict(tx=d*1.4,deg=8,lean=6*m)),(A,2,1,dict(tx=d*1.35,deg=3,lean=-3*m)),(A,2,.5,dict(tx=d*1.3,deg=8,lean=6*m)),(I,2,.2,dict(tx=d*.5,ty=-6*m,deg=-3))]      # 웅크렸다 뛰어 물고 턴다
    elif t=='many': L=[(I,1,.5,dict(deg=-4)),(I,1,1,dict(deg=-11,tx=-4*m)),(I,1,1,dict(deg=-14,tx=-5*m)),(A,2,.6,dict(deg=2,tx=d*.7,ty=-4)),(A,2,1,dict(deg=8,tx=d*1.2,lean=5*m)),(A,2,1,dict(deg=5,tx=d*1.1)),(A,2,.5,dict(deg=1,tx=d*.7)),(I,2,.2,dict(tx=d*.3))]
    elif fl: L=[(I,1,.5,dict(ty=-6,lean=-4)),(I,1,1,dict(ty=-14,lean=-8,tx=-5,**fk(1,4))),(I,1,1,dict(ty=-17,lean=-9,tx=-6,**fk(1,4))),(A,2,.6,dict(ty=-6,lean=12,tx=d*.8,**fk(3,4))),(A,2,1,dict(lean=14,tx=d*1.4,deg=8,**fk(3,4))),(A,2,1,dict(ty=-3,lean=8,tx=d*1.2,deg=4)),(A,2,.5,dict(ty=-8,tx=d*.6)),(I,2,.2,dict(ty=-4))]      # 떠올랐다 내리꽂는다
    else:
        e=1+q*.8; st={} if t!='biped' else dict(legB=(8*m,0)); hp=5*m if t=='quad' else 0
        L=[(I,1,.4,dict(lean=-4*m,sy=.985)),(I,1,.85,dict(lean=-9*m*e,sy=.955,tx=-3*m,deg=-4*e)),(I,1,1,dict(lean=-11*m*e,sy=.935,tx=-5*m,deg=-6*e)),(A,2,.55,dict(lean=9*m,tx=d*.7,ty=-hp,sy=1.03,deg=2*e,**st)),(A,2,1.1,dict(lean=14*m,tx=d*1.15,sy=.94,deg=5*e,**st)),(A,2,1,dict(lean=11*m,tx=d*1.1,sy=.96,deg=4*e,**st)),(A,2,.7,dict(lean=5*m,tx=d*.7,deg=1)),(I,2,.2,dict(lean=1*m,tx=d*.3))]
    if swap: L=[((A if im is I else I) if n<6 else I,k,x,g) for n,(im,k,x,g) in enumerate(L)]; P=lambda im,k,x: im if im is A else f.parts(im,k,x)      # 무기를 치켜든 그림이 준비, 내린 그림이 내려친 뒤
    out['attack']=[(w(P(im,k,x),**g),ms) for (im,k,x,g),ms in zip(L,(90,100,190,50,110,100,80,90))]
    out['hit']=[(w(I,lean=-8*m,tx=-3*m,sy=.98),60),(w(I,lean=-11*m,tx=-6*m,sy=.95),90),(w(I,lean=-5*m,tx=-4*m),80),(w(I,lean=2*m,tx=-1),70)]
    # 쓰러짐
    if f.key in('b07','z10'): I=I.copy(); I[~lump(I[...,3]>0,400)]=0        # 입김은 쓰러질 때 멈춘다
    out['down']=acts.down(f,I,FY,m,acts.DOWN[WHO].split()[int(f.key[1:])]); return out
def one(kv):
    key,mt=kv
    i=int(key[1:]); f=Fig(key,TYPE[i]); im={k:np.array(Image.open(f'{IN}/{key}_{k}.png')) for k in(('idle','atk','idle2','atk2') if WHO=='z' else('idle','atk'))}
    im={k:np.pad(v,((UP,0),(40,40),(0,0))) for k,v in im.items()}
    if key=='z01':                               # 2단계의 칼불을 몸의 푸른 불과 같은 색으로(있던 색에서 고른다)
        v=im['atk2'].copy(); c=v.astype(int); on=(c[...,3]>0)&(c[...,0]>c[...,2]+45)&(c[...,0]>95); on[:,:im['atk2'].shape[1]//2+38]=False; u=np.unique(im['idle2'][im['idle2'][...,3]>0],axis=0).astype(int); u=u[(u[:,2]>u[:,0]+35)|(u[:,:3].min(1)>205)]; L=lambda q:q[...,0]*.3+q[...,1]*.59+q[...,2]*.11
        v[on]=u[np.abs(L(c[on])[:,None]-L(u)[None]).argmin(1)]; im['atk2']=v
    f.low=mt['diff']<=.33 and key!='c10'; f.setup(im['idle']); room=mt['room']; role=next((m[1] for m in R[room][5] if m[0]==mt['name']),'보스'); C=clips(f,im['idle'],im['atk'],'원거리' in role,WHO=='z',key in('a01','a04','a19'))
    if WHO=='z':
        C2=clips(f,im['idle2'],im['atk2'],False,True,key=='z05'); w=f.warp; I,I2=im['idle'],im['idle2']; C.pop('down')
        C={'p1_'+k:v for k,v in C.items()}; C['change']=[(w(I,sy=.95,lean=-4),120),(w(I,sy=.9,tx=-2),90),(w(I,sy=.88,tx=2),70),(w(I,sy=.87,tx=-2),70),(w(I2,sy=1.05,lean=3),90),(w(I2,sy=1.03),110),(w(I2,sy=.97),110),(w(I2),200)]
        hits={}
        for ph,a,b in((1,I,im['atk']),(2,I2,im['atk2'])):
            for n,(v,h) in acts.skills(f,a,b,ph).items(): (C if ph==1 else C2).__setitem__(('p1_' if ph==1 else '')+n,v); hits[f'p{ph}_{n}']=h
        C.update({'p2_'+k:v for k,v in C2.items()})
    fr=[a for v in C.values() for a,_ in v]; on=np.any([a[...,3]>0 for a in fr],0); ys,xs=np.nonzero(on.any(1))[0],np.nonzero(on.any(0))[0]; H,W=on.shape; cut=int(sum((a[[0,-1],:,3]>0).sum()+(a[:,[0,-1],3]>0).sum() for a in fr))
    x0,x1,y0,y1=int(xs.min()),int(xs.max())+1,int(ys.min()),int(ys.max())+1; cw,ch=x1-x0,y1-y0; col=8; Z=np.zeros((-(-len(fr)//col)*ch,col*cw,4),np.uint8)
    for n,a in enumerate(fr): Z[n//col*ch:n//col*ch+ch,n%col*cw:n%col*cw+cw]=a[y0:y1,x0:x1]
    src=set(map(tuple,np.concatenate([v[v[...,3]>0] for v in im.values()]))); new=set(map(tuple,Z[Z[...,3]>0]))-src; assert not new and len(src)<=48,(key,len(new),len(src))
    pal=np.array(sorted(src),np.uint8); lut={tuple(c):n+1 for n,c in enumerate(pal)}; P=np.zeros(Z.shape[:2],np.uint8); u,inv=np.unique(Z.reshape(-1,4),axis=0,return_inverse=True); P=np.array([lut.get(tuple(c),0) for c in u],np.uint8)[inv.ravel()].reshape(P.shape)
    o=Image.fromarray(P,'P'); o.putpalette([0,0,0]+pal[:,:3].ravel().tolist()); o.save(f'{OUT}/{key}.png',transparency=0,optimize=True)
    n=0; cl={}
    for k,v in C.items(): cl[k]=dict(at=n,ms=[d for _,d in v]); n+=len(v)
    if WHO=='z':
        for k,h in hits.items(): cl[k]['hit']=h
    return key,dict(name=mt['name'],room=room,role=role,type=f.typ,h=mt['h'],diff=mt['diff'],w=cw,hh=ch,col=col,foot=[W//2-x0,FY-y0],colors=len(src),frames=n,edge=cut,split=f.split,clips=cl,skills=acts.SK[i] if WHO=='z' else None,fx=acts.FX[i] if WHO=='z' else None)
if __name__=='__main__':
    from multiprocessing import get_context
    with get_context('fork').Pool(int(os.environ.get('JOBS','3'))) as p: only=os.environ.get('ONLY','').split(',') if os.environ.get('ONLY') else list(META); J=json.load(open(f'{OUT}/sheet_{WHO}.json')) if os.environ.get('ONLY') else {}; J.update(p.map(one,[(k,v) for k,v in META.items() if k in only],1)); J={k:J[k] for k in META}
    json.dump(J,open(f'{OUT}/sheet_{WHO}.json','w'),ensure_ascii=False); print(WHO,len(J),'종',sum(v['frames'] for v in J.values()),'장. 화면 끝 닿음',[k for k,v in J.items() if v['edge']])
