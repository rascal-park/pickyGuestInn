# 숨쉬기 4장(허리와 옷단 줄 되풀이)과 맞음 2장(줄마다 옆으로 밀기). 점을 옮기기만 하고 새로 그리지 않는다
import sys,numpy as np; from PIL import Image
O=sys.argv[1]; W,H,PY=272,216,200
for r in (1,2,3):
    g=np.array(Image.open(f'{O}/phase{r}.png'))[:,:W]; cut=[PY-round(176*q) for q in (.40,.17)]; fr=[]
    for n in (0,1,2,1):
        rows=list(range(H)); [rows.insert(c,c) for c in sorted(cut[:n],reverse=True)]; fr.append(g[rows[n:]])
    for amp in (9,4):
        h=np.zeros_like(g)
        for y in range(H): d=max(0,round((PY-y)/176*amp)); h[y,:W-d]=g[y,d:]
        fr.append(h)
    a=np.concatenate(fr,1); Image.fromarray(a).save(f'{O}/body{r}.png'); print(r,'발밑',[int(np.nonzero(x[...,3].any(1))[0].max())-PY+1 for x in fr],'색',len(np.unique(a[a[...,3]>0],axis=0)),'맨 위 여백',[int(np.nonzero(x[...,3].any(1))[0].min()) for x in fr])
