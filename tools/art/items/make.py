import sys; sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from native import *
import os; OUT=os.environ.get('ITEM_TMP','/tmp/inn-items')+'/out/'; os.makedirs(OUT,exist_ok=True)
def sample(a,box,P,Q,ox,oy):
    x0,y0,x1,y1=box; c0=int(np.floor((x0+2-ox)/P)); c1=int(np.ceil((x1-2-ox)/P)); r0=int(np.floor((y0+2-oy)/Q)); r1=int(np.ceil((y1-2-oy)/Q))
    out=np.zeros((r1-r0,c1-c0,3))
    for r in range(r0,r1):
        ya,yb=oy+r*Q+Q*.25,oy+(r+1)*Q-Q*.25; ya,yb=max(0,int(round(ya))),int(round(yb)); A=a[ya:max(yb,ya+1)]
        for c in range(c0,c1):
            xa,xb=ox+c*P+P*.25,ox+(c+1)*P-P*.25; xa,xb=max(0,int(round(xa))),int(round(xb))
            if xa<W0 and ya<H0: out[r-r0,c-c0]=np.median(A[:,xa:max(xb,xa+1)].reshape(-1,3),0)
            else: out[r-r0,c-c0]=a[0,0]
    return out
def own(a,b,P,Q):      # pitch and start fitted to the object itself
    best=(9e9,)
    def sc(P,Q,ox,oy): return score(a,b,P,Q,ox,oy)
    p,q,ox,oy=P,Q,b[0]%P,b[1]%Q; e=sc(p,q,ox,oy); st=[.08,.08,2,2]
    for _ in range(7):
        for k in range(4):
            for f in (-3,-2,-1,1,2,3):
                v=[p,q,ox,oy]; v[k]+=f*st[k]; n=sc(*v)
                if n<e: e=n; p,q,ox,oy=v
        st=[s*.6 for s in st]
    return e,p,q,ox,oy
def quant(px,al,n):
    v=px[al].astype('uint8'); im=Image.fromarray(v[None]); 
    q=np.asarray(im.quantize(n,method=Image.Quantize.MEDIANCUT,kmeans=3,dither=Image.Dither.NONE).convert('RGB'))[0]; o=px.copy().astype(int); o[al]=q; return o
def key(p,bg):
    d=np.abs(p-bg).sum(2); return d>170
def epx(p):
    h,w=p.shape[:2]; P=np.pad(p,((1,1),(1,1)),'edge') if p.ndim==2 else None; E=P[1:-1,1:-1];A=P[:-2,1:-1];B=P[1:-1,2:];C=P[1:-1,:-2];D=P[2:,1:-1]
    o=np.zeros((h*2,w*2),p.dtype)
    o[0::2,0::2]=np.where((C==A)&(C!=D)&(A!=B),A,E); o[0::2,1::2]=np.where((A==B)&(A!=C)&(B!=D),B,E); o[1::2,0::2]=np.where((D==C)&(D!=B)&(C!=A),C,E); o[1::2,1::2]=np.where((B==D)&(B!=A)&(D!=C),D,E); return o
def index(p,al): 
    pal,inv=np.unique(np.where(al[...,None],p,-1).reshape(-1,3),axis=0,return_inverse=True); return pal,inv.reshape(p.shape[:2])
def unindex(pal,ix): q=pal[ix]; al=q[...,0]>=0; return np.where(al[...,None],q,0),al
def shrink(pal,ix,k):      # one new dot covers k old ones: the colour that covers most of it, dark lines win a draw
    h,w=ix.shape; H,W=int(np.ceil(h/k)),int(np.ceil(w/k)); lum=pal.sum(1)/3.; dark=(pal[:,0]>=0)&(lum<62); o=np.zeros((H,W),int); tr=np.where(pal[:,0]<0)[0]; T=tr[0] if len(tr) else -1
    for r in range(H):
        for c in range(W):
            y0,y1,x0,x1=r*k,(r+1)*k,c*k,(c+1)*k; wt=np.zeros(len(pal))
            for y in range(int(y0),min(h,int(np.ceil(y1)))):
                for x in range(int(x0),min(w,int(np.ceil(x1)))):
                    wt[ix[y,x]]+=(min(y+1,y1)-max(y,y0))*(min(x+1,x1)-max(x,x0))
            wt=wt/k/k
            if T>=0 and wt[T]+max(0,1-wt.sum())>.5: o[r,c]=T; continue
            if T>=0: wt[T]=0
            dk=(wt*dark).sum(); wt=wt*np.where(dark,1.35,1) if dk<.5 else wt*dark; o[r,c]=int(np.argmax(wt))
    return o
def calm(pal,ix):      # a lone dot that is almost the colour of its surroundings joins them; highlights and lines stay
    h,w=ix.shape; o=ix.copy()
    for y in range(1,h-1):
        for x in range(1,w-1):
            v=ix[y,x]
            if pal[v][0]<0: continue
            q=ix[y-1:y+2,x-1:x+2].ravel(); q=np.delete(q,4)
            if (q==v).any(): continue
            n=np.bincount(q); m=int(np.argmax(n))
            if pal[m][0]>=0 and n[m]>=3 and np.abs(pal[m]-pal[v]).sum()<75: o[y,x]=m
    return o
KIND={'R1':'up43','R3':'d15','C14':'d2'}
for i in('k_guestbook','gc_rabbit','gc_giant'): KIND[i]='d2'
for i in('k_umbrella','k_shard','k_grandclock','k_candle','k_bell','k_herb','k_fire','sc_fire','sc_needle','k_shield','sc_chorus'): KIND[i]='chunk'
def get(s,i,a,bg,b):
    k=KIND.get(i,KIND.get(s,'')); info=k
    if s in('C2','C12') or i=='r_morn':
        P,Q=(11.9,10.3) if s=='C12' else (10.48,10.36) if s=='C2' else (10.28,10.24); e,p,q,ox,oy=own(a,b,P,Q); info=f'own {p:.3f} {q:.3f} e{e:.1f}'; px=sample(a,b,p,q,ox,oy)
    else:
        N,M={'up43':(192,108),'d15':(480,270),'d2':(512,288)}.get(k,(256,144)); 
        px=sample(a,b,W0/N,H0/M,0,0)
        if k=='chunk': bb=(b[0]//21.25*21.25,b[1]//21.25*21.25,b[2],b[3]); px=sample(a,(int(bb[0]),int(bb[1]),b[2],b[3]),10.625,10.625,0,0); c0=int(np.floor((bb[0]+2)/10.625)); r0=int(np.floor((bb[1]+2)/10.625)); px=px[:,(c0%2):][(r0%2):]
    al=key(px,bg); nc=28; px=quant(px,al,nc); pal,ix=index(px,al)
    if k=='up43': ix=epx(epx(ix))[1::3,1::3]
    if k=='d15': ix=shrink(pal,ix,1.5)
    if k=='d2': ix=shrink(pal,ix,max(1.5,max(ix.shape)/63))
    if k=='chunk':
        h,w=ix.shape; h-=h%2; w-=w%2; ix=ix[:h,:w]; B=ix.reshape(h//2,2,w//2,2).transpose(0,2,1,3).reshape(h//2,w//2,4); uni=(B==B[...,:1]).mean(2)
        md=np.array([[np.bincount(B[y,x]).argmax() for x in range(w//2)] for y in range(h//2)]); up=epx(md); flat=np.kron(uni==1,np.ones((2,2),bool)); ix=np.where(flat,up,ix)
    ix=calm(pal,ix); p,al=unindex(pal,ix); ys,xs=np.where(al); p=p[ys.min():ys.max()+1,xs.min():xs.max()+1]; al=al[ys.min():ys.max()+1,xs.min():xs.max()+1]
    return p,al,info
if __name__=='__main__':
    for s in (sys.argv[1].split(',') if len(sys.argv)>1 else rows):
        a,bg,d,m,bs=boxes(s)
        for (i,n),b in zip(rows[s],bs):
            p,al,info=get(s,i,a,bg,b); o=np.dstack([p,al*255]).astype('uint8'); Image.fromarray(o).save(OUT+i+'.png'); h,w=al.shape
            if info or max(h,w)>66: print(s,i,f'{w}x{h}',info)
