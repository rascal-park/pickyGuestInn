// Composes the game's sound effects and writes them as WAV files. Music: see make_music.js.
// Usage: node tools/audio/make_audio.js   (writes assets/audio/*.wav)
// Everything is synthesized here, so there are no outside samples or licences.
'use strict';
const fs = require('fs');
const path = require('path');

const RATE = 22050;
const OUT = path.join(__dirname, '..', '..', 'assets', 'audio');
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

// ---------- sound effects ----------
// Inn flow sounds. Bites, guest attacks and support sounds are all synthesized below.

const effects = {
  // A monster falls: a puff of smoke.
  sfx_poof: () => sfx(0.4, (b) => {
    tone(b, 0, 0.25, { wave: 'noise', pitch: (t) => 5000 - t * 14000, vol: 0.4, attack: 0.01, decay: 0.25, sustain: 0, lowpass: 1800 });
    tone(b, 0, 0.08, { wave: 'square', duty: 0.25, pitch: (t) => 700 + t * 4000, vol: 0.15, decay: 0.08, sustain: 0 });
  }),

  // ===== monster bites =====
  sfx_bite_slime: () => sfx(0.35, (b) => {
    tone(b, 0, 0.2, { wave: 'sine', pitch: (t) => 380 - t * 900, vol: 0.5, decay: 0.2, sustain: 0, release: 0.05 });
    tone(b, 0, 0.12, { wave: 'noise', freq: 2500, vol: 0.2, decay: 0.12, sustain: 0, lowpass: 1200 });
  }),
  sfx_bite_imp: () => sfx(0.3, (b) => {
    tone(b, 0, 0.1, { wave: 'square', duty: 0.25, pitch: (t) => 900 - t * 3500, vol: 0.25, decay: 0.1, sustain: 0, lowpass: 3500 });
    tone(b, 0.07, 0.1, { wave: 'noise', freq: 6000, vol: 0.25, decay: 0.1, sustain: 0, lowpass: 3000 });
  }),
  sfx_bite_moth: () => sfx(0.35, (b) => {
    tone(b, 0, 0.25, { wave: 'noise', freq: 9000, vol: 0.3, attack: 0.08, decay: 0.2, sustain: 0.2, lowpass: 2500, env: (t) => 0.6 + 0.4 * Math.sin(t * 90) });
    tone(b, 0.12, 0.08, { wave: 'triangle', pitch: (t) => 500 + t * 600, vol: 0.2, decay: 0.08, sustain: 0 });
  }),

  // ===== monster families (attack voices) =====
  sfx_foe_bone: () => sfx(0.3, (b) => {
    for (let i = 0; i < 3; i++) tone(b, i * 0.05, 0.05, { wave: 'square', duty: 0.125, freq: 900 + rnd() * 500, vol: 0.2, decay: 0.05, sustain: 0, lowpass: 3000 });
    tone(b, 0, 0.12, { wave: 'noise', freq: 6000, vol: 0.2, decay: 0.12, sustain: 0, lowpass: 3500 });
  }),
  sfx_foe_ghost: () => sfx(0.7, (b) => {
    tone(b, 0, 0.6, { wave: 'sine', pitch: (t) => 520 + Math.sin(t * 20) * 60 - t * 300, vol: 0.2, attack: 0.1, decay: 0.5, sustain: 0.2, vibrato: 0.03 });
    tone(b, 0, 0.5, { wave: 'noise', freq: 5000, vol: 0.1, attack: 0.15, decay: 0.4, sustain: 0.1, lowpass: 1500 });
  }),
  sfx_foe_insect: () => sfx(0.3, (b) => {
    tone(b, 0, 0.2, { wave: 'saw', pitch: (t) => 1400 + t * 800, vol: 0.12, decay: 0.2, sustain: 0.2, lowpass: 3000, env: (t) => 0.5 + 0.5 * Math.sin(t * 160) });
    tone(b, 0.12, 0.06, { wave: 'noise', freq: 7000, vol: 0.25, decay: 0.06, sustain: 0, lowpass: 4000 });
  }),
  sfx_foe_beast: () => sfx(0.45, (b) => {
    tone(b, 0, 0.3, { wave: 'saw', pitch: (t) => 220 - t * 250, vol: 0.25, attack: 0.02, decay: 0.3, sustain: 0.1, lowpass: 900, vibrato: 0.05 });
    tone(b, 0.18, 0.1, { wave: 'noise', freq: 6000, vol: 0.3, decay: 0.1, sustain: 0, lowpass: 3500 });
  }),
  sfx_foe_spore: () => sfx(0.5, (b) => {
    tone(b, 0, 0.4, { wave: 'noise', freq: 5000, vol: 0.2, attack: 0.05, decay: 0.35, sustain: 0.1, lowpass: 1400 });
    for (let i = 0; i < 4; i++) tone(b, 0.05 + i * 0.06, 0.05, { wave: 'sine', freq: 300 + rnd() * 400, vol: 0.12, decay: 0.08, sustain: 0 });
  }),
  sfx_foe_club: () => sfx(0.45, (b) => {
    tone(b, 0, 0.1, { wave: 'noise', freq: 4000, vol: 0.25, attack: 0.04, decay: 0.08, sustain: 0, lowpass: 2500 });
    tone(b, 0.1, 0.3, { wave: 'sine', pitch: (t) => 120 - t * 140, vol: 0.55, decay: 0.3, sustain: 0 });
    tone(b, 0.1, 0.1, { wave: 'noise', freq: 3000, vol: 0.3, decay: 0.1, sustain: 0, lowpass: 1000 });
  }),
  sfx_foe_gear: () => sfx(0.4, (b) => {
    for (let i = 0; i < 4; i++) tone(b, i * 0.05, 0.03, { wave: 'square', duty: 0.5, freq: 1200 + (i % 2) * 400, vol: 0.14, decay: 0.03, sustain: 0, lowpass: 4500 });
    tone(b, 0.2, 0.15, { wave: 'triangle', freq: hz('E6'), vol: 0.2, decay: 0.15, sustain: 0.05, release: 0.1 });
  }),
  sfx_foe_fire: () => sfx(0.7, (b) => {
    tone(b, 0, 0.55, { wave: 'noise', freq: 9000, vol: 0.4, attack: 0.05, decay: 0.45, sustain: 0.2, lowpass: 2200 });
    tone(b, 0, 0.4, { wave: 'saw', pitch: (t) => 180 - t * 80, vol: 0.2, decay: 0.35, sustain: 0.1, lowpass: 600 });
  }),
  sfx_foe_abyss: () => sfx(0.6, (b) => {
    tone(b, 0, 0.5, { wave: 'sine', pitch: (t) => 90 + Math.sin(t * 30) * 20, vol: 0.4, attack: 0.05, decay: 0.45, sustain: 0.2 });
    tone(b, 0.05, 0.4, { wave: 'noise', freq: 3000, vol: 0.15, attack: 0.1, decay: 0.3, sustain: 0, lowpass: 700 });
  }),

  // ===== hits, bosses =====
  sfx_hit_ally: () => sfx(0.25, (b) => {
    tone(b, 0, 0.15, { wave: 'sine', pitch: (t) => 260 - t * 700, vol: 0.4, decay: 0.15, sustain: 0 });
    tone(b, 0, 0.06, { wave: 'noise', freq: 4000, vol: 0.2, decay: 0.06, sustain: 0, lowpass: 2500 });
  }),
  sfx_hit_foe: () => sfx(0.18, (b) => {
    tone(b, 0, 0.08, { wave: 'noise', freq: 5000, vol: 0.25, decay: 0.08, sustain: 0, lowpass: 3000 });
    tone(b, 0, 0.1, { wave: 'square', duty: 0.25, pitch: (t) => 600 - t * 2000, vol: 0.1, decay: 0.1, sustain: 0, lowpass: 2500 });
  }),
  sfx_boss_roar: () => sfx(1.4, (b) => {
    tone(b, 0, 1.1, { wave: 'saw', pitch: (t) => 95 + Math.sin(t * 9) * 10 - t * 15, vol: 0.35, attack: 0.15, decay: 0.9, sustain: 0.3, lowpass: 650, vibrato: 0.03 });
    tone(b, 0, 1.0, { wave: 'noise', freq: 3000, vol: 0.2, attack: 0.2, decay: 0.8, sustain: 0.1, lowpass: 900 });
    tone(b, 0, 0.5, { wave: 'sine', pitch: (t) => 55 - t * 15, vol: 0.5, decay: 0.5, sustain: 0.2 });
  }),
  sfx_phase: () => sfx(1.0, (b) => {
    tone(b, 0, 0.8, { wave: 'saw', pitch: (t) => 80 + t * 220, vol: 0.25, attack: 0.05, decay: 0.7, sustain: 0.3, lowpass: 1200 });
    tone(b, 0.55, 0.4, { wave: 'noise', freq: 4000, vol: 0.35, decay: 0.35, sustain: 0, lowpass: 2000 });
    tone(b, 0.55, 0.4, { wave: 'sine', pitch: (t) => 100 - t * 100, vol: 0.5, decay: 0.4, sustain: 0 });
  }),
  sfx_elite: () => sfx(0.7, (b) => {
    [['A3', 0], ['Eb4', 0.15]].forEach(([n, s]) => tone(b, s, 0.3, { wave: 'square', duty: 0.25, freq: hz(n), vol: 0.2, decay: 0.2, sustain: 0.5, lowpass: 1800 }));
    tone(b, 0.3, 0.3, { wave: 'sine', pitch: (t) => 110 - t * 120, vol: 0.4, decay: 0.3, sustain: 0 });
  }),
  // ===== guest attacks =====
  sfx_sword: () => sfx(0.35, (b) => {
    tone(b, 0, 0.18, { wave: 'noise', freq: 9000, vol: 0.35, attack: 0.03, decay: 0.15, sustain: 0, lowpass: 5000 });
    tone(b, 0.1, 0.2, { wave: 'sine', freq: hz('E6'), vol: 0.12, decay: 0.2, sustain: 0, release: 0.1 });
  }),
  sfx_hunt: () => sfx(0.35, (b) => {
    tone(b, 0, 0.05, { wave: 'noise', freq: 9000, vol: 0.3, decay: 0.05, sustain: 0, lowpass: 2000 });
    tone(b, 0.03, 0.22, { wave: 'saw', pitch: (t) => 1800 - t * 5000, vol: 0.12, decay: 0.2, sustain: 0, lowpass: 3500 });
  }),
  sfx_giant: () => sfx(0.6, (b) => {
    tone(b, 0, 0.35, { wave: 'sine', pitch: (t) => 140 - t * 220, vol: 0.7, decay: 0.35, sustain: 0, release: 0.1 });
    tone(b, 0, 0.2, { wave: 'noise', freq: 4000, vol: 0.4, decay: 0.2, sustain: 0, lowpass: 900 });
  }),
  sfx_dragon: () => sfx(0.8, (b) => {
    tone(b, 0, 0.6, { wave: 'noise', freq: 8000, vol: 0.35, attack: 0.08, decay: 0.5, sustain: 0.2, lowpass: 1800 });
    tone(b, 0, 0.5, { wave: 'saw', pitch: (t) => 110 + t * 60, vol: 0.18, attack: 0.05, decay: 0.4, sustain: 0.2, lowpass: 700 });
  }),
  sfx_ferry: () => sfx(0.6, (b) => {
    tone(b, 0, 0.3, { wave: 'noise', freq: 7000, vol: 0.3, attack: 0.05, decay: 0.3, sustain: 0, lowpass: 1500 });
    tone(b, 0.15, 0.3, { wave: 'sine', pitch: (t) => 300 - t * 250, vol: 0.35, decay: 0.3, sustain: 0 });
  }),
  sfx_courier: () => sfx(0.3, (b) => {
    tone(b, 0, 0.1, { wave: 'noise', freq: 8000, vol: 0.3, decay: 0.1, sustain: 0, lowpass: 4500 });
    tone(b, 0.02, 0.1, { wave: 'square', duty: 0.25, pitch: (t) => 500 + t * 5000, vol: 0.1, decay: 0.1, sustain: 0, lowpass: 3500 });
  }),
  sfx_witch: () => sfx(0.55, (b) => {
    [['E6', 0], ['G6', 0.07], ['B6', 0.14]].forEach(([n, s]) => tone(b, s, 0.1, { wave: 'sine', freq: hz(n), vol: 0.2, decay: 0.3, sustain: 0.05, release: 0.2 }));
    tone(b, 0, 0.35, { wave: 'triangle', pitch: (t) => 300 + t * 900, vol: 0.12, decay: 0.3, sustain: 0, vibrato: 0.04 });
  }),
  // ===== support =====
  sfx_herb: () => sfx(0.6, (b) => {
    ['C5', 'E5', 'G5'].forEach((n, i) => tone(b, i * 0.08, 0.08, { wave: 'sine', freq: hz(n), vol: 0.22, decay: 0.3, sustain: 0.05, release: 0.2 }));
  }),
  sfx_spring: () => sfx(0.8, (b) => {
    for (let i = 0; i < 7; i++) tone(b, i * 0.07, 0.05, { wave: 'sine', freq: 600 + rnd() * 900, vol: 0.14, decay: 0.12, sustain: 0, release: 0.1 });
    tone(b, 0, 0.6, { wave: 'noise', freq: 8000, vol: 0.12, attack: 0.1, decay: 0.4, sustain: 0.3, lowpass: 2500 });
  }),
  sfx_soup: () => sfx(0.7, (b) => {
    for (let i = 0; i < 5; i++) tone(b, i * 0.1, 0.05, { wave: 'sine', pitch: (t) => 250 + t * 1500, vol: 0.2, decay: 0.07, sustain: 0, release: 0.03 });
    tone(b, 0.35, 0.2, { wave: 'triangle', freq: hz('G5'), vol: 0.18, decay: 0.2, sustain: 0.1, release: 0.2 });
  }),
  sfx_tick: () => sfx(0.12, (b) => {
    tone(b, 0, 0.03, { wave: 'square', duty: 0.5, freq: hz('A5'), vol: 0.2, decay: 0.03, sustain: 0.2, release: 0.02, lowpass: 4000 });
  }),

  // ===== flow of the night =====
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

// Boss warnings (docs/game/08): one shape of sound per mark, short enough for the 0.5 s warning at 2x. Kept last so that the noise of the sounds above does not change.
Object.assign(effects, {
  sfx_warn_hit: () => sfx(0.45, (b) => {            // two rising knocks
    tone(b, 0, 0.09, { wave: 'saw', vol: 0.4, pitch: (t) => 170 + t * 500, decay: 0.05, sustain: 0.4, release: 0.05, lowpass: 1500 });
    tone(b, 0.15, 0.16, { wave: 'saw', vol: 0.5, pitch: (t) => 230 + t * 700, decay: 0.08, sustain: 0.4, release: 0.08, lowpass: 1900 });
  }),
  sfx_warn_stop: () => sfx(0.5, (b) => {            // three ticks of a clock
    for (let i = 0; i < 3; i++) tone(b, i * 0.13, 0.02, { wave: 'square', duty: 0.2, vol: 0.4, freq: hz(i === 2 ? 'E6' : 'B5'), decay: 0.02, sustain: 0.2, release: 0.05 });
  }),
  sfx_warn_spawn: () => sfx(0.5, (b) => {           // stone grinding open
    tone(b, 0, 0.36, { wave: 'noise', vol: 0.5, pitch: (t) => 900 + t * 2200, attack: 0.05, decay: 0.2, sustain: 0.6, release: 0.1, lowpass: 900 });
    tone(b, 0, 0.36, { wave: 'triangle', vol: 0.4, pitch: (t) => 70 + t * 40, attack: 0.04, decay: 0.2, sustain: 0.6, release: 0.1 });
  }),
  sfx_warn_shout: () => sfx(0.5, (b) => {           // horn call
    tone(b, 0, 0.12, { wave: 'saw', vol: 0.35, freq: hz('G3'), attack: 0.02, decay: 0.05, sustain: 0.8, release: 0.03, lowpass: 1400 });
    tone(b, 0.14, 0.26, { wave: 'saw', vol: 0.45, freq: hz('D4'), attack: 0.02, decay: 0.1, sustain: 0.8, release: 0.08, vibrato: 0.01, lowpass: 1700 });
  }),
  sfx_warn_break: () => sfx(0.5, (b) => {           // the move snaps
    tone(b, 0, 0.05, { wave: 'noise', vol: 0.7, freq: 9000, decay: 0.03, sustain: 0.3, release: 0.12, lowpass: 5000 });
    tone(b, 0, 0.1, { wave: 'square', vol: 0.35, pitch: (t) => 620 - t * 3200, decay: 0.05, sustain: 0.4, release: 0.05 });
    tone(b, 0.1, 0.2, { wave: 'triangle', vol: 0.4, freq: hz('C6'), decay: 0.1, sustain: 0.3, release: 0.12 });
  }),
});

for (const [name, make] of Object.entries(effects)) writeWav(name, make());

// Music lives in tools/audio/make_music.js (node tools/audio/make_music.js).
