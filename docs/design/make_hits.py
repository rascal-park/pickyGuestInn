#!/usr/bin/env python3
"""평타가 맞는 순간 4종(베기, 내려치기, 쏘기, 마법)을 도트로 그린다. 특정 손님의 물건이나 색이 없는 일반 이펙트다.
한 칸 64×64도트, 5칸, 반투명과 번짐 없음. 결과: assets/fx/hit/fxhit_<이름>_0..4.png (앱이 읽음) (numpy, Pillow 필요)"""
import os
import numpy as np
from PIL import Image
N = 64; Y, X = np.mgrid[0:N, 0:N] - 31.5; R = np.hypot(X, Y); A = np.arctan2(Y, X)
OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), '../../assets/fx/hit')) + '/'
PAL = {'slash': '#1D2A48 #6FA6E6 #C4E2FF #FFFFFF', 'blunt': '#3B2115 #E07B32 #FFC765 #FFF6DC', 'shot': '#33300F #D9B93A #FFF08A #FFFFFF', 'magic': '#28194A #8A62DE #CDB4FF #FFFFFF'}
def star(n, r1, r0, p=3., turn=0., jag=0., squash=1.):
    """n points of length r1 on a core of r0"""
    a = np.arctan2(Y, X * squash) + turn; r = np.hypot(X * squash, Y); k = np.floor(a * n / (2*np.pi) + .5).astype(int) % n
    long = 1 - jag * np.array([.0, .7, .25, 1., .1, .55, .35, .85, .15, .6, .3, .9])[k % 12]
    return r <= r0 + (r1 * long - r0) * np.abs(np.cos(a * n / 2)) ** (p * 2)
def diamond(cx, cy, w, h=None): return np.abs(X - cx) / w + np.abs(Y - cy) / (h or w) <= 1
def streak(a, r0, r1, w):
    """a short tapered line pointing away from the middle"""
    u = X*np.cos(a) + Y*np.sin(a); v = -X*np.sin(a) + Y*np.cos(a); t = np.clip((u - r0) / max(1e-6, r1 - r0), 0, 1)
    return (u >= r0) & (u <= r1) & (np.abs(v) <= w * np.sin(np.pi * (.12 + .88 * t)) + .3)
def sweep(s0, s1, th, rad=30., cx=17., cy=17.):
    """a blade's path: part of a big circle from the upper right to the lower left, thick in the middle. Gives (whole, bright edge)"""
    a = np.arctan2(Y - cy, X - cx); r = np.hypot(X - cx, Y - cy); s = 1 - ((a + 2*np.pi) % (2*np.pi) - np.pi*.82) / (np.pi*.86)
    t = np.clip((s - s0) / (s1 - s0), 0, 1); w = th * np.sin(np.pi * t) ** .8; d = rad - r; ok = (s > s0) & (s < s1)
    return ok & (d >= 0) & (d <= w), ok & (d >= 0) & (d <= w * .38 + .4)
def paint(name, i, layers):
    """layers: (mask, colour 1..3) from back to front; a one-dot dark line goes round everything"""
    pal = [[int(c[k:k+2], 16) for k in (1, 3, 5)] for c in PAL[name].split()]; o = np.zeros((N, N, 4), np.uint8); full = np.zeros((N, N), bool)
    for m, c in layers: full |= m; o[m] = (*pal[c], 255)
    e = np.zeros_like(full); e[1:] |= full[:-1]; e[:-1] |= full[1:]; e[:, 1:] |= full[:, :-1]; e[:, :-1] |= full[:, 1:]; o[e & ~full] = (*pal[0], 255)
    o[[0, -1]] = 0; o[:, [0, -1]] = 0; Image.fromarray(o).save(f'{OUT}fxhit_{name}_{i}.png')
def anyof(ms): return np.logical_or.reduce(list(ms))
def ring(r, w, gaps=0, turn=0.):
    m = np.abs(R - r) <= w
    return m & (np.cos(A * gaps + turn) > -.35) if gaps else m
def main():
    os.makedirs(OUT, exist_ok=True); pi = np.pi
    # 베기: 한 번 크게 긋고 가늘게 끊어짐
    b, e = sweep(.05, .5, 5); paint('slash', 0, [(b, 2), (e, 3)])
    b, e = sweep(.03, .97, 9.5); b2, _ = sweep(.07, .93, 6.5); paint('slash', 1, [(b, 1), (b2, 2), (e, 3)])
    b, e = sweep(.2, .98, 6); sp = anyof(streak(a, 13, 25, 1.4) for a in (-2.75, -1.95, .4, 1.2)); paint('slash', 2, [(b, 1), (e, 3), (sp, 2)])
    b, e = sweep(.45, .98, 4); b3, _ = sweep(.12, .36, 3); paint('slash', 3, [(b | b3, 1), (e, 2), (anyof(streak(a, 22, 29, 1) for a in (-2.75, -1.95, .4, 1.2)), 2)])
    b, _ = sweep(.7, .96, 2.5); paint('slash', 4, [(b, 1), (diamond(-26, -11, 1.6) | diamond(-10, -27, 1.6) | diamond(27, 11, 1.6), 2)])
    # 내려치기: 묵직한 섬광, 바닥 쪽으로 퍼지는 먼지
    paint('blunt', 0, [(star(8, 14, 8, 1.2), 2), (R <= 8, 3)])
    paint('blunt', 1, [(star(10, 30, 15, 1.3, .15, .35), 1), (star(10, 23, 12, 1.3, .15, .35), 2), (star(10, 15, 9, 1.3, .15, .3), 3)])
    rays = [k*pi/5 + .2 for k in range(10)]; chip = lambda d, s: anyof((np.abs(X - d*np.cos(a)) <= s) & (np.abs(Y - d*np.sin(a)) <= s) for a in rays[1::2])
    paint('blunt', 2, [(star(10, 30, 19, 1.3, .15, .35) & (R > 14), 1), (star(10, 24, 18, 1.3, .15, .35) & (R > 14), 2), (star(10, 19, 17, 1.3, .15, .35) & (R > 14.5), 3)])
    paint('blunt', 3, [(anyof(streak(a, 20 + k % 2, 30 - 3*(k % 2), 1.7) for k, a in enumerate(rays)), 1), (anyof(streak(a, 21, 26, .7) for a in rays[::2]), 2), (chip(14, 1.2), 2)])
    paint('blunt', 4, [(chip(26, 1.2), 1)])
    # 쏘기: 왼쪽에서 뚫고 오른쪽으로 튀는 불꽃
    paint('shot', 0, [(streak(0, -24, 8, 2.4), 2), (R <= 5, 3)])
    paint('shot', 1, [(star(4, 29, 5, 3, 0, 0), 1), (star(4, 22, 5, 3), 2), (star(4, 13, 6, 2.4), 3), (star(4, 14, 4, 3, pi/4), 3)])
    fan = (-.95, -.5, -.12, .3, .72)
    paint('shot', 2, [(anyof(streak(a, 8, 29 - 3*(k % 2), 2.2) for k, a in enumerate(fan)), 1), (anyof(streak(a, 8, 23 - 3*(k % 2), 1.3) for k, a in enumerate(fan)), 3), (diamond(0, 0, 8, 4), 3), (streak(pi, 9, 21, 1.4), 2)])
    paint('shot', 3, [(anyof(streak(a, 18, 29 - 2*(k % 2), 1.6) for k, a in enumerate(fan)), 1), (anyof(streak(a, 20, 26, .8) for a in fan), 2)])
    paint('shot', 4, [(anyof(diamond(28*np.cos(a), 28*np.sin(a), 1.7) for a in fan[::2]), 2)])
    # 마법: 둥근 빛이 고리로 퍼지고 작은 마름모가 흩어짐
    paint('magic', 0, [(R <= 9, 2), (R <= 6, 3)])
    paint('magic', 1, [(R <= 19, 1), (R <= 15, 2), (R <= 10, 3), (anyof(diamond(25*np.cos(a), 25*np.sin(a), 3) for a in np.arange(4)*pi/2), 2)])
    paint('magic', 2, [(ring(22, 3), 1), (ring(22.5, 1.2), 3), (diamond(0, 0, 7, 9), 2), (diamond(0, 0, 4, 5), 3), (anyof(diamond(15*np.cos(a), 15*np.sin(a), 3) for a in np.arange(4)*pi/2 + pi/4), 2)])
    paint('magic', 3, [(ring(26.5, 1.9, 6), 1), (ring(27, .8, 6), 2), (anyof(diamond(19*np.cos(a), 19*np.sin(a), 2.6) for a in np.arange(4)*pi/2 + pi/4), 2)])
    paint('magic', 4, [(anyof(diamond(25*np.cos(a), 25*np.sin(a), 1.8) for a in np.arange(4)*pi/2 + pi/4), 1)])
if __name__ == '__main__': main()
