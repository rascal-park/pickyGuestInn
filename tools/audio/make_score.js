// Hand-written score for the sound rework (docs/art/04_SOUND_PLAN.md): every melody is composed, nothing is generated from a rule.
// Usage: node tools/audio/make_score.js <outDir> [graveyard|boss_graveyard|shop|slime|boss_slime|camp ...]   (writes bgm_*.wav; convert with afconvert)
// Uses the instruments of make_music.js. Everything is synthesized: no samples, no licences.
'use strict';
const fs = require('fs'), path = require('path');
const text = fs.readFileSync(path.join(__dirname, 'make_music.js'), 'utf8');
const lib = text.split('// ---------- the four tracks ----------')[0].replace(/fs\.mkdirSync\(OUT.*\n/, '')
  + text.slice(text.indexOf('// Extra voices for the rooms.'), text.indexOf('/** Melody as [start s'));
const { RATE, rnd, midi, hz, Song, voicing, reverbStereo, voice, bell, piano, flute, fiddle, strings, choir, brass, bass, organ, cello, clarinet, accordion, lowpad, celesta, drum, shaker, snare, tambourine } =
  new Function('require', '__dirname', lib + '\nreturn { RATE, rnd, midi, hz, Song, voicing, reverbStereo, voice, bell, piano, flute, fiddle, strings, choir, brass, bass, organ, cello, clarinet, accordion, lowpad, celesta, drum, shaker, snare, tambourine };')(require, __dirname);

const OUT = process.argv[2];
if (!OUT) throw new Error('usage: make_score.js <outDir> [track ...]');

// ---------- extra instruments ----------
/** Plucked string tuned to the exact pitch (fractional delay). `mute` 0..1 shortens it. */
function string(bus, t0, m, vol, { life = 2, bright = 0.5, decay = 0.997 } = {}) {
  const P = RATE / hz(m) - 0.5, N = Math.floor(P), frac = P - N, c = (1 - frac) / (1 + frac);
  const line = new Float32Array(N); let lp = 0;
  for (let i = 0; i < N; i++) { lp += bright * (rnd() * 2 - 1 - lp); line[i] = lp * 2.2; }
  const s0 = Math.floor((t0 + rnd() * 0.005) * RATE), n = Math.floor(life * RATE);
  let idx = 0, before = 0, apX = 0, apY = 0, out = 0;
  for (let i = 0; i < n; i++) {
    const cur = line[idx], avg = 0.5 * (cur + before) * decay; before = cur;
    const y = c * avg + apX - c * apY; apX = avg; apY = y;
    line[idx] = y; idx = (idx + 1) % N;
    out += 0.6 * (cur - out);
    const fade = i > n - 1500 ? (n - i) / 1500 : 1;
    if (s0 + i < bus.length) bus[s0 + i] += out * vol * fade;
  }
}
/** Upright bass: a round pluck with a finger noise in front. */
function upright(bus, t0, m, vol, len = 0.5) {
  string(bus, t0, m, vol, { life: len + 0.25, bright: 0.18, decay: 0.994 });
  voice(bus, t0, len, hz(m), { waves: [['sine', 0, 1], ['tri', 0, 0.3]], vol: vol * 0.55, attack: 0.008, decay: 0.25, sustain: 0.35, release: 0.12, cut: 500 });
}
/** Dry bones / marimba bar. */
const clack = (bus, t, m, vol) => bell(bus, t, m, vol, { life: 0.28, ratios: [1, 3.9, 9.2], gains: [1, 0.5, 0.2] });
const toll = (bus, t, m, vol) => bell(bus, t, m, vol, { life: 4.5, ratios: [0.5, 1, 1.19, 1.5, 2, 2.74], gains: [0.5, 1, 0.45, 0.3, 0.35, 0.18] });
/** Noise swell: wind (long) or cymbal (short attack, long tail). */
function air(bus, t0, dur, vol, { attack = 0.5, cut = 900, high = 0 } = {}) {
  const s0 = Math.floor(t0 * RATE), n = Math.floor(dur * RATE); let a = 0, b = 0, h = 0;
  for (let i = 0; i < n && s0 + i < bus.length; i++) {
    const t = i / RATE, x = rnd() * 2 - 1, k = 1 - Math.exp(-2 * Math.PI * cut / RATE);
    a += k * (x - a); b += k * (a - b); h += high * ((high ? a : b) - h);
    const env = t < attack ? t / attack : Math.pow(1 - (t - attack) / (dur - attack), 2);
    bus[s0 + i] += ((high ? a - h : b)) * env * vol;
  }
}
const cymbal = (bus, t, vol, dur = 2.2) => air(bus, t, dur, vol, { attack: 0.004, cut: 9000, high: 0.5 });
const swell = (bus, t, vol, dur) => air(bus, t, dur, vol, { attack: dur * 0.94, cut: 8000, high: 0.5 });
const staccato = (bus, t, m, vol, len = 0.11) => voice(bus, t, len, hz(m), { waves: [['saw', -0.004], ['saw', 0.004]], vol, attack: 0.008, decay: 0.08, sustain: 0.5, release: 0.07, cut: 900, sweep: 1600 });
/** Pipe organ: stacked pipes with a little chiff. */
const pipes = (bus, t, d, m, vol) => voice(bus, t, d, hz(m), { waves: [['sine', 0, 1], ['sine', 1, 0.7], ['sine', 2, 0.35], ['sine', 3, 0.35], ['saw', 0.002, 0.18]], vol: vol * 1.6, attack: 0.03, decay: 0.05, sustain: 0.95, release: 0.2, cut: 3600, breath: 0.02 });

/** Mix, reverb, seamless loop, then the same loudness for every track (`rms`), peaks rounded off. */
function master(S, name, { reverb = 0.3, room = 1, rms = 0.09 } = {}) {
  const L = new Float32Array(S.n), R = new Float32Array(S.n);
  for (const b of S.buses) {
    const a = (b.pan + 1) * Math.PI / 4, gl = Math.cos(a) * b.gain, gr = Math.sin(a) * b.gain;
    for (let i = 0; i < S.n; i++) { L[i] += b.data[i] * gl; R[i] += b.data[i] * gr; }
  }
  const [wl, wr] = reverbStereo(L, R, room), len = Math.floor(S.length * RATE), out = [L, R].map((x, c) => {
    const w = c ? wr : wl, y = new Float32Array(len); let hp = 0;
    for (let i = 0; i < S.n; i++) y[i % len] += x[i] + w[i] * reverb;
    for (let pass = 0; pass < 2; pass++) for (let i = 0; i < len; i++) { hp += 0.006 * (y[i] - hp); if (pass) y[i] -= hp; }      // no rumble under 30 Hz
    return y;
  });
  // Loudness as a phone speaker gives it back: what lies under about 200 Hz hardly counts.
  let e = 0; for (const y of out) { let lp = 0, lp2 = 0; for (const v of y) { lp += 0.0385 * (v - lp); const h = v - lp; lp2 += 0.0385 * (h - lp2); e += (h - lp2) ** 2; } }
  const g = rms / Math.sqrt(e / (2 * len)), data = Buffer.alloc(len * 4);
  let peak = 0;
  for (let i = 0; i < len; i++) for (let c = 0; c < 2; c++) {
    const v = out[c][i] * g, a = Math.abs(v), y = a < 0.6 ? v : Math.sign(v) * (0.6 + 0.34 * Math.tanh((a - 0.6) / 0.34));
    peak = Math.max(peak, a); data.writeInt16LE(Math.round(y * 32767), i * 4 + c * 2);
  }
  const h = Buffer.alloc(44);
  h.write('RIFF', 0); h.writeUInt32LE(36 + data.length, 4); h.write('WAVEfmt ', 8); h.writeUInt32LE(16, 16); h.writeUInt16LE(1, 20); h.writeUInt16LE(2, 22);
  h.writeUInt32LE(RATE, 24); h.writeUInt32LE(RATE * 4, 28); h.writeUInt16LE(4, 32); h.writeUInt16LE(16, 34); h.write('data', 36); h.writeUInt32LE(data.length, 40);
  fs.writeFileSync(path.join(OUT, name + '.wav'), Buffer.concat([h, data]));
  console.log(name, S.length.toFixed(1) + 's', 'peak before rounding', peak.toFixed(2));
}
const list = (s) => s.trim().split(/\s+/);
/** Notes of one part, starting at bar `bar`: [start s, length s, midi]. The part must fill whole bars. */
function part(S, bar, bars, text) {
  let t = 0; const ev = [];
  for (const x of list(text)) { const [n, b] = x.split(':'); if (n !== 'R') ev.push([S.at(bar) + t * S.beat, b * S.beat, midi(n)]); t += Number(b); }
  if (Math.abs(t - bars * S.bpb) > 1e-6) throw new Error(`part at bar ${bar}: ${t} beats, expected ${bars * S.bpb}`);
  return ev;
}

const tracks = {};

// 묘지 「안개 묘비」: D minor waltz, 96 BPM, 36 bars (67 s). Cello theme, harp, distant bell, bones that keep the time.
const GRAVE = {
  a: `D4:1.5 E4:0.5 F4:1  G4:2 Bb4:1  A4:1.5 G4:0.5 E4:1  F4:2 D4:1  D4:1 F4:1 Bb4:1  A4:2 C5:1  Bb4:1 A4:0.5 G4:0.5 D4:1  E4:1 C#4:2`,
  a2: `D4:1.5 E4:0.5 F4:1  G4:2 Bb4:1  A4:1.5 G4:0.5 E4:1  F4:1 A4:1 D5:1  F5:2 D5:1  C5:1 A4:2  E5:1 C#5:1 A4:1  D5:3`,
  b: `F5:2 C5:1  E5:1.5 D5:0.5 C5:1  D5:1 Bb4:1 G4:1  A4:3  Bb4:1 D5:1 F5:1  A5:2 F5:1  G5:1 F5:0.5 D5:0.5 Bb4:1  C#5:1 E5:2`,
  c: `D5:1.5 E5:0.5 F5:1  G5:2 F5:1  E5:1.5 D5:0.5 C#5:1  D5:2 A4:1  Bb4:1 D5:1 F4:1  G4:2 Bb4:1  A4:1 E4:1 C#4:1  D4:3`,
};
tracks.graveyard = () => {
  const S = new Song(36, 96, 3), b = S.beat;
  const ce = S.bus(-0.12, 1.15), cl = S.bus(0.25), hp = S.bus(-0.4), lo = S.bus(0, 0.6), pad = S.bus(0.1), box = S.bus(0.45, 1.3), bone = S.bus(0.55), bl = S.bus(-0.2), wind = S.bus(-0.5), wind2 = S.bus(0.6);
  const ch = list(`Dm Gm Bb A  Dm Gm A Dm Bb F Gm A  Dm Gm A Dm Bb F A Dm  F C Gm Dm Bb F Gm A  Dm Gm A Dm Bb Gm A Dm`);
  ch.forEach((c, bar) => {
    const s = S.at(bar), [r, t, f] = voicing(c, 3), sec = bar < 4 ? 0 : bar < 12 ? 1 : bar < 20 ? 2 : bar < 28 ? 3 : 4;
    string(lo, s, r - 12, 0.55, { life: 2, bright: 0.2, decay: 0.997 });
    if (sec === 0 || sec === 4) [r, f, r + 12, t + 12, r + 12, f].forEach((m, k) => string(hp, s + k * b / 2, m, 0.2, { life: 2.6, bright: 0.45, decay: 0.998 }));
    else if (sec === 3) [r, f, t + 12, f + 12, r + 24, t + 12].forEach((m, k) => string(hp, s + k * b / 2, m, 0.24, { life: 2.4, bright: 0.6, decay: 0.998 }));
    else for (const q of [1, 2]) [f, r + 12, t + 12].forEach((m, k) => string(hp, s + q * b + k * 0.018, m, q === 1 ? 0.2 : 0.15, { life: 1, bright: 0.4, decay: 0.994 }));
    if (sec >= 2) [r, t, f].forEach((m) => strings(pad, s, b * 3, m, sec === 3 ? 0.075 : 0.045));
    if (sec === 3) [r + 12, f + 12].forEach((m) => choir(pad, s, b * 3, m, 0.03));
    if (sec === 1 || sec === 2) { clack(bone, s + b * 2, r + 24, 0.09); if (bar % 2) { clack(bone, s + b * 2.5, f + 24, 0.07); clack(bone, s + b * 2.75, r + 36, 0.05); } }
    if (sec === 3 && bar % 2 === 0) drum(lo, s, 0.3, 58, 0.4, 0.15);
    if (bar % 4 === 0) toll(bl, s, midi('D4'), sec === 0 ? 0.2 : 0.11);
  });
  part(S, 4, 8, GRAVE.a).forEach(([t, d, m]) => cello(ce, t, d, m - 0, 0.27));
  part(S, 12, 8, GRAVE.a2).forEach(([t, d, m]) => { clarinet(cl, t, d, m, 0.17); if (d > b) cello(ce, t, d, m - 12, 0.11); });
  part(S, 20, 8, GRAVE.b).forEach(([t, d, m]) => { fiddle(cl, t, d, m, 0.14); cello(ce, t, d, m - 12, 0.2); });
  part(S, 28, 8, GRAVE.c).forEach(([t, d, m]) => { cello(ce, t, d, m - 12, 0.2); celesta(box, t, d, m + 12, 0.1); });
  // The empty bars get a small answer from the music box.
  part(S, 0, 4, `R:1 A5:1 D6:1  Bb5:3  R:1 F5:1 D5:1  C#5:3`).forEach(([t, d, m]) => celesta(box, t, d, m, 0.11));
  [[0, 9, wind], [16, 10, wind2], [35, 11, wind], [52, 13, wind2]].forEach(([t, d, bus]) => air(bus, t, d, 0.3, { attack: d * 0.45, cut: 420 }));
  master(S, 'bgm_room_graveyard', { reverb: 0.42, room: 1.25 });
};

// 해골 기사단장 「녹슨 맹세」: the same tune as a march in 4, 138 BPM, 40 bars (70 s). Pipe organ, brass, war drums, one silent oath in the middle.
tracks.boss_graveyard = () => {
  const S = new Song(40, 138), b = S.beat;
  const br = S.bus(0.12, 1.5), br2 = S.bus(-0.3, 1.4), org = S.bus(-0.1), lo = S.bus(0), st = S.bus(0.35), st2 = S.bus(-0.45), ch = S.bus(0.1), big = S.bus(0, 0.36), sn = S.bus(0.18, 1.2), cy = S.bus(-0.35), bl = S.bus(0.3), bone = S.bus(0.55);
  const chords = list(`Dm Dm Bb A  Dm Gm A Dm Bb F Gm A  Dm Gm A Dm Bb C A Dm  Bb F Gm Dm Bb C A A  Dm Gm A Dm Bb Gm A Dm  Dm Bb Gm A`);
  chords.forEach((c, bar) => {
    const s = S.at(bar), [r, t, f] = voicing(c, 3), sec = bar < 4 ? 0 : bar < 12 ? 1 : bar < 20 ? 2 : bar < 28 ? 3 : bar < 36 ? 4 : 5;
    const calm = sec === 3 && bar < 26, full = sec === 2 || sec === 4;
    if (!calm) {
      // Gallop in the low strings: long, short-short.
      for (let q = 0; q < 4; q++) [[0, 0.2], [0.5, 0.13], [0.75, 0.15]].forEach(([o, v], k) => {
        const m = q === 3 && k > 0 ? f - 12 : r - 12;
        staccato(lo, s + (q + o) * b, m, v * 1.25); staccato(lo, s + (q + o) * b, m + 12, v * 0.55);
      });
      drum(big, s, 0.85, 55, 0.34, 0.6); drum(big, s + b * 2, 0.6, 58, 0.28, 0.5);
      if (full) { drum(big, s + b * 1.5, 0.35, 66, 0.2, 0.4); drum(big, s + b * 3.5, 0.4, 66, 0.2, 0.4); }
      [[1, 0.2], [1.75, 0.07], [2.5, 0.08], [3, 0.22], [3.5, 0.08], [3.75, 0.1]].forEach(([q, v]) => snare(sn, s + q * b, v * (sec === 0 ? 0.6 : 1)));
      if (bar % 4 === 3) for (let k = 0; k < 8; k++) snare(sn, s + b * (2 + k / 4), 0.07 + k * 0.022);
    } else {
      bass(lo, s, b * 3.9, r - 12, 0.32);
      drum(big, s, 0.55, 50, 0.5, 0.2); drum(big, s + b * 0.5, 0.3, 50, 0.45, 0.1);       // a slow heart
      for (let k = 0; k < 8; k++) string(st2, s + k * b / 2, [r + 12, f + 12, t + 24, f + 12][k % 4], 0.12, { life: 1.4, bright: 0.5 });
    }
    [r, t, f].forEach((m) => pipes(org, s, b * (calm ? 4 : 3.7), m, sec === 0 || sec === 5 ? 0.06 : 0.035));
    pipes(org, s, b * 3.8, r - 12, 0.055);
    if (sec >= 2) [r + 12, t + 12, f + 12].forEach((m) => choir(ch, s, b * 4, m, calm ? 0.06 : full ? 0.05 : 0.03));
    if (sec === 4) for (let k = 0; k < 16; k++) staccato(st, s + k * b / 4, [r + 24, t + 24, f + 24, t + 24][k % 4], 0.05, 0.07);
    if (sec === 2) for (let k = 0; k < 8; k++) staccato(st, s + k * b / 2, [r + 12, t + 12, f + 12, r + 24][k % 4], 0.07, 0.09);
    if (!calm && bar % 2) { clack(bone, s + b * 3, r + 24, 0.1); clack(bone, s + b * 3.25, f + 24, 0.1); clack(bone, s + b * 3.5, r + 36, 0.08); }
    if ([0, 4, 12, 20, 28, 36].includes(bar)) { cymbal(cy, s, bar === 28 ? 0.5 : 0.32); toll(bl, s, midi('D4'), 0.2); }
  });
  swell(cy, S.at(27), 0.45, b * 4); for (let k = 0; k < 16; k++) drum(big, S.at(27) + k * b / 4, 0.12 + k * 0.035, 70, 0.14, 0.3);
  const lead = (bar, bars, text, play) => part(S, bar, bars, text).forEach(play);
  lead(0, 4, `D4:2 A4:2  D5:4  Bb4:2 F4:2  A4:3 R:1`, ([t, d, m]) => { pipes(org, t, d, m + 12, 0.07); });
  lead(4, 8, `D4:1.5 E4:0.5 F4:2  G4:1.5 A4:0.5 Bb4:2  A4:1.5 G4:0.5 E4:1 A4:1  F4:1 E4:0.5 F4:0.5 D4:2
    D4:1 F4:0.5 Bb4:0.5 D5:2  C5:1.5 Bb4:0.5 A4:1 F4:1  Bb4:1 A4:0.5 G4:0.5 D4:1 G4:1  A4:2 C#5:2`, ([t, d, m]) => { brass(br, t, d, m, 0.25); brass(br2, t, d, m - 12, 0.13); });
  lead(12, 8, `D5:1.5 E5:0.5 F5:2  G5:1.5 F5:0.5 D5:2  E5:1.5 D5:0.5 C#5:1 A4:1  D5:1 E5:0.5 F5:0.5 A5:2
    Bb5:1.5 A5:0.5 F5:2  G5:1 E5:1 C5:2  C#5:1 E5:1 A5:2  D5:4`, ([t, d, m]) => { pipes(org, t, d, m, 0.085); fiddle(st, t, d, m, 0.1); brass(br2, t, d, m - 12, 0.13); });
  lead(20, 8, `D5:4  C5:4  Bb4:2 D5:2  A4:4  F5:4  E5:2 G5:2  A5:4  C#5:1 E5:1 G5:1 A5:1`, ([t, d, m]) => { cello(st, t, d, m - 12, 0.2); choir(ch, t, d, m, 0.1); });
  lead(28, 8, `F5:1.5 E5:0.5 D5:2  Bb5:1.5 A5:0.5 G5:2  A5:1 G5:0.5 E5:0.5 C#5:2  F5:1 E5:0.5 F5:0.5 D5:2
    D5:0.5 F5:0.5 Bb5:1 F5:1 D5:1  G5:1 F5:0.5 D5:0.5 Bb4:2  A4:0.5 C#5:0.5 E5:1 G5:1 E5:1  D5:4`, ([t, d, m]) => { brass(br, t, d, m, 0.25); brass(br2, t, d, m - 12, 0.18); pipes(org, t, d, m, 0.05); });
  lead(36, 4, `D5:2 A4:2  Bb4:2 F4:2  G4:2 Bb4:2  A4:3 R:1`, ([t, d, m]) => { brass(br, t, d, m, 0.2); pipes(org, t, d, m + 12, 0.05); });
  master(S, 'bgm_boss_graveyard', { reverb: 0.3, room: 1.15, rms: 0.105 });
};

// 상점 「로벨의 가판」: F major swing, 108 BPM, AABA, 32 bars (71 s). Upright bass, clarinet, brushes and a cheeky music box.
tracks.shop = () => {
  const S = new Song(32, 108), b = S.beat;
  const cl = S.bus(0.12, 1.1), gt = S.bus(-0.4), bs = S.bus(0, 0.55), br = S.bus(0.3, 1.5), box = S.bus(0.5, 1.4), ac = S.bus(-0.15), sn = S.bus(-0.55), pn = S.bus(0.4);
  // Swing: the second half of every beat comes late.
  const sw = (x) => { const q = Math.floor(x + 1e-6), f = x - q; return (q + (f < 0.5 ? f * 1.32 : 0.66 + (f - 0.5) * 0.68)) * b; };
  const CH = { F6: ['F2', [16, 21, 24, 26]], Dm7: ['D2', [15, 19, 22, 24]], Gm7: ['G2', [10, 15, 19, 22]], C7: ['C2', [16, 22, 26, 28]], D7: ['D2', [16, 18, 24, 26]], Bb6: ['Bb1', [16, 19, 24, 28]], Bd: ['B1', [15, 18, 24, 27]] };
  const A1 = 'F6 Dm7 Gm7 C7 F6 D7 Gm7/C7 F6/C7', A2 = 'F6 Dm7 Gm7 C7 F6 D7 Gm7/C7 F6';
  const bars = list(`${A1} ${A2} Bb6 Bd F6 D7 Gm7 Gm7 C7 C7 ${A2}`);
  const roots = bars.flatMap((x) => { const p = x.split('/'); return p.length > 1 ? [p[0], p[0], p[1], p[1]] : [x, x, x, x]; });
  const WALK = { 0: 0, 1: 4, 2: 7 };
  bars.forEach((x, bar) => {
    const s = S.at(bar), sec = Math.floor(bar / 8);
    for (let q = 0; q < 4; q++) {
      const i = bar * 4 + q, c = roots[i], r = midi(CH[c][0]), next = midi(CH[roots[(i + 1) % roots.length]][0]);
      const minor = /m|d/.test(c), first = q === 0 || roots[i - 1] !== c;
      let m = first ? r : roots[(i + 1) % roots.length] !== c || q === 3 ? next + (bar % 2 ? 1 : -1) : r + (WALK[q] === 4 && minor ? 3 : WALK[q]);
      if (m < midi('E1') + 5) m += 12;
      upright(bs, s + q * b, m, q % 2 ? 0.5 : 0.58, b * 0.8);
      if (q === 2 && bar % 4 === 3) upright(bs, s + sw(2.5), m + 12, 0.28, b * 0.2);
      // Guitar chops on 2 and 4.
      if (q % 2) CH[c][1].forEach((iv, k) => string(gt, s + q * b + k * 0.009, r + iv, 0.15, { life: 0.22, bright: 0.55, decay: 0.98 }));
      shaker(br, s + q * b, q % 2 ? 0.13 : 0.06, q % 2 ? 0.1 : 0.05);
      if (q % 2) shaker(br, s + sw(q + 0.5), 0.05, 0.04);
      if (q % 2 && sec !== 0) { clack(sn, s + q * b, midi('E6'), 0.05); air(sn, s + q * b, 0.05, 0.35, { attack: 0.002, cut: 3000, high: 0.2 }); }      // finger snap
    }
    if (sec === 2) { const c = CH[roots[bar * 4]], r = midi(c[0]); c[1].slice(0, 3).forEach((iv) => accordion(ac, s, b * 3.6, r + iv, 0.03)); }
  });
  const a = `R:0.5 C5:0.5 A4:0.5 C5:0.5 F5:1 D5:1  C5:0.5 A4:0.5 F4:1 R:1 A4:0.5 C5:0.5  D5:1 Bb4:0.5 G4:0.5 Bb4:1 D5:1  C5:0.5 D5:0.5 C5:0.5 Bb4:0.5 G4:1 R:1
    R:0.5 C5:0.5 A4:0.5 C5:0.5 F5:1 A5:1  G5:0.5 F#5:0.5 D5:1 C5:1 A4:1`;
  const end1 = ` Bb4:0.5 D5:0.5 F5:1 E5:0.5 D5:0.5 Bb4:1  A4:1 C5:1 F4:1 R:1`, end2 = ` Bb4:0.5 D5:0.5 G5:1 E5:0.5 C5:0.5 E5:1  F5:1.5 C5:0.5 F5:1 R:1`;
  const bridge = `D5:1.5 F5:0.5 Bb5:1 F5:1  Ab5:1 F5:1 D5:1 B4:1  C5:1.5 D5:0.5 A5:2  F#5:1 A5:0.5 F#5:0.5 D5:2
    Bb5:1 A5:0.5 G5:0.5 D5:1 Bb4:1  G4:0.5 Bb4:0.5 D5:0.5 G5:0.5 F5:2  E5:1 G5:0.5 E5:0.5 C5:1 Bb4:1  C5:0.5 D5:0.5 E5:0.5 G5:0.5 Bb5:1 R:1`;
  const swung = (bar, n, text, play) => { let x = 0; for (const w of list(text)) { const [k, d] = w.split(':'), l = Number(d); if (k !== 'R') play(S.at(bar) + sw(x), sw(x + l) - sw(x), midi(k)); x += l; } if (Math.abs(x - n * 4) > 1e-6) throw new Error('shop bar ' + bar + ': ' + x); };
  swung(0, 8, a + end1, (t, d, m) => clarinet(cl, t, d * 0.9, m, 0.2));
  swung(8, 8, a + end2, (t, d, m) => { clarinet(cl, t, d * 0.9, m, 0.2); });
  swung(16, 8, bridge, (t, d, m) => { accordion(ac, t, d * 0.92, m, 0.1); });
  swung(24, 8, a + end2, (t, d, m) => { clarinet(cl, t, d * 0.9, m, 0.19); string(pn, t, m + 12, 0.1, { life: 0.8, bright: 0.7 }); });
  // The music box answers whenever the clarinet breathes.
  const fills = [[1, 2, 'A5 C6'], [3, 3, 'E6 G6'], [7, 3, 'C6 E6'], [9, 2, 'F6 A5'], [11, 3, 'Bb5 E6'], [15, 3, 'A6 F6'], [23, 3, 'C7 Bb6'], [25, 2, 'A5 C6'], [27, 3, 'G6 E6'], [31, 3, 'C7 F6']];
  for (const [bar, q, n] of fills) list(n).forEach((x, k) => celesta(box, S.at(bar) + sw(q + k * 0.5), 0, midi(x), 0.12));
  master(S, 'bgm_shop', { reverb: 0.16, room: 0.7 });
};

// ---------- the other songs: make_score_rooms.js, make_score_bosses.js, make_score_screens.js ----------
/** Chord as [root, third, fifth] with the root in octave `o`: C, Am, Bo (diminished), E+ (augmented), Ds (suspended). */
function tri(name, o = 3) {
  const [, n, q] = name.match(/^([A-G][#b]?)(m|o|\+|s)?$/), r = midi(n + o);
  return [r, ...{ m: [3, 7], o: [3, 6], '+': [4, 8], s: [5, 7] }[q] || [4, 7]].map((x, k) => (k ? r + x : x));
}
/** Runs `play(start, [r, t, f], bar, section, chord)` for every bar. `forms` holds the first bar of each section. */
function form(S, name, chords, forms, play) {
  S.name = name; S.ch = list(chords); if (S.ch.length !== S.bars) throw new Error(`${name}: ${S.ch.length} chords for ${S.bars} bars`);
  S.ch.forEach((c, bar) => play(S.at(bar), tri(c), bar, forms.filter((f) => f <= bar).length - 1, c));
}
/** A melody for one or more instruments: [instrument, bus, volume, semitones, length]. Long notes that rub against the chord are reported. */
function lead(S, bar, bars, text, voices) {
  const notes = part(S, bar, bars, text);
  for (const [t, d, m] of notes) {
    const x = t / S.beat, at = Math.floor(x / S.bpb + 1e-6), q = x - at * S.bpb, tones = tri(S.ch[at]).map((k) => k % 12);
    if (d >= S.beat * 0.99 && Math.abs(q % 2) < 1e-6 && !tones.includes(m % 12) && tones.some((k) => [1, 11].includes((m - k + 120) % 12))) console.log(`  ${S.name} bar ${at} beat ${q}: ${m % 12} on ${S.ch[at]}`);
  }
  for (const [play, bus, vol, up = 0, len = 1] of voices) notes.forEach(([t, d, m]) => play(bus, t, d * len, m + up, vol));
  return notes;
}
const pick = (bus, t, d, m, vol) => string(bus, t, m, vol, { life: 0.35 + d * 0.3, bright: 0.45, decay: 0.988 });
const harpNote = (bus, t, d, m, vol) => string(bus, t, m, vol, { life: 2.4, bright: 0.5, decay: 0.998 });
const harpsichord = (bus, t, d, m, vol) => { string(bus, t, m, vol, { life: 0.5 + d, bright: 0.95, decay: 0.993 }); string(bus, t + 0.006, m + 12, vol * 0.3, { life: 0.4, bright: 0.95, decay: 0.99 }); };
const xylo = (bus, t, d, m, vol) => clack(bus, t, m, vol);
const keys = (bus, t, d, m, vol) => piano(bus, t, m, vol, Math.max(0.6, d));
const horn = (bus, t, d, m, vol) => voice(bus, t, d * 0.96, hz(m), { waves: [['tri', 0, 0.9], ['saw', 0.003, 0.35], ['saw', -0.003, 0.35]], vol, attack: 0.05, decay: 0.15, sustain: 0.8, release: 0.16, cut: 1100, sweep: 500 });
const stac = (bus, t, d, m, vol) => staccato(bus, t, m, vol, Math.min(0.13, d * 0.6));
const kit = { RATE, rnd, midi, hz, Song, voice, bell, piano, flute, fiddle, strings, choir, brass, bass, organ, cello, clarinet, accordion, lowpad, celesta, drum, shaker, snare, tambourine,
  string, upright, clack, toll, air, cymbal, swell, staccato, pipes, master, list, part, tri, form, lead, pick, harpNote, harpsichord, xylo, keys, horn, stac };
for (const f of ['rooms', 'bosses', 'screens']) { const file = path.join(__dirname, `make_score_${f}.js`); if (fs.existsSync(file)) Object.assign(tracks, require(file)(kit)); }

const wanted = process.argv.slice(3);
for (const [name, make] of Object.entries(tracks)) if (!wanted.length || wanted.includes(name)) make();
