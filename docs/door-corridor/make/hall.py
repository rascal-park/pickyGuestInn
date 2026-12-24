# 복도 배경 손질. 새로 그리지 않고 받은 그림의 조각만 옮긴다.
# 1) 돌 아치를 걷어 평평한 벽으로 잇고, 빈 회벽 60줄을 빼서 문 높이에 맞춘다  2) 설명 칸에 걸친 약초를 가운데 칸의 회벽으로 덮는다  3) 가운데 칸을 한 번 더 이어 문 4개짜리를 만든다
import os,numpy as np; from PIL import Image
os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
a=np.array(Image.open('corridor.png').convert('RGB')).astype(float)
b=a.copy()
b[88:253,132:458]=a[88:253,510:836]; b[88:253,886:1213]=a[88:253,508:835]
for u,v,q in((121,132,slice(100,118)),(1213,1224,slice(1226,1244))): b[104:236,u:v]=np.minimum(a[424:556,u:v]*(np.median(a[170:236,q],(0,1))/np.median(a[424:556,q],(0,1))),255)*.86
b[44:90,180:228]=a[44:90,132:180]; b[44:90,1116:1166]=a[44:90,1166:1216]
# 돌 아치를 걷고 벽을 잇는다. 회벽 무늬는 위 칸에서, 판자는 오른쪽 끝 벽에서 가져온다
yy,xx=np.mgrid[:b.shape[0],:b.shape[1]]; T=b[100:250,548:800]; T=np.concatenate([T,T[::-1]]); base=T-T.mean((0,1)); PL=b[498:628,1264:1344].copy()
dk=PL[40:90].mean((0,2)); ln=[x for x in range(1,79) if dk[x]<dk.mean()*.78 and dk[x]==dk[max(0,x-5):x+6].min()]; print('판자 줄',ln); p0,p1=ln[0],ln[-1]; TILE=PL[:,p0:p1]
for cx in(294,672,1050):
    m=(yy>=306)&(yy<498)&np.where(yy>=426,abs(xx-cx)<=129,((xx-cx)/130.)**2+((yy-430)/124.)**2<=1)
    L=np.zeros((192,3)); R=L.copy()
    for k,y in enumerate(range(306,498)):
        q=np.where(m[y])[0]; a0,a1=(q[0],q[-1]) if len(q) else (cx-3,cx+3)
        L[k]=np.median(b[y,a0-30:a0-14],0); R[k]=np.median(b[y,a1+15:a1+31],0)
    for Q in(L,R):
        c=Q.copy()
        for k in range(192): Q[k]=np.median(c[max(0,k-14):k+15],0)
    for k,y in enumerate(range(306,498)):
        q=np.where(m[y])[0]
        if not len(q): continue
        u=((q-q[0])/max(1,q[-1]-q[0]))[:,None]; b[y,q]=np.clip(L[k]*(1-u)+R[k]*u+base[k%300,(q-(cx-126)).clip(0,251)],0,255)
    x0,x1=cx-126,cx+126; w=x1-x0; t=np.concatenate([TILE]*(w//TILE.shape[1]+2),1)[:,:w]
    side=np.concatenate([b[540:600,x0-24:x0-4],b[540:600,x1+4:x1+24]],1); b[498:628,x0:x1]=np.clip(t*(np.median(side,(0,1))/np.median(TILE[42:102],(0,1))),0,255)
Y0,Y1=425,485; h=np.concatenate([b[:Y0],b[Y1:]])
# 이음매 위아래 밝기 맞추기
hi=np.median(b[Y0-9:Y0],0); lo=np.median(b[Y1:Y1+9],0); W=b.shape[1]; g=np.ones((W,3)); br=(lo.mean(1)>110)&(hi.mean(1)>110)
for x in range(W):
    q=np.zeros(W,bool); q[max(0,x-30):x+31]=True; q&=br
    if q.sum()>8: g[x]=np.median(hi[q]/lo[q],0).clip(.75,1.3)
for x in list(range(84,132))+list(range(1212,1262)): g[x]=(np.median(hi[84:128] if x<700 else hi[1216:1260],0)/np.median(lo[84:128] if x<700 else lo[1216:1260],0)).clip(.75,1.4)
f=np.clip(1-np.arange(len(h)-Y0)/70,0,1)[:,None,None]; h[Y0:]=np.clip(h[Y0:]*(1+(g[None]-1)*f),0,255)
H,W=h.shape[:2]
four=np.concatenate([h[:,:862],h[:,480:]],1)
four[0:90,802:922]=h[0:90,612:732]; four[88:170,838:890]=four[168:250,838:890]   # 새로 생긴 기둥: 가운데 들보를 얹고 받침을 뺀다
cut=np.ones(four.shape[1],bool)   # 폰 너비(1344)에 네 칸이 들어가게, 기둥 바로 옆 회벽만 34줄씩 뺀다
for x in(128,426,502,808,884,1188,1264,1566): cut[x:x+34]=False
four=four[:,cut][:,55:1399]; four[570:]=h[570:]   # 바닥과 양탄자는 원래 복도 것 그대로
def night(im,lamps):   # 밤: 푸른 그늘에 등불 빛
    y,x=np.mgrid[:im.shape[0],:im.shape[1]].astype(float); L=np.zeros(y.shape)
    for lx,ly in lamps: L+=np.exp(-(((x-lx)/250)**2+((y-ly)/230)**2))
    P=np.exp(-((y-200)/120)**2)*.30; L=np.clip(L*.62+P,0,1); L=np.floor(L*14)/14
    sh=np.array([.68,.65,.76]); return np.clip(im*(sh+(np.array([1.06,1.0,.92])-sh)*L[...,None]),0,255).astype(np.uint8)
Image.fromarray(night(h,[(85,380),(1257,380)])).save('hall3.png'); Image.fromarray(night(four,[(30,380),(1314,380)])).save('hall4.png'); print(h.shape,four.shape)
r=Image.open('rooms.png')
for n,(x,y) in dict(hearth=(0,0),attic=(678,0),study=(0,384),table=(678,384)).items(): r.crop((x,y,x+666,y+372)).save(f'room_{n}.png')
