#!/usr/bin/env node
// 한 장에 6자세(대기, 걷기 2, 공격 2, 쓰러짐)가 늘어선 회색 배경 그림을 오려 게임의 16컷 이름으로 나눈다. 없는 컷은 받은 자세를 옮기거나 기울여 채운다.
// 쓰는 법: node tools/art/cut_poses.js && node tools/art/unify_guests.js ferryman courier potter bard
const fs = require('fs'), path = require('path'), DIR = path.join(__dirname, '../../docs/guest-preview/poses'), { readPng, writePng } = require('./restyle_monsters.js'), { abs, max, min, round } = Math;
// 자세마다 몸의 가운데 x
const MID = { ferryman: [108, 320, 512, 715, 932, 1180], courier: [132, 350, 563, 770, 972, 1185], potter: [130, 346, 563, 770, 972, 1195], bard: [130, 351, 565, 774, 972, 1195] };
// 움직이는 데 쓰는 자리. face [왼눈, 오른눈, 입] 상자, hem 옷자락 높이(몸이 다리 앞으로 내려앉는다), neck [목 x, y, 머리 왼쪽, 오른쪽], oar [노가 시작하는 x, 손 위, 손 아래]
const RIG = {
  ferryman: { 0: { face: [[101, 296, 116, 308], [127, 296, 135, 308], [115, 314, 124, 318]], neck: [112, 326, 60, 150], oar: [152, 343, 371] }, 1: { keepX: 52 }, 3: { face: [[713, 313, 729, 326], [738, 313, 746, 326], [725, 333, 735, 338]], neck: [722, 346, 674, 762] } },
  courier: { 0: { face: [[123, 303, 138, 317], [149, 303, 158, 317], [138, 322, 148, 327]], neck: [133, 336, 78, 163] }, 3: { face: [[757, 313, 772, 327], [783, 313, 792, 327], [770, 333, 781, 338]], neck: [768, 349, 714, 814], hem: 73 }, stamp: [1, 389, 397, 432, 435, 208, 12] },
  potter: { 0: { face: [[120, 314, 134, 327], [144, 314, 150, 327], [132, 332, 141, 337]], neck: [128, 346, 64, 168] }, 3: { face: [[783, 321, 798, 334], [805, 321, 812, 334], [792, 340, 802, 345]], neck: [790, 354, 737, 832] } },
  bard: { 0: { face: [[120, 308, 136, 321], [147, 308, 156, 321], [135, 327, 146, 332]], neck: [133, 343, 60, 180] }, 3: { face: [[772, 323, 788, 337], [797, 323, 806, 337], [784, 342, 795, 348]], neck: [783, 357, 710, 834], hem: 57 } },
};
const W = 460, H = 420, CX = 230, FOOT = 380;
for (const id in MID) { const { w, h, d } = readPng(path.join(DIR, id + '.png')), n = w * h, bg = d.slice(8, 11), gray = i => { const r = d[i * 4], g = d[i * 4 + 1], b = d[i * 4 + 2]; return abs(r - bg[0]) < 16 && abs(g - bg[1]) < 16 && abs(b - bg[2]) < 16 && max(r, g, b) - min(r, g, b) < 9; };
  // 배경: 가장자리에서 이어진 회색, 그리고 팔·다리 사이에 갇힌 회색 덩어리
  const off = new Uint8Array(n), seen = new Uint8Array(n), flood = (s, ok) => { const q = [s]; seen[s] = 1; for (let t = 0; t < q.length; t++) { const x = q[t] % w, y = q[t] / w | 0; for (const [X, Y] of [[x + 1, y], [x - 1, y], [x, y + 1], [x, y - 1]]) { const j = Y * w + X; if (X >= 0 && Y >= 0 && X < w && Y < h && !seen[j] && ok(j)) { seen[j] = 1; q.push(j); } } } return q; };
  for (let i = 0; i < n; i++) if (!seen[i] && gray(i)) { const q = flood(i, gray); if (q.length > 14) q.forEach(j => off[j] = 1); }
  // 외곽선 바깥에 남은 배경 번짐을 벗긴다 (어두운 외곽선에서 멈춘다)
  for (let t = 0; t < 4; t++) { const cut = []; for (let i = w; i < n - w; i++) if (!off[i] && (off[i - 1] || off[i + 1] || off[i - w] || off[i + w]) && d[i * 4] * .3 + d[i * 4 + 1] * .59 + d[i * 4 + 2] * .11 > 82) cut.push(i); cut.forEach(i => off[i] = 1); }
  // 남은 덩어리 가운데 큰 것만 인물이다 (배경 얼룩과 워터마크 제외)
  seen.fill(0); const keep = new Uint8Array(n), runs = MID[id].map(() => [w, 0]); for (let i = 0; i < n; i++) if (!seen[i] && !off[i]) { const q = flood(i, j => !off[j]); if (q.length > 150 && q[0] / w < h * .75) { let sx = 0; q.forEach(j => sx += j % w); sx /= q.length; let p = 0; MID[id].forEach((m, k) => { if (abs(m - sx) < abs(MID[id][p] - sx)) p = k; }); q.forEach(j => { keep[j] = p + 1; runs[p][0] = min(runs[p][0], j % w); runs[p][1] = max(runs[p][1], j % w); }); } }
  let base = 0; for (let i = 0; i < n; i++) if (keep[i] === 1) base = max(base, i / w | 0);
  // 표정: 눈과 입 자리를 살색으로 덮고 감은 눈, 찡그린 눈, 벌린 입을 그린다
  const paint = (p, mood) => { const F = RIG[id][p], D = Uint8Array.from(d), set = (x, y, c) => { const i = (round(y) * w + round(x)) * 4; D[i] = c[0]; D[i + 1] = c[1]; D[i + 2] = c[2]; }, [L, R, M] = F.face, sx = R[0] - 3, skin = y => { const i = (round(y) * w + sx) * 4; return [d[i], d[i + 1], d[i + 2]]; }, ink = [62, 28, 32];
    const line = (x0, y0, x1, y1, r) => { for (let t = 0; t <= 40; t++) { const x = x0 + (x1 - x0) * t / 40, y = y0 + (y1 - y0) * t / 40; for (let j = -r; j <= r; j += .5) for (let i = -r; i <= r; i += .5) if (Math.hypot(i, j) <= r) set(x + i, y + j, ink); } };
    [L, R].forEach(([x0, y0, x1, y1], k) => { for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) set(x, y, skin(y)); const cy = (y0 + y1) / 2 + 1, a = x0 + 2, b = x1 - 1, m = (a + b) / 2;
      if (mood === 'shut') { line(a, cy, m - 1.5, cy + 3, 1.1); line(m - 1.5, cy + 3, m + 1.5, cy + 3, 1.1); line(m + 1.5, cy + 3, b, cy, 1.1); } else if (k) { line(b, cy - 4, a, cy, 1.2); line(a, cy, b, cy + 4, 1.2); } else { line(a, cy - 4, b, cy, 1.2); line(b, cy, a, cy + 4, 1.2); } });
    if (mood === 'wince') { const [x0, y0, x1, y1] = M, cx = (x0 + x1) / 2, cy = (y0 + y1) / 2; for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) set(x, y, skin(y)); for (let j = -4; j <= 4; j++) for (let i = -5; i <= 5; i++) { const q = Math.hypot(i / 4.6, j / 3.6); if (q < 1) set(cx + i, cy + j, q > .68 ? ink : [176, 62, 58]); } } return D; };
  /// 자세 p를 움직여 저장한다. lean 뒤로 기울임 · head 고개(도, +는 숙임) · legs 다리를 접은 비율 · stride 발 사이 간격 · spin 그림째 돌리기 · mood 표정
  const save = (f, p, o = {}) => { const im = new Uint8Array(W * H * 4), [a, b] = runs[p], me = p + 1, m0 = MID[id][p], D = o.mood ? paint(p, o.mood) : d; let low = 0; for (let i = 0; i < n; i++) if (keep[i] === me) low = max(low, i / w | 0); const by = p === 5 ? low : base;
    const F = (RIG[id][p] || {}), [nx, ny, hx0, hx1] = F.neck || [0, -1, 0, -1], A = (o.head || 0) * Math.PI / 180, cs = Math.cos(A), sn = Math.sin(A), oar = o.legs && F.oar, BOOT = 38, HIP = 108, lg = o.legs || 1, hem = o.legs && F.hem, drop = hem ? 46 * (1 - lg) : (HIP - BOOT) * (1 - lg), spin = (o.spin || 0) * Math.PI / 180;
    const has = (x, y) => x >= a && x <= b && y >= 0 && y < h && keep[y * w + x] === me, isHead = (x, y) => x >= hx0 && x <= hx1 && y < ny, isOar = (x, y) => oar && x >= oar[0] && !(y >= oar[1] && y <= oar[2]);
    const bodyAt = (x, up) => { const u = hem ? (up >= hem - drop ? up + drop : -99) : up < BOOT ? up : up < HIP - drop ? BOOT + (up - BOOT) / lg : up + drop; let y = round(by - u - (u > 95 ? o.sink || 0 : 0)); let X = x; if (o.stride && u < 80 && x > a + (F.keepX || 0)) X = m0 + (x - m0) / (1 - (1 - o.stride) * (1 - max(u, 0) / 80)); X = round(X); return [X, y]; };
    const at = (X, Y) => { let x = X - CX + m0 - (o.dx || 0), up = FOOT - Y + (o.dy || 0); if (spin) { const px = x - a, q = px * Math.cos(spin) + up * Math.sin(spin); up = -px * Math.sin(spin) + up * Math.cos(spin); x = a + q; } x += up * (o.lean || 0);
      if (A) { const [bx, u0] = [nx, by - ny - (o.legs ? drop : 0)], ux = x - bx, uy = up - u0, x1 = round(bx + ux * cs - uy * sn), y1 = round(ny - (ux * sn + uy * cs)); if (isHead(x1, y1 - 6) && has(x1, y1) && !isOar(x1, y1)) return (y1 * w + x1) * 4; }
      const [bx, y] = bodyAt(x, up); if (has(bx, y) && !(A && isHead(bx, y + 12)) && !isOar(bx, y)) return (y * w + bx) * 4;
      if (hem && up < hem - drop * .6) { const lx = round(x), ly = round(by - up); if (has(lx, ly)) return (ly * w + lx) * 4; }
      if (oar) { const ox = round(x), oy = round(by - up), sy = oy >= oar[1] - 4 && oy <= oar[2] + 4 ? oar[1] - 8 : oy; if (ox >= oar[0] && has(ox, sy)) return (sy * w + ox) * 4; }
      if (o.stamp) { const [q, x0, y0, x1, y1, sx, sy] = o.stamp, ox = round(x) - sx, oy = round(by - up) - sy; if (ox >= x0 && ox <= x1 && oy >= y0 && oy <= y1 && keep[oy * w + ox] === q + 1) return (oy * w + ox) * 4; } return -1; };
    for (let Y = 0; Y < H; Y++) for (let X = 0; X < W; X++) { const i = at(X, Y); if (i >= 0) im.set([D[i], D[i + 1], D[i + 2], 255], (Y * W + X) * 4); }
    writePng(path.join(DIR, 'cuts', id, f + '.png'), W, H, im); };
  fs.mkdirSync(path.join(DIR, 'cuts', id), { recursive: true });
  const crouch = id === 'ferryman' ? 0 : 3;
  save('idle_0', 0); save('idle_1', 0, { sink: 2, mood: 'shut' });
  save('walk_0', 1); save('walk_1', 1, { stride: .55, dy: 1 }); save('walk_2', 2, { dy: 3, stamp: RIG[id].stamp }); save('walk_3', 1, { stride: .55, dy: 1 });
  save('attack_0', 3); save('attack_1', 3, { dx: -6, lean: .09, head: -4 }); save('attack_2', 4, { dx: 8 }); save('attack_3', 3, { sink: 2 });
  save('hit_0', 3, { dx: -8, lean: .2, head: -9, mood: 'wince' }); save('hit_1', 3, { dx: -4, lean: .07, head: 6, legs: .86, mood: 'wince' });
  save('down_0', 3, { dx: -4, lean: .1, head: 4, legs: .8, mood: 'wince' }); save('down_1', crouch, { head: 15, legs: .3, lean: crouch ? -.06 : 0, mood: 'shut' }); save('down_2', 5, { spin: 20 }); save('down_3', 5); console.log(id, JSON.stringify(runs), base); }
