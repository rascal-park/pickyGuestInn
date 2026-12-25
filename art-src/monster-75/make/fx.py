# -*- coding: utf-8 -*-
# 보스 기술 전용 이펙트 28개. 부드러운 가장자리 없이 점으로만 찍고, 이펙트마다 정해 둔 몇 가지 색만 쓴다.
# 좌표: (0,0) 은 맞는 손님의 발, 오른쪽이 앞. 보스는 -165 에 서 있다.
import sys,os,json,math,random; import numpy as np; from PIL import Image,ImageDraw
D=sys.argv[1]; CELL=sys.argv[2]; W,H,OX,OY=500,290,290,215; rad=math.radians; sin=math.sin; cos=math.cos; pi=math.pi
P=dict(slime=['#0f3b38','#1f7a63','#35b58a','#7fe3a5','#d9ffd2'],steel=['#1d2740','#4a6b98','#8fb7dc','#d8ecfb','#ffffff'],bone=['#1c2a4a','#2f6fb8','#4fc3ee','#b8f1ff','#fff6dc'],dirt=['#2b1a12','#5a3a24','#8c6238','#c29a5c','#ecd9a4'],
acid=['#22380f','#4f7d17','#93c422','#d6f04a','#fbffd0'],howl=['#26304f','#5a76a8','#9dbbe0','#dcebfa','#ffffff'],fang=['#3a0d14','#8d1f27','#d64a3e','#f6e7c8','#ffffff'],spore=['#331a4c','#6d3a92','#a968c9','#e2a8e8','#ffe9a6'],root=['#23160f','#4b3020','#7a5231','#a8804a','#6fae4b'],
rock=['#1f1a1c','#4a3d3c','#7c6a60','#b8a48f','#ff9d3a'],gust=['#4a2320','#b5442c','#f08a3c','#ffd98a','#fff6dc'],smoke=['#23242c','#4b4d59','#7d808c','#b4b6bd','#f29b3f'],gold=['#3b2410','#8a5a1e','#d19a34','#f7d676','#fffbe0'],wind=['#17383b','#2c7f7c','#5fd0b8','#c8fbe2','#f7d676'],
dark=['#0b0914','#231a3c','#4b3178','#8d58c9','#f2b8ff'],ice=['#1b3560','#3f7fc0','#7fc4ee','#cdf0ff','#ffffff'],string=['#2a1216','#7d1f2c','#c9b8a0','#f1e6cf','#ffffff'],curtain=['#2d0a12','#6d1420','#a8242f','#d8483f','#f0c35a'],ink=['#0c0b16','#1f1c3a','#3b3767','#8a84b8','#f4ead0'],
page=['#3b2a1c','#8b6b46','#cdb385','#f1e2bd','#ffffff'],gel=['#123a5c','#1f6fa3','#36a9d1','#86e0ee','#e6fdff'],honey=['#4a2408','#a55a10','#e8961c','#ffc84a','#fff3b8'],soul=['#1f2b4d','#5d7fb5','#a9cdec','#e2f4ff','#ffffff'],
quilt=['#3a2428','#c96a4a','#5f9a8d','#e6b65c','#f3e2c0'])
class C:                                         # 색 번호로 찍는 그림판
    def __init__(s): s.im=Image.new('L',(W,H),0); s.d=ImageDraw.Draw(s.im); s.pf=[]
    def flush(s):                                # 뭉게구름은 겹마다 한꺼번에 칠해 한 덩어리로 보이게
        L=[(0,0,1,0),(-.5,-1,1,-1.3),(-.16,-.2,.7,0),(-.3,-.36,.34,0)]
        for k,(dx,dy,m,e) in enumerate(L):
            for x,y,r,cs in s.pf: s.disc(x+dx*(r if k>1 else 1),y+dy*(r if k>1 else 1),r*m+e,cs[k])
        s.pf=[]
    def p(s,x,y): return (round(x)+OX,round(y)+OY)
    def disc(s,x,y,r,c,ry=None):
        if r>=.5 and (ry is None or ry>=.3): ry=r if ry is None else ry; X,Y=s.p(x,y); s.d.ellipse((X-r,Y-ry,X+r,Y+ry),fill=c)
    def line(s,pts,c,w=1): s.d.line([s.p(*q) for q in pts],fill=c,width=max(1,round(w)))
    def poly(s,pts,c): s.d.polygon([s.p(*q) for q in pts],fill=c)
    def dot(s,x,y,c,n=1): X,Y=s.p(x,y); s.d.rectangle((X,Y,X+n-1,Y+n-1),fill=c)
    def ring(s,x,y,rx,ry,w,c,a0=0,a1=360,gap=0):
        n=max(12,int(abs(a1-a0)/6)); A=[a0+(a1-a0)*i/n for i in range(n+1)]
        for i in range(n):
            if gap and i%gap==0: continue
            q=lambda a,k:(x+(rx-k)*cos(rad(a)),y+(ry-k*ry/max(rx,1))*sin(rad(a))); s.poly([q(A[i],0),q(A[i+1],0),q(A[i+1],w),q(A[i],w)],c)
    def arc(s,x,y,r,w,c,a0,a1,k=1):              # 가운데가 두꺼운 초승달
        n=28; O,I=[],[]
        for i in range(n+1): a=rad(a0+(a1-a0)*i/n); t=w*sin(pi*i/n)**.8; O.append((x+r*cos(a),y+r*k*sin(a))); I.append((x+(r-t)*cos(a),y+(r-t)*k*sin(a)))
        s.poly(O+I[::-1],c)
    def puff(s,x,y,r,age,cs=(1,2,3,4)):          # 나이가 들면 작아지며 흩어진다
        if age>.4: k=(age-.4)/.6; r*=1-k**1.3; y-=6*k
        if r>=1 and age<1: s.pf.append((x,y,r,cs))
    def star(s,x,y,r,c,n=8,rot=0,k=.38): s.poly([(x+(r if i%2==0 else r*k)*cos(pi*i/n+rot),y+(r if i%2==0 else r*k)*sin(pi*i/n+rot)) for i in range(2*n)],c)
    def spike(s,x,y,h,w,lean=0):                 # 솟는 가시: 왼쪽 밝고 오른쪽 어둡다
        if h<2: return
        t=(x+lean,y-h); s.poly([(x-w-1,y+1),(t[0],t[1]-2),(x+w+1,y+1)],1); s.poly([(x-w,y),t,(x+w*.2,y)],4); s.poly([(x+w*.05,y),t,(x+w,y)],2); s.line([(x-w*.4,y),(x+lean*.75,y-h*.7)],5)
    def edge(s):                                 # 바깥 어두운 테두리 한 점
        a=np.array(s.im); m=a>0; q=np.pad(m,1); n=q[:-2,1:-1]|q[2:,1:-1]|q[1:-1,:-2]|q[1:-1,2:]; a[n&~m]=1; s.im=Image.fromarray(a); s.d=ImageDraw.Draw(s.im)
clamp=lambda v,a=0,b=1:max(a,min(b,v)); seg=lambda t,a,b:clamp((t-a)/(b-a)); out=lambda t:1-(1-t)**3
def rnd(k): return random.Random(k)
def drops(c,t,seed,n,x,y,sp,up,g=230,cs=(3,4,5),big=3):
    R=rnd(seed)
    for _ in range(n):
        vx=R.uniform(-sp,sp); vy=-R.uniform(up*.45,up); r=R.choice(range(1,big+1)); px,py=x+vx*t,y+vy*t+g*t*t
        if py<4: c.disc(px,py,r*(1-.4*t),2); c.dot(px-1,py-1,R.choice(cs),max(1,r-1))
def shock(c,t,x,y,r,w=5):
    e=out(t); k=w*(1-t)
    if k>.6: c.ring(x,y,r*e,r*.26*e,k+2,2); c.ring(x,y,r*e-1,r*.26*e-1,k,4,gap=0 if t<.5 else 4)
def dust(c,t,seed,n,x,y,sp,r=11,cs=(1,2,3,4)):
    R=rnd(seed)
    for i in range(n): a=R.uniform(-1,1); d=R.uniform(0,.25); q=clamp((t-d)/(1-d)); (c.puff(x+a*sp*out(q),y-3-R.uniform(4,20)*q,r*R.uniform(.6,1.1)*(0.45+.55*out(q)),q,cs) if q>0 else 0)
def crown(c,t,x,y,r,h):                          # 물 왕관
    e=out(clamp(t*1.6)); a=sin(pi*clamp(t*1.25))
    c.disc(x,y,r*e,1,r*.24*e); c.disc(x,y,r*e-2,2,r*.24*e-2); c.disc(x-3,y-1,r*e*.7,3,r*.15*e)
    for i in sorted(range(9),key=lambda i:sin(pi*2*i/9+.3)):      # 굵고 둥근 물기둥, 뒤에서 앞으로
        q=pi*2*i/9+.3; X=x+r*.8*e*cos(q); Y=y+r*.2*e*sin(q); z=h*a*(.62+.38*sin(i*2.7)); ln=10*cos(q); g=max(4,r*.15)
        if z>5: c.poly([(X-g,Y+2),(X-g*.4+ln*.7,Y-z*.7),(X+ln,Y-z),(X+g*.4+ln*.8,Y-z*.7),(X+g,Y+2)],3); c.poly([(X-g*.6,Y+1),(X-g*.3+ln*.7,Y-z*.7),(X+ln,Y-z),(X,Y+1)],4); c.disc(X+ln,Y-z,g*.62+1,3); c.disc(X+ln-1,Y-z-1,g*.4+.5,5)
def s00(c,t): crown(c,t,-12,0,52,46); drops(c,t,1,22,-12,-6,95,170); (c.star(-12,-26,34*(1-t*5),5) if t<.16 else 0)
def s01(c,t): shock(c,t,-60,0,150,9); crown(c,t,-60,2,78,62); drops(c,t,2,34,-60,-8,150,210,big=4)
def s10(c,t):
    k=seg(t,0,.42); a=-150+190*out(k); b=a-150*(1-seg(t,.25,.75))
    if t<.78: c.arc(-46,-46,92,30*(1-seg(t,.4,.8)),2,b,a,.62); c.arc(-46,-46,90,22*(1-seg(t,.4,.8)),4,b+8,a,.62); c.arc(-46,-46,89,9*(1-seg(t,.35,.7)),5,b+20,a,.62)
    if t>.2: q=seg(t,.2,.55); c.star(4,-42,30*sin(pi*q)+1,5,4,.4,.18); drops(c,seg(t,.2,1)*.8,3,14,4,-42,120,90,cs=(4,5),big=2)
def shield(c,x,y,h,fill):
    q=[(x-h*.4,y-h),(x,y-h*1.08),(x+h*.4,y-h),(x+h*.38,y-h*.45),(x,y),(x-h*.38,y-h*.45)]; z=lambda k:[(x+(u-x)*k,y-h*.52+(v-y+h*.52)*k) for u,v in q]
    c.poly(z(1),1); c.poly(z(.95),3); c.poly(z(.84),2) if fill else c.poly(z(.88),0); c.line([(x,y-h*.94),(x,y-h*.1)],4,3); c.line([(x-h*.28,y-h*.62),(x+h*.28,y-h*.62)],4,3); c.disc(x,y-h*.62,h*.09,5)
def s11(c,t):
    e=out(seg(t,0,.22)); X=-92
    if t<.86 or int(t*40)%2: shield(c,X,2-(1-e)*26,112*(.6+.4*e),t<.12)
    shock(c,seg(t,.05,.5),X,2,80,7)
    for i in range(7): q=seg(t,.1+i*.05,.55+i*.06); x=X-42+i*14; (c.disc(x,-8-74*q,3.4*(1-q)+1,3),c.disc(x,-7-70*q,1.6,5)) if 0<q<1 else 0
def s20(c,t):
    for i,(x,l) in enumerate(((-64,0),(0,.1),(62,.2))):
        q=seg(t,l,l+.7)
        if q<=0: continue
        e=out(clamp(q*2.2)); c.disc(x,2,24*e,1,7*e); c.disc(x,1,22*e,2,6*e); c.disc(x-2,0,15*e,1,3.6*e)
        c.ant.append((x,2,sin(pi*clamp(q*1.05)/1)**.6 if q<1 else 0,i))
        drops(c,q*.7,20+i,9,x,-2,60,120,cs=(3,4),big=3); dust(c,q,30+i,4,x,2,30,7)
def s21(c,t):
    f=seg(t,0,.3)
    if f<1:
        for j in range(5): q=clamp(f-j*.05); x=-118+118*q; y=-108+96*q-46*sin(pi*q); r=9-j*1.6; c.disc(x,y,r,1); c.disc(x,y,r-1.4,3); (c.disc(x-2,y-2,r*.4,5) if j==0 else 0)
    else:
        q=seg(t,.3,1); crown(c,clamp(q*1.5),0,0,40,34) if q<.62 else 0; w=1-seg(q,.78,1); c.disc(0,1,46*w,1,12*w); c.disc(0,0,44*w,2,10.5*w); c.disc(-4,-1,32*w,3,6.5*w); drops(c,q*.8,5,18,0,-6,85,140); R=rnd(9)
        for i in range(9): z=(q*2.3+R.random())%1; x=R.uniform(-34,34)*w; r=5*z; (c.disc(x,-2-5*z,r,2),c.disc(x,-3-5*z,r-1.4,4),c.dot(x-1,-5-5*z,5)) if z<.85 and q>.2 and w>.5 else 0
def s30(c,t):
    for i in range(4):
        q=seg(t,i*.13,.56+i*.13)
        if 0<q<1: r=18+150*q; w=9*(1-q)+1.5; c.arc(-120,-96,r+1,w+2.5,2,-42+6*q,42-6*q); c.arc(-120,-96,r,w,4 if i%2 else 5,-40+6*q,40-6*q)
    R=rnd(7)
    for i in range(12): q=(t*1.4+R.random())%1; y=R.uniform(-140,-30); x=-90+190*q; (c.line([(x,y),(x+10*(1-q)+3,y+(y+96)*.05)],3,1) if .08<t<.9 else 0)
def s31(c,t):
    k=out(seg(t,.02,.24)); g=1-seg(t,.62,.95); o=46*(1-k)+3
    if g>0 and (t<.7 or int(t*36)%2):
        for sg in(-1,1):
            for i in range(7): x=-30+i*10; b=-46+sg*(o+11+5*cos((i-3)/3*1.3)-6); L=(17 if i in(1,5) else 11); c.poly([(x-6,b+sg*2),(x+6,b+sg*2),(x+(i-3)*-.4,b-sg*L-sg*2)],1); c.poly([(x-4,b),(x+4,b),(x+(i-3)*-.4,b-sg*L)],4); c.line([(x-2,b),(x-1,b-sg*L*.6)],5,2)
            c.line([(-38,-46+sg*(o+13)),(-14,-46+sg*(o+19)),(14,-46+sg*(o+19)),(38,-46+sg*(o+13))],2,7); c.line([(-34,-46+sg*(o+13)),(-12,-46+sg*(o+18)),(12,-46+sg*(o+18)),(34,-46+sg*(o+13))],3,3)
    q=seg(t,.22,.7)
    if 0<q<1:
        for i in range(3): c.arc(-70+i*16,-60,74,8*(1-q),5 if i==1 else 3,-28+q*22,46+q*10)
        drops(c,q*.8,11,16,0,-46,110,110,cs=(3,3,5),big=3)
def s40(c,t):
    R=rnd(4)
    for i in range(22): l=R.uniform(0,.38); q=seg(t,l,l+.62); a=R.uniform(-1,1); x=-150+(150+a*46)*out(q); y=-128+(100+a*14)*q-26*sin(pi*q); c.puff(x,y,(7+11*q)*R.uniform(.7,1.15),q) if 0<q<1 else 0
    for i in range(34): l=R.uniform(0,.5); q=seg(t,l,l+.5); x=-150+R.uniform(60,210)*q; y=-130+R.uniform(20,130)*q+4*sin(q*14+i); c.dot(x,y,R.choice((4,5,5)),2) if 0<q<1 else 0
def s41(c,t):
    for i,(x,h,l) in enumerate(((-96,34,-14),(-70,52,12),(-42,48,-10),(-16,78,14),(8,92,-8),(32,62,16),(54,36,10))):
        q=seg(t,i*.055,i*.055+.2); z=1-seg(t,.74,.98); g=h*out(q)*z
        if g>3:
            n=9; pts=[(x+l*(j/n)**1.6+5*sin(j*1.1+i)*(1-j/n),2-g*j/n) for j in range(n+1)]
            for j in range(n): w=11*(1-j/n)+2; c.line([pts[j],pts[j+1]],1,w+3)
            for j in range(n): w=11*(1-j/n)+1; c.line([pts[j],pts[j+1]],3,w); c.line([(pts[j][0]-w*.25,pts[j][1]),(pts[j+1][0]-w*.22,pts[j+1][1])],4,max(1,w*.3))
            if i%2: u,v=pts[5]; c.poly([(u,v),(u+11,v-7),(u+5,v+3)],5)
            c.disc(x,2,13,1,4); c.disc(x,1,11,2,3)
        drops(c,seg(t,i*.055,i*.055+.5)*.7,40+i,5,x,0,55,130,cs=(3,4)) if q>0 else 0
def s50(c,t):
    R=rnd(51)
    for i in range(20): l=i*.018; q=seg(t,l,l+.55); g=R.uniform(7,16); x=-195+i*8.5+R.uniform(-5,5); y=-4-R.uniform(2,22)*q; c.puff(x,y,g*(.5+.5*out(q)),q) if 0<q<1 else 0
    q=seg(t,.12,.5)
    if 0<q<1: r=58*out(q); c.star(2,-44,r+4,3,9,.2,.5-.3*q); c.star(2,-44,r,5,9,.2,.45-.3*q); c.star(2,-44,r*.55,5,7,.5,.4) if q<.6 else 0
    drops(c,seg(t,.14,1)*.9,6,20,4,-34,130,150,cs=(3,4,5),big=4); shock(c,seg(t,.12,.6),0,2,80,6)
def s51(c,t):
    e=out(seg(t,0,.35)); R=rnd(13); z=1-seg(t,.8,1); pts=[(-118+i*17,3+R.uniform(-5,5)) for i in range(12)]; n=int(11*e)
    for i in range(n): w=(7*sin(pi*(i+1)/12)+2)*z; c.line([pts[i],pts[i+1]],1,w+4); c.line([pts[i],pts[i+1]],5,w*.7) if w>1 else 0
    for i in range(11):
        q=seg(t,i*.03,i*.03+.16); g=(18+44*sin(pi*(i+1)/12))*out(q)*(1-seg(t,.7,.95)); x,y=pts[i]; s=1 if i%2 else -1
        if g>4: c.poly([(x-9,y+3),(x-6+s*8,y-g),(x+3+s*8,y-g+7),(x+10,y+3)],1); c.poly([(x-7,y+2),(x-5+s*8,y-g+2),(x+1+s*7,y-g+8),(x+1,y+2)],4); c.poly([(x+1,y+2),(x+1+s*7,y-g+8),(x+8,y+2)],2)
    drops(c,seg(t,.05,1)*.9,14,24,10,0,140,190,cs=(3,4,5),big=4); dust(c,seg(t,.1,1),15,8,0,4,95,12)
def s60(c,t): 
    R=rnd(21); fl=[]
    for i in range(90):
        l=R.uniform(0,.72); q=(t-l)/.3; a=R.uniform(-1,1); v=R.uniform(.8,1.1)
        if 0<q<1: x=-62+(100*v)*q; y=-130+112*q+a*(4+26*q); r=(5+13*sin(pi*q*.8)); k=2 if q>.72 else 3 if q>.45 else 4 if q>.2 else 5; fl.append((k,x,y,r))
    for k,x,y,r in sorted(fl): c.disc(x,y,r,k)
    for k,x,y,r in sorted(fl): c.disc(x-1,y+1,r*.55,min(5,k+1))
    c.edge(); q=seg(t,.25,1); (dust(c,q,22,6,6,2,48,11) if q>0 else 0); drops(c,q*.8,23,16,6,-8,80,150,cs=(3,4,5),big=2)
def s61(c,t):
    for i in range(5):
        l=i*.11; q=seg(t,l,l+.5)
        if 0<q<1: x=-150+175*out(q); r=46+22*q; w=20*(1-q)+2; y=-52+(i%2)*14; c.arc(x-r*.6,y,r,w,2,-58,58); c.arc(x-r*.6-1,y,r-2,w*.7,3,-52,52); c.arc(x-r*.6-2,y,r-3,w*.34,5,-44,44)
    R=rnd(31)
    for i in range(30): l=R.uniform(0,.5); q=seg(t,l,l+.4); x=-150+250*q; y=R.uniform(-125,0); L=R.uniform(10,26); c.line([(x-L,y),(x,y)],R.choice((3,4,5)),R.choice((1,1,2))) if 0<q<1 else 0
    dust(c,seg(t,.15,1),32,12,-10,2,95,11)
def arrow(c,x,y,a,L=30): u,v=cos(a),sin(a); b=(x-u*L,y-v*L); c.line([b,(x,y)],1,4); c.line([b,(x,y)],3,2); c.poly([(x+u*5,y+v*5),(x-u*6-v*5,y-v*6+u*5),(x-u*6+v*5,y-v*6-u*5)],5); [c.line([(b[0]+u*k,b[1]+v*k),(b[0]+u*k-u*5-v*5*s,b[1]+v*k-v*5+u*5*s)],4,2) for k in(1,5,9) for s in(-1,1)]
def s70(c,t):
    for i in range(3): q=seg(t,i*.07,.28+i*.07); (c.arc(-122,-92,12+58*q,6*(1-q)+1,4,-38,30) if 0<q<1 else 0)
    R=rnd(41); A=rad(62)
    for i in range(11):
        l=.2+R.uniform(0,.38); q=(t-l)/.16; X=R.uniform(-48,50); Y=R.uniform(-8,8); 
        if q<=0: continue
        k=clamp(q); 
        if t<.94 or i%2: arrow(c,X-(1-k)*92,Y-(1-k)*173,A,30 if k<1 else 24)
        if 1<q<3: dust(c,(q-1)/2,50+i,2,X,Y,13,5)
def s71(c,t):
    f=seg(t,0,.26)
    if f<1: x=-110+110*f; y=-92+84*f-44*sin(pi*f); c.disc(x,y,8,1); c.disc(x,y,6.5,2); c.disc(x-2,y-2,2,4); c.line([(x+4,y-7),(x+8,y-12)],4,2); c.star(x+9,y-14,6,5,4,t*20)
    else:
        q=seg(t,.26,1); R=rnd(61); (c.star(0,-12,40*(1-q*7),5) if q<.14 else 0)
        for i in range(20): l=R.uniform(0,.2); z=seg(q,l,l+.8); a=R.uniform(0,2*pi); d=R.uniform(8,62); c.puff(cos(a)*d*out(z),-26+sin(a)*d*.6*out(z)-14*z,R.uniform(11,21)*(.4+.6*out(clamp(z*2))),z) if 0<z<1 else 0
def dial(c,x,y,r,a,b):
    c.disc(x,y,r,1); c.disc(x,y,r-2,3); c.disc(x,y,r-6,1); c.disc(x,y,r-7.5,5 if r>30 else 4)
    for i in range(12): q=pi*i/6; k=9 if i%3 else 13; c.line([(x+(r-k)*cos(q),y+(r-k)*sin(q)),(x+(r-8)*cos(q),y+(r-8)*sin(q))],1 if i%3==0 else 2,3 if i%3==0 else 1)
    for q,L,w in((a,.62,3),(b,.42,5)): c.line([(x,y),(x+r*L*cos(q),y+r*L*sin(q))],1,w)
    c.disc(x,y,4,2)
def s80(c,t):
    e=out(seg(t,0,.18)); z=1-seg(t,.86,1); k=min(seg(t,.05,.42),1); r=52*e*(1 if z==1 else z)
    if r>6: dial(c,0,-152,r*.74,-pi/2+k*6*pi,-pi/2+k*pi*1.5)
    q=seg(t,.42,.78)
    if 0<q<1: c.ring(0,-50,54+52*out(q),54+52*out(q),6*(1-q)+1,4); [c.line([(cos(a)*(58+30*q),-50+sin(a)*(58+30*q)),(cos(a)*(66+44*q),-50+sin(a)*(66+44*q))],5,2) for a in [i*pi/6 for i in range(12)]]
def gear(c,x,y,r,a,n=8):
    p=[]
    for i in range(n):
        for o,k in((-.32,.8),(-.2,1),(.2,1),(.32,.8)): q=a+2*pi*(i+o)/n; p.append((x+r*k*cos(q),y+r*k*sin(q)))
    c.poly([(x+(u-x)*1.12,y+(v-y)*1.12) for u,v in p],1); c.poly(p,3); c.disc(x,y,r*.55,2); c.disc(x-1,y-1,r*.42,4); c.disc(x,y,r*.2,1)
def s81(c,t):
    e=out(seg(t,0,.2))*(1-seg(t,.84,1)); X=-165; Y=-70
    for i,(r,sp) in enumerate(((19,1),(14,-1.4),(16,1.2))): a=-t*5.2+i*2.1; gear(c,X+72*e*cos(a),Y+44*e*sin(a),r*e,-t*9*sp) if e>.15 else 0
    for i in range(3): a=-t*760+i*120; (c.arc(X,Y,92*e,7,4,a,a+72,.72),c.poly([(X+(92*e+8)*cos(rad(a)),Y+.72*(92*e+8)*sin(rad(a))),(X+(92*e-13)*cos(rad(a)),Y+.72*(92*e-13)*sin(rad(a))),(X+88*e*cos(rad(a-13)),Y+.72*88*e*sin(rad(a-13)))],4)) if e>.4 else 0
    R=rnd(71)
    for i in range(16): l=R.uniform(.2,.6); q=seg(t,l,l+.35); x=X+R.uniform(-46,46); y=-6-104*q; (c.line([(x-3,y),(x+3,y)],5,1),c.line([(x,y-3),(x,y+3)],5,1)) if 0<q<1 else 0
def s90(c,t):
    for i,(x,y,l) in enumerate(((-34,4,0),(40,6,.08),(4,-6,.16))):
        q=seg(t,l,l+.16); z=1-seg(t,.8,.98); e=out(q)*z
        if e>.05: c.disc(x,y,30*e,1,8*e); c.disc(x,y,27*e,3,6.6*e); c.disc(x,y,22*e,1,5*e); c.ten.append((x,y,out(seg(t,l+.05,l+.3))*z,sin(t*9+i*2)*7,i))
        drops(c,seg(t,l+.05,l+.6)*.7,80+i,7,x,y,60,130,cs=(3,4))
def s91(c,t):
    R=rnd(91); k=out(seg(t,0,.45)); z=seg(t,.72,1)
    for i in range(26): a=R.uniform(0,2*pi); d=R.uniform(.2,1); f=(1-k)*150+k*46; x=cos(a+k*1.6)*f*d; y=-46+sin(a+k*1.6)*f*d*.72; r=R.uniform(12,21)*(.5+.5*k)*(1-z); c.pf.append((x,y,r,(1,1,2,3))) if r>2 else 0
    c.flush()
    for x,y,g in((-14,-54,20),(14,-40,22),(4,-62,18),(-6,-30,18)): c.pf.append((x*k,y,g*k*(1-z),(1,1,2,3))) if k>.6 else 0
    c.flush()
    for i,(x,y) in enumerate(((-24,-62),(18,-78),(30,-34),(-34,-26),(0,-48))):
        o=seg(t,.38+i*.05,.46+i*.05)*(1-seg(t,.7,.76)); r=9 if i==4 else 6
        if o>.1: c.disc(x,y,r+2,4,(r*.62+1.5)*o); c.disc(x,y,r,5,r*.62*o); c.disc(x,y,r*.3,1,r*.6*o)
def s100(c,t):
    q=seg(t,0,.5); z=1-seg(t,.75,1)
    if q<1: c.arc(-52,-34,88,24*(1-q),3,70-150*out(clamp(q*2)),70); c.arc(-52,-34,86,14*(1-q),5,70-140*out(clamp(q*2)),66)
    for i in range(9): a=rad(-160+i*17.5); g=out(seg(t,.04+i*.012,.22+i*.012))*z*(34+26*(i%3)); x,y=6+14*cos(a),-20+14*sin(a); u,v=cos(a),sin(a); (c.poly([(x-v*8,y+u*8),(x+u*g,y+v*g),(x+v*8,y-u*8)],1),c.poly([(x-v*6,y+u*6),(x+u*(g-3),y+v*(g-3)),(x,y)],5),c.poly([(x,y),(x+u*(g-3),y+v*(g-3)),(x+v*6,y-u*6)],3)) if g>5 else 0
    drops(c,seg(t,.06,1)*.9,101,20,6,-36,120,140,cs=(4,5),big=3); shock(c,seg(t,.05,.5),4,2,74,5)
def flake(c,x,y,r): [c.line([(x-r*cos(a),y-r*sin(a)),(x+r*cos(a),y+r*sin(a))],5,1) for a in(0,pi/3,2*pi/3)]
def s101(c,t):
    R=rnd(111)
    for i in range(64): l=R.uniform(-.1,.75); q=(t-l)/R.uniform(.2,.34); y=R.uniform(-150,4); (lambda x:(c.line([(x,y),(x-R.uniform(14,34),y-6)],R.choice((3,4,4,5)),R.choice((1,2,2)))))( -170+330*q) if 0<q<1 else 0
    for i in range(12): l=R.uniform(0,.6); q=seg(t,l,l+.4); y=R.uniform(-140,-20); r=R.choice((3,4,6)); (flake(c,-160+280*q,y+22*q,r) if 0<q<1 else 0)
    z=1-seg(t,.84,1)
    for i,(x,h) in enumerate(((-34,26),(-18,44),(2,30),(20,52),(38,28))): c.spike(x,4,h*out(seg(t,.3+i*.05,.5+i*.05))*z,8,(x-2)*.25)
def s110(c,t):
    e=out(seg(t,0,.28)); z=1-seg(t,.86,1); k=seg(t,.28,.45)
    if z<=0: return
    for i in range(7): x=-42+i*14; X=x*(1-.62*k); y=-150+(150-30-(i%3)*22)*e; c.line([(x*1.5,-200),(X,y)],1,3); c.line([(x*1.5,-200),(X,y)],4,1)
    if t>.2:
        for i in range(7): q=seg(t,.2+i*.035,.34+i*.035); w=(34-14*k)*(1+.06*sin(t*50)*(k==1)); y=-12-i*11; (c.arc(0,y-3,w,5,1,8,8+164*q,.34),c.arc(0,y-3,w,2.6,4 if i%2 else 3,10,10+160*q,.34)) if q>0 else 0
    q=seg(t,.45,.7); (c.star(0,-44,32*sin(pi*q),5,4,.3,.16) if 0<q<1 else 0)
def s111(c,t):
    f=seg(t,0,.24)**2; b=1-abs(sin(seg(t,.24,.44)*pi))*.09; z=seg(t,.76,1); top=-190; bot=(top+(4-top)*f)*(b if f==1 else 1)-190*z**1.5
    if bot<top+8: return
    n=9
    for i in range(n):
        x0,x1=-62+i*124/n,-62+(i+1)*124/n; w=3*sin(i*1.7+t*8); c.poly([(x0,top),(x1,top),(x1+w,bot),(x0+w,bot)],1 if i%2 else 2); c.poly([(x0+2,top),(x1-3,top),(x1-3+w,bot-1),(x0+2+w,bot-1)],3); c.poly([(x0+3,top),(x0+7,top),(x0+7+w,bot-1),(x0+3+w,bot-1)],4)
        c.poly([(x0+w,bot-9),(x1+w,bot-9),(x1+w,bot-4),(x0+w,bot-4)],5); [c.line([(x0+w+j,bot-4),(x0+w+j,bot+3)],5,2) for j in range(1,14,4)]
    dust(c,seg(t,.22,.8),121,9,0,4,84,12,(1,5,5,5)) if t>.22 else 0
def s120(c,t):
    k=out(seg(t,0,.34)); z=seg(t,.55,1); n=int(26*k); R=rnd(131); pts=[(-66+i*5.1,-52+17*sin(i*.62)*(1-i/40)) for i in range(27)]
    for j,(w,co) in enumerate(((21,1),(16,2),(6,3))):
        for i in range(n):
            if i/26<z*1.15: continue
            q=w*(.45+.55*sin(pi*(i+2)/29)); c.line([(pts[i][0],pts[i][1]-(j==2)*4),(pts[i+1][0],pts[i+1][1]-(j==2)*4)],co,q)
    for i in range(12):                          # 지워지는 글자 조각
        l=R.uniform(.25,.6); q=seg(t,l,l+.4); x,y=R.uniform(-50,56),R.uniform(-84,-20)
        if 0<q<1: x+=30*q; y-=38*q*q; [c.line([(x+a,y+b),(x+u,y+v)],5 if q<.6 else 4,2) for a,b,u,v in((-4,-4,4,-4),(R.choice((-4,0)),-4,R.choice((0,4)),5))[:2 if q<.7 else 1]]
    drops(c,seg(t,.1,1)*.8,132,16,20,-46,120,90,cs=(3,3,4),big=4)
def s121(c,t):
    R=rnd(141)
    for i in range(20):
        l=R.uniform(0,.42); q=seg(t,l,l+.58); a=R.uniform(0,6.28)
        if 0<q<1:
            x=-140+150*out(q)+cos(a+q*7)*(14+34*q); y=-70+30*q+sin(a+q*7)*(12+26*q); r=a+q*9; f=.35+.65*abs(cos(q*8+a)); u=(cos(r)*12,sin(r)*12); v=(-sin(r)*9*f,cos(r)*9*f); Q=lambda k:[(x+k*(s*u[0]+o*v[0]),y+k*(s*u[1]+o*v[1])) for s,o in((-1,-1),(1,-1),(1,1),(-1,1))]
            c.poly(Q(1.16),1); c.poly(Q(1),4 if i%4 else 5)
            if f>.5: [c.line([(x-u[0]*.65+o*v[0],y-u[1]*.65+o*v[1]),(x+u[0]*(.6 if o else .3)+o*v[0],y+u[1]*(.6 if o else .3)+o*v[1])],2,1) for o in(-.45,0,.45)]
    q=seg(t,.3,.85); [c.arc(6,-46,54+i*9,6*(1-q),3,q*420+i*150,q*420+i*150+90,.8) for i in range(2)] if 0<q<1 else 0
def s130(c,t):
    for i in range(3): q=seg(t,i*.1,.4+i*.1); (c.ring(-138,-84,10+46*q,10+46*q,5*(1-q)+1,4 if i%2 else 5) if 0<q<1 else 0)
    k=seg(t,.22,.38)**2; z=seg(t,.86,1); c.door=(k,z)
    q=seg(t,.4,.6)
    if t>.38 and z==0:                           # 쇠사슬과 자물쇠
        for s in(-1,1):
            for j in range(9): u=j/8; (c.ring(s*(38-76*u),-104+78*u,5,4,2.4,1),c.ring(s*(38-76*u),-104+78*u,4,3,1.4,4)) if u<=q*1.05 else 0
        if q>.9: c.ring(0,-76,10,12,4,1,180,360); c.ring(0,-76,9,11,2.4,4,180,360); c.poly([(-15,-77),(15,-77),(15,-52),(-15,-52)],1); c.poly([(-13,-75),(13,-75),(13,-54),(-13,-54)],3); c.poly([(-13,-75),(13,-75),(13,-71),(-13,-71)],4); c.disc(0,-66,3.4,1); c.poly([(-2,-66),(2,-66),(3,-57),(-3,-57)],1)
    dust(c,seg(t,.36,.75),151,8,0,4,58,10) if t>.36 else 0
def s131(c,t):
    f=seg(t,.0,.26); g=seg(t,.26,.42); z=seg(t,.78,1); y0=-190+104*f*f; 
    if z>=1: return
    n=7; hw=44+8*g; X=[-hw+2*hw*i/n for i in range(n+1)]; sag=lambda x:(1-(x/hw)**2)
    topy=lambda x:(y0-26*sag(x)*(.3+.7*g)+10*g*(abs(x)/hw)**2); L=(24+100*g)*(1-z)+4*z; b=lambda x:min(5,topy(x)+L+6*sin(x*.13+t*6)*(1-g*.6)+18*g*(abs(x)/hw)); off=z*70
    c.poly([(x*1.05+off,topy(x)-2) for x in X]+[(x*1.05+off,b(x)+2) for x in X[::-1]],1); rows=5
    for i in range(n):
        for j in range(rows): u=lambda x,k:(x+off,topy(x)+(b(x)-topy(x))*k/rows); Q=[u(X[i],j),u(X[i+1],j),u(X[i+1],j+1),u(X[i],j+1)]; c.poly(Q,2+(i*2+j*3)%4); c.line([Q[0],Q[1]],1,1); c.line([Q[0],Q[3]],1,1)
    dust(c,seg(t,.34,.8),161,8,0,4,66,10,(1,5,5,5)) if t>.34 else 0
# 일반 공격. (0,0) 은 맞는 자리의 가운데
def n_slash(c,t): k=out(seg(t,0,.45)); z=1-seg(t,.4,1); a=-120+190*k; b=a-130*z; c.arc(-26,0,44,17*z+1,2,b,a); c.arc(-26,0,43,11*z,4,b+6,a); c.arc(-26,0,42,5*z,5,b+14,a); drops(c,seg(t,.25,1)*.6,1,8,10,6,80,90,cs=(4,5),big=2)
def n_claw(c,t):
    q=out(seg(t,0,.4)); z=1-seg(t,.4,1)
    for i in range(3): c.arc(-58+i*15,-4,58,9*z,3,-34+6*i,-34+6*i+66*q); c.arc(-59+i*15,-4,57,4.5*z,5,-32+6*i,-34+6*i+62*q)
def n_bite(c,t):
    o=20*(1-out(seg(t,0,.35)))
    if t<.75:
        for g in(-1,1):
            c.line([(-25,g*(o+13)),(-9,g*(o+17)),(9,g*(o+17)),(25,g*(o+13))],3,5)
            for i in range(5): x=-20+i*10; L=14 if i in(0,4) else 9; X=x+(2.5 if g>0 else -2.5); c.poly([(X-5,g*(o+15)),(X+5,g*(o+15)),(X,g*(o+15-L))],1); c.poly([(X-3,g*(o+15)),(X+3,g*(o+15)),(X,g*(o+17-L))],5)
    drops(c,seg(t,.3,1)*.6,2,9,0,0,90,90,cs=(3,4),big=2) if t>.3 else 0
def n_blunt(c,t):
    q=seg(t,0,.7); r=30*out(q); (c.star(0,0,r+3,3,8,.2,.55-.35*q),c.star(0,0,r,5,8,.2,.5-.35*q)) if q<1 else 0; (c.ring(0,0,36*out(t),36*out(t),4*(1-t)+1,4,gap=3) if t>.25 else 0); drops(c,t*.6,3,10,0,0,95,110,cs=(3,4,5),big=3)
def n_splash(c,t):
    e=out(seg(t,0,.45)); z=1-seg(t,.4,1); R=rnd(5); r=17*out(seg(t,0,.25))*z
    B=[(i*.79+R.uniform(-.2,.2),R.uniform(20,40),R.choice((2,3,4,6))) for i in range(8)]; Q=[(cos(a)*d*e,sin(a)*d*e*.85+16*t*t,g*(1-.55*seg(t,.35,1))) for a,d,g in B]
    c.disc(r*.5,r*.35,r*.7,3); c.disc(-r*.6,r*.3,r*.6,3); c.disc(r*.35,-r*.55,r*.6,3)
    c.disc(0,0,r,3); [c.disc(x,y,g,3) for x,y,g in Q] if t<.95 else 0; c.disc(-r*.15,-r*.2,r*.62,4); [(c.disc(x-1,y-1,g*.55,4),c.dot(x-2,y-2,5,2)) for x,y,g in Q] if t<.95 else 0; c.disc(-r*.35,-r*.4,r*.25,5)
def n_thrust(c,t):
    q=out(seg(t,0,.35)); z=1-seg(t,.35,.9); [c.poly([(-60+56*q,y-w*z),(-14+48*q,y),(-60+56*q,y+w*z),(-60-10*q,y)],k) for y,w,k in((0,8,3),(0,5,5),(-13,3,4),(13,3,4))] if z>.1 else 0; (c.star(30,0,20*sin(pi*seg(t,.2,.8))+1,5,4,.78,.2) if .2<t<.8 else 0)
def n_puff(c,t): R=rnd(8); [c.puff(cos(a)*d*out(t),sin(a)*d*.8*out(t)-10*t,g,t) for a,d,g in[(R.uniform(0,6.3),R.uniform(6,34),R.uniform(8,15)) for _ in range(11)]]; [c.dot(cos(a)*52*out(t)*k,sin(a)*44*out(t)*k,5,2) for a,k in[(R.uniform(0,6.3),R.uniform(.5,1)) for _ in range(14)] if t<.85]
def n_cloth(c,t):
    R=rnd(9); [(lambda x,y,s:c.poly([(x-s,y-s*.7),(x+s,y-s),(x+s*.8,y+s),(x-s*.9,y+s*.8)],2+i%4))(cos(i*.7)*42*out(t),sin(i*.7)*34*out(t)+24*t*t,8*(1-t)+1) for i in range(9)]; n_blunt_ring(c,t)
def n_blunt_ring(c,t): c.ring(0,0,38*out(t)+2,38*out(t)+2,5*(1-t)+1,5,gap=4)
# 날아가는 것: 네 장을 되풀이하고 화면에서 옮긴다
def p_orb(c,t): k=int(t*4); [c.disc(-12-i*8,(3 if (i+k)%2 else -3),7-i*1.8,2) for i in range(3)]; c.disc(0,0,10,2); c.disc(1,0,8,3); c.disc(1,-1,5.5,4); c.disc(2-(k%2),-2,2.8,5); c.dot(-34+k*3,-6+k*3,4,2); c.dot(-26-k*2,7-k,5,2)
def p_arrow(c,t): arrow(c,14,0,0,38); k=int(t*4); [c.line([(-34-k*3-i*5,y),(-26-k*3,y)],4,1) for i,y in enumerate((-4,4))]
def p_icicle(c,t): k=int(t*4); c.poly([(22,0),(-12,-8),(-22,0),(-12,8)],3); c.poly([(22,0),(-12,-7),(-20,0)],5); c.line([(-14,2),(12,1)],4,2); [c.dot(-26-i*7-k*2,(-5,4,0)[i],4,2) for i in range(3)]
def p_wave(c,t): k=int(t*4); [c.arc(-46+i*13,0,30+i*3,6,(4 if (i+k)%2 else 5),-34,34) for i in range(3)]
# 동료를 돕는 신호: 몸 둘레
def u_aura(c,t):
    q=out(seg(t,0,.6)); z=seg(t,.6,1); w=6*(1-z); (c.ring(0,0,46*q+4,12*q+2,w+1,3),c.ring(0,0,46*q+3,12*q+1,w,5)) if w>.6 else 0; R=rnd(12)
    for i in range(12): l=R.uniform(0,.4); p=seg(t,l,l+.6); x=R.uniform(-44,44); y=-4-92*p; (c.poly([(x-5,y+3),(x,y-3),(x+5,y+3),(x+5,y+7),(x,y+1),(x-5,y+7)],4 if i%2 else 5)) if 0<p<.92 else 0
A={'a00':('slime','splash'),'a01':('steel','slash'),'a02':('fang','bite'),'a03':('fang','bite'),'a04':('dirt','blunt'),'a05':('gel','splash'),'a06':('acid','claw'),'a07':('steel','thrust'),'a08':('fang','bite'),'a09':('steel','slash'),'a10':('gel','splash','orb'),'a11':('soul','puff','orb'),'a12':('honey','splash','orb'),'a13':('howl','blunt','wave'),'a14':('acid','puff','orb'),'a15':('honey','splash'),'a16':('dirt','blunt',None,'bone'),'a17':('honey','splash',None,'honey'),'a18':('dirt','blunt'),'a19':('dirt','blunt',None,'gust'),
'b00':('fang','claw'),'b01':('gold','blunt'),'b02':('ice','splash'),'b03':('fang','bite'),'b04':('quilt','cloth'),'b05':('steel','slash'),'b06':('steel','thrust'),'b07':('ice','claw'),'b08':('fang','bite'),'b09':('fang','bite'),'b10':('dirt','blunt','arrow'),'b11':('gold','blunt','arrow'),'b12':('ice','splash','icicle'),'b13':('ink','splash','orb'),'b14':('gust','puff','orb'),'b15':('dirt','claw'),'b16':('gold','blunt',None,'gold'),'b17':('ice','blunt'),'b18':('page','thrust'),'b19':('dirt','blunt'),
'c00':('spore','puff'),'c01':('gust','claw'),'c02':('dark','claw'),'c03':('dirt','slash'),'c04':('gold','blunt'),'c05':('acid','puff'),'c06':('gel','splash','orb'),'c07':('dark','blunt'),'c08':('curtain','blunt'),'c09':('steel','blunt'),'c10':('acid','puff','orb'),'c11':('rock','claw'),'c12':('fang','blunt','orb'),'c13':('curtain','slash'),'c14':('gold','blunt','orb'),'c15':('spore','puff',None,'spore'),'c16':('gust','puff',None,'gust'),'c17':('ink','splash',None,'ink'),'c18':('gust','puff','orb'),'c19':('acid','puff',None,'acid'),
'z00':('slime','splash'),'z01':('bone','slash'),'z02':('acid','bite'),'z03':('fang','bite'),'z04':('spore','puff'),'z05':('steel','slash'),'z06':('gust','claw'),'z07':('steel','slash'),'z08':('gold','blunt'),'z09':('dark','claw'),'z10':('ice','thrust'),'z11':('string','claw'),'z12':('ink','splash'),'z13':('gold','blunt')}
def attack(k):                                   # 시안 페이지가 읽는 이름: 맞음, 날아감, 지원
    p,h,*r=A[k]; r+=[None]*(2-len(r)); return [f'n_{h}_{p}',r[0] and f'p_{r[0]}_{p}',r[1] and f'u_aura_{r[1]}']
SMALL=sorted({n for k in A for n in attack(k) if n})
LEAD={'0_0':.05,'0_1':.05,'1_0':.25,'1_1':.1,'2_0':.12,'2_1':.3,'3_0':.12,'3_1':.22,'4_0':.35,'4_1':.25,'5_0':.2,'5_1':.12,'6_0':.2,'6_1':.25,'7_0':.38,'7_1':.28,'8_0':.42,'8_1':.1,'9_0':.2,'9_1':.4,'10_0':.08,'10_1':.3,'11_0':.45,'11_1':.24,'12_0':.2,'12_1':.3,'13_0':.38,'13_1':.3}      # 전체 길이 가운데 맞는 순간
N=[('slime','slime'),('steel','bone'),('dirt','acid'),('howl','fang'),('spore','root'),('dirt','rock'),('gust','gust'),('gold','smoke'),('gold','wind'),('dark','dark'),('ice','ice'),('string','curtain'),('ink','page'),('gold','quilt')]
LEN={'3_0':1100,'6_0':1050,'8_0':1200,'8_1':1200,'11_0':1200,'11_1':1150,'13_0':1300,'13_1':1200,'9_1':1150,'10_1':1150}
def rgba(im,pal):
    a=np.array(im); lut=np.zeros((8,4),np.uint8)
    for i,h in enumerate(P[pal]): lut[i+1]=[int(h[k:k+2],16) for k in(1,3,5)]+[255]
    return lut[a]
def put(o,q,x,y):                                # x,y = 그림의 왼쪽 위
    h,w=q.shape[:2]; X0,Y0=max(0,x),max(0,y); X1,Y1=min(W,x+w),min(H,y+h)
    if X1>X0 and Y1>Y0: s=q[Y0-y:Y1-y,X0-x:X1-x]; m=s[...,3]>0; o[Y0:Y1,X0:X1][m]=s[m]
def fig(n): a=np.array(Image.open(f'{CELL}/{n}.png').convert('RGBA')); ys,xs=np.nonzero(a[...,3]>0); return a[ys.min():ys.max()+1,xs.min():xs.max()+1]
def make(kv):
    if isinstance(kv,str): a,b,pal=kv.split('_'); key,f,n,step,k=kv,globals()[f'{a}_{b}'],{'n':8,'p':4,'u':14}[a],{'n':50,'p':60,'u':65}[a],None
    else: k,q=kv; key=f'{k}_{q}'; f=globals()[f's{k}{q}']; pal=N[k][q]; step=62; n=round(LEN.get(key,950)/62)
    F=[]
    ant=fig('a02_idle')[::2,::2] if key=='2_0' else None; ten=fig('c07_idle') if key=='9_0' else None
    if key=='13_0':
        import front; m=os.path.join(os.path.dirname(os.path.dirname(D)),'monster-75','maps'); door=front.door(front.load(m,'13'),68).astype(np.uint8); g=np.dstack([door,np.full(door.shape[:2],255,np.uint8)]); from pal import pack,palette,snap; door=snap(g,palette(pack(g.reshape(-1,4)),14))
    for i in range(n):
        t=(i+.5)/n; c=C(); c.ant=[]; c.ten=[]; c.door=None; f(c,t); c.flush(); c.edge(); o=np.zeros((H,W,4),np.uint8)
        if c.door and c.door[0]>0: q,z=c.door; h=round(len(door)*(1-z)); y=round(OY+4-len(door)-(1-q)*110); put(o,door[:h] if z else door,OX-34,y)
        body=rgba(c.im,pal); m=body[...,3]>0; o[m]=body[m]
        for x,y,u,j in c.ant: h=int(len(ant)*u); put(o,(ant if j%2 else ant[:,::-1])[:h],OX+x-ant.shape[1]//2,OY+y-h) if h>2 else 0
        for x,y,u,sw,j in c.ten:
            q=ten[:-14]; h=int(len(q)*u)
            if h>3: q=q[:h]; q=q if j!=1 else q[:,::-1]; r=np.zeros((h,q.shape[1]+24,4),np.uint8); [r.__setitem__((v,slice(12+int(sw*(1-v/h)),12+int(sw*(1-v/h))+q.shape[1])),q[v]) for v in range(h)]; put(o,r,OX+x-r.shape[1]//2,OY+y-h)
        F.append(o)
    on=np.any([q[...,3]>0 for q in F],0); ys,xs=np.nonzero(on.any(1))[0],np.nonzero(on.any(0))[0]; x0,x1,y0,y1=xs[0],xs[-1]+1,ys[0],ys[-1]+1; cw,ch=x1-x0,y1-y0; col=6; Z=np.zeros((-(-n//col)*ch,col*cw,4),np.uint8)
    for i,q in enumerate(F): Z[i//col*ch:i//col*ch+ch,i%col*cw:i%col*cw+cw]=q[y0:y1,x0:x1]
    assert set(np.unique(Z[...,3]))<={0,255}; Image.fromarray(Z).quantize(64,method=Image.FASTOCTREE,dither=0).save(f'{D}/{key}.png',optimize=True) if len(np.unique(Z.reshape(-1,4),axis=0))<=64 else Image.fromarray(Z).save(f'{D}/{key}.png',optimize=True)
    return key,dict(n=n,ms=step,lead=round(LEAD.get(key,0)*n*step),col=col,w=int(cw),h=int(ch),ax=int(OX-x0),ay=int(OY-y0),colors=len(np.unique(Z.reshape(-1,4),axis=0))-1)
if __name__=='__main__':
    os.makedirs(D,exist_ok=True); sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from multiprocessing import get_context
    with get_context('fork').Pool(7) as p: J=dict(p.map(make,SMALL+[(k,s) for k in range(14) for s in(0,1)],1))
    json.dump(J,open(f'{D}/fx.json','w')); print(len(J),'개, 가장 많은 색',max(v['colors'] for v in J.values()))
