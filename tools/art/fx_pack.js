// 이펙트 조각을 그림 시트로 묶는 공통 부분. bake_fx.js와 bake_dot.js가 쓴다.
const zlib = require('zlib');
// 그림판에서 칠한 곳만 잘라 낸다. 돌려주는 값: [칸, 그림판 끝에 닿았는지]
function grab(px, ox, oy) { let x0 = 1e9, y0 = 1e9, x1 = -1, y1 = -1; const m = px.main, w = px.W; for (let y = 0; y < px.H; y++) for (let x = 0, k = y * w; x < w; x++, k++) if (m[k]) { if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; y1 = y; } if (x1 < 0) return [null, false];
  return [{ x: x0 - ox, y: y0 - oy, w: x1 - x0 + 1, h: y1 - y0 + 1, d: Uint32Array.from({ length: (x1 - x0 + 1) * (y1 - y0 + 1) }, (_, j) => m[(y0 + Math.floor(j / (x1 - x0 + 1))) * w + x0 + j % (x1 - x0 + 1)]) }, x0 === 0 || y0 === 0 || x1 === w - 1 || y1 === px.H - 1]; }
// cells: 시각마다 [뒤 칸, 앞 칸]
function pack(cells) { const n = cells.length, layers = [];
  [0, 1].forEach(li => { const L = cells.map((c, i) => ({ i, c: c[li] })).filter(k => k.c); if (!L.length) return;
    // 큰 칸부터 선반에 얹듯 채운다. 칸 사이는 1점 비운다
    const area = L.reduce((a, k) => a + (k.c.w + 1) * (k.c.h + 1), 0), iw = Math.min(2048, Math.max(...L.map(k => k.c.w + 1), Math.ceil(Math.sqrt(area) * 1.08))); let x = 0, y = 0, row = 0;
    for (const k of [...L].sort((a, b) => b.c.h - a.c.h)) { if (x + k.c.w + 1 > iw) { x = 0; y += row; row = 0; } k.x = x; k.y = y; x += k.c.w + 1; row = Math.max(row, k.c.h + 1); }
    const ih = y + row, img = new Uint32Array(iw * ih), at = Array(n).fill(null);
    for (const { i, c, x, y } of L) { for (let j = 0; j < c.h; j++) img.set(c.d.subarray(j * c.w, j * c.w + c.w), (y + j) * iw + x); at[i] = [x, y, c.w, c.h, -c.x, -c.y]; }
    layers.push({ back: li === 0, iw, ih, at, png: png(iw, ih, img) }); });
  return layers; }
// PNG: 256색 이하면 색표로, 넘으면 RGBA로
const CRC = Uint32Array.from({ length: 256 }, (_, n) => { for (let k = 0; k < 8; k++) n = n & 1 ? 0xedb88320 ^ (n >>> 1) : n >>> 1; return n; });
const chunk = (type, data) => { const b = Buffer.alloc(12 + data.length); b.writeUInt32BE(data.length, 0); b.write(type, 4, 'latin1'); data.copy(b, 8); let c = ~0; for (let i = 4; i < 8 + data.length; i++) c = CRC[(c ^ b[i]) & 255] ^ (c >>> 8); b.writeUInt32BE(~c >>> 0, 8 + data.length); return b; };
function png(w, h, px) {
  const map = new Map([[0, 0]]); for (const c of px) if (!map.has(c)) { map.set(c, map.size); if (map.size > 256) break; }
  const pal = map.size <= 256, bpp = pal ? 1 : 4, raw = Buffer.alloc((w * bpp + 1) * h), src = Buffer.from(px.buffer, px.byteOffset, px.byteLength);
  for (let y = 0; y < h; y++) { const o = y * (w * bpp + 1) + 1; if (pal) for (let x = 0; x < w; x++) raw[o + x] = map.get(px[y * w + x]); else src.copy(raw, o, y * w * 4, (y + 1) * w * 4); }
  const head = Buffer.alloc(13); head.writeUInt32BE(w, 0); head.writeUInt32BE(h, 4); head[8] = 8; head[9] = pal ? 3 : 6;
  const parts = [Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', head)];
  if (pal) { const p = Buffer.alloc(map.size * 3), t = Buffer.alloc(map.size); for (const [c, i] of map) { p[i * 3] = c & 255; p[i * 3 + 1] = c >>> 8 & 255; p[i * 3 + 2] = c >>> 16 & 255; t[i] = c >>> 24; } parts.push(chunk('PLTE', p), chunk('tRNS', t)); }
  parts.push(chunk('IDAT', zlib.deflateSync(raw, { level: 9 })), chunk('IEND', Buffer.alloc(0))); return Buffer.concat(parts);
}

module.exports = { grab, pack };
