// Sounds of the guests: swing / land / cast / burst. Kept short (a blow under 0.3 s, a skill under 1 s) so that four of them fit in one fight.
// Usage: node tools/audio/make_blows.js <outDir> [guest ...]    (writes sfx_<swing|land|cast|burst>_<guest>.wav, 44.1 kHz mono)
'use strict';
const { TAU, rnd, between, hit, arc, gust, air, weight, cracks, cloud, bubbles, flame, pop, growl, pluck, make, run } = require('./foley.js');
const G = {};
// 사냥꾼: a toy-like crossbow. Snap, zip, "tok".
G.hunter = () => {
  make('swing_hunter', 0.22, (b) => { air(b, 0, 0.02, 1400, 7000, 1, hit(0.003)); cracks(b, 0, 7, (u) => u * 0.012, 600, 2400, 1, [0.002, 0.005]); air(b, 0.01, 0.17, (t) => 1800 + t * 9000, (t) => 5200 + t * 22000, 0.6, arc(0.17, 0.25)); }, { peak: 0.6, drive: 1, room: 0.05 });
  make('land_hunter', 0.24, (b) => { air(b, 0, 0.02, 1800, 8000, 0.8, hit(0.002)); air(b, 0, 0.1, 220, 1300, 1.7, hit(0.017)); pop(b, 0, 720, 190, 0.026, 0.8); cracks(b, 0.004, 14, (u) => u * u * 0.04, 900, 4200, 0.8); air(b, 0.014, 0.12, 500, 1700, 0.45, (t) => Math.exp(-t / 0.035) * (0.5 + 0.5 * Math.sin(TAU * 42 * t))); }, { peak: 0.85, drive: 1.1, room: 0.06 });
  make('cast_hunter', 0.46, (b) => {
    for (let i = 0, t = 0.01; t < 0.29; i++) { cracks(b, t, 3, (u) => u * 0.004, 600 + i * 30, 1700 + i * 80, 0.35 + i * 0.02, [0.001, 0.003]); t += Math.max(0.008, 0.032 - i * 0.0014) * between(0.75, 1.25); }
    air(b, 0.04, 0.27, 300, (t) => 900 + t * 3400, 0.4, arc(0.26, 0.95)); air(b, 0.32, 0.03, 1500, 9000, 1.3, hit(0.004)); pop(b, 0.32, 420, 900, 0.02, 0.6); air(b, 0.325, 0.13, (t) => 2500 + t * 20000, 11000, 0.6, arc(0.13, 0.15));
  }, { peak: 0.7, drive: 1, room: 0.05 });
  make('burst_hunter', 0.8, (b) => {
    air(b, 0, 0.04, 2000, 11000, 1.5, hit(0.005)); air(b, 0, 0.25, 160, 900, 2.4, hit(0.04)); pop(b, 0, 950, 130, 0.05, 1.1); cracks(b, 0, 34, (u) => u * u * 0.1, 700, 4800, 1.2); air(b, 0.02, 0.2, 900, (t) => 7000 - t * 26000, 0.7, hit(0.05, 0.008));
    flame(b, 0.07, 0.7, 200, 2300, 1.4, (t) => Math.min(1, t / 0.04) * Math.exp(-t / 0.17)); cracks(b, 0.12, 36, (u) => u * 0.5, 1800, 7500, 0.7, [0.0005, 0.002]);
  }, { drive: 1.2, room: 0.1, tail: 0.18 });
};
// 거인: big and good-natured. "Whump" with a bounce, planks rattle after it.
G.giant = () => {
  make('swing_giant', 0.36, (b) => { const g = gust(13, 0.35); air(b, 0, 0.35, 110, (t) => 380 + 1400 * arc(0.35, 0.6)(t), 1.8, (t) => arc(0.35, 0.6)(t) * g(t)); }, { peak: 0.55, drive: 1, room: 0.04 });
  make('land_giant', 0.42, (b) => {
    air(b, 0, 0.02, 900, 5000, 1.1, hit(0.004)); air(b, 0, 0.25, 90, 520, 2.4, hit(0.045)); air(b, 0, 0.18, 260, 1300, 2, hit(0.028)); pop(b, 0, 430, 88, 0.045, 0.6, 0.7); cracks(b, 0.004, 26, (u) => u * u * 0.09, 380, 2600, 1.4, [0.002, 0.007]);
    pop(b, 0.115, 300, 120, 0.022, 0.3); cracks(b, 0.115, 8, (u) => u * 0.05, 500, 2200, 0.7, [0.002, 0.005]);                 // it bounces once
  }, { drive: 1.3, room: 0.08 });
  make('cast_giant', 0.5, (b) => { for (let t = 0.02; t < 0.32;) { cracks(b, t, 4, (u) => u * 0.012, 300, 1100, 0.7, [0.003, 0.007]); t += between(0.03, 0.065); } const g = gust(16, 0.4); air(b, 0.05, 0.44, 140, (t) => 350 + 6000 * t * t, 1.8, (t) => arc(0.44, 0.88)(t) * g(t)); }, { peak: 0.65, drive: 1, room: 0.05 });
  make('burst_giant', 1, (b) => {
    air(b, 0, 0.04, 700, 7000, 1.7, hit(0.007)); air(b, 0, 0.5, 80, 480, 3, hit(0.085)); air(b, 0, 0.35, 260, 1300, 2.6, hit(0.05)); pop(b, 0, 560, 70, 0.07, 0.9, 0.7); cracks(b, 0, 60, (u) => u * u * 0.2, 350, 3400, 1.8, [0.002, 0.009]);
    [[0.17, 0.5], [0.29, 0.32], [0.38, 0.2]].forEach(([t, v]) => { pop(b, t, 380, 130, 0.03, v); cracks(b, t, 8, (u) => u * 0.05, 500, 3000, v * 1.6, [0.001, 0.005]); });      // everything on the floor hops
    cracks(b, 0.12, 40, (u) => 0.7 * u ** 1.3, 700, 4200, 0.7, [0.001, 0.005]);
  }, { drive: 1.4, room: 0.1, tail: 0.2 });
};
// 검사: neat and quick. "Swish", "slick", no clang.
G.swordsman = () => {
  make('swing_swordsman', 0.19, (b) => { const e = arc(0.16, 0.5); air(b, 0, 0.16, (t) => 1100 + 2600 * e(t), (t) => 3000 + 6500 * e(t), 1, e); }, { peak: 0.5, drive: 1, room: 0.03 });
  make('land_swordsman', 0.3, (b) => { air(b, 0, 0.012, 3500, 12000, 1.2, hit(0.002)); air(b, 0, 0.11, (t) => 1300 + t * 14000, (t) => 5200 + t * 50000, 1.6, hit(0.026)); air(b, 0.002, 0.08, 240, 1000, 1.1, hit(0.015)); pop(b, 0, 620, 210, 0.018, 0.45); cloud(b, 0.004, 80, 3600, 11000, [0.014, 0.05], 0.3); }, { peak: 0.85, drive: 1.1, room: 0.05 });
  make('cast_swordsman', 0.38, (b) => { const g = gust(55, 0.45); air(b, 0, 0.22, (t) => 2200 + t * 9000, (t) => 5200 + t * 24000, 0.8, (t) => arc(0.22, 0.88)(t) * g(t)); cloud(b, 0.2, 90, 4400, 11000, [0.02, 0.06], 0.35); }, { peak: 0.5, drive: 1, room: 0.04 });
  make('burst_swordsman', 0.8, (b) => {
    air(b, 0, 0.02, 3000, 13000, 1.7, hit(0.003)); const e = arc(0.2, 0.16); air(b, 0, 0.2, (t) => 900 + 2200 * e(t), (t) => 2600 + 9000 * e(t), 2.2, e); air(b, 0.004, 0.16, 200, 900, 1.9, hit(0.03)); pop(b, 0, 880, 140, 0.042, 0.9); cracks(b, 0.01, 20, (u) => u * u * 0.1, 1200, 5500, 0.8);
    cloud(b, 0, 120, 3000, 11000, [0.05, 0.2], 0.4, 0.01); const e2 = arc(0.18, 0.35); air(b, 0.11, 0.18, (t) => 1500 + 2500 * e2(t), (t) => 3800 + 6500 * e2(t), 0.8, e2);
  }, { drive: 1.2, room: 0.09, tail: 0.18 });
};
// 마녀: pocket stars. Twinkling glass and a round "poff".
G.witch = () => {
  make('swing_witch', 0.27, (b) => { cloud(b, 0, 40, 3800, 11000, [0.012, 0.04], 0.45, 0.13); air(b, 0, 0.24, 2600, 8000, 0.5, arc(0.24, 0.35)); }, { peak: 0.5, drive: 1, room: 0.05 });
  make('land_witch', 0.36, (b) => { air(b, 0, 0.12, 260, 1700, 1.4, hit(0.02)); pop(b, 0, 340, 980, 0.024, 0.7); cloud(b, 0, 110, 2800, 11000, [0.008, 0.03], 0.75, 0.02); for (let i = 0; i < 12; i++) cloud(b, 0.03 + 0.2 * rnd() ** 1.5, 7, 3600, 11000, [0.006, 0.025], 0.22 * rnd(), 0.002); }, { peak: 0.85, drive: 1.1, room: 0.07 });
  make('cast_witch', 0.48, (b) => { const g = gust(28, 0.35); air(b, 0, 0.46, (t) => 4600 - 8200 * t, (t) => 8800 - 14500 * t, 1, (t) => arc(0.46, 0.92)(t) * g(t)); for (let i = 0; i < 12; i++) cloud(b, 0.03 + i * 0.033, 7, 4200, 11000, [0.006, 0.02], 0.2, 0.004); }, { peak: 0.6, drive: 1, room: 0.05 });
  make('burst_witch', 0.95, (b) => {
    air(b, 0, 0.03, 1500, 10000, 1.5, hit(0.006)); air(b, 0, 0.45, 130, 700, 2.8, hit(0.07)); air(b, 0, 0.35, 400, (t) => 4500 * Math.exp(-t * 7) + 600, 2, hit(0.06)); pop(b, 0, 760, 95, 0.075, 1.2); cracks(b, 0, 30, (u) => u * u * 0.2, 700, 5000, 1);
    cloud(b, 0, 110, 2800, 11000, [0.012, 0.05], 0.6, 0.03); for (let i = 0; i < 30; i++) cloud(b, 0.06 + 0.7 * rnd() ** 1.3, 7, 3600, 11000, [0.006, 0.035], 0.3 * rnd(), 0.003);
  }, { drive: 1.2, room: 0.1, tail: 0.2 });
};
// 용: a small dragon. Hiccup, "fwoof", then a proper breath.
G.dragon = () => {
  make('swing_dragon', 0.3, (b) => { pop(b, 0, 210, 520, 0.028, 0.6); flame(b, 0.01, 0.28, 260, 3200, 1.7, arc(0.28, 0.22)); }, { peak: 0.6, drive: 1, room: 0.04 });
  make('land_dragon', 0.38, (b) => { air(b, 0, 0.16, 150, 800, 1.8, hit(0.03, 0.003)); pop(b, 0, 380, 130, 0.035, 0.6); flame(b, 0, 0.37, 280, 3600, 1.6, (t) => Math.min(1, t / 0.01) * Math.exp(-t / 0.08)); cracks(b, 0.02, 24, (u) => u * 0.26, 1500, 7500, 0.8, [0.0005, 0.002]); }, { peak: 0.85, drive: 1.1, room: 0.06 });
  make('cast_dragon', 0.48, (b) => { const g = gust(22, 0.3); air(b, 0, 0.46, (t) => 450 + 2400 * t, (t) => 1500 + 7000 * t, 1.5, (t) => arc(0.46, 0.86)(t) * g(t)); }, { peak: 0.6, drive: 1, room: 0.04 });
  make('burst_dragon', 1.05, (b) => { const e = (t) => Math.min(1, t / 0.025) * (t < 0.5 ? 1 : Math.exp(-(t - 0.5) / 0.13)); air(b, 0, 0.2, 140, 900, 1.8, hit(0.04)); pop(b, 0, 420, 110, 0.05, 0.8); flame(b, 0, 1, 130, 800, 2.2, e); flame(b, 0, 1, 500, 4200, 1.7, e); cracks(b, 0.06, 80, (u) => u * 0.8, 1300, 7500, 0.9, [0.0005, 0.0025]); }, { drive: 1.2, room: 0.08, tail: 0.18 });
};
// 뱃사공: "splish", "splash", and one round wave.
G.ferryman = () => {
  make('swing_ferryman', 0.3, (b) => { const e = arc(0.28, 0.45), g = gust(35, 0.4); air(b, 0, 0.28, 600, (t) => 1800 + 4200 * e(t), 1, (t) => e(t) * g(t)); bubbles(b, 0.04, 18, (u) => u * 0.2, 500, 2100, 0.5); }, { peak: 0.55, drive: 1, room: 0.04 });
  make('land_ferryman', 0.4, (b) => { air(b, 0, 0.02, 1200, 8000, 1.1, hit(0.004)); air(b, 0, 0.14, 220, 1100, 1.5, hit(0.022)); pop(b, 0, 300, 760, 0.022, 0.6); const g = gust(45, 0.55); air(b, 0.004, 0.3, 1100, (t) => 8000 - t * 12000, 1, (t) => Math.exp(-t / 0.06) * g(t)); bubbles(b, 0.03, 34, (u) => 0.26 * u ** 1.3, 500, 2800, 0.6); }, { peak: 0.85, drive: 1.1, room: 0.06 });
  make('cast_ferryman', 0.45, (b) => { for (let t = 0.01, i = 0; t < 0.24; i++) { cracks(b, t, 3, (u) => u * 0.006, 420 + i * 20, 1300, 0.55, [0.002, 0.005]); t += between(0.012, 0.028); } const e = arc(0.36, 0.86); air(b, 0.08, 0.36, 260, (t) => 700 + 3600 * e(t), 1.4, e); bubbles(b, 0.1, 34, (u) => u * 0.3, 400, 1600, 0.5); }, { peak: 0.65, drive: 1, room: 0.04 });
  make('burst_ferryman', 1.05, (b) => { air(b, 0, 0.03, 1000, 9000, 1.4, hit(0.005)); air(b, 0, 0.3, 130, 800, 2.2, hit(0.05)); pop(b, 0, 260, 620, 0.04, 0.7); const g = gust(26, 0.5); air(b, 0, 1, 420, (t) => 1500 + 6500 * Math.exp(-t * 3.6), 1.9, (t) => Math.min(1, t / 0.02) * Math.exp(-t / 0.2) * g(t)); bubbles(b, 0.06, 110, (u) => 0.85 * u ** 1.3, 380, 3000, 0.7); }, { drive: 1.2, room: 0.08, tail: 0.18 });
};
const small = { peak: 0.55, drive: 1, room: 0.04 }, blow = { peak: 0.85, drive: 1.1, room: 0.06 }, wind = { peak: 0.6, drive: 1, room: 0.04 }, big = { drive: 1.2, room: 0.09, tail: 0.18 };
const ding = (b, t, v, lo = 2600, hi = 7600, len = 0.09) => cloud(b, t, 60, lo, hi, [len * 0.25, len], 0.5 * v, 0.002);           // small metal, no note
const thud = (b, t, v, top = 800) => air(b, t, 0.16, 170, top, 1.8 * v, hit(0.026));
const whoosh = (b, t, d, lo, hi, v, top = 0.5) => { const e = arc(d, top); air(b, t, d, (x) => lo * (0.6 + 0.7 * e(x)), (x) => hi * (0.45 + 0.75 * e(x)), v, e); };
const page = (b, t, d, v) => { const g = gust(70, 0.7); air(b, t, d, (x) => 1200 + x * 5000, 9000, v, (x) => arc(d, 0.5)(x) * g(x)); cracks(b, t, 8, (u) => u * d, 1500, 6000, v * 0.6, [0.0008, 0.003]); };
const shards = (b, t, n, d, v, lo = 1500, hi = 7500) => { for (let i = 0; i < n; i++) cloud(b, t + d * rnd() ** 1.5, 7, lo, hi, [0.006, 0.026], v * rnd(), 0.002); };
const ratchet = (b, t, d, n, v) => { for (let i = 0; i < n; i++) cracks(b, t + d * i / n, 3, (u) => u * 0.002, 1700 + i * 40, 4600 + i * 60, v, [0.0006, 0.002]); };
// 루미에 (열쇠, 앞줄): a key as big as an arm. Skill: the bolt turns and the door shuts.
G.innkeeper_key = () => {
  make('swing_innkeeper_key', 0.26, (b) => { whoosh(b, 0, 0.24, 500, 3200, 1.3, 0.55); [0.03, 0.09, 0.14].forEach((t) => ding(b, t, 0.18)); }, small);
  make('land_innkeeper_key', 0.3, (b) => { air(b, 0, 0.015, 2000, 9000, 1, hit(0.002)); thud(b, 0, 1, 1000); pop(b, 0, 420, 150, 0.022, 0.5, 0.6); ding(b, 0, 1, 1500, 6500, 0.07); ding(b, 0.07, 0.35); }, blow);
  make('cast_innkeeper_key', 0.44, (b) => { ding(b, 0.02, 0.4); ratchet(b, 0.08, 0.2, 7, 1); cracks(b, 0.34, 12, (u) => u * 0.012, 700, 3200, 2, [0.002, 0.006]); air(b, 0.34, 0.08, 260, 1300, 1.4, hit(0.016)); }, wind);
  make('burst_innkeeper_key', 0.8, (b) => { thud(b, 0, 1.6, 900); pop(b, 0, 360, 95, 0.05, 0.8, 0.6); cracks(b, 0, 22, (u) => u * u * 0.08, 400, 2600, 1.5, [0.002, 0.008]); ding(b, 0.05, 0.5, 1500, 5000); whoosh(b, 0.06, 0.6, 500, 3600, 0.9, 0.25); }, big);
};
// 루미에 (랜턴, 뒷줄): warm light. Skill: the flame grows and rolls out.
G.innkeeper_lantern = () => {
  make('swing_innkeeper_lantern', 0.26, (b) => { cracks(b, 0, 5, (u) => u * 0.02, 1500, 5000, 1, [0.001, 0.003]); flame(b, 0.01, 0.24, 500, 3600, 1.4, arc(0.24, 0.3)); }, small);
  make('land_innkeeper_lantern', 0.34, (b) => { pop(b, 0, 300, 760, 0.025, 0.7); air(b, 0, 0.12, 260, 1600, 1.4, hit(0.022)); flame(b, 0.01, 0.3, 450, 4200, 1.2, (t) => Math.exp(-t / 0.07)); shards(b, 0.03, 6, 0.15, 0.14, 3500, 9000); }, blow);
  make('cast_innkeeper_lantern', 0.46, (b) => { ding(b, 0.02, 0.25); flame(b, 0, 0.45, (t) => 300 + 700 * t, 4200, 1.7, arc(0.45, 0.88)); }, wind);
  make('burst_innkeeper_lantern', 0.95, (b) => { pop(b, 0, 260, 820, 0.05, 0.8); thud(b, 0, 1.1); flame(b, 0, 0.8, 260, 2600, 1.9, (t) => Math.min(1, t / 0.03) * Math.exp(-t / 0.2)); whoosh(b, 0.04, 0.6, 1200, 6500, 0.8, 0.3); shards(b, 0.05, 26, 0.6, 0.24, 3500, 10000); }, big);
};
// 사서: paper and wet ink. Skill: the book opens, the stamp comes down.
G.librarian = () => {
  make('swing_librarian', 0.24, (b) => page(b, 0, 0.22, 1.2), small);
  make('land_librarian', 0.32, (b) => { air(b, 0, 0.12, 300, 2200, 1.5, hit(0.02)); pop(b, 0, 560, 200, 0.026, 0.8, 0.6); bubbles(b, 0.02, 16, (u) => 0.18 * u, 500, 1900, 0.7); }, blow);
  make('cast_librarian', 0.46, (b) => { page(b, 0, 0.12, 0.7); page(b, 0.1, 0.12, 0.9); page(b, 0.2, 0.24, 1.2); air(b, 0.4, 0.05, 300, 1500, 1.2, hit(0.012)); }, wind);
  make('burst_librarian', 0.75, (b) => { thud(b, 0, 1.5, 1100); pop(b, 0, 480, 120, 0.035, 0.9, 0.5); cracks(b, 0, 14, (u) => u * 0.02, 600, 2600, 1.4, [0.002, 0.006]); bubbles(b, 0.04, 40, (u) => 0.45 * u ** 1.3, 380, 1900, 0.8); page(b, 0.12, 0.3, 0.6); }, big);
};
// 재단사: needle, thread, scissors.
G.tailor = () => {
  const snip = (b, t, v) => { air(b, t, 0.05, 2500, 9000, 0.9 * v, arc(0.05, 0.7)); ding(b, t + 0.045, 0.7 * v, 3200, 9000, 0.04); cracks(b, t + 0.045, 5, (u) => u * 0.004, 2000, 6000, 1.2 * v, [0.0008, 0.003]); };
  make('swing_tailor', 0.18, (b) => whoosh(b, 0, 0.16, 2200, 8500, 1, 0.5), small);
  make('land_tailor', 0.28, (b) => { cracks(b, 0, 40, (u) => u * 0.12, 1400, 6500, 1.3, [0.0008, 0.003]); air(b, 0, 0.13, (t) => 1000 + t * 9000, 8000, 1, hit(0.045)); thud(b, 0, 0.6); }, blow);
  make('cast_tailor', 0.42, (b) => { for (let i = 0; i < 26; i++) cracks(b, i * 0.0135, 2, (u) => u * 0.003, 1500 + i * 70, 4200 + i * 90, 0.5 + i * 0.02, [0.0008, 0.002]); whoosh(b, 0.05, 0.36, 1600, 7000, 0.7, 0.9); }, wind);
  make('burst_tailor', 0.7, (b) => { snip(b, 0, 1); snip(b, 0.13, 1.1); air(b, 0.24, 0.12, 250, 1300, 1.6, hit(0.022)); pop(b, 0.24, 280, 620, 0.026, 0.8); whoosh(b, 0.25, 0.35, 900, 4200, 0.7, 0.2); }, big);
};
// 도공: pots. A dull clay knock and crumbs; the kiln.
G.potter = () => {
  const pot = (b, t, v) => { cracks(b, t, 9, (u) => u * 0.006, 700, 2600, 1.8 * v, [0.003, 0.008]); air(b, t, 0.1, 260, 1200, 1.2 * v, hit(0.018)); cloud(b, t, 50, 900, 4200, [0.008, 0.025], 0.4 * v, 0.002); };
  make('swing_potter', 0.28, (b) => whoosh(b, 0, 0.26, 350, 2100, 1.4, 0.55), small);
  make('land_potter', 0.36, (b) => { pot(b, 0, 1.2); pop(b, 0, 420, 170, 0.024, 0.5, 0.6); shards(b, 0.03, 16, 0.22, 0.5, 1100, 5200); }, blow);
  make('cast_potter', 0.48, (b) => { flame(b, 0, 0.46, 220, (t) => 1200 + 4500 * t, 1.9, arc(0.46, 0.88)); cracks(b, 0.05, 20, (u) => u * 0.38, 1300, 6000, 0.7, [0.0006, 0.002]); }, wind);
  make('burst_potter', 0.75, (b) => { pot(b, 0, 1); pot(b, 0.12, 1.4); pop(b, 0.12, 330, 700, 0.026, 0.5); flame(b, 0.1, 0.55, 300, 2600, 1.1, (t) => Math.exp(-t / 0.14)); }, big);
};
// 배달부: letters and a bicycle. The skill's hit is short because it comes three times.
G.courier = () => {
  make('swing_courier', 0.18, (b) => { page(b, 0, 0.08, 0.8); whoosh(b, 0.03, 0.14, 1600, 7000, 0.9, 0.4); }, small);
  make('land_courier', 0.22, (b) => { air(b, 0, 0.08, 500, 3200, 1.6, hit(0.012)); cracks(b, 0, 12, (u) => u * u * 0.04, 1000, 4500, 1.3, [0.001, 0.004]); pop(b, 0, 640, 280, 0.016, 0.5); }, blow);
  make('cast_courier', 0.42, (b) => { for (let i = 0; i < 9; i++) ding(b, 0.01 + i * 0.03, i < 5 ? 0.55 : 0.65, 2800, 8000, 0.05); whoosh(b, 0.18, 0.24, 1000, 6000, 1, 0.8); }, wind);
  make('burst_courier', 0.3, (b) => { air(b, 0, 0.1, 350, 2600, 1.8, hit(0.017)); pop(b, 0, 420, 900, 0.022, 0.8); cracks(b, 0, 16, (u) => u * u * 0.07, 1000, 5000, 1.2, [0.001, 0.004]); page(b, 0.03, 0.16, 0.6); }, blow);
};
// 토끼: springy. A mallet on soft rice cake.
G.rabbit = () => {
  make('swing_rabbit', 0.24, (b) => { pop(b, 0, 260, 780, 0.028, 0.5); whoosh(b, 0.03, 0.2, 1000, 5200, 1, 0.45); }, small);
  make('land_rabbit', 0.28, (b) => { pop(b, 0, 540, 150, 0.032, 0.8, 0.5); air(b, 0, 0.12, 240, 1300, 1.7, hit(0.02)); air(b, 0.05, 0.08, 600, 2600, 0.7, arc(0.08, 0.3)); shards(b, 0.02, 5, 0.12, 0.14, 4000, 9500); }, blow);
  make('cast_rabbit', 0.4, (b) => { pop(b, 0, 220, 1100, 0.06, 0.8, 0.5); whoosh(b, 0.03, 0.36, 800, 6500, 1.1, 0.75); shards(b, 0.1, 10, 0.25, 0.14, 4000, 9500); }, wind);
  make('burst_rabbit', 0.7, (b) => { thud(b, 0, 1.5, 900); pop(b, 0, 620, 125, 0.036, 0.7, 0.8); pop(b, 0.13, 300, 620, 0.022, 0.4); shards(b, 0.02, 26, 0.45, 0.28, 3800, 10000); }, big);
};
// 시계공: gears. Skill: winds up, one clack, everything holds its breath.
G.clockmaker = () => {
  make('swing_clockmaker', 0.2, (b) => { ratchet(b, 0, 0.08, 4, 1); whoosh(b, 0.05, 0.14, 1800, 7000, 0.7, 0.4); }, small);
  make('land_clockmaker', 0.28, (b) => { ding(b, 0, 1, 2200, 8000, 0.06); cracks(b, 0, 10, (u) => u * 0.008, 1200, 4200, 1.7, [0.001, 0.004]); thud(b, 0, 0.6, 1200); ratchet(b, 0.07, 0.08, 4, 0.5); }, blow);
  make('cast_clockmaker', 0.48, (b) => { ratchet(b, 0, 0.42, 19, 1.1); whoosh(b, 0.1, 0.36, 700, 3200, 0.5, 0.92); }, wind);
  make('burst_clockmaker', 0.8, (b) => { cracks(b, 0, 14, (u) => u * 0.01, 600, 2800, 2.2, [0.002, 0.008]); thud(b, 0, 1.2, 1100); ding(b, 0.004, 1.1, 1500, 7000, 0.16); [0.24, 0.44, 0.64].forEach((t, i) => cracks(b, t, 4, (u) => u * 0.003, 1500 - i * 200, 3600, 1 - i * 0.28, [0.001, 0.004])); }, big);
};
// 음유시인: the one guest who plays a string.
G.bard = () => {
  make('swing_bard', 0.32, (b) => { pluck(b, 0, 392, 0.3, 0.9); air(b, 0, 0.02, 1500, 6000, 0.4, hit(0.004)); }, small);
  make('land_bard', 0.3, (b) => { pop(b, 0, 380, 760, 0.024, 0.7); air(b, 0, 0.1, 350, 2200, 1.4, hit(0.016)); shards(b, 0.01, 9, 0.14, 0.2, 3500, 9000); }, blow);
  make('cast_bard', 0.5, (b) => { cracks(b, 0.02, 4, (u) => u * 0.004, 700, 2200, 1.2, [0.002, 0.005]); cracks(b, 0.16, 4, (u) => u * 0.004, 700, 2200, 1.4, [0.002, 0.005]); [196, 246.9, 293.7, 392].forEach((f, i) => pluck(b, 0.28 + i * 0.03, f, 0.2, 0.6)); }, wind);
  make('burst_bard', 1.05, (b) => { [196, 246.9, 293.7, 392, 493.9].forEach((f, i) => pluck(b, i * 0.022, f, 1, 0.75)); air(b, 0, 0.1, 300, 1600, 0.8, hit(0.02)); whoosh(b, 0.05, 0.6, 1500, 6500, 0.35, 0.3); }, { drive: 1, room: 0.12, tail: 0.2 });
};
// 요리사: ladle and pot. Skill: it bubbles, then bowls on the table.
G.cook = () => {
  make('swing_cook', 0.26, (b) => { whoosh(b, 0, 0.24, 500, 3000, 1.3, 0.55); bubbles(b, 0.05, 5, (u) => u * 0.12, 500, 1300, 0.4); }, small);
  make('land_cook', 0.32, (b) => { cloud(b, 0, 90, 1000, 6000, [0.012, 0.05], 0.8, 0.002); cracks(b, 0, 8, (u) => u * 0.006, 800, 3000, 1.6, [0.002, 0.005]); thud(b, 0, 0.9, 1000); bubbles(b, 0.04, 8, (u) => u * 0.15, 500, 1600, 0.5); }, blow);
  make('cast_cook', 0.5, (b) => { bubbles(b, 0, 46, (u) => 0.44 * u ** 0.8, 240, 1100, 0.9); const g = gust(20, 0.5); air(b, 0, 0.48, 1500, 6000, 0.35, (t) => arc(0.48, 0.85)(t) * g(t)); }, wind);
  make('burst_cook', 0.8, (b) => { [0, 0.09, 0.18].forEach((t, i) => { cracks(b, t, 6, (u) => u * 0.005, 900, 3000, 1.5, [0.002, 0.006]); air(b, t, 0.07, 300, 1300, 1.1, hit(0.013)); cloud(b, t, 40, 1400, 5500, [0.008, 0.03], 0.35, 0.002); }); air(b, 0.2, 0.55, 1300, 5500, 0.6, (t) => Math.min(1, t / 0.05) * Math.exp(-t / 0.15)); shards(b, 0.22, 20, 0.45, 0.2, 4000, 10000); }, big);
};
// 목욕탕지기: a wooden bucket and warm water.
G.bathkeeper = () => {
  make('swing_bathkeeper', 0.3, (b) => { cracks(b, 0, 5, (u) => u * 0.008, 500, 1800, 1, [0.002, 0.006]); whoosh(b, 0.02, 0.26, 700, 3600, 1.1, 0.5); bubbles(b, 0.05, 14, (u) => u * 0.18, 450, 1700, 0.5); }, small);
  make('land_bathkeeper', 0.42, (b) => { thud(b, 0, 0.9, 1400); const g = gust(38, 0.5); air(b, 0, 0.36, 700, (t) => 7000 - t * 9000, 1.4, (t) => Math.exp(-t / 0.075) * g(t)); bubbles(b, 0.02, 34, (u) => 0.32 * u, 380, 1900, 0.7); }, blow);
  make('cast_bathkeeper', 0.5, (b) => { bubbles(b, 0, 70, (u) => 0.46 * u, 420, 2300, 0.7); const g = gust(24, 0.4); air(b, 0, 0.48, 700, 3800, 0.8, (t) => arc(0.48, 0.7)(t) * g(t)); }, wind);
  make('burst_bathkeeper', 1, (b) => { air(b, 0, 0.2, 220, 1300, 1.6, hit(0.035)); pop(b, 0, 240, 560, 0.04, 0.6); const g = gust(9, 0.4); air(b, 0.02, 0.95, 1400, (t) => 6500 - t * 3500, 1.2, (t) => Math.min(1, t / 0.08) * Math.exp(-t / 0.25) * g(t)); bubbles(b, 0.05, 60, (u) => 0.75 * u, 320, 1500, 0.6); }, big);
};
// 안내인: a swinging lantern and a hand bell.
G.guide = () => {
  make('swing_guide', 0.26, (b) => { cracks(b, 0, 5, (u) => u * 0.02, 1200, 3600, 0.9, [0.001, 0.004]); whoosh(b, 0.02, 0.22, 1100, 5200, 1, 0.45); }, small);
  make('land_guide', 0.3, (b) => { pop(b, 0, 460, 900, 0.022, 0.7); air(b, 0, 0.1, 350, 2000, 1.4, hit(0.016)); ding(b, 0, 0.6, 2800, 8500, 0.08); }, blow);
  make('cast_guide', 0.46, (b) => { ding(b, 0.03, 1, 2400, 8000, 0.11); ding(b, 0.23, 1.2, 2400, 8000, 0.13); }, wind);
  make('burst_guide', 0.65, (b) => { air(b, 0, 0.14, 260, 1700, 1.6, hit(0.022)); pop(b, 0, 380, 1050, 0.034, 0.9); ding(b, 0.01, 0.8, 2800, 9000, 0.16); whoosh(b, 0.03, 0.4, 1300, 6000, 0.6, 0.2); }, big);
};
// 손님이 맞을 때: a soft bump, coloured by what the guest wears. Small, because it comes often.
const OUCH = { innkeeper: ['cloth', 420], hunter: ['cloth', 480], tailor: ['cloth', 540], witch: ['glass', 560], clockmaker: ['metal', 480], bard: ['wood', 500], cook: ['metal', 380], swordsman: ['metal', 520], librarian: ['paper', 500],
  potter: ['clay', 360], courier: ['paper', 580], ferryman: ['wood', 420], giant: ['wood', 260], bathkeeper: ['wood', 380], guide: ['cloth', 500], rabbit: ['cloth', 680], dragon: ['fire', 440] };
G.ouch = () => { for (const [id, [stuff, f]] of Object.entries(OUCH)) make('ouch_' + id, 0.2, (b) => {
  air(b, 0, 0.12, f * 0.5, f * 2.4, 1.6, hit(0.02, 0.002)); pop(b, 0, f, f * 0.45, 0.02, 0.45, 0.8);
  if (stuff === 'glass') shards(b, 0.01, 7, 0.1, 0.3, 3000, 9000); if (stuff === 'metal') ding(b, 0, 0.35, 1800, 6000, 0.04); if (stuff === 'paper') page(b, 0.01, 0.12, 0.6);
  if (stuff === 'wood' || stuff === 'clay') cracks(b, 0, 7, (u) => u * 0.02, f * 1.6, f * 6, 1.1, [0.002, 0.005]); if (stuff === 'cloth') air(b, 0.01, 0.12, 1200, 4500, 0.5, arc(0.12, 0.3)); if (stuff === 'fire') flame(b, 0.01, 0.16, 600, 4000, 0.9, arc(0.16, 0.3));
}, { peak: 0.6, drive: 1, room: 0.04 }); };
run(G);
