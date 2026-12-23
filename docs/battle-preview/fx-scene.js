// 장면 계산: 누가 어디 서서 언제 때리는지. 비교 페이지(fx-stage.js)와 앱 시트 굽기(tools/art/bake_fx.js)가 함께 쓴다. 화면(DOM)을 쓰지 않는다.
(() => {
const { clamp, lerp, eo, io, Px } = FX, { sin, cos, PI, floor, max, min, hypot, atan2 } = Math;
const W = 380, H = 200;
const guest = (w, fh, key, anchor, s = 1) => ({ w, fh, h: 96 * s * fh / key, anchor, top: 96 * s, front: 22 * (s > 1.1 ? 1.2 : 1) });
const G = {
  swordsman: guest(504, 461, 449, .991), giant: guest(504, 492, 480, .992, 1.2), potter: guest(430, 416, 408, .99), cook: guest(471, 420, 412, .99),
  tailor: { w: 354, fh: 284, h: 92, anchor: .986, top: 90, front: 22 }, bathkeeper: guest(460, 425, 410, .991),
  hunter: { w: 305, fh: 292, h: 100, anchor: .983, top: 97, front: 20 }, witch: { w: 322, fh: 301, h: 104, anchor: .987, top: 101, front: 20 }, dragon: guest(471, 465, 449, .991, 1.05), bard: guest(455, 453, 438, .991),
  librarian: guest(455, 428, 420, .991), ferryman: guest(463, 478, 470, .992), clockmaker: guest(425, 417, 396, .99), guide: guest(504, 431, 420, .991), courier: guest(439, 416, 408, .99, .95), rabbit: guest(388, 409, 401, .99, .85),
  innkeeper_key: { w: 293, fh: 289, h: 96, anchor: .986, top: 94, front: 20, dir: 'innkeeper', atk: 'attack_key' }, innkeeper_lantern: { w: 293, fh: 289, h: 96, anchor: .986, top: 94, front: 20, dir: 'innkeeper', atk: 'attack_lantern' },
};
// MonsterArt.swift의 화면 높이(frame)와 보이는 키(body)
const MF = { abyss_being: [204.8, 126.4], ant: [155.2, 60], ant_queen: [204.8, 111.6], ant_soldier: [170.7, 60], ant_winged: [122.9, 60.7], bat: [189.6, 60], clock_keeper: [204.8, 163.6], dawn_guardian: [201, 170], dragon_black: [122.9, 61.4], dragon_blue: [135.9, 60], dragon_king: [204.8, 144], dragon_red: [122.9, 62.2], eyeball: [122.9, 61.7], gear: [122.9, 67.4], gear_knight: [122.9, 84.5], gear_soldier: [122.9, 77.8], ghost: [122.9, 90.7], mushroom: [122.9, 66.2], mushroom_lord: [204.8, 158.8], mushroom_toxic: [122.9, 79], mushroom_vine: [122.9, 79], nol: [122.9, 76.8], nol_archer: [122.9, 80.6], nol_captain: [204.8, 162.8], nol_soldier: [122.9, 81.1], orc: [122.9, 95.3], orc_chief: [204.3, 170], orc_shaman: [170.1, 96], orc_warrior: [169.5, 100], shade: [122.9, 91], skeleton: [122.9, 98.9], skeleton_captain: [202.4, 170], tentacle: [122.9, 86.2], wolf: [179.6, 60], wolf_alpha: [204.8, 116.4], wolf_pup: [152.8, 60], zombie: [122.9, 95] };
const M = { slime: { w: 276, fh: 259, h: 62, anchor: .985, top: 58, front: 24 }, slime_warrior: { w: 291, fh: 259, h: 72, anchor: .985, top: 70, front: 28 }, slime_mage: { w: 280, fh: 259, h: 66, anchor: .985, top: 64, front: 26 }, slime_king: { w: 423, fh: 568, h: 250, anchor: .993, top: 112, front: 80 } };
for (const id in MF) M[id] = { w: 512, fh: 512, h: MF[id][0], anchor: .963, top: MF[id][1], front: max(20, MF[id][0] * .17), dir: { wolf_alpha: 'alpha_wolf', bat: 'cave_bat' }[id] || id };
const unit = (id, x, y, foe) => ({ id, x, y, foe, mon: !!M[id], ...(G[id] || M[id]) });
const chest = f => [f.x + (f.foe ? -14 : 14), f.y - clamp(f.top * .5, 34, 58)];
const MUZ = { dragon: [365, 77], bard: [305, 234], librarian: [329, 127], clockmaker: [326, 142], courier: [307, 112], rabbit: [333, 204], guide: [442, 135], ferryman: [333, 408], innkeeper_lantern: [251, 132], hunter: [262, 92], witch: [262, 105] };
const MELEE = { swordsman: 1, giant: 1, potter: 1, cook: 1, tailor: 1, bathkeeper: 1, innkeeper_key: 1 };
// h = 맞는 시각, dash = 달려감, stop = 새 쪽 멈칫, push = 새 쪽 흔들림
function plan(id, mode) {
  if (FXNEW.SYN[id]) return { syn: id, dur: 2, h: [id === 'blaze' ? .5 : .3], hitFoes: id === 'blaze' ? [[0]] : [], stop: id === 'blaze' ? [.1] : [], push: id === 'blaze' ? 7 : id === 'bastion' ? 2 : 0, ...(FXNEW.PLAN || {})[id] };
  if (FXFOE.COMMON[id]) return { common: id, dur: FXFOE.COMMON[id][1] ? 2.4 : 1.7, h: [.2] };
  if (FXFOE.MON[id]) return FXFOE.MON[id][2] ? { mir: 1, cast: .14, rel: .32, speed: 520, dur: 1.4, hitFoes: [[0]], stop: [.03], push: 2 } : { mir: 1, dash: 1, h: [.54], dur: 1.4, hitFoes: [[0]], stop: [.04], push: 3 };
  if (FXFOE.BOSS[id]) { if (mode === 'basic') return { mir: 1, boss: 1, dash: 1, h: [.54], dur: 1.6, hitFoes: [[0]], stop: [.07], push: 6 }; const m = FXFOE.BOSS[id].moves[mode === 'skill' ? 0 : mode === 'bond' ? 1 : 2].p; return { mir: 1, boss: 1, pose: 'attack', dur: m.h[0] + 1.25, tg: [], ...m, dash: m.run, hitFoes: m.frz ? [] : [m.tg || []], freeze: m.frz && m.tg }; }
  const b = mode === 'bond', sk = mode !== 'basic';
  if (!sk) return MELEE[id] ? { dash: 1, h: [.54], dur: 1.55, hitFoes: [[0]], stop: [id === 'giant' ? .08 : .05], push: id === 'giant' ? 5 : 2.5 } : { cast: .14, rel: .32, speed: 520, dur: 1.45, hitFoes: [[0]], stop: [.04], push: 2 };
  return { swordsman: { dash: 1, h: b ? [.72, 1.08] : [.72], dur: b ? 2.1 : 1.8, hitFoes: [[0], [0]], stop: [.09, .13], push: 6 }, giant: { cast: .24, h: [.52], dur: b ? 2.3 : 1.9, hitFoes: [b ? [0, 1, 2] : [0, 1]], stop: [.12], push: b ? 10 : 7 },
    potter: { cast: .1, h: b ? [0, .5] : [.34], dur: b ? 2.3 : 1.9, stop: b ? [0, .06] : [], push: b ? 4 : 0 }, cook: { cast: .1, h: [b ? .45 : .36], dur: 1.9, push: 0 },
    hunter: { cast: .3, rel: .48, speed: 760, dur: b ? 2.3 : 2.1, to: b ? [0, 2] : [0], hitFoes: b ? [[0], [2]] : [[0]], stop: [.08, .06], push: 6 }, witch: { cast: .12, h: b ? [.56, .98] : [.56], dur: b ? 2.3 : 1.9, hitFoes: [[0, 1, 2], [0, 1, 2]], stop: [.1, .13], push: b ? 9 : 7 },
    dragon: { breath: 1, go: .38, h: [.66], dur: b ? 2.4 : 2, hitFoes: [[0, 1, 2]], stop: [.06], push: 5 }, bard: { cast: .14, h: [.34], dur: b ? 2 : 1.8, push: 0 },
    tailor: { cast: .1, h: [.45], dur: 2, push: 0 }, bathkeeper: { cast: .1, h: [.34], dur: 1.9, push: 0 }, librarian: { cast: .14, h: [.5], dur: 2, hitFoes: [b ? [0, 2] : [0]], stop: [.08], push: 5 }, ferryman: { cast: .2, h: [.6], dur: 1.9, hitFoes: [b ? [0, 1, 2] : [0, 1]], stop: [.07], push: b ? 8 : 5 },
    clockmaker: { cast: .14, h: [.36], dur: 1.8, freeze: [0, 1, 2], push: 2 }, guide: { cast: .14, h: [.48], dur: b ? 2.2 : 1.9, hitFoes: [[0]], stop: [.07], push: 4, kill: b && .74 }, courier: { cast: .2, rel: .38, speed: 760, gap: .09, to: b ? [0, 0, 0, 0, 0] : [0, 0, 0], dur: b ? 2 : 1.8, hitFoes: Array(5).fill([0]), stop: [.02, .02, b ? .02 : .06, .02, .08], push: 3.5 },
    rabbit: { dash: 1, aim: 2, h: [.72], dur: 2.1, hitFoes: [[2]], stop: [.1], push: 6 }, innkeeper_key: { cast: .1, h: [.34], dur: 1.9, push: 3 }, innkeeper_lantern: { cast: .14, h: [.44], dur: 1.9, hitFoes: [[0, 1, 2]], stop: [.07], push: 4 } }[id];
}
const TEAMS = { blaze: ['dragon', 'hunter', 'witch'], bastion: ['giant', 'potter', 'swordsman'], dash: ['bard', 'courier', 'swordsman'], warmth: ['cook', 'witch', 'bathkeeper'] };
class Scene {
  // o.dx, o.dy: 굽기용 이동. o.flat: 날아가는 조각을 수평으로 천천히
  constructor(id, mode, o = {}) {
    this.id = id; this.mode = mode; const p = this.p = { stop: [], push: 0, hitFoes: [], ...plan(id, mode) }, dx = o.dx || 0, dy = o.dy || 0, U = (g, x, y, f) => unit(g, x + dx, y + dy, f);
    this.foes = p.mir ? [U('swordsman', 252, 164, 1), U('cook', 298, 184, 1), U('hunter', 334, 156, 1)] : [U('orc', 250, 162, 1), U('slime', 303, 182, 1), U('skeleton', 334, 154, 1)];
    if (p.syn || p.common) { this.team = (TEAMS[id] || (FXNEW.TEAMS || {})[id] || ['tailor', 'hunter', 'swordsman']).map((g, i) => U(g, [162, 42, 100][i], [158, 152, 184][i])); this.u = this.team[0]; this.ally = this.team[1]; if (id === 'boss_down' || id === 'phase') this.foes = [U('skeleton_captain', 270, 170, 1)]; }
    else if (p.mir) { this.u = U(id, p.boss ? 92 : p.dash ? 96 : 104, 168); this.ally = null; this.team = [this.u]; if (p.dash && !p.boss) this.u.x -= 8; }
    else { this.u = U(id, p.dash ? 84 : 98, 166); this.ally = U(id === 'hunter' ? 'cook' : id === 'clockmaker' ? 'innkeeper_lantern' : id === 'innkeeper_key' || id === 'innkeeper_lantern' ? 'swordsman' : 'hunter', 38, 152); this.team = [this.u, this.ally]; }
    this.home = { x: this.u.x, y: this.u.y }; this.muz = this.arcs(this.home);
    if (o.flat) { p.speed = 200; this.foes[0].x = this.u.x + 900; this.foes[0].y = this.muz[1] + clamp(this.foes[0].top * .5, 34, 58); if (p.to) p.to = [0]; }
    if (p.rel !== undefined) p.h = (p.to || [0]).map((f, i) => { const c = chest(this.foes[f]); return p.rel + (p.gap || 0) * i + hypot(c[0] - this.muz[0], c[1] - this.muz[1]) / p.speed; });
    p.hitFoes = p.hitFoes.slice(0, p.h.length); this.dur = p.dur;
  }
  cutAt(u, cx, cy) { const s = u.h / u.fh; return [u.x + (cx - u.w / 2) * s, u.y + (cy - u.fh * u.anchor) * s]; }
  arcs(at) { const u = { ...this.u, ...at }, m = MUZ[this.id]; return m ? this.cutAt(u, ...m) : [u.x + 24, u.y - u.top * .55]; }
  mover(t) { // 시전자 자리와 컷
    const p = this.p, u = this.u, A = u.atk || 'attack', o = { x: this.home.x, y: this.home.y, hop: 0, cut: 'idle_' + (floor(t * 2.4) & 1) }, atk = (s, fps = 12) => { const i = floor((t - s) * fps); return i >= 0 && i < 4 ? A + '_' + i : null; };
    if (p.dash) { const f = this.foes[p.aim || 0], to = { x: f.x - f.front - u.front * (p.boss ? .75 : 1) - 2, y: f.y + 4 }, s = p.h[0] - .34, last = p.h[p.h.length - 1], bk = last + (p.boss ? .3 : .12), wk = id => u.id.startsWith('slime') ? 3 : 4;
      if (t >= s && t < s + .24) { const e = 1 - (1 - (t - s) / .24) ** 2; o.x = lerp(o.x, to.x, e); o.y = lerp(o.y, to.y, e); o.cut = 'walk_' + floor((t - s) * 14) % wk(); } else if (t >= s + .24 && t < bk) { o.x = to.x; o.y = to.y; } else if (t >= bk) { const k = clamp((t - bk) / .24), e = io(k); o.x = lerp(to.x, o.x, e); o.y = lerp(to.y, o.y, e); o.hop = sin(k * PI) * 12; }
      if (p.pose) { if (t < s) o.cut = p.pose + '_' + (t < s * .5 ? 0 : 1); else if (t >= p.h[0] - .06 && t < bk) o.cut = p.pose + '_' + (t < p.h[0] + .18 ? 2 : 3); } else for (const h of p.h) { const c = atk(h - .18); if (c && t < bk + .06) o.cut = c; } }
    else if (p.pose) { const n = { howl: 2 }[p.pose] || 4, i = t < p.h[0] * .45 ? 0 : t < p.h[0] - .05 ? 1 : t < p.h[0] + .3 ? 2 : 3; if (t < p.h[0] + .55) o.cut = p.pose + '_' + min(n - 1, i); }
    else if (p.breath) { const q = t - (p.go - .22); if (q >= 0 && q < .82) o.cut = q < .11 ? 'attack_0' : q < .22 ? 'attack_1' : q < .7 ? 'breath_2' : 'attack_3'; }
    else if (p.cast !== undefined) { const still = this.id === 'potter' && this.mode === 'bond', c = still ? null : atk(p.cast, 1 / .09); if (c) o.cut = c; if (still && t > p.h[1] && t < p.h[1] + .25) o.cut = 'hit_' + (t > p.h[1] + .1 ? 1 : 0); if (this.mode !== 'basic' && !still && !p.rel && t > p.cast + .27 && t < p.cast + .75) o.cut = A + '_2'; if (this.id === 'courier' && this.mode !== 'basic' && t > p.rel && t < p.h[p.h.length - 1] - .1) o.cut = 'attack_' + (floor((t - p.rel) / .045) & 1 ? 1 : 2); }
    return o;
  }
  // 이펙트를 그리는 함수에 넘길 것들. want: 굽기에서 그 조각만 그리고 자리와 시각을 돌려받는다
  env(t, g, b, want, hook = {}) {
    const p = this.p, u = this.u, got = { t: null }, scene = this, no = () => {};
    const E = { g, b, t, u, p, bake: !!want, home: this.home, foes: this.foes, ally: this.ally, team: this.team, h: p.h, rel: p.rel, go: p.go, chest: f => chest(f), head: a => [a.x + (a.foe ? -4 : 2), a.y - a.top - 3], cut: (x, y) => this.cutAt(u, x, y),
      dim: hook.dim || no, ghost: hook.ghost || no, tintUnit: hook.tint || no,
      part(name, x, y, q, fn, end = 99, start = 0) { if (want) { if (name !== want || got.name) return; Object.assign(got, { name, x, y, t: q, end, start }); if (q < start - 1e-6 || q > end) return; g.mute = b.mute = false; fn(); g.mute = b.mute = true; return; } if (q >= start && q <= end) fn(); },
      fly(name, s, fn) { if (want ? s.on : s.on) E.part(name, s.x, s.y, t, fn); },
      lob(name, x0, y0, x1, y1, h, q, d, fn) { if (want) return E.part(name, x0, y0, q, () => fn(x0, y0, 0)); if (q < 0 || q > d) return; const at = k => [lerp(x0, x1, k), lerp(y0, y1, k) - sin(PI * k) * h], k = q / d, [X, Y] = at(k), [X2, Y2] = at(k + .02); E.part(name, X, Y, q, () => fn(X, Y, atan2(Y2 - Y, X2 - X))); },
      shot(i, end) { const [x0, y0] = scene.muz, [x1, y1] = chest(scene.foes[(p.to || [0])[i] || 0]), h = p.h[i], r = p.rel + (p.gap || 0) * i, k = (t - r) / (h - r), ang = atan2(y1 - y0, x1 - x0); return { x0, y0, x: lerp(x0, x1, k), y: lerp(y0, y1, k), ang, on: k >= 0 && t < (end || h) }; } };
    E.got = got; return E;
  }
  run(E) {
    const { id, mode, p } = this;
    if (p.syn) FXNEW.SYN[id](E); else if (p.common) { const f = FXFOE.COMMON[id], onFoe = ['mark', 'focus', 'poof', 'boss_down', 'phase'].includes(id), a = onFoe ? this.foes[0] : this.u; if (id === 'link') { const o = this.team[2]; if (E.bake) f[2](E, a, E.t); else { const q = E.t, L = hypot(a.x - o.x, a.y - o.y); E.b.field((a.x + o.x) / 2, (a.y + o.y) / 2, L / 2, 20, L / 2, 20, (dx, dy) => { const c = (a.x - o.x) / L, s = (a.y - o.y) / L, X = dx * c + dy * s + L / 2, Y = -dx * s + dy * c; if (X < 0 || X > L) return 0; const w = sin(X / 20 * PI * 2 + q / .8 * PI * 2) * 1.6, m = ((X / 20 - q / .8) % 1 + 1) % 1; return Math.abs(Y - w) < .9 ? .55 : m < .16 && hypot((m - .08) * 20, Y - w) < 2.4 ? 1 : 0; }, H_.P.gold, .2); } } else f[2](E, a, f[1] ? E.t : E.t - .2); }
    else if (FXFOE.MON[id]) FXFOE.foeBasic(id)(E); else if (FXFOE.BOSS[id]) (mode === 'basic' ? FXFOE.BOSS[id].basic : FXFOE.BOSS[id].moves[mode === 'skill' ? 0 : mode === 'bond' ? 1 : 2].f)(E);
    else if (mode === 'basic') FXNEW.NEW[id].basic(E); else FXNEW.NEW[id].skill(E, mode === 'bond');
  }
}
const H_ = FXNEW.H;
window.FXSCENE = { Scene, G, M, MUZ, MELEE, chest, W, H, Px };
})();
