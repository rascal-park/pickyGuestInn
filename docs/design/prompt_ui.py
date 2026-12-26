"""프롬프트 탭이 함께 쓰는 카드 모양, 상태 판정, 복사 단추."""
import base64, html, io, os
from PIL import Image
NO_TEXT = 'No text, no letters, no numbers, no watermark, no people, no hands.'
esc = html.escape
def b64(path): return f"data:image/{'jpeg' if path.endswith('jpg') else 'png'};base64," + base64.b64encode(open(path, 'rb').read()).decode()
def png(im): b = io.BytesIO(); im.save(b, 'PNG', optimize=True); return 'data:image/png;base64,' + base64.b64encode(b.getvalue()).decode()
def jpg(root, p, w, q=86):
    i = Image.open(root + p).convert('RGB'); i = i.resize((w, round(i.height * w / i.width)), Image.LANCZOS); b = io.BytesIO(); i.save(b, 'JPEG', quality=q); return 'data:image/jpeg;base64,' + base64.b64encode(b.getvalue()).decode()
def thumbs(root, files, bg):
    """지금 그림을 2줄 × 3칸으로 놓은 첨부용 그림 (Nearest 4배)"""
    o = Image.new('RGB', (3 * 300, 2 * 300), bg)
    for k, f in enumerate(files):
        m = Image.open(root + f).convert('RGBA'); z = max(1, 264 // max(m.size)); m = m.resize((m.width * z, m.height * z), Image.NEAREST)
        a = m.getchannel('A').point(lambda v: 255 if v > 127 else 0); o.paste(m, (k % 3 * 300 + (300 - m.width) // 2, k // 3 * 300 + (300 - m.height) // 2), a)
    return png(o)
HOLD = set()      # 받았지만 쓰지 않기로 해 다시 뽑는 그림. 새 그림이 확정되면 지운다
def got(root, folder, f): return next((p for e in ('png', 'jpg') if os.path.exists(p := f'{root}assets/incoming/{folder}/{f}.{e}')), None)
def card(root, **k):
    """f 파일 이름, folder 받는 폴더, g 묶음, ko 제목, d 한글 설명, r 비율, p 프롬프트, attach 첨부 설명, save (이름, 그림), thumb, bg, colors, wait 먼저 필요한 파일"""
    k['got'] = got(root, k['folder'], k['f'])
    if k['got']: k['thumb'] = jpg('', k['got'], 300); k['smooth'] = True
    k.setdefault('state', ('todo', '다시 뽑기') if k['got'] and k['f'] in HOLD else ('got', '완료') if k['got'] else ('wait', '앞 그림 먼저') if k.get('wait') and not got(root, k['folder'], k['wait']) else ('todo', '아직'))
    return k
CSS = '''<style>.ptab{max-width:1040px;margin:0 auto;font-size:15px;line-height:1.6}.ptab h2{color:var(--gold);font-size:19px;margin:30px 0 4px;scroll-margin-top:130px}.ptab h2+p{color:#cfc3e0;margin:0 0 12px}
.ptab .intro{background:var(--panel);border:1px solid #47375c;border-radius:12px;padding:16px 18px;margin-bottom:12px}.ptab .intro b{color:var(--gold)}.ptab .intro ol,.ptab .intro ul{margin:6px 0 0 20px}.ptab .intro h1{font-size:21px;color:var(--gold);margin-bottom:4px}
.ptab .bar{height:8px;border-radius:4px;background:#17111f;margin:10px 0 4px;overflow:hidden}.ptab .bar i{display:block;height:100%;background:var(--ok)}
.ptab .jump{display:flex;flex-wrap:wrap;gap:8px;margin:12px 0}.ptab button,.ptab .jump a,.ptab a.save{font:inherit;font-size:14px;background:#2c203c;color:#efe4d0;border:1px solid #5a466f;border-radius:8px;padding:7px 14px;cursor:pointer;text-decoration:none;display:inline-block}
.ptab button.main{background:#e2a94a;border-color:#e2a94a;color:#24140a;font-weight:700}.ptab button.ok{background:#4f9a62;border-color:#4f9a62;color:#fff}.ptab button[aria-pressed=true]{background:#4a3525;color:var(--gold);border-color:var(--gold-dim)}
.ptab .pn{background:var(--panel);border:1px solid #47375c;border-left:5px solid #6d5a86;border-radius:10px;padding:14px 16px;margin-bottom:12px}.ptab .pn[data-s=got]{border-left-color:var(--ok)}.ptab .pn[data-s=todo]{border-left-color:#e2a94a}
.ptab .row{display:flex;gap:16px;align-items:flex-start}.ptab .row>img{width:150px;max-height:170px;object-fit:contain;border-radius:8px;background:#17111f;flex:none;cursor:zoom-in}.ptab .row>div{flex:1;min-width:0}
.ptab .top{display:flex;gap:10px;align-items:flex-start;justify-content:space-between}.ptab .top b{color:var(--gold);font-size:16px;line-height:1.4}.ptab .badge{font-size:13px;padding:2px 10px;flex:none}
.ptab .meta{color:#cfc3e0;font-size:14px;margin:4px 0}.ptab code{background:#17111f;padding:1px 7px;border-radius:4px;font-size:13px;user-select:all;word-break:break-all}.ptab .sw{display:inline-block;width:17px;height:17px;border-radius:3px;border:1px solid #0008;vertical-align:-3px;margin-right:2px}
.ptab .at{color:#f3d9b0;font-size:14px;margin:4px 0 10px}.ptab .act{display:flex;flex-wrap:wrap;gap:8px}.ptab details{margin-top:10px}.ptab summary{cursor:pointer;font-size:14px;color:#cfc3e0}.ptab pre{white-space:pre-wrap;background:#17111f;border-radius:8px;padding:12px;font-size:13px;line-height:1.6;margin:8px 0 0}
.ptab table{border-collapse:collapse;width:100%;font-size:14px;margin:8px 0}.ptab td,.ptab th{border-bottom:1px solid #47375c;padding:7px 8px;text-align:left;vertical-align:top}.ptab th{color:var(--gold);white-space:nowrap}.ptab .scroll{overflow-x:auto}
@media(max-width:620px){.ptab .row>img{width:92px}}</style>'''
JS = '''<script>document.querySelectorAll('.ptab img[data-ill]').forEach(i=>i.src=HUB_ILL[i.dataset.ill]);document.addEventListener('click',async e=>{const T=e.target.closest&&e.target.closest('.ptab');if(!T)return;const b=e.target.closest('[data-copy]');
if(b){const t=b.closest('.pn').querySelector('pre').textContent;let ok=true;try{await navigator.clipboard.writeText(t);}catch(_){const a=document.createElement('textarea');a.value=t;document.body.appendChild(a);a.select();ok=document.execCommand('copy');a.remove();}b.textContent=ok?'복사했습니다':'복사하지 못했습니다. 아래 글을 직접 복사해 주세요';b.classList.toggle('ok',ok);setTimeout(()=>{b.textContent='프롬프트 복사';b.classList.remove('ok');},1800);return;}
const j=e.target.closest('.jump a');if(j){e.preventDefault();document.querySelector(j.getAttribute('href')).scrollIntoView({behavior:'smooth'});return;}
const s=e.target.closest('[data-hub]');if(s){const [k,id]=s.dataset.hub.split(':'),a=document.createElement('a');a.href=k==='ill'?HUB_ILL[id]:k==='size'?document.getElementById('sizeRef').src:k==='ember'?document.getElementById('emberRef').src:CHARACTERS.find(c=>c.id===id).newSrc;a.download=s.dataset.name;a.click();return;}
const m=e.target.closest('.row>img');if(m){openModal(m.src,!m.dataset.px);return;}
const f=e.target.closest('[data-todo]');if(f){const on=f.getAttribute('aria-pressed')!=='true';f.setAttribute('aria-pressed',on);T.querySelectorAll('.pn').forEach(c=>c.hidden=on&&c.dataset.s==='got');}});</script>'''
def one(x):
    save = x.get('save'); b = ''
    if save: b = f'<a class="save" download="{save[0]}" href="{save[1]}">첨부할 그림 저장</a>' if save[1].startswith('data:') else f'<button data-hub="{save[1]}" data-name="{save[0]}">첨부할 그림 저장</button>'
    bits = [f'저장 이름 <code>{x["f"]}.png</code>', f'비율 <b>{x["r"]}</b>']
    if x.get('bg'): bits.append(f'배경 <span class="sw" style="background:{x["bg"]}"></span>{x["bg"]}')
    if x.get('colors'): bits.append('색 ' + ''.join(f'<span class="sw" title="{h}" style="background:{h}"></span>' for h in x['colors'].split()))
    im = f'<img data-ill="{x["thumb"][4:]}" alt="지금 일러스트">' if x.get('thumb', '').startswith('ILL:') else f'<img src="{x["thumb"]}" alt="" loading="lazy"{"" if x.get("smooth") else " data-px=1 style=image-rendering:pixelated"}>' if x.get('thumb') else ''
    return f'''<div class="pn" data-s="{x["state"][0]}"><div class="row">{im}<div><div class="top"><b>{esc(x["ko"])}</b><span class="badge {"done" if x["state"][0] == "got" else "pending" if x["state"][0] == "todo" else "todo"}">{x["state"][1]}</span></div><div>{esc(x["d"])}</div><div class="meta">{" · ".join(bits)}</div><div class="at"><b>첨부</b> {esc(x.get("attach") or "없음. 글만 넣습니다.")}</div><div class="act"><button class="main" data-copy>프롬프트 복사</button>{b}</div></div></div><details><summary>프롬프트 보기</summary><pre>{esc(x["p"])}</pre></details></div>'''
def section(tab, title, intro, groups, I):
    """groups: (key, 이름, 설명, 끼워 넣을 html)"""
    done = sum(x['state'][0] == 'got' for x in I)
    o = [f'<section id="tab-{tab}" class="section ptab"><div class="intro"><h1>{title}</h1>받음 <b>{done}</b> / {len(I)}장<div class="bar"><i style="width:{100*done/len(I):.0f}%"></i></div>{intro}</div><div class="jump">'
         + ''.join(f'<a href="#{tab}-{g[0]}">{g[1]} {n if (n := sum(x["g"] == g[0] for x in I)) else ""}</a>' for g in groups) + '<button data-todo aria-pressed="false">안 받은 것만 보기</button></div>']
    for k, n, d, extra in groups: o.append(f'<h2 id="{tab}-{k}">{n}</h2><p>{d}</p>{extra}' + ''.join(one(x) for x in I if x['g'] == k))
    assert {x['g'] for x in I} <= {g[0] for g in groups}
    for x in I: assert '[' not in x['p'] and x['p'].strip(), x['f']
    return '\n'.join(o) + '</section>\n'
