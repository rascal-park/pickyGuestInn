import sys,numpy as np; from PIL import Image
S=sys.argv[1]; A=np.array(Image.open(S+'/gd/src.png').convert('RGB')); a=A.astype(float); H,W=a.shape[:2]
L=a[...,0]*.3+a[...,1]*.59+a[...,2]*.11
def sh(m,y,x,f): p=np.pad(m,1,constant_values=f); return p[1+y:1+y+m.shape[0],1+x:1+x+m.shape[1]]
N4=((0,1),(0,-1),(1,0),(-1,0))
g=np.max([np.abs(np.roll(a,(y,x),(0,1))-a).max(-1) for y,x in N4],0)
def flood(seed,ok):
    q=seed&ok
    while 1:
        n=q.copy()
        for y,x in N4: n|=sh(q,y,x,False)
        n&=ok
        if (n==q).all(): return q
        q=n
def comps(m):
    lab=np.zeros(m.shape,int); k=0; out=[]
    for y,x in np.argwhere(m):
        if lab[y,x]: continue
        k+=1; st=[(y,x)]; lab[y,x]=k; c=[]
        while st:
            p,q=st.pop(); c.append((p,q))
            for i in(-1,0,1):
                for j in(-1,0,1):
                    u,v=p+i,q+j
                    if 0<=u<m.shape[0] and 0<=v<m.shape[1] and m[u,v] and not lab[u,v]: lab[u,v]=k; st.append((u,v))
        out.append(np.array(c))
    return out
ref=np.array((26,34,45.)); d=np.sqrt(((a-ref)**2).sum(-1))
# 번짐: 배경에서 이어지고, 이웃과 색 차이가 작고, 외곽선만큼 어둡지 않은 곳
T,LM,D=[float(v) for v in sys.argv[2:5]]
warm=a[...,0]-a[...,2]                       # 외곽선은 붉은 쪽, 배경은 푸른 쪽
teal=(a[...,1]-a[...,0]>13)|(a[...,2]-a[...,0]>27)
ok=(((g<T)&(L>=25.5)&(L<LM))|(d<D))&~teal
b=np.zeros((H,W),bool); b[[0,-1]]=1; b[:,[0,-1]]=1; bg=flood(b,ok)
for _ in range(2):                           # 가장자리에 남은 번짐 한두 줄: 바깥보다 밝지 않고 외곽선보다 밝은 점
    n=np.zeros_like(bg)
    for y,x in N4: n|=sh(bg,y,x,False)
    out=np.max([np.where(sh(bg,y,x,False),sh(L,y,x,0),0) for y,x in N4],0)
    bg|=n&~bg&(L>=25.5)&(L<=out+6)&(d<70)
# 갇힌 배경 (다리 사이, 열쇠 고리 안)
soft=np.array(Image.fromarray(np.clip(g,0,255).astype(np.uint8)).resize((W,H)))
R=np.zeros((H,W),bool); R[505:,560:790]=1; R[505:,985:1075]=1; R[600:,1245:1275]=1      # 3단계 3·4·5번 장: 빛 이펙트 뒤에 갇힌 배경
for c in comps(~bg&~teal&(g<T)&((d<11)|(R&(d<34)&(L>=24)))):
    v=a[c[:,0],c[:,1]]; flat=np.sqrt(((v.mean(0)-ref)**2).sum())<9 and v.std(0).max()<4.5
    if len(c)>=14 and (flat or R[c[0][0],c[0][1]]): bg[c[:,0],c[:,1]]=True
Q=np.zeros((H,W),bool); Q[340:455,990:1085]=1; Q[385:432,960:1024]=0; Q[515:700,560:600]=1; Q[515:600,700:726]=1; Q[515:720,755:795]=1; Q[590:720,560:612]=1; Q[590:720,1030:1075]=1; Q[700:750,820:880]=1
bg|=flood(bg&Q|(sh(bg,0,1,False)|sh(bg,0,-1,False)|sh(bg,1,0,False)|sh(bg,-1,0,False))&Q&(L<100),Q&(L<100)&(L>=24)&~teal)
m=~bg; keep=np.zeros_like(m); info=[]
for c in comps(m):
    s=len(c); y,x=c[:,0],c[:,1]; fill=s/((np.ptp(y)+1)*(np.ptp(x)+1)); hi=np.percentile(L[y,x],80)
    if s>=2500 or (s>=70 and hi>95): keep[y,x]=1; info.append((s,int(x.min()),int(y.min()),round(fill,2)))
o=np.dstack([A,keep*255]).astype(np.uint8); o[~keep]=0; Image.fromarray(o).save(S+'/gd/cut.png'); print(len(info),sorted(info)[:40])
c=np.full((H,W,3),(205,120,190),np.uint8); c[keep]=A[keep]; Image.fromarray(c).save(S+'/gd/cutv.png')
