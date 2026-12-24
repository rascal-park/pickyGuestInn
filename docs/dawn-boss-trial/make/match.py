import sys,json,numpy as np; from PIL import Image,ImageDraw
S=sys.argv[1]; A=np.array(Image.open(S+'/gd/cut.png')).astype(int); F=[[243,243,240,241,243],[495,495,494,494,495],[747,741,745,748,746]]; C=134; fix={}
def cost(r0,x0,f0,r1,x1,f1):   # 허리 아래 다리와 옷자락을 겹쳐 본다
    p=A[f0-95:f0-2,x0-55:x0+45]; q=A[f1-95:f1-2,x1-55:x1+45]; o=(p[...,3]>0)!=(q[...,3]>0); return (np.where(o,200,np.abs(p[...,:3]-q[...,:3]).sum(-1))).mean()
S0={1:[402,674,928,1206],2:[402,672,924,1208]}
for r in range(3):
    base=(r,C,F[r][0])
    for c in range(5):
        if c==0: x,e,f=C,0,F[r][0]
        else:
            x0=[0,402,674,928,1206][c]; e,x,f=min((cost(*base,r,x,F[r][c]+dy),x,F[r][c]+dy) for x in range(x0-28,x0+29) for dy in range(-3,4) if F[r][c]+dy<=755)
        fix[f'{r}{c}']=[int(f),int(x)]; print(r+1,c+1,'x',x,'발',f,'차이',round(float(e)))
json.dump(fix,open(S+'/gd/fix_auto.json','w')); T=Image.new('RGB',(1344,3*70)); s=Image.open(S+'/gd/cut.png'); bg=Image.new('RGB',s.size,(150,110,120)); bg.paste(s,(0,0),s)
D=ImageDraw.Draw(T)
for r in range(3): T.paste(bg.crop((0,max(F[r])-60,1344,max(F[r])+9)),(0,r*70)); [D.line((fix[f'{r}{c}'][1],r*70,fix[f'{r}{c}'][1],r*70+69),fill=(0,255,0)) for c in range(5)]
T.save(S+'/gd/ft.png')
