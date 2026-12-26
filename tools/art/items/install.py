"""받은 카드·소품 시트 21장(assets/incoming/relic-dot, card-dot)을 앱 아이콘 124개로 만든다. 순서: make.py → fix.py → install.py
도트 크기는 모두 같다(66칸, 긴 쪽 64칸 안팎). 색은 받은 그림의 색만 쓴다. 필요: numpy, Pillow."""
import sys,os,re,glob; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from fix import *
have={re.sub('^(card|relic)_','',os.path.basename(f)[:-4]):f for f in glob.glob(R+'assets/ui/skin/card_*.png')+glob.glob(R+'assets/ui/skin/relic_*.png')}
n=0
for v in rows.values():
    for i,_ in v:
        a=np.asarray(Image.open(F+i+'.png').convert('RGBA')); assert max(a.shape[:2])<=66,(i,a.shape); Image.fromarray(pad(a).astype('uint8')).save(have[i],optimize=True); n+=1
# older icons still in use: same number of colours, lone dots calmed, so that they sit next to the new ones
for i in ('heal','heal_big','s_attack','s_haste','s_hp'):
    a=np.asarray(Image.open(have[i]).convert('RGBA')).astype(int); al=a[...,3]>127
    if len(np.unique(a[al],axis=0))<=28: continue
    pal,ix=index(quant(a[...,:3],al,24),al); p,al=unindex(pal,calm(pal,ix)); Image.fromarray(np.dstack([p,al*255]).astype('uint8')).save(have[i],optimize=True); n+=1
print(n,'icons')
