import sys,json,numpy as np; from PIL import Image
S,O=sys.argv[1:3]; m=Image.open(O+'/map.png').convert('RGB').crop((560,190,832,406)); T=Image.new('RGB',(272*3*2,216*2*2))
for n,(r,c) in enumerate(((1,0),(1,3),(2,2),(2,3),(3,2),(3,3))):
    i=Image.open(f'{O}/phase{r}.png').crop((c*272,0,c*272+272,216)); q=m.copy(); q.paste(i,(0,0),i); q=q.resize((544,432),0); T.paste(q,(n%3*544,n//3*432))
T.save(S+'/gd/z.png'); L=np.array((.3,.59,.11)); md=['# 수호자 변환 확인 목록','','칸 272×216, 발밑 기준 (124,200). 고치지 않고 적기만 했다.','']
for r in (1,2,3):
    a=np.array(Image.open(f'{O}/phase{r}.png'))
    for c in range(5):
        x=a[:,c*272:c*272+272]; on=x[...,3]>0; p=np.pad(on,1); e=on&~(p[:-2,1:-1]&p[2:,1:-1]&p[1:-1,:-2]&p[1:-1,2:]); lit=np.argwhere(e&(x[...,:3]@L>110)); low=int(np.nonzero(on.any(1))[0].max())+1-200
        h=np.argwhere(~on&p[:-2,1:-1]&p[2:,1:-1]&p[1:-1,:-2]&p[1:-1,2:]); t=[]
        if low: t.append(f'맨 아래 {low:+d}칸')
        if len(lit)>.12*e.sum(): t.append(f'외곽선이 밝은 곳 {len(lit)/e.sum():.0%}, 첫 자리 ({lit[0][1]},{lit[0][0]})')
        if len(h): t.append(f'한 칸 구멍 {len(h)}개: '+' '.join(f'({q[1]},{q[0]})' for q in h[:6]))
        md+=[f'- [ ] {r}단계 {c+1}번: '+(', '.join(t) or '이상 없음')]
open(O+'/CHECKLIST.md','w').write('\n'.join(md)+'\n'); print('\n'.join(md[4:]))
