# -*- coding: utf-8 -*-
# 보스 기술 동작과 종족별 쓰러짐. 모두 받은 그림의 자리 옮기기(Nearest)이며 새로 칠하는 점은 없다.
import numpy as np
BAY=(np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])+.5)/16
def fade(img,ms=80):                             # 반투명 대신 점을 성기게 하며 사라진다
    H,W=img.shape[:2]; B=np.tile(BAY,(H//4+1,W//4+1))[:H,:W]; out=[]
    for k in(.28,.52,.76,1.1): o=img.copy(); o[B<k]=0; out.append((o,ms))
    return out
def skills(f,I,A,phase):
    """기술 두 개. I 서기, A 그 단계에서 받은 공격 자세. 돌려주는 것: {이름:(프레임, 맞는 순간 번호)}"""
    k=int(f.key[1:]); w=f.warp; P=lambda im,i,e=1:f.parts(im,i,e); own1=A if phase==1 else I; own2=A if phase==2 else I
    def shake(im,n,a,ms=70,**g): return [(w(im,**{**g,'lean':g.get('lean',0)+(a if i%2 else -a)}),ms) for i in range(n)]
    if k==0:
        s1=[(w(I,sy=.86,sx=1.08),110),(w(I,sy=1.12,sx=.93,lean=-6),110),(w(I,sy=1.24,sx=.86,lean=-9),260),(w(own1,sy=1.02,lean=26,tx=16),60),(w(own1,sy=.62,sx=1.24,tx=30),130),(w(own1,sy=.74,sx=1.15,tx=28),90),(w(I,sy=1.07,sx=.96,tx=16),100),(w(I,sy=.96,tx=6),100)],4
        s2=[(w(I,sy=.8,sx=1.12),110),(w(I,sy=.66,sx=1.22),300),(w(own2,sy=1.16,sx=.88,ty=-34,tx=10),60),(w(own2,sy=1.06,sx=.95,ty=-62,tx=26),90),(w(own2,sy=1.0,ty=-66,tx=38),110),(w(own2,sy=1.12,sx=.9,ty=-30,tx=46),50),(w(I,sy=.52,sx=1.34,tx=48),150),(w(I,sy=.8,sx=1.12,tx=44),90),(w(I,sy=1.08,sx=.95,ty=-8,tx=24),100),(w(I,sy=.93,sx=1.04,tx=6),110)],6
    elif k==1:
        s1=[(w(I,lean=-6,tx=-4,sy=.97),110),(w(P(I,1,.3),lean=10,tx=18,legB=(8,2)),90),(w(P(I,1,.75),lean=-4,tx=16),110),(w(P(I,1,1.15),lean=-10,tx=14,sy=.96),260),(w(P(I,1,.35),lean=8,tx=24,legB=(9,0)),45),(w(P(own1,2,1),lean=16,tx=34,legB=(11,0),sy=.95),120),(w(P(own1,2,2.2),lean=13,tx=33,legB=(9,0),sy=.96),120),(w(P(I,2,1),lean=4,tx=14),110)],5
        s2=[(w(I,ty=-3,sy=1.03,lean=-4),120),(w(P(I,1,.3),ty=-12,sy=1.05,lean=-6),180),(w(own2,sy=.86,lean=12,tx=6),60),(w(own2,sy=.82,lean=14,tx=8),120)]+shake(own2,4,1.2,60,sy=.84,lean=12,tx=8)+[(w(own2,sy=.85,lean=12,tx=8),420),(w(I,sy=.96,lean=4,tx=3),110)],2
    elif k==2:
        s1=[(w(P(I,1,1),sy=1.03,lean=-3),130),(w(P(I,1,1.6),sy=1.05,lean=-5),200),(w(P(own1,2,1),sy=.93,lean=4),90),(w(P(own1,1,1.3),sy=1.02,lean=-2),130),(w(P(own1,2,1),sy=.93,lean=4),90)]+shake(own1,5,2,75,sy=1.03,wave=2,ph=.3)+[(w(I,sy=.98),110)],4
        s2=[(w(I,lean=-9,sy=.99),110),(w(I,lean=-20,sy=1.02,tx=-6),130),(w(I,lean=-24,sy=1.0,tx=-8),280),(w(own2,lean=24,sy=.95,tx=14),50),(w(own2,lean=28,sy=.93,tx=18),130),(w(own2,lean=18,sy=.96,tx=12),120),(w(I,lean=5,tx=3),110)],4
    elif k==3:
        s1=[(w(I,fold=.25,deg=3,tx=-2),140),(w(I,deg=-3,lean=-2),100)]+[(w(own1,ground=True,deg=-(6 if phase==1 else 15)-(i%2),sy=1.03+.02*(i%2),lean=-6 if phase==2 else 0),90) for i in range(8)]+[(w(own1,deg=-2),110),(w(I,sy=.97),110)],3
        s2=[(w(I,fold=.25,tx=-8),110),(w(I,fold=.45,tx=-16,deg=-3,sy=.96),320),(w(own2,tx=16,ty=-24,deg=-8,sx=1.05),55),(w(own2,tx=44,ty=-20,deg=7,sx=1.07),55),(w(own2,tx=62,deg=7,lean=8),130),(w(own2,tx=60,deg=3,lean=-3),70),(w(own2,tx=62,deg=9,lean=9),70),(w(own2,tx=60,deg=3,lean=-3),90),(w(I,tx=34,ty=-12,deg=-4),80),(w(I,tx=8,fold=.15),110)],4
    elif k==4:
        s1=[(w(I,sx=1.05,sy=.97),120),(w(I,sx=1.12,sy=.94),140),(w(I,sx=1.18,sy=.92),300),(w(A,sx=.93,sy=1.09),70)]+shake(A,6,6,65,sy=1.02)+[(w(I,sy=.97,sx=1.02),120)],4
        s2=[(w(P(I,1,.7),lean=-5,sy=1.02),120),(w(P(I,1,1.6),lean=-10,sy=1.06,tx=-3),300),(w(P(own2,2,1),lean=16,sy=.85,tx=10),60),(w(P(own2,2,1),lean=18,sy=.80,tx=12),160)]+shake(P(own2,2,1),4,1.5,65,lean=15,sy=.83,tx=11)+[(w(I,lean=4,sy=.95,tx=4),120)],3
    elif k==5:
        R=[(w(own1,lean=17,tx=8+15*i,ty=-abs((i%2)*3),sy=.95,legA=(9 if i%2 else -9,3 if i%2 else 0),legB=(-9 if i%2 else 9,0 if i%2 else 3)),60) for i in range(5)]
        s1=[(w(I,lean=6,tx=-6,sy=.96),110),(w(own1,lean=12,tx=-14,sy=.92),120),(w(own1,lean=14,tx=-18,sy=.9),240)]+R+[(w(own1,lean=24,tx=80,sy=.94,legA=(-12,0)),130),(w(own1,lean=12,tx=78,sy=.97),120),(w(I,lean=2,tx=34),110)],8
        s2=[(w(P(I,1,.8),lean=-6,sy=1.02),110),(w(own2,lean=-9,sy=1.03),120),(w(own2,lean=-13,sy=1.06,ty=-5,tx=-4),320),(w(P(I,2,.6),lean=14,tx=12,sy=.95),50),(w(P(I,2,1.15),lean=24,tx=20,sy=.82),180)]+shake(P(I,2,1.15),4,1.5,60,lean=22,tx=20,sy=.84)+[(w(P(I,2,.3),lean=6,tx=8,sy=.95),130)],4
    elif k==6:
        s1=[(w(I,lean=-8,sy=1.01,flap=-.8),120),(w(I,lean=-17,sy=1.03,flap=-1.4,tx=-5),140),(w(I,lean=-20,sy=1.04,flap=-1.7,tx=-7),320),(w(A,lean=16,tx=10,flap=.8),60)]+[(w(A,lean=19+(i%2)*2,tx=12-(i%2)*2,flap=.6+.4*(i%2)),75) for i in range(8)]+[(w(I,lean=4,tx=3),120)],4
        s2=[(w(I,flap=-1.4,sy=.96),130),(w(I,flap=-2.8,sy=.94,lean=-6),260),(w(own2,flap=2.0,ty=-16,lean=8,tx=4),70),(w(own2,flap=2.6,ty=-24,lean=10,tx=6),90),(w(own2,flap=-2.0,ty=-16,lean=-2),110),(w(own2,flap=2.4,ty=-26,lean=10,tx=8),80),(w(own2,flap=1.2,ty=-14,lean=5),110),(w(I,flap=-.8,sy=.92),110),(w(I,flap=0,sy=.98),100)],3
    elif k==7:
        s1=[(w(I,lean=-5,sy=.97),120),(w(I,lean=-13,sy=1.02,sx=1.04,tx=-3),200)]+shake(I,7,1.6,80,lean=-15,sy=1.04,tx=-4)+[(w(I,lean=15,tx=10,sy=.97,legB=(8,0)),240),(w(I,lean=4,tx=4),110)],3
        s2=[(w(I,lean=-6,sy=.98),110),(w(A,lean=-9,tx=-5),120),(w(A,lean=-15,tx=-8,sy=.98),280),(w(I,lean=16,tx=12,legB=(9,0)),55),(w(I,lean=21,tx=17,sy=.94,legB=(11,0)),140),(w(I,lean=11,tx=11,legB=(7,0)),120),(w(I,lean=3,tx=3),100)],3
    elif k==8:
        s1=[(w(I,sy=.96,lean=-3),120),(w(I,sy=1.03,lean=-6,ty=-3),180),(w(A,lean=9,tx=12,legB=(8,0)),55),(w(A,lean=11,tx=14,legB=(9,0)),520)]+shake(A,3,1.2,60,lean=10,tx=13,legB=(9,0))+[(w(I,lean=3,tx=4),120)],3
        s2=[(w(I,sy=.95),130)]+[(w(I,sx=x,ty=-2),60) for x in(.7,.3,-.3,-.75,-1,-.7,-.3,.3,.75,1,.6,.2,-.4,-1,-.5,.3)]+[(w(own2,sy=1.05,ty=-4),200),(w(I,sy=.97),110)],17
    elif k==9:
        s1=[(w(I,sy=.93,sx=1.03),130),(w(A,sy=1.04,sx=.98,wave=3,ph=.1),120),(w(A,sy=1.10,sx=.95,lean=-9,wave=3,ph=.3),300),(w(A,sy=.95,lean=20,tx=12),55),(w(A,sy=.85,sx=1.07,lean=25,tx=18),160),(w(A,sy=.93,lean=14,tx=12,wave=3,ph=.6),120),(w(I,lean=3,tx=3),120)],4
        s2=[(w(I,sx=1.05,wave=3,ph=0),110),(w(own2,sx=1.13,sy=1.04,wave=4,ph=.25),130),(w(own2,sx=1.17,sy=1.06,wave=5,ph=.5),150),(w(own2,sx=.86,sy=.95),90),(w(own2,sx=.78,sy=.92),340),(w(own2,sx=1.2,sy=1.05),70)]+[(w(own2,sx=1.15-.02*i,sy=1.03,wave=4,ph=i/4),90) for i in range(4)]+[(w(I,sx=1.02),120)],5
    elif k==10:
        s1=[(w(I,deg=4,lean=5,tx=-4),120),(w(own1,ground=True,deg=9,lean=8,fold=.12,tx=-10),120),(w(own1,ground=True,deg=11,lean=9,fold=.18,tx=-15),280)]+[(w(own1,deg=9,lean=9,tx=8+22*i,ty=-5 if i%2 else 0,gait=(9,1.6,6),ph=i*.3),60) for i in range(3)]+[(w(own1,ground=True,deg=11,lean=12,tx=74),110),(w(own1,deg=-11,lean=-4,tx=72,ty=-3),130),(w(I,deg=-3,tx=40),110),(w(I,tx=10),100)],6
        s2=[(w(I,deg=-5,sy=1.01),120),(w(own2,ground=True,deg=-15,lean=-5,tx=-4),130),(w(own2,ground=True,deg=-19,lean=-6,tx=-6),300),(w(own2,deg=5,lean=12,tx=8,sx=1.05),70)]+[(w(own2,deg=3-(i%2)*3,lean=11-(i%2)*4,tx=8,sx=1.05),85) for i in range(6)]+[(w(I,lean=2,tx=2),110)],4
    elif k==11:
        s1=[(w(P(I,1,.7),lean=-6,sy=.98),120),(w(P(I,1,1.4),lean=-11,sy=.97,tx=-4),270),(w(P(own1,2,1.3),lean=14,tx=14,legB=(9,0)),55),(w(P(own1,2,1.5),lean=18,tx=18,legB=(11,0)),140)]+[(w(P(I,1,.3+.5*(i%2)),lean=-3-5*(i%2),tx=6-4*(i%2)),110) for i in range(4)]+[(w(I,lean=0),110)],3
        s2=[(w(P(I,1,1),sy=1.03),120),(w(P(I,1,2),sy=1.07,ty=-5),320),(w(P(own2,2,1),sy=.92,lean=4),60),(w(P(own2,2,2),sy=.82,lean=7),180)]+shake(P(own2,2,2),3,1.2,65,sy=.84,lean=6)+[(w(I,sy=.96),120)],3
    elif k==12:
        s1=[(w(P(I,1,.8),lean=-6),120),(w(P(I,1,1.7),lean=-12,tx=-4),280),(w(A,lean=10,tx=8),50),(w(A,lean=20,tx=16,sy=.96),130),(w(A,lean=24,tx=20,sy=.95),130),(w(I,lean=6,tx=6),120)],3
        s2=[(w(I,sx=1.06,lean=-3),120),(w(own2,sx=1.14,sy=1.03,lean=-8),130),(w(own2,sx=1.18,sy=1.05,lean=-10),280),(w(own2,sx=.84,lean=14,tx=14),60),(w(own2,sx=.78,sy=.95,lean=18,tx=18),200),(w(own2,sx=.95,lean=10,tx=10),110),(w(I,lean=3,tx=3),110)],4
    else:
        s1=[(w(I,sy=.96,lean=-3),120),(w(own1,sy=1.03,ty=-3,lean=-5),200)]+shake(own1,9,5,70,sy=1.01)+[(w(own1,lean=0),160),(w(I,sy=.98),110)],3
        s2=[(w(I,lean=-6,sx=.96),120),(w(own2,lean=-12,sx=.9,sy=1.04,tx=-6),280),(w(own2,lean=12,sx=1.14,tx=10),65),(w(own2,lean=22,sx=1.18,tx=18,sy=.94),180),(w(own2,lean=14,sx=1.1,tx=12),130),(w(I,lean=3,tx=3),120)],3
    return dict(skill1=s1,skill2=s2)
SK={0:('내려치기','깔아뭉개기'),1:('방패 베기','방패 세우기'),2:('일개미 호출','산성 침'),3:('하울링','목덜미 물기'),4:('포자','뿌리 내려치기'),5:('돌격','땅 가르기'),6:('브레스','날갯짓'),7:('지원 사격','연막탄'),8:('시간 정지','태엽 되감기'),9:('촉수','어둠'),10:('뿔 들이받기','눈보라'),11:('실 묶기','막 내리기'),12:('이름 지우기','책장 넘기기'),13:('퇴실 거부','이불 덮기')}
# 화면에서 함께 트는 지금 게임의 이펙트: (이름, 맞는 순간에서 몇 ms, 앞으로 몇 칸, 위로 몇 칸)
FX={0:([('boss_slime_king_slam',0,110,0)],[('boss_slime_king_slam',0,60,0)]),1:([('boss_skeleton_captain_sweep',0,130,0)],[('boss_dawn_guardian_hit',0,50,40)]),2:([('spawn',0,120,0),('spawn',120,185,20)],[('boss_ant_queen_spit',160,210,0)]),
3:([('boss_howl',0,0,0)],[('boss_wolf_alpha_hit',0,120,60)]),4:([('boss_mushroom_lord_puff',-60,20,140),('boss_mushroom_lord_spore',200,200,0)],[('giant_spike',0,150,0)]),5:([('boss_orc_chief_crash',0,120,0)],[('giant_slam2',0,130,0)]),
6:([('boss_dragon_king_inhale',-520,60,150),('boss_dragon_king_breath',0,75,130),('boss_dragon_king_burn',240,230,0)],[('syn_dash_wind',0,120,0),('syn_dash_wind',200,190,0)]),7:([('boss_nol_captain_rally',0,0,0),('spawn',300,170,0)],[('boss_nol_captain_bomb',0,110,90),('poof',330,200,0)]),
8:([('boss_clock_keeper_stop',0,190,0)],[('boss_clock_keeper_stop',-900,0,0),('heal',0,0,0)]),9:([('boss_abyss_being_grab',0,190,0)],[('boss_abyss_being_hit',0,180,50)]),10:([('boss_orc_chief_crash',0,120,0)],[('foe_frost_pop',0,170,60),('syn_dash_wind',60,150,0)]),
11:([('boss_abyss_being_grab',60,190,0)],[('giant_slam2',0,150,0)]),12:([('boss_skeleton_captain_sweep',0,150,0)],[('boss_dawn_guardian_hit',0,150,60)]),13:([('boss_howl',0,0,0)],[('poof',0,160,0),('clock_stop',0,160,0)])}
# 쓰러짐 종류
DOWN=dict(a='melt bones flip lie fall melt fall flip lie fall melt ghost flip flip fall melt bones flip lie fall',b='fall break melt flip cloth fall fall lie bite lie fall fall fall melt break flip break fall break fall',
 c='fall lie ghost break break fall lie sink break break fall lie break fall break fall fall ghost break ghost',z='melt bones cloth lie fall fall lie fall break ghost lie fall ghost fall')
def body(key,I,FY):                              # 젤리 몸과, 몸이 녹을 때 바닥에 떨어질 물건을 나눈다
    r,g,b,a=[I[...,i].astype(int) for i in range(4)]; on=a>0; L=(r*3+g*6+b)/10
    if key in('a15',): return on,np.zeros_like(on)
    if key=='b13': gear=on.copy(); gear[:, :163]&=True; gear[:,163:]=False; gear[:FY-48]=False; return on&~gear,gear
    if key=='a00': leaf=on.copy(); leaf[FY-69:]=False; return on&~leaf,leaf
    core=on&((b>=r-6)&(L>105)) if key=='b02' else on&(b-r>18)&(L>38); dark=on&(L<=(60 if key!='b02' else 70))&~core
    if key=='z00': core|=on&(g>=r)&(L>30); dark&=~core     # 망토도 몸과 함께 주저앉고 왕관과 열쇠만 남는다
    near=lambda m,n:sum(np.roll(np.roll(m.astype(int),i,0),j,1) for i in range(-n,n+1) for j in range(-n,n+1))
    B=core|(dark&(near(core,3)>near(on&~core&~dark,3))); G=on&~B
    if key=='a05': k=FY-56; mv=np.zeros_like(G); mv[k-1:k+1]=G[k-1:k+1]&(np.arange(on.shape[1])<160); G&=~mv; B|=mv     # 투구와 방패를 따로 떨어뜨린다
    return B,G
def lumps(m,least):
    left=m.copy(); out=[]
    while left.any():
        y,x=np.argwhere(left)[0]; st=[(y,x)]; left[y,x]=False; q=[]
        while st:
            v,u=st.pop(); q.append((v,u))
            for i in range(max(0,v-1),min(m.shape[0],v+2)):
                for j in range(max(0,u-1),min(m.shape[1],u+2)):
                    if left[i,j]: left[i,j]=False; st.append((i,j))
        q=np.array(q); (out.append(q) if len(q)>=least else None)
    return out
def pieces(I,labels,n,FY,seed,T,spread):         # 조각마다 떨어지며 돌고, 바닥에 닿으면 멈춘다
    rng=np.random.default_rng(seed); H,W=I.shape[:2]; P=[]
    for k in range(n):
        ys,xs=np.nonzero(labels==k)
        if len(ys)<4: continue
        cy,cx=ys.mean(),xs.mean(); r=np.hypot(ys-cy,xs-cx).max(); end=rng.uniform(-95,95); t=np.radians(end); ey=np.abs((xs-cx)*np.sin(t)+(ys-cy)*np.cos(t)).max(); P.append((k,ys,xs,cy,cx,r,end,FY+1-ey*.92,(cx-W/2)*spread+rng.uniform(-7,7),rng.uniform(0,.12)))
    out=[]
    for t in T:
        o=np.zeros_like(I)
        for k,ys,xs,cy,cx,r,end,fy,dx,late in sorted(P,key=lambda q:q[7]):
            u=max(0,(t-late)/(1-late)); fall=min(max(0,fy-cy),260*u*u) if fy>cy else (fy-cy)*u; q=1 if fy<=cy else min(1,fall/max(1,fy-cy)); a=np.radians(end*q); Y,X=cy+fall,cx+dx*q; R=int(r)+2
            yy,xx=np.mgrid[int(Y)-R:int(Y)+R+1,int(X)-R:int(X)+R+1]; sx=np.rint(np.cos(a)*(xx-X)+np.sin(a)*(yy-Y)+cx).astype(int); sy=np.rint(-np.sin(a)*(xx-X)+np.cos(a)*(yy-Y)+cy).astype(int)
            ok=(sx>=0)&(sx<W)&(sy>=0)&(sy<H)&(yy>=0)&(yy<H)&(xx>=0)&(xx<W); ok[ok]=labels[sy[ok],sx[ok]]==k; o[yy[ok],xx[ok]]=I[sy[ok],sx[ok]]
        out.append(o)
    return out
def down(f,I,FY,m,kind):
    w=f.warp; hit=[(w(I,lean=-9*m,tx=-3*m,sy=.96),90)]; H,W=I.shape[:2]; big=m>1; seed=ord(f.key[0])*100+int(f.key[1:])
    if kind=='melt':
        B,G=body(f.key,I,FY); im=I.copy(); im[~B]=0; out=[]; top=np.nonzero(B.any(1))[0].min(); hh=FY-top+1
        gs=lumps(G,20 if not big else 40); small=G.copy()
        for q in gs: small[q[:,0],q[:,1]]=False
        im[small]=I[small]
        for i,(a,b) in enumerate(((1.04,.97),(.86,1.07),(.66,1.18),(.47,1.3),(.31,1.42),(.2,1.52),(.13,1.6),(.09,1.62))):
            o=w(im,sy=a,sx=b)
            for q in gs:
                bot=q[:,0].max(); d=int(round(min(FY-bot,(1-a)*(hh)*(.55+.45*(FY-bot)/hh)))) if i<5 else FY-bot; y=np.clip(q[:,0]+max(0,d),0,H-1); o[y,q[:,1]]=I[q[:,0],q[:,1]]
            out.append((o,95))
        out[-1]=(out[-1][0],320); return hit+out+fade(out[-1][0],100)
    if kind in('bones','break','bite'):
        on=I[...,3]>0; ys,xs=np.nonzero(on); rng=np.random.default_rng(seed); n=(15 if kind=='bones' else 10)+(5 if big else 0); s=[int(rng.integers(len(ys)))]; d=np.full(len(ys),1e9)
        for _ in range(n-1): d=np.minimum(d,np.hypot(ys-ys[s[-1]],xs-xs[s[-1]])); s.append(int(d.argmax()))
        lab=np.full(on.shape,-1); lab[ys,xs]=np.argmin([np.hypot((ys-ys[k])*1.0,xs-xs[k]) for k in s],0); L=pieces(I,lab,n,FY,seed,(.12,.26,.4,.55,.72,1),.32); out=[(w(I,lean=2*m,sy=.98),70)]+[(o,75) for o in L]; out[-1]=(out[-1][0],420); return hit+out+fade(L[-1])
    if kind=='ghost':
        B=np.tile(BAY,(H//4+1,W//4+1))[:H,:W]; ys=np.nonzero((I[...,3]>0).any(1))[0]; top=ys.min(); hh=FY-top; out=[]
        for i in range(9):
            u=i/8; o=w(I,ty=-14*m*u,sy=1+.08*u,sx=1-.12*u,wave=(2+7*u)*m,ph=i/5); lvl=1-(np.arange(H)[:,None]+14*m*u-top)/hh; o[B<np.clip(u*2.1-lvl*1.0,0,1.2)]=0; out.append((o,100))
        o=np.zeros_like(I); return hit+out+[(o,200)]
    if kind=='cloth':
        out=[(w(I,sy=a,sx=b,wave=c*m,ph=i/4),95) for i,(a,b,c) in enumerate(((1.03,.98,2),(.82,1.04,3),(.6,1.1,3),(.42,1.17,2),(.29,1.23,1),(.22,1.27,0)))]; out[-1]=(out[-1][0],420); return hit+out+fade(out[-1][0])
    if kind=='sink':                              # 촉수는 돌 틈으로 빨려 들어간다
        g=FY-13; out=[]
        for i,d in enumerate((0,-5,14,34,56,78,98,112)):
            o=np.zeros_like(I); up=w(I,wave=(4 if i<6 else 0),ph=i/4)[:g]; 
            if d<=0: o[:g+d]=up[-d:]; o[g+d:g]=up[g+d:g]
            elif d<g: o[d:g]=up[:g-d]
            o[g:]=I[g:]; out.append((o,85))
        out[-1]=(out[-1][0],300); return hit+out+fade(out[-1][0])
    if kind=='flip':                              # 벌레는 뒤집혀 다리를 떤다
        out=[(w(I,deg=-a,ground=True,ty=0,tx=b*m),75) for a,b in((25,-2),(60,-4),(105,-6),(150,-8),(180,-9))]; k=out[-1][0]
        out+=[(w(I,deg=-180,ground=True,tx=-9*m,gait=(5,3.2,0),ph=i/4),80) for i in range(5)]+[(k,380)]; return hit+out+fade(k)
    if kind=='lie':
        out=[(w(I,fold=a,deg=b,sy=c,ground=True),90) for a,b,c in((.15,-3,1),(.35,-6,1),(.55,-5,.97),(.7,-2,.92),(.74,0,.84),(.7,0,.88),(.74,0,.84))]
    else: out=[(w(I,deg=-a,ground=a>6,tx=b*m),70) for a,b in((8,-3),(22,-4),(42,-4),(64,-2),(84,2),(77,2),(85,2),(85,2))]
    out[-1]=(out[-1][0],480); return hit+out+fade(out[-1][0])
