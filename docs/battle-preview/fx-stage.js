// 비교 무대: 캐릭터 동작과 맞는 순간은 양쪽이 같고, 이펙트만 다르다. 옛 쪽은 교체 전 앱의 시트·크기·시간을 그대로 재생한다.
(() => {
const { clamp, lerp, eo, rnd, Px } = FX, { sin, cos, PI, floor, max, min, hypot, atan2 } = Math, { Scene, G, M, chest, W, H } = FXSCENE;
const A = '../../assets/', K = 3, cache = {}, old = 'fx/';
const img = src => { if (cache[src]) return cache[src]; const i = new Image(); i.src = A + src; return cache[src] = i; };
// 기존 시트 재생: x,y는 기준점, ax,ay는 시트 안 기준(왼쪽 위에서)
const S = (name, x, y, w, h, t0, d, o = {}) => ({ name: old + name + '.png', x, y, w, h, t0, d, ax: .5, ay: .5, rot: 0, ...o });
const body = (n, w, h, u, yf, t0, d = .32) => S(n, u.x, u.y - u.top * yf, w, h, t0, d), foot = (n, w, h, u, t0, d = .32) => S(n, u.x, u.y, w, h, t0, d, { ay: .7, back: 1 });
const blow = (id, size, fr, o) => E => { const f = E.foes[0]; return [S(`fx_atk_${id}_hit@3x`, f.x - f.front * fr, f.y - min(f.top * .5, G[id].top * .6), size, size, E.h[0], .25, o)]; };
const far = (id, w, h, hit) => ({ bolt: [`fx_atk_${id}@3x`, w, h, 46 / 48, .5], basic: E => [S(`fx_atk_${id}_hit@3x`, ...chest(E.foes[0]), hit, hit, E.h[0], .25)] });
const OLD = {
  swordsman: { basic: blow('swordsman', 46, .25), skill: E => E.h.map(t => body('fx_swordsman_edge@3x', 84, 72, E.foes[0], .5, t)) },
  giant: { basic: blow('giant', 54, .5), skill: (E, b) => E.foes.slice(0, b ? 3 : 2).map(f => foot('fx_giant_stone@3x', 64, 54, f, E.h[0])) },
  potter: { basic: blow('potter', 48, .5), skill: (E, b) => b ? [foot('fx_potter_clay@3x', 56, 32, E.u, E.h[1])] : [foot('fx_potter_clay@3x', 56, 32, E.u, E.h[0]), foot('fx_potter_clay@3x', 56, 32, E.ally, E.h[0])] },
  cook: { basic: blow('cook', 45, .5), skill: (E, b) => b ? [body('fx_cook_meal@3x', 56, 56, E.ally, .8, E.h[0])] : [body('fx_cook_meal@3x', 48, 48, E.u, .9, E.h[0], .45), body('fx_cook_meal@3x', 48, 48, E.ally, .9, E.h[0], .45)] },
  tailor: { basic: blow('tailor', 45, .5, { ax: 40 / 64, ay: 26 / 64 }), skill: E => { const [x, y] = E.cut(311, 100), a = E.ally, ex = a.x, ey = a.y - a.top * .25; return [S('fx_skill_tailor@3x', x, y, hypot(ex - x, ey - y), 16, E.h[0] - .25, .25, { ax: 0, rot: atan2(ey - y, ex - x), back: 1 }), ...[E.u, a].map(o => S('fx_skill_tailor_ward@3x', o.x, o.y, 60, 52, E.h[0], .57, { ay: 66 / 80, hold: 1 }))]; } },
  bathkeeper: { basic: blow('bathkeeper', 47, .5), skill: E => [E.u, E.ally].map(a => foot('fx_bathkeeper_steam@3x', 56, 56, a, E.h[0], .5)) },
  hunter: { basic: () => [], bolt: ['fx_hunter_arrow@3x', 48, 24, 46 / 48, 13 / 24], skill: (E, b) => E.h.map((t, i) => foot('fx_hunter_ignite@3x', 48, 48, E.foes[i ? 2 : 0], t)), sbolt: ['fx_hunter_arrow@3x', 72, 36, .8, .5] },
  witch: { basic: () => [], bolt: ['fx_witch_rune@3x', 32, 32, .5, .5, 1], skill: E => E.foes.map(f => foot('fx_witch_rift@3x', 64, 64, f, E.h[0], .36)), rings: 1 },
  dragon: { ...far('dragon', 37, 19, 33), skill(E) {
    const r = [[326, 156, 0], [293, 132, 1]].map(([x, y, i]) => S('fx_skill_dragon_inhale@3x', ...E.cut(x, y), 32, 32, E.go - .22 + i * .11, .11, { from: i * 3, cuts: 3 }));
    const [mx, my] = E.cut(237, 146), f2 = E.foes[2], y = E.foes.reduce((a, f) => a + f.y - f.top * .4, 0) / 3; r.push(S('fx_skill_dragon@3x', mx, my, hypot(f2.x - mx, y - my) + 10, 58, E.go, .59, { ax: .02, ay: 31 / 64, rot: atan2(y - my, f2.x - mx) }));
    E.foes.forEach(f => { r.push(S('fx_skill_dragon_hit@3x', f.x - 4, f.y - f.top * .42, 77, 74, E.h[0], .44, { ax: 37 / 80 })); r.push(S('fx_skill_dragon_embers@3x', f.x, f.y, 55, 44, E.h[0] + .12, .42, { ay: .78, loop: 1 })); }); return r; } },
  bard: { ...far('bard', 39, 22, 37), skill: E => [E.u, E.ally].map(a => body('fx_bard_note@3x', 48, 48, a, .7, E.h[0], .5)) },
  librarian: { ...far('librarian', 42, 22, 37), skill: (E, b) => (b ? [0, 2] : [0]).map(i => body('fx_librarian_bookmark@3x', 40, 50, E.foes[i], .95, E.h[0], .5)) },
  ferryman: { ...far('ferryman', 43, 22, 37), skill: (E, b) => E.foes.slice(0, b ? 3 : 2).map(f => foot('fx_ferryman_ripple@3x', 80, 40, f, E.h[0], .45)) },
  clockmaker: { ...far('clockmaker', 37, 22, 37), skill: E => [E.u, E.ally].map(a => foot('fx_clockmaker_gear@3x', 56, 32, a, E.h[0])) },
  guide: { ...far('guide', 40, 22, 37), skill: (E, b) => [foot('fx_guide_waymark@3x', 64, 42, E.foes[0], E.h[0], .6), ...(b ? [foot('fx_guide_waymark@3x', 48, 32, E.u, E.h[0] + .3)] : [])] },
  courier: { ...far('courier', 42, 22, 37), skill: () => [], sbolt: ['fx_courier_seal@3x', 48, 32, .8, .5] },
  rabbit: { ...far('rabbit', 39, 22, 37), skill: (E, b) => [foot('fx_rabbit_step@3x', 60, 50, E.foes[2], E.h[0]), ...(b ? [foot('fx_rabbit_step@3x', 48, 40, E.ally, E.h[0])] : [])] },
  innkeeper_key: { basic: E => { const f = E.foes[0]; return [S('fx_keeper_key_sweep@3x', E.u.x + 34, E.u.y - 64, 96, 80, E.h[0] - .1, .18), S('fx_keeper_key_hit@3x', f.x, f.y - f.top * .45, 48, 48, E.h[0], .35)]; }, skill: E => [S('fx_keeper_key_sweep@3x', E.u.x + 34, E.u.y - 64, 96, 80, E.h[0], .18), ...[E.u, E.ally].map(a => foot('fx_tailor_ward@3x', 80, 32, a, E.h[0], .59))] },
  innkeeper_lantern: { bolt: ['fx_keeper_lantern_bolt@3x', 48, 24, 39 / 48, .5], basic: E => { const f = E.foes[0]; return [S('fx_keeper_lantern_hit@3x', f.x, f.y - f.top * .45, 56, 56, E.h[0], .35)]; }, skill: E => [S('fx_keeper_lantern_charge@3x', ...E.cut(72, 123), 48, 48, E.h[0], .15), ...E.foes.map(f => S('fx_keeper_lantern_hit@3x', f.x, f.y - f.top * .45, 56, 56, E.h[0], .35))] },
};
const SYNAT = { blaze: E => E.foes[0] }, oldSyn = (n, u, t) => [S('fx_synergy_' + n, u.x, u.y - u.top * .45, 144, 144, t, .45, { back: 1 })];
const OLDCOMMON = { shard: 1, needle: 1, express: 1, meal: 1, dodge: (E) => [foot('fx_rabbit_step@3x', 48, 40, E.u, .2)], thread_ring: E => [S('fx_skill_tailor_ward@3x', E.u.x, E.u.y, 60, 52, 0, .57, { ay: 66 / 80, hold: 1 })], thread_break: E => [S('fx_skill_tailor_break@3x', E.u.x, E.u.y - E.u.top * .25, 34, 34, .2, .44)] };
// 앱의 옛 경고 표시(코드 도형)
const warnOld = (c, kind, x, y, k) => { const col = { hit: '#ff4d33', stop: '#73d9ff', spawn: '#cc80ff', shout: '#ffa633' }[kind]; c.save(); c.translate(x * K, y * K); c.scale(K, K); c.strokeStyle = col; c.fillStyle = col; c.lineWidth = 2; c.beginPath(); if (kind === 'hit') { for (let i = 0; i < 32; i++) { const o = i % 2 === 0, a = i * PI / 16; c.lineTo(cos(a) * (o ? 36 : 29), sin(a) * (o ? 16 : 12.5)); } c.closePath(); c.stroke(); c.globalAlpha = .5; c.beginPath(); c.ellipse(0, 0, 29, 12.5, 0, 0, 7); c.ellipse(0, 0, 29 * (1 - k) + .1, 12.5 * (1 - k) + .1, 0, 0, 7, true); c.fill('evenodd'); } else if (kind === 'stop') { c.ellipse(0, 0, 36, 16, 0, 0, 7); c.stroke(); c.globalAlpha = .5; c.beginPath(); c.moveTo(0, 0); for (let i = 0; i <= 24; i++) { const a = -PI / 2 + k * 2 * PI * i / 24; c.lineTo(cos(a) * 28, sin(a) * 12); } c.fill(); } else if (kind === 'spawn') { [[-36, 0], [-22, -5], [-9, 4], [6, -5], [20, 4], [36, -1]].forEach(p => c.lineTo(...p)); c.stroke(); c.globalAlpha = .5; c.beginPath(); c.ellipse(0, 0, 34, 14 * k, 0, 0, 7); c.fill(); } else { c.ellipse(0, 0, 72, 24, 0, 0, 7); c.stroke(); for (const w of [k, k * .6]) { c.beginPath(); c.ellipse(0, 0, 72 * w, 24 * w, 0, 0, 7); c.stroke(); } } c.restore(); };
const off = document.createElement('canvas'), ox = off.getContext('2d');

class Stage {
  constructor(canvas, side) { this.cv = canvas; canvas.width = W * K; canvas.height = H * K; this.x = canvas.getContext('2d'); this.side = side; this.f = new Px(W, H); this.b = new Px(W, H); }
  set(id, mode) { this.s = new Scene(id, mode); this.id = id; this.mode = mode; this.p = this.s.p; this.dur = this.s.dur; this.mir = !!this.p.mir; }
  // 멈칫: 맞는 순간 시간을 잠깐 세운다 (새 쪽만)
  warp(T) { if (this.side === 'old') return T; let a = 0; for (let i = 0; i < this.p.h.length; i++) { const s = this.p.stop[i] || 0, at = this.p.h[i] + .02 + a; if (T <= at) break; if (T < at + s) return this.p.h[i] + .02; a += s; } return T - a; }
  sprite(u, cut, x, y, tint, ta, alpha = 1) {
    const c = this.x, im = img((u.mon ? 'monsters/' : 'characters/') + (u.dir || u.id) + '/cuts/' + cut + '.png'); if (!im.naturalWidth) return; const h = u.h, w = u.h * u.w / u.fh; let src = im;
    if (tint) { off.width = Math.ceil(w * K); off.height = Math.ceil(h * K); ox.imageSmoothingEnabled = false; ox.drawImage(im, 0, 0, off.width, off.height); ox.globalCompositeOperation = 'source-atop'; ox.globalAlpha = ta; ox.fillStyle = tint; ox.fillRect(0, 0, off.width, off.height); ox.globalAlpha = 1; ox.globalCompositeOperation = 'source-over'; src = off; }
    c.save(); c.globalAlpha = alpha; c.translate((this.mir ? W - x : x) * K, y * K); if (u.mon) c.scale(-1, 1); c.drawImage(src, -w / 2 * K, -h * u.anchor * K, w * K, h * K); c.restore();
  }
  shadow(u, x, y) { const c = this.x; c.fillStyle = 'rgba(8,5,14,.38)'; c.beginPath(); c.ellipse((this.mir ? W - x : x) * K, y * K, min(u.front, 60) * 1.05 * K, (u.front > 40 ? 8 : 5.5) * K, 0, 0, 7); c.fill(); }
  sheet(s, t) { const q = t - s.t0; if (q < 0 || (!s.loop && !s.hold && q >= s.d)) return; const im = img(s.name); if (!im.naturalWidth) return; const cw = im.naturalWidth / 6, n = s.cuts || 6, i = (s.from || 0) + (s.hold ? min(5, floor(q / s.d * 6)) : floor(q / s.d * n) % n), c = this.x; c.save(); c.translate(s.x * K, s.y * K); c.rotate(s.rot); c.drawImage(im, i * cw, 0, cw, im.naturalHeight, -s.w * s.ax * K, -s.h * s.ay * K, s.w * K, s.h * K); c.restore(); }
  fx(px) { const c = this.x; px.flush(); c.save(); if (this.mir) { c.translate(W * K, 0); c.scale(-1, 1); } c.drawImage(px.c, 0, 0, W * K, H * K); c.restore(); }
  draw(T, bg) {
    const c = this.x, s = this.s, p = this.p, t = this.warp(T), fresh = this.side === 'new', u = s.u, still = p.syn || p.common, mv = still ? { ...s.home, hop: 0, cut: 'idle_' + (floor(t * 2.4) & 1) } : s.mover(t);
    u.x = mv.x; u.y = mv.y; const tints = new Map(), ghosts = [], warns = []; let dim = 0; this.f.clear(); this.b.clear();
    const E = s.env(t, this.f, this.b, null, { dim: (a, b, v) => { const k = min(clamp((t - a) / .12), clamp((b - t) / .25)); dim = max(dim, v * k); }, ghost: (d, col, a) => ghosts.push([s.mover(t - d), col, a]), tint: (a, col, v) => tints.set(a, [col, v]) });
    let olds = []; const o = OLD[this.id];
    if (fresh) s.run(E); else if (p.syn) olds = oldSyn(this.id, (SYNAT[this.id] || (e => e.u))(E), E.h[0]); else if (p.common) { const v = OLDCOMMON[this.id]; olds = v === 1 ? oldSyn(this.id, E.u, .2) : v ? v(E) : []; } else if (o) olds = this.mode === 'basic' ? o.basic(E) : o.skill(E, this.mode === 'bond');
    if (!fresh && p.boss && this.mode !== 'basic') { const part = E.part; E.part = (n, x, y, q) => { if (n.startsWith('warn_') && t < p.h[0]) warns.push([n.slice(5), x, y]); }; this.f.mute = this.b.mute = true; s.run(E); this.f.mute = this.b.mute = false; E.part = part; dim = 0; ghosts.length = 0; }
    c.setTransform(1, 0, 0, 1, 0, 0); c.imageSmoothingEnabled = false; c.fillStyle = '#1b1420'; c.fillRect(0, 0, W * K, H * K);
    let sh = 0; if (fresh && p.push) p.h.forEach((h, i) => { let a = 0; for (let j = 0; j < i; j++) a += p.stop[j] || 0; const q = T - h - a; if (q > 0 && q < .34) sh += p.push * (i && !p.gap ? 1.25 : 1) * (1 - q / .34) ** 2; });
    if (!fresh && ((this.id === 'giant' && this.mode !== 'basic') || (p.boss && this.mode !== 'basic'))) { const q = t - p.h[0]; if (q > 0 && q < .25) sh = 5 * (1 - q / .25); }
    if (sh) { const n = floor(T * 40); c.translate(Math.round((rnd(n, 1) - .5) * sh * 2) * 2, Math.round((rnd(n, 2) - .5) * sh * 1.4) * 2); }
    const B = img('backgrounds/battle_' + bg + '.png'); if (B.naturalWidth) { const w = 470 * K, h = w * B.naturalHeight / B.naturalWidth; c.drawImage(B, -45 * K, H * K - h + 6 * K, w, h); }
    if (dim) { c.fillStyle = `rgba(10,5,18,${dim})`; c.fillRect(-60, -60, W * K + 120, H * K + 120); }
    if (fresh) this.fx(this.b); olds.filter(z => z.back).forEach(z => this.sheet(z, t)); warns.forEach(([k, x, y]) => warnOld(c, k, this.mir ? W - x : x, y, clamp(t / p.h[0])));
    for (const [m, col, a] of ghosts.reverse()) this.sprite(u, m.cut, m.x, m.y - m.hop, col, .92, a);
    const all = [...s.team, ...s.foes].sort((a, b) => a.y - b.y);
    for (const a of all) {
      let x = a.x, y = a.y, hop = 0, cut = 'idle_' + (floor(t * 2.2 + a.x) & 1), tint = tints.get(a);
      if (a === u && !still) { cut = mv.cut; hop = mv.hop; }
      if (a.foe) { const i = s.foes.indexOf(a); p.hitFoes.forEach((l, j) => { const q = t - p.h[j]; if (!l.includes(i) || q < 0) return; if (q < .24) cut = 'hit_' + (q > .12 ? 1 : 0); if (fresh) { x += 7 * (1 - eo(q / .3)) * (q < .3 ? 1 : 0); if (q < .055) tint = ['#ffffff', .85]; else if (q < .11) tint = ['#ffe2b0', .4]; } });
        if (p.freeze && p.freeze.includes(i)) { const q = t - p.h[0]; if (q > 0 && q < .95) { cut = 'hit_0'; tint = ['#9fe4ff', (fresh && q < .07 ? .9 : .5) * (1 - clamp((q - .7) / .25))]; } }
        const dead = this.id === 'blaze' ? i === 0 && p.h[0] : p.kill ? i === 0 && p.kill : (this.id === 'poof' || this.id === 'boss_down') && i === 0 ? .2 : 0; if (dead && t > dead) { const q = t - dead; if (q > .5) continue; cut = 'down_' + min(3, floor(q / .1)); } if (p.syn === 'blaze' && i && t > p.h[0] + .36 && t < p.h[0] + .6) cut = 'hit_0'; }
      if (this.id === 'fallen' && a === u && t > .2) cut = 'down_' + min(3, floor((t - .2) / .12));
      if (this.id === 'cook' && this.mode === 'bond' && a === s.ally) { const q = t - p.h[0]; if (q < 0) cut = t < .15 ? 'idle_0' : 'down_' + min(1, floor((t - .15) / .12)); else if (q < .3) cut = 'down_1'; else if (fresh && q < .55) tint = ['#ffe27c', .5 * (1 - (q - .3) / .25)]; }
      this.shadow(a, x, y); this.sprite(a, cut, x, y - hop, tint && tint[0], tint && tint[1]);
    }
    if (fresh) this.fx(this.f);
    else { olds.filter(z => !z.back).forEach(z => this.sheet(z, t)); const bl = o && (this.mode === 'basic' ? o.bolt : o.sbolt), plain = !o && p.rel !== undefined;
      if (bl || plain) p.h.forEach((h, i) => { const q = E.shot(i); if (!q.on) return; const first = this.id === 'hunter' || this.id === 'witch' || this.mode !== 'basic' ? [u.x + 24, u.y - u.top * .55] : [q.x0, q.y0], e = chest(s.foes[(p.to || [0])[i]]), r = p.rel + (p.gap || 0) * i, k = (t - r) / (h - r), X = lerp(first[0], e[0], k), Y = lerp(first[1], e[1], k); if (plain) { c.fillStyle = '#80e699'; c.beginPath(); c.arc((this.mir ? W - X : X) * K, Y * K, 4 * K, 0, 7); c.fill(); return; } this.sheet(S(bl[0], X, Y, bl[1], bl[2], floor(t / .3) * .3, .3001, { ax: bl[3], ay: bl[4], rot: bl[5] ? 0 : atan2(e[1] - first[1], e[0] - first[0]) }), t); });
      if (o && o.rings && this.mode !== 'basic') p.h.forEach(h => { const q = (t - h) / .3; if (q < 0 || q > 1) return; const f = s.foes[0]; c.strokeStyle = `rgba(178,128,255,${1 - q})`; c.lineWidth = 2 * K; c.beginPath(); c.arc(f.x * K, (f.y - 30) * K, 150 * (1 + .2 * q) * K, 0, 7); c.stroke(); }); }
  }
}
// 장면 하나에 필요한 그림만 읽는다
function load(id, mode, bg) { const s = new Scene(id, mode), l = [`backgrounds/battle_${bg}.png`], add = (u, names) => names.forEach(n => l.push(`${u.mon ? 'monsters' : 'characters'}/${u.dir || u.id}/cuts/${n}.png`)), seq = (n, k) => Array.from({ length: k }, (_, i) => n + '_' + i);
  for (const u of [...s.team, ...s.foes]) { add(u, [...seq('idle', 2), ...seq('hit', 2)]); if (u === s.u) { add(u, [...seq(u.atk || 'attack', 4), ...seq('walk', u.id.startsWith('slime') ? 3 : 4)]); if (s.p.pose && s.p.pose !== 'attack') add(u, seq(s.p.pose, s.p.pose === 'howl' ? 2 : 4)); if (s.p.breath) add(u, ['breath_2']); } if (['blaze', 'poof', 'boss_down', 'guide', 'fallen', 'cook'].includes(id)) add(u, seq('down', u.id === 'slime' ? 3 : 4)); }
  return Promise.all(l.map(n => { const i = img(n); return i.complete && i.naturalWidth ? 0 : i.decode().catch(() => console.error('그림을 못 읽음: ' + i.src)); })); }
const OLDFX = ['atk_swordsman_hit', 'swordsman_edge', 'atk_giant_hit', 'giant_stone', 'atk_potter_hit', 'potter_clay', 'atk_cook_hit', 'cook_meal', 'hunter_arrow', 'hunter_ignite', 'witch_rune', 'witch_rift', 'atk_dragon', 'atk_dragon_hit', 'skill_dragon', 'skill_dragon_hit', 'skill_dragon_inhale', 'skill_dragon_embers', 'atk_bard', 'atk_bard_hit', 'bard_note', 'atk_tailor_hit', 'skill_tailor', 'skill_tailor_ward', 'skill_tailor_break', 'atk_bathkeeper_hit', 'bathkeeper_steam', 'atk_librarian', 'atk_librarian_hit', 'librarian_bookmark', 'atk_ferryman', 'atk_ferryman_hit', 'ferryman_ripple', 'atk_clockmaker', 'atk_clockmaker_hit', 'clockmaker_gear', 'atk_guide', 'atk_guide_hit', 'guide_waymark', 'atk_courier', 'atk_courier_hit', 'courier_seal', 'atk_rabbit', 'atk_rabbit_hit', 'rabbit_step', 'keeper_key_sweep', 'keeper_key_hit', 'keeper_lantern_bolt', 'keeper_lantern_hit', 'keeper_lantern_charge', 'tailor_ward'].map(n => `fx_${n}@3x`).concat(['blaze', 'bastion', 'dash', 'warmth', 'shard', 'needle', 'express', 'meal'].map(n => 'fx_synergy_' + n));
const preload = () => Promise.all(OLDFX.map(n => img(old + n + '.png').decode().catch(() => console.error('그림을 못 읽음: ' + n))));
window.FXSTAGE = { Stage, preload, load, W, H, OLDFX };
})();
