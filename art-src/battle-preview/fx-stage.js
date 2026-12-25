// 무대: 캐릭터 동작과 새 이펙트를 함께 재생한다. 옛 이펙트는 비교가 끝나 지웠다 (2026-12-22).
(() => {
const { clamp, lerp, eo, rnd, Px } = FX, { sin, cos, PI, floor, max, min, hypot, atan2 } = Math, { Scene, G, M, chest, W, H } = FXSCENE;
const A = '../../assets/', K = 3, cache = {};
const img = src => { if (cache[src]) return cache[src]; const i = new Image(); i.src = A + src; return cache[src] = i; };
const off = document.createElement('canvas'), ox = off.getContext('2d');

class Stage {
  constructor(canvas) { this.cv = canvas; canvas.width = W * K; canvas.height = H * K; this.x = canvas.getContext('2d'); this.f = new Px(W, H); this.b = new Px(W, H); }
  set(id, mode) { this.s = new Scene(id, mode); this.id = id; this.mode = mode; this.p = this.s.p; this.dur = this.s.dur; this.mir = !!this.p.mir; }
  // 멈칫: 맞는 순간 시간을 잠깐 세운다
  warp(T) { let a = 0; for (let i = 0; i < this.p.h.length; i++) { const s = this.p.stop[i] || 0, at = this.p.h[i] + .02 + a; if (T <= at) break; if (T < at + s) return this.p.h[i] + .02; a += s; } return T - a; }
  sprite(u, cut, x, y, tint, ta, alpha = 1) {
    const c = this.x, im = img((u.mon ? 'monsters/' : 'characters/') + (u.dir || u.id) + (u.mon ? '/pixel/' : '/cuts/') + cut + '.png'); if (!im.naturalWidth) return; const h = im.naturalHeight / 1.5, w = im.naturalWidth / 1.5; let src = im;
    if (tint) { off.width = Math.ceil(w * K); off.height = Math.ceil(h * K); ox.imageSmoothingEnabled = false; ox.drawImage(im, 0, 0, off.width, off.height); ox.globalCompositeOperation = 'source-atop'; ox.globalAlpha = ta; ox.fillStyle = tint; ox.fillRect(0, 0, off.width, off.height); ox.globalAlpha = 1; ox.globalCompositeOperation = 'source-over'; src = off; }
    c.save(); c.globalAlpha = alpha; c.translate((this.mir ? W - x : x) * K, y * K); if (u.mon) c.scale(-1, 1); c.drawImage(src, -w / 2 * K, -h * u.anchor * K, w * K, h * K); c.restore();
  }
  shadow(u, x, y) { const c = this.x; c.fillStyle = 'rgba(8,5,14,.38)'; c.beginPath(); c.ellipse((this.mir ? W - x : x) * K, y * K, min(u.front, 60) * 1.05 * K, (u.front > 40 ? 8 : 5.5) * K, 0, 0, 7); c.fill(); }
  fx(px) { const c = this.x; px.flush(); c.save(); if (this.mir) { c.translate(W * K, 0); c.scale(-1, 1); } c.drawImage(px.c, 0, 0, W * K, H * K); c.restore(); }
  draw(T, bg) {
    const c = this.x, s = this.s, p = this.p, t = this.warp(T), u = s.u, still = p.syn || p.common, mv = still ? { ...s.home, hop: 0, cut: 'idle_' + (floor(t * 2.4) & 1) } : s.mover(t);
    u.x = mv.x; u.y = mv.y; const tints = new Map(), ghosts = []; let dim = 0; this.f.clear(); this.b.clear();
    const E = s.env(t, this.f, this.b, null, { dim: (a, b, v) => { const k = min(clamp((t - a) / .12), clamp((b - t) / .25)); dim = max(dim, v * k); }, ghost: (d, col, a) => ghosts.push([s.mover(t - d), col, a]), tint: (a, col, v) => tints.set(a, [col, v]) });
    s.run(E);
    c.setTransform(1, 0, 0, 1, 0, 0); c.imageSmoothingEnabled = false; c.fillStyle = '#1b1420'; c.fillRect(0, 0, W * K, H * K);
    let sh = 0; if (p.push) p.h.forEach((h, i) => { let a = 0; for (let j = 0; j < i; j++) a += p.stop[j] || 0; const q = T - h - a; if (q > 0 && q < .34) sh += p.push * (i && !p.gap ? 1.25 : 1) * (1 - q / .34) ** 2; });
    if (sh) { const n = floor(T * 40); c.translate(Math.round((rnd(n, 1) - .5) * sh * 2) * 2, Math.round((rnd(n, 2) - .5) * sh * 1.4) * 2); }
    const B = img('backgrounds/battle_' + bg + '.png'); if (B.naturalWidth) { const w = 470 * K, h = w * B.naturalHeight / B.naturalWidth; c.drawImage(B, -45 * K, H * K - h + 6 * K, w, h); }
    if (dim) { c.fillStyle = `rgba(10,5,18,${dim})`; c.fillRect(-60, -60, W * K + 120, H * K + 120); }
    this.fx(this.b);
    for (const [m, col, a] of ghosts.reverse()) this.sprite(u, m.cut, m.x, m.y - m.hop, col, .92, a);
    const all = [...s.team, ...s.foes].sort((a, b) => a.y - b.y);
    for (const a of all) {
      let x = a.x, y = a.y, hop = 0, cut = 'idle_' + (floor(t * 2.2 + a.x) & 1), tint = tints.get(a);
      if (a === u && !still) { cut = mv.cut; hop = mv.hop; }
      if (a.foe) { const i = s.foes.indexOf(a); p.hitFoes.forEach((l, j) => { const q = t - p.h[j]; if (!l.includes(i) || q < 0) return; if (q < .24) cut = 'hit_' + (q > .12 ? 1 : 0); { x += 7 * (1 - eo(q / .3)) * (q < .3 ? 1 : 0); if (q < .055) tint = ['#ffffff', .85]; else if (q < .11) tint = ['#ffe2b0', .4]; } });
        if (p.freeze && p.freeze.includes(i)) { const q = t - p.h[0]; if (q > 0 && q < .95) { cut = 'hit_0'; tint = ['#9fe4ff', (q < .07 ? .9 : .5) * (1 - clamp((q - .7) / .25))]; } }
        const dead = this.id === 'blaze' ? i === 0 && p.h[0] : p.kill ? i === 0 && p.kill : (this.id === 'poof' || this.id === 'boss_down') && i === 0 ? .2 : 0; if (dead && t > dead) { const q = t - dead; if (q > .5) continue; cut = 'down_' + min(3, floor(q / .1)); } if (p.syn === 'blaze' && i && t > p.h[0] + .36 && t < p.h[0] + .6) cut = 'hit_0'; }
      if (this.id === 'fallen' && a === u && t > .2) cut = 'down_' + min(3, floor((t - .2) / .12));
      if (this.id === 'cook' && this.mode === 'bond' && a === s.ally) { const q = t - p.h[0]; if (q < 0) cut = t < .15 ? 'idle_0' : 'down_' + min(1, floor((t - .15) / .12)); else if (q < .3) cut = 'down_1'; else if (q < .55) tint = ['#ffe27c', .5 * (1 - (q - .3) / .25)]; }
      this.shadow(a, x, y); this.sprite(a, cut, x, y - hop, tint && tint[0], tint && tint[1]);
    }
    this.fx(this.f);
  }
}
// 장면 하나에 필요한 그림만 읽는다
function load(id, mode, bg) { const s = new Scene(id, mode), l = [`backgrounds/battle_${bg}.png`], add = (u, names) => names.forEach(n => l.push(`${u.mon ? 'monsters' : 'characters'}/${u.dir || u.id}/${u.mon ? 'pixel' : 'cuts'}/${n}.png`)), seq = (n, k) => Array.from({ length: k }, (_, i) => n + '_' + i);
  for (const u of [...s.team, ...s.foes]) { add(u, [...seq('idle', 2), ...seq('hit', 2)]); if (u === s.u) { add(u, [...seq(u.atk || 'attack', 4), ...seq('walk', u.id.startsWith('slime') ? 3 : 4)]); if (s.p.pose && s.p.pose !== 'attack') add(u, seq(s.p.pose, s.p.pose === 'howl' ? 2 : 4)); if (s.p.breath) add(u, ['breath_2']); } if (['blaze', 'poof', 'boss_down', 'guide', 'fallen', 'cook'].includes(id)) add(u, seq('down', u.id === 'slime' ? 3 : 4)); }
  return Promise.all(l.map(n => { const i = img(n); return i.complete && i.naturalWidth ? 0 : i.decode().catch(() => console.error('그림을 못 읽음: ' + i.src)); })); }
window.FXSTAGE = { Stage, load, W, H };
})();
