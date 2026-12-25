#!/usr/bin/env python3
"""게임 그림 전부를 같은 규격의 96판·128판으로 뽑는다 (옛 docs/44 규칙, 저장소에 없음).

여관주인(원본 키 152점)이 84칸·112칸이 되는 배율을 모든 그림에 똑같이 쓴다. 그래서 화면에서 점 크기가 하나로 맞는다.
Nearest Neighbor 로 고르기만 하고, 색은 원본에 있는 색만 쓰고, 반투명은 점을 성기게 찍어 대신한다.
  python tools/sprite/design_sheet.py docs/design-preview/art (옛 경로, 저장소에 없음) [guest monster fx door map title]
"""
import argparse, glob, json, os, re, sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image
from cast_sheet import CAST, ROOT, SPEC, make, phase

CELL = {96: 152 / 84, 128: 152 / 112}             # 원본 점 몇 개가 한 칸이 되는지 (1pt 에 1.5점인 그림)
CAP = {"small": {96: 32, 128: 48}, "scene": {96: 64, 128: 96}}  # 색 수: 캐릭터·몬스터·문·이펙트 / 화면을 채우는 그림
SCREEN = (874, 402)                               # 기준 화면 (pt)
BAYER = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + .5) * 16


def lab(c):
    v = np.asarray(c, float).reshape(-1, 3) / 255; v = np.where(v <= .04045, v / 12.92, ((v + .055) / 1.055) ** 2.4)
    with np.errstate(all="ignore"):  # 맥용 numpy 는 곱셈에서 헛경고를 낸다. 값은 아래에서 확인한다
        m = v @ np.array([[.4124, .2126, .0193], [.3576, .7152, .1192], [.1805, .0722, .9505]]) / np.array([.9505, 1, 1.089])
    assert np.isfinite(m).all()
    f = np.where(m > .008856, np.cbrt(m), 7.787 * m + 16 / 116)
    return np.stack([116 * f[:, 1] - 16, 500 * (f[:, 0] - f[:, 1]), 200 * (f[:, 1] - f[:, 2])], 1)


pack = lambda c: (c[..., 0].astype(np.int64) << 16) | (c[..., 1].astype(np.int64) << 8) | c[..., 2]
unpack = lambda k: np.stack([k >> 16, k >> 8 & 255, k & 255], -1).astype(np.uint8)
far = lambda a, b: ((a[:, None] - b[None]) ** 2).sum(2)


def palette(keys, n):
    """원본에 실제로 있는 색에서 n개. colors.own_palette 와 같은 방법이고 색이 아주 많은 그림도 빨리 끝난다"""
    u, w = np.unique(keys, return_counts=True)
    if len(u) <= n: return u
    if len(u) > 4000:    # 비슷한 색끼리 묶고 그중 가장 많이 쓰인 진짜 색을 대표로
        b = (u >> 19 << 10) | ((u >> 11 & 31) << 5) | (u >> 3 & 31); o = np.lexsort((-w, b)); first = np.r_[True, b[o][1:] != b[o][:-1]]
        w = np.bincount(np.cumsum(first) - 1, w[o]); u = u[o][first]
    p = lab(unpack(u)); cen = [int(w.argmax())]; near = ((p - p[cen[0]]) ** 2).sum(1)
    while len(cen) < n: i = int((near * w ** .5).argmax()); cen.append(i); near = np.minimum(near, ((p - p[i]) ** 2).sum(1))
    c = p[cen]
    for _ in range(8):
        j = far(p, c).argmin(1); t = np.bincount(j, w, n)
        c = np.where(t[:, None] > 0, np.stack([np.bincount(j, w * p[:, i], n) for i in range(3)], 1) / np.maximum(t, 1)[:, None], c)
    d = far(p, c); out = []
    for i in range(n): k = int(d[:, i].argmin()); out.append(k); d[k] = np.inf
    return u[np.array(out)]


def snap(a, pal):
    """a: (..., 4). 있는 칸의 색을 목록에서 가장 가까운 색으로"""
    on = a[..., 3] > 0; u, inv = np.unique(pack(a[on]), return_inverse=True); q = lab(unpack(pal)); m = np.empty(len(u), int)
    for i in range(0, len(u), 20000): m[i:i + 20000] = far(lab(unpack(u[i:i + 20000])), q).argmin(1)
    out = np.zeros_like(a); out[on] = np.c_[unpack(pal[m[inv.ravel()]]), np.full(on.sum(), 255, np.uint8)]
    return out


def solid(a):
    """반투명을 없앤다: 투명한 만큼 점을 성기게"""
    h, w = a.shape[:2]; a = a.copy(); keep = a[..., 3] > np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w]
    a[~keep] = 0; a[keep, 3] = 255
    return a


def checker(a):
    """바둑판무늬 음영인 점: 위아래 옆은 모두 다른 색이고 대각선은 두 곳 넘게 나와 같다"""
    c = np.where(a[..., 3] > 0, pack(a), -1); p = np.pad(c, 1, constant_values=-9); m = p[1:-1, 1:-1]
    o = [p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]]; d = [p[:-2, :-2], p[:-2, 2:], p[2:, :-2], p[2:, 2:]]
    return (sum((x == m).astype(int) for x in d) >= 2) & (sum((x == m).astype(int) for x in o) == 0)


def pick(src, k, box, ox=0., oy=0., weave=False):
    """원본에서 k 점마다 하나씩. box = 기준점에서 센 칸 (x0,y0,x1,y1), ox·oy = 원본에서 기준점의 자리"""
    x0, y0, x1, y1 = box; h, w = src.shape[:2]
    xs, ys = (np.floor((np.arange(a, b) + .5) * k + o + 1e-6).astype(int) for a, b, o in ((x0, x1, ox), (y0, y1, oy)))
    out = np.zeros((y1 - y0, x1 - x0, 4), np.uint8); i, j = (ys >= 0) & (ys < h), (xs >= 0) & (xs < w)
    out[np.ix_(i, j)] = src[np.ix_(ys[i], xs[j])]
    if weave:   # 바둑판무늬는 그대로 고르면 네모 얼룩이 된다. 무늬의 짝이 맞게 바로 옆 점을 고른다 (그래도 원본에 있는 점이다)
        Y, X = np.meshgrid(ys, xs, indexing="ij"); cy, cx = np.meshgrid(np.arange(y0, y1), np.arange(x0, x1), indexing="ij")
        ok = (Y >= 0) & (Y < h) & (X >= 0) & (X < w - 1); Y, X = np.clip(Y, 0, h - 1), np.clip(X, 0, w - 2)
        ok &= checker(src)[Y, X] & ((X + Y + cx + cy) % 2 == 1); out[ok] = src[Y[ok], X[ok] + 1]
    return out


read = lambda p: np.array(Image.open(os.path.join(ROOT, p)).convert("RGBA"))
clean = lambda a: np.where(a[..., 3:] > 0, a, 0).astype(np.uint8)


def trim(frames):
    m = np.any([f[..., 3] > 0 for f in frames], 0); ys, xs = np.nonzero(m.any(1))[0], np.nonzero(m.any(0))[0]
    return (int(xs[0]), int(ys[0]), int(xs[-1]) + 1, int(ys[-1]) + 1) if len(xs) else (0, 0, 1, 1)


def put(frames, path, ax, ay):
    """장들을 한 파일로. 돌려주는 값: [칸 폭, 칸 높이, 한 줄에 몇 장, 장 수, 기준점 x, y]"""
    x0, y0, x1, y1 = trim(frames); w, h, n = x1 - x0, y1 - y0, len(frames); col = max(1, min(n, 4096 // w))
    out = np.zeros((h * -(-n // col), w * col, 4), np.uint8)
    for i, f in enumerate(frames): out[i // col * h:(i // col + 1) * h, i % col * w:(i % col + 1) * w] = f[y0:y1, x0:x1]
    os.makedirs(os.path.dirname(path), exist_ok=True); on = out[..., 3] > 0; u = np.unique(pack(out[on]))
    if len(u) < 256 and (out[on][:, 3] == 255).all():   # 색 번호 PNG (작다)
        idx = np.zeros(out.shape[:2], np.uint8); idx[on] = np.searchsorted(u, pack(out[on])) + 1
        im = Image.fromarray(idx, "P"); im.putpalette([0, 0, 0] + unpack(u).ravel().tolist()); im.save(path, transparency=0, optimize=True)
    else: Image.fromarray(out).save(path, optimize=True)
    return [w, h, col, n, ax - x0, ay - y0]


def motions(folder):
    d = {}
    for p in glob.glob(os.path.join(ROOT, folder, "*.png")):
        m = re.fullmatch(r"(.+)_(\d+)", os.path.basename(p)[:-4])
        if m: d.setdefault(m[1], []).append((int(m[2]), os.path.relpath(p, ROOT)))
    return {k: [p for _, p in sorted(v)] for k, v in sorted(d.items())}


def guest(cid, out):
    cuts = {m: [clean(read(p)) for p in v] for m, v in motions(f"assets/characters/{cid}/cuts").items()}; info = {}
    _, idle, q = make(cid); a = cuts["idle"][0]; h, w = a.shape[:2]; foot = int(np.nonzero(a[..., 3].any(1))[0].max()) + 1
    for m, fr in cuts.items(): info.setdefault(m, {})["g"] = put(fr, f"{out}/{cid}_{m}_g.png", w // 2, foot)
    for N, sp in SPEC.items():
        px, py = sp["pivot"]; k = q["size"][N][0] if cid != "innkeeper" else CELL[N]
        # 여관주인 대기는 제미나이 시안, 나머지 동작은 게임 그림이라 고르는 위치를 따로 찾지 않는다
        ox, oy = q["at"][N] if cid != "innkeeper" else (0, 0); bx = (-int(w / k), -int(h / k) - 1, int(w / k), 24)
        c = {m: [pick(f, k, bx, w / 2 - k / 2 + ox, foot - k / 2 + oy) for f in fr] for m, fr in cuts.items() if m != "idle"}
        I = [np.array(f, np.uint8).reshape(N, N, 4) for f in idle[N]]; every = np.concatenate([pack(f[f[..., 3] > 0]) for f in I * 3])
        if cid != "innkeeper": every = np.concatenate([every] + [pack(f[f[..., 3] > 0]) for v in c.values() for f in v])
        pal = palette(every, CAP["small"][N]); info["idle"][N] = put([snap(f, pal) for f in I], f"{out}/{cid}_idle_{N}.png", px, py)
        for m, v in c.items(): info[m][N] = put([snap(f, pal) for f in v], f"{out}/{cid}_{m}_{N}.png", -bx[0], -bx[1])
    return info


def monster(cid, out):
    t = open(os.path.join(ROOT, "ios/PickyGuestsInn/MonsterArt.swift")).read(); app = {"alpha_wolf": "wolf_alpha", "cave_bat": "bat"}.get(cid, cid)
    feet, dots = map(float, re.search(rf'"{app}": Entry\(.*?feet: ([\d.]+), dots: ([\d.]+)', t).groups()); cuts = {m: [clean(read(p)) for p in v] for m, v in motions(f"assets/monsters/{cid}/pixel").items()}; info = {}
    h, w = next(iter(cuts.values()))[0].shape[:2]; foot = round(h * feet)
    for m, fr in cuts.items(): info[m] = {"g": put(fr, f"{out}/{cid}_{m}_g.png", w // 2, foot), "dots": dots}
    for N in SPEC:
        k = CELL[N] * dots / 1.5; bx = (-int(w / 2 / k) - 1, -int(foot / k) - 1, int(w / 2 / k) + 1, int((h - foot) / k) + 1)
        c = {m: [solid(pick(f, k, bx, w / 2, foot)) for f in fr] for m, fr in cuts.items()}
        pal = palette(np.concatenate([pack(f[f[..., 3] > 0]) for v in c.values() for f in v]), CAP["small"][N])
        for m, v in c.items(): info[m][N] = put([snap(f, pal) for f in v], f"{out}/{cid}_{m}_{N}.png", -bx[0], -bx[1])
    return info


def fx(cid, out):
    kind, name = cid.split("/"); d = f"assets/fx/{kind}/"; pre = "fxb_" if kind == "baked" else "fxd_"; raw = json.load(open(os.path.join(ROOT, d + pre + "sheets.json")))[name]
    layers = [(read(d + pre + (raw.get("file") or name) + s + ".png"), raw[l]) for l, s in (("back", "_b"), ("front", "")) if raw.get(l)]
    cells = [c for _, l in layers for c in l if c]
    if not cells: return None   # 표에 이름만 있고 그림이 없는 이펙트
    n = max(len(l) for _, l in layers)
    x0, y0 = min(-c[4] for c in cells), min(-c[5] for c in cells); x1, y1 = max(c[2] - c[4] for c in cells), max(c[3] - c[5] for c in cells)
    x0, y0, x1, y1 = (int(np.floor(v)) for v in (x0, y0, x1 + 1, y1 + 1)); src = []
    for i in range(n):
        im = Image.new("RGBA", (x1 - x0, y1 - y0))
        for a, l in layers:
            if i < len(l) and l[i]:
                x, y, w, h, ax, ay = l[i]; x, y, w, h = map(int, (x, y, w, h)); t = Image.new("RGBA", im.size); t.paste(Image.fromarray(a[y:y + h, x:x + w]), (round(-ax) - x0, round(-ay) - y0)); im = Image.alpha_composite(im, t)
        src.append(clean(np.array(im)))
    f = f"{out}/{kind}_{name}"; info = {"g": put(src, f"{f}_g.png", -x0, -y0), "ms": raw["ms"]}
    for N, k in CELL.items():
        bx = (int(x0 // k), int(y0 // k), int(-(-x1 // k)), int(-(-y1 // k))); v = [solid(pick(s, k, bx, -x0, -y0, True)) for s in src]
        keys = np.concatenate([pack(s[s[..., 3] > 0]) for s in v]); info[N] = put([snap(s, palette(keys, CAP["small"][N])) for s in v] if len(keys) else v, f"{f}_{N}.png", -bx[0], -bx[1])
    return info


def door(cid, out):
    a = read(f"assets/doors/{cid}.png"); fr = [a[i // 8 * 240:i // 8 * 240 + 240, i % 8 * 240:i % 8 * 240 + 240] for i in range(48)]
    fr = [fr[0]] + [np.array(Image.alpha_composite(Image.fromarray(fr[0]), Image.fromarray(f))) for f in fr[1:]]; info = {"g": put(fr, f"{out}/{cid}_g.png", 0, 0)}
    for N, k in CELL.items():
        n = round(240 / k); v = [solid(pick(clean(f), 240 / n, (0, 0, n, n), weave=True)) for f in fr]; pal = palette(np.concatenate([pack(f[f[..., 3] > 0]) for f in v]), CAP["small"][N])
        info[N] = put([snap(f, pal) for f in v], f"{out}/{cid}_{N}.png", 0, 0)
    return info


def scene(cid, out):
    """화면을 채우는 그림: 지금 앱처럼 화면을 꽉 채운 크기를 칸 수로 바꾼다"""
    p = {"title": "assets/title/stage/%s_still.jpg", "battle": "assets/backgrounds/%s.png", "bg": "assets/ui/skin/%s.png"}[cid.split("_")[0]] % cid
    a = read(p)
    if cid[:5] == "title":   # 앱과 같은 자리와 크기의 로고. (874×402 화면에서 왼쪽 291.4, 위 16, 폭 291.2, 높이 89.6)
        u = a.shape[1] / SCREEN[0]; g = Image.fromarray(read("assets/title/stage/title_logo.png")).resize((round(291.2 * u), round(89.6 * u)), Image.NEAREST)
        t = Image.new("RGBA", (a.shape[1], a.shape[0])); t.paste(g, (round(291.4 * u), round(16 * u))); a = np.array(Image.alpha_composite(Image.fromarray(a), t))
    h, w = a.shape[:2]; pt = max(SCREEN[0] / w, SCREEN[1] / h); info = {"src": p, "g": [w, h, 1, 1, 0, 0], "pt": pt}
    for N, k in CELL.items():
        c = k / 1.5 / pt; W, H = round(w / c), round(h / c); v = pick(a, w / W, (0, 0, W, H), weave=True); pal = palette(pack(v).ravel(), CAP["scene"][N])
        info[N] = put([snap(v, pal)], f"{out}/{cid}_{N}.png", 0, 0)
        if cid[:5] == "title": info[f"pal{N}"] = [f"{x:06x}" for x in pal.tolist()]
    return info


def jobs(kind):
    ls = lambda p: sorted(os.path.basename(x) for x in glob.glob(os.path.join(ROOT, p)))
    if kind == "guest": return CAST
    if kind == "monster": return [x for x in ls("assets/monsters/*") if os.path.isdir(os.path.join(ROOT, "assets/monsters", x, "pixel"))]
    if kind == "fx": return [f"{k}/{n}" for k, f in (("baked", "fxb"), ("dot", "fxd")) for n in json.load(open(os.path.join(ROOT, f"assets/fx/{k}/{f}_sheets.json")))]
    if kind == "door": return [x[:-4] for x in ls("assets/doors/*.png")]
    return ["title_six", "title_hall"] if kind == "title" else [x[:-4] for x in ls("assets/backgrounds/*.png")] + ["bg_room", "bg_shop", "bg_board"]


def run(j):
    kind, cid, out = j
    try: return kind, cid, {"guest": guest, "monster": monster, "fx": fx, "door": door, "map": scene, "title": scene}[kind](cid, f"{out}/{kind}")
    except Exception as e: raise RuntimeError(f"{kind} {cid}: {e!r}") from e


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter); ap.add_argument("out"); ap.add_argument("kinds", nargs="*"); ap.add_argument("--part", default="0/1")
    a = ap.parse_args(); i, n = map(int, a.part.split("/")); kinds = a.kinds or ["title", "guest", "monster", "door", "map", "fx"]
    with ProcessPoolExecutor(5) as ex:
        got = {}
        for kind, cid, r in ex.map(run, [(k, c, a.out) for k in kinds for c in jobs(k)[i::n]]):
            if r: got.setdefault(kind, {})[cid] = r
            else: print("그림 없음:", kind, cid)
    for k, v in got.items():
        p = f"{a.out}/{k}{'' if n == 1 else i}.json"; json.dump(v, open(p, "w"), ensure_ascii=False, separators=(",", ":")); print(k, len(v), "개")
    if n == 1:   # 비교 페이지가 읽는 표
        have = {k: json.load(open(f"{a.out}/{k}.json")) for k in ("title", "guest", "monster", "door", "map", "fx") if os.path.exists(f"{a.out}/{k}.json")}
        open(os.path.join(a.out, "../data.js"), "w").write("window.D=" + json.dumps(have, ensure_ascii=False, separators=(",", ":")))
