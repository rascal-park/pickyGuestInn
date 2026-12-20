// Composes the four BGM tracks (stereo WAV, seamless loops) in a gentle, warm folk-fantasy style:
// plucked guitar/harp, flute, piano, music box, soft strings, light hand percussion, lush reverb.
// Usage: node tools/audio/make_music.js [title|camp|battle|boss]   (writes assets/audio/bgm_*.wav)
// Everything is synthesized here: no samples, no licences.
'use strict';
const fs = require('fs');
const path = require('path');

const RATE = 32000;
const OUT = path.join(__dirname, '..', '..', 'assets', 'audio');
fs.mkdirSync(OUT, { recursive: true });

// ---------- helpers ----------
let seed = 4242;
const rnd = () => ((seed = (seed * 1103515245 + 12345) & 0x7fffffff) / 0x7fffffff);
const midi = (name) => {
  const m = /^([A-G])(#|b)?(-?\d)$/.exec(name);
  if (!m) throw new Error('bad note ' + name);
  const base = { C: 0, D: 2, E: 4, F: 5, G: 7, A: 9, B: 11 }[m[1]];
  return base + (m[2] === '#' ? 1 : m[2] === 'b' ? -1 : 0) + (Number(m[3]) + 1) * 12;
};
const hz = (m) => 440 * Math.pow(2, ((typeof m === 'string' ? midi(m) : m) - 69) / 12);

const CH = {
  C: ['C', 'E', 'G'], D: ['D', 'F#', 'A'], Dm: ['D', 'F', 'A'], Em: ['E', 'G', 'B'], F: ['F', 'A', 'C'],
  G: ['G', 'B', 'D'], Gm: ['G', 'Bb', 'D'], Am: ['A', 'C', 'E'], A: ['A', 'C#', 'E'], Bb: ['Bb', 'D', 'F'], B: ['B', 'D#', 'F#'],
};
const pc = (n) => midi(n + '4') % 12;
/** Chord as ascending midi notes, the root at `octave`. */
function voicing(name, octave) {
  const [r, t, f] = CH[name];
  const root = midi(r + octave);
  const up = (from, note) => { let m = from + 1; while (m % 12 !== pc(note)) m++; return m; };
  const third = up(root, t), fifth = up(third, f);
  return [root, third, fifth];
}
const parse = (text) => text.trim().split(/\s+/).map((x) => { const [n, b] = x.split(':'); return [n, Number(b)]; });

/** A song: mono buses per instrument, panned, reverbed and folded into a seamless loop at the end. */
class Song {
  constructor(bars, bpm, beatsPerBar = 4) {
    this.beat = 60 / bpm; this.bars = bars; this.bpb = beatsPerBar;
    this.length = bars * beatsPerBar * this.beat;
    this.tail = 5;
    this.n = Math.ceil((this.length + this.tail) * RATE);
    this.buses = [];
  }
  bus(pan, gain = 1) { const b = { pan, gain, data: new Float32Array(this.n) }; this.buses.push(b); return b.data; }
  at(bar, beat = 0) { return (bar * this.bpb + beat) * this.beat; }
  /** Melody text over all bars as [start s, length s, note]; verifies it fills the meter exactly. */
  melody(text) {
    const events = []; let t = 0;
    for (const [n, b] of parse(text)) { if (n !== 'R') events.push([t * this.beat, b * this.beat, n]); t += b; }
    if (Math.abs(t - this.bars * this.bpb) > 1e-6) throw new Error(`melody has ${t} beats, expected ${this.bars * this.bpb}`);
    return events;
  }
  render(name, { reverb = 0.3, room = 1, peak = 0.88 }) {
    const L = new Float32Array(this.n), R = new Float32Array(this.n);
    for (const b of this.buses) {
      const a = (b.pan + 1) * Math.PI / 4, gl = Math.cos(a) * b.gain, gr = Math.sin(a) * b.gain;
      for (let i = 0; i < this.n; i++) { L[i] += b.data[i] * gl; R[i] += b.data[i] * gr; }
    }
    const [wl, wr] = reverbStereo(L, R, room);
    for (let i = 0; i < this.n; i++) { L[i] += wl[i] * reverb; R[i] += wr[i] * reverb; }
    const len = Math.floor(this.length * RATE);
    const outL = L.slice(0, len), outR = R.slice(0, len);
    // The ringing tail wraps onto the start, so the loop has no cut and no click.
    for (let i = len; i < this.n; i++) { outL[i - len] += L[i]; outR[i - len] += R[i]; }
    let max = 0;
    for (let i = 0; i < len; i++) max = Math.max(max, Math.abs(outL[i]), Math.abs(outR[i]));
    const gain = peak / max;
    const data = Buffer.alloc(len * 4);
    for (let i = 0; i < len; i++) {
      const l = Math.tanh(outL[i] * gain * 1.15) / Math.tanh(1.15), r = Math.tanh(outR[i] * gain * 1.15) / Math.tanh(1.15);
      data.writeInt16LE(Math.round(Math.max(-1, Math.min(1, l)) * 32767), i * 4);
      data.writeInt16LE(Math.round(Math.max(-1, Math.min(1, r)) * 32767), i * 4 + 2);
    }
    const head = Buffer.alloc(44);
    head.write('RIFF', 0); head.writeUInt32LE(36 + data.length, 4); head.write('WAVE', 8);
    head.write('fmt ', 12); head.writeUInt32LE(16, 16); head.writeUInt16LE(1, 20); head.writeUInt16LE(2, 22);
    head.writeUInt32LE(RATE, 24); head.writeUInt32LE(RATE * 4, 28); head.writeUInt16LE(4, 32); head.writeUInt16LE(16, 34);
    head.write('data', 36); head.writeUInt32LE(data.length, 40);
    fs.writeFileSync(path.join(OUT, name + '.wav'), Buffer.concat([head, data]));
    console.log(name, this.length.toFixed(1) + 's', (data.length / 1048576).toFixed(1) + 'MB');
  }
}

/** Freeverb-like stereo reverb returning only the wet signal. */
function reverbStereo(L, R, room) {
  const combs = (delays, input) => {
    const out = new Float32Array(input.length);
    for (const ms of delays) {
      const d = Math.floor(ms * room * RATE / 1000);
      const line = new Float32Array(d); let idx = 0, damp = 0;
      for (let i = 0; i < input.length; i++) {
        const y = line[idx];
        damp += 0.35 * (y - damp);
        line[idx] = input[i] + damp * 0.84;
        idx = (idx + 1) % d;
        out[i] += y * 0.25;
      }
    }
    return out;
  };
  const allpass = (buf, ms, g) => {
    const d = Math.floor(ms * RATE / 1000), line = new Float32Array(d); let idx = 0;
    for (let i = 0; i < buf.length; i++) {
      const z = line[idx], v = buf[i] + z * g;
      line[idx] = v; buf[i] = z - v * g; idx = (idx + 1) % d;
    }
    return buf;
  };
  let wl = combs([29.7, 37.1, 41.1, 43.7, 53.3], L), wr = combs([30.9, 38.3, 42.7, 46.1, 55.1], R);
  for (const [ms, g] of [[5.0, 0.5], [1.7, 0.5]]) { wl = allpass(wl, ms, g); wr = allpass(wr, ms * 1.07, g); }
  return [wl, wr];
}

// ---------- instruments (each adds to a mono bus) ----------
function blep(t, dt) {
  if (t < dt) { t /= dt; return t + t - t * t - 1; }
  if (t > 1 - dt) { t = (t - 1) / dt; return t * t + t + t + 1; }
  return 0;
}

/** Karplus-Strong plucked string: nylon guitar / harp. */
function pluck(bus, t0, m, vol, { life = 2.2, bright = 0.5, decay = 0.997 } = {}) {
  const f = hz(m), N = Math.max(2, Math.round(RATE / f));
  const line = new Float32Array(N);
  let prev = 0;
  for (let i = 0; i < N; i++) { const x = rnd() * 2 - 1; prev += bright * (x - prev); line[i] = prev * 2.2; }
  const s0 = Math.floor((t0 + (rnd() - 0.5) * 0.006) * RATE), n = Math.floor(life * RATE);
  let idx = 0, last = 0;
  for (let i = 0; i < n; i++) {
    const cur = line[idx], nxt = line[(idx + 1) % N];
    const y = 0.5 * (cur + nxt) * decay;
    line[idx] = y; idx = (idx + 1) % N;
    last += 0.55 * (cur - last);
    const fade = i > n - 2000 ? (n - i) / 2000 : 1;
    if (s0 + i >= 0 && s0 + i < bus.length) bus[s0 + i] += last * vol * fade;
  }
}

/** Additive bell / music box / celesta. */
function bell(bus, t0, m, vol, { life = 2.2, ratios = [1, 2.76, 5.4], gains = [1, 0.28, 0.1] } = {}) {
  const f = hz(m), s0 = Math.floor(t0 * RATE), n = Math.floor(life * RATE);
  for (let k = 0; k < ratios.length; k++) {
    if (f * ratios[k] > RATE * 0.45) continue;
    const w = 2 * Math.PI * f * ratios[k] / RATE, tau = life / (3 + k * 1.6);
    for (let i = 0; i < n; i++) {
      const t = i / RATE, env = Math.exp(-t / tau) * Math.min(1, t / 0.002);
      if (s0 + i < bus.length) bus[s0 + i] += Math.sin(w * i) * env * gains[k] * vol;
    }
  }
}

/** Soft felt piano: harmonic partials with decay, a touch of detune for warmth. */
function piano(bus, t0, m, vol, dur = 1.5) {
  const f = hz(m), s0 = Math.floor(t0 * RATE), n = Math.floor((dur + 0.6) * RATE);
  const parts = [[1, 1, 1.9], [2, 0.42, 1.2], [3, 0.2, 0.8], [4, 0.1, 0.5], [5, 0.04, 0.35]];
  for (const [r, g, tau] of parts) {
    if (f * r > RATE * 0.45) continue;
    for (const det of [1, 1.0016]) {
      const w = 2 * Math.PI * f * r * det / RATE;
      for (let i = 0; i < n; i++) {
        const t = i / RATE;
        const rel = t > dur ? Math.max(0, 1 - (t - dur) / 0.5) : 1;
        if (rel === 0) break;
        if (s0 + i < bus.length) bus[s0 + i] += Math.sin(w * i) * g * Math.exp(-t / tau) * Math.min(1, t / 0.004) * rel * vol * 0.5;
      }
    }
  }
}

/** Generic subtractive voice: detuned oscillators, ADSR, delayed vibrato, two-pole lowpass with optional sweep. */
function voice(bus, t0, dur, f, o) {
  const { waves = [['saw', 0]], vol = 0.2, attack = 0.05, decay = 0.2, sustain = 0.8, release = 0.2,
    vib = 0, vibRate = 5.2, vibDelay = 0.25, cut = 2000, sweep = 0, breath = 0 } = o;
  const s0 = Math.floor(t0 * RATE), n = Math.floor((dur + release) * RATE);
  const ph = waves.map(() => rnd());
  let a1 = 0, a2 = 0, nz = 0;
  for (let i = 0; i < n; i++) {
    const t = i / RATE;
    const vr = vib * Math.min(1, Math.max(0, (t - vibDelay) / 0.4)) * Math.sin(2 * Math.PI * vibRate * t);
    let env = t < attack ? t / attack : t < attack + decay ? 1 - (1 - sustain) * (t - attack) / decay : sustain;
    if (t > dur) env *= Math.max(0, 1 - (t - dur) / release);
    let v = 0;
    for (let k = 0; k < waves.length; k++) {
      const [type, det, g = 1] = waves[k];
      const dt = f * (1 + det + vr) / RATE;
      ph[k] = (ph[k] + dt) % 1;
      const p = ph[k];
      if (type === 'saw') v += (2 * p - 1 - blep(p, dt)) * g;
      else if (type === 'sine') v += Math.sin(2 * Math.PI * p) * g;
      else if (type === 'tri') v += (1 - 4 * Math.abs(p - 0.5)) * g;
    }
    v /= waves.length;
    if (breath) { nz += 0.3 * ((rnd() * 2 - 1) - nz); v += nz * breath * Math.min(1, t / 0.05); }
    const c = cut + sweep * env;
    const a = 1 - Math.exp(-2 * Math.PI * Math.min(c, RATE * 0.45) / RATE);
    a1 += a * (v - a1); a2 += a * (a1 - a2);
    if (s0 + i < bus.length) bus[s0 + i] += a2 * env * vol;
  }
}

const flute = (bus, t, d, m, vol = 0.22) => voice(bus, t, d * 0.97, hz(m), {
  waves: [['sine', 0, 1], ['sine', 0.0003, 0.3], ['tri', 0, 0.14]], vol: vol * 1.6, attack: 0.07, decay: 0.2, sustain: 0.85, release: 0.22,
  vib: 0.006, vibDelay: 0.3, cut: 3800, breath: 0.05,
});
const fiddle = (bus, t, d, m, vol = 0.2) => voice(bus, t, d * 0.95, hz(m), {
  waves: [['saw', -0.004], ['saw', 0.004], ['saw', 0, 0.8]], vol, attack: 0.06, decay: 0.15, sustain: 0.85, release: 0.15,
  vib: 0.009, vibRate: 5.6, vibDelay: 0.15, cut: 1700, sweep: 1500,
});
const strings = (bus, t, d, m, vol = 0.07) => voice(bus, t, d, hz(m), {
  waves: [['saw', -0.006], ['saw', 0.006], ['saw', 0.0015]], vol, attack: 0.9, decay: 0.4, sustain: 0.85, release: 0.9, vib: 0.003, vibDelay: 0.8, cut: 1300,
});
const choir = (bus, t, d, m, vol = 0.07) => voice(bus, t, d, hz(m), {
  waves: [['saw', -0.005], ['saw', 0.005], ['tri', 0, 0.8]], vol, attack: 0.7, decay: 0.4, sustain: 0.85, release: 0.8,
  vib: 0.005, vibDelay: 0.5, cut: 1000, sweep: 250,
});
const brass = (bus, t, d, m, vol = 0.2) => voice(bus, t, d * 0.96, hz(m), {
  waves: [['saw', -0.002], ['saw', 0.002]], vol, attack: 0.09, decay: 0.2, sustain: 0.75, release: 0.18,
  vib: 0.005, vibDelay: 0.3, cut: 700, sweep: 2600,
});
const bass = (bus, t, d, m, vol = 0.3) => voice(bus, t, d, hz(m), {
  waves: [['sine', 0, 1], ['tri', 0, 0.35]], vol, attack: 0.02, decay: 0.3, sustain: 0.6, release: 0.18, cut: 600,
});

// percussion
function drum(bus, t0, vol, f = 90, tau = 0.22, thump = 0.4) {
  const s0 = Math.floor(t0 * RATE), n = Math.floor(tau * 5 * RATE);
  let ph = 0, nz = 0;
  for (let i = 0; i < n; i++) {
    const t = i / RATE;
    ph += (f * (1 + 0.9 * Math.exp(-t / 0.03))) / RATE;
    nz += 0.12 * ((rnd() * 2 - 1) - nz);
    const v = Math.sin(2 * Math.PI * ph) * Math.exp(-t / tau) + nz * thump * Math.exp(-t / 0.02);
    if (s0 + i < bus.length) bus[s0 + i] += v * vol;
  }
}
function shaker(bus, t0, vol, len = 0.07) {
  const s0 = Math.floor(t0 * RATE), n = Math.floor(len * 3 * RATE);
  let lp = 0, prev = 0;
  for (let i = 0; i < n; i++) {
    const x = rnd() * 2 - 1; lp += 0.6 * (x - lp);
    const hp = lp - prev; prev = lp;
    const t = i / RATE, env = Math.min(1, t / 0.012) * Math.exp(-t / len);
    if (s0 + i < bus.length) bus[s0 + i] += hp * env * vol;
  }
}
function tambourine(bus, t0, vol) {
  shaker(bus, t0, vol, 0.09);
  bell(bus, t0, 'C7', vol * 0.04, { life: 0.3, ratios: [1, 1.51, 2.2], gains: [1, 0.6, 0.4] });
}
function snare(bus, t0, vol) {
  const s0 = Math.floor(t0 * RATE), n = Math.floor(0.4 * RATE);
  let lp = 0;
  for (let i = 0; i < n; i++) {
    const x = rnd() * 2 - 1; lp += 0.45 * (x - lp);
    const t = i / RATE;
    if (s0 + i < bus.length) bus[s0 + i] += (lp * Math.exp(-t / 0.08) + Math.sin(2 * Math.PI * 190 * t) * Math.exp(-t / 0.05) * 0.4) * vol;
  }
}

/** Nylon-guitar arpeggio of a chord; `pattern` indexes into [root, 5th, 3rd+8ve, root+8ve, 5th+8ve, 3rd+2 8ve, root-8ve]. */
function arpeggio(bus, s, beat, name, pattern, vol, octave = 3, step = 0.5, opt) {
  const [r, t, f] = voicing(name, octave);
  const pool = [r, f, t + 12, r + 12, f + 12, t + 24, r - 12];
  pattern.forEach((p, i) => { if (p >= 0) pluck(bus, s + i * step * beat, pool[p], vol * (i % 4 === 0 ? 1.15 : 0.85), opt); });
}
const padChord = (inst, bus, s, dur, name, octave, vol) => voicing(name, octave).forEach((m) => inst(bus, s, dur, m, vol));

// ---------- the four tracks ----------
const tracks = {};

// Title / main: G major, 76 BPM, 16 bars (about 50 s). A quiet inn at night: guitar arpeggios, flute, music box.
tracks.title = () => {
  const S = new Song(16, 76);
  const guitar = S.bus(-0.25), harp = S.bus(0.3), fl = S.bus(0.15), box = S.bus(0.35), pad = S.bus(0), bs = S.bus(-0.05), perc = S.bus(0.2);
  const chords = ['G', 'D', 'Em', 'C', 'G', 'D', 'Am', 'D', 'C', 'G', 'Am', 'D', 'Em', 'C', 'G', 'D'];
  const mel = S.melody(`B4:1 D5:1.5 B4:0.5 G4:1  A4:2 F#4:1 A4:1  G4:1 B4:1 E5:2  D5:1.5 C5:0.5 B4:1 G4:1
    B4:1 D5:1.5 G5:0.5 F#5:1  E5:2 D5:1 A4:1  C5:1 E5:1 D5:1 C5:1  B4:3 R:1
    E5:1 G5:1.5 E5:0.5 D5:1  B4:1.5 D5:0.5 G5:2  E5:1.5 D5:0.5 C5:1 A4:1  D5:2 F#5:1 A5:1
    G5:1.5 F#5:0.5 E5:1 B4:1  C5:1 E5:1 G5:1 E5:1  D5:1.5 B4:0.5 G4:2  F#4:1 A4:1 D5:1 R:1`);
  const patterns = [[0, 1, 2, 4, 3, 4, 2, 1], [0, 2, 1, 3, 1, 4, 2, 1]];
  chords.forEach((c, bar) => {
    const s = S.at(bar), b = S.beat;
    arpeggio(guitar, s, b, c, patterns[bar % 2], 0.26, 3, 0.5, { life: 2.4, bright: 0.45 });
    bass(bs, s, b * 3.6, voicing(c, 2)[0], 0.3);
    if (bar >= 4) padChord(strings, pad, s, b * 4, c, 3, 0.06);
    if (bar >= 8 && bar < 12) padChord(choir, pad, s, b * 4, c, 4, 0.025);
    if (bar >= 4) {
      for (let k = 0; k < 4; k++) shaker(perc, s + b * (k + 0.5), 0.05);
      drum(perc, s, 0.35, 70, 0.3, 0.2);
      if (bar % 2) drum(perc, s + b * 2.5, 0.2, 80, 0.2, 0.1);
    }
    // A harp answer rising above the arpeggio in the keyhole bars.
    if (bar >= 8 && bar < 12) arpeggio(harp, s + b * 0.25, b, c, [3, 4, 5, 4], 0.14, 3, 1, { life: 2.8, bright: 0.7 });
  });
  for (const [t, d, n] of mel) {
    const bar = Math.floor(t / (S.beat * 4));
    if (bar >= 8 && bar < 12) { bell(box, t, midi(n), 0.16, { life: 2.4 }); flute(fl, t, d, n, 0.09); } else flute(fl, t, d, n, 0.22);
    if (bar >= 12) bell(box, t, midi(n) + 12, 0.05, { life: 1.8 });
  }
  S.render('bgm_title', { reverb: 0.42, room: 1.15 });
};

// Camp: F major, 60 BPM, 12 bars (48 s). The quiet room between nights: soft piano, music box, warm pad.
tracks.camp = () => {
  const S = new Song(12, 60);
  const pn = S.bus(-0.15), box = S.bus(0.3), fl = S.bus(0.2), pad = S.bus(0), bs = S.bus(0);
  const chords = ['F', 'Dm', 'Bb', 'C', 'F', 'Am', 'Bb', 'C', 'Dm', 'Bb', 'F', 'C'];
  const mel = S.melody(`A4:2 C5:1 A4:1  D5:2 C5:1 A4:1  Bb4:1 D5:2 F5:1  E5:3 R:1
    A4:1 C5:1 F5:2  E5:2 C5:1 E5:1  D5:1.5 C5:0.5 Bb4:2  G4:2 C5:1 D5:1
    F5:2 E5:1 D5:1  D5:1 F5:1 D5:1 Bb4:1  C5:2 A4:1 F4:1  G4:3 R:1`);
  chords.forEach((c, bar) => {
    const s = S.at(bar), b = S.beat;
    const [r, t, f] = voicing(c, 3);
    [[0, r], [0.75, f], [1.5, t + 12], [2.25, f + 12], [3, t + 12]].forEach(([beat, m], i) => piano(pn, s + beat * b, m, i === 0 ? 0.28 : 0.2, 1.8));
    piano(pn, s, r - 12, 0.3, 3.5);
    padChord(strings, pad, s, b * 4, c, 3, 0.045);
    bass(bs, s, b * 3.5, r - 12, 0.18);
  });
  for (const [t, d, n] of mel) {
    const bar = Math.floor(t / (S.beat * 4));
    if (bar % 4 >= 2) bell(box, t, midi(n) + 12, 0.07, { life: 2.6 }); else flute(fl, t, d, n, 0.12);
  }
  S.render('bgm_camp', { reverb: 0.5, room: 1.3, peak: 0.8 });
};

// Battle: D minor, 124 BPM, 16 bars (about 31 s). A folk-adventure run: strummed guitar, fiddle, hand drums, strings.
tracks.battle = () => {
  const S = new Song(16, 124);
  const guitar = S.bus(-0.3), fd = S.bus(0.2), fl = S.bus(0.4), pad = S.bus(0), bs = S.bus(-0.05), perc = S.bus(0.1);
  const chords = ['Dm', 'Bb', 'F', 'C', 'Dm', 'Bb', 'Gm', 'A', 'Dm', 'Bb', 'F', 'C', 'Bb', 'Gm', 'A', 'A'];
  const mel = S.melody(`A4:0.5 D5:0.5 F5:1 A5:1.5 G5:0.5  D5:1 F5:1 G5:1 F5:1  A5:1.5 G5:0.5 F5:1 C5:1  E5:1 G5:1 C6:1.5 B5:0.5
    A5:1 F5:0.5 A5:0.5 D6:2  D6:1 C6:0.5 Bb5:0.5 A5:1 F5:1  G5:1 Bb5:1 D6:1 Bb5:1  C#6:1.5 A5:0.5 E5:2
    D5:1 F5:1 A5:1 D6:1  D6:1.5 C6:0.5 Bb5:1 A5:1  A5:1 C6:1 F6:1.5 E6:0.5  D6:1 C6:1 G5:1 E5:1
    Bb5:1 D6:1 F6:2  Bb5:1 D6:1 C6:1 Bb5:1  A5:1 C#6:1 E6:2  D6:1 C#6:1 A5:2`);
  chords.forEach((c, bar) => {
    const s = S.at(bar), b = S.beat;
    const [r, t, f] = voicing(c, 3);
    // Strum on beats 1 and 3, soft off-beat picks on the "and" of 2 and 4.
    [0, 2].forEach((bt, k) => [r, f, t + 12, f + 12].forEach((m, i) => pluck(guitar, s + bt * b + i * 0.012, m, k ? 0.2 : 0.26, { life: 1.2, bright: 0.55, decay: 0.995 })));
    [1.5, 3.5].forEach((bt) => [t + 12, f + 12].forEach((m, i) => pluck(guitar, s + bt * b + i * 0.01, m, 0.14, { life: 0.9, bright: 0.6, decay: 0.994 })));
    // Bass pizzicato: root, root, fifth, root.
    [[0, r - 12], [1, r - 12], [2, f - 12], [3, r - 12], [3.5, r]].forEach(([bt, m]) => pluck(bs, s + bt * b, m, 0.55, { life: 0.8, bright: 0.25, decay: 0.993 }));
    padChord(strings, pad, s, b * 4, c, 3, bar >= 4 ? 0.05 : 0.03);
    // Frame drum on 1, 3 and the "and" of 2; tambourine on 2 and 4; faint shaker sixteenths.
    drum(perc, s, 0.4, 85, 0.18, 0.3); drum(perc, s + b * 2, 0.32, 85, 0.16, 0.3); drum(perc, s + b * 1.5, 0.2, 100, 0.12, 0.2);
    tambourine(perc, s + b, 0.1); tambourine(perc, s + b * 3, 0.12);
    for (let k = 0; k < 8; k++) shaker(perc, s + k * b / 2 + b / 4, 0.035, 0.04);
    if (bar % 4 === 3) for (let k = 0; k < 4; k++) snare(perc, s + (3 + k * 0.25) * b, 0.07 + k * 0.03);
  });
  for (const [t, d, n] of mel) {
    fiddle(fd, t, d, n, 0.2);
    const bar = Math.floor(t / (S.beat * 4));
    if (bar >= 8) flute(fl, t, d, midi(n), 0.07);
  }
  S.render('bgm_battle', { reverb: 0.26, room: 0.85 });
};

// Boss: E minor, 96 BPM, 16 bars (40 s). Timpani, low strings, a choir pad, a brass theme and tolling bells.
tracks.boss = () => {
  const S = new Song(16, 96);
  const timp = S.bus(0), low = S.bus(-0.2), br = S.bus(0.1), ch = S.bus(0), bl = S.bus(0.35), hi = S.bus(-0.3), perc = S.bus(0.05);
  const chords = ['Em', 'Em', 'C', 'D', 'Em', 'Em', 'Am', 'B', 'C', 'G', 'D', 'Em', 'Am', 'Em', 'B', 'B'];
  const mel = S.melody(`E5:1.5 G5:0.5 B5:2  A5:1 G5:1 E5:2  G5:1.5 E5:0.5 C5:1 E5:1  F#5:1 A5:1 D6:2
    B5:1.5 A5:0.5 G5:1 E5:1  G5:1 B5:1 E6:2  C6:1.5 B5:0.5 A5:1 E5:1  D#5:1 F#5:1 B5:2
    E6:2 D6:1 C6:1  B5:1 D6:1 G6:2  F#6:1.5 E6:0.5 D6:1 A5:1  B5:2 G5:2
    A5:1 C6:1 E6:2  G6:1.5 F#6:0.5 E6:1 B5:1  D#6:1 F#6:1 A5:2  D#6:2 B5:2`);
  chords.forEach((c, bar) => {
    const s = S.at(bar), b = S.beat;
    const [r, t, f] = voicing(c, 2);
    // Timpani: strong on 1, a hit on 3, a pickup; a roll into the last bar of each phrase.
    drum(timp, s, 0.75, 62, 0.5, 0.5); drum(timp, s + b * 2, 0.5, 68, 0.4, 0.4); drum(timp, s + b * 3.5, 0.3, 72, 0.25, 0.3);
    if (bar % 4 === 3) for (let k = 0; k < 6; k++) drum(timp, s + b * (2.5 + k * 0.25), 0.18 + k * 0.05, 70, 0.14, 0.2);
    // Low ostinato: root eighths with a lift to the fifth at the end of the bar.
    for (let k = 0; k < 8; k++) pluck(low, s + k * b / 2, k === 7 ? f : r, k % 2 ? 0.28 : 0.42, { life: 0.5, bright: 0.2, decay: 0.99 });
    padChord(strings, low, s, b * 4, c, 2, 0.06);
    padChord(choir, ch, s, b * 4, c, 3, bar >= 4 ? 0.07 : 0.045);
    // Tolling bell on the first beat of every second bar.
    if (bar % 2 === 0) bell(bl, s, r + 24, 0.16, { life: 3.2, ratios: [1, 2.4, 4.1], gains: [1, 0.35, 0.15] });
    if (bar >= 8) {
      for (let k = 0; k < 4; k++) pluck(hi, s + k * b + b / 2, t + 24, 0.12, { life: 0.8, bright: 0.7 });
      snare(perc, s + b, 0.08); snare(perc, s + b * 3, 0.08);
    }
  });
  for (const [t, d, n] of mel) {
    const bar = Math.floor(t / (S.beat * 4));
    brass(br, t, d, n, bar >= 8 ? 0.22 : 0.17);
    if (bar >= 8) fiddle(hi, t, d, midi(n) + 12, 0.05);
  }
  S.render('bgm_boss', { reverb: 0.34, room: 1.1 });
};

const wanted = process.argv.slice(2);
for (const [name, make] of Object.entries(tracks)) if (!wanted.length || wanted.includes(name)) make();
