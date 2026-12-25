// Small sounds of the game feel pass (docs/game/05): heartbeat, kill streak 2-4, blue light of a rare card.
// node tools/audio/make_juice.js  -> assets/audio/sfx_heart|streak2..4|rare.wav
const fs = require('fs'), path = require('path'), R = 44100, out = path.join(__dirname, '../../assets/audio');
const save = (name, len, f) => {
  const n = Math.round(len * R), a = Float64Array.from({ length: n }, (_, i) => f(i / R));
  const top = a.reduce((m, v) => Math.max(m, Math.abs(v)), 0), b = Buffer.alloc(44 + n * 2);
  b.write('RIFF', 0); b.writeUInt32LE(36 + n * 2, 4); b.write('WAVEfmt ', 8); b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22);
  b.writeUInt32LE(R, 24); b.writeUInt32LE(R * 2, 28); b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34); b.write('data', 36); b.writeUInt32LE(n * 2, 40);
  a.forEach((v, i) => b.writeInt16LE(Math.round(v / top * 0.8 * 32767 * Math.min(1, (n - i) / 400)), 44 + i * 2));
  fs.writeFileSync(path.join(out, 'sfx_' + name + '.wav'), b);
};
const thump = (t, hz) => t < 0 ? 0 : Math.sin(2 * Math.PI * (hz * t + 1.6 * (1 - Math.exp(-t * 40)))) * Math.exp(-t * 17) * Math.min(1, t * 400);
const bell = (t, hz, fade) => t < 0 ? 0 : (Math.sin(2 * Math.PI * hz * t) + 0.35 * Math.sin(4 * Math.PI * hz * t) + 0.12 * Math.sin(2 * Math.PI * hz * 3.01 * t)) * Math.exp(-t * fade) * Math.min(1, t * 300);
save('heart', 0.6, t => thump(t, 62) + 0.7 * thump(t - 0.2, 54));
[[2, 659.3], [3, 784], [4, 1046.5]].forEach(([n, hz]) => save('streak' + n, 0.32, t => 0.6 * bell(t, hz * 0.75, 22) + bell(t - 0.06, hz, 14)));
save('rare', 0.9, t => 0.7 * bell(t, 784, 6) + 0.8 * bell(t - 0.09, 1174.7, 5) + 0.4 * bell(t - 0.18, 1568, 5));
