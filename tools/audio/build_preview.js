// Packs art-src/sound-preview/index.html and every sound and picture it uses into one file, art-src/sound-preview/listen.html (not in git).
// Usage: node tools/audio/build_preview.js
'use strict';
const fs = require('fs'), path = require('path');
const dir = path.join(__dirname, '..', '..', 'art-src', 'sound-preview'), html = fs.readFileSync(path.join(dir, 'index.html'), 'utf8');
const embed = {}, add = (rel) => { embed[rel] = fs.readFileSync(path.join(dir, rel)).toString('base64'); };
const [OLD, CH, MO] = ['../../assets/audio/', '../../assets/characters/', '../../assets/monsters/'];
const G = html.match(/const GUESTS = \[[\s\S]*?\n\];/)[0], R = html.match(/const ROOMS = \[[\s\S]*?\n\];/)[0], F = html.match(/const FOES = \[[\s\S]*?\n\];/)[0];
const face = (id) => (id.startsWith('innkeeper') ? 'innkeeper' : id === 'bat' ? 'cave_bat' : id);      // as in index.html
const guests = new Function(G + 'return GUESTS')(), rooms = new Function(R + 'return ROOMS')(), foes = new Function(F + 'return FOES')();
for (const f of fs.readdirSync(path.join(dir, OLD))) if (/^(bgm_.*\.m4a|sfx_.*\.wav)$/.test(f)) add(OLD + f);
for (const [id, , , , parts] of guests) { add(CH + face(id) + '/cuts/idle_0.png'); if (parts) for (let i = 0; i < 4; i++) add(CH + face(id) + '/cuts/attack_' + i + '.png'); }
for (const r of rooms) add(MO + r[4] + '/pixel/idle_0.png');
for (const [id] of foes) for (const c of ['idle_0', 'attack_1', 'attack_2', 'down_1', 'down_2']) add(MO + face(id) + '/pixel/' + c + '.png');
const mixer = '<script>' + fs.readFileSync(path.join(dir, 'mixer.js'), 'utf8') + '</script>';
fs.writeFileSync(path.join(dir, 'listen.html'), html.replace('<script src="mixer.js"></script>', () => mixer).replace('<script>', () => '<script>window.EMBED = ' + JSON.stringify(embed) + ';</script>\n<script>'));
console.log(Object.keys(embed).length + ' files, ' + (fs.statSync(path.join(dir, 'listen.html')).size / 1048576).toFixed(1) + ' MB');
