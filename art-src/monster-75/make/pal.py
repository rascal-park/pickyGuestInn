# art-src/dawn-boss-trial 의 팔레트 규칙과 같은 함수
import numpy as np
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


