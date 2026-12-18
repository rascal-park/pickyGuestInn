// Composes the game's chiptune music and sound effects and writes them as WAV files.
// Usage: node tools/audio/make_audio.js   (writes assets/production/audio/*.wav)
// Everything is synthesized here, so there are no outside samples or licences.
'use strict';
const fs = require('fs');
const path = require('path');

const RATE = 22050;
const OUT = path.join(__dirname, '..', '..', 'assets', 'production', 'audio');
fs.mkdirSync(OUT, { recursive: true });

// ---------- tiny synth ----------

let seed = 12345;
const rnd = () => ((seed = (seed * 1103515245 + 12345) & 0x7fffffff) / 0x7fffffff);
const midi = (name) => {
  const m = /^([A-G])(#|b)?(-?\d)$/.exec(name);
  const base = { C: 0, D: 2, E: 4, F: 5, G: 7, A: 9, B: 11 }[m[1]];
  return base + (m[2] === '#' ? 1 : m[2] === 'b' ? -1 : 0) + (Number(m[3]) + 1) * 12;
};
const hz = (n) => 440 * Math.pow(2, ((typeof n === 'string' ? midi(n) : n) - 69) / 12);

function polyBlep(t, dt) {
  if (t < dt) { t /= dt; return t + t - t * t - 1; }
  if (t > 1 - dt) { t = (t - 1) / dt; return t * t + t + t + 1; }
  return 0;
}

/** One voice: wave shape with pitch function, envelope and optional vibrato, mixed into buf. */
function tone(buf, start, dur, opt) {
  const { wave = 'square', duty = 0.5, vol = 0.3, attack = 0.005, decay = 0.1, sustain = 0.6,
    release = 0.06, vibrato = 0, freq, pitch, lowpass = 0 } = opt;
  const total = dur + release;
  const n = Math.floor(total * RATE);
  const s0 = Math.floor(start * RATE);
  let phase = 0, lp = 0, noiseHold = 0, noiseVal = 0;
  const a = lowpass ? 1 - Math.exp(-2 * Math.PI * lowpass / RATE) : 1;
  for (let i = 0; i < n; i++) {
    const t = i / RATE;
    let f = pitch ? pitch(t) : freq;
    if (vibrato && t > 0.12) f *= 1 + vibrato * Math.sin(2 * Math.PI * 5.5 * t);
    const dt = f / RATE;
    phase += dt;
    if (phase >= 1) phase -= 1;
    let v;
    switch (wave) {
      case 'square': {
        v = phase < duty ? 1 : -1;
        v += polyBlep(phase, dt);
        v -= polyBlep((phase - duty + 1) % 1, dt);
        break;
      }
      case 'triangle': v = 1 - 4 * Math.abs(phase - 0.5); break;
      case 'sine': v = Math.sin(2 * Math.PI * phase); break;
      case 'saw': v = 2 * phase - 1 - polyBlep(phase, dt); break;
      case 'noise': {
        noiseHold += f / RATE;
        if (noiseHold >= 1 || f >= RATE) { noiseHold %= 1; noiseVal = rnd() * 2 - 1; }
        v = noiseVal;
        break;
      }
      default: v = 0;
    }
    let env;
    if (t < attack) env = t / attack;
    else if (t < attack + decay) env = 1 - (1 - sustain) * ((t - attack) / decay);
    else env = sustain;
    if (t > dur) env *= Math.max(0, 1 - (t - dur) / release);
    if (opt.env) env *= opt.env(t);
    lp += a * (v - lp);
    const k = s0 + i;
    if (k >= 0 && k < buf.length) buf[k] += (lowpass ? lp : v) * env * vol;
  }
}

function echo(buf, delay, feedback, wet) {
  const d = Math.floor(delay * RATE);
  const out = Float32Array.from(buf);
  const line = new Float32Array(buf.length);
  for (let i = d; i < buf.length; i++) {
    line[i] = buf[i - d] + line[i - d] * feedback;
    out[i] += line[i] * wet;
  }
  return out;
}

function lowpass(buf, cutoff) {
  const a = 1 - Math.exp(-2 * Math.PI * cutoff / RATE);
  let y = 0;
  for (let i = 0; i < buf.length; i++) { y += a * (buf[i] - y); buf[i] = y; }
  return buf;
}

function writeWav(name, buf, peak = 0.89) {
  let max = 0;
  for (const v of buf) max = Math.max(max, Math.abs(v));
  const gain = max > 0 ? peak / max : 1;
  const data = Buffer.alloc(buf.length * 2);
  for (let i = 0; i < buf.length; i++) {
    const v = Math.tanh(buf[i] * gain * 1.1) / Math.tanh(1.1);
    data.writeInt16LE(Math.max(-32767, Math.min(32767, Math.round(v * 32767))), i * 2);
  }
  const head = Buffer.alloc(44);
  head.write('RIFF', 0); head.writeUInt32LE(36 + data.length, 4); head.write('WAVE', 8);
  head.write('fmt ', 12); head.writeUInt32LE(16, 16); head.writeUInt16LE(1, 20); head.writeUInt16LE(1, 22);
  head.writeUInt32LE(RATE, 24); head.writeUInt32LE(RATE * 2, 28); head.writeUInt16LE(2, 32); head.writeUInt16LE(16, 34);
  head.write('data', 36); head.writeUInt32LE(data.length, 40);
  fs.writeFileSync(path.join(OUT, name + '.wav'), Buffer.concat([head, data]));
  console.log(name, (buf.length / RATE).toFixed(2) + 's');
}

const sfx = (seconds, draw, peak) => {
  const buf = new Float32Array(Math.ceil(seconds * RATE));
  draw(buf);
  return buf;
};

// ---------- sound effects: every fighting guest has a voice ----------

const effects = {
  // Frost giant: a heavy thud with ice shards ringing after it.
  sfx_giant: () => sfx(0.55, (b) => {
    tone(b, 0, 0.16, { wave: 'square', duty: 0.5, vol: 0.5, pitch: (t) => 110 * Math.pow(0.35, t / 0.16), decay: 0.14, sustain: 0.2, lowpass: 900 });
    tone(b, 0, 0.12, { wave: 'noise', freq: 4000, vol: 0.35, decay: 0.1, sustain: 0, lowpass: 1500 });
    ['E6', 'B6', 'G#6', 'E7'].forEach((n, i) => tone(b, 0.05 + i * 0.045, 0.05, { wave: 'triangle', freq: hz(n), vol: 0.16, decay: 0.2, sustain: 0.15, release: 0.2 }));
  }),
  // Baby dragon: a roaring whoosh with crackles.
  sfx_dragon: () => sfx(0.6, (b) => {
    tone(b, 0, 0.45, { wave: 'noise', pitch: (t) => 9000 - t * 12000, vol: 0.45, attack: 0.03, decay: 0.3, sustain: 0.3, lowpass: 2200 });
    tone(b, 0, 0.4, { wave: 'saw', pitch: (t) => 140 - t * 80, vol: 0.18, attack: 0.02, decay: 0.3, sustain: 0.2, lowpass: 700 });
    for (let i = 0; i < 9; i++) tone(b, 0.05 + rnd() * 0.4, 0.008, { wave: 'noise', freq: 11000, vol: 0.3, decay: 0.01, sustain: 0, release: 0.01 });
  }),
  // Hunter: a bowstring twang and an arrow whistle.
  sfx_hunt: () => sfx(0.3, (b) => {
    tone(b, 0, 0.1, { wave: 'triangle', pitch: (t) => 330 * (1 - t * 1.2) * (1 + 0.04 * Math.sin(t * 2 * Math.PI * 40)), vol: 0.45, decay: 0.1, sustain: 0, release: 0.05 });
    tone(b, 0.03, 0.12, { wave: 'noise', pitch: (t) => 3000 + t * 30000, vol: 0.18, attack: 0.02, decay: 0.1, sustain: 0, lowpass: 6000 });
  }),
  // Courier: a quick paper flick.
  sfx_courier: () => sfx(0.2, (b) => {
    tone(b, 0, 0.07, { wave: 'sine', pitch: (t) => 1200 + t * 16000, vol: 0.3, decay: 0.07, sustain: 0 });
    tone(b, 0, 0.06, { wave: 'noise', freq: 7000, vol: 0.18, decay: 0.05, sustain: 0, lowpass: 5000 });
  }),
  // Swordsman: a bright clang.
  sfx_sword: () => sfx(0.45, (b) => {
    tone(b, 0, 0.02, { wave: 'noise', freq: 11000, vol: 0.4, decay: 0.02, sustain: 0 });
    tone(b, 0, 0.05, { wave: 'square', duty: 0.25, freq: 1318, vol: 0.18, decay: 0.3, sustain: 0.1, release: 0.25 });
    tone(b, 0, 0.05, { wave: 'square', duty: 0.125, freq: 1865, vol: 0.12, decay: 0.25, sustain: 0.05, release: 0.2 });
    tone(b, 0, 0.05, { wave: 'triangle', freq: 2637, vol: 0.12, decay: 0.35, sustain: 0.05, release: 0.3 });
  }),
  // Witch: a little magic arpeggio with sparkle.
  sfx_witch: () => sfx(0.5, (b) => {
    ['C6', 'Eb6', 'G6', 'Bb6', 'D7'].forEach((n, i) => tone(b, i * 0.04, 0.05, { wave: 'square', duty: 0.25, freq: hz(n), vol: 0.16, decay: 0.08, sustain: 0.4, release: 0.15, vibrato: 0.02 }));
    tone(b, 0, 0.35, { wave: 'sine', pitch: (t) => 300 + 200 * Math.sin(t * 40), vol: 0.12, attack: 0.05, decay: 0.3, sustain: 0.2 });
  }),
  // Ferryman: a splash and a shove.
  sfx_ferry: () => sfx(0.5, (b) => {
    tone(b, 0, 0.3, { wave: 'noise', pitch: (t) => 6000 - t * 14000, vol: 0.4, attack: 0.01, decay: 0.3, sustain: 0.1, lowpass: 2500 });
    tone(b, 0, 0.1, { wave: 'square', pitch: (t) => 160 - t * 600, vol: 0.3, decay: 0.1, sustain: 0, lowpass: 800 });
    for (let i = 0; i < 4; i++) tone(b, 0.12 + i * 0.05, 0.04, { wave: 'sine', pitch: (t) => 500 + i * 120 + t * 4000, vol: 0.12, decay: 0.04, sustain: 0 });
  }),
  // Rabbit's herbs: a soft leafy chime.
  sfx_herb: () => sfx(0.6, (b) => {
    ['G5', 'D6', 'G6'].forEach((n, i) => tone(b, i * 0.07, 0.08, { wave: 'sine', freq: hz(n), vol: 0.22, decay: 0.3, sustain: 0.2, release: 0.25 }));
    tone(b, 0, 0.15, { wave: 'noise', freq: 9000, vol: 0.05, attack: 0.05, decay: 0.1, sustain: 0, lowpass: 7000 });
  }),
  // Bathkeeper's spring: rising bubbles.
  sfx_spring: () => sfx(0.6, (b) => {
    for (let i = 0; i < 6; i++) tone(b, i * 0.07, 0.05, { wave: 'sine', pitch: (t) => 380 + i * 90 + t * 3000, vol: 0.2, decay: 0.05, sustain: 0, release: 0.04 });
  }),
  // Clockmaker: tick, tock and a small bell.
  sfx_tick: () => sfx(0.7, (b) => {
    tone(b, 0, 0.01, { wave: 'noise', freq: 9000, vol: 0.4, decay: 0.01, sustain: 0, release: 0.01, lowpass: 5000 });
    tone(b, 0.16, 0.01, { wave: 'noise', freq: 5000, vol: 0.4, decay: 0.01, sustain: 0, release: 0.01, lowpass: 2500 });
    tone(b, 0.3, 0.05, { wave: 'sine', freq: hz('A6'), vol: 0.25, decay: 0.35, sustain: 0.1, release: 0.3 });
    tone(b, 0.3, 0.05, { wave: 'sine', freq: hz('A6') * 2.76, vol: 0.06, decay: 0.2, sustain: 0, release: 0.1 });
  }),
  // Soup: a warm bubbly slurp.
  sfx_soup: () => sfx(0.6, (b) => {
    for (let i = 0; i < 5; i++) tone(b, i * 0.08, 0.06, { wave: 'sine', pitch: (t) => 220 + i * 30 + t * 1800, vol: 0.25, decay: 0.06, sustain: 0 });
    ['C5', 'E5', 'G5'].forEach((n, i) => tone(b, 0.3 + i * 0.05, 0.06, { wave: 'triangle', freq: hz(n), vol: 0.15, decay: 0.15, sustain: 0.3, release: 0.15 }));
  }),
  // Monster hits on guests.
  sfx_bite_slime: () => sfx(0.3, (b) => {
    tone(b, 0, 0.18, { wave: 'sine', pitch: (t) => (320 - t * 1000) * (1 + 0.15 * Math.sin(t * 2 * Math.PI * 30)), vol: 0.45, decay: 0.18, sustain: 0 });
    tone(b, 0, 0.08, { wave: 'noise', freq: 2000, vol: 0.15, decay: 0.08, sustain: 0, lowpass: 1200 });
  }),
  sfx_bite_imp: () => sfx(0.25, (b) => {
    tone(b, 0, 0.06, { wave: 'noise', freq: 6000, vol: 0.4, decay: 0.06, sustain: 0, lowpass: 3000 });
    tone(b, 0, 0.07, { wave: 'square', duty: 0.25, pitch: (t) => 260 - t * 1200, vol: 0.25, decay: 0.07, sustain: 0 });
  }),
  sfx_bite_moth: () => sfx(0.35, (b) => {
    tone(b, 0, 0.25, { wave: 'noise', freq: 5000, vol: 0.3, attack: 0.03, decay: 0.2, sustain: 0.3, lowpass: 3000, env: (t) => 0.5 + 0.5 * Math.sin(t * 2 * Math.PI * 28) });
    tone(b, 0.02, 0.06, { wave: 'triangle', pitch: (t) => 900 - t * 3000, vol: 0.15, decay: 0.06, sustain: 0 });
  }),
  // A monster falls: a puff of smoke.
  sfx_poof: () => sfx(0.4, (b) => {
    tone(b, 0, 0.25, { wave: 'noise', pitch: (t) => 5000 - t * 14000, vol: 0.4, attack: 0.01, decay: 0.25, sustain: 0, lowpass: 1800 });
    tone(b, 0, 0.08, { wave: 'square', duty: 0.25, pitch: (t) => 700 + t * 4000, vol: 0.15, decay: 0.08, sustain: 0 });
  }),
  // Flow of the night.
  sfx_wave_start: () => sfx(0.8, (b) => {
    [['G4', 0, 0.14], ['C5', 0.16, 0.4]].forEach(([n, s, d]) => {
      tone(b, s, d, { wave: 'square', duty: 0.25, freq: hz(n), vol: 0.22, decay: 0.1, sustain: 0.7, vibrato: 0.01, lowpass: 3500 });
      tone(b, s, d, { wave: 'square', duty: 0.5, freq: hz(n) / 2, vol: 0.12, decay: 0.1, sustain: 0.6, lowpass: 2000 });
    });
  }),
  sfx_wave_clear: () => sfx(0.9, (b) => {
    ['C5', 'E5', 'G5', 'C6'].forEach((n, i) => tone(b, i * 0.08, i === 3 ? 0.35 : 0.07, { wave: 'square', duty: 0.25, freq: hz(n), vol: 0.2, decay: 0.08, sustain: 0.6, lowpass: 4000 }));
  }),
  sfx_victory: () => sfx(2.2, (b) => {
    const lead = [['C5', 0, 0.12], ['E5', 0.13, 0.12], ['G5', 0.26, 0.12], ['C6', 0.39, 0.3], ['A5', 0.72, 0.12], ['B5', 0.85, 0.12], ['C6', 0.98, 0.9]];
    lead.forEach(([n, s, d]) => tone(b, s, d, { wave: 'square', duty: 0.25, freq: hz(n), vol: 0.22, decay: 0.08, sustain: 0.7, vibrato: 0.012, release: 0.15, lowpass: 4500 }));
    [['C4', 0, 0.6], ['F4', 0.72, 0.24], ['G4', 0.98, 0.9]].forEach(([n, s, d]) => tone(b, s, d, { wave: 'triangle', freq: hz(n), vol: 0.35, decay: 0.1, sustain: 0.8 }));
    [['E5', 0.98, 0.9], ['G5', 0.98, 0.9]].forEach(([n, s, d]) => tone(b, s, d, { wave: 'square', duty: 0.125, freq: hz(n), vol: 0.1, decay: 0.2, sustain: 0.6, release: 0.2, lowpass: 3000 }));
  }),
  sfx_defeat: () => sfx(1.8, (b) => {
    [['G4', 0, 0.3], ['Eb4', 0.32, 0.3], ['C4', 0.64, 0.3], ['B3', 0.96, 0.7]].forEach(([n, s, d]) => {
      tone(b, s, d, { wave: 'square', duty: 0.5, freq: hz(n), vol: 0.18, decay: 0.2, sustain: 0.5, vibrato: 0.015, release: 0.2, lowpass: 1800 });
      tone(b, s, d, { wave: 'triangle', freq: hz(n) / 2, vol: 0.25, decay: 0.2, sustain: 0.6, release: 0.2 });
    });
  }),
  // The inn: door bell for a new guest, music box for a farewell, coins for a room.
  sfx_welcome: () => sfx(1.2, (b) => {
    [['E6', 0], ['C6', 0.22]].forEach(([n, s]) => {
      tone(b, s, 0.05, { wave: 'sine', freq: hz(n), vol: 0.3, decay: 0.6, sustain: 0.05, release: 0.4 });
      tone(b, s, 0.05, { wave: 'sine', freq: hz(n) * 2.4, vol: 0.07, decay: 0.3, sustain: 0, release: 0.2 });
    });
  }),
  sfx_farewell: () => sfx(1.6, (b) => {
    ['G5', 'B5', 'D6', 'G6', 'F#6', 'D6'].forEach((n, i) => tone(b, i * 0.13, 0.08, { wave: 'sine', freq: hz(n), vol: 0.22, decay: 0.4, sustain: 0.1, release: 0.4 }));
  }),
  sfx_coin: () => sfx(0.45, (b) => {
    tone(b, 0, 0.06, { wave: 'square', duty: 0.5, freq: hz('B5'), vol: 0.2, decay: 0.05, sustain: 0.8, release: 0.01, lowpass: 5000 });
    tone(b, 0.06, 0.25, { wave: 'square', duty: 0.5, freq: hz('E6'), vol: 0.2, decay: 0.25, sustain: 0.1, release: 0.1, lowpass: 5000 });
  }),
};

for (const [name, make] of Object.entries(effects)) writeWav(name, make());

// ---------- music ----------

const CHORDS = {
  F: ['F', 'A', 'C'], Am: ['A', 'C', 'E'], Bb: ['Bb', 'D', 'F'], Dm: ['D', 'F', 'A'], Gm: ['G', 'Bb', 'D'], C: ['C', 'E', 'G'],
  G: ['G', 'B', 'D'], Em: ['E', 'G', 'B'], D: ['D', 'F#', 'A'], Bm: ['B', 'D', 'F#'], E: ['E', 'G#', 'B'],
};
const at = (note, octave) => midi(note + octave);

/** Renders a loop: melody [[note|'R', beats]...], chords one per bar; returns a seamless buffer. */
function song({ bpm, beatsPerBar, chords, melody, lead, accomp, bass, drums, echoDelay, echoFeedback, echoWet, cutoff }) {
  const beat = 60 / bpm;
  const length = chords.length * beatsPerBar * beat;
  const tail = 2.5;
  const buf = new Float32Array(Math.ceil((length + tail) * RATE));
  let t = 0;
  for (const [note, beats] of melody) {
    if (note !== 'R') tone(buf, t, beats * beat * 0.92, { ...lead, freq: hz(note) });
    t += beats * beat;
  }
  chords.forEach((name, bar) => {
    const start = bar * beatsPerBar * beat;
    const tones = CHORDS[name];
    accomp(buf, start, beat, tones);
    bass(buf, start, beat, tones);
    if (drums) drums(buf, start, beat);
  });
  let mixed = echo(buf, echoDelay, echoFeedback, echoWet);
  if (cutoff) mixed = lowpass(mixed, cutoff);
  // Fold the ringing tail back onto the start so the loop is seamless.
  const n = Math.floor(length * RATE);
  const out = mixed.slice(0, n);
  for (let i = n; i < mixed.length; i++) out[i - n] += mixed[i];
  return out;
}

const parse = (text) => text.trim().split(/\s+/).map((item) => { const [n, b] = item.split(':'); return [n, Number(b)]; });

// Title: a lullaby waltz by the inn's fire, music box over a soft pulse.
writeWav('bgm_title', song({
  bpm: 84, beatsPerBar: 3,
  chords: ['F', 'Am', 'Bb', 'F', 'Dm', 'Gm', 'C', 'C', 'F', 'Am', 'Bb', 'Gm', 'F', 'C', 'F', 'F'],
  melody: parse(`C5:2 A4:1  E5:2 C5:1  D5:1.5 C5:0.5 Bb4:1  A4:3
    F5:2 D5:1  D5:1.5 Bb4:0.5 G4:1  E5:1 D5:1 C5:1  G4:2 R:1
    C5:2 A4:1  E5:2 G5:1  F5:1.5 D5:0.5 Bb4:1  D5:2 Bb4:1
    A4:1 C5:1 F5:1  E5:2 D5:1  F5:3  R:3`),
  lead: { wave: 'triangle', vol: 0.32, attack: 0.004, decay: 0.5, sustain: 0.35, release: 0.3, vibrato: 0.006 },
  accomp: (b, s, beat, c) => {
    const [r, third, fifth] = c;
    [at(r, 4), at(fifth, 4), at(third, 5), at(fifth, 4), at(r, 5), at(fifth, 4)].forEach((m, i) =>
      tone(b, s + i * beat / 2, beat * 0.4, { wave: 'sine', freq: hz(m), vol: 0.09, decay: 0.25, sustain: 0.2, release: 0.2 }));
  },
  bass: (b, s, beat, c) => tone(b, s, beat * 2.6, { wave: 'triangle', freq: hz(at(c[0], 2)), vol: 0.3, decay: 0.8, sustain: 0.4, release: 0.2 }),
  echoDelay: 0.357, echoFeedback: 0.35, echoWet: 0.3, cutoff: 5000,
}));

// Day: a cozy tavern tune, plucked lute and a pulse flute.
writeWav('bgm_day', song({
  bpm: 104, beatsPerBar: 4,
  chords: ['G', 'Em', 'C', 'D', 'G', 'Em', 'Am', 'D', 'C', 'D', 'Bm', 'Em', 'C', 'D', 'G', 'G'],
  melody: parse(`D5:1 B4:0.5 D5:0.5 G5:1 D5:1  E5:1 G5:0.5 E5:0.5 B4:2  C5:1 E5:1 G5:1 E5:1  F#5:1.5 E5:0.5 D5:2
    B4:0.5 C5:0.5 D5:1 G5:1 B5:1  A5:1 G5:0.5 F#5:0.5 E5:2  C5:1 E5:1 A5:1 G5:0.5 F#5:0.5  D5:3 R:1
    E5:1 G5:1 E5:0.5 D5:0.5 C5:1  D5:1 F#5:1 A5:2  B5:1 A5:0.5 F#5:0.5 D5:2  E5:1 G5:1 B5:1 G5:1
    A5:1.5 G5:0.5 E5:1 C5:1  D5:1 E5:0.5 F#5:0.5 A5:2  G5:3 D5:1  G5:2 R:2`),
  lead: { wave: 'square', duty: 0.25, vol: 0.16, attack: 0.02, decay: 0.15, sustain: 0.7, release: 0.08, vibrato: 0.01, lowpass: 3200 },
  accomp: (b, s, beat, c) => {
    const [r, third, fifth] = c;
    [at(r, 3), at(fifth, 3), at(r, 4), at(third, 4), at(fifth, 4), at(third, 4), at(r, 4), at(fifth, 3)].forEach((m, i) =>
      tone(b, s + i * beat / 2, beat * 0.3, { wave: 'square', duty: 0.5, freq: hz(m), vol: 0.07, decay: 0.12, sustain: 0.1, release: 0.06, lowpass: 1800 }));
  },
  bass: (b, s, beat, c) => {
    tone(b, s, beat * 0.9, { wave: 'triangle', freq: hz(at(c[0], 2)), vol: 0.3, decay: 0.3, sustain: 0.5 });
    tone(b, s + beat * 2, beat * 0.9, { wave: 'triangle', freq: hz(at(c[2], 2)), vol: 0.28, decay: 0.3, sustain: 0.5 });
  },
  drums: (b, s, beat) => {
    for (let i = 0; i < 4; i++) tone(b, s + i * beat + beat / 2, 0.02, { wave: 'noise', freq: 9000, vol: 0.05, decay: 0.03, sustain: 0, release: 0.02, lowpass: 8000 });
  },
  echoDelay: 0.288, echoFeedback: 0.25, echoWet: 0.2, cutoff: 6000,
}));

// Night: an adventurous march, still warm; driving bass and soft drums.
writeWav('bgm_night', song({
  bpm: 128, beatsPerBar: 4,
  chords: ['Am', 'F', 'G', 'Em', 'Am', 'F', 'Dm', 'E', 'F', 'G', 'Em', 'Am', 'F', 'G', 'E', 'E'],
  melody: parse(`A4:1 C5:0.5 E5:0.5 A5:1.5 G5:0.5  F5:1 E5:0.5 D5:0.5 C5:2  D5:1 B4:0.5 D5:0.5 G5:1.5 F5:0.5  E5:3 R:1
    A5:1 G5:0.5 A5:0.5 C6:1 B5:0.5 A5:0.5  F5:1.5 G5:0.5 A5:2  D5:1 F5:1 A5:1 G5:0.5 F5:0.5  E5:1 G#5:1 B5:2
    C6:1.5 B5:0.5 A5:1 F5:1  G5:1.5 F5:0.5 E5:1 D5:1  E5:1 G5:1 B5:1 G5:1  A5:3 R:1
    A5:0.5 G5:0.5 F5:1 C5:1 F5:1  G5:0.5 F5:0.5 E5:1 D5:1 B4:1  E5:1.5 F5:0.5 G#5:1 B5:1  E5:2 R:2`),
  lead: { wave: 'square', duty: 0.25, vol: 0.17, attack: 0.01, decay: 0.1, sustain: 0.75, release: 0.06, vibrato: 0.012, lowpass: 3600 },
  accomp: (b, s, beat, c) => {
    const [r, third, fifth] = c;
    for (let i = 0; i < 8; i++) {
      const m = [at(r, 4), at(third, 4), at(fifth, 4), at(third, 4)][i % 4];
      tone(b, s + i * beat / 2, beat * 0.35, { wave: 'square', duty: 0.125, freq: hz(m), vol: 0.06, decay: 0.1, sustain: 0.3, release: 0.04, lowpass: 2500 });
    }
  },
  bass: (b, s, beat, c) => {
    for (let i = 0; i < 8; i++) {
      const m = at(c[0], i % 4 === 3 ? 3 : 2);
      tone(b, s + i * beat / 2, beat * 0.42, { wave: 'triangle', freq: hz(m), vol: 0.32, decay: 0.15, sustain: 0.6, release: 0.03 });
    }
  },
  drums: (b, s, beat) => {
    for (let i = 0; i < 4; i++) {
      const t = s + i * beat;
      if (i % 2 === 0) tone(b, t, 0.08, { wave: 'sine', pitch: (x) => 140 * Math.pow(0.4, x / 0.08), vol: 0.45, decay: 0.08, sustain: 0, release: 0.02 });
      else tone(b, t, 0.08, { wave: 'noise', freq: 7000, vol: 0.18, decay: 0.08, sustain: 0, release: 0.03, lowpass: 4000 });
      tone(b, t + beat / 2, 0.02, { wave: 'noise', freq: 10000, vol: 0.05, decay: 0.02, sustain: 0, release: 0.02, lowpass: 9000 });
    }
  },
  echoDelay: 0.234, echoFeedback: 0.2, echoWet: 0.15, cutoff: 6500,
}));
