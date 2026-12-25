# -*- coding: utf-8 -*-
# 가로 전투 맵(666x308): 받은 그림 한 장을 그대로 이어 쓴다. 풍경은 살짝 눌러 위 45%에, 바닥은 아래로 펴고,
# 싸우는 자리의 물건만 같은 그림의 바닥 조각으로 메운다. 모두 있는 점을 옮긴 것이라 새 색과 번짐이 없다.
import sys,os,numpy as np; from PIL import Image,ImageDraw
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from acts import lumps
D=sys.argv[1]; W,H=666,308
# a 위에서 버릴 줄, B 받은 그림의 땅 시작선 [(가로,세로)..], T 화면에서 그 선이 놓일 자리, moon (x,y,r,새 세로), wipe 지울 물건(타원), box 지울 물건(네모), low 앞쪽 물건을 아래로 내림 (x0,y0,x1,dy), mir 좌우 반대쪽에서 가져올 곳
C={0:dict(a=60,B=245,moon=(338,50,20,26),wipe=[(142,246,322,290),(428,247,528,274),(362,290,592,358)]),
1:dict(a=68,B=256,moon=(268,52,21,25),shift=[(0,172,277,1),(546,666,272,-1)],cut=[('dark',[[(17,280),(20,372)],[(42,284),(47,372)],[(68,290),(73,372)],[(98,298),(98,372)],[(131,304),(123,372)],[(0,317),(142,347)]],0,36),('all',[(566,372),(578,296),(590,284),(606,275),(624,274),(640,284),(644,300),(652,302),(648,350),(666,340),(666,372)],0,34)]),
2:dict(a=52,B=234,line=[(12,[(64,250),(84,256),(104,264),(128,274)]),(10,[(84,256),(92,268),(98,278)]),(12,[(560,266),(580,258),(604,250)])]),
3:dict(a=62,B=245,moon=(287,33,17,22),wipe=[(132,296,224,338)]),
4:dict(a=66,B=252,moon=(377,48,26,30),line=[(15,[(160,256),(200,266),(226,264),(250,270),(272,280),(326,284)]),(13,[(80,252),(86,268),(116,276)]),(13,[(478,272),(500,264),(524,264)]),(12,[(546,276),(566,264),(580,252)])],cut=[('all',[(36,300),(38,290),(50,281),(62,280),(76,288),(84,298),(80,309),(68,310),(68,337),(48,337),(50,310),(40,306)],-28,20),('all',[(590,306),(594,294),(608,286),(624,286),(636,294),(640,304),(632,312),(624,314),(628,340),(608,340),(612,315),(596,314)],24,14)]),
5:dict(a=52,B=236,sky=(1,268,52,21,331,24)),6:dict(a=58,B=240),7:dict(a=66,B=248,moon=(430,42,21,25)),
8:dict(a=54,B=234),9:dict(a=58,B=238,),10:dict(a=74,B=252,moon=(300,44,21,25)),
11:dict(a=78,B=256),
14:dict(a=62,B=246)}
def curve(v): return np.full(W,float(v)) if not isinstance(v,list) else np.interp(np.arange(W),*zip(*v))
def fill(a,m,lo=0,rows=34,cols=230,r=6):           # 빈 곳을 둘레부터 같은 그림의 가장 닮은 조각으로 채운다
    a=a.astype(np.float32).copy(); h,w=m.shape; un=m.copy(); bad=m.copy(); rng=np.random.default_rng(3)
    from numpy.lib.stride_tricks import sliding_window_view as sw
    src=a.copy(); okc=~sw(np.pad(bad,r,constant_values=True),(2*r+1,2*r+1)).any((2,3)); okc[:lo+r//2]=False; pal=sw(np.pad(src,((r,r),(r,r),(0,0))),(2*r+1,2*r+1),axis=(0,1))
    A=np.pad(a,((r,r),(r,r),(0,0))); U=np.pad(un,r); V=np.pad(np.zeros_like(un),r,constant_values=True); used={}
    while un.any():
        n=np.pad(~un,1); edge=un&(n[:-2,1:-1]|n[2:,1:-1]|n[1:-1,:-2]|n[1:-1,2:]); ys,xs=np.nonzero(edge)
        kn=np.array([(~U[y:y+2*r+1,x:x+2*r+1]&~V[y:y+2*r+1,x:x+2*r+1]).sum() for y,x in zip(ys,xs)]); j=int(kn.argmax()); y,x=ys[j],xs[j]
        T=A[y:y+2*r+1,x:x+2*r+1]; K=~U[y:y+2*r+1,x:x+2*r+1]&~V[y:y+2*r+1,x:x+2*r+1]
        q=rows
        while True:
            y0,y1,x0,x1=max(0,y-q),min(h,y+q+1),max(0,x-cols),min(w,x+cols+1); cy,cx=np.nonzero(okc[y0:y1,x0:x1])
            if len(cy)>40: break
            q+=20
        cy+=y0; cx+=x0
        if len(cy)>5000: s=rng.choice(len(cy),5000,False); cy,cx=cy[s],cx[s]
        P=pal[cy,cx].transpose(0,2,3,1); e=((P-T)**2*K[None,...,None]).sum((1,2,3))/K.sum()+np.abs(cy-y)*1.2
        e+=np.array([used.get((int(p)//5,int(o)//5),0) for p,o in zip(cy,cx)])*60
        b=int(e.argmin()); k=(int(cy[b])//5,int(cx[b])//5); used[k]=used.get(k,0)+1
        N=U[y:y+2*r+1,x:x+2*r+1]; T[N]=P[b][N]; N[:]=False; un=U[r:-r,r:-r]
    return A[r:-r,r:-r]
def oval(m,b,seed):
    x0,y0,x1,y1=b; yy,xx=np.mgrid[:m.shape[0],:W]; t=np.arctan2((yy-(y0+y1)/2)/(y1-y0),(xx-(x0+x1)/2)/(x1-x0)); wob=1+.05*np.sin(3*t+seed)+.04*np.sin(7*t+seed*2); m|=((xx-(x0+x1)/2)/((x1-x0)/2))**2+((yy-(y0+y1)/2)/((y1-y0)/2))**2<=wob**2*1.02
def near(m,n):
    o=m.copy()
    for i in range(-n,n+1):
        for j in range(-n,n+1): o|=np.roll(np.roll(m,i,0),j,1)
    return o
def big(m,least):
    o=np.zeros_like(m)
    for q in lumps(m,least): o[q[:,0],q[:,1]]=True
    return o
def one(i):
    if i in(12,13): import front; front.save((front.books if i==12 else front.hall)(D),None,f'{D}/flat_{i:02d}.png'); return i
    c=C[i]; a=np.array(Image.open(f'{D}/{i:02d}{"_night" if i in(5,10) else ""}.png').convert('RGB')); B=curve(c['B']); T=curve(c.get('T',138)); disc=None; lo=int(B.min())
    for x0,y0,x1,y1 in c.get('mir',[]): a[y0:y1,x0:x1]=a[y0:y1,W-x1:W-x0][:,::-1]
    m=np.zeros(a.shape[:2],bool)
    if 'moon' in c:
        x,y,r,ny=c['moon']; yy,xx=np.mgrid[-r-1:r+2,-r-1:r+2]; d=np.hypot(yy,xx)<=r+.3; disc=(a[y-r-1:y+r+2,x-r-1:x+r+2].copy(),d); s=np.zeros_like(m); s[max(0,y-r-5):y+r+6,x-r-6-(26 if i==5 else 0):x+r+7]=True; a=fill(a,s,0,14,130,4)
    put=[]
    for how,pts,dx,dy in c.get('cut',[]):            # 앞쪽 울타리·비석·버섯은 오려서 발밑 아래로 내린다
        im=Image.new('1',(W,372)); dr=ImageDraw.Draw(im); [dr.line(q,fill=1,width=11) for q in pts] if how=='dark' else dr.polygon(pts,fill=1); k=np.array(im)
        if how=='dark': lum=a@np.array([.3,.6,.1]); rgb=a.astype(int); k&=(lum<80)&(rgb[...,2]>=rgb[...,0]-3); k=near(k,1)&np.array(im); k=big(k,250)
        put.append((k,dx,dy)); m|=near(k,2)
    for w,pts in c.get('line',[]): im=Image.new('1',(W,372)); ImageDraw.Draw(im).line(pts,fill=1,width=w,joint='curve'); m|=np.array(im)
    for q,b in enumerate(c.get('wipe',[])): oval(m,b,q+i)
    for q,(x0,y0,x1,y1) in enumerate(c.get('box',[])): m[y0:y1,x0:x1]=True
    g=a.copy()
    for x0,x1,y0,side in c.get('shift',[]):          # 옆 바닥을 통째로 옮겨 오고, 겹친 띠에서 가장 티 안 나는 줄로 잇는다
        A=a[y0:].astype(float); n=30; L=range(x1-n,x1) if side>0 else range(x0,x0+n); L=np.array(L); best=min((v for v in range(110,360) if (x0+v*side>=(172 if side>0 else 0)) and x1+v*side<=(546 if side>0 else 666-120)),key=lambda v:((A[:,L]-A[:,L+v*side])**2).sum())
        e=((A[:,L]-A[:,L+best*side])**2).sum(2); k=e.copy()
        for v in range(1,len(k)): q=np.pad(k[v-1],1,constant_values=1e18); k[v]+=np.minimum(np.minimum(q[:-2],q[1:-1]),q[2:])
        j=int(k[-1].argmin())
        for v in range(len(k)-1,-1,-1):
            xs=np.arange(x0,L[0]+j) if side>0 else np.arange(L[0]+j,x1); g[y0+v,xs]=a[y0+v,xs+best*side]
            if v: w=range(max(0,j-1),min(n,j+2)); j=min(w,key=lambda t:k[v-1,t])
        m[y0:,x0:x1]=False
    f=fill(g,m,lo) if m.any() else g.astype(np.float32)
    for k,dx,dy in put: ys,xs=np.nonzero(k); ok=(ys+dy<372)&(xs+dx>=0)&(xs+dx<W); f[ys[ok]+dy,xs[ok]+dx]=a[ys[ok],xs[ok]]
    o=np.zeros((H,W,3),np.uint8); Y=np.arange(H)
    for x in range(W):
        t,b=T[x],B[x]; s=np.where(Y<t,c['a']+(Y+.5)*(b-c['a'])/t,b+(Y-t+.5)*(372-b)/(H-t)); o[:,x]=f[np.clip(s.astype(int),0,371),x]
    if 'sky' in c:                                    # 다른 방의 달을 하늘 빈자리에 놓는다
        n,x,y,r,X,Y0=c['sky']; s=np.array(Image.open(f'{D}/{n:02d}.png').convert('RGB'))[y-r-1:y+r+2,x-r-1:x+r+2]; yy,xx=np.mgrid[-r-1:r+2,-r-1:r+2]; d=np.hypot(yy,xx)
        im=Image.new('1',(W,60)); ImageDraw.Draw(im).polygon([(u,(v-c['a'])*T[0]/(B[0]-c['a'])) for u,v in((0,52),(308,52),(308,66),(302,84),(292,103),(309,103),(312,91),(315,103),(342,103),(345,91),(348,103),(366,103),(358,84),(351,66),(351,52),(666,52))],fill=1); sky=np.array(im);      # 뿔과 성문은 달 앞에 남는다
        q=o[Y0-r-1:Y0+r+2,X-r-1:X+r+2]; d=(d<=r+.3)&sky[Y0-r-1:Y0+r+2,X-r-1:X+r+2]; q[d]=s[d]
    if disc: k,d=disc; x,_,r,ny=c['moon']; q=o[ny-r-1:ny+r+2,x-r-1:x+r+2]; q[d]=k[d]
    Image.fromarray(o).save(f'{D}/flat_{i:02d}.png',optimize=True); return i
if __name__=='__main__':
    from multiprocessing import get_context
    ids=[int(x) for x in sys.argv[2].split(',')] if len(sys.argv)>2 else list(range(15))
    with get_context('fork').Pool(7) as p: print(p.map(one,ids,1))
