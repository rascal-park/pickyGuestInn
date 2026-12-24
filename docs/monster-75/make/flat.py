# -*- coding: utf-8 -*-
# 바닥 무늬 이어 붙이기
import numpy as np
def quilt(a,rects,B,h,w,seed,flat=False):                 # 경계의 색 차이가 가장 작은 조각을 골라 가장 티 안 나는 줄로 잇는다
    rng=np.random.default_rng(seed); O=B//3; st=B-O; P=[]
    for x0,y0,x1,y1 in rects:
        bh=min(B,y1-y0); 
        for y in range(y0,y1-bh+1,3):
            for x in range(x0,x1-B+1,3): P.append(a[np.clip(np.arange(y,y+B),0,y1-1)][:,x:x+B] if bh==B else np.concatenate([a[y0:y1],a[y0:y1][::-1]])[:B,x:x+B])
    P=np.array(P,np.float32); P=P if flat else np.concatenate([P,P[:,:,::-1]]); used=np.zeros(len(P))[:1500]
    if len(P)>1500: P=P[rng.permutation(len(P))[:1500]]
    nh,nw=-(-(h-O)//st),-(-(w-O)//st); o=np.zeros((nh*st+O,nw*st+O,3),np.float32); last=-1
    def cut(e):                                 # 세로 이음줄
        c=e.copy()
        for i in range(1,len(c)): q=np.pad(c[i-1],1,constant_values=1e12); c[i]+=np.minimum(np.minimum(q[:-2],q[1:-1]),q[2:])
        j=int(c[-1].argmin()); m=np.zeros(e.shape,bool)
        for i in range(len(c)-1,-1,-1):
            m[i,j:]=1
            if i: k=range(max(0,j-1),min(e.shape[1],j+2)); j=min(k,key=lambda t:c[i-1,t])
        return m
    for r in range(nh):
        for c in range(nw):
            y,x=r*st,c*st; T=o[y:y+B,x:x+B]; e=np.zeros(len(P))
            if c: e+=((P[:,:,:O]-T[:,:O])**2).sum((1,2,3))
            if r: e+=((P[:,:O]-T[:O])**2).sum((1,2,3))
            used*=.97; e=(e+e.mean()*.02)*(1+used)
            k=int(rng.choice(np.argsort(e)[:5])) if r or c else int(rng.integers(len(P))); p=P[k]; used+=1.5*(np.abs(P[:,::4,::4]-p[::4,::4]).mean((1,2,3))<14); used[k]+=1; m=np.ones((B,B),bool)
            if c: m[:,:O]&=cut(((p[:,:O]-T[:,:O])**2).sum(-1))
            if r: m[:O]&=cut(((p[:O]-T[:O])**2).sum(-1).T).T
            T[m]=p[m]
    return o[:h,:w]
