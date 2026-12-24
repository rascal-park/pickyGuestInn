# -*- coding: utf-8 -*-
# 맵 시트를 칸마다 자르고, 설산과 오크 평야는 색만 밤으로 바꾼 뒤 같은 시트의 달을 옮긴다. 새로 그리지 않는다.
import sys,json,os,numpy as np; from PIL import Image
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from clean import opened
F=json.load(open(sys.argv[1])); O=sys.argv[2]; os.makedirs(O,exist_ok=True); A={k:opened(F,k) for k in('map1','map2','map3','map4','inn1')}
BOX=[(0,0),(678,0),(0,384),(678,384)]; cell=lambda s,i:A[s][BOX[i][1]:BOX[i][1]+372,BOX[i][0]:BOX[i][0]+666].copy()
sv=lambda a,n:Image.fromarray(np.clip(np.rint(a),0,255).astype(np.uint8)).save(f'{O}/{n}.png',optimize=True)
for i in range(15): sv(cell(f'map{i//4+1}',i%4),f'{i:02d}')
for i,n in enumerate(('shop','room','board','hall')): sv(cell('inn1',i),'inn_'+n)
def lum(a): return a@np.array((.3,.59,.11))
def grade(a,dark,mid,lite,keep,gam,top):            # 밝기를 밤 색 세 단계에 옮기고 원래 색을 keep 만큼 남긴다
    L=np.clip(lum(a)/255,0,1)**gam*top; t=np.array((dark,mid,lite),float); q=np.dstack([np.interp(L,(0,.5,1),t[:,c]) for c in range(3)])
    own=a*(L/np.maximum(lum(a)/255,.02))[...,None]; return q*(1-keep)+own*keep
def moon(a,src,c,r,at,R,add=1.):                    # 달과 그 둘레 빛만 더한다
    y,x=c; s=src[y-R:y+R+1,x-R:x+R+1].astype(float); yy,xx=np.mgrid[-R:R+1,-R:R+1]; d=np.hypot(yy,xx); base=np.median(s[(d>R-3)&(d<=R)],0); Y,X=at
    y0,x0=max(0,R-Y),max(0,R-X); T=a[Y-R+y0:Y+R+1,X-R+x0:X+R+1]; s=s[y0:y0+T.shape[0],x0:x0+T.shape[1]]; d=d[y0:y0+T.shape[0],x0:x0+T.shape[1]]
    g=np.clip(s-base,0,None)*(d<=R)[...,None]*add; T[:]=np.where((d<=r)[...,None],s,np.maximum(T,np.minimum(T+g,s+20)))
def light(a,o,m,k):                                 # 불빛은 원래 색을 살린다
    a[m]=(o*k)[m]
Q=cell('map2',1).astype(float); W=cell('map3',2).astype(float); M=cell('map1',1); yy,xx=np.mgrid[0:372,0:666]
gate=(xx>318)&(xx<355)&(yy<0); hut=(xx>438)&(xx<486)&(yy>146)&(yy<172)&(W[...,0]>W[...,2]+40)&(lum(W)>95)
MC=(52,271); print('달 밝기',lum(M[MC[0]-4:MC[0]+5,MC[1]-4:MC[1]+5].astype(float)).mean())
V=dict(night=((8,12,30),(52,74,118),(168,192,226),.22,1.15,.80),deep=((6,7,20),(38,44,88),(140,150,205),.16,1.3,.72),dawn=((16,16,38),(92,82,128),(236,196,190),.34,1.12,.86))
for n,(o,at,lit) in {'05':(Q,(44,430),gate),'10':(W,(44,300),hut)}.items():
    for v,p in V.items():
        a=grade(o,*p)
        if n=='05': sv(a,f'{n}_{v}'); continue      # 오크 평야는 달을 전투 맵에서 문 위에 놓고, 문 안쪽 새벽빛도 밤으로 덮는다
        if v!='dawn': moon(a,M,MC,21,at,40)
        else: moon(a,M,MC,21,(at[0]+4,at[1]),24,.4)
        light(a,o,lit,1.0 if v!='dawn' else .95); sv(a,f'{n}_{v}')
