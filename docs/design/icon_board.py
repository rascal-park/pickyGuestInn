"""받은 카드·소품 그림 124개를 예전 그림과 나란히 보여 주는 탭. 다듬은 것은 이유를 적는다."""
import base64, os, subprocess
import item_prompts
OLD = '6075392'      # the last commit with the former icons
NOTE = {'c_gear':'새로 찍음','k_coin':'새로 찍음','k_shard':'조각으로 다시 만듦','e_step':'테두리 색 통일','sc_needle':'바늘 모양','k_front':'✦ 지움','sc_chorus':'✦ 지움','cc_firewood':'✦ 지움','c_candle':'✦ 지움',
 'gc_bathkeeper':'김 색','r_morn':'김 색·얼룩','gc_cook':'김 색·밝기','k_hourglass':'유리 색','c_soup':'얼룩','k_ledger':'얼룩'} | {i:'밝기' for i in ('cc_crowd','e_chair','x_gamble','k_stove','e_gatekey','cc_peek','k_cane')}
b64 = lambda b: 'data:image/png;base64,' + base64.b64encode(b).decode()
def section(root):
    out = ''; n = 0
    for s, v in item_prompts.rows(root).items():
        for i, name, _ in v:
            f = next(f'assets/ui/skin/{k}_{i}.png' for k in ('relic', 'card') if os.path.exists(f'{root}assets/ui/skin/{k}_{i}.png'))
            old = subprocess.run(['git', '-C', root, 'show', f'{OLD}:{f}'], capture_output=True, check=True).stdout; n += 1; w = NOTE.get(i)
            out += f'<figure data-w="{1 if w else 0}"><div><img alt="예전 {name}" src="{b64(old)}"><img alt="새 {name}" src="{b64(open(root + f, "rb").read())}"></div><figcaption>{name}{f"<i>{w}</i>" if w else ""}</figcaption></figure>'
    return f'''<section id="tab-icons" class="section ptab"><style>.ibd{{display:grid;grid-template-columns:repeat(auto-fill,minmax(172px,1fr));gap:10px;margin-top:12px}}.ibd figure{{margin:0;background:#1b1728;border:1px solid #47375c;border-radius:8px;padding:10px 8px;text-align:center}}.ibd img{{width:66px;height:66px;image-rendering:pixelated;margin:0 5px}}.ibd img:first-child{{opacity:.55}}.ibd figcaption{{font-size:14px;margin-top:6px}}.ibd i{{display:block;font-style:normal;font-size:13px;color:var(--gold)}}.ibd.only figure[data-w="0"]{{display:none}}</style>
<div class="intro"><h1>카드·소품 {n}개</h1>왼쪽이 예전, 오른쪽이 앱에 든 새 그림입니다. 금색 글씨는 받은 그림을 Claude가 다듬은 곳입니다({len(NOTE)}개).<div class="jump"><button onclick="document.getElementById('ibd').classList.toggle('only')">다듬은 것만 보기 / 모두 보기</button></div></div><div class="ibd" id="ibd">{out}</div></section>'''
