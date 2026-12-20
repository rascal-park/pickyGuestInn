// Per-character sounds: attack (atk), hit (hit) and skill for each of the 17 fighters.
// Usage: node tools/audio/make_character_sfx.js   (writes assets/audio/sfx_atk_<id>.wav, sfx_hit_<id>.wav, sfx_skill_<id>.wav)
// Reuses the synth of make_audio.js (everything above its "sound effects" section) without touching the existing effects.
'use strict';
const fs = require('fs');
const path = require('path');
const src = fs.readFileSync(path.join(__dirname, 'make_audio.js'), 'utf8').split('// ---------- sound effects ----------')[0];
const { tone, hz, writeWav, sfx, rnd, echo } = new Function('require', '__dirname', src + '\nreturn { tone, hz, writeWav, sfx, rnd, echo };')(require, __dirname);

const T = (b, s, d, o) => tone(b, s, d, o);
const noise = (b, s, d, o) => tone(b, s, d, Object.assign({ wave: 'noise', freq: 8000, sustain: 0, decay: d }, o));
const ring = (b, s, f, vol, len = 0.3) => tone(b, s, 0.02, { wave: 'sine', freq: f, vol, decay: len, sustain: 0, release: len * 0.5 });
const bell = (b, s, f, vol, len = 0.4) => { ring(b, s, f, vol, len); ring(b, s, f * 2.76, vol * 0.3, len * 0.5); ring(b, s, f * 5.4, vol * 0.12, len * 0.3); };

const S = {};   // id -> { atk, hit, skill }

S.innkeeper = {
  atk: () => sfx(0.35, (b) => { T(b, 0, 0.06, { wave: 'sine', pitch: (t) => 330 - t * 900, vol: 0.5, decay: 0.06, sustain: 0 }); bell(b, 0.03, hz('E6'), 0.25, 0.3); }),
  hit: () => sfx(0.3, (b) => { T(b, 0, 0.14, { wave: 'triangle', pitch: (t) => 300 - t * 500, vol: 0.4, decay: 0.14, sustain: 0 }); noise(b, 0, 0.05, { vol: 0.15, lowpass: 2000 }); }),
  skill: () => sfx(0.9, (b) => { ['C5', 'E5', 'G5', 'C6'].forEach((n, i) => bell(b, i * 0.09, hz(n), 0.22, 0.5)); T(b, 0, 0.7, { wave: 'sine', freq: hz('C4'), vol: 0.15, attack: 0.1, decay: 0.5, sustain: 0.2 }); }),
};
S.hunter = {
  atk: () => sfx(0.4, (b) => { noise(b, 0, 0.04, { vol: 0.2, lowpass: 1500 }); T(b, 0.02, 0.25, { wave: 'triangle', pitch: (t) => 600 + Math.sin(t * 300) * 80 - t * 500, vol: 0.3, decay: 0.2, sustain: 0 }); noise(b, 0.05, 0.2, { vol: 0.2, pitch: (t) => 7000 - t * 20000, lowpass: 5000 }); }),
  hit: () => sfx(0.25, (b) => { T(b, 0, 0.1, { wave: 'sine', pitch: (t) => 220 - t * 400, vol: 0.4, decay: 0.1, sustain: 0 }); noise(b, 0, 0.08, { vol: 0.2, lowpass: 1800 }); }),
  skill: () => sfx(0.7, (b) => { noise(b, 0, 0.5, { vol: 0.3, attack: 0.05, decay: 0.45, sustain: 0.1, lowpass: 2500 }); for (let i = 0; i < 8; i++) noise(b, 0.1 + i * 0.05, 0.02, { vol: 0.3, lowpass: 6000 }); T(b, 0, 0.3, { wave: 'saw', pitch: (t) => 300 + t * 1500, vol: 0.1, decay: 0.3, sustain: 0, lowpass: 2500 }); }),
};
S.tailor = {
  atk: () => sfx(0.3, (b) => { [0, 0.09].forEach((s) => { noise(b, s, 0.05, { vol: 0.3, freq: 9000, lowpass: 7000 }); T(b, s, 0.08, { wave: 'square', duty: 0.125, freq: 3200, vol: 0.1, decay: 0.07, sustain: 0, lowpass: 6000 }); }); }),
  hit: () => sfx(0.3, (b) => { noise(b, 0, 0.22, { vol: 0.35, pitch: (t) => 6000 - t * 12000, lowpass: 3500, attack: 0.02 }); T(b, 0, 0.08, { wave: 'sine', freq: 200, vol: 0.2, decay: 0.08, sustain: 0 }); }),
  skill: () => sfx(0.8, (b) => { ['E5', 'G5', 'B5', 'E6'].forEach((n, i) => T(b, i * 0.07, 0.1, { wave: 'sine', freq: hz(n), vol: 0.2, decay: 0.4, sustain: 0.1, vibrato: 0.01, release: 0.25 })); noise(b, 0.1, 0.4, { vol: 0.1, lowpass: 3500, attack: 0.1 }); }),
};
S.witch = {
  atk: () => sfx(0.5, (b) => { T(b, 0, 0.3, { wave: 'sine', pitch: (t) => 500 + t * 2200, vol: 0.2, decay: 0.3, sustain: 0, vibrato: 0.04 }); bell(b, 0.15, hz('B6'), 0.12, 0.3); }),
  hit: () => sfx(0.35, (b) => { T(b, 0, 0.2, { wave: 'sine', pitch: (t) => 900 - t * 1200, vol: 0.3, decay: 0.2, sustain: 0, vibrato: 0.05 }); bell(b, 0, hz('D6'), 0.12, 0.2); }),
  skill: () => sfx(1.0, (b) => { T(b, 0, 0.4, { wave: 'sine', pitch: (t) => 80 + t * 40, vol: 0.5, decay: 0.4, sustain: 0 }); noise(b, 0.05, 0.4, { vol: 0.3, lowpass: 2000 }); ['E6', 'G6', 'B6', 'D7'].forEach((n, i) => bell(b, 0.1 + i * 0.07, hz(n), 0.14, 0.5)); }),
};
S.clockmaker = {
  atk: () => sfx(0.3, (b) => { for (let i = 0; i < 3; i++) T(b, i * 0.04, 0.025, { wave: 'square', freq: 1800 + i * 300, vol: 0.18, decay: 0.025, sustain: 0, lowpass: 5000 }); bell(b, 0.12, hz('G6'), 0.18, 0.2); }),
  hit: () => sfx(0.35, (b) => { T(b, 0, 0.25, { wave: 'sine', pitch: (t) => 400 + Math.sin(t * 60) * 120, vol: 0.3, decay: 0.25, sustain: 0 }); T(b, 0, 0.05, { wave: 'square', freq: 1500, vol: 0.12, decay: 0.05, sustain: 0 }); }),
  skill: () => sfx(0.8, (b) => { T(b, 0, 0.04, { wave: 'square', freq: 1300, vol: 0.25, decay: 0.04, sustain: 0 }); T(b, 0.2, 0.04, { wave: 'square', freq: 900, vol: 0.25, decay: 0.04, sustain: 0 }); bell(b, 0.4, hz('C6'), 0.25, 0.4); bell(b, 0.45, hz('G6'), 0.15, 0.4); }),
};
S.bard = {
  atk: () => sfx(0.4, (b) => { T(b, 0, 0.3, { wave: 'triangle', freq: hz('D5'), vol: 0.35, decay: 0.3, sustain: 0, release: 0.1 }); T(b, 0, 0.2, { wave: 'saw', freq: hz('D5') * 2, vol: 0.06, decay: 0.15, sustain: 0, lowpass: 3000 }); }),
  hit: () => sfx(0.3, (b) => { T(b, 0, 0.2, { wave: 'triangle', freq: hz('D5'), vol: 0.25, decay: 0.2, sustain: 0 }); T(b, 0, 0.2, { wave: 'triangle', freq: hz('Eb5'), vol: 0.25, decay: 0.2, sustain: 0 }); }),
  skill: () => sfx(1.0, (b) => { ['D4', 'A4', 'D5', 'F#5', 'A5'].forEach((n, i) => T(b, i * 0.07, 0.3, { wave: 'triangle', freq: hz(n), vol: 0.28, decay: 0.45, sustain: 0.05, release: 0.2 })); }),
};
S.cook = {
  atk: () => sfx(0.4, (b) => { T(b, 0, 0.05, { wave: 'sine', freq: 220, vol: 0.4, decay: 0.05, sustain: 0 }); [1, 2.4, 4.1].forEach((m, i) => ring(b, 0.02, 520 * m, 0.22 / (i + 1), 0.3)); }),
  hit: () => sfx(0.3, (b) => { T(b, 0, 0.15, { wave: 'sine', pitch: (t) => 180 - t * 300, vol: 0.45, decay: 0.15, sustain: 0 }); ring(b, 0, 380, 0.15, 0.15); }),
  skill: () => sfx(0.9, (b) => { noise(b, 0, 0.6, { vol: 0.25, attack: 0.05, decay: 0.5, sustain: 0.15, lowpass: 5000 }); bell(b, 0.55, hz('A6'), 0.25, 0.3); }),
};
S.swordsman = {
  atk: () => sfx(0.35, (b) => { noise(b, 0, 0.14, { vol: 0.4, attack: 0.02, pitch: (t) => 9000 - t * 30000, lowpass: 6500 }); ring(b, 0.1, 2200, 0.14, 0.25); }),
  hit: () => sfx(0.3, (b) => { noise(b, 0, 0.05, { vol: 0.35, lowpass: 5000 }); ring(b, 0, 1100, 0.2, 0.2); ring(b, 0, 1700, 0.12, 0.15); }),
  skill: () => sfx(0.7, (b) => { noise(b, 0, 0.2, { vol: 0.25, attack: 0.05, lowpass: 4500 }); ring(b, 0.1, 2600, 0.2, 0.5); T(b, 0.2, 0.3, { wave: 'sine', pitch: (t) => 400 + t * 800, vol: 0.18, decay: 0.3, sustain: 0 }); }),
};
S.librarian = {
  atk: () => sfx(0.35, (b) => { noise(b, 0, 0.1, { vol: 0.3, attack: 0.03, lowpass: 3500 }); noise(b, 0.12, 0.1, { vol: 0.15, freq: 9000, lowpass: 6000 }); T(b, 0.12, 0.1, { wave: 'saw', pitch: (t) => 2200 + Math.sin(t * 200) * 300, vol: 0.05, decay: 0.1, sustain: 0, lowpass: 4000 }); }),
  hit: () => sfx(0.3, (b) => { T(b, 0, 0.12, { wave: 'sine', pitch: (t) => 150 - t * 200, vol: 0.45, decay: 0.12, sustain: 0 }); noise(b, 0, 0.08, { vol: 0.2, lowpass: 1500 }); }),
  skill: () => sfx(0.7, (b) => { noise(b, 0, 0.35, { vol: 0.3, pitch: (t) => 3000 - t * 6000, lowpass: 1500, attack: 0.02 }); for (let i = 0; i < 3; i++) T(b, 0.1 + i * 0.09, 0.08, { wave: 'sine', pitch: (t) => 300 + t * 2500, vol: 0.18, decay: 0.08, sustain: 0 }); }),
};
S.potter = {
  atk: () => sfx(0.35, (b) => { T(b, 0, 0.18, { wave: 'sine', pitch: (t) => 200 - t * 500, vol: 0.55, decay: 0.18, sustain: 0 }); noise(b, 0, 0.06, { vol: 0.25, lowpass: 1200 }); ring(b, 0.03, 880, 0.1, 0.2); }),
  hit: () => sfx(0.3, (b) => { ring(b, 0, 1400, 0.25, 0.12); ring(b, 0.02, 2100, 0.15, 0.1); noise(b, 0, 0.05, { vol: 0.25, lowpass: 4500 }); }),
  skill: () => sfx(0.8, (b) => { T(b, 0, 0.5, { wave: 'sine', freq: 196, vol: 0.4, decay: 0.5, sustain: 0.15, release: 0.2 }); ring(b, 0, 392, 0.2, 0.5); ring(b, 0, 590, 0.1, 0.4); }),
};
S.courier = {
  atk: () => sfx(0.25, (b) => { noise(b, 0, 0.1, { vol: 0.3, pitch: (t) => 3000 + t * 9000, lowpass: 5500 }); T(b, 0.06, 0.04, { wave: 'square', duty: 0.25, freq: 1400, vol: 0.12, decay: 0.04, sustain: 0 }); }),
  hit: () => sfx(0.25, (b) => { T(b, 0, 0.15, { wave: 'triangle', pitch: (t) => 1500 - t * 4000 + Math.sin(t * 90) * 100, vol: 0.3, decay: 0.15, sustain: 0 }); }),
  skill: () => sfx(0.6, (b) => { [0, 0.14].forEach((s) => { bell(b, s, hz('E7'), 0.22, 0.25); }); noise(b, 0.25, 0.2, { vol: 0.15, pitch: (t) => 3000 + t * 5000, lowpass: 5000 }); }),
};
S.ferryman = {
  atk: () => sfx(0.5, (b) => { noise(b, 0, 0.3, { vol: 0.3, attack: 0.05, pitch: (t) => 4000 - t * 7000, lowpass: 2200 }); T(b, 0.15, 0.2, { wave: 'sine', pitch: (t) => 180 - t * 250, vol: 0.4, decay: 0.2, sustain: 0 }); }),
  hit: () => sfx(0.35, (b) => { T(b, 0, 0.25, { wave: 'saw', pitch: (t) => 140 + Math.sin(t * 50) * 20, vol: 0.12, decay: 0.2, sustain: 0, lowpass: 600 }); noise(b, 0, 0.15, { vol: 0.2, lowpass: 1500 }); }),
  skill: () => sfx(1.0, (b) => { for (let i = 0; i < 4; i++) T(b, i * 0.15, 0.2, { wave: 'sine', pitch: (t) => 260 + i * 40 - t * 120, vol: 0.28, attack: 0.04, decay: 0.2, sustain: 0.05, release: 0.15 }); noise(b, 0, 0.8, { vol: 0.08, attack: 0.2, lowpass: 1200, decay: 0.6 }); }),
};
S.giant = {
  atk: () => sfx(0.65, (b) => { noise(b, 0, 0.1, { vol: 0.2, attack: 0.05, lowpass: 800 }); T(b, 0.12, 0.45, { wave: 'sine', pitch: (t) => 90 - t * 100, vol: 0.8, decay: 0.45, sustain: 0 }); noise(b, 0.12, 0.2, { vol: 0.4, lowpass: 600 }); }),
  hit: () => sfx(0.45, (b) => { T(b, 0, 0.3, { wave: 'saw', pitch: (t) => 75 - t * 40, vol: 0.3, attack: 0.02, decay: 0.3, sustain: 0.1, lowpass: 400 }); noise(b, 0, 0.1, { vol: 0.2, lowpass: 500 }); }),
  skill: () => sfx(1.1, (b) => { T(b, 0, 0.5, { wave: 'sine', pitch: (t) => 70 - t * 40, vol: 0.9, decay: 0.5, sustain: 0 }); noise(b, 0, 0.8, { vol: 0.3, lowpass: 400, decay: 0.7, attack: 0.02 }); ring(b, 0.05, 330, 0.1, 0.5); }),
};
S.bathkeeper = {
  atk: () => sfx(0.4, (b) => { noise(b, 0, 0.2, { vol: 0.2, attack: 0.04, lowpass: 2000 }); for (let i = 0; i < 3; i++) T(b, 0.05 + i * 0.06, 0.06, { wave: 'sine', pitch: (t) => 300 + i * 150 + t * 3000, vol: 0.2, decay: 0.07, sustain: 0 }); }),
  hit: () => sfx(0.3, (b) => { noise(b, 0, 0.12, { vol: 0.3, lowpass: 2500 }); T(b, 0, 0.1, { wave: 'sine', pitch: (t) => 600 - t * 3000, vol: 0.3, decay: 0.1, sustain: 0 }); }),
  skill: () => sfx(1.0, (b) => { noise(b, 0, 0.7, { vol: 0.15, attack: 0.1, lowpass: 2500, decay: 0.55 }); for (let i = 0; i < 6; i++) T(b, 0.1 + i * 0.09, 0.05, { wave: 'sine', pitch: (t) => 500 + i * 100 + t * 2500, vol: 0.14, decay: 0.07, sustain: 0 }); bell(b, 0.55, hz('G5'), 0.2, 0.4); }),
};
S.guide = {
  atk: () => sfx(0.35, (b) => { noise(b, 0, 0.12, { vol: 0.2, attack: 0.04, pitch: (t) => 2500 + t * 3000, lowpass: 3500 }); ring(b, 0.1, 1560, 0.22, 0.22); ring(b, 0.1, 2340, 0.1, 0.18); }),
  hit: () => sfx(0.3, (b) => { ring(b, 0, 2400, 0.2, 0.15); ring(b, 0.03, 3100, 0.12, 0.1); T(b, 0, 0.08, { wave: 'sine', freq: 240, vol: 0.2, decay: 0.08, sustain: 0 }); }),
  skill: () => sfx(0.9, (b) => { T(b, 0, 0.7, { wave: 'triangle', pitch: (t) => 330 + t * 330, vol: 0.2, attack: 0.1, decay: 0.55, sustain: 0.15, release: 0.15 }); bell(b, 0.3, hz('E6'), 0.14, 0.5); }),
};
S.rabbit = {
  atk: () => sfx(0.25, (b) => { [0, 0.07].forEach((s) => T(b, s, 0.05, { wave: 'sine', pitch: (t) => 180 + t * 800, vol: 0.35, decay: 0.05, sustain: 0 })); noise(b, 0.07, 0.05, { vol: 0.12, lowpass: 3000 }); }),
  hit: () => sfx(0.3, (b) => { T(b, 0, 0.18, { wave: 'sine', pitch: (t) => 1500 + Math.sin(t * 40) * 300 - t * 2500, vol: 0.28, decay: 0.18, sustain: 0 }); }),
  skill: () => sfx(0.5, (b) => { noise(b, 0, 0.2, { vol: 0.2, pitch: (t) => 1500 + t * 12000, lowpass: 5000 }); T(b, 0.1, 0.25, { wave: 'sine', pitch: (t) => 600 + t * 2800, vol: 0.2, decay: 0.25, sustain: 0 }); bell(b, 0.25, hz('C7'), 0.12, 0.2); }),
};
S.dragon = {
  atk: () => sfx(0.8, (b) => { noise(b, 0, 0.6, { vol: 0.4, attack: 0.1, decay: 0.45, sustain: 0.2, lowpass: 2500 }); T(b, 0, 0.5, { wave: 'saw', pitch: (t) => 100 + t * 80, vol: 0.2, attack: 0.05, decay: 0.4, sustain: 0.2, lowpass: 600 }); }),
  hit: () => sfx(0.45, (b) => { T(b, 0, 0.3, { wave: 'saw', pitch: (t) => 130 - t * 90, vol: 0.3, attack: 0.02, decay: 0.3, sustain: 0.1, lowpass: 700, vibrato: 0.05 }); noise(b, 0, 0.12, { vol: 0.2, lowpass: 1800 }); }),
  skill: () => sfx(1.3, (b) => { T(b, 0, 0.3, { wave: 'sine', pitch: (t) => 60 - t * 20, vol: 0.7, decay: 0.3, sustain: 0 }); noise(b, 0.05, 1.0, { vol: 0.45, attack: 0.08, decay: 0.8, sustain: 0.15, lowpass: 2000 }); T(b, 0.05, 0.9, { wave: 'saw', pitch: (t) => 90 + Math.sin(t * 25) * 15, vol: 0.25, attack: 0.1, decay: 0.7, sustain: 0.2, lowpass: 500 }); for (let i = 0; i < 6; i++) noise(b, 0.4 + i * 0.1, 0.02, { vol: 0.25, lowpass: 5000 }); }),
};

let count = 0;
for (const [id, kinds] of Object.entries(S)) {
  for (const [kind, make] of Object.entries(kinds)) { writeWav(`sfx_${kind}_${id}`, make()); count++; }
}
console.log('wrote', count, 'files');
