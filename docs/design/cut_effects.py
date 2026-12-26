#!/usr/bin/env python3
"""받은 이펙트 원본을 도트 하나당 1px로 옮겨 cut/에 둔다(Pillow, numpy 필요). 도트 가운데 색을 그대로 집는 Nearest Neighbor만 쓴다.
시트는 64×64칸 11컷(12번 칸은 비움), 화면 덮는 그림은 384×216. 배경색이 섞인 가장자리 도트만 정해 둔 다섯 색 가운데 하나로 되돌린다.
사용: python3 docs/design/cut_effects.py hunter_a five_ember_cover_2 ..."""
import os, sys
import numpy as np
from PIL import Image
sys.dont_write_bytecode = True
import effect_prompts as E
R = os.path.abspath(os.path.join(os.path.dirname(__file__), '../..')) + '/assets/incoming/'
# 원본에 남은 흠: 파일 -> (칸, 왼쪽, 위, 오른쪽, 아래, 회색만 지움)
SPOTS = {'librarian_a': [(10, 0, 20, 34, 48)]}
def cut(name):
    five = name.startswith('five'); who = name.rsplit('_', 2 if five else 1)[0]; who = next(k for k in (who, name.rsplit('_', 1)[0], name) if k in E.WHO)
    folder = R + ('fx-five/' if five else 'fx-ult/'); a = np.asarray(Image.open(folder + name + '.png').convert('RGB')).astype(float)
    W, H = (384, 216) if 'cover' in name else (256, 192); h, w = a.shape[:2]
    g = a[((np.arange(H) + .5) * h / H).astype(int)][:, ((np.arange(W) + .5) * w / W).astype(int)]
    bg = np.array([0, 255, 0.] if E.WHO[who][2] == E.GREEN else [255, 0, 255.])
    over = g[:, :, 1] - g[:, :, [0, 2]].max(2) if bg[1] else g[:, :, [0, 2]].min(2) - g[:, :, 1]
    pal = np.array([[int(c[i:i+2], 16) for i in (1, 3, 5)] for c in E.WHO[who][1].split()], float); out = np.zeros((H, W, 4), np.uint8)
    out[..., :3] = g; out[..., 3] = np.where(over < 150, 255, 0)
    for y, x in zip(*np.nonzero((over >= 12) & (over < 150))):
        c = g[y, x]; best = None
        for p in pal:
            if who == 'five_wall' and p[1] > p[0] + 60 and c[1] < c[0] + 10: continue      # 보라 조각에 청록이 섞여 들지 않게
            t = float(np.clip(((c - p) @ (bg - p)) / ((bg - p) @ (bg - p)), 0, 1)); d = np.linalg.norm(c - (1 - t) * p - t * bg)
            if best is None or d < best[0]: best = (d, t, p)
        out[y, x] = (*best[2], 0 if best[1] > .5 else 255)
    r, gr, b = (g[..., i] for i in range(3)); stain = {'five_step': (gr > r + 30) & (b - gr < 40), 'five_warm': (gr > r - 25) & (r < 235)}.get(who)      # 배경 초록이 물든 가장자리 도트. 두 그림의 다섯 색에는 없는 색조
    if stain is not None: out[stain & (np.abs(pal[:, None, None] - g).max(-1).min(0) > 24)] = 0
    if who == 'five_wall':      # 배경 자주가 번진 곳: 바닥 끝은 잘라 내고, 금빛 테두리는 금색으로 되돌린다
        Y, X = np.mgrid[:H, :W]; pink = (r > g[..., 1]) & (b > gr - 28) & (r > 90); floor = (Y > 160) & (X > 125) & (b < 160)
        out[floor & (pink | (over >= 12)) & ~((b > r - 20))] = 0; out[pink & ~floor & (r > 180) & (gr < 215) & (X > 60) & (Y > 36), :3] = pal[7]
    if 'cover' not in name:
        if name == 'giant_b':      # 원본 1~7번 칸을 가로지르는 한 줄짜리 땅금
            for y in range(1, 191):
                o = out[y, :, 3] > 0; out[y, o & (out[y-1, :, 3] == 0) & (out[y+1, :, 3] == 0) & (g[y].max(1) < 110)] = 0
        for n, x0, y0, x1, y1 in SPOTS.get(name, []):
            c = out[(n-1)//4*64:(n-1)//4*64+64, (n-1)%4*64:(n-1)%4*64+64][y0:y1, x0:x1]; v = c[..., :3].astype(int); c[(v.max(2) - v.min(2) < 60) & (v.max(2) < 150)] = 0
        out = np.concatenate([out[i//4*64:i//4*64+64, i%4*64:i%4*64+64] for i in range(11)], 1)
    os.makedirs(folder + 'cut', exist_ok=True); out[out[..., 3] == 0] = 0; Image.fromarray(out).save(folder + 'cut/' + name + '.png', optimize=True); print(name, out.shape[1], 'x', out.shape[0])
for n in sys.argv[1:]: cut(n)
