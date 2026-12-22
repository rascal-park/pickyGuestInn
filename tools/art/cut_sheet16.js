#!/usr/bin/env node
// 16자세(4×4, 투명 배경) 시트를 게임 컷으로 자른다. 발 높이는 모두 같고, 서 있는 자세는 두 발의 가운데, 걷기는 머리 자리를 맞춘다.
// 쓰는 법: node tools/art/cut_sheet16.js && node tools/art/unify_guests.js bard potter courier ferryman
const fs = require('fs'), path = require('path'), DIR = path.join(__dirname, '../../docs/guest-preview/poses'), { readPng, writePng } = require('./restyle_monsters.js'), { max, min, round, abs, floor } = Math;
const W = 460, H = 420, CX = 230, FOOT = 380, C = 256;
// 컷 이름 → 시트의 [줄, 칸]
const BASE = { idle_0: [0, 0], idle_1: [0, 1], hit_0: [0, 3], hit_1: [0, 2], walk_0: [1, 0], walk_1: [1, 1], walk_2: [1, 2], walk_3: [1, 3], attack_0: [2, 0], attack_1: [2, 1], attack_2: [2, 2], attack_3: [2, 3], down_0: [3, 0], down_1: [3, 1], down_2: [3, 2], down_3: [3, 3] };
const SHEET = { potter: BASE, courier: BASE, ferryman: BASE, bard: { ...BASE, hit_0: [3, 0], hit_1: [0, 3] } };
const LOW = [246, 502, 757, 1013];   // 줄마다 발이 닿는 y
const px = (im, x, y) => (y * im.w + x) * 4, copy = (A, x, y, B, X, Y) => { const p = px(A, x, y), q = px(B, X, Y); for (let c = 0; c < 4; c++) B.d[q + c] = A.d[p + c]; };
/// 칸 하나를 떼어 낸다. 큰 덩어리만 남겨 음표, 놀람 선, 부스러기를 뺀다
function cell(im, r, c, least) { const o = { w: W, h: H, d: new Uint8Array(W * H * 4) }, seen = new Uint8Array(im.w * im.h), x0 = c * C, y0 = max(0, r * C - 4), y1 = min(im.h, r * C + C);
  for (let y = y0; y < y1; y++) for (let x = x0; x < x0 + C; x++) { const s = y * im.w + x; if (seen[s] || im.d[s * 4 + 3] < 128) continue; const q = [s]; seen[s] = 1; let cx = 0, cy = 0; for (let t = 0; t < q.length; t++) { const X = q[t] % im.w, Y = q[t] / im.w | 0; cx += X; cy += Y; for (let j = -1; j < 2; j++) for (let i = -1; i < 2; i++) { const z = (Y + j) * im.w + X + i; if (X + i >= 0 && X + i < im.w && Y + j >= 0 && Y + j < im.h && !seen[z] && im.d[z * 4 + 3] >= 128) { seen[z] = 1; q.push(z); } } }
    if (q.length < least || floor(cx / q.length / C) !== c || floor(cy / q.length / C) !== r) continue; for (const z of q) { const X = z % im.w - x0 - 128 + CX, Y = (z / im.w | 0) - LOW[r] + FOOT; if (X < 0 || Y < 0 || X >= W || Y >= H) continue; const p = (Y * W + X) * 4; o.d.set(im.d.subarray(z * 4, z * 4 + 3), p); o.d[p + 3] = 255; } }
  return o; }
const span = (o, y0, y1) => { let a = W, b = 0; for (let y = y0; y <= y1; y++) for (let x = 0; x < W; x++) if (o.d[px(o, x, y) + 3]) { a = min(a, x); b = max(b, x); } return [a, b]; };
const shift = (o, dx) => { const n = { w: W, h: H, d: new Uint8Array(W * H * 4) }; for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { const X = x - dx; if (X >= 0 && X < W) copy(o, X, y, n, x, y); } return n; };
/// 머리 가로 자리: 정수리 아래 60점의 무게중심
const headX = o => { let top = 0; while (top < H && !o.d.subarray(top * W * 4, (top + 1) * W * 4).some(Boolean)) top++; let s = 0, n = 0; for (let y = top + 10; y < top + 62; y++) for (let x = 0; x < W; x++) if (o.d[px(o, x, y) + 3]) { s += x; n++; } return s / n; };
/// 세워 든 노 한 자루를 떼어 낸다 (손이 가린 자리는 바로 아래 자루로 잇는다). 뿌리는 노 끝(물갈퀴 쪽) 가운데
function oarOf(im) { const o = { w: 30, h: 172, d: new Uint8Array(30 * 172 * 4) }; for (let y = 0; y < 172; y++) for (let x = 0; x < 30; x++) { let sy = 77 + y; if (sy > 126 && sy < 156) sy = 158 + (sy % 8); const X = 155 + x, p = px(im, X, sy); if (im.d[p + 3] < 128 || X < 158 || (sy < 200 && (X < 166 || X > 182))) continue; copy(im, X, sy, o, x, y); o.d[px(o, x, y) + 3] = 255; } return o; }
/// 노를 (bx, by)에 끝을 두고 deg만큼 오른쪽으로 기울여 그린다. front가 아니면 몸 뒤에 놓는다
function put(o, oar, bx, by, deg, front) { const a = deg * Math.PI / 180, cs = Math.cos(a), sn = Math.sin(a); for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { const dx = x - bx, dy = y - by, X = round(18.5 + dx * cs + dy * sn), Y = round(169 - dx * sn + dy * cs); if (X < 0 || Y < 0 || X >= 30 || Y >= 172 || !oar.d[px(oar, X, Y) + 3] || (!front && o.d[px(o, x, y) + 3])) continue; copy(oar, X, Y, o, x, y); } }
const topOf = o => { let t = 0; while (!o.d.subarray(t * W * 4, (t + 1) * W * 4).some(Boolean)) t++; return t; };
/// A의 얼굴을 B에 옮긴다. 상자는 머리 가운데와 정수리에서 잰다. 자리는 모자(머리 위쪽)가 겹치도록 찾는다
function face(A, B, x0, y0, x1, y1) { const best = [1e12, 0, 0], hx = round(headX(A)), top = topOf(A); for (let dy = -12; dy <= 12; dy++) for (let dx = -30; dx <= 30; dx++) { let s = 0; for (let y = top + 4; y < top + 40; y += 2) for (let x = hx - 30; x < hx + 34; x += 2) { const p = px(A, x, y), q = px(B, x + dx, y + dy); s += abs(A.d[p] - B.d[q]) + abs(A.d[p + 1] - B.d[q + 1]) + abs(A.d[p + 2] - B.d[q + 2]); } if (s < best[0]) best.splice(0, 3, s, dx, dy); }
  for (let y = top + y0; y < top + y1; y++) for (let x = hx + x0; x < hx + x1; x++) if (A.d[px(A, x, y) + 3] && B.d[px(B, x + best[1], y + best[2]) + 3]) copy(A, x, y, B, x + best[1], y + best[2]); }
/// 허리 위를 n점 내려 숨 쉬는 컷을 만든다
function sink(o, n, waist) { for (let y = waist; y >= n; y--) for (let x = 0; x < W; x++) copy(o, x, y - n, o, x, y); }
const FIX = {
  courier(F) { // 대기 두 컷에서 편지 든 팔이 오르내리지 않게, 첫 컷에 감은 눈만 옮긴다
    const shut = F.idle_1; F.idle_1 = { ...F.idle_0, d: Uint8Array.from(F.idle_0.d) }; face(shut, F.idle_1, -5, 40, 32, 60); sink(F.idle_1, 2, FOOT - 80);
    // 걷기 첫 컷에만 있는 편지를 빼고, 다른 걸음의 주먹을 돌려 붙인다
    const A = F.walk_2, B = F.walk_0, ex = 268 - B.dx, ey = 297; for (let y = ey; y < ey + 45; y++) for (let x = ex; x < ex + 45; x++) B.d.fill(0, px(B, x, y), px(B, x, y) + 4); const cs = Math.cos(.78), sn = Math.sin(.78), sx = 262 - A.dx, sy = 295; for (let y = ey - 12; y < ey + 45; y++) for (let x = ex - 14; x < ex + 45; x++) { const dx = x - (267 - B.dx), dy = y - 297, X = round(dx * cs + dy * sn), Y = round(-dx * sn + dy * cs); if (X < 0 || X > 28 || abs(Y) > 11 || !A.d[px(A, sx + X, sy + Y) + 3]) continue; copy(A, sx + X, sy + Y, B, x, y); } },
  bard(F, im) { // 걷기 마지막 컷의 놀란 얼굴을 앞 컷의 얼굴로 바꾼다
    face(F.walk_2, F.walk_3, 1, 48, 37, 81);
    sink(F.idle_1, 2, FOOT - 72);
    // 연주 컷에 그려진 빛 고리를 지운다: 자세가 같은 옆 컷에서 망토, 소매, 악기 아래쪽을 가져온다. 이펙트는 앱이 따로 그린다
    const S = F.attack_2, R = F.attack_3, X = x => x + 535 - 2 * C - 128 + CX, Y = y => y + 530 - LOW[2] + FOOT, part = (poly, dx, dy) => { for (let y = 0; y < 235; y++) for (let x = 0; x < 185; x++) { let c = false; for (let i = 0, j = poly.length - 1; i < poly.length; j = i++) { const [a, b] = poly[i], [e, f] = poly[j]; if ((b > y) !== (f > y) && x < (e - a) * (y - b) / (f - b) + a) c = !c; } if (c) copy(R, X(x) + dx, Y(y) + dy, S, X(x), Y(y)); } };
    part([[30, 114], [56, 114], [60, 127], [80, 130], [80, 160], [54, 160], [44, 150], [30, 150]], -9, -9); part([[128, 112], [140, 112], [151, 94], [174, 94], [174, 152], [126, 152]], 1, -8); part([[78, 133], [128, 122], [128, 154], [80, 158]], -1, -8); },
  ferryman(F, im) { const oar = oarOf(im); put(F.hit_1, oar, F.hit_1.ax + 37, FOOT, 0); put(F.down_0, oar, 288, FOOT, 14); for (const f of ['down_1', 'down_2']) put(F[f], oar, 160, FOOT + 4, 90, 1); },
};
if (require.main === module) for (const id of process.argv.length > 2 ? process.argv.slice(2) : Object.keys(SHEET)) { const im = readPng(path.join(DIR, 'sheet16', id + '.png')), F = {}; for (const f in SHEET[id]) F[f] = cell(im, ...SHEET[id][f], 300);
  const s = [], h0 = headX(F.idle_0), [a0, b0] = span(F.idle_0, FOOT - 14, FOOT); const oarW = id === 'ferryman' ? 26 : 0, mid0 = (a0 + b0 - oarW) / 2; for (const f in F) { let dx = 0; const [a, b] = span(F[f], FOOT - 14, FOOT); if (f.startsWith('walk')) dx = CX + (h0 - mid0) + 3 - headX(F[f]); else if (f.startsWith('idle')) dx = CX - mid0; else if (/^attack|^hit_1|^down_0/.test(f)) dx = CX - (a + b) / 2; s.push(f + ':' + round(dx)); const ax = CX; F[f].dx = round(dx); F[f].ax = CX - round(dx); }
  if (FIX[id]) FIX[id](F, im); for (const f in F) writePng(path.join(DIR, 'cuts16', id, f + '.png'), W, H, shift(F[f], F[f].dx).d); console.log(id, s.join(' ')); }
