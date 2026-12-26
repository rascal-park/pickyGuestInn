#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""디자인 허브(art_hub.html)의 메뉴, 첫 화면, 프롬프트 탭, 타이틀과 이펙트 탭을 만든다. 다시 돌리면 이 부분만 새로 바뀐다. 프롬프트 원본은 effect_, item_, ice_, skin_prompts.py. 새 시안은 새 HTML을 만들지 말고 여기에 더한다."""
import base64, io, json, os, re
from PIL import Image
R=os.path.abspath(os.path.join(os.path.dirname(__file__),'../..'))+'/'; HUB=R+'docs/design/art_hub.html'; T=R+'assets/incoming/title-fix/'
def uri(p,m='image/png'): return f'data:{m};base64,'+base64.b64encode(open(p if p[0]=='/' else R+p,'rb').read()).decode()
def jpg(p,w):
    i=Image.open(R+p).convert('RGB'); i=i.resize((w,round(i.height*w/i.width)),Image.NEAREST); b=io.BytesIO(); i.save(b,'JPEG',quality=88); return 'data:image/jpeg;base64,'+base64.b64encode(b.getvalue()).decode()
# ---- title page: its parts stay in assets/incoming/title-fix
page=open(T+'view.src.html').read()
for k,v in {'MOTION':open(T+'motion.js').read(),'BOLD':uri('assets/fonts/galmuri/Galmuri11-Bold.ttf','font/ttf'),'GOLD':uri('assets/ui/skin/ui_skin_gold.png'),'WOOD':uri('assets/ui/skin/ui_skin_wood.png'),'KIT':uri('assets/ui/kit/kit_btn.png'),'ROOM':uri(T+'title_7_room.png'),'CAST':uri(T+'title_7_cast.png'),'LOGO':uri('assets/title/stage/title_logo_inn.png'),'LAMP':uri('assets/ui/kit/kit_icon_lantern.png'),'SMALL':uri('assets/fonts/galmuri/Galmuri11.ttf','font/ttf'),'FRAME':uri(T+'menu_frame.png'),'M1':uri(T+'menu_guestbook_mark.png'),'M2':uri(T+'menu_bestiary_mark.png'),'M3':uri(T+'menu_wardrobe_mark.png'),'M4':uri(T+'menu_settings_mark.png'),'I1':uri(T+'menu_guestbook.png'),'I2':uri(T+'menu_bestiary.png'),'I3':uri(T+'menu_wardrobe.png'),'I4':uri(T+'menu_settings.png')}.items(): page=page.replace(f'%{k}%',v)
# ---- skill effects: old (assets/fx/baked) against new (assets/incoming/fx-ult/cut)
sheets=json.load(open(R+'assets/fx/baked/fxb_sheets.json')); old={}
for n in ('dragon_inhale','dragon_breath','dragon_burst'):
    s=sheets[n]; f=s.get('file',n); old[n]={'ms':s['ms'],'front':s.get('front',[]),'back':s.get('back',[]),'f':uri(f'assets/fx/baked/fxb_{f}.png'),'b':uri(f'assets/fx/baked/fxb_{f}_b.png') if s.get('back') else ''}
CUT='assets/incoming/fx-ult/cut/'
cut_a=lambda k: CUT+k+('_a.png' if os.path.exists(R+CUT+k+'_a.png') else '.png')
SKILL=[(k,w) for k,w in (('innkeeper_lantern','innkeeper'),('hunter','hunter'),('librarian','librarian'),('giant','giant'),('swordsman','swordsman'),('courier','courier'),('rabbit','rabbit'),('ferryman','ferryman'),('guide','guide'),('innkeeper_key','innkeeper'),('cook','cook'),('tailor','tailor'),('potter','potter'),('clockmaker','clockmaker'),('bard','bard'),('bathkeeper','bathkeeper')) if os.path.exists(R+cut_a(k))]
data={'snd':{t:['data:audio/wav;base64,'+base64.b64encode(open(f'{R}assets/audio/sfx_{k}_five_{t}.wav','rb').read()).decode() for k in ('cast','burst')] for t in ('ember','wall','step','warm')},
 'pk':{t:{'a':uri(f'assets/fx/ult/five_{t}.png'),'b':uri(f'assets/fx/ult/five_{t}_bits.png'),'r':json.load(open(R+'assets/fx/ult/five_bits.json'))[t]} for t in ('wall','step','warm')},'five':uri('assets/incoming/fx-five/cut/five_ember_cover_2.png'),
 'skill':{k:{'a':uri(cut_a(k)),'b':uri(f'{CUT}{k}_b.png') if os.path.exists(f'{R}{CUT}{k}_b.png') else '','who':[uri(f'assets/characters/{w}/cuts/{c}.png') for c in ('idle_0','idle_1','idle_2','idle_3','attack_0','attack_1','attack_2','attack_3')]} for k,w in SKILL},'hunter':[uri(f'assets/characters/hunter/cuts/{c}.png') for c in ('idle_0','idle_1','idle_2','idle_3','attack_0','attack_1','attack_2','attack_3')],
 'old':old,'na':uri('assets/incoming/fx-ult/cut/dragon_a_fix.png'),'nb':uri('assets/incoming/fx-ult/cut/dragon_b.png'),'bg':jpg('assets/backgrounds/battle_wolf.png',1000),
 'wa':uri('assets/incoming/fx-ult/cut/witch_a.png'),'wb':uri('assets/incoming/fx-ult/cut/witch_b.png'),'witch':[uri(f'assets/characters/witch/cuts/{c}.png') for c in ('idle_0','idle_1','idle_2','idle_3','attack_0','attack_1','attack_2','attack_3')],
 'dragon':[uri(f'assets/characters/dragon/cuts/{c}.png') for c in ('idle_0','idle_1','idle_2','idle_3','attack_0','attack_1','attack_2','attack_3')],'foes':[uri(f'assets/monsters/{m}/pixel/idle_0.png') for m in ('wolf','boar','bat')]}
skill=open(R+'docs/design/hub_skill.part.html').read().replace('%DATA%',json.dumps(data))
# ---- ordinary attacks: one mark per kind of weapon. (name, what it looks like, picture from make_hits.py, guests: key, cuts folder, attack cuts, shot, Korean name)
HITS=[('베기','한 번 크게 긋는 흰 칼자국','slash',[('swordsman','검사'),('tailor','재단사')]),
 ('내려치기','묵직하게 터지는 주황 섬광','blunt',[('innkeeper','루미에 앞열'),('giant','거인'),('cook','요리사'),('potter','도공'),('bathkeeper','목욕탕지기')]),
 ('쏘기','뚫고 튀는 노란 불꽃','shot',[('hunter','사냥꾼'),('courier','배달부'),('guide','안내인'),('rabbit','토끼')]),
 ('마법','둥근 빛이 고리로 퍼짐','magic',[('lantern','루미에 뒷열'),('witch','마녀'),('dragon','용'),('librarian','사서'),('clockmaker','시계공'),('bard','음유시인'),('ferryman','뱃사공')])]
def guest(k,n,far):
    g='innkeeper' if k=='lantern' else k; s=sheets[k+'_shot'] if far else None
    return {'n':n,'own':[uri(f'assets/fx/v2/fxv2_{g}_{i}.png') for i in range(4)],'W':[uri(f'assets/characters/{g}/cuts/{c}.png') for c in ('idle_0','attack_0','attack_1','attack_2')],'shot':{'u':uri('assets/fx/baked/fxb_'+s.get('file',k+'_shot')+'.png'),'front':s['front']} if far else None}
hits=open(R+'docs/design/hub_hits.part.html').read().replace('%DATA%',json.dumps({'groups':[{'n':n,'d':d,'use':[uri(f'assets/fx/hit/fxhit_{u}_{i}.png') for i in range(5)],'who':[guest(k,m,n in('쏘기','마법')) for k,m in w]} for n,d,u,w in HITS],'foes':[uri(f'assets/monsters/{m}/pixel/idle_0.png') for m in ('wolf','boar','bat')]}))
# ---- prompts: one tab each, the same card layout (prompt_ui.py)
import effect_prompts as ep, item_prompts, ice_prompts, skin_prompts, prompt_ui as ui, icon_board
FX,IT,IC,SK=ep.cards(R),item_prompts.items(R),ice_prompts.items(R),skin_prompts.items(R)
RULE='<li><b>플로우 설정</b> Nano Banana 3, 한 번에 1장, 2K</li>'
prompts=ui.section('prompts','스킬·시너지 이펙트',ep.INTRO,ep.GROUPS,FX)
prompts+=ui.section('items','카드와 소품',f'<ul>{RULE}<li><b>한 장에 6개</b>씩 뽑습니다. 자르고 맞추는 일은 Claude가 합니다.</li><li><b>R1 한 장을 먼저</b> 받아 지금 그림과 비교합니다. 확실히 낫지 않으면 전부 바꾸지 않고 서로 닮은 것만 바꿉니다.</li><li>카드는 소품이 승인된 뒤 C1부터 시작합니다.</li></ul>',
 [('relic','소품','42개를 7장에 나눴습니다.',''),('card','카드','에픽부터 순서대로입니다. 짝 카드 8장은 손님 그림을 쓰므로 만들지 않습니다.',''),('curse','저주 카드','맨 마지막에 만듭니다.','')],IT)
prompts+=ui.section('ice','빙결 4인',f'<ul>{RULE}<li><b>시기</b> 출시 뒤 첫 업데이트. 계산기로 재미와 균형을 먼저 확인한 다음 그림을 시작합니다.</li><li><b>순서</b> 설녀를 끝까지 만들어 보고 나머지 셋을 만듭니다. 한 명은 일러스트 → 대기 도트 → 전투 도트 순서입니다.</li></ul>',
 [('plan','한눈에 보기','체형은 대표님 지시대로 큰 가슴 2명, 보통 1명, 작은 가슴 1명입니다. 네 명 모두 성인입니다.',ice_prompts.TABLE)]+[(k,v[0],f'{v[1]} · {v[2]}','') for k,v in ice_prompts.WHO.items()]+[('fx','이펙트와 표시','스킬 6장, 5인 시너지 1장, 투사체, 얼음 표시','') ,('icon','카드·소품 아이콘','새 아이템 10개와 시너지 표시','')],IC)
prompts+=ui.section('skins','겨울 스킨',f'<ul>{RULE}<li><b>시기</b> 출시 직전. 스킨 한 벌은 일러스트 1장과 인게임 도트 2장이 한 세트입니다.</li><li><b>순서</b> 일러스트를 먼저 승인하고, 그 옷을 대기 도트에 입힌 뒤, 대기 도트로 전투 18컷을 만듭니다.</li><li><b>얼굴</b> 지금 일러스트를 첨부해 얼굴, 머리, 표정을 그대로 살립니다.</li><li><b>스킬 이펙트와 소리</b>는 지금 것을 함께 쓰므로 새로 만들지 않습니다.</li></ul>',[(*g,'') for g in skin_prompts.GROUPS],SK)
prompts+=ui.JS
# ---- first page: what is done and what to draw next
def left(I): return [x for x in I if x['state'][0]!='got']
def box(tab,n,I,when):
    d=len(I)-len(left(I)); nx=next((x for x in I if x['state'][0]=='todo'),None)
    return f'<button class="hbox" data-go="{tab}"><b>{n}</b><span class="when">{when}</span><span class="num">{d} / {len(I)}장</span><span class="bar"><i style="width:{100*d/len(I):.0f}%"></i></span><span class="next">{"다음: "+ui.esc(nx["ko"]) if nx else "모두 받음"}</span></button>'
home='<section id="tab-home" class="section ptab"><style>.hgrid{display:grid;grid-template-columns:repeat(auto-fit,minmax(300px,1fr));gap:12px}.ptab .hbox{display:flex;flex-direction:column;text-align:left;background:var(--panel);border:1px solid #47375c;border-radius:12px;padding:16px 18px;color:var(--text);width:100%}.ptab .hbox:hover{border-color:var(--gold)}.hbox b{display:block;font-size:18px;color:var(--gold)}.hbox span{display:block}.hbox .when{color:#cfc3e0;font-size:14px}.hbox .num{font-size:22px;font-weight:700;margin-top:8px}.hbox .next{font-size:14px;margin-top:6px}</style><h2 style="margin-top:4px">뽑을 그림</h2><p>위에서부터 차례대로 진행합니다. 누르면 프롬프트로 갑니다.</p><div class="hgrid">'
home+=box('prompts','1. 스킬·시너지 이펙트',FX,'지금')+box('items','2. 카드와 소품',IT,'이펙트가 끝난 뒤')+box('skins','3. 겨울 스킨',SK,'출시 직전')+box('ice','4. 빙결 4인',IC,'출시 뒤 첫 업데이트')
home+='</div><h2>보는 곳</h2><p>누르면 열립니다.</p><div class="hgrid">'+''.join(f'<button class="hbox" data-go="{k}"><b>{n}</b><span class="when">{d}</span></button>' for k,n,d in (('characters','손님 도트','17명의 대기와 전투 모션'),('illust','2D 일러스트','17명의 확정 일러스트'),('skill','스킬 이펙트','받은 이펙트를 전투처럼 움직여 봄'),('hits','평타 타격','무기군 4종, 예전과 비교'),('title','타이틀','시작 화면 시안'),('maps','맵','전투와 여관 배경')))+'</div></section>\n'
ILL={w:ui.jpg(R,f'assets/incoming/illust-v2/{w}_flagship.jpg',1024) for w in skin_prompts.S}
ICE4={k:v for k,v in ice_prompts.WHO.items() if os.path.exists(f'{R}assets/incoming/ice/{k}_illust.png')}; ILL|={k:ui.jpg(R,f'assets/incoming/ice/{k}_illust.png',1024) for k in ICE4}
ill='<script>const HUB_ILL='+json.dumps(ILL)+';const HUB_ILLUST='+json.dumps([{'title':v[0],'badge':'확정','cls':'done','src':'@'+k,'note':f'assets/incoming/illust-v2/{k}_flagship.jpg'} for k,v in skin_prompts.S.items()]+[{'title':v[0],'badge':'빙결 · 다음 업데이트','cls':'done','src':'@'+k,'note':f'assets/incoming/ice/{k}_illust.png'} for k,v in ICE4.items()],ensure_ascii=False)+".map(x=>({...x,src:HUB_ILL[x.src.slice(1)]}));</script><img id=\"sizeRef\" hidden alt=\"\" src=\""+uri('assets/incoming/fx-ult/witch_a.png')+'"><img id="emberRef" hidden alt="" src="'+uri('assets/incoming/fx-five/five_ember_cover_2.png')+'">\n'
h=open(HUB).read()
for a,b in (('<!--HUB-TABS-->','<!--/HUB-TABS-->'),('<!--HUB-SECTIONS-->','<!--/HUB-SECTIONS-->')): h=re.sub(re.escape(a)+'.*?'+re.escape(b)+r'\n?',lambda m:'',h,flags=re.S)
# ---- menu: groups above, the group's tabs below. A tab somebody else adds to the page goes to "그 밖"
NAV=[('시작',[('home','한눈에 보기')]),('그림 뽑기',[('prompts','스킬·시너지'),('items','카드·소품'),('skins','겨울 스킨'),('ice','빙결 4인')]),('받은 그림',[('characters','손님 도트'),('illust','2D 일러스트'),('icons','카드·소품'),('maps','맵'),('ui','UI 부품')]),('비교와 시안',[('skill','스킬 이펙트'),('hits','평타 타격'),('fx','예전 평타'),('readability','가독성 UI'),('title','타이틀')])]
i,j=h.index('<nav class="tabs">'),h.index('</nav>'); known={k for _,v in NAV for k,_ in v}
other=[(k,n) for k,n in re.findall(r'data-tab="([\w-]+)"[^>]*>([^<]*)<',h[i:j]) if k not in known and k!='five']      # five: an old tab of ours without a page
if other: NAV.append(('그 밖',other))
tabs='<nav class="tabs"><div class="groups">'+''.join(f'<button class="grp" data-grp="{k}">{g}</button>' for k,(g,_) in enumerate(NAV))+'</div>'+''.join(f'<div class="subs" data-subs="{k}" hidden>'+''.join(f'<button class="tab" data-tab="{t}">{n}</button>' for t,n in v)+'</div>' for k,(_,v) in enumerate(NAV))
h=h[:i]+tabs+h[j:]
sec='<!--HUB-SECTIONS-->\n<section id="tab-title" class="section"><iframe id="titleFrame" title="타이틀 시안" style="width:100%;height:2200px;border:0;border-radius:8px;background:#17111f"></iframe></section>\n<script type="text/plain" id="titlePage">'+page.replace('</script','<\\/script')+'</script>\n'+skill+hits+icon_board.section(R)+home+ill+prompts+'''
<script>(()=>{const f=document.getElementById('titleFrame'),open=()=>{if(!f.srcdoc){f.onload=()=>{const fit=()=>{const d=f.contentDocument;if(d&&d.body&&d.body.offsetHeight)f.style.height=d.body.offsetHeight+30+'px';};fit();setInterval(fit,1500);};f.srcdoc=document.getElementById('titlePage').textContent.replaceAll('<\\\\/script','</scr'+'ipt');}};
document.addEventListener('click',e=>{const b=e.target.closest&&e.target.closest('.tab');if(b&&b.dataset.tab==='title')setTimeout(open,0);});
document.addEventListener('click',e=>{const t=e.target.closest&&e.target.closest('.tab,.grp,[data-go]');if(!t)return;const tab=k=>document.querySelector('.tab[data-tab="'+k+'"]');
if(t.dataset.go){tab(t.dataset.go).click();scrollTo(0,0);return;}if(t.dataset.grp){document.querySelector('[data-subs="'+t.dataset.grp+'"] .tab').click();return;}
const s=t.parentNode;document.querySelectorAll('.subs').forEach(x=>x.hidden=x!==s||x.children.length<2);document.querySelectorAll('.grp').forEach(g=>g.classList.toggle('on',g.dataset.grp===s.dataset.subs));history.replaceState(null,'','#'+t.dataset.tab);});
addEventListener('load',()=>{const t=location.hash.slice(1)||'home',b=t&&document.querySelector('.tab[data-tab="'+t+'"]');if(b)b.click();});})();</script>
<!--/HUB-SECTIONS-->
'''
i=h.index('</main>'); h=h[:i]+sec+h[i:]
h=re.sub(r'<!--HUB-CSS-->.*?<!--/HUB-CSS-->\n?','',h,flags=re.S).replace('</head>','<!--HUB-CSS-->'+open(R+'docs/design/hub.part.css.html').read()+ui.CSS+'<!--/HUB-CSS-->\n</head>',1)
open(HUB,'w').write(h); print('hub',round(len(h.encode())/1e6,1),'MB')
