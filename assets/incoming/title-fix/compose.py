# Puts the title together again from Antigravity's own cutouts. Nearest neighbour only, same scale as title_peaceful_7_still.png.
from PIL import Image, ImageDraw
import numpy as np, math, sys
R='/Users/rascal/Documents/Study/workspace/pickyGuestInn/'; P='/Users/rascal/.gemini/antigravity/brain/097f6261-dcd2-4c9b-a56c-94289129ba28/scratch/'
inn=np.array(Image.open(R+'art-src/title-preview/v5/inn.png').convert('RGB')).astype(int); still=np.array(Image.open(R+'assets/incoming/title/title_peaceful_7_still.png').convert('RGB')).astype(int)
out=inn.copy(); H,W=out.shape[:2]; yy,xx=np.mgrid[0:H,0:W]
def keep(x0,y0,x1,y1): out[y0:y1,x0:x1]=still[y0:y1,x0:x1]
keep(300,130,446,430);       # stars and librarian stay as they are
FIRE=(811,470)
# two layers for the moving title: the room (with the shadows) and the guests, so that the wall behind a guest does not breathe with him
back=out.copy(); cast=np.zeros((H,W,4),int)
lib=np.zeros((H,W),bool); lib[100:256,956:1056]=np.abs(still-inn).sum(2)[100:256,956:1056]>0
out[lib]=still[lib]; cast[lib]=np.dstack([still,np.full((H,W),255)])[lib]
def pose(n,h,flip=False,fix=None):
    new=n in ('dragon','hunter','crossbow')      # drawn again on 2026-12-26, cut out of the pink sheet source_dragon_hunter.png
    a=Image.open(R+f'assets/incoming/title-fix/src_{n}.png' if new else P+f'pose_{n}.png').convert('RGBA')
    if fix: a=fix(a)
    w=round(a.width*h/a.height); ix=np.minimum(a.width-1,(np.arange(w)*a.width/w).astype(int)); iy=np.minimum(a.height-1,(np.arange(h)*a.height/h).astype(int))
    b=np.array(a)[iy][:,ix].astype(int); b[...,3]=np.where(b[...,3]>=128,255,0)
    r,g,bl,al=[b[...,i] for i in range(4)]; near=np.zeros(al.shape,bool)      # green left over from cutting out, only on the outline
    for dy in (-2,-1,0,1,2):
        for dx in (-2,-1,0,1,2): near|=np.pad(al,2)[2+dy:2+dy+h,2+dx:2+dx+w]==0
    m=(al>0)&near&((np.minimum(r,bl)>g+22) if new else (g>r+6)&(g>bl+10)&(r+g+bl<230)); b[m]=[44,20,24,255] if new else [36,24,22,255]; print(n,'fringe',m.sum())
    return b[:,::-1] if flip else b
def shadow(cx,foot,rx,ry,push=0):      # hard steps on a 2 px grid: near-black under the feet, longer on the side away from the fire
    gx,gy=xx//2*2,yy//2*2
    for k,m in ((1.0,.80),(.74,.76),(.46,.72)):
        d=((gx-(cx+push*k))/(rx*k))**2+((gy-foot)/(ry*k))**2
        out[d<1]=(out[d<1]*np.array([m,m*.98,m*1.02])).astype(int)
def light(b,cx,cy,amt):      # the fire warms the side that faces it, in three flat steps
    h,w=b.shape[:2]; side=1 if FIRE[0]>cx else -1; a=b[...,3]>0; k=np.arange(w)/w; k=k if side>0 else 1-k
    s=np.select([k>.78,k>.56,k>.34],[1,.6,.3],0)*amt
    c=b[...,:3]*(1+s[None,:,None]*np.array([.16,.05,-.12])); c=np.where(k[None,:,None]<.2,c*np.array([.92,.93,.99]),c)
    edge=np.zeros_like(a); sh=np.roll(a,-side*2,1); sh[:, -2:] = sh[:, -2:]&(side<0); sh[:, :2]=sh[:, :2]&(side>0); edge=a&~sh&(b[...,:3].sum(2)>150)
    c[edge]=c[edge]+np.array([34,16,0])*amt
    b=b.copy(); b[...,:3]=np.clip(c,0,255); return b
def put(b,x,y,ok=None):
    h,w=b.shape[:2]; m=b[...,3]>0
    if ok is not None: m&=ok(xx[y:y+h,x:x+w],yy[y:y+h,x:x+w])
    out[y:y+h,x:x+w][m]=b[...,:3][m]; cast[y:y+h,x:x+w][m]=b[m]; return m
where={}
# innkeeper: 12 px higher, so the lantern in her hand stands whole on the counter
b=light(pose('innkeeper',184),990,410,.5); ox,oy=INN=(947,320); s=184/615
put(b,ox,oy,lambda x,y: y<=434+(x-880)*.0931+8)
foot=oy+round(440*s)      # the pointed knob under it goes
lamp=Image.new('L',(b.shape[1],b.shape[0]),0); ImageDraw.Draw(lamp).polygon([(x*s,(300+y)*s) for x,y in [(26,48),(0,72),(0,78),(7,82),(7,126),(3,130),(6,135),(20,141),(64,141),(68,135),(76,131),(73,126),(72,82),(79,77),(76,70),(54,48)]],fill=255); lm=np.array(lamp)>0
gx=xx//2*2; d=((gx-(ox+13))/17)**2+((yy-foot+1)/4)**2; cnt=(d<1)&(yy>444)&(yy<foot+4); out[cnt]=(out[cnt]*.62).astype(int)
put(b,ox,oy,lambda x,y: lm[y-oy,x-ox]&(y<=foot))
for r,g in ((30,1.05),(20,1.06)):      # its light on the counter
    m=(((gx-(ox+13))/r)**2+((yy//2*2-foot-2)/(r*.28))**2<1)&(yy>foot); m&=yy<=446+(xx-880)*.0931+8; out[m]=np.clip(out[m]*np.array([g*1.06,g*1.02,g*.95]),0,255).astype(int)
where['innkeeper']=(ox,oy,b.shape[1],462-oy)
def sit(n,cx,foot,h,flip=False,rx=46,push=0,amt=1,fix=None):
    b=light(pose(n,h,flip,fix),cx,foot-90,amt); shadow(cx,foot-3,rx,11,push); x,y=cx-b.shape[1]//2,foot-h; put(b,x,y); where[n]=(x,y,b.shape[1],h)
def boot(a):      # a stray skin-coloured fleck on her boot
    q=np.array(a); r=q[562:568,176:188]; m=(r[...,0]>190)&(r[...,1]>130); 
    r=q[552:570,174:192]; m=(r[...,0]>150)&(r[...,1]>95)&(r[...,2]>70); r[m]=[96,44,34,255]; return Image.fromarray(q)
sit('cook',888,604,182,rx=40,push=10,amt=.8,fix=boot)
sit('dragon',700,586,188,rx=52,push=-10)
sit('bard',536,588,184,rx=50,push=-8,amt=.6)
sit('bathkeeper',1040,603,184,rx=48,push=8,amt=.5)
# hunter on the bench that already stands at the left table: bench to be seen on both sides of her, feet on the rug in front of it
HX,HF=172,694
b=light(pose('hunter',186),HX+54,HF-90,.35)
for w,q in ((30,.86),(24,.8)):      # she darkens the seat under her
    seat=((xx//2*2-(HX+44))/w)**2+((yy//2*2-648)/11)**2<1; out[seat]=(out[seat]*q).astype(int)
shadow(HX+80,HF-3,36,7,-6)
put(b,HX,HF-186); where['hunter']=(HX,HF-186,b.shape[1],186)
c=pose('crossbow',round(452*186/826)); p=(c[...,3]>0)&(c[...,0]>c[...,1]+24)&(c[...,2]>c[...,1]-14)&(c[...,0]>110); c[p,1]=c[p,0]*.76; c[p,2]=c[p,0]*.5      # pink that shone through the string
CX,CF=121,685
shadow(CX+38,CF-2,18,4,-3); put(c,CX,CF-c.shape[0]); where['crossbow']=(CX,CF-c.shape[0],c.shape[1],c.shape[0])
Image.fromarray(cast.astype('uint8')).save('title_7_cast.png')
room=np.where(cast[...,3:]>0,inn,out)      # under a guest: the empty inn; every shadow around him stays
Image.fromarray(room.astype('uint8')).save('title_7_room.png')
Image.fromarray(out.astype('uint8')).save(sys.argv[1]); print(where)
