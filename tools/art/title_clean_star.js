// 받은 여관 그림 오른쪽 아래의 반투명 별(가운데 1224,636, 반지름 24)을 벗겨 낸다. 보이는 색 = 원래 색 x (1-a) + 흰색 x a 를 거꾸로 푼다. a는 경계 안팎의 색을 비교해 잰 값.
// node tools/art/title_clean_star.js <그림.png> ... : 같은 자리에 덮어쓴다. 한 그림에 한 번만 돌린다.
const { readPng, writePng } = require('./restyle_monsters.js');
const X = 1194, Y = 606, N = 61, A = +process.env.STAR_A || .295, P = .75, R = 24 ** P, CX = 1224.5, CY = 636.5;
const m = new Float64Array(N * N);
for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) { let c = 0; for (let j = 0; j < 8; j++) for (let i = 0; i < 8; i++) if (Math.abs(X + x + (i + .5) / 8 - CX) ** P + Math.abs(Y + y + (j + .5) / 8 - CY) ** P < R) c++; m[y * N + x] = c / 64; }
for (const f of process.argv.slice(2)) { const im = readPng(f), o = new Float64Array(N * N * 3), K = (x, y) => m[y * N + x];
  for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) for (let c = 0; c < 3; c++) o[(y * N + x) * 3 + c] = (im.d[((Y + y) * im.w + X + x) * 4 + c] - 255 * K(x, y) * A) / (1 - K(x, y) * A);
  // 경계 한 칸은 덮인 정도를 정확히 알 수 없어, 덮이지 않았거나 다 벗겨진 이웃의 가운데 값으로 메운다.
  const edge = (x, y) => { let a = 1, b = 0; for (let j = -1; j <= 1; j++) for (let i = -1; i <= 1; i++) if (!i || !j) { a = Math.min(a, K(x + i, y + j)); b = Math.max(b, K(x + i, y + j)); } return b > 0 && a < 1; };
  for (let y = 2; y < N - 2; y++) for (let x = 2; x < N - 2; x++) { const e = edge(x, y); if (!e && !K(x, y)) continue;
    for (let c = 0; c < 3; c++) { let v = o[(y * N + x) * 3 + c]; if (e) { let s = 0, w = 0; for (let j = -2; j <= 2; j++) for (let i = -2; i <= 2; i++) if (!edge(x + i, y + j)) { const g = 1 / (i * i / 2 + j * j * 2); s += o[((y + j) * N + x + i) * 3 + c] * g; w += g; } if (w) v = s / w; }
      im.d[((Y + y) * im.w + X + x) * 4 + c] = Math.max(0, Math.min(255, Math.round(v))); } }
  writePng(f, im.w, im.h, im.d); }
