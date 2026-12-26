import sys; sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from grid import *
W0,H0=2720,1530
GRID={'R1':(192,108),'R3':(480,270),'R4':(128,72),'C14':(512,288)}
def fit(a,N,M):
    "median colour of every cell + how uneven the cells are"
    xs=np.arange(N+1)*W0/N; ys=np.arange(M+1)*H0/M
    out=np.zeros((M,N,3)); 
    for r in range(M):
        y0,y1=ys[r],ys[r+1]; q=(y1-y0)*.22
        A=a[int(round(y0+q)):max(int(round(y1-q)),int(round(y0+q))+1)]
        for c in range(N):
            x0,x1=xs[c],xs[c+1]; q2=(x1-x0)*.22
            out[r,c]=np.median(A[:,int(round(x0+q2)):max(int(round(x1-q2)),int(round(x0+q2))+1)].reshape(-1,3),0)
    return out
def score(a,box,P,Q,ox,oy):
    x0,y0,x1,y1=box; c=a[y0:y1,x0:x1]; xi=((np.arange(x0,x1)+.5-ox)//P).astype(int); yi=((np.arange(y0,y1)+.5-oy)//Q).astype(int); xi-=xi.min(); yi-=yi.min()
    k=yi[:,None]*(xi.max()+1)+xi[None]; n=k.max()+1; cnt=np.bincount(k.ravel(),minlength=n); e=0
    for ch in range(3):
        v=c[...,ch].ravel(); s=np.bincount(k.ravel(),v,n)/np.maximum(cnt,1); e+=((v-s[k.ravel()])**2).mean()
    return e**.5
if __name__=='__main__':
    for s in rows:
        a,bg,d,m,bs=boxes(s); r=[]
        for (i,n),b in zip(rows[s],bs):
            r.append(i+' '+' '.join(f'{N}:{score(a,b,W0/N,H0/M,0,0):.1f}' for N,M in((128,72),(192,108),(256,144),(480,270),(512,288))))
        print(s,' | '.join(r))
