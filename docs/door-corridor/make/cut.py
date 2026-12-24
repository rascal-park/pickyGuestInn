# 받은 시트 → 문 18개. 별 표시를 걷고, 초록 배경을 지우고, 원본 크기 그대로 자른다. 다시 그리지 않는다.
import os,json,numpy as np; from PIL import Image
D=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); os.chdir(D); os.makedirs('doors',exist_ok=True)
def opened(f):
    a=np.array(Image.open(f).convert('RGB')); s=(slice(610,692),slice(1198,1280)); al=np.array(Image.open('make/star.png')).astype(float)[...,None]/255
    p=a[s].astype(float); a[s]=np.clip(np.rint(np.where(al>0,(p-255*al)/(1-al),p)),0,255); return a
def sh(m,y,x): p=np.pad(m,1); return p[1+y:1+y+m.shape[0],1+x:1+x+m.shape[1]]
def grow(m): return m|sh(m,0,1)|sh(m,0,-1)|sh(m,1,0)|sh(m,-1,0)
a=opened('src/doors.png').astype(int); k=a[...,1]-np.maximum(a[...,0],a[...,2]); bg=k>120
for _ in range(40):
    n=bg|(grow(bg)&(k>58))
    if (n==bg).all(): break
    bg=n
# 문 밑으로 새던 빛은 초록 배경과 섞여 있어 지운다. 빛은 효과로 다시 넣는다
bg[735:756,268:430]=bg[735:756,268:430]|(k[735:756,268:430]>10)|(a[735:756,268:430,1]>200)
rim=grow(grow(bg)); e=np.clip(k,0,None)*(rim&~bg); a[...,1]-=e
A=np.dstack([np.clip(a,0,255),np.where(bg,0,255)]).astype(np.uint8); X=np.linspace(0,1344,7).astype(int); Y=[0,252,503,756]; M=[]
for i in range(18):
    r,c=divmod(i,6); z=A[Y[r]:Y[r+1],X[c]-14 if c else 0:X[c+1]+(14 if c<5 else 0)].copy(); m=z[...,3]>0
    # 이어진 덩어리 가운데 이 칸의 문에 속한 것만
    seen=np.zeros(m.shape,bool); keep=np.zeros(m.shape,bool); w=m.shape[1]; x0=14 if c else 0; x1=x0+224
    for y0,xx in np.argwhere(m):
        if seen[y0,xx]: continue
        st=[(y0,xx)]; seen[y0,xx]=1; o=[]
        while st:
            y,x=st.pop(); o.append((y,x))
            for u,v in((y-1,x),(y+1,x),(y,x-1),(y,x+1),(y-1,x-1),(y+1,x+1),(y-1,x+1),(y+1,x-1)):
                if 0<=u<m.shape[0] and 0<=v<w and m[u,v] and not seen[u,v]: seen[u,v]=1; st.append((u,v))
        o=np.array(o); cx=o[:,1].mean()
        if len(o)>=8 and x0<=cx<x1: keep[o[:,0],o[:,1]]=1
    z[~keep]=0
    if i in(6,8,9,10,11,15,17):   # 그림에 초록이 없는 문: 틈에 남은 배경색을 걷는다
        q=z.astype(int); g=q[...,1]-np.maximum(q[...,0],q[...,2]); z[g>40]=0; z[...,1]=np.clip(q[...,1]-np.clip(g,0,40),0,255)*(z[...,3]>0)
    # 문 양옆에 딸려 온 벽 아랫단은 복도 벽과 어긋나 뺀다 (시트 좌표)
    yy,xx=np.mgrid[:z.shape[0],:z.shape[1]]; yy=yy+Y[r]; xx=xx+(X[c]-14 if c else 0)
    if i==13: z[(yy>=716)&((xx<268)|(xx>403))]=0
    if i==15: z[(yy>=714)&((xx<712)|(xx>846))]=0
    if i==16: z[(yy>=716)&((xx<940+(yy-716)*.75)|(xx>1077-(yy-716)*.75))]=0
    if i==17: z[(yy>=716)&((xx<1166)|(xx>1301))]=0
    if i==8: q=z.astype(int); z[((xx<484)|(xx>637))&(q[...,1]>=q[...,0]-10)&(q[...,1]>60)&(q[...,2]<q[...,1]*.75)]=0   # 톱니 안쪽에 남은 연두
    keep=z[...,3]>0; ys,xs=np.where(keep); z=z[ys.min():ys.max()+1,xs.min():xs.max()+1]; Image.fromarray(z).save(f'doors/{i:02}.png'); M.append([z.shape[1],z.shape[0],int(xs.min()+(X[c]-14 if c else 0)),int(ys.min())+Y[r]])
print(M); json.dump(M,open('doors/doors.json','w'))
for n in('corridor','rooms'): Image.fromarray(opened(f'src/{n}.png')).save(f'{n}.png')
s=Image.new('RGB',(1344,780),(70,60,90))
for i,(w,h,_,_) in enumerate(M): d=Image.open(f'doors/{i:02}.png'); s.paste(d,((i%6)*224+(224-w)//2,(i//6+1)*258-h),d)
s.save('/private/tmp/claude-501/s/291089724740/scratchpad/door/sheet.png')
