# 다듬은 판. moves.py의 부위 나누기를 그대로 쓰고 결과는 v2/ 에만 쓴다.
import sys,os; SRC=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'moves.py')).read(); exec(SRC.split('\nM={}\n')[0]); exec('def fade('+SRC.split('def fade(')[1].split('\nkn=')[0])
def fix3():      # 3단계 지팡이는 기울기가 달라 따로 나눈다
    a=P[3][0]; on=a[...,3]>0; d=rb(a); c=181-(YY-90)*.2; hand=on&(YY>=113)&(YY<=128)&(XX>=163)&(XX<186)
    st=on&~hand&(((YY<84)&(XX>=166)&((d>45)|(XX>=172))&~((XX<176)&(YY>=70)&(a[...,:3].astype(int).sum(-1)<330)))|((abs(XX-c)<=4)&(YY>=80)&(YY<158))|((YY>=155)&(XX>=163)))
    s=cut(a,st)
    for y in range(104,130):
        q=90+(y-104)%12; e=s[q].copy(); e[abs(np.arange(W)-c[q,0])>4]=0; s[y]=np.roll(e,int(round(c[y,0]-c[q,0])),0)
    legs=(K[3]['l'][...,3]>0)|(K[3]['r'][...,3]>0); b=cut(a,on&~st&~legs); b[(XX>=171)&((YY<113)|((YY>129)&(YY<152)))]=0
    for y in range(38,150):
        for x in range(150,171):
            if st[y,x] and b[y,x-1,3]: b[y,x]=b[y,x-1]
    b=drop(b,60); K[3].update(staff=s,body=b,hand=cut(b,hand))
fix3()
OUT=O+'/v2'; sin=lambda t:math.sin(2*math.pi*t)
def hem(a,s,y0=150,span=36,skip=None):      # 옷자락: 아래로 갈수록 s칸까지 옆으로 흔들린다
    o=a.copy()
    for y in range(y0,H):
        d=int(round(s*min(1.2,(y-y0)/span)))
        if d: o[y]=0; r=a[y]; o[y,max(0,d):W+min(0,d)]=r[max(0,-d):W-max(0,d)]
    return o
def arm(b,s):                       # 늘어뜨린 팔 흔들기. 비는 자리는 바로 옆 칸으로 채운다
    o=b.copy(); x0,x1,y0,y1=86,102,119,153
    for y in range(y0,y1+1):
        d=int(round(s*(y-y0)/(y1-y0)))
        if not d: continue
        seg=b[y,x0:x1+1].copy(); o[y,x0:x1+1]=b[y,x0-1] if d>0 else b[y,x1+1]; m=seg[:,3]>0; o[y,x0+d:x1+1+d][m]=seg[m]
    return o
def squash(a,d,y0=153,y1=188):      # 몸이 d칸 내려앉을 때 옷자락은 바닥에 닿아 접힌다 (줄을 솎아 냄)
    o=Z(); e=min(G,y1+d)
    for y in range(H):
        s=y-d if y<y0+d else (int(round(y0+(y-y0-d)*(y1-y0)/max(1,e-y0-d))) if y<=e else -1)
        if 0<=s<H: o[y]=a[s]
    return o
def pose(r,d=0,lean=0,dx=0,sway=0,sl=0,up=0,body=None,swing=0):    # sl: 지팡이 기울기, up: 지팡이와 손을 드는 칸 수
    k=K[r]; b=k['body'] if body is None else body; h=k['hand']
    if swing: b=arm(b,swing)
    if up:                          # 팔은 어깨에서 손으로 갈수록 많이 올라간다
        b=b.copy(); c=b.copy(); box=(YY>=106)&(YY<=136)&(XX>=148)&(XX<186)&(b[...,3]>0); b[box]=0
        for x in range(148,186):
            u=int(round(up*min(1,(x-148)/22))); ys=np.nonzero(box[:,x])[0]; b[ys-u,x]=c[ys,x]
        h=move(h,0,-up)
    b=hem(b,sway); b=squash(b,d); a=1 if d>=0 else 0
    return floor(over(k['l'],k['r'],move(b,dx,0,lean),move(k['staff'],0,-up,sl),move(h,dx,d,lean)))
def walk2(r,n=10):
    k=K[r]; o=[]; stl=cut(k['l'],YY<172); sr=cut(k['r'],YY<172)
    for i in range(n):
        t=i/n; f=lambda t:(round(7*math.cos(2*math.pi*t)),round(7*max(0,-sin(t)))); (a,u),(c,v)=f(t),f(t+.5)
        b=[0,-1,-2,-1,0][i%5]; sw=-2.6*math.cos(2*math.pi*(t-.12)); B=hem(arm(k['body'],-5*math.cos(2*math.pi*t)),sw); lean=2+1.2*sin(t)
        o.append(floor(over(move(stl,0,b),move(sr,0,b),leg(k['l'],a,u),leg(k['r'],c,v),move(B,0,b,lean),move(k['staff'],0,b,lean),move(k['hand'],0,b,lean))))
    return o
def fly(n=10):                      # 3단계: 떠서 앞으로 기울고 다리와 옷자락은 뒤로 끌린다
    k=K[3]; o=[]
    for i in range(n):
        t=i/n; y=round(-4+3*sin(t)); s=-5-2.5*sin(t-.2); L=lambda p,e:move(p,0,y,-s*1.1+e,165,35)
        o.append(floor(over(L(k['l'],0),L(k['r'],sin(t)),move(hem(k['body'],s),0,y,6),move(k['staff'],0,y,6),move(k['hand'],0,y,6))))
    return o
# --- 3단계 문 여닫기 ---
B3=K[3]['body']; bright=(B3[...,3]>0)&(B3[...,:3].astype(int).sum(-1)>470); purple=(B3[...,3]>0)&(B3[...,2].astype(int)>150)&(B3[...,0]<215)
def fill(m,seeds):
    q=np.zeros((H,W),bool); st=[s for s in seeds if m[s]]
    for s in st: q[s]=True
    while st:
        y,x=st.pop()
        for i,j in ((0,1),(0,-1),(1,0),(-1,0)):
            e,f=y+i,x+j
            if 0<=e<H and 0<=f<W and m[e,f] and not q[e,f]: q[e,f]=True; st.append((e,f))
    return q
SKY=fill((bright|purple)&(YY>=39)&(YY<=148)&(XX>=84)&(XX<=139),[(60,105),(45,110),(75,95),(128,103),(135,88),(100,87)])
XR=np.interp(np.arange(H),[0,73,78,82,84,90,100,106,109,112,113,129,130,132,135,150,152],[140,140,146,151,154,158,160,161,163,168,190,190,166,156,148,157,158])[:,None]   # 오른쪽 어깨, 팔, 옷자락의 바깥선
LW=(XX>=47)&(XX<=82)&(YY<=152)&(B3[...,3]>0); RW=(XX>=141)&(XX>XR)&(YY<=150)&(XX<=172)&(B3[...,3]>0)
def jamb():                          # 문짝에 가려졌던 기둥: 1단계 돌기둥에서 사슬 없는 줄을 골라 3단계 아치 돌 색으로 바꾼다
    o=Z(); a=P[1][0]; st=P[3][0][24:46,84:134].reshape(-1,4); st=st[(st[:,3]>0)&(rb(st)>20)]; q=np.unique(st,axis=0); q=q[np.argsort(q[:,:3].astype(int).sum(1))]
    for y in range(46,153):
        g=y if y>=139 else 74+min((y-46)%40,39-(y-46)%40); r=a[g,70:85].copy(); L=r[:,:3].astype(int).sum(1); r[:]=q[np.clip(((L-60)/390*len(q)*.62).astype(int),0,len(q)-1)]; r[0]=q[0]
        o[y,70:85]=r; o[y,137:152]=r[::-1]
    return o
JAMB=jamb()
def doors(w,b=None):                 # w=1 활짝 열림, 0 옆에서 본 문, -1 닫힘
    b=B3 if b is None else b
    if w>=1: return b
    o=b.copy(); o[LW]=0; o[RW]=0; m=(o[...,3]==0)&(JAMB[...,3]>0)&(YY<=150); o[m]=JAMB[m]; n=abs(w)
    if w>0:
        wl=max(3,int(round(33*n))); wr=max(3,int(round(29*n)))
        for i in range(wl): x=82-i; s=82-int(i*33/wl); v=LW[:,s]&LW[:,x]; o[v,x]=b[v,s]
        for i in range(wr):
            x=141+i; s=141+int(i*29/wr); v=RW[:,s]&RW[:,x]; o[v,x]=b[v,s]
    else:
        wl=max(3,int(round(28*n)))
        for i in range(wl):
            s=82-int(i*31/wl); v=SKY[:,84+i]&LW[:,s]; o[v,84+i]=b[v,s]; x=139-i; v=SKY[:,x]&LW[:,s]; o[v,x]=b[v,s]
        if n==1: v=SKY&(XX>=111)&(XX<=112); o[v]=Y3
    return o
def loose(a,t,amp=3):                # 몸과 떨어져 떠 있는 열쇠와 사슬만 따로 흔든다
    big=drop(a,1500); o=big.copy(); rest=a.copy(); rest[big[...,3]>0]=0; m=rest[...,3]>0; seen=np.zeros_like(m); n=0
    for y,x in np.argwhere(m):
        if seen[y,x]: continue
        c=fill(m,[(y,x)]); seen|=c; n+=1; p=move(cut(rest,c),round(amp*.5*math.cos(2*math.pi*(t+n*.31))),round(amp*sin(t+n*.31))); v=p[...,3]>0; o[v]=p[v]
    return o
def lock(b,d): o=b.copy(); s=b[56:83,103:122]; o[56:83,103+d:122+d]=s; return o
M={}
M['walk1'],M['walk2'],M['walk3']=walk2(1),walk2(2),fly()
def attack(r):
    q=P[r]; F=lambda c,dx=0,l=0,dy=0:floor(move(q[c],dx,dy,l))
    return [q[0],pose(r,3,-4),F(1,-1,-3),F(1,-2,-5),F(2,-2,-4),F(2,-3,-6),F(3,2,5),F(3,3,7),F(3,2,4),F(3,1,2),F(4,1,2),F(4)]
for r in P: M[f'attack{r}']=attack(r)
b1=K[1]['body']
M['summon']=[P[1][0],pose(1,3,-2),pose(1,0,-2,up=5),pose(1,0,-3,up=10),pose(1,0,-3,up=13),pose(1,0,-3,up=13),pose(1,7,5),pose(1,8,5,body=lock(b1,-2)),pose(1,7,4,body=lock(b1,2)),pose(1,7,4,body=lock(b1,-2)),pose(1,5,3,body=lock(b1,1)),pose(1,2,1)]
M['seal2']=[P[2][0],loose(P[2][1],0),loose(P[2][1],.2)]+[floor(move(loose(P[2][2],i/6,4),0,[0,-1,-2,-2,-1,0][i])) for i in range(6)]+[floor(move(loose(P[2][3],.1*i),[2,1][i],0,[4,2][i])) for i in range(2)]+[P[2][4]]
M['seal3']=[P[3][0],fl(3,1,-2,-2)]+[fl(3,2,round(-4-2*sin(i/7)),round(1.5*sin(i/7+.2))) for i in range(7)]+[fl(3,1,-3,3),fl(3,4,-1)]
d3=lambda w,d=0,l=0,dx=0:pose(3,d,l,dx,body=doors(w))
M['close']=[P[3][0],fl(3,1,-2,-2),fl(3,2,-3,-2),fl(3,2,-5,-2),fl(3,2,-5,-1),d3(.6,2,2),d3(.15,4,3),d3(-.5,6,4),d3(-1,8,5,1),d3(-1,8,5,-1),d3(-1,8,4,1),d3(-1,7,3),d3(-.5,5,2),d3(.15,3,1),d3(.6,1),P[3][0]]
M['turn12']=[P[1][0],pose(1,2,-4),pose(1,6,1,body=lock(b1,-2)),pose(1,10,4,1,body=lock(b1,2)),pose(1,12,5,-1,body=lock(b1,-2)),pose(1,12,5,1,body=lock(b1,2))]+[spread(pose(1,12,5,x),pose(2,12,5,x),R,116,88,Y2) for R,x in ((16,1),(34,-1),(56,1),(82,-1),(108,0))]+[pose(2,13,5),pose(2,8,2),pose(2,2,-4,sway=2),pose(2,0,-5,sway=-2),pose(2,0,-2,sway=1),P[2][0]]
M['turn23']=[P[2][0],pose(2,3,-3),pose(2,8,3,1),pose(2,12,5,-1),pose(2,13,6,1)]+[spread(pose(2,13,6,x),d3(-1,13,6,x),R,116,90,Y3) for R,x in ((20,-1),(44,1),(72,-1),(100,1))]+[d3(-1,13,6),d3(-.5,12,5),d3(.1,9,3),d3(.35,6,1),d3(.7,3,-2),fl(3,2,-3,-2),fl(3,2,-5,-1),fl(3,1,-4),fl(3,1,-2),P[3][0]]
def nod(a,d,x0=119,x1=148,y0=64,y1=112):   # 고개 숙이기: 투구와 수염을 아래로, 앞으로 옮긴다
    o=a.copy(); s=a[y0:y1,x0:x1]; m=(s[...,:3].astype(int).sum(-1)>0)&(((XX[y0:y1,x0:x1]-133)/13.5)**2+((YY[y0:y1,x0:x1]-88)/25)**2<1); o[y0+d:y1+d,x0+1:x1+1][m]=s[m]; return o
nb=lambda d:nod(B3,d)
kn=pose(3,27,8,body=nb(5),sl=-6)
M['down']=[P[3][0],pose(3,1,-7,sway=2),pose(3,3,-5,sway=3,sl=1),pose(3,6,-1,sl=0),pose(3,9,2,sl=-1),pose(3,9,3,1,sl=-2),pose(3,15,5,sl=-3,body=nb(1)),pose(3,22,7,sl=-5,body=nb(2)),pose(3,28,9,sl=-6,body=nb(3)),pose(3,26,8,sl=-6,body=nb(4)),kn,kn]+[fade(kn,n) for n in (14,34,56,80,104,128,152,178)]
os.makedirs(OUT,exist_ok=True); D={}
for n,f in M.items():
    a=np.concatenate(f,1); Image.fromarray(a).save(f'{OUT}/{n}.png',optimize=True); D[n]=len(f); al=a[...,3]
    print(n,len(f),'반투명',int(((al>0)&(al<255)).sum()),'색',max(len(pal(x)) for x in f),'맨아래',max(int(np.nonzero(x[...,3].any(1))[0].max())+1-G for x in f),'옆 잘림',int((a.reshape(H,-1,W,4)[:,:,[0,-1],3]>0).sum()))
json.dump(D,open(OUT+'/moves.json','w'))
if len(sys.argv)>2:
    for g,ns in (('a',('walk1','walk2','walk3')),('b',('summon','close')),('c',('turn23','down')),('d',('turn12','seal2','seal3')),('e',('attack1','attack2','attack3'))):
        fs=[x for n in ns for x in M[n]]; T=Image.new('RGB',(1640,-(-len(fs)//8)*205),(200,130,150))
        for q,x in enumerate(fs): im=Image.fromarray(x[5:210,35:240]); T.paste(im,(q%8*205,q//8*205),im)
        T.save(f'{sys.argv[2]}/v{g}.png')
