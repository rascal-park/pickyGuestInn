// 도트 이펙트 엔진. 모든 이펙트는 "시간 t의 그림"이라 멈춤·느리게·되감기가 되고, 나중에 6~16컷 시트로 구워 앱에 넣을 수 있다.
// 좌표는 앱과 같은 pt(아래가 +y), 도트 하나 = 2/3pt (캐릭터 도트와 같은 굵기).
(() => {
const D = 1.5, TAU = Math.PI * 2;
const { sin, cos, abs, floor, min, max, hypot, atan2, sqrt, exp, PI } = Math;
const clamp = (v, a = 0, b = 1) => v < a ? a : v > b ? b : v;
const lerp = (a, b, k) => a + (b - a) * k;
const eo = k => 1 - (1 - clamp(k)) ** 3, eo5 = k => 1 - (1 - clamp(k)) ** 5, ei = k => clamp(k) ** 3, io = k => { k = clamp(k); return k * k * (3 - 2 * k); };
const rnd = (i, k = 0) => { let h = (i * 374761393 + k * 668265263) | 0; h = Math.imul(h ^ (h >>> 13), 1274126177); return ((h ^ (h >>> 16)) >>> 0) / 4294967296; };
const noise = (x, y, s = 0) => {
  const xi = floor(x), yi = floor(y), fx = x - xi, fy = y - yi, u = fx * fx * (3 - 2 * fx), v = fy * fy * (3 - 2 * fy);
  const a = rnd(xi + s * 97, yi), b = rnd(xi + 1 + s * 97, yi), c = rnd(xi + s * 97, yi + 1), d = rnd(xi + 1 + s * 97, yi + 1);
  return (a + (b - a) * u) * (1 - v) + (c + (d - c) * u) * v;
};
const fbm = (x, y, s = 0) => noise(x, y, s) * .6 + noise(x * 2.1, y * 2.1, s + 1) * .28 + noise(x * 4.3, y * 4.3, s + 2) * .12;
const BAYER = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5].map(v => (v + .5) / 16 - .5);
const C = (hex, a = 255) => ((a << 24) | (parseInt(hex.slice(5, 7), 16) << 16) | (parseInt(hex.slice(3, 5), 16) << 8) | parseInt(hex.slice(1, 3), 16)) >>> 0;
const R = (...hex) => hex.map(h => C(h));
const fade = (ramp, a) => ramp.map(c => ((c & 0xffffff) | (floor(clamp(a) * 255) << 24)) >>> 0);

class Px {
  constructor(w, h) {
    this.W = floor(w * D); this.H = floor(h * D);
    this.c = document.createElement('canvas'); this.c.width = this.W; this.c.height = this.H;
    this.x = this.c.getContext('2d'); this.img = this.x.createImageData(this.W, this.H);
    this.main = new Uint32Array(this.img.data.buffer); this.tmp = new Uint32Array(this.W * this.H); this.b = this.main; this.box = null;
  }
  clear() { this.main.fill(0); this.b = this.main; this.box = null; }
  flush() { this.x.putImageData(this.img, 0, 0); return this.c; }
  dot(x, y, c) {
    if (this.mute || x < 0 || y < 0 || x >= this.W || y >= this.H) return;
    const i = y * this.W + x, a = c >>> 24; if (!a) return;
    if (this.box) { const o = this.box; if (x < o[0]) o[0] = x; if (y < o[1]) o[1] = y; if (x > o[2]) o[2] = x; if (y > o[3]) o[3] = y; }
    const p = this.b[i], pa = p >>> 24;
    if (a === 255 || !pa) { this.b[i] = c; return; }
    const k = a / 255, oa = k + pa / 255 * (1 - k), m = s => floor((((c >>> s) & 255) * k + ((p >>> s) & 255) * pa / 255 * (1 - k)) / oa);
    this.b[i] = ((floor(oa * 255) << 24) | (m(16) << 16) | (m(8) << 8) | m(0)) >>> 0;
  }
  // 외곽선이 있는 덩어리: layer(draw, 외곽색)
  layer(draw, out, a = 1) {
    if (this.mute) return;
    if (this.box) { draw(); return; }
    this.b = this.tmp; this.box = [1e9, 1e9, -1, -1]; draw();
    const [x0, y0, x1, y1] = this.box, W = this.W, H = this.H, t = this.tmp; this.b = this.main; this.box = null;
    if (x1 < 0) return;
    const mul = c => a >= 1 ? c : ((c & 0xffffff) | (floor((c >>> 24) * a) << 24)) >>> 0;
    if (out) for (let y = max(0, y0 - 1); y <= min(H - 1, y1 + 1); y++) for (let x = max(0, x0 - 1); x <= min(W - 1, x1 + 1); x++) {
      const i = y * W + x; if (t[i] >>> 24 > 120) continue;
      if ((x > 0 && t[i - 1] >>> 24 > 120) || (x < W - 1 && t[i + 1] >>> 24 > 120) || (y > 0 && t[i - W] >>> 24 > 120) || (y < H - 1 && t[i + W] >>> 24 > 120)) this.dot(x, y, mul(out));
    }
    for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) { const i = y * W + x; if (t[i]) { this.dot(x, y, mul(t[i])); t[i] = 0; } }
  }
  // 점마다 밝기 v(0~1)를 구해 색띠로 끊는다
  field(cx, cy, l, t, r, b, fn, ramp, dith = .55) {
    if (this.mute) return;
    const n = ramp.length, x0 = max(0, floor((cx - l) * D)), x1 = min(this.W - 1, floor((cx + r) * D)), y0 = max(0, floor((cy - t) * D)), y1 = min(this.H - 1, floor((cy + b) * D));
    for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
      const v = fn((x + .5) / D - cx, (y + .5) / D - cy); if (!(v > 0)) continue;
      const i = floor(v * n + BAYER[(y & 3) * 4 + (x & 3)] * dith); if (i >= 0) this.dot(x, y, ramp[i >= n ? n - 1 : i]);
    }
  }
  sq(x, y, s, c) { x = Math.round(x * D - s / 2); y = Math.round(y * D - s / 2); for (let j = 0; j < s; j++) for (let i = 0; i < s; i++) this.dot(x + i, y + j, c); }
  line(x0, y0, x1, y1, c, w = 1) {
    const n = max(1, floor(max(abs(x1 - x0), abs(y1 - y0)) * D));
    for (let i = 0; i <= n; i++) this.sq(lerp(x0, x1, i / n), lerp(y0, y1, i / n), w, typeof c === 'function' ? c(i / n) : c);
  }
  // ---- 조각들 ----
  // 초승달 베기: 바깥 날이 가장 밝고, 꼬리부터 결을 따라 찢어지며 사라진다
  slash({ x, y, r, a0, a1, w, t, d = .3, rot = 0, sy = 1, ramp, seed = 1, sweep = .32 }) {
    const k = t / d; if (k < 0 || k >= 1) return;
    const head = eo(k / sweep), tail = ei((k - .2) / .8) * .96, cr = cos(-rot), sr = sin(-rot), R2 = r + 2;
    this.field(x, y, R2, R2, R2, R2, (dx, dy) => {
      const X = dx * cr - dy * sr, Y = (dx * sr + dy * cr) / sy, rr = hypot(X, Y); if (rr > r || rr < r - w - 1) return 0;
      let th = atan2(Y, X), p = (th - a0) / (a1 - a0); const per = TAU / abs(a1 - a0); while (p < 0) p += per; while (p > per) p -= per;
      if (p > head || p < tail) return 0;
      const q = (p - tail) / max(.001, head - tail), wd = w * q ** .7 * sqrt(max(0, 1 - q ** 7)) * (1 - k * .15) * (.35 + .65 * sin(PI * min(1, p * .72 + .18))), e = (r - rr) / max(.6, wd); if (e > 1) return 0;
      const s = noise(rr * .85, p * 4 + seed, seed);
      return (e < .16 ? 1.02 : (1 - e) * .72 + q * .3 + (s - .5) * .5) - (k > .34 ? (k - .34) * 3.1 * (.25 + 1.15 * s) : 0) - (1 - q) * .22;
    }, ramp);
  }
  // 직선 섬광: 가늘고 긴 한 줄
  streak({ x, y, len, w, rot, t, d = .22, ramp }) {
    const k = t / d; if (k < 0 || k >= 1) return;
    const L = len * (.35 + .65 * eo(k * 2.6)), Wd = w * (1 - ei(k)) * (k < .1 ? .6 : 1), cr = cos(-rot), sr = sin(-rot);
    this.field(x, y, L, L, L, L, (dx, dy) => { const X = abs(dx * cr - dy * sr) / L, Y = abs(dx * sr + dy * cr); if (X > 1) return 0; const e = Y / max(.45, Wd * (1 - X) ** .8); return e > 1 ? 0 : 1.08 - e * .75 - X * .3 - k * .35; }, ramp);
  }
  // 갈라진 폭발꽃
  burst({ x, y, r, n = 9, t, d = .28, ramp, seed = 1, core = .3, rot = 0, sy = 1 }) {
    const k = t / d; if (k < 0 || k >= 1) return;
    const rr0 = r * (.45 + .55 * eo5(k * 1.6)), hole = io((k - .2) / .62) * 1.02;
    this.field(x, y, r + 2, r + 2, r + 2, r + 2, (dx, dy) => {
      dy /= sy; const rr = hypot(dx, dy), th = (atan2(dy, dx) - rot + TAU * 2) / TAU * n, i = floor(th) % n, u = abs(th - floor(th) - .5) * 2, len = .55 + .45 * rnd(i, seed);
      const B = rr0 * (core * (1 - k * .6) + (1 - core) * len * (1 - u) ** 1.7); if (rr > B || rr < B * hole) return 0;
      return 1.1 - rr / rr0 * .8 - k * .6 + (rr < rr0 * core * .7 ? .22 : 0) + (noise(dx * .3 + 40, dy * .3 + 40, seed) - .5) * .4;
    }, ramp);
  }
  // 퍼지는 고리 (sy로 바닥에 눕힘)
  ring({ x, y, r, w = 4, t, d = .4, ramp, sy = 1, seed = 1, rough = .6 }) {
    const k = t / d; if (k < 0 || k >= 1) return;
    const R0 = r * eo(k), W = max(1, w * 1.45 * (1 - k) ** .7), rs = this;
    rs.field(x, y, r + w, (r + w) * sy, r + w, (r + w) * sy, (dx, dy) => {
      const rr = hypot(dx, dy / sy), e = (R0 - rr) / W; if (e < 0 || e > 1.6) return 0;
      const n = noise(atan2(dy / sy, dx) * 3.2 + 9, seed * 3 + t * 2, seed);
      return (1 - e / 1.6) * .85 + .3 - k * .5 - n * rough * (.45 + k * 1.3);
    }, ramp);
  }
  sparks({ x, y, n = 10, a = 0, spread = PI, v0 = 60, v1 = 150, g = 160, drag = 3, life = .4, s = 2, t, ramp, seed = 1, trail = .03, jx = 0, jy = 0, stagger = 0 }) {
    for (let i = 0; i < n; i++) {
      const lf = life * (.55 + .45 * rnd(i, seed + 1)), tt = t - stagger * rnd(i, seed + 7); if (tt < 0 || tt > lf) continue;
      const an = a + (rnd(i, seed + 2) - .5) * 2 * spread, v = lerp(v0, v1, rnd(i, seed + 3)), ox = x + (rnd(i, seed + 4) - .5) * jx, oy = y + (rnd(i, seed + 5) - .5) * jy;
      const at = q => { const m = (1 - exp(-drag * q)) / drag; return [ox + cos(an) * v * m, oy + sin(an) * v * m + g * q * q / 2]; };
      const k = tt / lf, c = ramp[clamp(floor((1 - k * .95) * ramp.length), 0, ramp.length - 1)], [px, py] = at(tt), [qx, qy] = at(max(0, tt - trail)), z = k > .72 ? 1 : k > .4 ? max(1, s - 1) : s;
      this.line(qx, qy, px, py, ramp[clamp(floor((1 - k * .95) * ramp.length) - 1, 0, ramp.length - 1)], 1); this.sq(px, py, z, c);
    }
  }
  // 떠오르는 반짝이 (십자 → 점)
  motes({ x, y, n = 8, w = 40, h = 40, rise = 36, life = .7, t, ramp, seed = 1, stagger = .5, big = 2 }) {
    for (let i = 0; i < n; i++) {
      const tt = t - stagger * rnd(i, seed); if (tt < 0 || tt > life) continue;
      const k = tt / life, px = x + (rnd(i, seed + 1) - .5) * w + sin(tt * 7 + i) * 2, py = y - rnd(i, seed + 2) * h - rise * eo(k), z = floor(sin(PI * k) * (big + .99) * (.5 + .5 * rnd(i, seed + 3)) + .3), top = ramp[ramp.length - 1], mid = ramp[max(0, ramp.length - 2)], X = Math.round(px * D), Y = Math.round(py * D);
      for (let j = 1; j <= z; j++) { const c = j === z ? ramp[max(0, ramp.length - 3)] : mid; this.dot(X + j, Y, c); this.dot(X - j, Y, c); this.dot(X, Y + j, c); this.dot(X, Y - j, c); } this.dot(X, Y, top);
    }
  }
  // 뭉게 연기: 빛 받는 공들, 끝날 때 구멍 나며 사라진다
  puffs({ x, y, n = 6, dx = 40, dy = 6, vx = 30, rise = 14, r = 9, t, life = .5, ramp, seed = 1, out, a = .9, dir = 0 }) {
    if (t < 0 || t > life * 1.2) return; const ps = []; let x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9;
    for (let i = 0; i < n * 2; i++) {
      const lf = life * (.62 + .55 * rnd(i, seed)), k = t / lf; if (k >= 1) continue; const u = (i + .5) / (n * 2) * 2 - 1;
      const px = x + u * dx / 2 + (u + dir) * vx * eo(k), py = y - rnd(i, seed + 1) * dy - rise * eo(k) * (.3 + rnd(i, seed + 2)) + abs(u) * 2, rad = r * (.55 + .75 * rnd(i, seed + 3)) * (.4 + .6 * eo(k * 2.2)) * (1 - ei(k) * .45);
      ps.push([px, py, rad, k]); x0 = min(x0, px - rad); x1 = max(x1, px + rad); y0 = min(y0, py - rad); y1 = max(y1, py + rad);
    }
    if (!ps.length) return; a *= 1 - clamp((t / life - .5) / .55) * .75;
    this.layer(() => this.field(x, y, x - x0 + 1, y - y0 + 1, x1 - x + 1, y1 - y + 1, (dx2, dy2) => {
      const X = x + dx2, Y = y + dy2; let h = 0, w = null;
      for (const p of ps) { const q = 1 - ((X - p[0]) ** 2 + (Y - p[1]) ** 2) / (p[2] * p[2]); if (q > h) { h = q; w = p; } }
      if (!w) return 0; const m = fbm(X * .17 + seed, Y * .2 + t * 2.4, seed); if (h < (m - .32) * .8 + (w[3] - .25) * 1.25) return 0;
      return clamp(.42 - (Y - w[1]) / w[2] * .34 - (X - w[0]) / w[2] * .1 + (m - .5) * .75 + h * .12, .02, 1);
    }, ramp, .5), out, a);
  }
  // 불꽃 기둥
  flame({ x, y, w = 14, h = 40, t, env = 1, ramp, seed = 1, sp = 1 }) {
    if (env <= 0) return;
    const H = h * env, T = t * sp;
    this.field(x, y, w * 1.5, h * 1.25, w * 1.5, 3, (dx, dy) => {
      const q = -dy / H; if (q > 1.25) return 0; const Q = max(0, q), n = fbm(dx * .22 + seed * 7, dy * .115 + T * 5.4, seed), u = (dx + sin(dy * .16 + T * 11 + seed) * 3.4 * Q) / (w * (.6 + 1.9 * Q * (1 - Q)) * Math.sqrt(clamp((q + .075) / .17, .001)));
      return q < -.075 ? 0 : (1 - Q) * 1.18 - u * u * (.55 + Q * 1.9) + (n - .54) * 2.3 * (.25 + Q) - (1 - env) * .3;
    }, ramp);
  }
  // 꼬리 달린 덩어리 (ang = 나아가는 쪽)
  comet({ x, y, ang, len, w, t, ramp, seed = 1, rough = 1, freq = 1 }) {
    const c = cos(ang), s = sin(ang), B = len + w + 4;
    this.field(x, y, B, B, B, B, (dx, dy) => {
      const X = -(dx * c + dy * s), Y = -dx * s + dy * c; if (X < -w || X > len) return 0;
      if (X < 0) { const q = hypot(X, Y) / w; return q > 1 ? 0 : 1.25 - q * .75; }
      const u = X / len, n = fbm(X * .14 * freq - t * 13, Y * .2 * freq + seed * 5, seed), Wd = w * (1 - u) ** .62; const e = abs(Y + (n - .5) * w * 1.3 * u) / Wd;
      return e > 1.15 ? 0 : (1 - e) * .62 + (1 - u) * .62 - u * .28 + (n - .5) * 1.35 * rough * (u + .15);
    }, ramp);
  }
  // 각진 돌·조각
  rock({ x, y, r, rot = 0, ramp, seed = 1, long = 1, n = 6 }) {
    const vs = []; for (let i = 0; i < n; i++) { const a = rot + (i + (rnd(i, seed) - .5) * .55) / n * TAU, q = r * (.74 + .34 * rnd(i, seed + 3)); vs.push([cos(a) * q, sin(a) * q]); }
    if (long !== 1) { const c = cos(rot), s = sin(rot); for (const v of vs) { const X = v[0] * c + v[1] * s, Y = -v[0] * s + v[1] * c; v[0] = X * long * c - Y / sqrt(long) * s; v[1] = X * long * s + Y / sqrt(long) * c; } }
    const B = r * max(1, long) * 1.2 + 1, ox = -r * .16, oy = -r * .2;
    this.field(x, y, B, B, B, B, (dx, dy) => {
      for (let i = 0; i < n; i++) { const [ax, ay] = vs[i], [bx, by] = vs[(i + 1) % n]; const d1 = (ax - ox) * (dy - oy) - (ay - oy) * (dx - ox), d2 = (bx - ox) * (dy - oy) - (by - oy) * (dx - ox); if (d1 >= 0 && d2 < 0) { if ((bx - ax) * (dy - ay) - (by - ay) * (dx - ax) < 0) return 0; const m = atan2((ay + by) / 2 - oy, (ax + bx) / 2 - ox); return clamp(.52 + cos(m + 2.2) * .46, .04, 1); } }
      return 0;
    }, ramp, .12);
  }
  chunks({ x, y, n = 6, a = -PI / 2, spread = 1.2, v0 = 70, v1 = 140, g = 420, life = .6, r0 = 2, r1 = 4.5, t, ramp, seed = 1, out, long = 1, floorY = 1e9, sides = 5 }) {
    if (t < .06) return;
    this.layer(() => { for (let i = 0; i < n; i++) {
      const lf = life * (.7 + .3 * rnd(i, seed)); if (t > lf) continue;
      const an = a + (rnd(i, seed + 1) - .5) * 2 * spread, v = lerp(v0, v1, rnd(i, seed + 2)); let px = x + cos(an) * v * t, py = y + sin(an) * v * t + g * t * t / 2; if (py > floorY) py = floorY - abs(sin((t + i) * 16)) * 3 * (1 - t / lf);
      this.rock({ x: px, y: py, r: lerp(r0, r1, rnd(i, seed + 3)) * (t > lf * .75 ? .65 : 1), rot: rnd(i, seed + 4) * 6 + t * (rnd(i, seed + 5) - .5) * 22, ramp, seed: seed + i, long, n: sides });
    } }, out);
  }
  // 색띠가 도는 리본. fn(u)->[x,y,폭]
  ribbon(fn, ramp, n = 90, u0 = 0, u1 = 1) {
    if (this.mute) return;
    n *= 4;
    for (let i = 0; i < n; i++) {
      const u = lerp(u0, u1, i / n), [x, y, w] = fn(u), [x2, y2] = fn(u + .01), l = hypot(x2 - x, y2 - y) || 1, nx = -(y2 - y) / l, ny = (x2 - x) / l, m = max(1, Math.round(w * D * 1.4));
      for (let j = 0; j <= m; j++) { const q = j / m * 2 - 1, v = 1 - abs(q + .25) * .85, X = floor((x + nx * q * w / 2) * D), Y = floor((y + ny * q * w / 2) * D); this.dot(X, Y, ramp[clamp(floor(v * ramp.length + BAYER[(Y & 3) * 4 + (X & 3)] * .5), 0, ramp.length - 1)]); }
    }
  }
  // 바닥 빛: 매끈한 번짐 대신 두세 단으로 끊은 점무늬
  glow({ x, y, r, sy = 1, c, a = .4, t = 0 }) {
    const base = c & 0xffffff;
    this.field(x, y, r, r * sy, r, r * sy, (dx, dy) => 1 - hypot(dx, dy / sy) / r, [.35, .65, 1].map(m => (base | (floor(a * m * 255) << 24)) >>> 0), 1.1);
  }
  crack({ x, y, len, dir = 1, k, core, edge, seed = 1, w = 3, slope = 0 }) {
    let px = x, py = y; const n = max(3, floor(len / 7)), shown = n * clamp(k);
    for (let i = 0; i < shown; i++) {
      const f = min(1, shown - i), nx = px + dir * len / n * f, ny = y + slope * (i + 1) / n + (rnd(i, seed) - .5) * 8, z = max(1, Math.round(w * D * (1 - i / n)));
      this.line(px, py + .8, nx, ny + .8, edge, z + 1); this.line(px, py, nx, ny, core, z);
      if (rnd(i, seed + 2) > .45 && f === 1) { const s = rnd(i, seed + 3) > .5 ? 1 : -1; this.line(nx, ny, nx + dir * 7 * rnd(i, seed + 4), ny + s * 6, core, 1); }
      px = nx; py = ny;
    }
  }
  // 바닥 마법진. star = [꼭짓점, 건너뛰기]
  rune({ x, y, r, sy = .4, rot = 0, k = 1, ramp, star = [5, 2], a = 1, fill = 1 }) {
    const [n, st] = star, seg = []; for (let i = 0; i < n; i++) { const a0 = rot + i / n * TAU, a1 = rot + (i + st) / n * TAU; seg.push([cos(a0) * .78, sin(a0) * .78, cos(a1) * .78, sin(a1) * .78]); }
    const L = 1.25 / r, rp = a < 1 ? fade(ramp, a) : ramp;
    this.field(x, y, r + 2, (r + 2) * sy, r + 2, (r + 2) * sy, (dx, dy) => {
      const X = dx / r, Y = dy / (r * sy), q = hypot(X, Y), th = (atan2(Y, X) + PI) / TAU; if (q > 1.03 || th > k * 1.02) return 0;
      let v = 0; if (abs(q - .98) < L * 1.3) v = 1; else if (abs(q - .8) < L) v = .75; else if (abs(q - .3) < L) v = .7;
      else if (q > .83 && q < .94) { const m = ((th + rot * .6 / TAU) * 24 % 1 + 1) % 1, id = floor((th + rot * .6 / TAU) * 24 + 48); if (m > .3 && m < .7 && rnd(id, 5) > .25) v = .55 + .3 * rnd(id, floor(q * 40)); }
      else if (q < .79) for (const [ax, ay, bx, by] of seg) { const ux = bx - ax, uy = by - ay, m = clamp(((X - ax) * ux + (Y - ay) * uy) / (ux * ux + uy * uy)); if (hypot(X - ax - ux * m, Y - ay - uy * m) < L) { v = .85; break; } }
      return v ? v + .12 : fill && q < 1 ? .01 + (BAYER[(floor(dy * D) & 3) * 4 + (floor(dx * D) & 3)] > .3 ? .2 : -1) : 0;
    }, rp, .1);
  }
  // 둥근 보호막. k = 아래에서 차오른 정도, jar = 목과 굽이 있는 항아리 모양
  dome({ x, y, rx, ry, k = 1, ramp, seam, a = .5, sweep = -1, rows = 7, jar = 0 }) {
    const cy = y - ry * .9, soft = ramp.map((c, i) => fade([c], a * [.42, .5, .8, 1, 1][min(4, i)])[0]), half = ny => jar && ny < -.94 ? .72 : jar && ny < -.78 ? .56 : jar && ny > .92 ? .52 : Math.sqrt(max(0, 1 - ny * ny));
    this.field(x, cy, rx + 1, ry + 1, rx + 1, ry + 1, (dx, dy) => {
      const nx = dx / rx, ny = dy / ry, hw = half(ny); if (abs(ny) > 1 || abs(nx) > hw) return 0; const up = (1 - ny) / 2; if (up > k) return 0;
      const m = nx / max(.05, hw), u = Math.asin(m) / PI + .5, fr = (ny + 1) / 2 * rows, row = floor(fr), col = u * 6 + (row & 1) * .5, fu = col - floor(col), fv = fr - row, id = row * 11 + floor(col), by = BAYER[(floor((y + dy) * D) & 3) * 4 + (floor((x + dx) * D) & 3)];
      const line = fv / rows * ry * 2 < .75 || min(fu, 1 - fu) / 6 * rx * 2.6 < .7, rim = (hw - abs(nx)) * rx < 2.6 || (jar ? ny < -.95 || ny > .95 || abs(ny + .79) < .02 : nx * nx + ny * ny > .87), hi = m > -.74 && m < -.6 && ny > -.6 && ny < .05;
      if (k < 1 && up > k - .035) return 1.1; if (rim) return .62 + (nx < 0 ? .3 : 0) + by * .2; if (sweep >= 0 && abs(up - sweep) < .045 && up > .03) return by > .05 ? .85 : .45; if (hi) return 1.05;
      return line ? .5 : by > .02 - .3 * m * m ? .16 + rnd(id, 4) * .22 : 0;
    }, soft, .1);
    if (seam) for (let i = 0; i < 6; i++) { let px = x + (rnd(i, 21) - .5) * rx * 1.2, py = cy + (rnd(i, 22) - .6) * ry; for (let j = 0; j < 4; j++) { const nx = px + (rnd(i * 5 + j, 23) - .5) * 16, ny = py + 4 + rnd(i * 5 + j, 24) * 7, inn = (nx - x) ** 2 / rx ** 2 + (ny - cy) ** 2 / ry ** 2; if (inn > .8 || i / 6 > seam) break; this.line(px, py, nx, ny, j & 1 ? C('#ffe89a') : C('#ffc24a'), 1); px = nx; py = ny; } }
  }
  // 글자로 찍은 작은 도트 그림
  stamp(map, x, y, pal, { s = 1, flip = 0, out } = {}) {
    const h = map.length, w = map[0].length, X = Math.round(x * D - w * s / 2), Y = Math.round(y * D - h * s / 2);
    const go = () => { for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) { const c = pal[map[j][flip ? w - 1 - i : i]]; if (c) for (let b = 0; b < s; b++) for (let a = 0; a < s; a++) this.dot(X + i * s + a, Y + j * s + b, c); } };
    out ? this.layer(go, out) : go();
  }
}
window.FX = { D, TAU, clamp, lerp, eo, eo5, ei, io, rnd, noise, fbm, C, R, fade, Px };
})();
