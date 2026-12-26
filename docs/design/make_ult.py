#!/usr/bin/env python3
"""자른 스킬 그림(assets/incoming/fx-ult/cut, fx-five/cut)을 앱용(assets/fx/ult)으로 옮긴다. 다시 그리거나 늘리지 않는다.
스킬: 11컷 띠 그대로. 5인 절정: 화면 끝에 붙은 큰 덩어리와 떨어질 조각을 나눠, 조각은 한 줄로 모으고 자리를 five_bits.json에 적는다.
사용: python3 docs/design/make_ult.py  (Pillow, numpy 필요). ios/native-assets.txt에도 줄을 더한다."""
import json, os
import numpy as np
from PIL import Image
R = os.path.abspath(os.path.join(os.path.dirname(__file__), '../..')) + '/'
IN, OUT = R + 'assets/incoming/', R + 'assets/fx/ult/'
os.makedirs(OUT, exist_ok=True); names = []
def save(im, n): im.save(OUT + n, optimize=True); names.append(n)
for f in sorted(os.listdir(IN + 'fx-ult/cut')):
    n = f[:-4]
    if not f.endswith('.png') or n == 'dragon_a': continue
    im = Image.open(IN + 'fx-ult/cut/' + f).convert('RGBA'); s = im.height
    save(im.crop((0, 0, s * 11, s)), 'ult_' + n.replace('dragon_a_fix', 'dragon_a').replace('innkeeper_', '') + '.png')
APPROVED = ('ember', 'wall', 'step', 'warm')      # 대표가 확정한 5인 절정만 앱에 넣는다
bits = {}
for t in APPROVED:
    p = IN + f'fx-five/cut/five_{t}_cover_2.png'
    if not os.path.exists(p): continue
    a = np.asarray(Image.open(p).convert('RGBA')).copy(); H, W = a.shape[:2]; on = a[..., 3] > 0; seen = np.zeros((H, W), bool); parts = []; shards = []
    def grow(mask, y0, x0):
        q = [(y0, x0)]; seen[y0, x0] = True
        for y, x in q:
            for v in (y - 1, y, y + 1):
                for u in (x - 1, x, x + 1):
                    if 0 <= v < H and 0 <= u < W and mask[v, u] and not seen[v, u]: seen[v, u] = True; q.append((v, u))
        return q
    if t == 'wall':      # 방벽 수정 한 알씩: 금빛 테두리까지 베껴 파편으로 쓴다(방벽은 그대로 남는다). 날아오던 보라 공격과 큰 고리는 앱에서 쓰지 않는다(대표 의견, 2026-12-27)
        r, g, b = (a[..., i].astype(int) for i in range(3)); teal = on & (g > r + 45) & (g > 85)
        for y0, x0 in zip(*np.nonzero(teal)):
            if seen[y0, x0]: continue
            q = grow(teal, y0, x0)
            if not 40 <= len(q) <= 420: continue
            m = np.zeros((H + 2, W + 2), bool)
            for y, x in q: m[y:y + 3, x:x + 3] = True
            m = m[1:-1, 1:-1] & on; ys, xs = np.nonzero(m); box = (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1); c = np.where(m[..., None], a, 0)[box[1]:box[3], box[0]:box[2]].astype(np.uint8); shards.append((len(q), box, c))
        seen[:] = False; Y, X = np.mgrid[:H, :W]; dark = on & (X > 139) & (Y > 46) & (Y < 190) & (b > g + 8) & (b >= r - 4)
        for y0, x0 in zip(*np.nonzero(dark)):
            if seen[y0, x0]: continue
            q = grow(dark, y0, x0); ys, xs = [k[0] for k in q], [k[1] for k in q]; box = (min(xs), min(ys), max(xs) + 1, max(ys) + 1); c = np.zeros((box[3] - box[1], box[2] - box[0], 4), np.uint8)
            for y, x in q: a[y, x] = 0
        on = a[..., 3] > 0; seen[:] = False
    for y0, x0 in zip(*np.nonzero(on)):
        if seen[y0, x0]: continue
        q = [(y0, x0)]; seen[y0, x0] = True
        for y, x in q:
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    v, u = y + dy, x + dx
                    if 0 <= v < H and 0 <= u < W and on[v, u] and not seen[v, u]: seen[v, u] = True; q.append((v, u))
        ys, xs = [c[0] for c in q], [c[1] for c in q]; box = (min(xs), min(ys), max(xs) + 1, max(ys) + 1)
        if len(q) < 700 and box[3] <= H * .8 and box[1] > 0 and box[0] > 0 and box[2] < W:
            c = np.zeros((box[3] - box[1], box[2] - box[0], 4), np.uint8)
            for y, x in q: c[y - box[1], x - box[0]] = a[y, x]; a[y, x] = 0
            if t == 'wall' and (len(q) > 90 or c[c[..., 3] > 0][:, 0].mean() < 170): continue
            if len(q) >= 3: parts.append((len(q), box, c))
    parts.sort(key=lambda p: -p[0]); n0 = len(parts); parts += shards; w = sum(p[2].shape[1] + 1 for p in parts); h = max(p[2].shape[0] for p in parts); strip = np.zeros((h, w, 4), np.uint8); at = 0; rows = []
    for i, (_, b, c) in enumerate(parts): strip[:c.shape[0], at:at + c.shape[1]] = c; rows.append([at, c.shape[1], c.shape[0], int(b[0]), int(b[1]), 2 if i >= n0 else int(c[c[..., 3] > 0][:, 0].mean() > 170)]); at += c.shape[1] + 1
    save(Image.fromarray(a), f'five_{t}.png'); save(Image.fromarray(strip), f'five_{t}_bits.png'); bits[t] = rows; print(t, len(parts), 'pieces', [r[1:3] for r in rows[:6]])
json.dump(bits, open(OUT + 'five_bits.json', 'w'), separators=(',', ':')); names.append('five_bits.json')
L = R + 'ios/native-assets.txt'; old = [l for l in open(L).read().splitlines() if ' assets/fx/ult/' not in l]
open(L, 'w').write('\n'.join(old + [f'{n} assets/fx/ult/{n}' for n in names]) + '\n'); print(len(names), 'files')
