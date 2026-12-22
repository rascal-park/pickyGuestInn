// 비교 무대: 캐릭터 동작과 맞는 순간은 양쪽이 같고, 이펙트만 다르다.
(() => {
const { clamp, lerp, eo, io, rnd, Px } = FX, { sin, cos, PI, floor, abs, max, min, hypot, atan2 } = Math;
const A = '../../assets/', W = 380, H = 200, K = 3, cache = {};
const img = src => cache[src] || (cache[src] = Object.assign(new Image(), { src: A + src }));
const guest = (w, fh, key, anchor, extra) => ({ w, fh, h: 96 * (extra.s || 1) * fh / key, anchor, top: 96 * (extra.s || 1), front: 22, ...extra });
const G = {
  swordsman: guest(504, 461, 449, .991, {}), giant: guest(504, 492, 480, .992, { s: 1.2, front: 27 }), potter: guest(430, 416, 408, .99, {}), cook: guest(471, 420, 412, .99, {}),
  hunter: { w: 305, fh: 292, h: 100, anchor: .983, top: 97, front: 20 }, witch: { w: 322, fh: 301, h: 104, anchor: .987, top: 101, front: 20 },
  dragon: guest(471, 465, 449, .991, { s: 1.05 }), bard: guest(455, 453, 438, .991, {}),
};
const M = { orc: { w: 512, fh: 512, h: 122.9, anchor: .963, top: 95, front: 26 }, skeleton: { w: 512, fh: 512, h: 122.9, anchor: .963, top: 99, front: 22 }, slime: { w: 276, fh: 259, h: 62, anchor: .985, top: 58, front: 24 } };
const spec = id => G[id] || M[id], unit = (id, x, y, foe) => ({ id, x, y, foe, ...spec(id) });
const FOES = () => [unit('orc', 250, 162, 1), unit('slime', 303, 182, 1), unit('skeleton', 334, 154, 1)];
const chest = f => [f.x + (f.foe ? -14 : 14), f.y - f.top * .5];
const MUZ = { dragon: [365, 77], bard: [305, 234] };
// 기존 시트 재생: x,y는 기준점, ax,ay는 시트 안 기준(왼쪽 위에서)
const S = (name, x, y, w, h, t0, d, o = {}) => ({ name: 'fx/' + name + '.png', x, y, w, h, t0, d, ax: .5, ay: .5, rot: 0, ...o });
const body = (n, w, h, u, yf, t0, d = .32) => S(n, u.x, u.y - u.top * yf, w, h, t0, d), foot = (n, w, h, u, t0, d = .32) => S(n, u.x, u.y, w, h, t0, d, { ay: .7, back: 1 });
const blow = (id, size, fr) => (E, t0) => { const f = E.foes[0]; return [S(`fx_atk_${id}_hit@3x`, f.x - f.front * fr, f.y - min(f.top * .5, G[id].top * .6), size, size, t0, .25)]; };
const OLD = {
  swordsman: { basic: E => blow('swordsman', 46, .25)(E, E.h[0]), skill: E => E.h.map(t => body('fx_swordsman_edge@3x', 84, 72, E.foes[0], .5, t)) },
  giant: { basic: E => blow('giant', 54, .5)(E, E.h[0]), skill: (E, b) => E.foes.slice(0, b ? 3 : 2).map(f => foot('fx_giant_stone@3x', 64, 54, f, E.h[0])) },
  potter: { basic: E => blow('potter', 48, .5)(E, E.h[0]), skill: (E, b) => b ? [foot('fx_potter_clay@3x', 56, 32, E.u, E.h[1])] : [foot('fx_potter_clay@3x', 56, 32, E.u, E.h[0]), foot('fx_potter_clay@3x', 56, 32, E.ally, E.h[0])] },
  cook: { basic: E => blow('cook', 45, .5)(E, E.h[0]), skill: (E, b) => b ? [body('fx_cook_meal@3x', 56, 56, E.ally, .8, E.h[0])] : [body('fx_cook_meal@3x', 48, 48, E.u, .9, E.h[0], .45), body('fx_cook_meal@3x', 48, 48, E.ally, .9, E.h[0], .45)] },
  hunter: { basic: () => [], bolt: ['fx_hunter_arrow@3x', 48, 24, 46 / 48, 13 / 24], skill: (E, b) => E.h.map((t, i) => foot('fx_hunter_ignite@3x', 48, 48, E.foes[i ? 2 : 0], t)), sbolt: ['fx_hunter_arrow@3x', 72, 36, .8, .5] },
  witch: { basic: () => [], bolt: ['fx_witch_rune@3x', 32, 32, .5, .5, 1], skill: E => E.foes.map(f => foot('fx_witch_rift@3x', 64, 64, f, E.h[0], .36)), rings: 1 },
  dragon: { bolt: ['fx_atk_dragon@3x', 37, 19, 46 / 48, .5], basic: E => [S('fx_atk_dragon_hit@3x', ...chest(E.foes[0]), 33, 33, E.h[0], .25)], skill(E) {
    const r = [[326, 156, 0], [293, 132, 1]].map(([x, y, i]) => S('fx_skill_dragon_inhale@3x', ...E.cut(x, y), 32, 32, E.go - .22 + i * .11, .11, { from: i * 3, cuts: 3 }));
    const [mx, my] = E.cut(237, 146), far = E.foes[2], y = E.foes.reduce((a, f) => a + f.y - f.top * .4, 0) / 3; r.push(S('fx_skill_dragon@3x', mx, my, hypot(far.x - mx, y - my) + 10, 58, E.go, .59, { ax: .02, ay: 31 / 64, rot: atan2(y - my, far.x - mx) }));
    E.foes.forEach(f => { r.push(S('fx_skill_dragon_hit@3x', f.x - 4, f.y - f.top * .42, 77, 74, E.h[0], .44, { ax: 37 / 80 })); r.push(S('fx_skill_dragon_embers@3x', f.x, f.y, 55, 44, E.h[0] + .12, .42, { ay: .78, loop: 1 })); }); return r; } },
  bard: { bolt: ['fx_atk_bard@3x', 39, 22, 46 / 48, .5], basic: E => [S('fx_atk_bard_hit@3x', ...chest(E.foes[0]), 37, 37, E.h[0], .25)], skill: E => [E.u, E.ally].map(a => body('fx_bard_note@3x', 48, 48, a, .7, E.h[0], .5)) },
};
const oldSyn = (n, at) => E => { const u = at(E); return [S('fx_synergy_' + n, u.x, u.y - u.top * .45, 144, 144, E.h[0], .45, { back: 1 })]; };
const SYNOLD = { blaze: oldSyn('blaze', E => E.foes[0]), bastion: oldSyn('bastion', E => E.u), dash: oldSyn('dash', E => E.u), warmth: oldSyn('warmth', E => E.u) };
const RANGED = { hunter: 1, witch: 1, dragon: 1, bard: 1 };
// 장면표: h = 맞는 시각, dash = 달려가는 근접, stop = 새 쪽 멈칫, push = 새 쪽 흔들림
function plan(id, mode) {
  if (FXNEW.SYN[id]) return { syn: id, dur: 2, h: [id === 'blaze' ? .5 : .3], hitFoes: id === 'blaze' ? [[0]] : [], stop: id === 'blaze' ? [.1] : [], push: id === 'blaze' ? 7 : id === 'bastion' ? 2 : 0 };
  const b = mode === 'bond', sk = mode !== 'basic';
  if (!sk) { if (RANGED[id]) return { cast: .14, rel: .32, speed: 520, dur: 1.45, hitFoes: [[0]], stop: [.04], push: 2 }; return { dash: 1, h: [.54], dur: 1.55, hitFoes: [[0]], stop: [id === 'giant' ? .08 : .05], push: id === 'giant' ? 5 : 2.5 }; }
  return { swordsman: { dash: 1, h: b ? [.72, 1.08] : [.72], dur: b ? 2.1 : 1.8, hitFoes: [[0], [0]], stop: [.09, .13], push: 6 }, giant: { cast: .24, h: [.52], dur: b ? 2.3 : 1.9, hitFoes: [b ? [0, 1, 2] : [0, 1]], stop: [.12], push: b ? 10 : 7 },
    potter: { cast: .1, h: b ? [0, .5] : [.34], dur: b ? 2.3 : 1.9, stop: b ? [0, .06] : [], push: b ? 4 : 0 }, cook: { cast: .1, h: [b ? .45 : .36], dur: 1.9, push: 0 },
    hunter: { cast: .3, rel: .48, speed: 760, dur: b ? 2.3 : 2.1, hitFoes: b ? [[0], [2]] : [[0]], stop: [.08, .06], push: 6 }, witch: { cast: .12, h: b ? [.56, .98] : [.56], dur: b ? 2.3 : 1.9, hitFoes: [[0, 1, 2], [0, 1, 2]], stop: [.1, .13], push: b ? 9 : 7 },
    dragon: { breath: 1, go: .38, h: [.66], dur: b ? 2.4 : 2, hitFoes: [[0, 1, 2]], stop: [.06], push: 5 }, bard: { cast: .14, h: [.34], dur: b ? 2 : 1.8, push: 0 } }[id];
}
const off = document.createElement('canvas'), ox = off.getContext('2d');

class Stage {
  constructor(canvas, side) { this.cv = canvas; canvas.width = W * K; canvas.height = H * K; this.x = canvas.getContext('2d'); this.side = side; this.f = new Px(W, H); this.b = new Px(W, H); }
  set(id, mode) {
    this.id = id; this.mode = mode; const p = this.p = { stop: [], push: 0, hitFoes: [], ...plan(id, mode) };
    if (p.syn) { this.team = { blaze: ['dragon', 'hunter', 'witch'], bastion: ['giant', 'potter', 'swordsman'], dash: ['bard', 'hunter', 'swordsman'], warmth: ['cook', 'witch', 'giant'] }[id].map((g, i) => unit(g, [162, 42, 100][i], [158, 152, 184][i])); this.u = this.team[0]; this.ally = this.team[1]; }
    else { this.u = unit(id, p.dash ? 84 : 98, 166); this.ally = unit(id === 'hunter' ? 'cook' : 'hunter', 38, 152); this.team = [this.u, this.ally]; }
    this.foes = FOES(); this.home = { x: this.u.x, y: this.u.y }; if (p.rel !== undefined) { const a = this.arcs(); p.h = (this.mode === 'bond' ? [0, 2] : [0]).map(i => p.rel + hypot(chest(this.foes[i])[0] - a[0], chest(this.foes[i])[1] - a[1]) / p.speed); }
    this.dur = p.dur; p.hitFoes = p.hitFoes.slice(0, p.h.length);
  }
  cutAt(u, cx, cy) { const s = u.h / u.fh; return [u.x + (cx - u.w / 2) * s, u.y + (cy - u.fh * u.anchor) * s]; }
  arcs() { const m = MUZ[this.id]; if (this.id === 'hunter') return this.cutAt(this.u, 262, 92); if (this.id === 'witch') return this.cutAt(this.u, 262, 105); return m ? this.cutAt(this.u, ...m) : [this.u.x + 24, this.u.y - this.u.top * .55]; }
  // 멈칫: 맞는 순간 시간을 잠깐 세운다 (새 쪽만)
  warp(T) { if (this.side === 'old') return T; let a = 0; for (let i = 0; i < this.p.h.length; i++) { const s = this.p.stop[i] || 0, at = this.p.h[i] + .02 + a; if (T <= at) break; if (T < at + s) return this.p.h[i] + .02; a += s; } return T - a; }
  mover(t) { // 시전자 자리와 컷
    const p = this.p, u = this.u, o = { x: this.home.x, y: this.home.y, hop: 0, cut: 'idle_' + (floor(t * 2.4) & 1) }, atk = (s, fps = 12) => { const i = floor((t - s) * fps); return i >= 0 && i < 4 ? 'attack_' + i : null; };
    if (p.dash) { const f = this.foes[0], to = { x: f.x - f.front - u.front - 2, y: f.y + 4 }, s = p.h[0] - .34, last = p.h[p.h.length - 1], bk = last + .12;
      if (t >= s && t < s + .24) { const e = 1 - (1 - (t - s) / .24) ** 2; o.x = lerp(o.x, to.x, e); o.y = lerp(o.y, to.y, e); o.cut = 'walk_' + (floor((t - s) * 14) & 3); } else if (t >= s + .24 && t < bk) { o.x = to.x; o.y = to.y; } else if (t >= bk) { const k = clamp((t - bk) / .24), e = io(k); o.x = lerp(to.x, o.x, e); o.y = lerp(to.y, o.y, e); o.hop = sin(k * PI) * 12; }
      for (const h of p.h) { const c = atk(h - .18); if (c && t < bk + .06) o.cut = c; } }
    else if (p.breath) { const q = t - (p.go - .22); if (q >= 0 && q < .82) o.cut = q < .11 ? 'attack_0' : q < .22 ? 'attack_1' : q < .7 ? 'breath_2' : 'attack_3'; }
    else if (p.cast !== undefined) { const c = this.id === 'potter' && this.mode === 'bond' ? null : atk(p.cast, 1 / .09); if (c) o.cut = c; if (this.id === 'potter' && this.mode === 'bond' && t > p.h[1] && t < p.h[1] + .25) o.cut = 'hit_' + (t > p.h[1] + .1 ? 1 : 0); if ((this.id === 'bard' || this.id === 'potter') && this.mode === 'skill' && t > p.cast + .27 && t < p.cast + .75) o.cut = 'attack_2'; }
    return o;
  }
  sprite(u, cut, x, y, tint, ta, alpha = 1) {
    const c = this.x, im = img((u.foe ? 'monsters/' : 'characters/') + u.id + '/cuts/' + cut + '.png'); if (!im.naturalWidth) return; const h = u.h, w = u.h * u.w / u.fh; let src = im;
    if (tint) { off.width = Math.ceil(w * K); off.height = Math.ceil(h * K); ox.imageSmoothingEnabled = false; ox.drawImage(im, 0, 0, off.width, off.height); ox.globalCompositeOperation = 'source-atop'; ox.globalAlpha = ta; ox.fillStyle = tint; ox.fillRect(0, 0, off.width, off.height); ox.globalAlpha = 1; ox.globalCompositeOperation = 'source-over'; src = off; }
    c.save(); c.globalAlpha = alpha; c.translate(x * K, y * K); if (u.foe) c.scale(-1, 1); c.drawImage(src, -w / 2 * K, -h * u.anchor * K, w * K, h * K); c.restore();
  }
  shadow(u, x, y, hop) { const c = this.x; c.fillStyle = 'rgba(8,5,14,.38)'; c.beginPath(); c.ellipse(x * K, (y + hop) * K, u.front * 1.05 * K, 5.5 * K, 0, 0, 7); c.fill(); }
  sheet(s, t) { const q = t - s.t0; if (q < 0 || (!s.loop && q >= s.d)) return; const im = img(s.name); if (!im.naturalWidth) return; const cw = im.naturalWidth / 6, n = s.cuts || 6, i = (s.from || 0) + floor(q / s.d * n) % n, c = this.x; c.save(); c.translate(s.x * K, s.y * K); c.rotate(s.rot); c.drawImage(im, i * cw, 0, cw, im.naturalHeight, -s.w * s.ax * K, -s.h * s.ay * K, s.w * K, s.h * K); c.restore(); }
  draw(T, bg) {
    const c = this.x, p = this.p, t = this.warp(T), fresh = this.side === 'new', u = this.u, mv = p.syn ? { ...this.home, hop: 0, cut: 'idle_' + (floor(t * 2.4) & 1) } : this.mover(t);
    u.x = mv.x; u.y = mv.y; const tints = new Map(), ghosts = []; let dim = 0; this.f.clear(); this.b.clear();
    const E = { g: this.f, b: this.b, t, u, home: this.home, foes: this.foes, ally: this.ally, team: this.team, h: p.h, rel: p.rel, go: p.go, chest: (f) => chest(f), head: a => [a.x + (a.foe ? -4 : 2), a.y - a.top - 3],
      cut: (x, y) => this.cutAt(u, x, y), dim: (a, b, v) => { const k = min(clamp((t - a) / .12), clamp((b - t) / .25)); dim = max(dim, v * k); }, ghost: (d, col, a) => { const m = this.mover(t - d); ghosts.push([m, col, a]); }, tintUnit: (a, col, v) => tints.set(a, [col, v]),
      shot: (i, end) => { const [x0, y0] = this.arcs(), [x1, y1] = chest(this.foes[i ? 2 : 0]), h = p.h[i], k = (t - p.rel) / (h - p.rel), ang = atan2(y1 - y0, x1 - x0); return { x0, y0, x: lerp(x0, x1, k), y: lerp(y0, y1, k), ang, on: k >= 0 && t < (end || h) }; } };
    let olds = [];
    if (fresh) (p.syn ? FXNEW.SYN[p.syn](E) : this.mode === 'basic' ? FXNEW.NEW[this.id].basic(E) : FXNEW.NEW[this.id].skill(E, this.mode === 'bond')); else olds = p.syn ? SYNOLD[p.syn](E) : this.mode === 'basic' ? OLD[this.id].basic(E) : OLD[this.id].skill(E, this.mode === 'bond');
    c.setTransform(1, 0, 0, 1, 0, 0); c.imageSmoothingEnabled = false; c.fillStyle = '#1b1420'; c.fillRect(0, 0, W * K, H * K);
    let sh = 0; if (fresh && p.push) p.h.forEach((h, i) => { let a = 0; for (let j = 0; j < i; j++) a += p.stop[j] || 0; const q = T - h - a; if (q > 0 && q < .34) sh += p.push * (i ? 1.25 : 1) * (1 - q / .34) ** 2; });
    if (!fresh && this.id === 'giant' && this.mode !== 'basic') { const q = t - p.h[0]; if (q > 0 && q < .25) sh = 5 * (1 - q / .25); }
    if (sh) { const n = floor(T * 40); c.translate(Math.round((rnd(n, 1) - .5) * sh * 2) * 2, Math.round((rnd(n, 2) - .5) * sh * 1.4) * 2); }
    const B = img('backgrounds/battle_' + bg + '.png'); if (B.naturalWidth) { const w = 470 * K, h = w * B.naturalHeight / B.naturalWidth; c.drawImage(B, -45 * K, H * K - h + 6 * K, w, h); }
    if (dim) { c.fillStyle = `rgba(10,5,18,${dim})`; c.fillRect(-60, -60, W * K + 120, H * K + 120); }
    this.b.flush(); c.drawImage(this.b.c, 0, 0, W * K, H * K); olds.filter(s => s.back).forEach(s => this.sheet(s, t));
    for (const [m, col, a] of ghosts.reverse()) this.sprite(u, m.cut, m.x, m.y - m.hop, col, .92, a);
    const all = [...this.team, ...this.foes].sort((a, b) => a.y - b.y);
    for (const a of all) {
      let x = a.x, y = a.y, hop = 0, cut = 'idle_' + (floor(t * 2.2 + a.x) & 1), tint = tints.get(a);
      if (a === u && !p.syn) { cut = mv.cut; hop = mv.hop; }
      if (a.foe) { const i = this.foes.indexOf(a); p.hitFoes.forEach((l, j) => { const q = t - p.h[j]; if (!l.includes(i) || q < 0) return; if (q < .24) cut = 'hit_' + (q > .12 ? 1 : 0); if (fresh) { x += 7 * (1 - eo(q / .3)) * (q < .3 ? 1 : 0); if (q < .055) tint = ['#ffffff', .85]; else if (q < .11) tint = ['#ffe2b0', .4]; } }); if (p.syn === 'blaze' && i === 0 && t > p.h[0]) { const q = t - p.h[0]; if (q > .5) continue; cut = 'down_' + min(3, floor(q / .1)); } if (p.syn === 'blaze' && i && t > p.h[0] + .36 && t < p.h[0] + .6) cut = 'hit_0'; }
      if (this.id === 'cook' && this.mode === 'bond' && a === this.ally) { const q = t - p.h[0]; if (q < 0) cut = t < .15 ? 'idle_0' : 'down_' + min(1, floor((t - .15) / .12)); else if (q < .3) cut = 'down_1'; else if (fresh && q < .55) tint = ['#ffe27c', .5 * (1 - (q - .3) / .25)]; }
      this.shadow(a, x, y, 0); this.sprite(a, cut, x, y - hop, tint && tint[0], tint && tint[1]);
    }
    if (fresh) { this.f.flush(); c.drawImage(this.f.c, 0, 0, W * K, H * K); }
    else { olds.filter(s => !s.back).forEach(s => this.sheet(s, t)); const o = OLD[this.id], bl = o && (this.mode === 'basic' ? o.bolt : o.sbolt);
      if (bl) p.h.forEach((h, i) => { const s = E.shot(i); if (!s.on) return; const start = this.id === 'hunter' || this.id === 'witch' ? [u.x + 24, u.y - u.top * .55] : [s.x0, s.y0], e = chest(this.foes[i ? 2 : 0]), k = (t - p.rel) / (h - p.rel); this.sheet(S(bl[0], lerp(start[0], e[0], k), lerp(start[1], e[1], k), bl[1], bl[2], floor(t / .3) * .3, .3001, { ax: bl[3], ay: bl[4], rot: bl[5] ? 0 : atan2(e[1] - start[1], e[0] - start[0]) }), t); });
      if (o && o.rings && this.mode !== 'basic') p.h.forEach(h => { const q = (t - h) / .3; if (q < 0 || q > 1) return; const f = this.foes[0]; c.strokeStyle = `rgba(178,128,255,${1 - q})`; c.lineWidth = 2 * K; c.beginPath(); c.arc(f.x * K, (f.y - 30) * K, 150 * (1 + .2 * q) * K, 0, 7); c.stroke(); }); }
  }
}
function preload() { const l = [], add = s => l.push(img(s)); for (const id in G) for (const [c, n] of [['idle', 2], ['walk', 4], ['attack', 4], ['hit', 2], ['down', 4]]) for (let i = 0; i < n; i++) add(`characters/${id}/cuts/${c}_${i}.png`); add('characters/dragon/cuts/breath_2.png');
  for (const id in M) for (const [c, n] of [['idle', 2], ['hit', 2], ['down', id === 'slime' ? 3 : 4]]) for (let i = 0; i < n; i++) add(`monsters/${id}/cuts/${c}_${i}.png`); for (const b of ['graveyard', 'slime', 'plains']) add(`backgrounds/battle_${b}.png`);
  ['atk_swordsman_hit', 'swordsman_edge', 'atk_giant_hit', 'giant_stone', 'atk_potter_hit', 'potter_clay', 'atk_cook_hit', 'cook_meal', 'hunter_arrow', 'hunter_ignite', 'witch_rune', 'witch_rift', 'atk_dragon', 'atk_dragon_hit', 'skill_dragon', 'skill_dragon_hit', 'skill_dragon_inhale', 'skill_dragon_embers', 'atk_bard', 'atk_bard_hit', 'bard_note'].forEach(n => add(`fx/fx_${n}@3x.png`)); ['blaze', 'bastion', 'dash', 'warmth'].forEach(n => add(`fx/fx_synergy_${n}.png`));
  return Promise.all(l.map(i => i.decode().catch(() => { console.error('그림을 못 읽음: ' + i.src); }))); }
window.FXSTAGE = { Stage, preload, W, H };
})();
