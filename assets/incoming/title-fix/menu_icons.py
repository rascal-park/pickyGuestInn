"""타이틀 메뉴 아이콘 4개. 받은 키트 그림만 쓰고 새로 그리지 않는다: 책과 톱니를 두루마리, 가방과 같은 어두운 틀로 옮긴다."""
import os
import numpy as np
from PIL import Image
H=os.path.dirname(os.path.abspath(__file__))+'/'; K=H+'../../ui/kit/kit_'
load=lambda n: np.array(Image.open(K+n+'.png').convert('RGBA'))
blank=load('icon_mystery'); h,w=blank.shape[:2]
navy=load('icon_bag')[5,16]
blank[4:h-4,4:w-4]=navy; blank[h-4,6:w-6]=navy
def put(name,g,m):
    o=blank.copy(); y,x=(h-g.shape[0])//2,(w-g.shape[1])//2; o[y:y+g.shape[0],x:x+g.shape[1]][m]=g[m]; Image.fromarray(o).save(H+f'menu_{name}.png')
g=load('book')[7:20,6:21]; m=np.ones(g.shape[:2],bool); m[0]=g[0,:,2]>120; m[-1]=False; m[-1,6:9]=True; put('guestbook',g,m)
g=load('gear')[6:20,6:21]; put('settings',g,g[...,2]>105)
for name,src in (('bestiary','icon_scroll'),('wardrobe','icon_bag')): Image.fromarray(load(src)).save(H+f'menu_{name}.png')
# 이름까지 안에 넣는 버튼용: 빈 틀과, 틀을 뺀 그림
Image.fromarray(blank).save(H+'menu_frame.png')
for name in ('guestbook','bestiary','wardrobe','settings'):
    a=np.array(Image.open(H+f'menu_{name}.png')); g=a[4:h-4,4:w-4].copy()
    near=np.abs(g[...,:3].astype(int)-navy[:3].astype(int)).sum(2)<40; g[near]=0; Image.fromarray(g).save(H+f'menu_{name}_mark.png')
