from pathlib import Path
from math import dist, atan2, cos, sin
import json
from PIL import Image
from reportlab.pdfgen.canvas import Canvas
from reportlab.lib import colors
from reportlab.lib.utils import ImageReader
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont

root=Path(__file__).resolve().parents[2]
here=root
art=here/'assets/concepts'
guest_art=json.loads((here/'assets/production/guest-art.json').read_text(encoding='utf-8'))
guest_sheets={guest['id']: here/guest['sheet']['path'] for guest in guest_art['existingGuests']}
guest_frames=json.loads((here/'ios/PickyGuestsInn/Frames.json').read_text(encoding='utf-8'))
battle_art=json.loads((here/'assets/production/battle/battle-art.json').read_text(encoding='utf-8'))
monster_stills={monster['id']: here/monster['frames'][0]['path'] for monster in battle_art['monsters']}
board=json.loads((here/'game/inn-board-v1.js').read_text().split(' = ',1)[1].strip().rstrip(';'))
pdfmetrics.registerFont(TTFont('K','/System/Library/Fonts/Supplemental/AppleGothic.ttf'))
output = root / 'output' / 'pdf' / 'picky-guests-inn-showcase-v1.pdf'
output.parent.mkdir(parents=True, exist_ok=True)
c=Canvas(str(output),pagesize=(960,540),pageCompression=1)
c.setTitle('까다로운 손님들의 여관 | Showcase')
c.setAuthor('Picky Guests Inn')
W,H=960,540
bg='#161827'; panel='#222737'; cream='#fff0d6'; gold='#f7bf75'; mint='#a6e1c9'; gray='#c4c6d5'; plum='#d7bbe9'; ink='#141923'
floor=root/'assets/production/environment/inn-floor-clean-v1.png'
palette={'dragon':gold,'herbalist':mint,'bard':plum,'crossbow':'#f7ddae','frost':'#99daf4','giant':'#d0dbed','hearth':'#ffa277'}
names={'dragon':'용','herbalist':'약초사','bard':'악사','crossbow':'쇠뇌','frost':'서리','giant':'거인','hearth':'화로'}

def col(v): return colors.HexColor(v)
def text(x,y,s,n=20,fill=cream,bold=False,center=False):
    c.saveState()
    c.setFillColor(col(fill))
    if center: x-=pdfmetrics.stringWidth(s,'K',n)/2
    t=c.beginText(x,H-y)
    t.setFont('K',n)
    if bold:
        c.setStrokeColor(col(fill)); c.setLineWidth(n*.014); t.setTextRenderMode(2)
    t.textOut(s); c.drawText(t); c.restoreState()
def lines(x,y,ss,n=20,leading=29,fill=gray):
    for i,s in enumerate(ss): text(x,y+i*leading,s,n,fill)
def rect(x,y,w,h,fill,stroke=None,r=0):
    if fill: c.setFillColor(col(fill))
    if stroke: c.setStrokeColor(col(stroke)); c.setLineWidth(1)
    c.roundRect(x,H-y-h,w,h,r,fill=bool(fill),stroke=bool(stroke))
def rule(x,y,x2,y2,color=gold,width=1):
    c.setStrokeColor(col(color)); c.setLineWidth(width); c.line(x,H-y,x2,H-y2)
def photo(path,x,y,w,h,mode='fit',trim=False,crop=None):
    im=Image.open(path).convert('RGBA')
    if crop:
        left,top,width,height=crop
        im=im.crop((left,top,left+width,top+height))
    if trim:
        b=im.getchannel('A').point(lambda a:255 if a>=128 else 0).getbbox()
        if b: im=im.crop(b)
    scale=(max if mode=='cover' else min)(w/im.width,h/im.height)
    iw,ih=im.width*scale,im.height*scale
    c.saveState()
    p=c.beginPath(); p.rect(x,H-y-h,w,h); c.clipPath(p,stroke=0)
    c.drawImage(ImageReader(im),x+(w-iw)/2,H-y-h+(h-ih)/2,iw,ih,mask='auto')
    c.restoreState()
def page(k,title,sub=None):
    rect(0,0,W,H,bg); text(48,43,k,13,gold,True); text(48,99,title,39,cream,True)
    if sub: text(49,132,sub,17,gray)
def foot(i):
    rule(48,496,912,496,'#414254')
    text(48,520,'PICKY GUESTS INN   /   SHOWCASE CONCEPT',10,gray)
    text(880,520,f'{i:02d} / 10',10,gray)
    c.showPage()
def ring(x,y,r,stroke,fill=None,alpha=1):
    c.saveState(); c.setStrokeColor(col(stroke)); c.setFillColor(col(fill or stroke)); c.setLineWidth(1.4)
    c.setFillAlpha(alpha); c.circle(x,H-y,r,stroke=1,fill=bool(fill)); c.restoreState()

slots={f'{chr(65+i)}{j+1}':tuple(board['origin'][k]+i*board['columnStep'][k]+j*board['rowStep'][k] for k in (0,1)) for j in range(3) for i in range(4)}
path=board['path']

def mapview(x,y,w,kind=None,detail=False):
    h=w*756/1344; s=w/1344
    point=lambda v:(x+s*v[0],y+s*v[1])
    photo(floor,x,y,w,h,'cover')
    c.saveState(); c.setFillColor(col('#0e1421')); c.setFillAlpha(.45)
    c.rect(x,H-y-h,w,h,stroke=0,fill=1); c.restoreState()
    chosen=board['presets'].get(kind,{})
    for cell,unit in chosen.items():
        if unit=='frost':
            fx,fy=point(slots[cell]); ring(fx,fy,board['frostRadius']*s,'#a6eaff','#85ddff',.21)
    coords=list(map(point,path))
    for a,b in zip(coords,coords[1:]):
        rule(*a,*b,'#172c32',board['laneWidth']*s)
        rule(*a,*b,'#88d7bf',2.4)
    for a,b in zip(coords,coords[1:]):
        if dist(a,b)<20: continue
        t=atan2(b[1]-a[1],b[0]-a[0]); px=(a[0]+b[0])/2; py=(a[1]+b[1])/2
        for d in (-.68,.68):
            rule(px,py,px-7*cos(t+d),py-7*sin(t+d),mint,2)
    for idx,(px,py) in enumerate(coords):
        if idx in (0,len(coords)-1): ring(px,py,5,mint,mint)
    for cell,p in slots.items():
        px,py=point(p); unit=chosen.get(cell); r=board['slotRadius']*s
        ring(px,py,r,palette.get(unit,gold),'#28323d',.92)
        text(px,py+3,names.get(unit,cell),10 if detail else 8,palette.get(unit,cream),True,True)
    if detail:
        a,b=coords[0]; z,q=coords[-1]
        rect(a-24,b+13,50,20,ink,r=5); text(a+1,b+27,'입구',11,mint,True,True)
        rect(z-27,q-34,58,20,ink,r=5); text(z+2,q-20,'방어선',11,mint,True,True)

def sprite(name,x,y,w,h):
    if name in guest_sheets:
        photo(guest_sheets[name],x,y,w,h,trim=True,crop=guest_frames[name][0]['crop'])
    else:
        photo(monster_stills.get(name,art/(name+'.png')),x,y,w,h,trim=True)

# 1
photo(art/'cover.png',0,0,W,H,'cover')
rect(0,0,432,540,'#101224')
text(53,86,'PICKY GUESTS INN',16,gold,True)
rule(55,111,123,111,gold,2)
text(50,198,'까다로운 손님들의',43,cream,True)
text(49,274,'여관',72,cream,True)
lines(53,342,['손님을 맞이하고, 자리를 고민하고,','작은 불빛으로 여관을 지키는 밤.'],22,32,cream)
text(54,494,'가로형 모바일 로그라이크   /   디자인 쇼케이스',12,gold)
c.showPage()

# 2
page('01   플레이 경험','손님을 돌보는 일이 밤의 전략이 된다','가로형 모바일   ·   여관 운영과 배치로 풀어가는 로그라이크')
photo(floor,477,158,435,282,'cover')
for y,n,t,ss in [(188,'낮','손님 맞이',['누구를 초대하고 어느 자리를 내줄지 고른다.']),(278,'밤','여관 방어',['낮에 만든 조합이 자동 전투에서 작동한다.']),(368,'아침','소원과 배웅',['방어 결과를 보고 재배치하거나 귀향을 선택한다.'])]:
    text(54,y,n,13,gold,True); text(103,y+2,t,23,cream,True); lines(103,y+32,ss,15,23)
text(478,465,'여관 배경 시안',11,gray)
foot(2)

# 3
page('02   여관 설계','여관 한 채가 게임판이 된다','12개의 자리와 하나의 통로를 가로 화면 안에 담는다.')
mapview(48,147,590,detail=True)
text(672,193,'네 방향의 이웃',22,cream,True)
lines(672,222,['손님과 가구는 한 칸씩 차지한다.','이웃의 효과와 사고는 배치 전에','연결선으로 보여준다.'],16,23)
text(672,324,'하나의 방어선',22,cream,True)
lines(672,353,['입구에서 오른쪽 바깥 통로를 돌아','카운터 앞에 도착한다. 살아남은 적은','공격을 예고하고 한 번 타격한다.'],16,23)
text(49,478,'배경 합성 도식   ·   금색 원은 배치 칸, 민트색 선은 이동 중심',12,gray)
foot(3)

# 4
page('03   배치의 차이','화분 한 칸이 적을 늦춘다','손님, 공격 가구, 적의 이동 경로는 그대로 두고 서리 화분만 옮긴다.')
for x,kind,head,caption in [(48,'inland','A1   안쪽 자리','감속 범위가 통로에 닿지 않는다.'),(488,'roadside','D3   통로 쪽 자리','감속 구간이 생겨 공격 시간을 벌 수 있다.')]:
    text(x,171,head,21,gold,True)
    mapview(x,185,424,kind)
    text(x,459,caption,16,cream)
text(48,482,'범위와 통로의 교차를 비교한 설계도. 실제 피해량과 승률은 체험판에서 확인한다.',11,gray)
foot(4)

# 5
page('04   손님과 가구','좋은 이웃이 강한 방어를 만든다','강한 조합과 사고를 같은 인접 규칙으로 이해할 수 있다.')
cases=[('01','악사 + 쇠뇌','연주가 옆자리 쇠뇌를 가속한다.','악사가 용 옆으로 오면 소음으로 용의 화염이 멈춘다.',mint),
('02','거인 + 서리 화분','거인은 전체 적을, 화분은 통로의 일부를 늦춘다.','화로가 거인 옆에 놓이면 열기 때문에 거인의 감속이 멈춘다.',gold),
('03','약초사 + 소원','밤을 지킨 뒤 약초사가 여관의 내구도를 수리한다.','소원을 이룬 손님은 계속 머무르거나 귀향할 수 있다.',plum)]
for i,(n,title,a,b,accent) in enumerate(cases):
    y=161+i*103
    rule(49,y,911,y,'#44485b')
    text(51,y+44,n,25,accent)
    text(107,y+43,title,24,cream,True)
    text(391,y+34,a,17,cream)
    text(391,y+63,b,15,gray)
foot(5)

# 6
page('05   아트 디렉션','따뜻한 여관, 또렷한 실루엣','호박빛 목재와 크림색 천을 바탕으로 역할마다 형태와 색을 구분한다.')
photo(floor,48,155,470,286,'cover')
sprite('rabbit',553,161,136,186); sprite('frost',738,198,146,146)
text(621,382,'토끼 약초사',21,cream,True,True); text(811,382,'서리 화분',21,cream,True,True)
text(621,410,'긴 귀 · 약초 가방',14,gray,False,True)
text(811,410,'낮은 토분 · 얼음꽃',14,gray,False,True)
text(49,469,'16비트풍 정지 시안   ·   높은 3/4 시점, 따뜻한 갈색 윤곽선, 좌상단 조명',13,gray)
foot(6)

# 7
page('06   몬스터','모양을 보면 위협이 읽힌다','첫 체험은 느린 적과 빠른 적의 대비로 시작한다.')
for i,(img,n,role,l1,l2) in enumerate([
 ('slime','이끼 슬라임','느린 압박','넓은 몸을 뒤로 압축한 뒤','앞으로 튀며 한 번 타격한다.'),
 ('imp','버섯 도깨비','빠른 돌파','짧은 발로 빠르게 전진하고','팔을 든 뒤 한 번 타격한다.'),
 ('moth','달빛 나방','확장 후보','넓은 날개로 지상 적과 구분한다.','첫 시안에서는 같은 통로를 사용한다.')]):
    x=49+i*294
    rect(x,152,274,312,panel,r=10)
    sprite(img,x+64,167,146,149)
    text(x+137,348,n,23,cream,True,True)
    text(x+137,374,role,14,gold,True,True)
    text(x+137,410,l1,14,gray,False,True)
    text(x+137,434,l2,14,gray,False,True)
foot(7)

# 8
page('07   반복 플레이','다음 여정에서는 다른 이웃을 만난다','초대 후보와 적의 조합이 바뀔 때, 익숙한 여관에서 새로운 배치를 찾는다.')
for i,(stage,head,a,b) in enumerate([
('여정의 시작','누구를 맞이할까',['이번 여정의 초대 후보를 본다.','손님의 조건과 방어 역할을 비교한다.'],gold),
('여정의 중간','같이 지낼 자리는 어디일까',['웨이브의 적을 보고 가구를 옮긴다.','아침 기록에서 누출과 사고의 원인을 읽는다.'],mint),
('여정의 끝','누구를 보내줄까',['소원을 이룬 손님을 잔류시키거나 배웅한다.','귀향 기념품을 도감에 남기는 방향을 검토한다.'],plum)]):
    y=162+i*101
    rule(49,y,911,y,'#42475b')
    text(55,y+30,stage,13,b,True); text(55,y+66,head,23,cream,True)
    lines(453,y+34,a,16,26)
foot(8)

# 9
page('08   체험판 범위','세 번의 밤으로 배치 전략을 검증한다','가로형 모바일에서 여관 한 채, 같은 동선, 서로 다른 배치 선택을 체험한다.')
for i,(lab,head,ss) in enumerate([
('첫째 밤','배치와 경로',['손님과 가구를 놓고','적이 어디로 향하는지 읽는다.']),
('둘째 밤','이웃과 사고',['악사의 가속과 소음을 보고','자리 하나를 바꿔 다시 방어한다.']),
('셋째 밤','소원과 배웅',['소원을 이룬 손님의 귀향을 고르고','달라진 배치로 마지막 밤을 맞는다.'])]):
    x=49+i*294; rect(x,177,274,222,panel,r=8)
    text(x+18,215,lab,14,gold,True)
    text(x+18,266,head,25,cream,True)
    lines(x+18,318,ss,15,24)
text(51,448,'관찰 질문',15,mint,True)
text(160,448,'설명 없이 배치하는가? 실패한 이유를 읽고 다음에 바꿀 자리를 고르는가?',17,cream)
foot(9)

# 10
page('09   다음 제작 목표','한 자리의 차이를 손끝으로 느끼게','파트너와 함께 검증할 다음 마일스톤은 세 밤을 완주할 수 있는 가로형 체험판이다.')
milestones=[('게임 기획','소원·사고·방어 규칙과 첫 여정의 선택을 정의한다.'),
('레벨 디자인 · 개발','12칸, 몬스터 경로, 탭 조작과 전투 결과를 한 장면에 연결한다.'),
('아트 · UI · 플레이 테스트','화면 크기별 실루엣과 경고를 검수하고 유저의 재배치를 관찰한다.')]
for i,(a,b) in enumerate(milestones):
    y=165+i*81
    rule(49,y,911,y,'#42475b')
    text(53,y+37,a,20,gold,True)
    text(376,y+37,b,16,cream)
rect(49,420,862,54,panel,r=6)
text(65,443,'현재 단계',13,mint,True)
text(153,443,'게임 콘셉트, 배치 도식, 정지 아트 시안',15,cream)
text(153,463,'전투 구현과 플레이 검증은 체험판 마일스톤에 포함한다.',12,gray)
foot(10)
c.save()
