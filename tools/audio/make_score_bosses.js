// Songs of the bosses (docs/art/04_SOUND_PLAN.md §2). Loaded by make_score.js. Each one turns the tune of its room into something with teeth.
// The title melody is never used here: it belongs to the inn.
'use strict';
module.exports = (K) => {
  const { midi, Song, bell, flute, fiddle, strings, choir, brass, bass, cello, clarinet, accordion, lowpad, celesta, drum, shaker, snare, tambourine,
    string, upright, clack, toll, air, cymbal, swell, staccato, pipes, master, form, lead, pick, harpsichord, xylo, horn, stac } = K;
  const T = {}, LOUD = 0.105;
  const roll = (S, sn, bar, from, n, v) => { for (let k = 0; k < n; k++) snare(sn, S.at(bar) + S.beat * (from + k / 4), v * (0.35 + 0.65 * k / n)); };
  const hitAll = (cy, big, s, v = 0.34) => { cymbal(cy, s, v); drum(big, s, 1, 50, 0.4, 0.6); };

  // 슬라임킹 「왕관 쓴 젤리」: C, 132 BPM, 36 bars. A tuba that takes itself very seriously, and a wobble.
  T.boss_slime = () => {
    const S = new Song(36, 132), b = S.beat, tu = S.bus(-0.1, 1.2), br = S.bus(0.2, 1.4), xy = S.bus(0.45, 1.3), pz = S.bus(-0.45, 1.2), big = S.bus(0, 0.45), sn = S.bus(0.15, 1.1), cy = S.bus(-0.3), cl = S.bus(0.35, 1.2), wob = S.bus(-0.5);
    form(S, 'boss_slime', `Cm Cm G G  C Am F G C F G C  C Am F G C F G C  Fm Cm G Cm Fm Ab G G  C Am F G C F G C`, [0, 4, 12, 20, 28], (s, [r, t, f], bar, sec) => {
      [[0, r - 12], [2, f - 24 < 33 ? f - 12 : f - 24]].forEach(([q, m]) => { brass(tu, s + q * b, b * 0.8, m, 0.34); upright(tu, s + q * b, m, 0.35, b * 0.8); });       // oom
      [1, 3].forEach((q) => [r + 12, t + 12, f + 12].forEach((m) => staccato(pz, s + q * b, m, sec === 3 ? 0.06 : 0.1, 0.12)));                                            // pah
      drum(big, s, 0.8, 58, 0.3, 0.5); drum(big, s + b * 2, 0.55, 62, 0.26, 0.4);
      [1, 3].forEach((q) => snare(sn, s + q * b, 0.15)); if (sec !== 3) [1.5, 3.5, 3.75].forEach((q) => snare(sn, s + q * b, 0.06));
      if (bar % 4 === 3) roll(S, sn, bar, 3, 4, 0.2);
      if (bar % 2) for (let k = 0; k < 3; k++) bell(wob, s + b * (2.5 + k * 0.25), r + 24 + k * 3, 0.06, { life: 0.3 });
      if ([4, 12, 28].includes(bar)) hitAll(cy, big, s);
    });
    lead(S, 0, 4, `C4:1 G3:1 C4:1 Eb4:1  G4:2 C4:2  D4:1 G3:1 D4:1 F4:1  G4:3 R:1`, [[brass, br, 0.22]]);
    const A = `C5:1.5 E5:0.5 G5:1 E5:1  A5:1.5 G5:0.5 E5:1 C5:1  F5:1 A5:1 C6:1 A5:1  G5:1 D5:1 B4:1 G4:1  C5:1.5 E5:0.5 G5:1 C6:1  A5:1.5 F5:0.5 C5:2  D5:1 F5:1 B4:1 D5:1  C5:2 G4:1 R:1`;
    lead(S, 4, 8, A, [[brass, br, 0.23, -12], [clarinet, cl, 0.13]]);
    lead(S, 12, 8, `E5:0.5 G5:0.5 C6:1 G5:1 E5:1  C6:0.5 B5:0.5 A5:1 E5:2  A5:0.5 G5:0.5 F5:1 A5:1 C6:1  B5:1 G5:1 D5:2  E5:0.5 G5:0.5 C6:1 E6:1 C6:1  A5:1 C6:1 F5:2  G5:0.5 A5:0.5 B5:1 D6:1 B5:1  C6:2 C5:1 R:1`, [[xylo, xy, 0.22], [clarinet, cl, 0.16]]);
    lead(S, 20, 8, `Ab4:1.5 C5:0.5 F5:2  Eb5:1.5 D5:0.5 C5:2  B4:1 D5:1 G5:2  Eb5:3 C5:1  Ab5:1.5 G5:0.5 F5:2  Eb5:1 C5:1 Ab4:2  G4:1 B4:1 D5:1 F5:1  G5:3 R:1`, [[brass, br, 0.2, -12], [pick, pz, 0.12, 12]]);
    lead(S, 28, 8, A, [[brass, br, 0.25, -12], [xylo, xy, 0.2, 12], [clarinet, cl, 0.14]]);
    master(S, 'bgm_boss_slime', { reverb: 0.2, room: 0.85, rms: LOUD });
  };

  // 여왕개미 「여왕의 방」: E minor, 150 BPM, 44 bars. The same feet, now all in step, with low brass on top.
  T.boss_anthill = () => {
    const S = new Song(44, 150), b = S.beat, st = S.bus(-0.4, 1.2), st2 = S.bus(0.4, 1.2), br = S.bus(0.1, 1.5), lo = S.bus(0), big = S.bus(0, 0.42), wd = S.bus(0.55, 1.2), wd2 = S.bus(-0.55, 1.2), sn = S.bus(0.2), cy = S.bus(-0.3), ch = S.bus(0), hi = S.bus(0.3);
    form(S, 'boss_anthill', `Em Em F F  Em Em Am B Em C F B  Em G Am B Em C B Em  C Am Em B C F B B  Em Em Am B Em C F B  C D Em Em C D B B`, [0, 4, 12, 20, 28, 36], (s, [r, t, f], bar, sec) => {
      const calm = sec === 3;
      for (let k = 0; k < 16; k++) if (!calm || k % 2 === 0) staccato(k % 2 ? st2 : st, s + k * b / 4, [r + 12, r + 12, f, r + 12, t + 12, r + 12, f, r + 12][k % 8], k % 4 ? 0.065 : 0.12, 0.08);
      [0, 0.75, 1.5, 2.5, 3.25].forEach((q) => { staccato(lo, s + q * b, r - 12, calm ? 0.12 : 0.24, 0.16); if (!calm) staccato(lo, s + q * b, r, 0.12, 0.14); });
      if (!calm) { drum(big, s, 0.85, 56, 0.28, 0.6); drum(big, s + b * 1.5, 0.5, 64, 0.2, 0.5); drum(big, s + b * 2.5, 0.65, 60, 0.24, 0.5); [1, 3].forEach((q) => snare(sn, s + q * b, 0.2)); }
      for (let k = 0; k < 8; k++) clack(k % 2 ? wd : wd2, s + k * b / 2, 76 + (k * 5) % 12, calm ? 0.09 : 0.06);
      if (calm || sec === 5) [r, t, f].forEach((m) => choir(ch, s, b * 4, m + 12, 0.055));
      if ([4, 12, 28, 36].includes(bar)) hitAll(cy, big, s); if (bar === 27) roll(S, sn, 27, 0, 16, 0.3), swell(cy, s, 0.4, b * 4);
    });
    lead(S, 0, 4, `E3:2 B3:2  E4:3 R:1  F3:2 C4:2  F4:3 R:1`, [[brass, br, 0.26]]);
    const A = `E4:1 F#4:0.5 G4:0.5 B4:2  E4:1 G4:0.5 B4:0.5 E5:2  C5:1 B4:0.5 A4:0.5 E4:2  D#4:1 F#4:1 B4:2  E4:1 F#4:0.5 G4:0.5 B4:1 E5:1  G5:1.5 E5:0.5 C5:2  A4:1 C5:1 F5:2  D#5:1 F#5:1 B4:2`;
    lead(S, 4, 8, A, [[brass, br, 0.26], [brass, lo, 0.12, -12]]);
    lead(S, 12, 8, `G5:1 E5:0.5 G5:0.5 B5:2  D5:1 B4:0.5 D5:0.5 G5:2  E5:1 C5:0.5 E5:0.5 A5:2  F#5:1 D#5:1 B4:2  G5:1 E5:0.5 G5:0.5 B5:2  C6:1.5 G5:0.5 E5:2  F#5:1 A5:1 D#5:2  E5:4`, [[fiddle, hi, 0.17], [brass, br, 0.17, -12]]);
    lead(S, 20, 8, `E5:4  C5:2 A4:2  B4:4  F#4:2 B4:2  G5:4  A5:2 F5:2  D#5:4  F#5:2 A5:2`, [[flute, hi, 0.15], [cello, br, 0.18, -12]]);
    lead(S, 28, 8, A, [[brass, br, 0.27], [fiddle, hi, 0.13, 12]]);
    lead(S, 36, 8, `G5:3 E5:1  F#5:3 A5:1  B5:2 G5:2  E5:4  G5:3 C6:1  A5:2 F#5:2  D#5:2 F#5:2  B4:3 R:1`, [[brass, br, 0.22, -12], [fiddle, hi, 0.16]]);
    master(S, 'bgm_boss_anthill', { reverb: 0.24, room: 1, rms: LOUD });
  };

  // 우두머리 늑대 「보름의 우두머리」: A minor, 156 BPM, 44 bars. Big drums without a pause and a bow that howls.
  T.boss_wolf = () => {
    const S = new Song(44, 156), b = S.beat, fd = S.bus(0.2, 1.4), hw = S.bus(-0.35, 1.2), hn = S.bus(-0.1, 1.4), lo = S.bus(0), big = S.bus(-0.1, 0.42), big2 = S.bus(0.25, 0.42), gt = S.bus(-0.4, 1.2), cy = S.bus(0.4), pad = S.bus(0), sh = S.bus(0.5);
    const howl = (t, d, m, vol) => { const n = 9; for (let k = 0; k < n; k++) fiddle(hw, t + d * k / n, d / n * 1.6, m + [-5, -2, 0, 0, 0, 0, -0.3, -1, -3][k], vol * [0.5, 0.8, 1, 1, 1, 0.9, 0.7, 0.5, 0.3][k]); };
    form(S, 'boss_wolf', `Am Am Am E  Am G F Em Am G F E  Am C G Em F G E Am  F F C G F F E E  Am G F Em Am G F E  Am F G Am Am F E Am`, [0, 4, 12, 20, 28, 36], (s, [r, t, f], bar, sec) => {
      const calm = sec === 3;
      (calm ? [0, 1.5, 3] : [0, 0.75, 1.5, 2, 2.75, 3.25, 3.5]).forEach((q, k) => drum(k % 2 ? big2 : big, s + q * b, k ? 0.55 : 0.95, k % 2 ? 72 : 56, 0.24, 0.55));
      for (let k = 0; k < 8; k++) { staccato(lo, s + k * b / 2, [r - 12, r - 12, f - 12, r - 12][k % 4], calm ? 0.1 : 0.21, 0.14); if (!calm) string(gt, s + k * b / 2, [r, f, r + 12, f][k % 4], 0.13, { life: 0.4, bright: 0.6, decay: 0.988 }); }
      if (!calm) [1, 3].forEach((q) => tambourine(sh, s + q * b, 0.13));
      if (sec >= 2) [r, f, r + 12].forEach((m) => strings(pad, s, b * 4, m, 0.07));
      if ([4, 12, 28, 36].includes(bar)) hitAll(cy, big, s); if (bar === 27) for (let k = 0; k < 16; k++) drum(big2, s + k * b / 4, 0.2 + k * 0.045, 74, 0.15, 0.4);
    });
    howl(S.at(1), b * 4, midi('A5'), 0.2); howl(S.at(2, 2), b * 4, midi('C6'), 0.14); howl(S.at(21), b * 5, midi('A5'), 0.16); howl(S.at(25), b * 5, midi('C6'), 0.16);
    const A = `A4:0.5 C5:0.5 E5:1.5 D5:0.5 C5:1  B4:1 D5:1 G5:1 D5:1  C5:0.5 A4:0.5 F5:2 E5:1  E5:1 B4:1 G4:2  A4:0.5 C5:0.5 E5:1 A5:2  G5:1 D5:1 B4:1 D5:1  F5:1 E5:0.5 C5:0.5 A4:2  G#4:1 B4:1 E5:2`;
    lead(S, 4, 8, A, [[fiddle, fd, 0.22], [horn, hn, 0.13, -12]]);
    lead(S, 12, 8, `C5:0.5 D5:0.5 E5:1 A5:2  G5:1 E5:0.5 G5:0.5 C6:2  B5:1 G5:1 D5:2  E5:1 G5:1 B5:2  A5:1 F5:0.5 A5:0.5 C6:2  B5:1 G5:0.5 B5:0.5 D6:2  B5:1 G#5:1 E5:2  A5:3 R:1`, [[fiddle, fd, 0.2], [brass, hn, 0.17, -12]]);
    lead(S, 20, 8, `A4:4  C5:2 F5:2  E5:4  D5:2 B4:2  A4:2 C5:2  F5:4  E5:2 G#5:2  B5:3 R:1`, [[cello, fd, 0.24, -12]]);
    lead(S, 28, 8, A, [[fiddle, fd, 0.22], [brass, hn, 0.22, -12]]);
    lead(S, 36, 8, `A5:3 E5:1  F5:2 A5:2  G5:1 B5:1 D6:2  C6:1 A5:1 E5:2  A5:3 C6:1  A5:2 F5:2  G#5:1 B5:1 E5:2  A4:3 R:1`, [[fiddle, fd, 0.2], [brass, hn, 0.18, -12]]);
    master(S, 'bgm_boss_wolf', { reverb: 0.26, room: 1.05, rms: LOUD });
  };

  // 버섯 군주 「큰 갓 아래」: D minor, a crooked waltz, 168 BPM in 3, 60 bars. Creaks where the third beat should be.
  T.boss_mushroom = () => {
    const S = new Song(60, 168, 3), b = S.beat, cl = S.bus(0.15, 1.3), ce = S.bus(-0.2, 1.3), ac = S.bus(0.35, 1.1), pz = S.bus(-0.45, 1.2), lo = S.bus(0, 0.8), big = S.bus(0, 0.42), wd = S.bus(0.55, 1.2), cy = S.bus(-0.35), ch = S.bus(0), gl = S.bus(0.45), or = S.bus(-0.1);
    form(S, 'boss_mushroom', `Dm Dm Eb Eb Dm Dm A A  Dm Eb Dm A Gm Dm A Dm  Dm Eb Dm A Gm Dm A Dm  Bb Gm F Dm Eb Gm A A Bb Gm F Dm Eb Eb A A  Dm Eb Dm A Gm Dm A Dm Gm Dm Eb Dm Gm Dm A A Dm Dm Dm Dm`, [0, 8, 16, 24, 40, 48], (s, [r, t, f], bar, sec) => {
      const calm = sec === 3 && bar < 32;
      upright(lo, s, r - 12 < 33 ? r : r - 12, 0.6, b); drum(big, s, calm ? 0.5 : 0.85, 58, 0.28, 0.5);
      [1, 2].forEach((q) => [r + 12, t + 12, f + 12].forEach((m) => staccato(pz, s + (q + (q === 2 && bar % 2 ? 0.18 : 0)) * b, m, calm ? 0.06 : 0.09, 0.1)));       // every other bar the last beat limps
      if (!calm) { drum(big, s + b * 2.18, 0.35, 76, 0.16, 0.3); if (bar % 4 === 3) [2, 2.33, 2.66].forEach((q) => drum(big, s + q * b, 0.45, 72, 0.15, 0.4)); }
      if (bar % 4 === 1) for (let k = 0; k < 6; k++) clack(wd, s + b * (1.5 + k * 0.17), 62 + k * 2, 0.07);       // creak
      [r, t, f].forEach((m) => pipes(or, s, b * 2.9, m, sec >= 3 ? 0.035 : 0.022)); if (sec >= 3) [t, f].forEach((m) => choir(ch, s, b * 3, m + 12, 0.045));
      if (bar % 8 === 6) air(cy, s, 2, 0.24, { attack: 0.3, cut: 2600, high: 0.3 }); if ([8, 16, 32, 40].includes(bar)) hitAll(cy, big, s, 0.28);
    });
    lead(S, 0, 8, `A5:1 F5:1 D5:1  A5:2 R:1  Bb5:1 G5:1 Eb5:1  Bb5:2 R:1  A5:1 F5:1 D5:1  F5:2 D5:1  C#5:1 E5:1 G5:1  A5:2 R:1`, [[celesta, gl, 0.13]]);
    const A = `A4:1.5 F4:0.5 G4:0.5 A4:0.5  Bb4:2 G4:1  A4:1 D5:1 F5:1  E5:1.5 C#5:0.5 A4:1  D5:1.5 Bb4:0.5 G4:1  F4:1 A4:1 D5:1  C#5:1 E5:1 A4:1  D5:3`;
    lead(S, 8, 8, A, [[clarinet, cl, 0.25], [cello, ce, 0.16, -12]]);
    lead(S, 16, 8, A, [[accordion, ac, 0.19, 12], [clarinet, cl, 0.17], [cello, ce, 0.17, -12]]);
    lead(S, 24, 16, `D5:2 F5:1  G5:2 D5:1  C5:2 A4:1  F5:3  Eb5:2 G5:1  Bb5:2 G5:1  A5:2 E5:1  C#5:3  F5:1.5 D5:0.5 Bb4:1  D5:1 G5:1 Bb5:1  A5:1.5 F5:0.5 C5:1  D5:3  G5:1.5 Eb5:0.5 Bb4:1  Eb5:1 G5:1 Bb5:1  A5:1 E5:1 C#5:1  E5:2 R:1`, [[fiddle, cl, 0.17], [cello, ce, 0.18, -12]]);
    lead(S, 40, 8, A, [[brass, cl, 0.2], [accordion, ac, 0.17, 12]]);
    lead(S, 48, 12, `Bb5:1.5 A5:0.5 G5:1  F5:1 A5:1 D5:1  G5:1.5 Eb5:0.5 Bb4:1  A4:1 D5:1 F5:1  G5:1 Bb5:1 D6:1  A5:2 F5:1  E5:1 C#5:1 A4:1  E5:2 C#5:1  D5:1.5 F5:0.5 A5:1  F5:1 D5:1 A4:1  D5:3  R:3`, [[fiddle, cl, 0.17], [brass, ce, 0.17, -12]]);
    master(S, 'bgm_boss_mushroom', { reverb: 0.34, room: 1.15, rms: LOUD });
  };

  // 오크 대장 「맨 앞줄」: D minor, 140 BPM, 40 bars. War drums, men who shout on the beat, no quarter.
  T.boss_plains = () => {
    const S = new Song(40, 140), b = S.beat, br = S.bus(0.15, 1.5), br2 = S.bus(-0.3, 1.4), men = S.bus(-0.1, 1.2), men2 = S.bus(0.25, 1.2), lo = S.bus(0), big = S.bus(-0.1, 0.4), big2 = S.bus(0.2, 0.4), sn = S.bus(0.3), cy = S.bus(-0.4), hf = S.bus(0.5), st = S.bus(0.4);
    form(S, 'boss_plains', `Dm Dm C C  Dm C G Dm F C Gm A  Dm C Bb A Dm C A Dm  Bb Bb F C Bb Gm A A  Dm C G Dm F C Gm A  Dm C Bb A`, [0, 4, 12, 20, 28, 36], (s, [r, t, f], bar, sec) => {
      const calm = sec === 3;
      [[0, 1], [1, 0.5], [1.5, 0.6], [2, 0.9], [3, 0.55], [3.5, 0.65], [3.75, 0.5]].forEach(([q, v], k) => { if (!calm || k % 3 === 0) drum(k % 2 ? big2 : big, s + q * b, v, k % 2 ? 70 : 54, 0.26, 0.6); });
      for (let q = 0; q < 4; q++) [[0, 0.2], [0.5, 0.11], [0.75, 0.13]].forEach(([o, v]) => { staccato(lo, s + (q + o) * b, r - 12, calm ? v * 0.5 : v * 1.2, 0.13); clack(hf, s + (q + o) * b, 58, v * 0.35); });
      // "Hoh!": low voices, short, on one and three.
      if (!calm) [0, 2].forEach((q) => { [r - 12, f - 12, r].forEach((m) => { choir(men, s + q * b, b * 0.55, m, 0.2); voice2(S, men2, s + q * b, b * 0.4, m, 0.07); }); });
      else [r - 12, f - 12, r, t].forEach((m) => choir(men, s, b * 4, m, 0.12));
      if (!calm) [1, 3].forEach((q) => snare(sn, s + q * b, 0.2)); if (sec === 2 || sec === 4) for (let k = 0; k < 8; k++) staccato(st, s + k * b / 2, [r + 12, f + 12, r + 24, f + 12][k % 4], 0.08, 0.1);
      if ([4, 12, 28, 36].includes(bar)) hitAll(cy, big, s); if (bar === 27) roll(S, sn, 27, 0, 16, 0.34);
    });
    lead(S, 0, 4, `D4:3 A4:1  D5:3 R:1  C4:3 G4:1  C5:3 R:1`, [[horn, br2, 0.22]]);
    const A = `D4:0.5 E4:0.5 A4:1.5 G4:0.5 F4:1  G4:1 E4:1 C5:2  B4:1.5 A4:0.5 G4:1 B4:1  A4:2 D5:2  C5:0.5 D5:0.5 F5:2 C5:1  E5:1 G4:1 C5:2  D5:1.5 Bb4:0.5 G4:1 D5:1  C#5:1 E5:1 A4:2`;
    lead(S, 4, 8, A, [[brass, br, 0.26], [brass, br2, 0.15, -12]]);
    lead(S, 12, 8, `F5:1 D5:0.5 F5:0.5 A5:2  G5:1 E5:0.5 G5:0.5 C6:2  Bb5:1 F5:1 D5:2  C#5:1 E5:1 A5:2  F5:1 D5:0.5 F5:0.5 A5:2  G5:1 E5:1 C5:2  E5:1 G5:0.5 E5:0.5 C#5:2  D5:3 R:1`, [[brass, br, 0.21], [fiddle, st, 0.13]]);
    lead(S, 20, 8, `D5:2 Bb4:2  F4:2 Bb4:2  A4:2 C5:2  G4:4  D5:2 F5:2  G5:2 D5:2  C#5:4  E5:2 A5:2`, [[horn, br2, 0.24], [cello, br, 0.16, -12]]);
    lead(S, 28, 8, A, [[brass, br, 0.27], [brass, br2, 0.18, -12], [fiddle, st, 0.11, 12]]);
    lead(S, 36, 4, `D5:2 A4:2  G4:2 C5:2  Bb4:2 D5:2  C#5:2 A4:1 R:1`, [[brass, br, 0.24], [brass, br2, 0.16, -12]]);
    master(S, 'bgm_boss_plains', { reverb: 0.24, room: 1.05, rms: LOUD });
  };
  const voice2 = (S, bus, t, d, m, vol) => K.voice(bus, t, d, K.hz(m), { waves: [['saw', 0.004], ['saw', -0.004]], vol: vol * 2, attack: 0.015, decay: 0.1, sustain: 0.6, release: 0.1, cut: 700, sweep: 500 });

  // 놀 대장 「부두의 난투」: B minor, 6/8 (a beat is an eighth), 52 bars. The shanty, too fast, with boots on planks.
  T.boss_harbor = () => {
    const S = new Song(52, 312, 6), b = S.beat, ac = S.bus(0.15, 1.3), fd = S.bus(-0.3, 1.3), br = S.bus(0.35, 1.3), lo = S.bus(0), big = S.bus(0, 0.42), wd = S.bus(0.5, 1.2), wd2 = S.bus(-0.5, 1.2), gt = S.bus(-0.4, 1.2), cy = S.bus(-0.2), ta = S.bus(0.4);
    form(S, 'boss_harbor', `Bm Bm F# F#  Bm A G F# Bm A F# Bm  Bm A G F# Bm A F# Bm  D A G D Em Bm F# F#  G D A Bm G Em F# F#  Bm A G F# Bm A F# Bm  D A G F# Bm A F# Bm`, [0, 4, 12, 20, 28, 36, 44], (s, [r, t, f], bar, sec) => {
      const calm = sec === 4;
      upright(lo, s, r - 12, 0.6, b * 1.5); upright(lo, s + b * 3, f - 12, 0.5, b * 1.5); if (!calm) [0, 3].forEach((q) => staccato(lo, s + q * b, r - 12, 0.2, 0.14));
      drum(big, s, 0.9, 60, 0.24, 0.6); drum(big, s + b * 3, calm ? 0.4 : 0.7, 66, 0.2, 0.5); if (!calm) drum(big, s + b * 5, 0.4, 76, 0.14, 0.4);
      if (!calm) { [0, 3].forEach((q) => { clack(wd, s + q * b, 50, 0.16); clack(wd2, s + q * b + 0.018, 53, 0.13); }); [2, 5].forEach((q) => tambourine(ta, s + q * b, 0.1)); }      // stomp
      [1, 2, 4, 5].forEach((q) => [r + 12, t + 12, f + 12].forEach((m) => string(gt, s + q * b, m, 0.09, { life: 0.25, bright: 0.6, decay: 0.98 })));
      if (sec >= 3) [r, t, f].forEach((m) => accordion(ac, s, b * 5.8, m, 0.03));
      if ([4, 12, 20, 36, 44].includes(bar)) hitAll(cy, big, s, 0.3);
    });
    lead(S, 0, 4, `F#5:3 F#5:3  D5:3 B4:3  A#4:2 C#5:1 F#5:3  E5:2 C#5:1 A#4:3`, [[accordion, ac, 0.2]]);
    const A = `B4:1 C#5:1 D5:1 F#5:2 D5:1  C#5:1 A4:1 C#5:1 E5:3  D5:1 B4:1 D5:1 G5:2 D5:1  C#5:2 A#4:1 F#4:3  B4:1 C#5:1 D5:1 F#5:2 B5:1  A5:2 E5:1 C#5:3  F#5:2 E5:1 C#5:2 A#4:1  B4:3 B4:2 R:1`;
    lead(S, 4, 8, A, [[accordion, ac, 0.21]]);
    lead(S, 12, 8, A, [[accordion, ac, 0.18], [fiddle, fd, 0.17], [brass, br, 0.13, -12]]);
    lead(S, 20, 8, `F#5:2 D5:1 A5:3  E5:2 C#5:1 A5:3  B5:2 G5:1 D5:3  F#5:3 A5:3  G5:2 E5:1 B4:3  D5:2 F#5:1 B5:3  A#5:2 F#5:1 C#5:3  F#5:3 R:3`, [[fiddle, fd, 0.2], [brass, br, 0.17, -12]]);
    lead(S, 28, 8, `B4:3 D5:3  F#5:6  E5:3 C#5:3  D5:6  G5:3 B5:3  G5:3 E5:3  F#5:6  A#5:3 F#5:3`, [[flute, fd, 0.16], [cello, br, 0.18, -12]]);
    lead(S, 36, 8, A, [[brass, br, 0.2], [accordion, ac, 0.18]]);
    lead(S, 44, 8, `F#5:2 A5:1 D6:3  C#6:2 A5:1 E5:3  D5:2 G5:1 B5:3  A#5:3 F#5:3  B5:2 F#5:1 D5:3  E5:2 A5:1 C#5:3  A#4:2 C#5:1 F#5:3  B4:3 R:3`, [[fiddle, fd, 0.19], [accordion, ac, 0.17], [brass, br, 0.14, -12]]);
    master(S, 'bgm_boss_harbor', { reverb: 0.2, room: 0.9, rms: LOUD });
  };

  // 시계탑 관리자 「열세 번째 종」: G minor in five, 176 BPM, 40 bars. The clock counts 3 + 2; a bell strikes once too often.
  T.boss_clocktower = () => {
    const S = new Song(40, 176, 5), b = S.beat, hc = S.bus(-0.3, 1.3), br = S.bus(0.2, 1.4), or = S.bus(0), lo = S.bus(0), big = S.bus(0, 0.42), sn = S.bus(0.25), tk = S.bus(0.55, 1.1), tk2 = S.bus(-0.55, 1.1), bl = S.bus(0.1, 1.2), cy = S.bus(-0.3), st = S.bus(0.4), ch = S.bus(-0.1);
    form(S, 'boss_clocktower', `Gm Gm Ab D  Gm Cm F Bb Eb Cm D Gm  Gm Cm F Bb Eb Cm D Gm  Eb Cm Gm D Eb Ab D D  Gm Cm F Bb Eb Cm D Gm  Gm Ab Gm D`, [0, 4, 12, 20, 28, 36], (s, [r, t, f], bar, sec) => {
      const calm = sec === 3;
      [0, 3].forEach((q) => { drum(big, s + q * b, calm ? 0.45 : q ? 0.7 : 0.95, q ? 64 : 54, 0.28, 0.6); staccato(lo, s + q * b, r - 12, 0.24, 0.2); });
      [1, 2, 4].forEach((q) => staccato(lo, s + q * b, f - 12, calm ? 0.07 : 0.14, 0.12)); if (!calm) [1.5, 4].forEach((q) => snare(sn, s + q * b, 0.17));
      for (let q = 0; q < 5; q++) clack(q % 2 ? tk2 : tk, s + q * b, q === 0 || q === 3 ? 91 : 84, 0.12);
      if (sec) for (let k = 0; k < 10; k++) harpsichord(hc, s + k * b / 2, 0.3, [r + 12, t + 12, f + 12, r + 24, f + 12][k % 5], calm ? 0.1 : 0.12);
      [r, t, f].forEach((m) => pipes(or, s, b * 4.8, m, sec >= 2 ? 0.04 : 0.025)); if (calm || sec === 4) [r + 12, f + 12].forEach((m) => choir(ch, s, b * 5, m, 0.06));
      if ([4, 12, 28, 36].includes(bar)) hitAll(cy, big, s); if (bar === 27) roll(S, sn, 27, 1, 16, 0.3);
    });
    for (let k = 0; k < 13; k++) toll(bl, S.at(20 + Math.floor(k / 2), k % 2 ? 3 : 0), midi(k === 12 ? 'Ab4' : 'G4'), k === 12 ? 0.3 : 0.17);        // thirteen
    toll(bl, 0, midi('G4'), 0.3); toll(bl, S.at(2), midi('Ab4'), 0.25);
    lead(S, 0, 4, `G5:3 D5:2  Bb5:3 G5:2  Ab5:3 Eb5:2  F#5:3 D5:2`, [[celesta, bl, 0.14], [pipesLead(K), or, 0.07]]);
    const A = `D5:1 G5:1 F#5:1 G5:1 Bb5:1  Eb5:1 G5:1 C5:1 Eb5:2  A4:1 C5:1 F5:1 Eb5:1 C5:1  Bb4:2 D5:1 F5:2  G5:1 Bb5:1 Eb5:1 D5:1 Eb5:1  C5:1 Eb5:1 G5:1 Eb5:2  D5:1 C5:1 A4:1 F#4:1 D5:1  G4:3 R:2`;
    lead(S, 4, 8, A, [[brass, br, 0.22], [harpsichord, hc, 0.13]]);
    lead(S, 12, 8, `Bb5:2 G5:1 D5:2  C6:2 G5:1 Eb5:2  A5:2 F5:1 C5:2  D5:1 F5:1 Bb5:1 F5:2  G5:2 Bb5:1 Eb6:2  C6:2 G5:1 Eb5:2  F#5:1 A5:1 D6:1 A5:2  G5:3 R:2`, [[fiddle, st, 0.18], [brass, br, 0.19, -12]]);
    lead(S, 20, 8, `Bb4:3 Eb5:2  G5:3 Eb5:2  D5:5  A4:3 F#5:2  G5:3 Bb5:2  Ab5:3 Eb5:2  F#5:5  A5:3 R:2`, [[flute, st, 0.15], [cello, br, 0.17, -12]]);
    lead(S, 28, 8, A, [[brass, br, 0.25], [fiddle, st, 0.14, 12]]);
    lead(S, 36, 4, `G5:3 D5:2  Ab5:3 Eb5:2  G5:3 Bb4:2  F#4:3 R:2`, [[brass, br, 0.22]]);
    master(S, 'bgm_boss_clocktower', { reverb: 0.3, room: 1.15, rms: LOUD });
  };
  const pipesLead = (k) => (bus, t, d, m, vol) => k.pipes(bus, t, d, m, vol);

  // 용왕 「용왕의 그림자」: B minor, 126 BPM, 38 bars. The widest one: choir, great drums, brass in three layers.
  T.boss_mountain = () => {
    const S = new Song(38, 126), b = S.beat, br = S.bus(0.2, 1.5), br2 = S.bus(-0.3, 1.5), ch = S.bus(-0.15, 1.2), ch2 = S.bus(0.25, 1.2), lo = S.bus(0), big = S.bus(-0.1, 0.42), big2 = S.bus(0.2, 0.42), st = S.bus(0.45, 1.1), st2 = S.bus(-0.45, 1.1), cy = S.bus(0.4), cy2 = S.bus(-0.4), or = S.bus(0), sn = S.bus(0.1);
    form(S, 'boss_mountain', `Bm Bm C C  Bm G D A Bm G F# Bm  Em C G Bm Em G F# F#  G A Bm Bm G A F# F#  Bm G D A Bm G F# Bm  Bm C`, [0, 4, 12, 20, 28, 36], (s, [r, t, f], bar, sec) => {
      const calm = sec === 3 && bar < 24;
      [[0, 1], [1.5, 0.6], [2, 0.85], [3, 0.6], [3.5, 0.7]].forEach(([q, v], k) => { if (!calm || k === 0 || k === 2) drum(k % 2 ? big2 : big, s + q * b, v, k % 2 ? 62 : 48, 0.36, 0.6); });
      for (let k = 0; k < 8; k++) staccato(lo, s + k * b / 2, [r - 12, r - 12, f - 12, r - 12][k % 4], calm ? 0.09 : 0.21, 0.17);
      if (!calm) for (let k = 0; k < 16; k++) staccato(k % 2 ? st2 : st, s + k * b / 4, [r + 12, f + 12, r + 24, f + 12][k % 4], k % 4 ? 0.05 : 0.09, 0.08);
      [r, t, f, r + 12].forEach((m, k) => choir(k % 2 ? ch2 : ch, s, b * 4, m + (sec === 3 ? 12 : 0), sec >= 3 ? 0.09 : 0.065)); [r - 12, r, f].forEach((m) => pipes(or, s, b * 3.9, m, 0.035));
      if (!calm) [1, 3].forEach((q) => snare(sn, s + q * b, 0.15)); if ([4, 12, 20, 28].includes(bar)) { hitAll(cy, big, s, 0.4); cymbal(cy2, s + b * 2, 0.2); }
      if (bar === 27) { roll(S, sn, 27, 0, 16, 0.34); swell(cy2, s, 0.45, b * 4); }
    });
    lead(S, 0, 4, `B3:2 F#4:2  B4:4  C4:2 G4:2  C5:3 R:1`, [[brass, br2, 0.28], [horn, br, 0.14, 12]]);
    const A = `F#4:1 B4:0.5 C#5:0.5 D5:2  B4:1 A4:0.5 B4:0.5 G4:2  F#4:1 A4:1 D5:1 E5:1  C#5:2 A4:2  F#5:1.5 E5:0.5 D5:1 B4:1  D5:1 B4:1 G5:2  F#5:1 E5:0.5 C#5:0.5 A#4:2  B4:3 R:1`;
    lead(S, 4, 8, A, [[brass, br, 0.27], [brass, br2, 0.19, -12]]);
    lead(S, 12, 8, `E5:1.5 F#5:0.5 G5:2  E5:1 G5:1 C6:2  B5:1.5 A5:0.5 G5:1 D5:1  F#5:4  G5:1.5 F#5:0.5 E5:1 B4:1  D5:1 G5:1 B5:2  A#5:2 F#5:1 C#5:1  F#5:3 R:1`, [[fiddle, st, 0.18], [brass, br, 0.19, -12], [choir, ch2, 0.09]]);
    lead(S, 20, 8, `B5:4  A5:2 C#6:2  D6:4  B5:2 F#5:2  G5:2 B5:2  A5:2 E5:2  F#5:2 A#5:2  C#6:3 R:1`, [[choir, ch, 0.17], [horn, br2, 0.2, -12], [flute, br, 0.1]]);
    lead(S, 28, 8, A, [[brass, br, 0.29], [brass, br2, 0.22, -12], [fiddle, st, 0.14, 12]]);
    lead(S, 36, 2, `B4:2 F#4:2  C5:2 G4:1 R:1`, [[brass, br, 0.26], [brass, br2, 0.2, -12]]);
    master(S, 'bgm_boss_mountain', { reverb: 0.36, room: 1.35, rms: LOUD });
  };

  // 심연의 존재 「어둠이 센 숫자」: F# minor, 116 BPM in seven, 20 long bars. A heart, half steps, and a count that never comes out even.
  T.boss_abyss = () => {
    const S = new Song(20, 122, 7), b = S.beat, ch = S.bus(-0.25, 1.2), ch2 = S.bus(0.3, 1.2), lo = S.bus(0), ht = S.bus(0, 0.45), st = S.bus(0.45, 1.1), st2 = S.bus(-0.45, 1.1), box = S.bus(0.35, 1.2), br = S.bus(-0.1, 1.5), cy = S.bus(0.2), w = S.bus(-0.5), or = S.bus(0), sn = S.bus(0.15);
    form(S, 'boss_abyss', `F#m G  F#m G F#m D G C#  Bm G F#m C#  F#m G F#m D G C#  F#m G`, [0, 2, 8, 12, 18], (s, [r, t, f], bar, sec) => {
      const calm = sec === 2;
      [0, 0.4, 3, 3.4].concat(calm ? [] : [5, 6]).forEach((q, k) => drum(ht, s + q * b, [1, 0.6, 0.9, 0.5, 0.7, 0.6][k], 50, 0.32, 0.4));
      if (!calm) for (let k = 0; k < 14; k++) staccato(k % 2 ? st2 : st, s + k * b / 2, [r + 12, r + 13, r + 12, f + 12, r + 12, r + 13, t + 12][k % 7], k % 7 ? 0.06 : 0.1, 0.1);       // the half step that itches
      [0, 3, 5].forEach((q) => { staccato(lo, s + q * b, r - 12, 0.26, 0.24); lowpad(lo, s + q * b, b * 2, r - 12, 0.05); });
      [r, f, r + 12].forEach((m) => choir(ch, s, b * 7, m, 0.085)); choir(ch2, s + b * 3, b * 4, t + 12, 0.07); if (bar % 2) choir(ch2, s + b * 5, b * 2, r + 13, 0.045);
      for (let q = 0; q <= bar % 7; q++) clack(box, s + q * b, 90, 0.08);        // it counts
      pipes(or, s, b * 6.8, r, 0.035); if (!calm) [2, 4, 6].forEach((q) => snare(sn, s + q * b, 0.12));
      if ([2, 8, 12, 18].includes(bar)) hitAll(cy, ht, s, 0.3); air(w, s, b * 6, 0.28, { attack: b * 4, cut: 600 });
    });
    lead(S, 0, 2, `C#6:3 A5:2 F#5:2  D6:3 B5:2 G5:2`, [[celesta, box, 0.15]]);
    const A = `F#4:1 A4:1 C#5:3 B4:1 A4:1  B4:3 G4:2 D5:2  C#5:1 A4:1 F#5:3 E5:1 C#5:1  D5:3 A4:2 F#4:2  G4:1 B4:1 D5:3 G5:2  F5:3 C#5:2 G#4:2`;
    lead(S, 2, 6, A, [[brass, br, 0.25], [cello, lo, 0.14, -12]]);
    lead(S, 8, 4, `D5:3 F#5:4  G5:3 D5:2 B4:2  C#5:3 A5:4  G#5:3 F5:4`, [[choir, ch2, 0.18], [flute, box, 0.12]]);
    lead(S, 12, 6, A, [[brass, br, 0.26], [brass, br, 0.16, -12], [fiddle, st, 0.14, 12]]);
    lead(S, 18, 2, `F#5:3 C#5:2 A4:2  G4:3 B4:2 R:2`, [[brass, br, 0.22], [celesta, box, 0.1, 12]]);
    master(S, 'bgm_boss_abyss', { reverb: 0.42, room: 1.4, rms: LOUD });
  };

  // 새벽 문 수호자. One tune for both songs: first the door is stone, then the light is coming.
  const DOOR = `C#5:1.5 D#5:0.5 E5:2  A4:1 C#5:1 E5:2  F#5:1.5 E5:0.5 C#5:2  D#5:2 C5:1 G#4:1  C#5:1.5 E5:0.5 G#5:2  F#5:1 E5:1 A4:2  B4:1 D#5:1 F#5:1 D#5:1  C#5:3 R:1`;
  const DOORCH = `C#m A F#m G# C#m A B C#m`;
  // 1·2단계 「떠나지 못하게」: C# minor, 84 BPM, 24 bars. Low men's choir like stone, great slow drums.
  T.boss_dawn = () => {
    const S = new Song(24, 84), b = S.beat, ch = S.bus(-0.2, 1.3), ch2 = S.bus(0.25, 1.3), lo = S.bus(0), big = S.bus(0, 0.45), br = S.bus(0.15, 1.5), br2 = S.bus(-0.3, 1.4), bl = S.bus(0.35, 1.1), st = S.bus(-0.45, 1.1), cy = S.bus(0.4), or = S.bus(0), gr = S.bus(-0.55);
    form(S, 'boss_dawn', `C#m D  ${DOORCH}  A E B C#m A F#m G# G#  C#m A F#m G# C#m A`, [0, 2, 10, 18], (s, [r, t, f], bar, sec) => {
      drum(big, s, 1, 46, 0.55, 0.6); drum(big, s + b * 2, 0.75, 50, 0.45, 0.5); if (sec) { drum(big, s + b * 3, 0.5, 58, 0.3, 0.5); drum(big, s + b * 3.5, 0.6, 58, 0.3, 0.5); }
      [r - 12, f - 12, r].forEach((m) => choir(ch, s, b * 4, m, 0.15)); [t, f].forEach((m) => choir(ch2, s, b * 4, m, 0.08)); [r - 12, r].forEach((m) => pipes(or, s, b * 3.9, m, 0.05));
      for (let k = 0; k < 8; k++) staccato(lo, s + k * b / 2, r - 12, k % 4 ? 0.12 : 0.24, 0.2); if (sec >= 2) for (let k = 0; k < 16; k++) staccato(st, s + k * b / 4, [r + 12, f + 12, t + 24, f + 12][k % 4], 0.055, 0.1);
      if (bar % 2 === 0) air(gr, s, b * 3, 0.4, { attack: b * 2.2, cut: 260 });        // stone on stone
      if ([2, 10, 18].includes(bar)) { hitAll(cy, big, s, 0.36); toll(bl, s, midi('C#4'), 0.24); }
    });
    lead(S, 0, 2, `C#4:3 G#4:1  A4:2 F#4:1 R:1`, [[brass, br2, 0.24]]);
    lead(S, 2, 8, DOOR, [[brass, br, 0.24, -12], [choir, ch2, 0.13]]);
    lead(S, 10, 8, `E5:1.5 C#5:0.5 A4:2  B4:1 E5:1 G#5:2  F#5:1.5 D#5:0.5 B4:2  E5:3 C#5:1  A5:1.5 G#5:0.5 E5:2  C#5:1 F#5:1 A5:2  G#5:2 D#5:2  C5:3 R:1`, [[fiddle, br, 0.16], [brass, br2, 0.18, -12]]);
    lead(S, 18, 6, `C#5:1.5 D#5:0.5 E5:2  A4:1 C#5:1 E5:2  F#5:1.5 E5:0.5 C#5:2  D#5:2 C5:1 G#4:1  C#5:1.5 E5:0.5 G#5:2  E5:1 C#5:1 A4:1 R:1`, [[brass, br, 0.25], [brass, br2, 0.19, -12]]);
    master(S, 'bgm_boss_dawn', { reverb: 0.4, room: 1.4, rms: LOUD });
  };
  // 3단계 「새벽 재촉」: the same tune at 172 BPM, 48 bars. Bells, choir and drums all at once; it lifts a step for the last round.
  T.boss_dawn_rush = () => {
    const S = new Song(48, 172), b = S.beat, br = S.bus(0.2, 1.5), br2 = S.bus(-0.3, 1.5), ch = S.bus(-0.15, 1.2), ch2 = S.bus(0.2, 1.2), lo = S.bus(0), big = S.bus(-0.1, 0.4), big2 = S.bus(0.2, 0.4), sn = S.bus(0.15), bl = S.bus(0.45, 1.2), bl2 = S.bus(-0.45, 1.2), st = S.bus(0.4, 1.1), st2 = S.bus(-0.4, 1.1), cy = S.bus(-0.3), or = S.bus(0);
    const up = `D#m B G#m A# D#m B C# D#m`;
    form(S, 'boss_dawn_rush', `C#m C#m G# G#  ${DOORCH}  A B C#m E F#m A G# G#  ${DOORCH}  A E B C#m A F#m A# A#  ${up}  D#m B G# G#`, [0, 4, 12, 20, 28, 36, 44], (s, [r, t, f], bar, sec) => {
      const light = sec === 4 && bar < 32;
      [[0, 1], [0.75, 0.5], [1.5, 0.65], [2, 0.8], [2.75, 0.5], [3.5, 0.7]].forEach(([q, v], k) => { if (!light || k === 0) drum(k % 2 ? big2 : big, s + q * b, v, k % 2 ? 70 : 54, 0.24, 0.6); });
      if (!light) [1, 3].forEach((q) => snare(sn, s + q * b, 0.24)); if (sec >= 2 && !light) [1.75, 2.5, 3.75].forEach((q) => snare(sn, s + q * b, 0.08));
      for (let k = 0; k < 8; k++) { staccato(lo, s + k * b / 2, [r - 12, r - 12, f - 12, r - 12][k % 4], light ? 0.09 : 0.23, 0.13); staccato(k % 2 ? st2 : st, s + k * b / 2, [r + 12, f + 12, t + 24, f + 12][k % 4], 0.09, 0.1); }
      [r, t, f].forEach((m, k) => choir(k % 2 ? ch2 : ch, s, b * 4, m + 12, sec >= 4 ? 0.08 : 0.05)); [r - 12, r, f].forEach((m) => pipes(or, s, b * 3.8, m, 0.035));
      if (sec !== 1) [0, 1, 2, 3].forEach((q) => bell(q % 2 ? bl2 : bl, s + q * b, [r, f, t + 12, f][q] + 24, sec === 5 ? 0.1 : 0.07, { life: 1.2 }));        // every bell in the tower
      if ([0, 4, 12, 20, 28, 36, 44].includes(bar)) { hitAll(cy, big, s, 0.36); toll(bl, s, r, 0.16); } if ([19, 35].includes(bar)) { roll(S, sn, bar, 0, 16, 0.36); swell(cy, s, 0.42, b * 4); }
    });
    lead(S, 0, 4, `G#5:2 C#6:2  E6:3 C#6:1  D#6:2 C6:2  G#5:3 R:1`, [[celesta, bl, 0.16], [choir, ch, 0.12]]);
    lead(S, 4, 8, DOOR, [[brass, br, 0.28], [brass, br2, 0.18, -12]]);
    lead(S, 12, 8, `E5:1 C#5:0.5 E5:0.5 A5:2  F#5:1 D#5:0.5 F#5:0.5 B5:2  G#5:1 E5:1 C#6:2  B5:2 G#5:2  A5:1 F#5:0.5 A5:0.5 C#6:2  E5:1 A5:1 C#6:2  C6:1 G#5:1 D#5:2  G#5:3 R:1`, [[fiddle, st, 0.19], [brass, br, 0.2, -12]]);
    lead(S, 20, 8, DOOR, [[brass, br, 0.28], [fiddle, st, 0.15, 12], [brass, br2, 0.19, -12]]);
    lead(S, 28, 8, `C#6:4  B5:2 G#5:2  F#5:4  E5:2 G#5:2  A5:4  C#6:2 A5:2  A#5:4  D6:2 F5:2`, [[choir, ch2, 0.18], [flute, st, 0.13], [horn, br2, 0.18, -12]]);
    lead(S, 36, 8, DOOR.replace(/[A-G]#?\d/g, (n) => { const m = midi(n) + 2; return ['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'][m % 12] + (Math.floor(m / 12) - 1); }), [[brass, br, 0.3], [fiddle, st, 0.18, 12], [brass, br2, 0.21, -12], [choir, ch2, 0.13]]);
    lead(S, 44, 4, `A#4:1 D#5:1 F#5:2  D#5:1 F#5:1 B5:2  G#5:2 D#5:2  C5:2 G#4:1 R:1`, [[brass, br, 0.27], [brass, br2, 0.18, -12]]);
    master(S, 'bgm_boss_dawn_rush', { reverb: 0.3, room: 1.25, rms: 0.11 });
  };
  return T;
};
