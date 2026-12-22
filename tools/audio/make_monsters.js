// Sounds of the monsters: bite (attack) and down (falls). Each family has its own body: jelly, bone, breath, throat, spores, shell, gears.
// They are smaller and duller than the guests, so the guests stay in front.
// Usage: node tools/audio/make_monsters.js <outDir> [monster ...]    (writes sfx_<bite|down>_<monster>.wav, 44.1 kHz mono)
'use strict';
const { TAU, rnd, between, hit, arc, gust, air, weight, cracks, cloud, bubbles, pop, growl, make, run } = require('./foley.js');
const M = {}, soft = { peak: 0.8, drive: 1.1, room: 0.05 }, at = (hitAt) => ({ ...soft, hitAt });      // hitAt: when the blow lands inside the drawing below
// ---------- bodies shared by a family ----------
const knock = (b, t, v) => { cracks(b, t, 6, (u) => u * 0.004, 900, 3400, 1.6 * v, [0.002, 0.006]); air(b, t, 0.03, 700, 2600, 0.8 * v, hit(0.005)); };
const breath = (b, t, d, f0, f1, v, top) => { const g = gust(9, 0.4), f = (x) => f0 + (f1 - f0) * (x / d); air(b, t, d, (x) => f(x) * 0.75, (x) => f(x) * 1.35, v, (x) => arc(d, top)(x) * g(x)); air(b, t, d, (x) => f(x) * 2.2, (x) => f(x) * 3.1, v * 0.5, (x) => arc(d, top)(x) * g(x)); };
const foot = (b, t, v) => cracks(b, t, 3, (u) => u * 0.003, 2200, 6500, v, [0.0006, 0.002]);
const tin = (b, t, v) => { cracks(b, t, 4, (u) => u * 0.003, 1300, 4200, 1.1 * v, [0.001, 0.003]); cloud(b, t, 40, 1700, 7500, [0.006, 0.022], 0.4 * v, 0.002); };
const thump = (b, t, v, lo = 170, hi = 900, len = 0.026) => air(b, t, len * 7, lo, hi, 1.8 * v, hit(len));
const rush = (b, t, d, lo, hi, v, top = 0.7) => { const e = arc(d, top); air(b, t, d, (x) => lo * (0.6 + 0.7 * e(x)), (x) => hi * (0.45 + 0.75 * e(x)), v, e); };
const wingbeat = (b, t, n, gap, f, v) => { for (let i = 0; i < n; i++) air(b, t + i * gap, gap * 0.9, f * 0.5, f * 2.2, v * (0.75 + 0.25 * (i % 2)), arc(gap * 0.9, 0.35)); };

// 슬라임: jelly. Squeezes, then slaps; melts into a puddle.
M.slime = () => {
  make('bite_slime', 0.32, (b) => { const g = gust(30, 0.5); air(b, 0, 0.1, 500, (t) => 900 + 14000 * t, 0.9, (t) => arc(0.1, 0.8)(t) * g(t)); pop(b, 0.09, 240, 700, 0.035, 1, 0.6); air(b, 0.09, 0.12, 300, 1900, 1.3, hit(0.022)); bubbles(b, 0.1, 14, (u) => u * 0.16, 450, 1500, 0.7); }, at(0.09));
  make('down_slime', 0.55, (b) => { pop(b, 0, 900, 170, 0.09, 0.9, 0.8); const g = gust(24, 0.6); air(b, 0, 0.45, 260, (t) => 2600 - t * 3600, 1.1, (t) => Math.exp(-t / 0.12) * g(t)); bubbles(b, 0.06, 34, (u) => 0.4 * u, 260, 1200, 0.8); pop(b, 0.4, 260, 620, 0.02, 0.5); }, soft);
};
// 해골 병사: dry bones; the jaw clacks once more after the blow.
M.skeleton = () => {
  make('bite_skeleton', 0.32, (b) => { [0, 0.035, 0.06].forEach((t, i) => knock(b, t, 0.35 + i * 0.1)); knock(b, 0.09, 1.2); air(b, 0.09, 0.08, 280, 1200, 0.9, hit(0.014)); knock(b, 0.2, 0.55); knock(b, 0.235, 0.45); }, at(0.09));
  make('down_skeleton', 0.75, (b) => { let t = 0; for (let i = 0; i < 17; i++) { knock(b, t, 1 - i * 0.045); t += between(0.012, 0.035) * (1 + i * 0.11); } knock(b, 0.63, 0.35); }, soft);
};
// 유령: only breath. "Hoo" that slides past; it is blown out like a candle.
M.ghost = () => {
  make('bite_ghost', 0.42, (b) => { breath(b, 0, 0.4, 480, 1250, 1.7, 0.6); air(b, 0.24, 0.1, 1800, 7000, 0.7, hit(0.02, 0.004)); }, at(0.24));
  make('down_ghost', 0.7, (b) => { breath(b, 0, 0.6, 1300, 320, 1.6, 0.18); pop(b, 0.02, 300, 900, 0.03, 0.4); for (let i = 0; i < 9; i++) cloud(b, 0.2 + rnd() * 0.4, 6, 4000, 9000, [0.008, 0.03], 0.1, 0.004); }, soft);
};
// 늑대: a rattling growl and the snap of the jaw; a short yelp.
M.wolf = () => {
  make('bite_wolf', 0.34, (b) => { growl(b, 0, 0.2, (t) => 105 + 130 * t, [[520, 4, 1], [1150, 5, 0.8], [2500, 5, 0.4]], 1.9, arc(0.2, 0.75), { breath: 0.45, rough: 34 }); cracks(b, 0.19, 7, (u) => u * 0.008, 1100, 4200, 1.8, [0.001, 0.004]); air(b, 0.19, 0.07, 350, 1700, 1.5, hit(0.012)); pop(b, 0.19, 520, 210, 0.016, 0.6); }, at(0.19));
  make('down_wolf', 0.5, (b) => { growl(b, 0, 0.2, (t) => 620 - 1500 * t, [[950, 4, 1], [2100, 5, 0.6]], 1.5, arc(0.2, 0.2), { breath: 0.35 }); growl(b, 0.2, 0.2, (t) => 330 - 700 * t, [[700, 4, 0.8], [1700, 5, 0.4]], 0.8, arc(0.2, 0.25), { breath: 0.6 }); air(b, 0.33, 0.12, 150, 700, 1.4, hit(0.03)); }, soft);
};
// 포자 버섯: a cap that squeaks and puffs.
M.mushroom = () => {
  make('bite_mushroom', 0.4, (b) => { pop(b, 0, 260, 620, 0.026, 0.7, 0.5); air(b, 0.02, 0.05, 400, 1900, 1.2, hit(0.012)); const g = gust(28, 0.4); air(b, 0.03, 0.35, 1400, (t) => 6500 - t * 9000, 1.1, (t) => Math.min(1, t / 0.02) * Math.exp(-t / 0.09) * g(t)); cracks(b, 0.06, 22, (u) => u * 0.25, 2500, 7000, 0.35, [0.0005, 0.0015]); }, at(0.03));
  make('down_mushroom', 0.6, (b) => { [0, 0.08].forEach((t, i) => pop(b, t, 700 - i * 180, 260 - i * 60, 0.02, 0.45 - i * 0.12, 0.9)); const g = gust(16, 0.5); air(b, 0.1, 0.48, 700, (t) => 5200 - t * 8000, 1.3, (t) => Math.min(1, t / 0.02) * Math.exp(-t / 0.13) * g(t)); air(b, 0.1, 0.1, 200, 900, 1, hit(0.02)); }, soft);
};
// 오크: "hup!" and a club. Falls with a grumble.
M.orc = () => {
  make('bite_orc', 0.4, (b) => { growl(b, 0, 0.17, (t) => 150 - 260 * t, [[560, 4, 1], [980, 5, 0.8], [2300, 5, 0.3]], 1.9, arc(0.17, 0.25), { breath: 0.3, rough: 46 }); air(b, 0.17, 0.18, 130, 900, 2.1, hit(0.032)); pop(b, 0.17, 380, 110, 0.036, 0.9); cracks(b, 0.17, 16, (u) => u * u * 0.07, 500, 2800, 1.2, [0.002, 0.006]); }, at(0.17));
  make('down_orc', 0.7, (b) => { growl(b, 0, 0.36, (t) => 165 - 230 * t, [[(t) => 640 - 700 * t, 4, 1], [1050, 5, 0.7], [2300, 5, 0.25]], 1.8, arc(0.36, 0.2), { breath: 0.35, rough: 30 }); air(b, 0.38, 0.25, 90, 520, 2.4, hit(0.05)); pop(b, 0.38, 260, 85, 0.045, 0.8); cracks(b, 0.4, 16, (u) => u * 0.16, 500, 2600, 0.8, [0.001, 0.005]); }, soft);
};
// 일개미: shell and mandibles. Quick feet, one "tchk"; curls up.
M.ant = () => {
  make('bite_ant', 0.26, (b) => { for (let i = 0; i < 7; i++) foot(b, i * 0.017 + rnd() * 0.004, 0.6); cracks(b, 0.13, 10, (u) => u * 0.012, 1500, 5200, 2, [0.001, 0.004]); air(b, 0.13, 0.05, 600, 2600, 1.1, hit(0.008)); foot(b, 0.17, 0.9); }, at(0.13));
  make('down_ant', 0.5, (b) => { cracks(b, 0, 16, (u) => u * u * 0.05, 1200, 4800, 1.8, [0.001, 0.005]); air(b, 0, 0.08, 500, 2200, 1, hit(0.014)); let t = 0.08; for (let i = 0; i < 11; i++) { foot(b, t, 0.9 - i * 0.07); t += 0.018 + i * 0.0045; } }, soft);
};
// 톱니 인형: a tin toy. Winds up, clacks; the spring jumps out.
M.gear = () => {
  make('bite_gear', 0.36, (b) => { for (let i = 0; i < 8; i++) cracks(b, i * 0.02, 3, (u) => u * 0.002, 2000 + i * 150, 4200 + i * 200, 0.7, [0.0006, 0.002]); tin(b, 0.18, 1.6); air(b, 0.18, 0.08, 400, 1700, 1.1, hit(0.014)); tin(b, 0.26, 0.5); }, at(0.18));
  make('down_gear', 0.8, (b) => { tin(b, 0, 1.4); for (let i = 0; i < 9; i++) pop(b, 0.05 + i * 0.03 * (1 + i * 0.05), 380 + (i % 2) * 330, 760 - (i % 2) * 330, 0.012, 0.4 - i * 0.035, 0.4); let t = 0.3; for (let i = 0; i < 6; i++) { tin(b, t, 0.8 - i * 0.12); t += 0.1 - i * 0.012; } }, soft);
};
// 슬라임 전사: a heavier jelly. 슬라임 법사: spits a blob.
M.slime_warrior = () => {
  make('bite_slime_warrior', 0.36, (b) => { rush(b, 0, 0.12, 300, 1500, 1.1, 0.8); pop(b, 0.11, 190, 520, 0.034, 0.7, 1); thump(b, 0.11, 1); bubbles(b, 0.12, 16, (u) => u * 0.2, 320, 1100, 0.8); }, at(0.11));
  make('down_slime_warrior', 0.6, (b) => { pop(b, 0, 620, 150, 0.06, 0.6, 1.2); thump(b, 0.02, 1.2); bubbles(b, 0.08, 36, (u) => 0.45 * u, 200, 900, 0.9); }, soft);
};
M.slime_mage = () => {
  make('bite_slime_mage', 0.4, (b) => { bubbles(b, 0, 18, (u) => 0.15 * u, 500, 2000, 0.6); pop(b, 0.16, 420, 1300, 0.03, 1, 0.5); rush(b, 0.16, 0.2, 700, 4200, 0.9, 0.2); }, at(0.16));
  make('down_slime_mage', 0.5, (b) => { pop(b, 0, 1200, 260, 0.08, 0.8, 0.8); bubbles(b, 0.03, 40, (u) => 0.4 * u, 450, 2100, 0.7); }, soft);
};
// 좀비: drags a foot through wet soil, moans, slaps.
M.zombie = () => {
  make('bite_zombie', 0.44, (b) => { growl(b, 0, 0.26, (t) => 92 - 60 * t, [[430, 4, 1], [900, 5, 0.6], [2200, 5, 0.2]], 1.8, arc(0.26, 0.5), { breath: 0.55, rough: 22 }); thump(b, 0.22, 1.1, 180, 1100); bubbles(b, 0.23, 14, (u) => u * 0.14, 300, 900, 0.8); }, at(0.22));
  make('down_zombie', 0.75, (b) => { growl(b, 0, 0.42, (t) => 110 - 110 * t, [[(t) => 560 - 500 * t, 4, 1], [1000, 5, 0.5]], 1.6, arc(0.42, 0.2), { breath: 0.6, rough: 17 }); thump(b, 0.44, 1.2, 120, 700, 0.035); bubbles(b, 0.46, 22, (u) => u * 0.22, 260, 800, 0.8); }, soft);
};
// 병정개미: big jaws. 날개개미: buzz and a sting.
M.ant_soldier = () => {
  make('bite_ant_soldier', 0.32, (b) => { for (let i = 0; i < 4; i++) foot(b, i * 0.035, 0.9); cracks(b, 0.17, 16, (u) => u * 0.02, 800, 3200, 2.4, [0.002, 0.007]); thump(b, 0.17, 0.9, 260, 1300, 0.018); cracks(b, 0.22, 6, (u) => u * 0.01, 1000, 3000, 0.9, [0.001, 0.004]); }, at(0.17));
  make('down_ant_soldier', 0.6, (b) => { cracks(b, 0, 26, (u) => u * u * 0.09, 700, 3400, 2, [0.002, 0.007]); thump(b, 0.01, 0.8, 200, 1000); for (let i = 0, t = 0.14; i < 9; i++) { foot(b, t, 1 - i * 0.09); t += 0.026 + i * 0.006; } }, soft);
};
M.ant_winged = () => {
  const buzz = (b, t, d, f, v, top) => growl(b, t, d, f, [[1800, 3, 1], [3400, 4, 0.8]], v, arc(d, top), { breath: 0.4, rough: 0 });
  make('bite_ant_winged', 0.34, (b) => { buzz(b, 0, 0.2, (t) => 150 + 420 * t, 1.5, 0.8); rush(b, 0.17, 0.12, 2000, 8000, 1, 0.3); cracks(b, 0.18, 5, (u) => u * 0.006, 2200, 6500, 1.6, [0.0008, 0.003]); }, at(0.18));
  make('down_ant_winged', 0.55, (b) => { buzz(b, 0, 0.34, (t) => 260 - 520 * t + 40 * Math.sin(60 * t), 1.5, 0.15); cracks(b, 0.36, 12, (u) => u * 0.03, 1500, 5000, 1.6, [0.001, 0.004]); }, soft);
};
// 새끼 늑대: a yap. 박쥐: leather wings and a squeak.
M.wolf_pup = () => {
  make('bite_wolf_pup', 0.28, (b) => { growl(b, 0, 0.12, (t) => 300 + 1100 * t, [[900, 4, 1], [2100, 5, 0.7]], 1.6, arc(0.12, 0.6), { breath: 0.35 }); cracks(b, 0.12, 5, (u) => u * 0.006, 1800, 5600, 1.6, [0.001, 0.003]); thump(b, 0.12, 0.6, 400, 1900, 0.012); }, at(0.12));
  make('down_wolf_pup', 0.42, (b) => { [0, 0.13].forEach((t, i) => growl(b, t, 0.12, (x) => 760 - 200 * i - 2200 * x, [[1200, 4, 1], [2600, 5, 0.6]], 1.3 - i * 0.4, arc(0.12, 0.25), { breath: 0.4 })); thump(b, 0.27, 0.6, 250, 1100, 0.018); }, soft);
};
M.bat = () => {
  const eek = (b, t, v) => growl(b, t, 0.07, (x) => 1900 - 9000 * x, [[3800, 3, 1], [6000, 4, 0.6]], 1.1 * v, arc(0.07, 0.3), { breath: 0.35 });
  make('bite_bat', 0.34, (b) => { wingbeat(b, 0, 4, 0.042, 900, 1.5); eek(b, 0.15, 1); cracks(b, 0.18, 5, (u) => u * 0.005, 2200, 6000, 1.3, [0.0008, 0.002]); thump(b, 0.18, 0.5, 500, 2200, 0.01); }, at(0.18));
  make('down_bat', 0.5, (b) => { eek(b, 0, 1); eek(b, 0.07, 0.6); for (let i = 0, t = 0.06; i < 6; i++) { wingbeat(b, t, 1, 0.05, 1000 - i * 90, 1.4 - i * 0.18); t += 0.045 + i * 0.008; } thump(b, 0.4, 0.5, 300, 1200, 0.014); }, soft);
};
// 독버섯: fizzes. 덩굴 버섯: a whip of vine.
M.mushroom_toxic = () => {
  make('bite_mushroom_toxic', 0.46, (b) => { pop(b, 0.02, 200, 480, 0.03, 0.8, 0.6); thump(b, 0.03, 0.8, 300, 1500, 0.016); const g = gust(55, 0.6); air(b, 0.04, 0.4, 2600, 9500, 1.1, (t) => Math.min(1, t / 0.03) * Math.exp(-t / 0.14) * g(t)); bubbles(b, 0.05, 26, (u) => u * 0.32, 700, 2600, 0.5); }, at(0.03));
  make('down_mushroom_toxic', 0.65, (b) => { thump(b, 0, 0.9); const g = gust(40, 0.6); air(b, 0.02, 0.6, 1800, (t) => 9000 - t * 9000, 1.4, (t) => Math.exp(-t / 0.18) * g(t)); bubbles(b, 0.05, 40, (u) => 0.5 * u, 400, 1700, 0.7); }, soft);
};
M.mushroom_vine = () => {
  make('bite_mushroom_vine', 0.38, (b) => { cracks(b, 0, 14, (u) => u * 0.12, 500, 1800, 0.8, [0.002, 0.005]); rush(b, 0.03, 0.16, 700, 5200, 1.3, 0.9); air(b, 0.18, 0.05, 1200, 7500, 1.8, hit(0.006)); thump(b, 0.18, 0.8, 350, 1600, 0.014); }, at(0.18));
  make('down_mushroom_vine', 0.6, (b) => { cracks(b, 0, 46, (u) => 0.4 * u ** 1.3, 450, 2400, 1.4, [0.002, 0.007]); rush(b, 0.05, 0.35, 700, 3200, 0.8, 0.2); thump(b, 0.36, 0.8); }, soft);
};
// 오크 전사: deeper, with an axe. 오크 샤먼: mutters, dust answers.
M.orc_warrior = () => {
  make('bite_orc_warrior', 0.46, (b) => { growl(b, 0, 0.2, (t) => 120 - 180 * t, [[480, 4, 1], [860, 5, 0.8], [2100, 5, 0.3]], 2, arc(0.2, 0.3), { breath: 0.3, rough: 38 }); rush(b, 0.08, 0.13, 500, 3000, 0.9, 0.85); thump(b, 0.2, 1.5, 150, 950, 0.035); cracks(b, 0.2, 20, (u) => u * u * 0.08, 600, 3200, 1.6, [0.002, 0.007]); cloud(b, 0.2, 50, 1600, 5500, [0.01, 0.03], 0.35, 0.002); }, at(0.2));
  make('down_orc_warrior', 0.75, (b) => { growl(b, 0, 0.4, (t) => 135 - 170 * t, [[(t) => 560 - 600 * t, 4, 1], [920, 5, 0.7]], 1.9, arc(0.4, 0.2), { breath: 0.35, rough: 26 }); thump(b, 0.42, 1.6, 110, 650, 0.045); tin(b, 0.5, 0.6); tin(b, 0.58, 0.35); }, soft);
};
M.orc_shaman = () => {
  make('bite_orc_shaman', 0.5, (b) => { [0, 0.1].forEach((t, i) => growl(b, t, 0.1, 115 + i * 25, [[460 + i * 160, 5, 1], [1100, 5, 0.6]], 1.6, arc(0.1, 0.4), { breath: 0.4 })); cracks(b, 0.02, 24, (u) => u * 0.18, 2400, 7000, 0.6, [0.0006, 0.002]); rush(b, 0.18, 0.3, 500, 4200, 1.5, 0.15); thump(b, 0.2, 0.8); }, at(0.2));
  make('down_orc_shaman', 0.7, (b) => { growl(b, 0, 0.36, (t) => 190 - 260 * t, [[700, 4, 1], [1300, 5, 0.6]], 1.5, arc(0.36, 0.2), { breath: 0.5, rough: 24 }); cracks(b, 0.1, 40, (u) => u * 0.5, 2200, 7000, 0.8, [0.0006, 0.002]); thump(b, 0.4, 1, 150, 800); }, soft);
};
// 놀: wet dog-folk of the pier. Snarl and planks. 병사: a shield. 궁수: a bow.
const yowl = (b, t, d, f0, f1, v) => growl(b, t, d, (x) => f0 + (f1 - f0) * x / d, [[720, 4, 1], [1600, 5, 0.8], [2900, 5, 0.4]], v, arc(d, 0.4), { breath: 0.45, rough: 41 });
const plank = (b, t, v) => { cracks(b, t, 8, (u) => u * 0.012, 450, 1900, 1.8 * v, [0.003, 0.008]); thump(b, t, 0.8 * v, 220, 1000, 0.018); };
M.nol = () => {
  make('bite_nol', 0.4, (b) => { yowl(b, 0, 0.17, 170, 290, 1.8); plank(b, 0.17, 1); cracks(b, 0.17, 6, (u) => u * 0.008, 1200, 4200, 1.3, [0.001, 0.004]); bubbles(b, 0.19, 9, (u) => u * 0.14, 700, 2200, 0.4); }, at(0.17));
  make('down_nol', 0.6, (b) => { yowl(b, 0, 0.28, 330, 130, 1.6); plank(b, 0.3, 1.2); plank(b, 0.38, 0.5); bubbles(b, 0.32, 18, (u) => u * 0.22, 500, 1900, 0.5); }, soft);
};
M.nol_soldier = () => {
  make('bite_nol_soldier', 0.42, (b) => { yowl(b, 0, 0.13, 140, 190, 1.4); rush(b, 0.06, 0.12, 700, 3600, 0.8, 0.85); plank(b, 0.18, 1.2); tin(b, 0.18, 1); tin(b, 0.26, 0.35); }, at(0.18));
  make('down_nol_soldier', 0.7, (b) => { yowl(b, 0, 0.26, 250, 110, 1.5); plank(b, 0.28, 1.4); tin(b, 0.34, 1); tin(b, 0.45, 0.6); tin(b, 0.53, 0.35); }, soft);
};
M.nol_archer = () => {
  make('bite_nol_archer', 0.36, (b) => { for (let i = 0; i < 8; i++) cracks(b, i * 0.019, 2, (u) => u * 0.003, 600 + i * 60, 1900 + i * 100, 0.6 + i * 0.05, [0.001, 0.003]); air(b, 0.18, 0.05, 400, 2400, 1.8, hit(0.009)); pop(b, 0.18, 330, 170, 0.02, 0.6, 0.6); rush(b, 0.185, 0.15, 2200, 8500, 0.9, 0.2); }, at(0.18));
  make('down_nol_archer', 0.6, (b) => { yowl(b, 0, 0.24, 390, 190, 1.4); cracks(b, 0.24, 12, (u) => u * 0.03, 700, 2600, 1.6, [0.002, 0.006]); for (let i = 0; i < 5; i++) cracks(b, 0.32 + i * 0.045, 4, (u) => u * 0.004, 1000, 3000, 1 - i * 0.16, [0.001, 0.004]); }, soft);
};
// 톱니 병정: marches in step, one-two-stab. 태엽 기사: armour and a spring shot.
M.gear_soldier = () => {
  make('bite_gear_soldier', 0.36, (b) => { tin(b, 0, 0.6); tin(b, 0.09, 0.7); rush(b, 0.1, 0.09, 1200, 5500, 0.8, 0.85); tin(b, 0.18, 1.6); thump(b, 0.18, 0.8, 300, 1400, 0.016); }, at(0.18));
  make('down_gear_soldier', 0.75, (b) => { for (let i = 0, t = 0; i < 7; i++) { tin(b, t, 1.1 - i * 0.12); t += 0.05 + i * 0.022; } thump(b, 0.12, 0.8); for (let i = 0; i < 7; i++) cracks(b, 0.5 + i * 0.03, 2, (u) => u * 0.002, 2000, 4500, 0.7 - i * 0.08, [0.0006, 0.002]); }, soft);
};
M.gear_knight = () => {
  make('bite_gear_knight', 0.42, (b) => { for (let i = 0; i < 9; i++) cracks(b, i * 0.018, 3, (u) => u * 0.002, 900 + i * 70, 2600 + i * 130, 0.8, [0.001, 0.003]); thump(b, 0.18, 1.2, 230, 1200, 0.022); tin(b, 0.18, 1.3); pop(b, 0.18, 260, 720, 0.022, 0.5, 0.5); rush(b, 0.19, 0.17, 1300, 6000, 0.8, 0.2); }, at(0.18));
  make('down_gear_knight', 0.85, (b) => { thump(b, 0, 1.2, 170, 900, 0.035); for (let i = 0, t = 0; i < 9; i++) { tin(b, t, 1.3 - i * 0.12); t += 0.04 + i * 0.016; } for (let i = 0; i < 6; i++) pop(b, 0.3 + i * 0.05, 420 + (i % 2) * 260, 720 - (i % 2) * 260, 0.011, 0.3 - i * 0.035, 0.4); }, soft);
};
// 용 셋: 푸른 용 spits cold air, 붉은 용 claws with sparks, 검은 용 lands its weight.
M.dragon_blue = () => {
  make('bite_dragon_blue', 0.5, (b) => { rush(b, 0, 0.18, 500, 2200, 0.9, 0.85); const g = gust(35, 0.45); air(b, 0.17, 0.32, 1700, 8500, 1.6, (t) => Math.min(1, t / 0.02) * Math.exp(-t / 0.1) * g(t)); for (let i = 0; i < 10; i++) cloud(b, 0.19 + 0.2 * rnd(), 7, 3200, 9000, [0.006, 0.025], 0.26 * rnd(), 0.002); thump(b, 0.18, 0.6); }, at(0.18));
  make('down_dragon_blue', 0.75, (b) => { growl(b, 0, 0.36, (t) => 260 - 420 * t, [[620, 4, 1], [1500, 5, 0.7]], 1.5, arc(0.36, 0.2), { breath: 0.55, rough: 28 }); wingbeat(b, 0.12, 3, 0.09, 500, 1.2); thump(b, 0.44, 1.2, 130, 750, 0.04); for (let i = 0; i < 9; i++) cloud(b, 0.45 + 0.2 * rnd(), 7, 3200, 9000, [0.006, 0.025], 0.2 * rnd(), 0.002); }, soft);
};
M.dragon_red = () => {
  make('bite_dragon_red', 0.46, (b) => { growl(b, 0, 0.18, (t) => 95 + 160 * t, [[460, 4, 1], [1100, 5, 0.7]], 1.5, arc(0.18, 0.75), { breath: 0.4, rough: 31 }); [0.17, 0.195, 0.22].forEach((t, i) => cracks(b, t, 8, (u) => u * 0.012, 900, 4200, 1.7 - i * 0.3, [0.001, 0.005])); thump(b, 0.18, 1); const g = gust(18, 0.6); air(b, 0.19, 0.25, 500, 3600, 1.2, (t) => Math.exp(-t / 0.07) * g(t)); }, at(0.18));
  make('down_dragon_red', 0.8, (b) => { growl(b, 0, 0.42, (t) => 190 - 260 * t, [[540, 4, 1], [1200, 5, 0.7]], 1.7, arc(0.42, 0.2), { breath: 0.4, rough: 27 }); const g = gust(16, 0.6); air(b, 0.1, 0.6, 350, 2800, 1, (t) => Math.exp(-t / 0.18) * g(t)); thump(b, 0.46, 1.5, 120, 700, 0.045); cracks(b, 0.48, 16, (u) => u * 0.2, 1000, 4500, 0.8, [0.001, 0.004]); }, soft);
};
M.dragon_black = () => {
  make('bite_dragon_black', 0.5, (b) => { wingbeat(b, 0, 1, 0.19, 380, 2); growl(b, 0.02, 0.18, 72, [[360, 4, 1], [800, 5, 0.6]], 1.6, arc(0.18, 0.8), { breath: 0.4, rough: 25 }); thump(b, 0.2, 1.8, 140, 850, 0.042); pop(b, 0.2, 280, 95, 0.032, 0.6, 0.7); cracks(b, 0.2, 18, (u) => u * u * 0.12, 450, 2600, 1.4, [0.002, 0.008]); }, at(0.2));
  make('down_dragon_black', 0.9, (b) => { growl(b, 0, 0.5, (t) => 130 - 150 * t, [[420, 4, 1], [950, 5, 0.6]], 1.9, arc(0.5, 0.2), { breath: 0.4, rough: 22 }); wingbeat(b, 0.2, 2, 0.14, 380, 1.4); thump(b, 0.54, 2, 110, 650, 0.055); cracks(b, 0.55, 24, (u) => u * 0.25, 500, 2800, 1, [0.002, 0.007]); }, soft);
};
// 그림자: sound turned inside out, it grows and is cut off. 촉수: suckers. 눈알: a wet blink and a stare that hisses.
M.shade = () => {
  make('bite_shade', 0.36, (b) => { const g = gust(26, 0.4); air(b, 0, 0.185, (t) => 300 + 6000 * t, (t) => 1100 + 26000 * t, 1.6, (t) => (t / 0.185) ** 2.4 * g(t)); thump(b, 0.185, 0.7, 260, 1300, 0.014); cracks(b, 0.185, 4, (u) => u * 0.004, 900, 2800, 0.9, [0.001, 0.003]); }, at(0.18));
  make('down_shade', 0.6, (b) => { const g = gust(20, 0.5); air(b, 0, 0.5, (t) => 1900 - 3200 * t, (t) => 6500 - 11000 * t, 1.6, (t) => arc(0.5, 0.12)(t) * g(t)); pop(b, 0.46, 300, 900, 0.018, 0.4, 0.6); }, soft);
};
M.tentacle = () => {
  const suck = (b, t, v) => { pop(b, t, 260 + 200 * rnd(), 800 + 400 * rnd(), 0.013, 0.7 * v, 0.5); air(b, t, 0.03, 700, 3200, 0.7 * v, hit(0.006)); };
  make('bite_tentacle', 0.42, (b) => { rush(b, 0, 0.18, 350, 2400, 1.3, 0.88); air(b, 0.18, 0.12, 280, 1900, 2, hit(0.02)); [0.2, 0.235, 0.265, 0.3].forEach((t, i) => suck(b, t, 1 - i * 0.18)); }, at(0.18));
  make('down_tentacle', 0.65, (b) => { for (let i = 0, t = 0; i < 9; i++) { suck(b, t, 1 - i * 0.07); t += 0.03 + i * 0.007; } thump(b, 0.36, 1, 180, 1000); bubbles(b, 0.36, 26, (u) => u * 0.25, 260, 1000, 0.8); }, soft);
};
M.eyeball = () => {
  make('bite_eyeball', 0.46, (b) => { pop(b, 0, 700, 300, 0.012, 0.6, 0.5); air(b, 0.01, 0.04, 600, 2600, 0.8, hit(0.007)); const g = gust(80, 0.7); air(b, 0.05, 0.13, (t) => 1500 + 14000 * t, 9500, 0.8, arc(0.13, 0.95)); air(b, 0.18, 0.25, 2600, 8500, 1.5, (t) => Math.exp(-t / 0.075) * g(t)); thump(b, 0.18, 0.6, 400, 1700, 0.012); }, at(0.18));
  make('down_eyeball', 0.55, (b) => { pop(b, 0, 260, 1100, 0.045, 0.9, 0.6); air(b, 0.05, 0.12, 400, 3000, 1.6, hit(0.02)); bubbles(b, 0.07, 34, (u) => 0.38 * u ** 1.2, 380, 1700, 0.8); }, soft);
};
run(M);
