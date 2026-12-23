// 전투 가독성 시안: 같은 8초를 "지금"과 "시안"으로 그린다. 앱 코드가 아니다. 그림은 앱에 들어 있는 것만 쓴다.
(() => {
const A = '../../assets/', W = 844, H = 390, LOOP = 8.2, K = 1 / 1.5, img = {};
const pic = p => img[p] || (img[p] = Object.assign(new Image(), { src: A + p }));
const bg = pic('backgrounds/battle_wolf.png'), bar = n => pic('ui/battle-hud/' + n + '.png');
const team = [
  { id: 'innkeeper', name: '여관주인', x: 290, y: 199, hp: .82, mana: .5, skill: '문단속', front: 1 },
  { id: 'swordsman', name: '검사', x: 246, y: 138, hp: .58, mana: .7, skill: '마무리 베기', front: 1 },
  { id: 'hunter', name: '사냥꾼', x: 176, y: 221, hp: .9, mana: .6, skill: '꿰뚫는 화살' },
  { id: 'witch', name: '마녀', x: 112, y: 160, hp: .74, mana: .8, skill: '별똥 폭발' }];
const foes = [
  { art: 'alpha_wolf', x: 655, y: 160, k: .82, boss: 1, hp: .62 },
  { art: 'wolf_pup', x: 512, y: 206, k: .6, hp: .7, back: 1 }, { art: 'cave_bat', x: 770, y: 232, k: .6, hp: .45, back: 1 }];
const sprite = u => pic(u.art ? `monsters/${u.art}/pixel/` : `characters/${u.id}/cuts/`);
const SYN = { ember: 'ui/synergy/synergy_ember_2.png', wall: 'ui/synergy/synergy_wall_2.png', warm: 'ui/synergy/synergy_warm_0.png' };
const cut = (u, pose, i) => pic((u.art ? `monsters/${u.art}/pixel/` : `characters/${u.id}/cuts/`) + `${pose}_${i}.png`);
let sheets = null;
fetch(A + 'fx/baked/fxb_sheets.json').then(r => r.json()).then(j => sheets = j);
// 스킬 시각: 지금 = 겹쳐서, 시안 = 0.75초 간격으로 한 명씩
const NOW = { innkeeper: 2.0, swordsman: 2.12, hunter: 2.25, witch: 2.4 }, PLAN = { innkeeper: 1.9, swordsman: 2.65, hunter: 3.4, witch: 4.15 };
const WARN = [1.5, 3.2], WARN_PLAN = [5.0, 6.7];

function topOf(im) { if (im.top == null) { const k = document.createElement('canvas'); k.width = im.width; k.height = im.height; const g = k.getContext('2d'); g.drawImage(im, 0, 0); const d = g.getImageData(0, 0, im.width, im.height).data; let y = 0; for (let i = 3; i < d.length; i += 4) if (d[i] > 60) { y = Math.floor(i / 4 / im.width); break; } im.top = y / im.height; } return im.top; }
function scene(canvas, on) {
  const c = canvas.getContext('2d'); let t = 0;
  const dpr = Math.min(2, devicePixelRatio || 1); canvas.width = W * dpr; canvas.height = H * dpr;
  const text = (s, x, y, size, color, bold, align = 'center', alpha = 1) => { c.save(); c.globalAlpha *= alpha; c.font = `${bold ? 700 : 400} ${size}px Galmuri`; c.textAlign = align; c.textBaseline = 'middle';
    c.lineWidth = 3; c.strokeStyle = 'rgba(15,6,14,.85)'; c.lineJoin = 'round'; c.strokeText(s, x, y); c.fillStyle = color; c.fillText(s, x, y); c.restore(); };
  const band = (s, x, y, size, color, alpha = 1) => { c.save(); c.globalAlpha *= alpha; c.font = `700 ${size}px Galmuri`; const w = c.measureText(s).width + 14; c.fillStyle = 'rgba(25,12,26,.8)'; c.fillRect(x - w / 2, y - size * .7, w, size * 1.4); c.restore(); text(s, x, y, size, color, 1, 'center', alpha); };
  const fx = (name, at, x, y, { layer = 'front', alpha = 1, k = 1, loop = 0, flip = 0, turn = 0 } = {}) => {
    const s = sheets && sheets[name]; if (!s || !s[layer]) return; let ms = (t - at) * 1000; const end = s.ms[s.ms.length - 1]; if (ms < 0) return; if (loop) ms %= end; else if (ms > end) return;
    let i = 0; while (i + 1 < s[layer].length && s.ms[i + 1] <= ms) i++; const q = s[layer][i]; if (!q) return; const im = pic('fx/baked/fxb_' + name + (layer === 'back' ? '_b' : '') + '.png'); if (!im.width) return;
    c.save(); c.globalAlpha *= alpha; c.translate(x, H - y); c.rotate(turn); c.scale((flip ? -1 : 1) * k * K, k * K); c.imageSmoothingEnabled = false; c.drawImage(im, q[0], q[1], q[2], q[3], -q[4], -q[5], q[2], q[3]); c.restore(); };
  // 게임 틀 그림을 잘라 늘리기: 모서리는 그대로, 가운데는 이어 붙임
  const frame = (im, x, y, w, h, n) => { if (!im.width) return; const W0 = im.width - 2 * n, H0 = im.height - 2 * n, d = (sx, sy, sw, sh, dx, dy, dw, dh) => c.drawImage(im, sx, sy, sw, sh, dx, dy, dw, dh); c.save(); c.imageSmoothingEnabled = false;
    d(n, n, W0, H0, x + n, y + n, w - 2 * n, h - 2 * n); for (let i = 0; i < w - 2 * n; i += W0) { const k = Math.min(W0, w - 2 * n - i); d(n, 0, k, n, x + n + i, y, k, n); d(n, im.height - n, k, n, x + n + i, y + h - n, k, n); }
    for (let i = 0; i < h - 2 * n; i += H0) { const k = Math.min(H0, h - 2 * n - i); d(0, n, n, k, x, y + n + i, n, k); d(im.width - n, n, n, k, x + w - n, y + n + i, n, k); }
    d(0, 0, n, n, x, y, n, n); d(im.width - n, 0, n, n, x + w - n, y, n, n); d(0, im.height - n, n, n, x, y + h - n, n, n); d(im.width - n, im.height - n, n, n, x + w - n, y + h - n, n, n); c.restore(); };
  // 도트 막대: 위 한 줄은 밝게, 아래 한 줄은 어둡게. ward = 체력 뒤에 이어 붙는 방벽
  const dots = (x, y, w, h, v, [hi, mid, lo], ward = 0) => { x = Math.round(x); y = Math.round(y); const run = (a, n, [p, q, z]) => { if (n <= 0) return; c.fillStyle = q; c.fillRect(a, y, n, h); c.fillStyle = p; c.fillRect(a, y, n, h > 2 ? 1 : 0); if (h > 3) { c.fillStyle = z; c.fillRect(a, y + h - 1, n, 1); } };
    c.fillStyle = '#170b10'; c.fillRect(x - 1, y - 2, w + 2, h + 4); c.fillRect(x - 2, y - 1, w + 4, h + 2); c.fillStyle = '#38222a'; c.fillRect(x, y, w, h); const n = Math.round(w * Math.max(0, Math.min(1, v))); run(x, n, [hi, mid, lo]); if (ward) run(x + n, Math.min(w - n, Math.round(w * ward)), ['#e4fff4', '#8fd9c4', '#4f9c8c']); };
  const HP = ['#c9ec8c', '#86bf4e', '#4f7f34'], LOWHP = ['#ffc09a', '#e2694c', '#9c3a30'], MP = ['#cfe2ff', '#6d9df0', '#3c5fae'], FOE = ['#ffb09a', '#d95a4c', '#8f3034'], GOLD = ['#ffeab0', '#e0a640', '#98602a'];
  const icon = (n, x, y, z = 16) => { const im = bar(n); if (im.width) { c.imageSmoothingEnabled = false; c.drawImage(im, x, y, z, z); } };
  const gauge = (x, y, w, h, r, color, back = '#1c1018') => { c.fillStyle = '#0d060c'; c.fillRect(x - 1, y - 1, w + 2, h + 2); c.fillStyle = back; c.fillRect(x, y, w, h); c.fillStyle = color; c.fillRect(x, y, w * r, h); };
  const body = (u, pose, i, a = 1) => { const im = cut(u, pose, i); if (!im.width) return 0; const k = u.k || .64, w = im.width * k, h = im.height * k; c.save(); c.globalAlpha *= .45; c.fillStyle = '#000'; c.beginPath(); c.ellipse(u.dx, H - u.y, w * .28, 7, 0, 0, 7); c.fill(); c.restore();
    c.save(); c.globalAlpha *= a; c.imageSmoothingEnabled = false; c.translate(u.dx, 0); if (u.art) c.scale(-1, 1);
    if (!u.art && on('edge')) { c.filter = 'drop-shadow(0 0 1px #ffe9b8) drop-shadow(0 0 1px #ffe9b8)'; } if (u.art && u.back && on('edge')) c.filter = 'brightness(.62)';
    c.drawImage(im, -w / 2, H - u.y - h + 3, w, h); c.restore(); return h; };

  // 아래 카드: 초상 · 이름 · 체력(방벽은 이어서) · 마나 · 소망/소원
  const WISH = { innkeeper: ['', '앞열 · 모두를 지키는 중', 0, '#cdb39c'], swordsman: ['hud_mark', '소망  스킬 4/6', .67, '#ecd4b6'], hunter: ['hud_focus', '소원  보스 2/3', .67, '#ffe08c'], witch: ['hud_bond', '인연 열림', 1, '#ffe2a5'] };
  const card = (a, x, y, w, h, now) => { frame(bar('hud_party_frame'), x, y, w, h, 4); if (now) { c.strokeStyle = '#ffd35a'; c.lineWidth = 2; c.strokeRect(x + 1, y + 1, w - 2, h - 2); c.lineWidth = 1; }
    const im = cut(a, 'idle', 0); frame(pic('ui/skin/ui_tile.png'), x + 5, y + 5, 36, 36, 6); if (im.width) { const top = topOf(im) * im.height, z = im.height * .46; c.save(); c.beginPath(); c.rect(x + 7, y + 7, 32, 32); c.clip(); c.imageSmoothingEnabled = true; c.drawImage(im, im.width / 2 - z / 2, top - 2, z, z, x + 7, y + 8, 32, 32); c.restore(); }
    const hurt = a.hp < .35, mana = manaOf(a), full = mana >= .99; text(a.name, x + 46, y + 12, 12, '#f9ebd1', 1, 'left'); text(String(Math.round(a.hp * 140)), x + w - 8, y + 12, 12, hurt ? '#ff9a7c' : '#dff3b8', 1, 'right'); if (t > .5) { icon('hud_ward', x + w - 58, y + 5, 14); text('14', x + w - 34, y + 12, 10, '#c8f4e1', 1, 'right'); }
    dots(x + 47, y + 22, w - 56, 6, a.hp, hurt ? LOWHP : HP, t > .5 ? .12 : 0); dots(x + 47, y + 33, w - 56, 4, mana, full || manaHot(a) ? ['#ffffff', '#cfe2ff', '#8fb4f5'] : MP);
    const [ic, s, v, col] = WISH[a.id]; if (ic) icon(ic, x + 6, y + 40); text(s, x + (ic ? 23 : 8), y + 48, 10, col, a.id !== 'innkeeper' && v > .6, 'left'); if (v) dots(x + 112, y + 47, w - 121, 3, v, GOLD); };
  const headY = a => { const im = cut(a, 'idle', 0); return im.width ? H - a.y - im.height * .64 * (1 - topOf(im)) + 3 : H - a.y - 95; };
  // 마나는 시간이 아니라 때릴 때 +10, 맞을 때 +5로 찬다. 그래서 막대가 한 칸씩 뛰고, 뛴 순간 반짝인다
  // 머리 위 명패: 카드 틀과 같은 짙은 선, 놋쇠 테, 양 끝 장식. 체력 5칸, 마나 3칸
  const plate = (cx, top, w, hp, ward, mana, hurt, hot) => { const x = Math.round(cx - w / 2), y = Math.round(top), h = mana == null ? 9 : 14, rim = mana == null ? ['#8a4a42', '#c9786a'] : ['#8f5a2c', '#e0aa5c'], box = (g, col) => { c.fillStyle = col; c.fillRect(x + g + 1, y + g, w - 2 * g - 2, h - 2 * g); c.fillRect(x + g, y + g + 1, w - 2 * g, h - 2 * g - 2); };
    box(0, '#170b10'); box(1, rim[0]); c.fillStyle = rim[1]; c.fillRect(x + 2, y + 1, w - 4, 1); c.fillStyle = '#170b10'; c.fillRect(x + 2, y + 2, w - 4, h - 4);
    const run = (yy, hh, v, [hi, mid, lo], back, more) => { const W0 = w - 6, n = Math.round(W0 * Math.max(0, Math.min(1, v))); c.fillStyle = back; c.fillRect(x + 3, yy, W0, hh); const put = (a, k, p, q, z) => { if (k <= 0) return; c.fillStyle = q; c.fillRect(a, yy, k, hh); c.fillStyle = p; c.fillRect(a, yy, k, 1); if (hh > 3) { c.fillStyle = z; c.fillRect(a, yy + hh - 1, k, 1); } }; put(x + 3, n, hi, mid, lo); if (more) put(x + 3 + n, Math.min(W0 - n, Math.round(W0 * more)), '#e4fff4', '#8fd9c4', '#4f9c8c'); };
    run(y + 3, mana == null ? 3 : 5, hp, mana == null ? FOE : hurt ? LOWHP : HP, '#3a2026', ward); if (mana != null) run(y + 9, 2, mana, hot ? ['#fff', '#fff', '#fff'] : MP, '#1d2440');
    for (const e of [x - 2, x + w - 2]) { const m = y + (h >> 1); c.fillStyle = '#170b10'; c.fillRect(e, m - 3, 4, 6); c.fillRect(e - 1, m - 2, 6, 4); c.fillStyle = rim[1]; c.fillRect(e, m - 2, 4, 4); c.fillStyle = rim[0]; c.fillRect(e + 2, m, 2, 2); } };
  // 말풍선 자리: 말을 시작할 때 다른 손님의 얼굴과 명패를 가장 덜 가리는 쪽으로 정하고, 끝날 때까지 바꾸지 않는다. 꼬리는 늘 말한 손님을 가리킨다
  const aside = (a, w) => { const top = headY(a) - 59, hit = off => team.reduce((sum, m) => { if (m === a) return sum; const y = headY(m) - 24, dx = Math.min(a.x + off + w / 2, m.x + 27) - Math.max(a.x + off - w / 2, m.x - 27), dy = Math.min(top + 23, y + 62) - Math.max(top, y); return sum + (dx > 0 && dy > 0 ? dx * dy : 0); }, Math.abs(off) * .5); return [0, -.2, .2, -.38, .38].map(k => k * w).sort((p, q) => hit(p) - hit(q))[0]; };
  const bubble = (a, words, plan) => { c.font = '12px Galmuri'; const w = Math.round(c.measureText(words).width) + 20, h = 23, tip = Math.round(headY(a)) - (plan && on('over') ? 29 : 6), cx = Math.round(a.dx), x = Math.max(12, Math.min(W - 12 - w, cx - w / 2 + (plan ? aside(a, w) : 0) | 0)), y = Math.max(4, tip - 7 - h);
    if (!plan) { c.fillStyle = 'rgba(250,240,217,.96)'; c.strokeStyle = '#734f30'; c.lineWidth = 1.5; c.beginPath(); c.roundRect(x, y, w, h, 9); c.fill(); c.stroke(); c.beginPath(); c.moveTo(cx - 5, y + h - 1); c.lineTo(cx, y + h + 6); c.lineTo(cx + 5, y + h - 1); c.fill(); c.lineWidth = 1; }
    else { const notch = (g, col) => { c.fillStyle = col; c.fillRect(x + 4 + g, y + g, w - 8 - 2 * g, h - 2 * g); c.fillRect(x + 2 + g, y + 2 + g, w - 4 - 2 * g, h - 4 - 2 * g); c.fillRect(x + g, y + 4 + g, w - 2 * g, h - 8 - 2 * g); };
      notch(0, '#2a1512'); notch(1, '#a86a35'); notch(2, '#fbefd3'); c.fillStyle = '#e8cfa0'; c.fillRect(x + 6, y + h - 4, w - 12, 2);      // 게임 틀과 같은 짙은 선, 놋쇠 테, 종이
      [[10, '#2a1512'], [8, '#2a1512'], [6, '#2a1512'], [4, '#2a1512'], [2, '#2a1512']].forEach(([n, col], i) => { c.fillStyle = col; c.fillRect(cx - n / 2 - 1, y + h - 1 + i * 2, n + 2, 2); if (n > 2) { c.fillStyle = '#fbefd3'; c.fillRect(cx - n / 2 + 1, y + h - 3 + i * 2, n - 2, 2); } }); }
    c.fillStyle = '#2b1c12'; c.textAlign = 'center'; c.textBaseline = 'middle'; c.fillText(words, x + w / 2, y + h / 2 + (plan ? 0 : 1)); };
  const manaAt = (a, t) => { const at = (on('queue') ? PLAN : NOW)[a.id], step = v => Math.floor(v * 8 + 1e-6) / 8; return t < 0 ? a.mana : t < at ? (t > at - .35 ? 1 : Math.min(.875, step(a.mana + (1 - a.mana) * t / at))) : Math.min(1, step((t - at) * .1)); };
  const manaOf = a => manaAt(a, t), manaHot = a => t > .15 && manaAt(a, t) > manaAt(a, t - .15);
  return time => {
    t = time % LOOP; const q = on('queue'), S = q ? PLAN : NOW, warn = q ? WARN_PLAN : WARN; c.setTransform(dpr, 0, 0, dpr, 0, 0); c.clearRect(0, 0, W, H);
    const k = Math.max(W / (bg.width || W), H / (bg.height || H)); if (bg.width) c.drawImage(bg, (W - bg.width * k) / 2, 0, bg.width * k, bg.height * k);
    // 지금 주인공이 누구인가
    let star = null; for (const id in S) if (t >= S[id] - .1 && t < S[id] + (q ? .7 : .9)) star = id; const warning = t >= warn[0] && t < warn[1];
    const quiet = q && (star || warning) ? .3 : 1;
    if (q && (star || warning)) { c.fillStyle = 'rgba(8,3,14,.42)'; c.fillRect(0, 0, W, H); }
    const danger = [team[1], team[3]];
    // 바닥 예고
    if (warning) for (const d of danger) { const p = (t - warn[0]) / (warn[1] - warn[0]); c.save(); c.translate(d.x, H - d.y); c.scale(1, .36); c.strokeStyle = '#ff5a3c'; c.lineWidth = on('warn') ? 5 : 2.5; c.beginPath(); c.arc(0, 0, 40, 0, 7); c.stroke(); c.globalAlpha = on('warn') ? .55 : .28; c.fillStyle = '#ff3a20'; c.beginPath(); c.arc(0, 0, 40 * p, 0, 7); c.fill(); c.restore(); }
    // 시너지 방벽: 지금은 둥근 막 + 글자 네 개
    const dome = q ? .5 : 1.9; if (!on('text')) team.forEach((a, i) => fx('syn_bastion', dome + i * .08, a.x, a.y, {}));
    const list = [...team, ...foes].sort((a, b) => b.y - a.y);
    for (const u of list) {
      u.dx = u.x; let pose = 'idle', i = Math.floor(t * 4) % 2; const at = S[u.id];
      if (!u.art && at != null && t >= at && t < at + .45) { pose = 'attack'; i = Math.min(3, Math.floor((t - at) * 9)); if (u.front) u.dx = u.x + 210 * Math.sin(Math.min(1, (t - at) / .45) * Math.PI); }
      else if (u.id === 'swordsman' || u.id === 'innkeeper') { const p = (t + (u.id === 'innkeeper' ? .7 : 0)) % 1.7; if (p < .4 && quiet === 1) { pose = 'attack'; i = Math.min(3, Math.floor(p * 10)); u.dx = u.x + 200 * Math.sin(p / .4 * Math.PI); } }
      if (u.boss && t >= warn[1] && t < warn[1] + .4) { pose = 'attack'; i = Math.min(3, Math.floor((t - warn[1]) * 10)); }
      u.h = body(u, pose, i, u.art && u.back && quiet < 1 ? .75 : 1);
    }
    // 평타 투사체
    const small = on('shots'), shotA = (small ? .75 : 1) * quiet, shotK = small ? .62 : 1;
    for (const [id, gap, name, off] of [['hunter', 1, 'hunter', 0], ['witch', 1.3, 'witch', .4]]) { const u = team.find(a => a.id === id), n = Math.floor((t - off) / gap), p = ((t - off) % gap) / .55, target = foes[id === 'hunter' ? 0 : n % 3]; if (n < 0) continue;
      const x0 = u.x + 34, y0 = u.y + 48, x1 = target.x - 24, y1 = target.y + 46; if (p < 1) fx(name + '_shot', 0, x0 + (x1 - x0) * p, y0 + (y1 - y0) * p, { loop: 1, alpha: shotA, k: shotK, turn: -Math.atan2(y1 - y0, x1 - x0) }); fx(name + '_hit', off + n * gap + .55, x1, y1, { alpha: shotA, k: small ? .7 : 1 }); }
    // 스킬
    const s = S; fx('key_lock', s.innkeeper, team[0].x, team[0].y); fx('key_ward', s.innkeeper + .1, team[0].x, team[0].y, { alpha: small ? .8 : 1 });
    if (!on('text')) team.slice(1).forEach((a, i) => fx('key_ward', s.innkeeper + .15 + i * .07, a.x, a.y));
    fx('swordsman_skill', s.swordsman + .2, foes[0].x - 20, foes[0].y + 50); fx('hunter_loose', s.hunter + .1, team[2].x + 34, team[2].y + 48); fx('hunter_burst', s.hunter + .35, foes[0].x - 20, foes[0].y + 60);
    fx('witch_circle', s.witch, foes[1].x + 30, foes[1].y, { layer: 'back' }); fx('witch_fall', s.witch + .15, foes[1].x + 30, foes[1].y); fx('witch_burst', s.witch + .45, foes[1].x + 30, foes[1].y + 30);
    if (t >= warn[1]) danger.forEach(d => fx('boss_wolf_alpha_hit', warn[1], d.x, d.y + 40)); if (!on('warn')) fx('boss_howl', warn[0] + .2, foes[0].x - 60, foes[0].y);
    // 숫자
    const num = (at, u, v, big, hurt) => { const p = (t - at) / .8; if (p < 0 || p > 1) return; const y = H - u.y - (u.h || 90) - 16 - 26 * p, a = p < .6 ? 1 : (1 - p) / .4;
      if (!on('nums')) return text(String(v), u.x + (v * 7 % 17) - 8, y, 12, '#fff', 0, 'center', 1 - p); const pop = p < .12 ? 1.35 - p * 2.5 : 1; text(String(v), u.x, y, (big ? 22 : 13) * pop, hurt ? '#ff6b57' : big ? '#ffd35a' : '#fff3dd', big || hurt, 'center', a * (big || hurt ? 1 : quiet)); };
    for (let n = 0; n < 8; n++) num(n + .55, foes[0], 14 + n % 3); for (let n = 0; n < 6; n++) num(.95 + n * 1.3, foes[n % 3], 20 + n);
    if (on('nums')) { num(s.swordsman + .3, foes[0], 96, 1); num(s.hunter + .45, foes[0], 58, 1); num(s.witch + .5, foes[1], 83, 1); } else { [31, 33, 32].forEach((v, i) => num(s.swordsman + .25 + i * .1, foes[0], v)); [19, 20, 19].forEach((v, i) => num(s.hunter + .4 + i * .08, foes[0], v)); foes.forEach((f, i) => num(s.witch + .5, f, 40 + i)); }
    danger.forEach((d, i) => num(warn[1] + .1, d, 31 + i * 4, 0, 1));
    // 글
    if (!on('text')) { team.forEach((a, i) => { const p = (t - 1.95 - i * .06) / .8; if (p > 0 && p < 1) text('방벽 +' + (7 + i * 3), a.x, H - a.y - 118 - 22 * p, 12, '#5ff', 0, 'center', 1 - p); });
      for (const a of team) { const p = t - S[a.id]; if (p > 0 && p < .95) band(a.skill, a.x, H - a.y - 134, 16, '#ffe08c'); } if (t > 2.1 && t < 3.6) text('우두머리 늑대가 새끼를 부른다', W / 2, H * .32, 24, '#f2cc99', 1); if (t > 2.9 && t < 4.4) band('2연속', foes[1].x, H - foes[1].y - 104, 16, '#ffe08c'); if (t > 2.6 && t < 5) bubble(team[2], '눈을 노리겠습니다.', 0); }
    else { const a = team.find(m => m.id === star); if (a) { const p = t - S[a.id]; if (p > 0) { const k = Math.min(1, p / .1), label = a.name + '  ·  ' + a.skill; c.font = '700 15px Galmuri'; const w = Math.round(c.measureText(label).width + 30); c.save(); c.globalAlpha = k; frame(pic('ui/skin/ui_tag.png'), Math.round(W / 2 - w / 2), 62, w, 28, 5); text(label, W / 2, 76, 15, '#ffe9a8', 1); c.restore(); } } if (warning) { const p = (t - warn[0]) / (warn[1] - warn[0]); c.fillStyle = 'rgba(60,10,14,.9)'; c.fillRect(W / 2 - 120, 62, 240, 30); gauge(W / 2 - 112, 84, 224, 4, p, '#ff6b46'); text('할퀴기  ·  앞에 선 두 명', W / 2, 74, 14, '#ffd9c4', 1); } }
    // 머리 위 바
    if (!on('over')) { for (const f of foes) if (!f.boss) gauge(f.x - 24, H - f.y - f.h - 8, 48, 4, f.hp, '#e2574c'); }
    else { for (const f of foes) if (!f.boss) { const im = cut(f, 'idle', 0); if (im.width) plate(f.x, H - f.y - f.h * (1 - topOf(im)) - 17, 42, f.hp); }
      for (const a of team) { const im = cut(a, 'idle', 0); if (!im.width) continue; const y = headY(a) - 24; plate(a.dx, y, 54, a.hp, t > dome ? .16 : 0, manaOf(a), a.hp < .35, manaHot(a)); if (a.id === 'witch' && t > warn[1]) icon('hud_burn', a.dx + 32, y - 1); } }
    // 말풍선은 스킬도 예고도 없을 때만. 말한 손님의 머리를 따라간다
    if (on('text') && !star && !warning) { if (t > .15 && t < 1.75) bubble(team[1], '한 번 더 벨 수 있다.', 1); if (t > 6.78 && t < 8.1) bubble(team[1], '괜찮다. 스쳤을 뿐이다.', 1); }
    // 위쪽 글과 보스 바
    c.fillStyle = 'rgba(38,17,18,.92)'; c.fillRect(W / 2 - 130, 8, 260, 46); c.strokeStyle = '#7a4433'; c.strokeRect(W / 2 - 130, 8, 260, 46); text('우두머리 늑대', W / 2 - 122, 19, 12, '#f9ebd1', 1, 'left'); text('744 / 1,200', W / 2 + 122, 19, 10, '#f6d2ba', 0, 'right'); gauge(W / 2 - 122, 28, 244, 7, .62, '#e2574c'); text(warning && !on('text') ? '▶ 할퀴기' : '페이즈 1/2', W / 2 - 122, 45, 10, '#ffdfaa', 1, 'left');
    if (!on('text')) { text('4/12번째 밤 · 늑대의 방의 문지기 ·', 60, 18, 13, '#fff', 1, 'left'); text('보스 우두머리 늑대', 60, 34, 13, '#fff', 1, 'left'); text('루미에 열쇠 · 앞열 · 방벽·온기', 60, 50, 11, '#f2cc99', 1, 'left'); } else text('4/12번째 밤', 60, 18, 12, '#fff', 0, 'left', .8);
    text('Ⅱ     1x', W - 60, 22, 14, '#fff', 1);
    // 아래 카드
    const tall = !on('cards'), h = tall ? 82 : 58, y = H - h - 3, w = 190; if (tall) ['불씨 2/3', '방벽 2/3', '온기 1/2'].forEach((s, i) => { c.fillStyle = '#2e2119'; c.fillRect(60 + i * 78, y - 25, 74, 21); c.strokeStyle = i < 2 ? '#cc9e47' : '#666'; c.strokeRect(60 + i * 78, y - 25, 74, 21); text(s, 97 + i * 78, y - 14, 11, '#ffe3ad', 1); });
    else [['ember', '불씨', 2, 3], ['wall', '방벽', 2, 3], ['warm', '온기', 1, 2]].forEach(([id, n, have, need], i) => { const lit = have > 1, x = 36 + i * 78, yy = y - 25, hot = id === 'wall' && t > dome && t < dome + .7 || id === 'ember' && star === 'witch'; frame(bar('hud_party_frame'), x, yy, 75, 23, 4);
      if (lit) { c.strokeStyle = hot ? '#fff0b8' : '#d9a441'; c.lineWidth = hot ? 2 : 1; c.strokeRect(x + 1.5, yy + 1.5, 72, 20); c.lineWidth = 1; } const im = pic(SYN[id]); c.save(); if (!lit) c.globalAlpha = .45; c.imageSmoothingEnabled = false; if (im.width) c.drawImage(im, x + 4, yy + 3, 17, 17); c.restore();
      text(n, x + 24, yy + 12, 11, lit ? '#ffe3ad' : '#a89084', 1, 'left'); for (let j = 0; j < need; j++) { c.fillStyle = '#170b10'; c.fillRect(x + 51 + j * 7, yy + 8, 6, 8); c.fillStyle = j < have ? (lit ? '#ffcf5c' : '#a89084') : '#4a3430'; c.fillRect(x + 52 + j * 7, yy + 9, 4, 6); } });
    team.forEach((a, i) => { const x = 36 + i * (w + 5); if (!tall) return card(a, x, y - (star === a.id ? 4 : 0), w, h, star === a.id); c.fillStyle = 'rgba(44,25,22,.94)'; c.fillRect(x, y, w, h); c.strokeStyle = star === a.id && !tall ? '#ffd35a' : '#7a4433'; c.lineWidth = star === a.id && !tall ? 2 : 1; c.strokeRect(x, y, w, h); c.lineWidth = 1; const p = cut(a, 'idle', 0);
      if (tall) { if (p.width) c.drawImage(p, p.width * .22, 0, p.width * .56, p.height * .5, x + 7, y + 4, 24, 22); text(a.name, x + 36, y + 14, 12, '#f9ebd1', 1, 'left'); [['체력', a.hp, '#7fcf5a', Math.round(a.hp * 140) + '/140'], ['마나', a.mana, '#5b9bff', Math.round(a.mana * 80) + '/80'], ['방벽', .3, '#8fe0d0', '14']].forEach((r, j) => { const yy = y + 32 + j * 13; text(r[0], x + 8, yy, 10, '#ecd4b6', 0, 'left'); gauge(x + 32, yy - 3, 100, 5, r[1], r[2]); text(r[3], x + w - 6, yy, 10, '#f9ebd1', 0, 'right'); }); text('소망 스킬 2/6', x + 8, y + 73, 10, '#e3c8a9', 0, 'left'); }
    });
  };
}
window.battle = scene;
})();
