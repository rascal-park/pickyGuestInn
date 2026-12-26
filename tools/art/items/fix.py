import sys; sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from make import *
I=OUT; F=OUT.replace('out/','fin/'); os.makedirs(F,exist_ok=True)
op=lambda i:np.asarray(Image.open(I+i+'.png').convert('RGBA')).astype(int).copy()
def near(a,bad,rad=3):      # a stained dot takes the most common clean colour around it
    h,w=bad.shape; o=a.copy()
    for y,x in zip(*np.where(bad)):
        for r in range(1,rad+3):
            y0,x0=max(0,y-r),max(0,x-r); q=a[y0:y+r+1,x0:x+r+1]; ok=(q[...,3]>0)&~bad[y0:y+r+1,x0:x+r+1]
            if ok.sum()>=2: v,c=np.unique(q[ok],axis=0,return_counts=True); o[y,x]=v[c.argmax()]; break
        else: o[y,x]=0
    return o
def remap(a,mask,cols):      # keep light and dark, change the hue: brightest first
    lum=a[...,:3].sum(2)
    v=lum[mask]; e=np.quantile(v,np.linspace(1,0,len(cols)+1)); 
    for k,c in enumerate(cols): a[mask&(lum<=e[k])&(lum>=e[k+1]),:3]=c
    return a
def pad(a,W=66,H=66):
    h,w=a.shape[:2]; o=np.zeros((H,W,4),int); y,x=(H-h)//2,(W-w)//2; o[y:y+h,x:x+w]=a; return o
FLAT={'c_soup':(28,1),'r_morn':(18,2),'k_ledger':(16,2)}
DARK={'cc_crowd':(1.3,(134,92,160)),'e_chair':(1.2,(150,100,66)),'x_gamble':(1.25,(112,104,100)),'k_stove':(1.22,(108,108,116)),'gc_cook':(1.2,(116,120,128)),'e_gatekey':(1.2,(134,138,146)),'cc_peek':(1.2,(150,92,54)),'k_cane':(1.25,(150,100,64))}
def flat(a,n,rounds):      # speckled faces get calmer: a dot with at most one like it beside it joins the majority, but only when the two are close, so lines stay
    al=a[...,3]>0; pal,ix=index(quant(a[...,:3],al,n),al); h,w=ix.shape
    for _ in range(rounds):
        o=ix.copy()
        for y in range(1,h-1):
            for x in range(1,w-1):
                v=ix[y,x]
                if pal[v][0]<0: continue
                q=np.delete(ix[y-1:y+2,x-1:x+2].ravel(),4)
                if (q==v).sum()>1: continue
                c=np.bincount(q); m=int(c.argmax())
                if pal[m][0]>=0 and c[m]>=3 and np.abs(pal[m]-pal[v]).sum()<130: o[y,x]=m
        ix=o
    p,al=unindex(pal,ix); return np.dstack([p,al*255])
def biggest(m):
    lab=np.zeros(m.shape,int); n=0; best=(0,0)
    for y,x in zip(*np.where(m)):
        if lab[y,x]: continue
        n+=1; st=[(y,x)]; lab[y,x]=n; c=0
        while st:
            v,u=st.pop(); c+=1
            for dy in(-1,0,1):
                for dx in(-1,0,1):
                    yy,xx=v+dy,u+dx
                    if 0<=yy<m.shape[0] and 0<=xx<m.shape[1] and m[yy,xx] and not lab[yy,xx]: lab[yy,xx]=n; st.append((yy,xx))
        best=max(best,(c,n))
    return lab==best[1]
def shard(src):      # a piece broken out of the received steel shield, same dots and colours
    from PIL import ImageDraw
    a=src.copy(); al=a[...,3]>0; pal,ix=index(a[...,:3],al); ix=epx(epx(ix))[1::3,1::3]; p,al=unindex(pal,ix); h,w=al.shape
    cut=Image.new('1',(w,h)); ImageDraw.Draw(cut).polygon(CUT,fill=1); k=al&np.asarray(cut); k=biggest(k)
    o=np.zeros((h,w,4),int); o[k,:3]=p[k]; o[k,3]=255; red=k&(p[...,0]-p[...,1]>55)&(p[...,0]-p[...,2]>40); o=near(o,red)
    P=np.pad(k,1); brim=k&~(P[:-2,1:-1]&P[2:,1:-1]&P[1:-1,:-2]&P[1:-1,2:]); A=np.pad(al,1); own_=al&~(A[:-2,1:-1]&A[2:,1:-1]&A[1:-1,:-2]&A[1:-1,2:]); fresh=brim&~own_
    Q=np.pad(fresh,1); lit=k&~brim&(Q[:-2,1:-1]|Q[2:,1:-1]|Q[1:-1,:-2]|Q[1:-1,2:])
    o[lit,:3]=(196,192,184); o[brim,:3]=(38,32,36); ys,xs=np.where(k); return o[ys.min():ys.max()+1,xs.min():xs.max()+1]
CUT=[(0,18),(14,18),(20,26),(27,19),(33,31),(41,27),(43,40),(52,43),(48,53),(57,60),(46,66),(40,84),(0,84)]
def main():
    out={}; note={}
    for s in rows:
        bg=np.median(load(s)[:40].reshape(-1,3),0); kd='g' if bg[1]>200 else 'm' if bg[0]>200 else 'b'
        for i,_ in rows[s]:
            a=op(i); al=a[...,3]>0; r,g,b=a[...,0],a[...,1],a[...,2]
            st={'g':g-np.maximum(r,b)>18,'m':np.minimum(r,b)-g>30,'b':b-np.maximum(r,g)>25}[kd]&al
            if i=='k_hourglass': a[...,1]=np.where(st,(np.maximum(r,b)+g)//2-8,g); a[...,2]=np.where(st,np.maximum(b,g-4),b)
            elif i=='gc_bathkeeper':
                yy=np.arange(a.shape[0])[:,None]; up=st&(yy<28)&(g>150); a=remap(a,up,[(236,246,246),(206,228,232),(170,200,210)]); st2=st&~up; a[...,1]=np.where(st2,np.maximum(r,b),a[...,1])
            elif i=='gc_cook': a=remap(a,st,[(176,166,164)])
            elif i in('gc_courier','gc_dragon','k_solo','gc_ferryman'): pass
            elif st.any(): a=near(a,st)
            if i=='r_morn':
                yy=np.arange(a.shape[0])[:,None]; r,g,b=a[...,0],a[...,1],a[...,2]; m=(a[...,3]>0)&(yy<26)&(g>=r-8)&(g>150); a=remap(a,m,[(248,240,220),(214,200,178)])
            out[i]=a
    # one metal for the four medallions: the blank is what three of them agree on
    M=np.stack([pad(out[k]) for k in('e_ember','e_wall','e_warm')]); rgb=M[...,:3]; dull=(rgb.max(3)-rgb.min(3)<26)&(rgb.sum(3)<330)
    st=pad(out['e_step']); yy,xx=np.mgrid[:66,:66]; inner=(yy-32.5)**2+(xx-32.5)**2<21.5**2
    new=M[0].copy(); floor=np.array([80,72,77,255])
    for y,x in zip(*np.where(inner)):
        k=np.where(dull[:,y,x])[0]; new[y,x]=M[k[0],y,x] if len(k) and (yy[y,x]-32.5)**2+(xx[y,x]-32.5)**2>19**2 else floor
    boot=inner&(np.abs(st[...,:3]-[75,91,115]).sum(2)>38); boot=biggest(boot); new[boot]=st[boot]; out['e_step']=new
    # the generator's little star
    a=out['k_front']; a[22:30,46:56]=a[22:30,8:18][:,::-1]; 
    a=out['sc_chorus']; m=np.zeros(a.shape[:2],bool); q=a[30:38,48:57]; m[30:38,48:57]=((q[...,1]>85)&(q[...,2]>q[...,0]-6)&(q[...,2]-q[...,1]<92))|((q[...,0]>200)&(q[...,2]>190)); a=near(a,m,1); a[31,51,:3]=a[33,49,:3]=(238,160,60); out['sc_chorus']=a
    a=out['cc_firewood']; m=np.zeros(a.shape[:2],bool); q=a[33:41,48:56]; m[33:41,48:56]=(q[...,3]>0)&(q[...,2]>=q[...,0]-10)&(q[...,0]>70); a=near(a,m,1); al=np.pad(a[...,3]>0,1); edge=m&~(al[2:,1:-1]&al[1:-1,2:]); a[edge,:3]=(30,16,22)
    for _ in range(4):      # 69 wide: the calmest upright rows of bark go, so that every dot keeps its size
        w=a.shape[1]; cost=[(np.abs(a[:,x]-a[:,x+1]).sum(),x) for x in range(26,w-8)]; a=np.delete(a,min(cost)[1],1)
    out['cc_firewood']=a
    a=out['c_candle']; w=a.shape[1]; c=np.array([[a[y,x,0]-a[y,x,2] for x in range(w)] for y in range(a.shape[0])]); m=np.zeros(a.shape[:2],bool); m[35:44,35:43]=(c[35:44,35:43]<92)&(a[35:44,35:43,0]>140); out['c_candle']=near(a,m,1)
    # needles: the dark slots near the points made them look like scissors
    a=out['sc_needle']; dark=(a[...,3]>0)&(a[...,:3].sum(2)<200); seen=a[...,3]==0; 
    while True:
        p=np.pad(seen,1); n=seen|(dark&(p[:-2,1:-1]|p[2:,1:-1]|p[1:-1,:-2]|p[1:-1,2:]))
        if (n==seen).all(): break
        seen=n
    m=dark&~seen; m[40:]=False; a[m,:3]=(152,170,186)
    out['k_shard']=shard(out['x_glass'])
    for i,(n,k) in FLAT.items(): out[i]=flat(out[i],n,k)
    import redraw
    for i,f in redraw.ALL.items(): out[i]=f()
    # the tiles of the app are almost black (27,23,40): the darkest things get lighter faces and a rim on the side the light comes from
    for i,(up,rim) in DARK.items():
        a=out[i]; al=a[...,3]>0; L=(a[...,0]*3+a[...,1]*6+a[...,2])/10; face=al&(L>=34)&(L<120); a[face,:3]=np.minimum(230,a[face,:3]*up).astype(int)
        P=np.pad(al,1); edge=al&(L<60)&(~P[:-2,1:-1]|~P[1:-1,:-2]); a[edge,:3]=rim
    return out
if __name__=='__main__':
    o=main()
    for k,a in o.items(): Image.fromarray(a.astype('uint8')).save(F+k+'.png')
