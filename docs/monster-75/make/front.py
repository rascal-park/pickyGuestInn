# -*- coding: utf-8 -*-
# 복도와 서고: 안으로 깊어지는 그림에서 벽면·문·책장·깔개를 정면으로 펴서 가로 방으로 다시 놓는다. 점은 모두 받은 그림에서 온다.
import numpy as np; from PIL import Image
W,H,T=666,308,138
def load(D,n): return np.array(Image.open(f'{D}/{n}.png').convert('RGB'))
def plane(a,vx,vy,base,x0,x1,w,s):               # 왼쪽 벽의 원근을 편다. s = 세로 배율, base = 가로 0 에서의 벽 아래선
    u=lambda x:x/(vx-x); X=np.arange(w); t=u(x0)+(X+.5)/w*(u(x1)-u(x0)); x=vx*t/(1+t); k=vx/(vx-x)
    Y=np.arange(T)[:,None]; y=vy+((Y-T+.5)/s+base-vy)/k; return a[np.clip(y.astype(int),0,371),np.broadcast_to(np.clip(x.astype(int),0,665),y.shape)]
def runner(a,cx,L,R,y0,y1,h,k=1.0):              # 안으로 뻗은 깔개를 가로로 눕힌다. L,R = y0,y1 에서의 왼쪽·오른쪽 끝
    n=y1-y0; q=(np.arange(W)*k).astype(int)%(2*n); q=np.where(q<n,q,2*n-1-q); y=y1-1-q; f=(y-y0)/n; xl=L[0]+(L[1]-L[0])*f; xr=R[0]+(R[1]-R[0])*f; v=(np.arange(h)[:,None]+.5)/h; v=np.minimum(v,1-v)      # 한쪽 절반을 맞접어 떨어진 종이와 얼룩을 피한다
    o=a[np.broadcast_to(y,(h,W)),np.clip(xl+v*(xr-xl),0,665).astype(int)].astype(np.float32); m=o.mean((0,2)); return o*(m.mean()/m)[None,:,None]      # 원래 그림의 앞뒤 밝기 차를 고르게
def tile(s,off): n=s.shape[1]; q=(np.arange(W)+off)%(2*n); return s[:,np.where(q<n,q,2*n-1-q)]
def dark(o,y,ks):                                # 벽 밑과 깔개 밑 그늘
    for i,k in enumerate(ks): o[y+i]=o[y+i]*k
def door(a,w):                                   # 왼쪽 벽의 문을 정면으로 편다. 문틀 위·아래, 가운데 살, 바닥선을 맞춰 가로줄이 곧다
    vx=352; u=lambda x:x/(vx-x); X=(np.arange(w)+.5)/w; t=u(37)+X*(u(131)-u(37)); x=vx*t/(1+t)
    S=np.array([54+.359*(x-38),66+.359*(x-38),192-.064*(x-65),324-.52*(x-45)]); Tq=np.array([12,18,77,T]); Y=np.arange(12,T); o=np.zeros((T-12,w,3),np.float32)
    for i in range(w): o[:,i]=a[np.clip(np.interp(Y+.5,Tq,S[:,i]).astype(int),0,371),int(x[i])]
    return o
def hall(D):
    a=load(D,'13'); h=load(D,'inn_hall').astype(np.float32); o=np.zeros((H,W,3),np.float32)
    mir=lambda n,w: np.where((np.arange(w)%(2*n))<n,np.arange(w)%(2*n),2*n-1-np.arange(w)%(2*n))
    paper=a[96:172,3:35].astype(np.float32); o[14:76]=paper[:62,mir(32,W)]; o[75:T]=h[214:277,310:325][:,mir(15,W)]
    for q in range(33,W,200):                    # 등불 둘레로 벽이 따뜻하게 밝아진다
        Y,X=np.mgrid[14:T,0:W]; d=np.hypot((X-q)*1.0,Y-47); o[14:T]*=np.where(d<34,1.32,np.where(d<54,1.18,np.where(d<76,1.06,1)))[...,None]*np.array([1.0,1,1])
    o[0:14]=h[52:66,200:325][:,mir(125,W)]
    for i,q in enumerate((133,333,533)):
        k=door(a if i!=1 else a[:,::-1],68); k=k if i!=1 else k[:,::-1]; o[12:T,q-34:q+34]=k; o[14:T,q-36:q-34]*=.5; o[14:T,q+34:q+36]*=.5
    post=np.concatenate([h[104:226,326:347],h[274:278,326:347]])
    for q in range(33,W,200): o[T-126:T,q-10:q+11]=post; o[16:T,q-12:q-10]*=.6; o[16:T,q+11:q+13]*=.6
    y=T; big=[(341,354),(355,372)]
    for n,(p,q) in enumerate([(277,290)]+[big[i] for i in(0,1,0,1,0,1,1,1,1,1,1)]):
        s=tile(h[p:q,(170 if p<300 else 112):660],[0,310,140,420,60,250,500,180,330,20,410,120][n])[:H-y]; o[y:y+len(s)]=s*.88; y+=len(s)
    for q in(133,333,533):                       # 문틈으로 새는 불빛
        for i,(k,w) in enumerate(((1.75,27),(1.5,29),(1.4,31),(1.32,33),(1.26,34),(1.2,35),(1.14,35),(1.08,34))): o[T+3+i,q-w:q+w]*=k*np.array([1.05,1,.8])
    o[166:216]=h[290:340,180:630][:,mir(450,W)]*.9; dark(o,216,(.55,.75)); dark(o,164,(.8,.7)); dark(o,T,(.4,.6,.8)); return o
def books(D):
    a=load(D,'12'); b=a[:,::-1]; o=np.zeros((H,W,3),np.float32); A=plane(a,374,187,344,0,125,133,.66); B=plane(b,374,187,344,0,125,133,.66)[:,::-1]
    Y=(40+(np.arange(T)+.5)*(242-40)/T).astype(int); X=(333+(np.arange(134)-66.5)/.69).astype(int); C=a[Y][:,X]
    for x,q in((0,A),(133,B),(400,A),(533,B)): o[:T,x:x+133]=q
    o[:T,266:400]=C; o[:T,264:267]*=.55; o[:T,399:402]*=.55
    from flat import quilt
    f=quilt(a.astype(np.float32),[(176,288,215,340)],30,H-T,W,19,True); g=f.mean((0,1)); o[T:]=(g+(f-g)*.8)*np.linspace(.86,1.02,H-T)[:,None,None]
    c=runner(a,0,(248,198),(429,488),306,372,54,.9); o[168:222]=c; dark(o,222,(.6,.78)); dark(o,166,(.8,.7)); dark(o,T,(.5,.72,.88)); return o
def save(o,src,f):
    from pal import pack,palette,snap
    z=np.dstack([np.clip(o,0,255).astype(np.uint8),np.full((H,W),255,np.uint8)]); z=snap(z,palette(pack(z.reshape(-1,4)),128)); Image.fromarray(z[...,:3]).save(f,optimize=True)
