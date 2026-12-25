// Foley toolkit for the effects of the game (docs/art/04_SOUND_PLAN.md), used by make_blows.js and make_monsters.js.
// Casual, but no instruments: short, light and springy noises of wood, steel, glass, fire, water, jelly, bone and throats.
// Nothing holds a pitch one could sing. A `pop` slides more than an octave within a blink, a `growl` is a rough throat.
'use strict';
const fs = require('fs'), path = require('path');
const RATE = 44100, OUT = process.argv[2], TAU = 2 * Math.PI;
if (!OUT) throw new Error('usage: node ' + path.basename(process.argv[1]) + ' <outDir> [name ...]');
let seed = 1;
const rnd = () => { seed = (seed + 0x6d2b79f5) | 0; let t = Math.imul(seed ^ (seed >>> 15), 1 | seed); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
const noise = () => rnd() * 2 - 1, between = (a, b) => a + (b - a) * rnd(), val = (v, t) => (typeof v === 'function' ? v(t) : v);

// ---------- envelopes ----------
const hit = (tau, a = 0.0006) => (t) => Math.min(1, t / a) * Math.exp(-t / tau);
const arc = (len, top) => (t) => { const u = t / len; return u >= 1 ? 0 : u < top ? (u / top) ** 2.2 : (1 - (u - top) / (1 - top)) ** 1.8; };
/** Smooth random movement between 1-depth and 1: air and flames are never steady. */
function gust(rate, depth) { const p = Array.from({ length: 400 }, rnd); return (t) => { const x = t * rate, i = Math.floor(x) % 399, f = x - Math.floor(x), s = f * f * (3 - 2 * f); return 1 - depth * (p[i] * (1 - s) + p[i + 1] * s); }; }

// ---------- materials ----------
/** Noise between `lo` and `hi` Hz (12 dB per octave on both sides); both may move. */
function air(b, t0, dur, lo, hi, vol, env) {
  const s = Math.round(t0 * RATE), n = Math.round(dur * RATE); let l1 = 0, l2 = 0, h1 = 0, h2 = 0;
  for (let i = 0; i < n && s + i < b.length; i++) {
    const t = i / RATE, a = 1 - Math.exp(-TAU * Math.min(val(hi, t), 20000) / RATE), c = 1 - Math.exp(-TAU * Math.max(15, val(lo, t)) / RATE);
    l1 += a * (noise() - l1); l2 += a * (l1 - l2); h1 += c * (l2 - h1); const y = l2 - h1; h2 += c * (y - h2);
    b[s + i] += (y - h2) * env(t) * vol / Math.sqrt(a + 0.02);
  }
}
/** Weight of a blow: a push of air that falls from f0 to f1 within a few cycles, roughened so that it is a thump and not a note. */
function weight(b, t0, f0, f1, tau, vol) {
  const s = Math.round(t0 * RATE), n = Math.round(tau * 6 * RATE); let p = 0, r = 0;
  for (let i = 0; i < n && s + i < b.length; i++) { const t = i / RATE; r += 0.02 * (noise() - r); p += (f1 + (f0 - f1) * Math.exp(-t / (tau * 0.35))) * (1 + r * 3.5) / RATE; b[s + i] += Math.sin(TAU * p) * Math.exp(-((t / tau) ** 1.4)) * Math.min(1, t / 0.0012) * vol; }
}
/** Many small cracks. `when` turns 0..1 into seconds. */
function cracks(b, t0, count, when, lo, hi, vol, len = [0.001, 0.005]) {
  for (let i = 0; i < count; i++) { const u = rnd(), f = lo * (hi / lo) ** rnd(), tau = between(len[0], len[1]); air(b, t0 + when(u), tau * 6, f * 0.6, f * 1.7, vol * rnd() ** 1.5, hit(tau, 0.0002)); }
}
/** Steel or glass: a cloud of unrelated partials, each with its own start and length. */
function cloud(b, t0, count, lo, hi, tau, vol, spread = 0.004) {
  for (let i = 0; i < count; i++) {
    const f = lo * (hi / lo) ** rnd(), k = between(tau[0], tau[1]) * (lo / f) ** 0.35, s = Math.round((t0 + spread * rnd()) * RATE), g = vol * (0.3 + rnd()) / Math.sqrt(count), ph = rnd() * TAU, dr = between(-0.004, 0.004);
    for (let j = 0; j < k * 6 * RATE && s + j < b.length; j++) { const t = j / RATE; b[s + j] += Math.sin(TAU * f * t * (1 + dr * t) + ph) * Math.exp(-t / k) * Math.min(1, t / 0.0004) * g; }
  }
}
/** Air bubbles: chirps of a few milliseconds, never two alike. */
function bubbles(b, t0, count, when, lo, hi, vol) {
  for (let i = 0; i < count; i++) {
    const u = rnd(), f = lo * (hi / lo) ** rnd(), tau = between(0.003, 0.014) * (900 / f) ** 0.5, up = between(0.4, 2.2), s = Math.round((t0 + when(u)) * RATE), g = vol * rnd() ** 1.3; let p = 0;
    for (let j = 0; j < tau * 6 * RATE && s + j < b.length; j++) { const t = j / RATE; p += f * (1 + up * t / (tau * 6)) / RATE; b[s + j] += Math.sin(TAU * p) * Math.exp(-t / tau) * Math.min(1, t / 0.001) * g; }
  }
}

function finish(name, b, { peak = 0.92, drive = 1.3, room = 0.1, tail = 0.12 } = {}) {
  // Room: a few hundred scattered reflections. Evenly spaced echoes would ring like a pipe.
  const taps = Array.from({ length: 260 }, () => { const t = tail * rnd() ** 1.4 + 0.004; return [Math.round(t * RATE), (rnd() < 0.5 ? -1 : 1) * Math.exp(-t / (tail * 0.4)) * room * 0.55]; }), dry = Float32Array.from(b); let lp = 0;
  for (let i = 0; i < dry.length; i++) { lp += 0.4 * (dry[i] - lp); if (Math.abs(lp) > 1e-5) for (const [d, g] of taps) if (i + d < b.length) b[i + d] += lp * g; }
  let m = 0, m2 = 0; for (const v of b) m = Math.max(m, Math.abs(v));
  for (let i = 0; i < b.length; i++) { b[i] = Math.tanh(b[i] / m * drive * 1.4); m2 = Math.max(m2, Math.abs(b[i])); }
  const fade = Math.round(0.03 * RATE), data = Buffer.alloc(b.length * 2);
  for (let i = 0; i < b.length; i++) data.writeInt16LE(Math.round(b[i] / m2 * peak * Math.min(1, (b.length - i) / fade) * 32767), i * 2);
  const h = Buffer.alloc(44);
  h.write('RIFF', 0); h.writeUInt32LE(36 + data.length, 4); h.write('WAVEfmt ', 8); h.writeUInt32LE(16, 16); h.writeUInt16LE(1, 20); h.writeUInt16LE(1, 22);
  h.writeUInt32LE(RATE, 24); h.writeUInt32LE(RATE * 2, 28); h.writeUInt16LE(2, 32); h.writeUInt16LE(16, 34); h.write('data', 36); h.writeUInt32LE(data.length, 40);
  fs.writeFileSync(path.join(OUT, 'sfx_' + name + '.wav'), Buffer.concat([h, data]));
}
const LEAD = 0.18;
const make = (name, len, draw, opt) => { seed = [...name].reduce((a, c) => (a * 31 + c.charCodeAt(0)) | 0, 7); const b = new Float32Array(Math.round(len * RATE)); draw(b); if (opt?.hitAt == null) return finish(name, b, opt);
  // Monster attacks all land 0.18 s into the file, the same as the hit cut of the drawing.
  const pad = Math.round(Math.max(0, LEAD - opt.hitAt) * RATE), c = new Float32Array(pad + b.length); c.set(b, pad); finish(name, c, opt); };
const flame = (b, t, dur, lo, hi, vol, env) => { const g = gust(17, 0.65), g2 = gust(5, 0.5); air(b, t, dur, lo, (x) => val(hi, x) * (0.55 + 0.45 * g2(x)), vol, (x) => env(x) * g(x)); };

/** The cartoon part of a blow: a quick slide from f0 to f1. */
function pop(b, t0, f0, f1, tau, vol, dirt = 0.25) {
  const s = Math.round(t0 * RATE), n = Math.round(tau * 5 * RATE); let p = 0, r = 0;
  for (let i = 0; i < n && s + i < b.length; i++) { const t = i / RATE; r += 0.05 * (noise() - r); p += f0 * (f1 / f0) ** Math.min(1, t / (tau * 1.6)) * (1 + r * dirt * 4) / RATE; b[s + i] += Math.sin(TAU * p) * Math.exp(-((t / tau) ** 1.6)) * Math.min(1, t / 0.001) * vol; }
}
/** A throat: rough buzz and breath through three moving resonances. `rough` is how fast it rattles. */
function growl(b, t0, dur, pitch, formants, vol, env, { breath = 0.4, rough = 0 } = {}) {
  const s = Math.round(t0 * RATE), n = Math.round(dur * RATE), st = formants.map(() => [0, 0]); let p = 0, j = 0;
  for (let i = 0; i < n && s + i < b.length; i++) {
    const t = i / RATE; j += 0.01 * (noise() - j); p += val(pitch, t) * (1 + j * 2.5) / RATE; const c = p % 1;
    const x = ((c < 0.3 ? c / 0.3 : (1 - c) / 0.7) - 0.5) * (1 - breath) * 1.6 + noise() * breath; let y = 0;
    formants.forEach(([f, q, g], k) => { const w = 2 * Math.sin(Math.PI * Math.min(val(f, t), 9000) / RATE), z = st[k]; z[0] += w * z[1]; const h = x - z[0] - z[1] / q; z[1] += w * h; y += z[1] * g / Math.sqrt(q); });
    b[s + i] += y * env(t) * (rough ? 0.55 + 0.45 * Math.sin(TAU * rough * t + j * 9) : 1) * vol;
  }
}
/** A plucked string, only for the guest who plays one. */
function pluck(b, t0, f, dur, vol) {
  const s = Math.round(t0 * RATE), n = Math.round(RATE / f), d = Array.from({ length: n }, noise); let p = 0;
  for (let i = 0; i < dur * RATE && s + i < b.length; i++) { const q = (p + 1) % n, y = d[p]; d[p] = (d[p] + d[q]) * 0.4975; b[s + i] += y * vol * Math.min(1, (dur * RATE - i) / 800); p = q; }
}
const wanted = process.argv.slice(3);
module.exports = { TAU, rnd, between, hit, arc, gust, air, weight, cracks, cloud, bubbles, flame, pop, growl, pluck, make, run: (all) => { for (const [id, f] of Object.entries(all)) if (!wanted.length || wanted.includes(id)) f(); } };
