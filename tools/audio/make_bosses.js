// Sounds of the 11 bosses: boss (entrance, and again when a phase begins) and bite (attack). Bigger than the pack, still short and a little funny.
// Usage: node tools/audio/make_bosses.js <outDir> [boss ...]    (writes sfx_<boss|bite>_<boss id>.wav, 44.1 kHz mono)
'use strict';
const { TAU, rnd, between, hit, arc, gust, air, weight, cracks, cloud, bubbles, flame, pop, growl, make, run } = require('./foley.js');
const B = {}, big = { peak: 0.92, drive: 1.35, room: 0.12, tail: 0.24 }, at = (hitAt) => ({ peak: 0.9, drive: 1.3, room: 0.08, tail: 0.16, hitAt });
const knock = (b, t, v) => { cracks(b, t, 6, (u) => u * 0.004, 800, 3200, 1.6 * v, [0.002, 0.006]); air(b, t, 0.03, 600, 2400, 0.8 * v, hit(0.005)); };
const foot = (b, t, v) => cracks(b, t, 3, (u) => u * 0.003, 2200, 6500, v, [0.0006, 0.002]);
const tin = (b, t, v) => { cracks(b, t, 4, (u) => u * 0.003, 1200, 4000, 1.1 * v, [0.001, 0.003]); cloud(b, t, 40, 1500, 7000, [0.008, 0.03], 0.4 * v, 0.002); };
const stomp = (b, t, v) => { air(b, t, 0.4, 85, 480, 2.8 * v, hit(0.06)); air(b, t, 0.2, 260, 1300, 2 * v, hit(0.03)); weight(b, t, 150, 52, 0.07, 0.7 * v); cracks(b, t, 24, (u) => u * u * 0.12, 400, 2800, 1.3 * v, [0.002, 0.007]); };
const rush = (b, t, d, lo, hi, v, top = 0.8) => { const e = arc(d, top); air(b, t, d, (x) => lo * (0.6 + 0.7 * e(x)), (x) => hi * (0.45 + 0.75 * e(x)), v, e); };
const creak = (b, t, d, v, f = 700) => { for (let x = 0; x < d;) { cracks(b, t + x, 2, (u) => u * 0.003, f, f * 2.6, v, [0.002, 0.005]); x += between(0.009, 0.026) * (1 + 0.8 * Math.sin(x * 11)); } };

// 슬라임킹: drops in, wobbles, and the crown lands after him.
B.slime_king = () => {
  make('boss_slime_king', 1.2, (b) => { rush(b, 0, 0.16, 250, 1800, 1); stomp(b, 0.16, 0.8); pop(b, 0.16, 300, 90, 0.07, 1, 0.9); for (let i = 0; i < 6; i++) pop(b, 0.3 + i * 0.085, 210 + (i % 2) * 90, 420 - (i % 2) * 220, 0.03, 0.75 - i * 0.1, 0.8); bubbles(b, 0.2, 44, (u) => u * 0.7, 220, 1000, 0.8); [0.86, 0.96, 1.02].forEach((t, i) => tin(b, t, 0.9 - i * 0.28)); }, big);
  make('bite_slime_king', 0.6, (b) => { rush(b, 0, 0.17, 250, 1600, 1.2); air(b, 0.17, 0.25, 140, 1500, 2.4, hit(0.045)); pop(b, 0.17, 520, 95, 0.06, 1, 0.8); bubbles(b, 0.18, 30, (u) => u * 0.3, 240, 1100, 0.9); pop(b, 0.36, 240, 560, 0.03, 0.4, 0.8); }, at(0.17));
};
// 해골 기사단장: the bones report for duty, a blade is drawn, one heel.
B.skeleton_captain = () => {
  make('boss_skeleton_captain', 1.2, (b) => { let t = 0; for (let i = 0; i < 15; i++) { knock(b, t, 0.4 + i * 0.05); t += 0.06 - i * 0.0031; } air(b, 0.52, 0.3, (x) => 2200 + x * 7000, (x) => 5200 + x * 18000, 1, arc(0.3, 0.85)); cloud(b, 0.8, 90, 2600, 9500, [0.03, 0.12], 0.45); stomp(b, 0.94, 0.7); knock(b, 0.94, 1.2); }, big);
  make('bite_skeleton_captain', 0.55, (b) => { const e = arc(0.17, 0.8); air(b, 0, 0.17, (t) => 700 + 1800 * e(t), (t) => 2200 + 5000 * e(t), 1.3, e); air(b, 0.17, 0.02, 2500, 11000, 1.5, hit(0.003)); air(b, 0.17, 0.2, 180, 1100, 2.2, hit(0.035)); cloud(b, 0.17, 90, 2400, 9500, [0.02, 0.08], 0.45); [0.17, 0.24, 0.285].forEach((t, i) => knock(b, t, 1.1 - i * 0.3)); }, at(0.17));
};
// 여왕개미: hundreds of feet make way, then the great jaws, twice.
B.ant_queen = () => {
  make('boss_ant_queen', 1.2, (b) => { for (let i = 0; i < 90; i++) { const u = rnd() ** 0.6; foot(b, u * 0.7, 0.25 + 0.6 * u); } air(b, 0.3, 0.5, 2400, 7000, 0.7, (t) => arc(0.5, 0.8)(t) * (0.6 + 0.4 * Math.sin(TAU * 38 * t))); [0.78, 0.93].forEach((t, i) => { cracks(b, t, 18, (u) => u * 0.02, 900, 4200, 2.4 - i * 0.5, [0.002, 0.006]); air(b, t, 0.15, 220, 1500, 1.9, hit(0.028)); }); }, big);
  make('bite_ant_queen', 0.5, (b) => { for (let i = 0; i < 10; i++) foot(b, i * 0.015, 0.5 + i * 0.05); cracks(b, 0.17, 20, (u) => u * 0.02, 900, 4600, 2.4, [0.002, 0.006]); air(b, 0.17, 0.2, 200, 1400, 2.2, hit(0.034)); pop(b, 0.17, 480, 130, 0.03, 0.6, 0.7); cracks(b, 0.24, 14, (u) => u * 0.12, 1600, 5200, 0.8, [0.001, 0.003]); }, at(0.17));
};
// 우두머리 늑대: a howl that climbs and breaks, then a snap.
B.wolf_alpha = () => {
  make('boss_wolf_alpha', 1.3, (b) => { const p = (t) => 210 + 330 * Math.min(1, t / 0.35) ** 0.7 - (t > 0.75 ? (t - 0.75) * 520 : 0) + 9 * Math.sin(TAU * 6 * t); growl(b, 0, 1.05, p, [[(t) => 520 + 500 * Math.min(1, t / 0.4), 3.5, 1], [1300, 4, 0.55], [2700, 5, 0.25]], 1.6, arc(1.05, 0.4), { breath: 0.3 }); growl(b, 0.92, 0.26, (t) => 105 + 150 * t, [[520, 4, 1], [1200, 5, 0.8]], 1.6, arc(0.26, 0.7), { breath: 0.45, rough: 32 }); cracks(b, 1.16, 10, (u) => u * 0.01, 900, 3800, 2, [0.002, 0.005]); }, big);
  make('bite_wolf_alpha', 0.55, (b) => { growl(b, 0, 0.18, (t) => 82 + 130 * t, [[430, 4, 1], [980, 5, 0.9], [2300, 5, 0.4]], 2.3, arc(0.18, 0.8), { breath: 0.4, rough: 28 }); cracks(b, 0.175, 14, (u) => u * 0.012, 800, 3800, 2.4, [0.002, 0.006]); air(b, 0.175, 0.2, 180, 1300, 2.1, hit(0.032)); pop(b, 0.175, 460, 130, 0.03, 0.7, 0.6); growl(b, 0.24, 0.24, (t) => 130 - 150 * t, [[520, 4, 0.8], [1100, 5, 0.5]], 1, arc(0.24, 0.2), { breath: 0.5, rough: 30 }); }, at(0.175));
};
// 버섯 군주: an old stalk leans, the cap goes "fwump", spores rain.
B.mushroom_lord = () => {
  make('boss_mushroom_lord', 1.25, (b) => { creak(b, 0, 0.45, 0.9, 500); pop(b, 0.12, 230, 480, 0.05, 0.5, 1); air(b, 0.48, 0.4, 110, 800, 2.6, hit(0.07)); pop(b, 0.48, 420, 90, 0.06, 0.9, 0.7); const g = gust(18, 0.45); air(b, 0.5, 0.75, 1000, (t) => 6500 - t * 6500, 1.4, (t) => Math.min(1, t / 0.03) * Math.exp(-t / 0.2) * g(t)); cracks(b, 0.6, 50, (u) => u * 0.55, 2500, 7500, 0.45, [0.0005, 0.002]); }, big);
  make('bite_mushroom_lord', 0.65, (b) => { creak(b, 0, 0.13, 0.8, 600); air(b, 0.16, 0.25, 130, 950, 2.4, hit(0.045)); pop(b, 0.16, 440, 110, 0.045, 0.9, 0.8); const g = gust(22, 0.4); air(b, 0.17, 0.45, 1200, (t) => 6200 - t * 9000, 1.2, (t) => Math.min(1, t / 0.02) * Math.exp(-t / 0.11) * g(t)); }, at(0.16));
};
// 오크 대장: "Waaagh!" and both feet.
B.orc_chief = () => {
  make('boss_orc_chief', 1.2, (b) => { stomp(b, 0, 0.7); growl(b, 0.14, 0.72, (t) => 120 + 70 * arc(0.72, 0.35)(t), [[(t) => 480 + 520 * arc(0.72, 0.4)(t), 3.5, 1], [1250, 4.5, 0.85], [2500, 5, 0.4]], 2.6, arc(0.72, 0.35), { breath: 0.32, rough: 40 }); stomp(b, 0.86, 1); }, big);
  make('bite_orc_chief', 0.6, (b) => { growl(b, 0, 0.17, (t) => 130 + 120 * t, [[620, 4, 1], [1080, 5, 0.8]], 2, arc(0.17, 0.5), { breath: 0.3, rough: 42 }); rush(b, 0.02, 0.15, 200, 1500, 1.1); stomp(b, 0.17, 0.95); pop(b, 0.17, 420, 95, 0.045, 0.7, 0.6); }, at(0.17));
};
// 놀 대장: laughs first, then cracks the rope.
B.nol_captain = () => {
  make('boss_nol_captain', 1.2, (b) => { for (let i = 0, t = 0; i < 7; i++) { const d = 0.075, up = 240 + i * 28 + (i % 2) * 70; growl(b, t, d, (x) => up + 1900 * x * (1 - x / d), [[820 + i * 40, 3.5, 1], [1700, 4.5, 0.7], [2900, 5, 0.35]], 1.7, arc(d, 0.35), { breath: 0.35, rough: 0 }); t += 0.108 - i * 0.004; } rush(b, 0.74, 0.18, 700, 4200, 1, 0.92); air(b, 0.92, 0.02, 1800, 11000, 2, hit(0.004)); air(b, 0.92, 0.16, 260, 1700, 2, hit(0.026)); cracks(b, 0.92, 14, (u) => u * u * 0.09, 900, 4200, 1.1); }, big);
  make('bite_nol_captain', 0.5, (b) => { growl(b, 0, 0.1, (t) => 270 + 900 * t, [[860, 4, 1], [1800, 5, 0.6]], 1.3, arc(0.1, 0.4), { breath: 0.4 }); rush(b, 0.04, 0.14, 500, 3600, 1.2, 0.9); air(b, 0.18, 0.018, 1800, 10000, 1.7, hit(0.004)); air(b, 0.18, 0.2, 170, 1300, 2.2, hit(0.034)); cracks(b, 0.18, 18, (u) => u * u * 0.09, 600, 3200, 1.3, [0.002, 0.006]); }, at(0.18));
};
// 시계탑 관리자: the works are wound, slip, and lock; steam.
B.clock_keeper = () => {
  make('boss_clock_keeper', 1.25, (b) => { let t = 0; for (let i = 0; i < 16; i++) { cracks(b, t, 4, (u) => u * 0.003, 1100 + i * 70, 3000 + i * 160, 0.6 + i * 0.03, [0.001, 0.004]); t += 0.056 - i * 0.0022; } tin(b, 0.66, 1.5); stomp(b, 0.66, 0.6); tin(b, 0.78, 0.9); const g = gust(26, 0.3); air(b, 0.8, 0.42, 2400, 9000, 1.1, (x) => Math.min(1, x / 0.02) * Math.exp(-x / 0.13) * g(x)); }, big);
  make('bite_clock_keeper', 0.55, (b) => { for (let i = 0; i < 6; i++) cracks(b, i * 0.027, 3, (u) => u * 0.002, 1200 + i * 180, 3000 + i * 300, 0.8, [0.001, 0.003]); tin(b, 0.17, 1.8); air(b, 0.17, 0.22, 150, 1100, 2.3, hit(0.036)); pop(b, 0.17, 380, 120, 0.03, 0.6, 0.8); tin(b, 0.27, 0.7); tin(b, 0.33, 0.4); }, at(0.17));
};
// 용왕: two beats of the wings, a roar with fire in it.
B.dragon_king = () => {
  make('boss_dragon_king', 1.4, (b) => { [0, 0.24].forEach((t, i) => air(b, t, 0.23, 110, 900 + i * 300, 1.2 + i * 0.3, arc(0.23, 0.35))); growl(b, 0.46, 0.8, (t) => 78 + 34 * arc(0.8, 0.3)(t), [[(t) => 330 + 420 * arc(0.8, 0.35)(t), 3, 1], [920, 4, 0.9], [2100, 5, 0.45]], 3, arc(0.8, 0.3), { breath: 0.42, rough: 25 }); flame(b, 0.6, 0.75, 240, 3000, 1.3, arc(0.75, 0.25)); stomp(b, 0.46, 0.6); }, big);
  make('bite_dragon_king', 0.75, (b) => { growl(b, 0, 0.17, (t) => 70 + 80 * t, [[380, 3.5, 1], [900, 4.5, 0.8]], 2.2, arc(0.17, 0.75), { breath: 0.45, rough: 24 }); air(b, 0.17, 0.3, 110, 900, 2.8, hit(0.055)); pop(b, 0.17, 400, 80, 0.05, 0.7, 0.7); cracks(b, 0.17, 26, (u) => u * u * 0.14, 500, 3600, 1.4, [0.002, 0.006]); flame(b, 0.19, 0.5, 260, 3600, 1.5, (t) => Math.min(1, t / 0.03) * Math.exp(-t / 0.14)); }, at(0.17));
};
// 심연의 존재: the room breathes in, a heart, something wet lets go.
B.abyss_being = () => {
  make('boss_abyss_being', 1.35, (b) => { const e = arc(0.62, 0.94), g = gust(9, 0.4); air(b, 0, 0.62, (t) => 200 + 700 * e(t), (t) => 700 + 3200 * e(t), 1.8, (t) => e(t) * g(t)); [0.66, 0.8].forEach((t, i) => { air(b, t, 0.3, 60, 330, 3 - i, hit(0.06)); weight(b, t, 110, 45, 0.07, 0.8 - i * 0.25); }); growl(b, 0.7, 0.6, (t) => 60 + 10 * Math.sin(TAU * 3 * t), [[300, 4, 1], [740, 5, 0.8], [3100, 5, 0.6]], 1.8, arc(0.6, 0.25), { breath: 0.75, rough: 17 }); bubbles(b, 0.8, 26, (u) => u * 0.45, 160, 700, 0.7); }, big);
  make('bite_abyss_being', 0.65, (b) => { const e = arc(0.16, 0.92); air(b, 0, 0.16, (t) => 260 + 900 * e(t), (t) => 900 + 4200 * e(t), 1.5, e); air(b, 0.165, 0.3, 90, 700, 2.7, hit(0.055)); pop(b, 0.165, 520, 75, 0.05, 0.8, 1); bubbles(b, 0.18, 24, (u) => u * 0.3, 180, 900, 0.8); growl(b, 0.18, 0.35, 64, [[420, 4, 0.9], [2900, 5, 0.6]], 1.2, arc(0.35, 0.15), { breath: 0.8, rough: 21 }); }, at(0.165));
};
// 새벽 문 수호자: a stone door grinds, stops with a boom, and light leaks out.
B.dawn_guardian = () => {
  make('boss_dawn_guardian', 1.45, (b) => { const g = gust(21, 0.6); air(b, 0, 0.72, 90, 620, 2.4, (t) => arc(0.72, 0.8)(t) * g(t)); cracks(b, 0, 80, (u) => u * 0.72, 300, 2200, 0.9, [0.002, 0.007]); stomp(b, 0.74, 1.15); cracks(b, 0.78, 26, (u) => 0.45 * u ** 1.4, 600, 3600, 0.8, [0.001, 0.005]); cloud(b, 0.86, 70, 4200, 11000, [0.03, 0.14], 0.22, 0.3); air(b, 0.85, 0.55, 3500, 10000, 0.5, arc(0.55, 0.3)); }, big);
  make('bite_dawn_guardian', 0.7, (b) => { const g = gust(26, 0.5); air(b, 0, 0.17, 120, 800, 1.8, (t) => arc(0.17, 0.85)(t) * g(t)); stomp(b, 0.175, 1.05); air(b, 0.175, 0.02, 1200, 7000, 1.4, hit(0.005)); cracks(b, 0.2, 30, (u) => 0.35 * u ** 1.4, 500, 3400, 1, [0.002, 0.006]); cloud(b, 0.19, 40, 4500, 11000, [0.015, 0.06], 0.2, 0.05); }, at(0.175));
};
run(B);
