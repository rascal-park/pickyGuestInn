import sys,json,os; S,O=sys.argv[1:3]; sys.path.insert(0,S+'/gd/t'); import numpy as np; from PIL import Image; from design_sheet import pack,palette,snap
A=np.array(Image.open(S+'/gd/cut.png')); X=[0,270,522,808,1096,1344]; Y=[0,256,508,756]; CW,CH,PX,PY=272,216,124,200; K=228/176; os.makedirs(O,exist_ok=True)
L=A[...,:3]@np.array((.3,.59,.11)); note=[]; out=[]
for r in range(3):
    row=[]
    for c in range(5):
        a=A[Y[r]:Y[r+1],X[c]:X[c+1]].copy(); on=a[...,3]>0
        # 발: 아래 8% 안에서 금색(열쇠)과 이펙트가 아닌 회갈색 장화
        rgb=a[...,:3].astype(int); boot=on&(rgb[...,0]-rgb[...,2]<62)&(rgb.sum(-1)<430); H=boot.shape[0]
        cnt=boot[:, :].sum(1); ys=np.nonzero(cnt>=5)[0]; foot=ys.max()
        xs=np.nonzero(boot[foot-26:foot+1].sum(0)>=7)[0]; row.append((a,foot,xs.min(),xs.max()))
    out.append(row); print('단계',r+1,'발밑 y',[int(q[1])+Y[r] for q in row],'발 좌우',[(int(q[2])+X[i],int(q[3])+X[i]) for i,q in enumerate(row)])
np.save(S+'/gd/feet.npy',np.array([[(q[1],q[2],q[3]) for q in r] for r in out]))
FIX=json.load(open(S+'/gd/fix.json')) if os.path.exists(S+'/gd/fix.json') else {}
def cells(a,foot,mid,ox,oy):
    y=np.floor(foot+1+(np.arange(CH)-PY)*K+oy).astype(int); x=np.floor(mid+(np.arange(CW)-PX)*K+ox).astype(int); g=np.zeros((CH,CW,4),np.uint8); v=(y>=0)&(y<a.shape[0]); h=(x>=0)&(x<a.shape[1]); g[np.ix_(v,h)]=a[np.ix_(y[v],x[h])]; return g
best=None
for i in range(4):                       # 고르는 위치 16가지 중 원본과 가장 비슷한 곳을 모든 장에 똑같이 쓴다
    for j in range(4):
        a,f,l,rr=out[0][0]; g=cells(a,f,(l+rr)/2,i*K/4+.01,j*K/4+.01); yy,xx=np.mgrid[0:a.shape[0],0:a.shape[1]]; cy=np.clip(np.floor((yy-f-1)/K).astype(int)+PY,0,CH-1); cx=np.clip(np.floor((xx-(l+rr)/2)/K).astype(int)+PX,0,CW-1); e=np.abs(g[cy,cx].astype(int)-a.astype(int))[a[...,3]>0].sum(); best=min(best or (9e18,),(e,i*K/4+.01,j*K/4+.01))
for r,row in enumerate(out):
    fr=[]
    for c,(a,f,l,rr) in enumerate(row):
        q=FIX.get(f'{r}{c}'); f,mid=(q[0]-Y[r],q[1]-X[c]) if q else (f,(l+rr)/2); fr.append(cells(a,f,mid,*best[1:]))
    sh=np.concatenate(fr,1); al=sh[...,3]>0; p=np.pad(al,1); nb=sum(p[1+y:1+y+CH,1+x:1+x+CW*5].astype(int) for y in(-1,0,1) for x in(-1,0,1) if x or y); sh[al&(nb==0)]=0
    was=len(np.unique(pack(sh[sh[...,3]>0]))); sh=snap(sh,palette(pack(sh[sh[...,3]>0]).ravel(),48)); Image.fromarray(sh).save(f'{O}/phase{r+1}.png'); al=sh[...,3]; fs=[sh[:,i*CW:i*CW+CW,3]>0 for i in range(5)]
    print('단계',r+1,'색',was,'→',len(np.unique(pack(sh[al>0]))),'반투명',int(((al>0)&(al<255)).sum()),'키',[int(PY-np.nonzero(q.any(1))[0].min()) for q in fs],'맨아래',[int(np.nonzero(q.any(1))[0].max())-PY+1 for q in fs],'좌우',[(int(np.nonzero(q.any(0))[0].min()),int(np.nonzero(q.any(0))[0].max())) for q in fs])
Z=Image.new('RGB',(CW*5,CH*3),(150,110,120)); [Z.paste(i,(0,CH*r),i) for r in range(3) for i in [Image.open(f'{O}/phase{r+1}.png')]]; Z.save(S+'/gd/z.png')
