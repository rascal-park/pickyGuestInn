// Songs of the screens (docs/art/04_SOUND_PLAN.md §2). Loaded by make_score.js.
// Only "clear" and "fail" use the title melody: the two moments the party comes home to the inn.
'use strict';
module.exports = (K) => {
  const { midi, Song, bell, strings, choir, brass, bass, flute, cello, fiddle, clarinet, celesta, drum, shaker, snare, tambourine, string, clack, toll, air, cymbal, swell, staccato, master, list, form, lead, harpNote, keys, horn } = K;
  const T = {};
  const TITLE = {
    verse: `B4:1 D5:1.5 B4:0.5 G4:1  A4:2 F#4:1 A4:1  G4:1 B4:1 E5:2  D5:1.5 C5:0.5 B4:1 G4:1  B4:1 D5:1.5 G5:0.5 F#5:1  E5:2 D5:1 A4:1  C5:1 E5:1 D5:1 C5:1  B4:3 R:1`,
    keyhole: `E5:1 G5:1.5 E5:0.5 D5:1  B4:1.5 D5:0.5 G5:2  E5:1.5 D5:0.5 C5:1 A4:1  D5:2 F#5:1 A5:1  G5:1.5 F#5:0.5 E5:1 B4:1  C5:1 E5:1 G5:1 E5:1  D5:1.5 B4:0.5 G4:2  F#4:1 A4:1 D5:1 R:1`,
  };

  // 타이틀 6번 「문틈의 푸른 눈」: E minor, 92 BPM, 28 bars (73 s). Two bars of the peaceful title song, then the floor drops:
  // the same guitar, flute and music box over a heartbeat, and a hook (HOOK) that comes back twice.
  T.title_night = () => {
    const S = new Song(28, 92), b = S.beat, gt = S.bus(-0.3, 1.15), gt2 = S.bus(0.35), bs = S.bus(0, 0.75), big = S.bus(0, 0.55), pc = S.bus(0.3), kn = S.bus(-0.5), pad = S.bus(0), st = S.bus(0.4), box = S.bus(0.35, 1.3), fl = S.bus(0.12, 1.15), fd = S.bus(-0.15, 1.1), ce = S.bus(0.1), bl = S.bus(-0.25), wind = S.bus(-0.6), cy = S.bus(0.3);
    form(S, 'title_night', `G D Em B  Em C Am B Em C F B  C D Em Em Am Em F B  Em C Am B Em C F B`, [0, 4, 12, 20], (s, [r, t, f], bar, sec) => {
      const calm = bar < 2, last = bar === 27, full = sec === 3 && !last;
      if (calm) [r, t, f, t + 12, r + 12, t + 12, f, t].forEach((m, k) => string(gt, s + k * b / 2, m, 0.15, { life: 2.4, bright: 0.4, decay: 0.998 }));      // the old song's arpeggio
      else [r, f, r + 12, f, t + 12, r + 12, f + 12, r + 12].forEach((m, k) => { const hit = k % 3 === 0; if (!last || k < 4) string(gt, s + k * b / 2, m, hit ? 0.27 : 0.15, { life: hit ? 1.5 : 0.7, bright: hit ? 0.62 : 0.45, decay: hit ? 0.997 : 0.992 }); });
      if (calm) { bass(bs, s, b * 3.6, r - 12, 0.18); [r, t, f].forEach((m) => strings(pad, s, b * 4, m, 0.035)); return; }
      // Bass 3+3+2 with a leading note into the next bar.
      const next = K.tri(S.ch[(bar + 1) % 28])[0];
      [[0, r - 12, 1.3], [1.5, r - 12, 1.3], [3, f - 12, 0.45], [3.5, next - 12 - (next > r ? 1 : -1), 0.42]].forEach(([q, m, d], k) => { if (!last || k < 1) bass(bs, s + q * b, b * d, m, bar === 2 && k ? 0 : 0.32); });
      // The heart, and from the hook on a hand drum around it.
      drum(big, s, 0.62, 54, 0.34, 0.25); drum(big, s + b * 0.5, 0.36, 52, 0.3, 0.12);
      if (sec) {
        if (!last) { drum(big, s + b * 2, 0.5, 56, 0.3, 0.25); [[1.5, 0.2], [3, 0.24], [3.5, 0.15]].forEach(([q, v]) => drum(pc, s + q * b, v, 120, 0.09, 0.5)); }
        for (let k = 0; k < 8; k++) if (!last) shaker(pc, s + k * b / 2, k % 2 ? 0.055 : 0.03, 0.05);
        if (!last) { clack(kn, s + b, 76, 0.045); clack(kn, s + b * 3, 74, 0.045); }                    // the clock on the wall
        if (sec >= 2) for (let k = 0; k < 16; k++) if (!last) staccato(st, s + k * b / 4, [r + 12, f + 12, t + 12, f + 12][k % 4], k % 4 ? 0.026 : 0.042, 0.07);
        [r, t, f].forEach((m) => strings(pad, s, b * 4, m, sec > 1 ? 0.05 : 0.032));
        if (sec === 2 || full) [t + 12, f + 12].forEach((m) => choir(pad, s, b * 4, m, 0.03));
      }
      if (bar === 11 || bar === 19) [2.5, 3, 3.5].forEach((q, k) => { drum(kn, s + q * b, 0.36, 150, 0.06, 0.5); clack(kn, s + q * b, 57, 0.07 + k * 0.015); });      // knock, knock, knock
      if ([2, 4, 12, 20].includes(bar)) toll(bl, s, 52, bar === 2 ? 0.17 : 0.1);
    });
    const HOOK = `B4:0.5 E5:1 F#5:0.5 G5:1 F#5:0.5 E5:0.5  G5:1.5 F#5:0.5 E5:2  C5:0.5 E5:1 G5:0.5 A5:1 G5:0.5 E5:0.5  F#5:1.5 E5:0.5 D#5:2
      B4:0.5 E5:1 F#5:0.5 G5:1 F#5:0.5 E5:0.5  G5:1 B5:1.5 A5:0.5 G5:1  A5:1 G5:0.5 F5:0.5 C5:2  D#5:1 F#5:0.5 D#5:0.5 B4:1 R:1`;
    lead(S, 0, 4, `B4:1 D5:1.5 B4:0.5 G4:1  A4:2 F#4:1 A4:1  G4:1 B4:1 E5:2  D#5:3 R:1`, [[celesta, box, 0.1, 12], [flute, fl, 0.085]]);
    lead(S, 4, 8, HOOK, [[flute, fl, 0.23], [harpNote, gt2, 0.13]]);
    lead(S, 12, 8, `E5:1 G5:1.5 E5:0.5 D5:1  F#5:1 A5:1.5 F#5:0.5 D5:1  G5:1 B5:1.5 G5:0.5 E5:1  B5:3 R:1  C6:1 A5:1.5 E5:0.5 A5:1  B5:1 G5:1.5 E5:0.5 B4:1  A5:1 C6:1 F5:2  F#5:1 D#5:1 B4:1 R:1`, [[fiddle, fd, 0.21], [cello, ce, 0.19, -12]]);
    lead(S, 20, 8, HOOK, [[flute, fl, 0.26], [fiddle, fd, 0.17], [celesta, box, 0.09, 12], [cello, ce, 0.13, -12]]);
    // The music box answers in the held notes of the hook.
    for (const at of [5, 7, 21, 23]) list(at % 2 && at % 4 === 1 ? 'B5 G5 E5' : 'F#5 D#5 B4').forEach((n, k) => celesta(box, S.at(at) + b * (2.5 + k * 0.5), 0, midi(n) + 12, 0.075));
    swell(cy, S.at(3), 0.16, b * 4); swell(cy, S.at(19), 0.26, b * 4); cymbal(cy, S.at(4), 0.12, 2.5); cymbal(cy, S.at(12), 0.16, 2.5); cymbal(cy, S.at(20), 0.24, 3);
    air(wind, S.at(2), b * 8, 0.32, { attack: b * 4, cut: 430 }); air(wind, S.at(25), b * 12, 0.26, { attack: b * 7, cut: 430 });
    master(S, 'bgm_title_night', { reverb: 0.34, room: 1.15, rms: 0.09 });
  };

  // 배치·영입·문 선택·카드 보상 「쉬어 가는 밤」: D major, 78 BPM, 24 bars. Piano and guitar by the fire; nothing insists.
  T.camp = () => {
    const S = new Song(24, 78), b = S.beat, pn = S.bus(0.15, 1.2), gt = S.bus(-0.35, 1.2), bs = S.bus(0, 0.7), pad = S.bus(0), box = S.bus(0.45), fl = S.bus(-0.1), pc = S.bus(0.3);
    form(S, 'camp', `D A Bm G  D A Bm G D F#m G A  G D Em Bm G D Em A  D A G D`, [0, 4, 12, 20], (s, [r, t, f], bar, sec) => {
      const p = bar % 2 ? [r, f, t + 12, r + 12, f, r + 12, t + 12, f] : [r, f, r + 12, t + 12, f + 12, t + 12, r + 12, f];
      p.forEach((m, k) => string(gt, s + k * b / 2, m, 0.2, { life: 2.4, bright: 0.4, decay: 0.998 })); bass(bs, s, b * 3.6, r - 12, 0.24);
      if (sec) [r, t, f].forEach((m) => strings(pad, s, b * 4, m, sec === 2 ? 0.05 : 0.03));
      if (sec === 1 || sec === 2) [1, 3].forEach((q) => shaker(pc, s + q * b, 0.035));
      if (sec === 2) [t + 12, f + 12].forEach((m, k) => keys(pn, s + b * (2 + k * 0.03), 1.5, m, 0.09));
    });
    const V = `F#5:1.5 E5:0.5 D5:1 A4:1  C#5:1.5 D5:0.5 E5:2  D5:1 F#5:1 B4:2  D5:1.5 B4:0.5 G4:2`;
    lead(S, 0, 4, `R:2 A5:1 F#5:1  E5:3 R:1  R:2 F#5:1 D5:1  B4:3 R:1`, [[celesta, box, 0.09]]);
    lead(S, 4, 8, V + `  F#5:1.5 G5:0.5 A5:1 F#5:1  E5:1 C#5:1 A4:2  B4:1 D5:1 G5:1 F#5:1  E5:3 R:1`, [[keys, pn, 0.26]]);
    lead(S, 12, 8, `B4:1 D5:1 G5:2  F#5:1.5 E5:0.5 D5:2  E5:1 G5:1 B5:1.5 A5:0.5  F#5:3 R:1  G5:1.5 F#5:0.5 D5:1 B4:1  A4:1 D5:1 F#5:2  G5:1 E5:1 B4:2  C#5:1 E5:1 A4:1 R:1`, [[flute, fl, 0.13], [keys, pn, 0.17]]);
    lead(S, 20, 4, `F#5:1.5 E5:0.5 D5:1 A4:1  C#5:1.5 D5:0.5 E5:2  D5:1 B4:1 G4:2  F#4:3 R:1`, [[keys, pn, 0.24], [celesta, box, 0.05, 12]]);
    master(S, 'bgm_camp', { reverb: 0.34, room: 1, rms: 0.075 });
  };

  // 선택지 「문밖의 손님」: C minor, 74 BPM, 20 bars. A music box outside the door, low strings, someone knocks.
  T.event = () => {
    const S = new Song(20, 74), b = S.beat, box = S.bus(0.3, 1.3), box2 = S.bus(-0.4, 1.1), ce = S.bus(-0.15, 1.2), lo = S.bus(0, 0.9), pz = S.bus(0.4, 1.1), kn = S.bus(-0.5, 1.1), cl = S.bus(0.1), w = S.bus(0.6);
    form(S, 'event', `Cm Ab  Cm Fm Cm G Ab Fm Do G  Ab Eb Fm Cm Do Cm  Cm Ab G Cm`, [0, 2, 10, 16], (s, [r, t, f], bar, sec) => {
      cello(lo, s, b * 3.8, r - 12, 0.17); if (sec) cello(lo, s, b * 3.8, f - 12, 0.08);
      [1, 2, 3].forEach((q) => string(pz, s + q * b, [t + 12, f, r + 12][q - 1], 0.17, { life: 0.5, bright: 0.4, decay: 0.988 }));
      if (sec === 2) [r + 12, t + 12, f + 12, t + 12].forEach((m, k) => celesta(box2, s + (k + 0.5) * b, 0, m, 0.06));
      if (bar % 5 === 1) [2.5, 2.8, 3.1].forEach((q) => { drum(kn, s + q * b, 0.35, 150, 0.06, 0.5); clack(kn, s + q * b, 57, 0.08); });      // knock, knock, knock
    });
    lead(S, 0, 2, `G5:0.5 C6:0.5 Eb6:1 R:2  Ab5:0.5 C6:0.5 Eb6:1 R:2`, [[celesta, box, 0.13]]);
    lead(S, 2, 8, `G5:1.5 Eb5:0.5 C5:1 D5:0.5 Eb5:0.5  F5:1.5 Ab5:0.5 C5:2  Eb5:1 G5:1 C6:1.5 G5:0.5  B5:1 G5:1 D5:2  C6:1.5 Ab5:0.5 Eb5:1 C5:1  F5:1 Ab5:0.5 G5:0.5 F5:2  Ab5:1 F5:1 D5:2  G5:2 B4:1 R:1`, [[celesta, box, 0.16]]);
    lead(S, 10, 6, `Eb5:2 C5:1 Ab4:1  G4:1 Bb4:1 Eb5:2  F5:1.5 Eb5:0.5 C5:1 Ab4:1  G4:2 Eb5:1 C5:1  D5:1 F5:1 Ab5:2  G5:3 R:1`, [[clarinet, cl, 0.17], [cello, ce, 0.13, -12]]);
    lead(S, 16, 4, `G5:1.5 Eb5:0.5 C5:1 D5:0.5 Eb5:0.5  C6:1 Ab5:1 Eb5:2  D5:1 B4:1 G4:2  C5:3 R:1`, [[celesta, box, 0.15]]);
    [[4, 9], [38, 10]].forEach(([t, d]) => air(w, t, d, 0.2, { attack: d * 0.5, cut: 500 }));
    master(S, 'bgm_event', { reverb: 0.42, room: 1.2, rms: 0.08 });
  };

  // 12밤 클리어 「새벽이 밝았습니다」: the title song in G with everybody playing, 92 BPM, 28 bars.
  T.clear = () => {
    const S = new Song(28, 92), b = S.beat, gt = S.bus(-0.4, 1.2), hp = S.bus(0.45, 1.1), fl = S.bus(0.15, 1.1), fd = S.bus(-0.25, 1.2), br = S.bus(0.25, 1.4), hn = S.bus(-0.3, 1.4), lo = S.bus(0, 0.8), pad = S.bus(0), ch = S.bus(0.1), box = S.bus(0.4, 1.2), dr = S.bus(0, 0.42), sn = S.bus(0.15), cy = S.bus(-0.35), bl = S.bus(0.35);
    form(S, 'clear', `G C G D  G D Em C G D Am D  C G Am D Em C G D  G D Em C G D Am G`, [0, 4, 12, 20], (s, [r, t, f], bar, sec) => {
      const full = sec === 3;
      [r, f, r + 12, t + 12, f + 12, t + 12, r + 12, f].forEach((m, k) => { string(gt, s + k * b / 2, m, 0.16, { life: 2.2, bright: 0.5, decay: 0.998 }); if (sec >= 2) string(hp, s + (k + 0.25) * b / 2, m + 12, 0.1, { life: 2, bright: 0.6, decay: 0.998 }); });
      bass(lo, s, b * 1.9, r - 12, 0.3); bass(lo, s + b * 2, b * 1.9, f - 12, 0.24);
      [r, t, f].forEach((m) => strings(pad, s, b * 4, m, sec ? 0.07 : 0.05)); if (sec >= 2) [r, t, f].forEach((m) => choir(ch, s, b * 4, m + 12, full ? 0.06 : 0.04));
      if (sec) { drum(dr, s, full ? 0.8 : 0.5, 58, 0.34, 0.4); drum(dr, s + b * 2, full ? 0.6 : 0.35, 62, 0.3, 0.3); [1, 3].forEach((q) => (sec >= 2 ? tambourine : shaker)(sn, s + q * b, 0.09)); }
      if (full) [1, 3].forEach((q) => snare(sn, s + q * b, 0.12));
      if ([4, 12, 20].includes(bar)) cymbal(cy, s, full ? 0.34 : 0.2, 3); if (bar === 19) { swell(cy, s, 0.4, b * 4); for (let k = 0; k < 16; k++) snare(sn, s + k * b / 4, 0.03 + k * 0.011); }
      if (bar % 4 === 0) toll(bl, s, midi('G4'), 0.12);
    });
    lead(S, 0, 4, `D4:1 G4:1 B4:2  C5:1 E5:1 G5:2  B4:1 D5:1 G5:2  A5:3 R:1`, [[horn, hn, 0.2], [celesta, box, 0.08, 12]]);
    lead(S, 4, 8, TITLE.verse, [[flute, fl, 0.2], [fiddle, fd, 0.12]]);
    lead(S, 12, 8, TITLE.keyhole, [[fiddle, fd, 0.17], [celesta, box, 0.11, 12], [horn, hn, 0.12, -12]]);
    lead(S, 20, 8, TITLE.verse, [[brass, br, 0.22], [flute, fl, 0.14, 12], [fiddle, fd, 0.14], [horn, hn, 0.16, -12], [celesta, box, 0.07, 12]]);
    master(S, 'bgm_clear', { reverb: 0.36, room: 1.2, rms: 0.1 });
  };

  // 실패 「꺼진 등불」: the title melody on one piano, 60 BPM, 17 bars, over darker chords; the last one opens again.
  T.fail = () => {
    const S = new Song(17, 60), b = S.beat, pn = S.bus(0.1, 1.2), lh = S.bus(-0.15, 1.1), pad = S.bus(0), w = S.bus(-0.5);
    form(S, 'fail', `Em Bm Em G Em Am Am Em  C Em Am D Em C G D  G`, [0, 8, 16], (s, [r, t, f], bar, sec) => {
      const last = bar === 16; (last ? [r - 12, f - 12, r, t] : bar % 2 ? [r - 12, f - 12, r, f - 12] : [r - 12, f - 12, r, t]).forEach((m, k) => keys(lh, s + k * b * (last ? 0.12 : 1), last ? 4 : 2, m, 0.17 - k * 0.02));
      if (sec === 1) [r, f].forEach((m) => strings(pad, s, b * 4, m, 0.022));
    });
    lead(S, 0, 8, TITLE.verse, [[keys, pn, 0.27]]);
    lead(S, 8, 8, TITLE.keyhole, [[keys, pn, 0.25]]);
    lead(S, 16, 1, `D5:1 G5:3`, [[keys, pn, 0.16]]);
    air(w, 10, 12, 0.1, { attack: 6, cut: 420 }); air(w, 42, 12, 0.1, { attack: 6, cut: 420 });
    master(S, 'bgm_fail', { reverb: 0.5, room: 1.4, rms: 0.07 });
  };
  return T;
};
