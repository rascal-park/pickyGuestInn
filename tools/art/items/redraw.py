"""두 개만 새로 찍은 도트: 기름 친 톱니(c_gear), 행운의 동전(k_coin). 받은 그림의 색과 구도를 따르고, 면을 3~4단계로 또렷하게 나눈다. 빛은 왼쪽 위."""
import numpy as np
LINE,DEEP,DARK,SHADE,MID,GOLD,LIGHT,SPARK=(40,20,16),(84,42,22),(122,62,24),(164,86,24),(212,124,28),(240,164,36),(254,208,66),(255,240,150)
yy,xx=np.mgrid[:66,:66].astype(float)
def grid(f,n=5):      # a dot belongs to a shape when more than half of it does
    s=sum(f(yy+(j+.5)/n-.5,xx+(i+.5)/n-.5) for j in range(n) for i in range(n)); return s>n*n/2
def move(m,dy,dx): return np.roll(np.roll(m,dy,0),dx,1)
def rim(m,dy,dx): return m&~move(m,dy,dx)       # the dots of m on the side that (dy,dx) points at
def ring(m): return m&~(move(m,1,0)&move(m,-1,0)&move(m,0,1)&move(m,0,-1))
def paint(o,m,c): o[m,:3]=c; o[m,3]=255
def disc(cy,cx,r): return grid(lambda y,x:(y-cy)**2+(x-cx)**2<=r*r)
def gear():
    cy,cx=30.5,34.5
    def body(y,x):
        dy,dx=y-cy,x-cx; r=np.hypot(dy,dx); a=(np.arctan2(dy,dx)+np.pi/2)%(np.pi/4); a=np.minimum(a,np.pi/4-a); half=np.arcsin(np.minimum(1,(6.6-(r-21)*.16)/np.maximum(r,1)))
        return (r<=21.5)|((r<=29.3)&(a<=half))
    face=grid(body); hole=disc(cy,cx,5.6); o=np.zeros((66,66,4),int)
    side=np.zeros_like(face)
    for k in range(1,5): side|=move(face,k,-k)
    paint(o,side,DEEP); paint(o,side&~move(face,2,-2)&~move(face,1,-1)&(yy<cy+4),SHADE)
    d=(xx-cx)+(yy-cy)      # light falls off from the upper left in three clear steps
    paint(o,face,GOLD); paint(o,face&(d>9),MID); paint(o,face&(d>30),SHADE)
    paint(o,face&(d<-20),LIGHT); up=rim(face,1,0)|rim(face,0,1); up2=up|move(up,1,1)&face; low=rim(face,-1,0)|rim(face,0,-1); low2=low|move(low,-1,-1)&face
    paint(o,low2&(d>-30),MID); paint(o,low2&(d>6),SHADE); paint(o,low&(d>16),DARK); paint(o,up2&(d<34),LIGHT); paint(o,up2&(d<-6),SPARK); paint(o,up&(d>=34),MID)
    for y,x,n,c in((16,22,3,GOLD),(18,21,2,GOLD),(40,17,3,MID),(42,18,2,MID),(47,30,4,SHADE),(49,32,2,SHADE),(22,52,3,SHADE),(24,53,2,SHADE),(13,38,3,MID),(35,56,3,DARK),(50,40,2,DARK)):      # a few worn spots
        o[y,x:x+n,:3]=c
    well=disc(cy,cx,15.6); paint(o,disc(cy,cx,16.7),LINE); paint(o,well,SHADE); paint(o,well&~disc(cy+3,cx+3,15.2),DARK); paint(o,well&~disc(cy+1.6,cx+1.6,15.2),DEEP); paint(o,well&(d>12),MID); paint(o,well&~disc(cy-1.2,cx-1.2,15.4),GOLD)
    for k in range(8):
        a=k*np.pi/4+np.pi/8; by,bx=int(round(cy+12.2*np.sin(a))),int(round(cx+12.2*np.cos(a))); o[by:by+2,bx:bx+2,:3]=DEEP; o[by,bx,:3]=LIGHT
    paint(o,disc(cy,cx,9.6),LINE); hub=disc(cy,cx,8.8); paint(o,hub,GOLD); paint(o,hub&(d>3),MID); paint(o,hub&~disc(cy+1.2,cx+1.2,8.6),SPARK); paint(o,hub&~disc(cy-1.2,cx-1.2,8.6),SHADE)
    paint(o,disc(cy,cx,6.4),LINE); o[hole]=0; paint(o,hole&~move(hole,-2,2),DEEP)
    paint(o,ring(face|side|hole)&~hole,LINE)
    for y,row in enumerate(('..#...','..#...','.#o#..','.#oo#.','#owoo#','#owoo#','#oooo#','.#oo#.','..##..')):      # the drop of oil
        for x,c in enumerate(row):
            if c!='.': paint(o,(yy==44+y)&(xx==45+x),{'#':LINE,'o':(120,72,20),'w':(255,240,190)}[c])
    return o
def coin():
    cy,cx=31.,32.; o=np.zeros((66,66,4),int); f=disc(cy,cx,28.4); side=np.zeros_like(f)
    for k in range(1,5): side|=move(f,k,min(k,2))
    paint(o,side,DEEP); paint(o,side&(xx<cx-6),SHADE)
    for k in range(-24,30,4): paint(o,side&~f&(np.abs(xx-cx-k)<.6),LINE)      # milled edge
    d=(xx-cx)+(yy-cy); paint(o,f,GOLD); paint(o,f&~disc(cy+1.3,cx+1.3,28),SPARK); paint(o,f&~disc(cy-1.4,cx-1.4,28),SHADE)
    inn=disc(cy,cx,23.5); paint(o,disc(cy,cx,24.6),SHADE); paint(o,disc(cy,cx,24.6)&(d>6),LIGHT); paint(o,inn,GOLD); paint(o,inn&(d<-15),LIGHT); paint(o,inn&(d>17),MID); paint(o,inn&(np.abs(d+4)<1.6)&(yy>cy),LIGHT)
    for y,x,n,c in((14,18,3,GOLD),(16,17,2,GOLD),(46,22,4,MID),(48,24,2,MID),(20,46,3,MID),(22,48,2,MID),(44,44,4,SHADE),(46,43,3,SHADE),(33,11,2,MID),(12,34,2,GOLD)): o[y,x:x+n,:3]=c
    leaf=np.zeros_like(f)
    for a in range(4):      # four hearts, points in the middle
        t=a*np.pi/2-np.pi/2
        def heart(y,x,t=t):
            u=(x-cx)*np.cos(t)+(y-cy)*np.sin(t); v=-(x-cx)*np.sin(t)+(y-cy)*np.cos(t)
            return ((u-12.4)**2+(v-3.9)**2<=5.2**2)|((u-12.4)**2+(v+3.9)**2<=5.2**2)|((u>=1.6)&(u<=13)&(np.abs(v)<=(u-1.6)*.78)&(np.abs(v)<=9.1))
        leaf|=grid(heart)
    paint(o,leaf,MID); paint(o,leaf&(d>2),SHADE); paint(o,leaf&~move(leaf,2,2),SHADE); paint(o,rim(leaf,1,0)|rim(leaf,0,1),DEEP); paint(o,move(leaf,1,1)&~leaf&inn&~move(leaf,-1,-1),SPARK)
    for k in range(5,15):
        for y,x in((cy-k,cx),(cy+k,cx),(cy,cx-k),(cy,cx+k)): paint(o,(np.abs(yy-y)<.6)&(np.abs(xx-x)<.6),DEEP)
    paint(o,(f&(np.abs(d+38)<1.2)),SPARK); paint(o,ring(f|side),LINE); return o
def crop(o): ys,xs=np.where(o[...,3]>0); return o[ys.min():ys.max()+1,xs.min():xs.max()+1]
ALL={'c_gear':lambda:crop(gear()),'k_coin':lambda:crop(coin())}
