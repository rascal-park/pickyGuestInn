// Songs of the rooms (docs/art/04_SOUND_PLAN.md §2). Loaded by make_score.js. Every melody is written by hand; the room's boss varies it.
'use strict';
module.exports = (K) => {
  const { midi, Song, bell, flute, fiddle, strings, choir, brass, bass, cello, clarinet, accordion, lowpad, celesta, drum, shaker, snare, tambourine,
    string, upright, clack, toll, air, cymbal, swell, staccato, pipes, master, form, lead, pick, harpNote, harpsichord, xylo, keys, horn, stac } = K;
  const T = {};

  // 첫 번째 방 「물웅덩이 산책」: C major, 120 BPM, 36 bars. Xylophone, plucked strings, drops of water.
  T.slime = () => {
    const S = new Song(36, 120), b = S.beat, xy = S.bus(0.2, 1.5), pz = S.bus(-0.35, 1.2), bs = S.bus(0, 0.6), fl = S.bus(0.35), pad = S.bus(-0.1), pc = S.bus(0.45, 1.2), box = S.bus(-0.5);
    form(S, 'slime', `C Am F G  C Am F G C F G C  C Am F G C F G C  F C Dm Am F C D G  C Am F G C F G C`, [0, 4, 12, 20, 28], (s, [r, t, f], bar, sec) => {
      upright(bs, s, r - 12, 0.5, b); upright(bs, s + b * 2, f - 12, 0.42, b); if (bar % 4 === 3) upright(bs, s + b * 3, t - 12, 0.34, b * 0.7);
      [1, 3].forEach((q) => [r + 12, t + 12, f + 12].forEach((m, k) => pick(pz, s + q * b + k * 0.012, 0.4, m, 0.17)));
      if (sec === 3) [r + 12, t + 12, f + 12, r + 24, f + 12, t + 12, r + 12, t + 12].forEach((m, k) => pick(pz, s + k * b / 2, 0.4, m, 0.12));
      if (sec >= 2) [r, t, f].forEach((m) => strings(pad, s, b * 4, m + 12, 0.025));
      if (sec) { drum(pc, s, 0.28, 75, 0.14, 0.2); [1, 3].forEach((q) => shaker(pc, s + q * b, 0.09)); if (bar % 2) shaker(pc, s + b * 3.5, 0.06); }
      if (bar % 2) bell(box, s + b * 2.5, r + 36, 0.05, { life: 0.35 }), bell(box, s + b * 2.75, f + 36, 0.06, { life: 0.35 });      // drip, drop
    });
    const A = `G4:0.5 C5:0.5 E5:1 G5:0.5 E5:0.5 C5:1  A4:0.5 C5:0.5 E5:1 D5:0.5 C5:0.5 A4:1  F4:0.5 A4:0.5 C5:1 A5:1 F5:1  D5:0.5 G5:0.5 B4:1 G4:1 R:1
      G4:0.5 C5:0.5 E5:1 G5:0.5 E5:0.5 C6:1  A5:1 F5:0.5 A5:0.5 C5:1 F5:1  D5:0.5 E5:0.5 F5:0.5 D5:0.5 B4:1 G4:1  C5:1 E5:0.5 G5:0.5 C5:1 R:1`;
    lead(S, 0, 4, `R:2 G5:0.5 E5:0.5 C5:1  R:2 E5:0.5 C5:0.5 A4:1  R:2 C5:0.5 A4:0.5 F4:1  G4:0.5 A4:0.5 B4:0.5 D5:0.5 G5:1 R:1`, [[xylo, xy, 0.2, 12]]);
    lead(S, 4, 8, A, [[xylo, xy, 0.26, 12], [pick, pz, 0.16]]);
    lead(S, 12, 8, A, [[xylo, xy, 0.2, 12], [clarinet, fl, 0.13]]);
    lead(S, 20, 8, `A5:1.5 G5:0.5 F5:1 C5:1  G5:1.5 F5:0.5 E5:1 C5:1  F5:1 E5:0.5 D5:0.5 A4:1 D5:1  C5:2 E5:1 A4:1  A5:1 C6:0.5 A5:0.5 F5:2  E5:1 G5:1 C5:2  F#5:1 A5:0.5 F#5:0.5 D5:2  G5:0.5 F5:0.5 D5:0.5 B4:0.5 G4:1 R:1`, [[flute, fl, 0.17], [celesta, box, 0.06, 12]]);
    lead(S, 28, 8, A, [[xylo, xy, 0.24, 12], [flute, fl, 0.12]]);
    lead(S, 28, 8, `E4:2 G4:2  C5:2 A4:2  A4:2 C5:2  B4:2 D5:2  E5:2 G4:2  A4:2 C5:2  B4:2 F4:2  E4:3 R:1`, [[cello, pad, 0.11]]);
    master(S, 'bgm_room_slime', { reverb: 0.2, room: 0.8 });
  };

  // 개미굴 「만 개의 발소리」: E minor, 138 BPM, 40 bars. Short strings that never stop walking, wood, a low answer.
  T.anthill = () => {
    const S = new Song(40, 138), b = S.beat, st = S.bus(-0.35, 1.2), st2 = S.bus(0.4, 1.2), lo = S.bus(0, 0.9), wd = S.bus(0.55, 1.2), wd2 = S.bus(-0.55, 1.2), ld = S.bus(0.1, 1.3), pad = S.bus(0), big = S.bus(0, 0.4);
    form(S, 'anthill', `Em Em C B  Em Em Am B Em C Am B  Em G Am B Em C B Em  C D Em Em C D B B  Em Em Am B Em C Am B  Em C B Em`, [0, 4, 12, 20, 28, 36], (s, [r, t, f], bar, sec) => {
      for (let k = 0; k < 8; k++) staccato(k % 2 ? st2 : st, s + k * b / 2, [r + 12, f, t + 12, f, r + 12, f, t + 12, r + 24][k], (k % 4 ? 0.09 : 0.13) * (sec ? 1 : 2.2));
      if (sec >= 2) for (let k = 0; k < 16; k++) if (k % 4) clack(k % 2 ? wd : wd2, s + k * b / 4, 88 + [0, 3, 7, 5][k % 4], 0.035 + (k % 4 === 2 ? 0.03 : 0));
      [0, 1.5, 3].forEach((q) => { staccato(lo, s + q * b, r - 12, 0.2, 0.16); staccato(lo, s + q * b, r, 0.1, 0.14); });
      if (sec) { drum(big, s, 0.6, 62, 0.22, 0.4); drum(big, s + b * 2.5, 0.4, 70, 0.18, 0.3); [1, 3].forEach((q) => clack(wd, s + q * b, 76, 0.12)); }
      if (sec === 3) [r, t, f].forEach((m) => strings(pad, s, b * 4, m, 0.07));
    });
    const A = `E4:0.5 F#4:0.5 G4:1 B4:1 G4:1  E4:0.5 G4:0.5 B4:1 E5:2  C5:0.5 B4:0.5 A4:1 E4:1 A4:1  B4:1 D#5:0.5 B4:0.5 F#4:2
      E4:0.5 F#4:0.5 G4:1 B4:1 E5:1  G5:1 E5:0.5 C5:0.5 G4:2  A4:0.5 B4:0.5 C5:1 E5:1 A4:1  B4:2 D#5:1 F#5:1`;
    lead(S, 4, 8, A, [[clarinet, ld, 0.2], [stac, st2, 0.1, 12]]);
    lead(S, 12, 8, `G5:1 E5:0.5 G5:0.5 B5:1 E5:1  D5:1 B4:0.5 D5:0.5 G5:2  E5:1 C5:0.5 E5:0.5 A5:1 E5:1  F#5:1 D#5:0.5 B4:0.5 F#5:2  G5:1 B5:0.5 G5:0.5 E5:2  C5:0.5 E5:0.5 G5:1 E5:1 C5:1  D#5:1 F#5:0.5 A5:0.5 F#5:1 B4:1  E5:3 R:1`, [[fiddle, ld, 0.13], [stac, st, 0.09]]);
    lead(S, 20, 8, `E5:3 D5:1  F#5:3 A5:1  G5:2 B5:2  G5:1 F#5:1 E5:2  E5:3 G5:1  F#5:2 A5:2  B5:2 F#5:2  D#5:2 B4:2`, [[fiddle, ld, 0.14], [cello, pad, 0.18, -12]]);
    lead(S, 28, 8, A, [[brass, ld, 0.15], [stac, st2, 0.13, 12], [xylo, wd, 0.08, 12]]);
    master(S, 'bgm_room_anthill', { reverb: 0.2, room: 0.85 });
  };

  // 늑대의 방 「푸른 숨소리」: A minor, 126 BPM, 36 bars. Frame drums, open fifths, a rough fiddle that is being chased.
  T.wolf = () => {
    const S = new Song(36, 126), b = S.beat, fd = S.bus(0.15, 1.3), lo = S.bus(0, 0.8), dr = S.bus(-0.15, 0.5), dr2 = S.bus(0.35, 0.9), gt = S.bus(-0.4, 1.2), pad = S.bus(0.1), w = S.bus(-0.6), ho = S.bus(0.5, 1.2);
    form(S, 'wolf', `Am Am F G  Am G F Em Am G F Am  Am C G Em F G Am Am  F G Am Em F G E E  Am G F Em Am G E Am`, [0, 4, 12, 20, 28], (s, [r, t, f], bar, sec) => {
      const open = sec === 3;
      [0, 1.5, 2, 3, 3.5].forEach((q, k) => drum(dr, s + q * b, [0.8, 0.4, 0.6, 0.45, 0.4][k] * (sec ? 1 : 0.7), 68 + (k % 2) * 16, 0.2, 0.4));
      if (sec >= 1) for (let k = 0; k < 8; k++) shaker(dr2, s + k * b / 2, k % 2 ? 0.05 : 0.08);
      if (sec >= 2 && !open) [1, 3].forEach((q) => tambourine(dr2, s + q * b, 0.1));
      for (let k = 0; k < 8; k++) string(gt, s + k * b / 2, [r, f, r + 12, f, r + 12, f, r, f][k], open ? 0.09 : 0.14, { life: 0.5, bright: 0.5, decay: 0.99 });
      cello(lo, s, b * 2, r - 12, 0.2); cello(lo, s + b * 2, b * 2, r - 12, 0.16);
      if (sec >= 2) [r, f, r + 12].forEach((m) => strings(pad, s, b * 4, m, open ? 0.08 : 0.045));
    });
    const A = `A4:1 E5:1.5 D5:0.5 C5:1  B4:1.5 C5:0.5 D5:1 B4:1  C5:1 A4:0.5 C5:0.5 F5:2  E5:1.5 D5:0.5 B4:2  A4:1 E5:1.5 G5:0.5 A5:1  G5:1 D5:1 B4:1 D5:1`;
    lead(S, 0, 4, `R:4  R:2 E5:2  R:4  D5:1 B4:1 G4:2`, [[horn, ho, 0.12]]);
    lead(S, 4, 8, A + `  C5:1 D5:0.5 C5:0.5 A4:2  A4:3 R:1`, [[fiddle, fd, 0.2]]);
    lead(S, 12, 8, `C5:0.5 D5:0.5 E5:1 A5:2  G5:1.5 E5:0.5 C5:2  D5:0.5 E5:0.5 G5:1 B5:1 G5:1  E5:3 B4:1  C5:0.5 D5:0.5 F5:1 A5:2  B5:1 A5:0.5 G5:0.5 D5:2  E5:1 C5:0.5 D5:0.5 E5:1 A5:1  A5:3 R:1`, [[fiddle, fd, 0.19], [horn, ho, 0.09, -12]]);
    lead(S, 20, 8, `A5:3 C6:1  B5:2 G5:2  A5:3 E5:1  G5:2 E5:2  F5:2 A5:2  G5:2 D5:2  E5:2 G#5:2  B5:3 R:1`, [[flute, ho, 0.15], [cello, pad, 0.14, -12]]);
    lead(S, 28, 8, A + `  G#4:1 B4:0.5 D5:0.5 E5:2  A5:3 R:1`, [[fiddle, fd, 0.2], [horn, ho, 0.1, -12]]);
    [[0, 8], [28, 9], [50, 10]].forEach(([t, d]) => air(w, t, d, 0.3, { attack: d * 0.5, cut: 520 }));
    master(S, 'bgm_room_wolf', { reverb: 0.3, room: 1.1 });
  };

  // 버섯 숲 「보랏빛 포자」: F with a raised fourth, 84 BPM, 24 bars. Clarinet half asleep, harp, glass.
  T.mushroom = () => {
    const S = new Song(24, 84), b = S.beat, cl = S.bus(0.12, 1.2), hp = S.bus(-0.4, 1.2), hp2 = S.bus(0.45, 1.1), pad = S.bus(0), bs = S.bus(0, 0.7), gl = S.bus(0.55), pf = S.bus(-0.55);
    form(S, 'mushroom', `F G F G  F G Em Am F G C C  Dm Am Bb F Dm Am G C  F G Em F`, [0, 4, 12, 20], (s, [r, t, f], bar, sec) => {
      [r, f, r + 12, t + 12, f + 12, t + 12, r + 12, f].forEach((m, k) => string(bar % 2 ? hp2 : hp, s + k * b / 2, m, 0.19, { life: 2.6, bright: 0.45, decay: 0.998 }));
      bass(bs, s, b * 3.8, r - 12, 0.24);
      [r, t, f].forEach((m) => strings(pad, s, b * 4, m, sec === 2 ? 0.07 : 0.05)); if (sec >= 2) choir(pad, s, b * 4, f + 12, 0.03);
      [[1.75, 24], [2.25, 31], [3.25, 28]].forEach(([q, up], k) => { if ((bar + k) % 3 === 0) bell(gl, s + q * b, r + up, 0.07, { life: 1.8 }); });
      if (bar % 4 === 2) air(pf, s + b * 2, 2.2, 0.16, { attack: 0.35, cut: 2400, high: 0.3 });      // a cap lets go of its spores
      if (sec === 1 || sec === 2) shaker(pf, s + b * 1, 0.05), shaker(pf, s + b * 3, 0.05), drum(bs, s, 0.22, 66, 0.2, 0.1);
    });
    lead(S, 0, 4, `R:2 C6:1 A5:1  B5:3 R:1  R:2 A5:1 F5:1  G5:3 R:1`, [[celesta, gl, 0.11]]);
    lead(S, 4, 8, `C5:1.5 A4:0.5 B4:0.5 C5:0.5 A4:1  B4:2 D5:1 G4:1  E5:1.5 D5:0.5 B4:1 G4:1  A4:3 C5:1  F5:1.5 E5:0.5 C5:1 A4:1  D5:1 B4:1 G4:2  E4:1 G4:0.5 C5:0.5 E5:2  C5:3 R:1`, [[clarinet, cl, 0.22]]);
    lead(S, 12, 8, `F5:2 D5:1 A4:1  E5:1.5 D5:0.5 C5:2  D5:1 F5:1 Bb4:2  C5:2 A4:2  A5:1.5 F5:0.5 D5:2  C5:1 E5:1 A5:2  B5:1 G5:1 D5:1 B4:1  C5:3 R:1`, [[flute, cl, 0.16], [clarinet, hp2, 0.08, -12]]);
    lead(S, 20, 4, `C5:1.5 A4:0.5 B4:0.5 C5:0.5 A4:1  B4:2 D5:1 G4:1  E5:1.5 D5:0.5 B4:1 G4:1  A4:3 R:1`, [[clarinet, cl, 0.2], [celesta, gl, 0.08, 12]]);
    master(S, 'bgm_room_mushroom', { reverb: 0.5, room: 1.3 });
  };

  // 거친 평야 「노을 흙먼지」: D dorian, 116 BPM, 36 bars. Horn over hooves.
  T.plains = () => {
    const S = new Song(36, 116), b = S.beat, hn = S.bus(0.1, 1.4), gt = S.bus(-0.4, 1.3), gt2 = S.bus(0.4, 1.2), hf = S.bus(0.25, 1.2), dr = S.bus(0, 0.45), pad = S.bus(0), bs = S.bus(0, 0.7), fl = S.bus(-0.25, 1.1), w = S.bus(0.6);
    form(S, 'plains', `Dm C Dm C  Dm C G Dm F C G Dm  Dm C G Dm F C G Dm  Bb F C Dm Bb F G A  Dm C G Dm F C G Dm`, [0, 4, 12, 20, 28], (s, [r, t, f], bar, sec) => {
      // Hooves: long, short-short.
      for (let q = 0; q < 4; q++) [[0, 0.13], [0.5, 0.07], [0.75, 0.09]].forEach(([o, v], k) => { clack(hf, s + (q + o) * b, 60 + (k ? 5 : 0) + (q % 2) * 2, v * (sec ? 1 : 0.8)); if (sec >= 2) drum(dr, s + (q + o) * b, v * 2.2, 80, 0.12, 0.2); });
      if (sec) { drum(dr, s, 0.7, 60, 0.28, 0.4); drum(dr, s + b * 2, 0.4, 66, 0.24, 0.3); }
      [[0, 0], [1.5, 2], [2.5, 1], [3, 2]].forEach(([q, k]) => [r, t, f].forEach((m, j) => string(k % 2 ? gt2 : gt, s + q * b + j * 0.014, m + (k === 1 ? 12 : 0), 0.13, { life: 1.1, bright: 0.55, decay: 0.994 })));
      bass(bs, s, b * 1.9, r - 12, 0.28); bass(bs, s + b * 2, b * 1.9, f - 12, 0.22);
      if (sec >= 2) [r, t, f].forEach((m) => strings(pad, s, b * 4, m, sec === 3 ? 0.08 : 0.05));
    });
    const A = `D4:1 A4:1.5 B4:0.5 C5:1  G4:2 E4:1 G4:1  B4:1.5 A4:0.5 G4:1 D5:1  A4:3 R:1  C5:1 F5:1.5 E5:0.5 C5:1  G4:1 C5:1 E5:2  D5:1.5 B4:0.5 G4:1 B4:1  D5:3 R:1`;
    lead(S, 0, 4, `R:4  G4:1 C5:1 G4:2  R:4  E4:1 G4:1 C5:2`, [[horn, hn, 0.13]]);
    lead(S, 4, 8, A, [[horn, hn, 0.25]]);
    lead(S, 12, 8, A, [[flute, fl, 0.17, 12], [horn, hn, 0.12]]);
    lead(S, 20, 8, `D5:1.5 F5:0.5 Bb5:2  A5:1.5 G5:0.5 F5:2  E5:1 G5:1 C5:2  D5:3 F5:1  Bb5:1.5 A5:0.5 F5:1 D5:1  C5:1 F5:1 A5:2  G5:1.5 D5:0.5 B4:2  C#5:1 E5:1 A5:2`, [[fiddle, fl, 0.15], [horn, hn, 0.12, -12]]);
    lead(S, 28, 8, A, [[brass, hn, 0.2], [fiddle, fl, 0.11, 12]]);
    [[2, 9], [34, 10], [60, 9]].forEach(([t, d]) => air(w, t, d, 0.22, { attack: d * 0.5, cut: 700 }));
    master(S, 'bgm_room_plains', { reverb: 0.26, room: 1.1 });
  };

  // 선착장 「젖은 밧줄」: B minor, 6/8 (a beat is an eighth), 44 bars. Accordion shanty that leans from side to side.
  T.harbor = () => {
    const S = new Song(44, 236, 6), b = S.beat, ac = S.bus(0.12, 1.3), gt = S.bus(-0.4, 1.2), bs = S.bus(0, 0.6), fd = S.bus(0.4), wt = S.bus(-0.5), wt2 = S.bus(0.55), pc = S.bus(0.3, 1.1), pad = S.bus(-0.1), dr = S.bus(0, 0.4);
    form(S, 'harbor', `Bm Bm G A  Bm A G F# Bm A G/F# Bm`.replace('G/F#', 'F#') + `  Bm A G F# Bm A F# Bm  D A G D Em D F# F#  D A G D G A F# Bm  Bm A G F# Bm A F# Bm`, [0, 4, 12, 20, 28, 36], (s, [r, t, f], bar, sec) => {
      upright(bs, s, r - 12, 0.55, b * 2); upright(bs, s + b * 3, f - 12, 0.42, b * 2);
      [2, 5].forEach((q) => [r + 12, t + 12, f + 12].forEach((m, k) => string(gt, s + q * b + k * 0.012, m, 0.12, { life: 0.4, bright: 0.5, decay: 0.987 })));
      if (sec) { drum(dr, s, 0.6, 70, 0.2, 0.3); drum(dr, s + b * 3, 0.4, 82, 0.16, 0.2); [2, 5].forEach((q) => shaker(pc, s + q * b, 0.08)); if (sec === 4) [0, 3].forEach((q) => tambourine(pc, s + q * b, 0.1)); }
      if (sec >= 3) [r, t, f].forEach((m) => accordion(pad, s, b * 6, m, 0.025));
      if (bar % 2 === 0) air(bar % 4 ? wt : wt2, s, b * 11, 0.2, { attack: b * 5, cut: 1100, high: 0.1 });       // the water under the planks
      if (bar % 8 === 5) clack(pc, s + b * 4, 55, 0.12), clack(pc, s + b * 5, 58, 0.09);
    });
    const A = `B4:2 C#5:1 D5:2 B4:1  C#5:2 A4:1 E5:3  D5:2 C#5:1 B4:2 G4:1  F#4:3 A#4:3  B4:2 C#5:1 D5:2 F#5:1  E5:2 C#5:1 A4:3  A#4:2 C#5:1 F#5:2 E5:1  D5:3 B4:3`;
    lead(S, 4, 8, A, [[accordion, ac, 0.2]]);
    lead(S, 12, 8, A, [[accordion, ac, 0.17], [fiddle, fd, 0.13]]);
    lead(S, 20, 8, `F#5:3 A5:2 F#5:1  E5:2 C#5:1 A4:3  B4:2 D5:1 G5:2 B4:1  A4:3 F#4:3  G4:2 B4:1 E5:3  D5:2 F#5:1 A5:3  F#5:2 E5:1 C#5:2 A#4:1  F#4:3 R:3`, [[fiddle, fd, 0.17], [accordion, ac, 0.1, -12]]);
    lead(S, 28, 8, `F#5:2 E5:1 D5:2 A4:1  C#5:2 E5:1 A5:3  B5:2 A5:1 G5:2 D5:1  F#5:3 D5:3  D5:2 G5:1 B5:3  A5:2 E5:1 C#5:3  A#4:2 C#5:1 F#5:3  D5:3 B4:3`, [[accordion, ac, 0.17], [flute, fd, 0.12, 12]]);
    lead(S, 36, 8, A, [[accordion, ac, 0.18], [cello, pad, 0.14, -12]]);
    master(S, 'bgm_room_harbor', { reverb: 0.24, room: 0.95 });
  };

  // 시계탑 「멈춘 초침」: G minor, 120 BPM (one tick each half second), 36 bars. Harpsichord; the clock holds its breath twice.
  T.clocktower = () => {
    const S = new Song(36, 120), b = S.beat, hc = S.bus(-0.2, 1.3), hc2 = S.bus(0.35, 1.2), tk = S.bus(0.5, 1.1), tk2 = S.bus(-0.5, 1.1), bs = S.bus(0, 0.6), pad = S.bus(0), box = S.bus(0.2, 1.1), bl = S.bus(-0.35);
    form(S, 'clocktower', `Gm Gm Eb D  Gm Cm F Bb Eb Cm D Gm  Gm Cm F Bb Eb Cm D Gm  Eb Bb Cm Gm Eb Bb A D  Gm Cm F Bb Eb Cm D Gm`, [0, 4, 12, 20, 28], (s, [r, t, f], bar, sec) => {
      const still = bar === 19 || bar === 35;
      for (let q = 0; q < (still ? 2 : 4); q++) { clack(q % 2 ? tk2 : tk, s + q * b, q % 2 ? 84 : 91, 0.13); if (sec >= 2) clack(tk, s + (q + 0.5) * b, 96, 0.045); }
      if (sec !== 0) [r, t + 12, f, r + 12].forEach((m, q) => harpsichord(hc2, s + q * b, 0.5, m - (q ? 0 : 12), 0.13));
      if (sec === 3) for (let k = 0; k < 16; k++) string(hc, s + k * b / 4, [r + 12, t + 12, f + 12, r + 24][k % 4], 0.07, { life: 0.35, bright: 0.9, decay: 0.988 });
      upright(bs, s, r - 12, 0.42, b); upright(bs, s + b * 2, f - 12, 0.34, b);
      if (sec >= 2) [r, t, f].forEach((m) => strings(pad, s, b * 4, m, 0.045));
      if (bar % 8 === 4) toll(bl, s, midi('G4'), 0.13);
    });
    const A = `D5:0.5 G5:0.5 F#5:0.5 G5:0.5 Bb5:1 G5:1  Eb5:0.5 G5:0.5 C5:1 Eb5:1 G4:1  A4:0.5 C5:0.5 F5:1 Eb5:0.5 C5:0.5 A4:1  Bb4:1 D5:1 F5:2  G5:0.5 Bb5:0.5 Eb5:1 D5:0.5 Eb5:0.5 G5:1  C5:0.5 Eb5:0.5 G5:1 Eb5:1 C5:1  D5:0.5 C5:0.5 A4:0.5 F#4:0.5 D5:1 F#5:1  G5:2 R:2`;
    lead(S, 0, 4, `R:1 D6:1 R:2  R:1 Bb5:1 R:2  R:1 G5:1 R:2  R:1 F#5:1 A5:1 D6:1`, [[celesta, box, 0.13]]);
    lead(S, 4, 8, A, [[harpsichord, hc, 0.24]]);
    lead(S, 12, 8, A, [[harpsichord, hc, 0.2], [celesta, box, 0.1, 12]]);
    lead(S, 20, 8, `Bb5:2 G5:1 Eb5:1  F5:2 D5:2  Eb5:2 C5:1 G5:1  D5:3 R:1  G5:2 Bb5:2  F5:1 D5:1 Bb4:2  C#5:1 E5:1 A5:2  F#5:1 A5:1 D5:2`, [[flute, box, 0.16], [cello, pad, 0.12, -12]]);
    lead(S, 28, 8, A, [[harpsichord, hc, 0.21], [fiddle, box, 0.09]]);
    master(S, 'bgm_room_clocktower', { reverb: 0.28, room: 1.05 });
  };

  // 거친 산 「붉은 암벽」: B minor, 88 BPM, 26 bars. Wide brass, slow drums, wind on the ledge.
  T.mountain = () => {
    const S = new Song(26, 88), b = S.beat, br = S.bus(0.15, 1.4), hn = S.bus(-0.3, 1.4), st = S.bus(0.4, 1.1), lo = S.bus(0, 0.9), dr = S.bus(0, 0.55), pad = S.bus(0), ch = S.bus(0.1), w = S.bus(-0.6), cy = S.bus(0.5), hp = S.bus(-0.45, 1.1);
    form(S, 'mountain', `Bm A  Bm G D A Bm G A Bm  G D Em Bm G D A F#  Bm G D A G A Bm Bm`, [0, 2, 10, 18], (s, [r, t, f], bar, sec) => {
      drum(dr, s, 0.8, 52, 0.4, 0.4); drum(dr, s + b * 2.5, 0.45, 60, 0.3, 0.3); if (sec >= 2) drum(dr, s + b * 3, 0.4, 60, 0.3, 0.3), drum(dr, s + b * 3.5, 0.5, 60, 0.3, 0.3);
      cello(lo, s, b * 4, r - 12, 0.2); [r, t, f].forEach((m) => strings(pad, s, b * 4, m, 0.07));
      if (sec !== 2) for (let k = 0; k < 8; k++) staccato(st, s + k * b / 2, [r + 12, f + 12][k % 2], k % 4 ? 0.06 : 0.09, 0.14);
      else [r, f, r + 12, t + 12, f + 12, t + 12, r + 12, f].forEach((m, k) => string(hp, s + k * b / 2, m + 12, 0.14, { life: 2, bright: 0.55, decay: 0.998 }));
      if (sec >= 2) [r + 12, f + 12].forEach((m) => choir(ch, s, b * 4, m, 0.05));
      if ([2, 10, 18].includes(bar)) cymbal(cy, s, 0.26, 3);
    });
    const A = `F#4:1.5 B4:0.5 D5:2  B4:1 A4:1 G4:2  F#4:1 A4:1 D5:1.5 E5:0.5  C#5:3 A4:1  F#5:1.5 E5:0.5 D5:1 B4:1  D5:1.5 B4:0.5 G4:2`;
    lead(S, 0, 2, `B3:3 F#4:1  E4:3 R:1`, [[horn, hn, 0.18]]);
    lead(S, 2, 8, A + `  A4:1 C#5:1 E5:2  B4:3 R:1`, [[brass, br, 0.21], [horn, hn, 0.13, -12]]);
    lead(S, 10, 8, `B5:2 G5:1 D5:1  F#5:2 A5:2  G5:1.5 F#5:0.5 E5:2  D5:3 F#5:1  G5:1 B5:1 D5:2  A5:2 F#5:2  E5:1 C#5:1 A5:2  A#4:1 C#5:1 F#5:2`, [[flute, br, 0.12], [fiddle, st, 0.13], [horn, hn, 0.1, -12]]);
    lead(S, 18, 8, `F#4:1.5 B4:0.5 D5:2  B4:1 A4:1 G4:2  F#4:1 A4:1 D5:1.5 E5:0.5  C#5:3 A4:1  B4:1 D5:1 G5:2  E5:1.5 C#5:0.5 A4:2  B4:4  R:4`, [[brass, br, 0.22], [horn, hn, 0.15, -12], [fiddle, st, 0.09, 12]]);
    [[0, 11], [24, 12], [55, 13]].forEach(([t, d]) => air(w, t, d, 0.3, { attack: d * 0.5, cut: 600 }));
    master(S, 'bgm_room_mountain', { reverb: 0.42, room: 1.35 });
  };

  // 심연 입구 「낮춘 등불」: F# minor, 63 BPM, 18 bars. Breath, one bell, long gaps where a note is missing.
  T.abyss = () => {
    const S = new Song(18, 63), b = S.beat, ch = S.bus(-0.2), ch2 = S.bus(0.3), lo = S.bus(0, 0.9), box = S.bus(0.4, 1.2), ce = S.bus(-0.1, 1.2), w = S.bus(-0.6), w2 = S.bus(0.6), hp = S.bus(0.15, 1.1), ht = S.bus(0, 0.5);
    form(S, 'abyss', `F#m F#m  F#m G F#m G D C# F#m F#m  Bm F#m G F#m Bm C#  F#m F#m`, [0, 2, 10, 16], (s, [r, t, f], bar, sec) => {
      lowpad(lo, s, b * 4, r - 12, 0.1); [r, f].forEach((m) => choir(ch, s, b * 3.2, m, 0.09)); choir(ch2, s + b * 1, b * 2.6, t + 12, 0.05);
      if (bar % 2 === 0) { drum(ht, s, 0.5, 48, 0.4, 0.1); drum(ht, s + b * 0.4, 0.3, 48, 0.35, 0.1); }
      if (sec === 2) [r, f, r + 12, t + 12].forEach((m, k) => string(hp, s + k * b, m, 0.17, { life: 3, bright: 0.35, decay: 0.998 }));
      air(bar % 2 ? w : w2, s, b * 3.6, 0.3, { attack: b * 1.6, cut: 480 });        // something breathes out
    });
    lead(S, 0, 2, `C#6:1 R:3  A5:1 R:1 F#5:1 R:1`, [[celesta, box, 0.13]]);
    lead(S, 2, 8, `F#4:2 A4:1 C#5:1  B4:3 R:1  A4:1.5 G#4:0.5 F#4:2  D4:2 G4:1 R:1  F#4:1 A4:1 D5:2  C#5:2 F4:2  F#4:3 R:1  R:4`, [[cello, ce, 0.24]]);
    lead(S, 10, 6, `D5:2 B4:1 F#4:1  C#5:3 A4:1  B4:1 D5:1 G5:2  F#5:2 C#5:2  D5:1 F#5:1 B4:2  C#5:2 F5:1 R:1`, [[flute, ce, 0.14], [celesta, box, 0.08, 12]]);
    lead(S, 16, 2, `C#6:1 R:1 A5:1 R:1  F#5:2 R:2`, [[celesta, box, 0.12]]);
    master(S, 'bgm_room_abyss', { reverb: 0.6, room: 1.5 });
  };

  // 새벽 문 「문틈의 빛」: C# minor leaning to E, 84 BPM, 24 bars. Cold bells, high strings, a pulse that will not rest.
  T.dawn = () => {
    const S = new Song(24, 84), b = S.beat, bl = S.bus(0.3, 1.2), hi = S.bus(-0.35), hi2 = S.bus(0.4), lo = S.bus(0, 0.9), ce = S.bus(-0.1, 1.2), ch = S.bus(0.1), pu = S.bus(0, 0.5), hp = S.bus(-0.45, 1.1), w = S.bus(0.6);
    form(S, 'dawn', `C#m C#m A G#  C#m A E B C#m A F#m G#  A B C#m E A B G# G#  C#m A G# C#m`, [0, 4, 12, 20], (s, [r, t, f], bar, sec) => {
      for (let k = 0; k < 8; k++) drum(pu, s + k * b / 2, k % 4 ? 0.12 : 0.36, 60, 0.12, 0.1);
      [f + 12, r + 24].forEach((m, k) => strings(k ? hi2 : hi, s, b * 4, m, 0.06)); cello(lo, s, b * 4, r - 12, 0.17);
      if (sec) for (let k = 0; k < 8; k++) string(hp, s + k * b / 2, [r + 12, f + 12, t + 24, f + 12][k % 4], 0.13, { life: 1.6, bright: 0.6, decay: 0.997 });
      if (sec === 2) [r, t, f].forEach((m) => choir(ch, s, b * 4, m + 12, 0.05));
      if (bar % 2 === 0) toll(bl, s, [61, 68][bar / 2 % 2], 0.09);
    });
    const A = `G#5:2 E5:1 C#5:1  E5:1.5 C#5:0.5 A4:2  B4:1 E5:1 G#5:2  F#5:3 D#5:1  E5:1 G#5:1 C#6:2  A5:1.5 G#5:0.5 E5:2  F#5:1 A5:1 C#5:2  D#5:1 C5:1 G#4:2`;
    lead(S, 0, 4, `G#5:1 R:1 C#6:1 R:1  G#5:1 R:1 E6:1 R:1  E5:1 R:1 C#6:1 R:1  D#5:1 R:1 C6:1 R:1`, [[celesta, bl, 0.14]]);
    lead(S, 4, 8, A, [[celesta, bl, 0.14], [flute, ce, 0.13]]);
    lead(S, 12, 8, `C#5:2 E5:2  D#5:1 F#5:1 B5:2  G#5:3 E5:1  B4:2 G#5:2  A5:1.5 G#5:0.5 E5:2  F#5:1 B5:1 D#5:2  C6:2 G#5:2  D#5:3 R:1`, [[fiddle, ce, 0.15], [cello, lo, 0.12, -12]]);
    lead(S, 20, 4, `G#5:2 E5:1 C#5:1  E5:1.5 C#5:0.5 A4:2  C5:1 D#5:1 G#5:2  C#5:3 R:1`, [[flute, ce, 0.14], [celesta, bl, 0.1, 12]]);
    air(w, 40, 14, 0.2, { attack: 12, cut: 2600, high: 0.2 });
    master(S, 'bgm_room_dawn', { reverb: 0.5, room: 1.35 });
  };
  return T;
};
