# 받은 그림의 부위(다리, 지팡이, 몸)를 나눠 칸 단위로 옮겨 없는 모션을 만든다. 새 색과 반투명은 만들지 않는다.
import sys,json,math,numpy as np; from PIL import Image
O=sys.argv[1]; W,H,G=272,216,200; YY,XX=np.mgrid[0:H,0:W]
P={r:[np.array(Image.open(f'{O}/phase{r}.png'))[:,c*W:c*W+W] for c in range(5)] for r in (1,2,3)}
Z=lambda:np.zeros((H,W,4),np.uint8)
def over(*ls):
    o=Z()
    for l in ls: m=l[...,3]>0; o[m]=l[m]
    return o
def cut(a,m): o=a.copy(); o[~m]=0; return o
def move(a,dx=0,dy=0,lean=0,y0=G,span=176):      # lean: 위로 갈수록 옆으로 미는 칸 수
    o=Z()
    for y in range(H):
        s=y-dy
        if 0<=s<H:
            d=int(round(dx+lean*(y0-s)/span)); r=np.zeros((W,4),np.uint8)
            if d>=0: r[d:]=a[s,:W-d]
            else: r[:d]=a[s,-d:]
            o[y]=r
    return o
def drop(a,n=45):   # 몸에서 떨어진 부스러기 점을 지운다
    a=a.copy(); m=a[...,3]>0; seen=~m
    for y,x in np.argwhere(m):
        if seen[y,x]: continue
        st=[(y,x)]; seen[y,x]=True; c=[]
        while st:
            u,v=st.pop(); c.append((u,v))
            for i,j in ((0,1),(0,-1),(1,0),(-1,0)):
                e,f=u+i,v+j
                if 0<=e<H and 0<=f<W and not seen[e,f]: seen[e,f]=True; st.append((e,f))
        if len(c)<n: c=np.array(c); a[c[:,0],c[:,1]]=0
    return a
def floor(a): a=a.copy(); a[G+1:]=0; return drop(a)
rb=lambda a:a[...,0].astype(int)-a[...,2]
def parts(r):
    a=P[r][0]; on=a[...,3]>0; d=rb(a); L=a[...,:3].astype(int).sum(-1)
    if r<3:
        cloth=(d<-6)|((d>48)&(L>230))
        l=on&~cloth&(YY>=153)&(XX<=119)&np.where(YY<175,XX>=97,XX>=88); q=on&~cloth&(YY>=153)&(XX>=137)&(XX<=np.where(YY<182,152,160))
    else: l=on&(YY>=168)&(XX>=106)&(XX<=121); q=on&(YY>=172)&(XX>=125)&(XX<=141)
    up=8 if r==3 else 0; c=178-(YY+up-90)*.125                       # 지팡이 중심선
    hand=(YY>=114-up)&(YY<=134-up)&(XX<184)
    head=(YY<92-up)&(XX>=np.where(YY<84-up,163,170))
    if r==3: head&=(XX>=166)&((d>45)|(XX>=172))
    st=on&~hand&(head|((abs(XX-c)<=6)&(YY>=92-up)&(YY<172-up))|((XX>=160)&(YY>=166-up)&(YY<200)&(XX>=163)))
    if r==3: st&=((d>30)|(XX>=172)|(YY>=150))
    s=cut(a,st)
    for y in range(112-up,137-up): s[y]=0; k=94-up+(y-112+up)%16; e=s[k].copy(); e[abs(np.arange(W)-c[k,0])>5]=0; s[y]=np.roll(e,-3,0)  # 손에 가려진 자루는 바로 위 자루를 옮겨 채운다
    b=drop(cut(a,on&~st&~l&~q),60)
    if r==3:                                                          # 지팡이 뒤에 가려진 문짝은 바로 왼쪽 칸 색으로 채운다
        for y in range(38,150):
            for x in range(150,171):
                if st[y,x] and b[y,x-1,3]: b[y,x]=b[y,x-1]
    return dict(hand=cut(b,(YY>=112-up)&(YY<=136-up)&(XX>=c-8)&(XX<186)),all=a,l=cut(a,l),r=cut(a,q),staff=s,body=b)
K={r:parts(r) for r in P}
def leg(p,sw,lift):   # 엉덩이는 두고 발로 갈수록 많이 움직인다
    return move(p,0,-lift,-sw,153,47)
def walk(r,n=8):
    k=K[r]; o=[]; stl=cut(k['l'],YY<172); sr=cut(k['r'],YY<172)
    for i in range(n):
        t=2*math.pi*i/n; f=lambda t:(round(6*math.cos(t)),round(6*max(0,-math.sin(t)))); b=-1 if i%4 in(1,2) else 0; (a,u),(c,v)=f(t),f(t+math.pi)
        o.append(floor(over(move(stl,0,b),move(sr,0,b),leg(k['l'],a,u),leg(k['r'],c,v),move(k['body'],0,b),move(k['staff'],0,b),move(k['hand'],0,b))))
    return o
def crouch(r,d,lean=0,dx=0,staff=0):   # 몸이 d칸 내려앉고 손이 세워 둔 지팡이를 따라 내려온다
    k=K[r]; return floor(over(k['l'],k['r'],move(k['body'],dx,d,lean),move(k['staff'],staff),move(k['hand'],dx,d,lean)))
def fl(r,c,dy,lean=0): return floor(move(P[r][c],0,dy,lean))
J=((XX*7+YY*13)%16+(XX//3*5+YY//3*11)%16)/2
def spread(a,b,R,cx,cy,glow):   # 문틈에서 바깥으로 번지며 앞 그림이 뒤 그림으로 바뀐다
    q=np.hypot(XX-cx,(YY-cy)*.9)+J; o=np.where((q<R)[...,None],b,a); e=(q>=R-5)&(q<R+4)&(o[...,3]>0); o[e]=glow; return o
pal=lambda a:np.unique(a[a[...,3]>0],axis=0); top=lambda a:max(pal(a),key=lambda c:int(c[0])*3+int(c[1])*6+int(c[2])).copy()
Y2=max(pal(P[2][0]),key=lambda c:int(c[0])+int(c[1])-int(c[2])).copy(); Y3=max(pal(P[3][0]),key=lambda c:int(c[0])+int(c[1])-int(c[2])//2).copy()
M={}
M['walk1'],M['walk2']=walk(1),walk(2)
M['walk3']=[fl(3,1,d,l) for d,l in ((0,4),(-1,5),(-3,6),(-4,6),(-3,5),(-1,4))]
M['seal3']=[P[3][0],fl(3,1,-2),fl(3,2,-3),fl(3,2,-5),fl(3,2,-6),fl(3,2,-5),fl(3,2,-3),fl(3,4,-1)]
M['turn12']=[P[1][0],crouch(1,2,-3),crouch(1,6,2),crouch(1,10,4,1),crouch(1,10,4,-1)]+[spread(crouch(1,10,4,x),crouch(2,10,4,x),R,116,86,Y2) for R,x in ((22,1),(45,-1),(72,1),(104,0))]+[crouch(2,10,4),crouch(2,5,0),crouch(2,1,-2),P[2][0]]
M['turn23']=[P[2][0],crouch(2,3,-3),crouch(2,9,3,1),crouch(2,13,5,-1),crouch(2,13,5,1)]+[spread(crouch(2,13,5,x),fl(3,0,13,3),R,116,88,Y3) for R,x in ((20,0),(42,1),(68,-1),(98,1),(126,0))]+[fl(3,0,11,2),fl(3,0,5),fl(3,1,-3),fl(3,0,-2),P[3][0]]
def fade(a,n):   # 위에서부터 빛 알갱이가 되어 흩어진다
    o=a.copy(); q=(YY-30)*.75+J*4; gone=q<n; e=(q>=n)&(q<n+9)&(a[...,3]>0); o[gone]=0; o[e]=Y3
    for y,x in np.argwhere(gone&(a[...,3]>0)&(q>n-34)&((XX*5+YY*3)%23==0)): o[max(0,y-int((n-q[y,x])*.6)),x]=Y3
    return o
kn=crouch(3,25,7)
M['down']=[P[3][0],crouch(3,2,-6),crouch(3,5,-3),crouch(3,10,1),crouch(3,16,4),crouch(3,21,6),kn,crouch(3,24,6),kn,kn]+[fade(kn,n) for n in (20,48,78,108,138,170)]
D={}
for n,f in M.items():
    a=np.concatenate(f,1); Image.fromarray(a).save(f'{O}/{n}.png',optimize=True); D[n]=len(f); al=a[...,3]
    print(n,len(f),'장, 반투명',int(((al>0)&(al<255)).sum()),'한 장 최대 색',max(len(pal(x)) for x in f),'맨아래',[int(np.nonzero(x[...,3].any(1))[0].max())+1-G if x[...,3].any() else None for x in f],'옆 잘림',int((a.reshape(H,-1,W,4)[:,:,[0,-1],3]>0).sum()))
json.dump(D,open(O+'/moves.json','w'))
if len(sys.argv)>2:
    for g,ns in (('a',('walk1','walk2','walk3','seal3')),('b',('turn12','turn23')),('c',('down',))):
        fs=[(n,i,x) for n in ns for i,x in enumerate(M[n])]; c=8; T=Image.new('RGB',(c*200,-(-len(fs)//c)*205),(150,110,120))
        for q,(n,i,x) in enumerate(fs): im=Image.fromarray(x[5:210,35:235]); T.paste(im,(q%c*200,q//c*205),im)
        T.save(f'{sys.argv[2]}/m{g}.png')
    T=Image.new('RGB',(1640,1230),(200,130,150))
    for q,x in enumerate((M['walk1'][1],M['walk1'][3],M['walk2'][5],M['turn12'][3],M['turn23'][3],M['down'][3],M['down'][6],M['down'][11])): im=Image.fromarray(x[5:210,35:240]).resize((410,410),0); T.paste(im,(q%4*410,q//4*410),im)
    T.crop((0,0,1640,820)).save(sys.argv[2]+'/mz.png')
