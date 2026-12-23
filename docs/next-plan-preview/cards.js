// 게임 안의 카드 틀(ui_card_*, ui_tile, ui_tag)을 그대로 쓰는 카드. 손님 전용은 틀의 금속색을 그 손님 색으로 다시 칠한다.
(() => {
const S = '../../assets/ui/skin/', load = n => new Promise(ok => { const i = new Image(); i.onload = () => ok(i); i.onerror = () => ok(null); i.src = S + n + '.png'; });
const rgb = h => [1, 3, 5].map(k => parseInt(h.slice(k, k + 2), 16)), mix = (a, b, t) => a.map((v, i) => v + (b[i] - v) * t);
/// 밝기는 그대로 두고 색만 바꾼다. metal = 이 화소가 금속 테두리인가
function paint(im, color, metal, wood) { const k = document.createElement('canvas'); k.width = im.width; k.height = im.height; const g = k.getContext('2d'); g.drawImage(im, 0, 0); const d = g.getImageData(0, 0, k.width, k.height), p = d.data, c = rgb(color);
  for (let i = 0; i < p.length; i += 4) { const q = [p[i], p[i + 1], p[i + 2]], l = (.3 * q[0] + .59 * q[1] + .11 * q[2]) / 255; let n = q; if (metal(q)) n = l < .5 ? mix([18, 8, 14], c, Math.min(1, l / .46)) : mix(c, [255, 250, 235], Math.min(1, (l - .5) / .5)); else if (wood) n = mix(q, c, wood); p[i] = n[0]; p[i + 1] = n[1]; p[i + 2] = n[2]; }
  g.putImageData(d, 0, 0); return k.toDataURL(); }
const pinkish = q => Math.max(...q) - Math.min(...q) > 34 && q[0] > 90, brass = q => q[0] - q[2] > 60 && q[0] > 110;
const LOOK = { common: ['일반 카드', '#ebc6a2', 'wood'], uncommon: ['고급 카드', '#9cdc9c', 'green'], rare: ['★ 희귀 카드', '#9cc4f4', 'blue'], epic: ['✦ 에픽 카드', '#ffa060', 'epic'], curse: ['☠ 저주 카드', '#f098ac', 'curse'], relic: ['소품', '#bad0ac', 'relic'] };
const lines = t => t.split('\n').map((l, i) => `<div class="${i ? 'cost' : ''}">${l}</div>`).join('');
/// 지금 게임의 카드 모양
window.gameCard = (o) => { const L = LOOK[o.look]; return `<div class="kc ${o.temp ? 'temp' : ''}" style="border-image-source:url(${S}ui_card_${L[2]}.png)"><div class="kl" style="color:${L[1]}">${o.label || L[0]}</div><div class="kt"><img src="${S + o.art}.png" alt=""></div><b>${o.name}</b>${lines(o.text)}${o.bal ? `<div class="cost">${o.bal}</div>` : ''}${o.why ? `<div class="kw">${o.why}</div>` : ''}</div>`; };
/// 빈 가장자리를 잘라 낸 손님 그림. 크기를 재서 액자 안에 똑같이 세우려고
const guest = id => new Promise(ok => { const i = new Image(); i.onload = () => { const k = document.createElement('canvas'); k.width = i.width; k.height = i.height; const g = k.getContext('2d'); g.drawImage(i, 0, 0); const d = g.getImageData(0, 0, i.width, i.height).data; let l = i.width, r = 0, t = i.height, b = 0;
  for (let y = 0; y < i.height; y++) for (let x = 0; x < i.width; x++) if (d[(y * i.width + x) * 4 + 3] > 60) { l = Math.min(l, x); r = Math.max(r, x); t = Math.min(t, y); b = Math.max(b, y); }
  const o = document.createElement('canvas'); o.width = r - l + 1; o.height = b - t + 1; o.getContext('2d').drawImage(i, -l, -t); ok({ src: o.toDataURL(), w: o.width, h: o.height }); }; i.src = `../../assets/characters/${id}/cuts/idle_0.png`; });
const stand = (g, w, h, cls) => { const k = Math.min(w / g.w, h / g.h); return `<img class="${cls}" src="${g.src}" style="width:${Math.round(g.w * k)}px;height:${Math.round(g.h * k)}px" alt="">`; };
window.ownCards = async (box, pairs) => { const card = await load('ui_card_pink'), skin = {}, art = {};
  await Promise.all(Object.keys(GUESTS).map(async id => { skin[id] = paint(card, GUESTS[id][1], pinkish, .14); art[id] = await guest(id); }));
  const pale = c => `color-mix(in srgb,${c} 62%,#fff)`, more = '<div class="more">상세 ↗</div>';
  box.innerHTML = CARDS.filter(c => c.guest).map(c => { const g = GUESTS[c.guest]; return `<div class="oc" style="border-image-source:url(${skin[c.guest]})"><div class="kl" style="color:${pale(g[1])}">♥ 희귀 · ${g[0]} 전용</div><div class="pane" style="--c:${g[1]}">${stand(art[c.guest], 92, 75, 'g')}<img class="i" src="${S + c.art}.png" alt=""></div><b>${c.name}</b>${lines(c.text.replace(/^\[.+?\] /, ''))}<q style="color:${pale(g[1])}">${g[3]}</q>${more}</div>`; }).join('');
  pairs.innerHTML = PAIRS.map(p => { const a = GUESTS[p[1]], b = GUESTS[p[2]]; return `<div class="oc two2"><i class="hf" style="border-image-source:url(${skin[p[1]]})"></i><i class="hf r" style="border-image-source:url(${skin[p[2]]})"></i><div class="kl" style="color:#9cc4f4">★ 희귀 · 짝 카드</div><div class="pane" style="--c:${a[1]};--d:${b[1]}">${stand(art[p[1]], 74, 75, 'g')}${stand(art[p[2]], 74, 75, 'g f')}</div><b>${p[0]}</b><div class="wit">“${p[3]}”</div><div class="syn"><em>짝 시너지</em> ${p[4]}</div><div class="cost">${p[5]}</div></div>`; }).join(''); };
})();
