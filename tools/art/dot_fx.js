// CC0 이펙트 묶음(PVFX Foundry)에서 art-src/battle-preview/fx-dot.js가 쓰는 시트만 시안 폴더로 옮기고, 칸·기준점·시간을 적는다.
//   node tools/art/dot_fx.js <묶음을 푼 폴더>
const fs = require('fs'), path = require('path'), IN = path.join(process.argv[2], 'effects'), ROOT = path.join(__dirname, '../..'), OUT = path.join(ROOT, 'art-src/art-compare-preview/fx');
const all = {}; for (const c of fs.readdirSync(IN)) for (const n of fs.readdirSync(path.join(IN, c))) all[n] = c;
const code = fs.readFileSync(path.join(ROOT, 'art-src/battle-preview/fx-dot.js'), 'utf8'), used = [...new Set([...code.matchAll(/'([a-z]+(?:-[a-z]+)*)'/g)].map(m => m[1]))].filter(n => all[n]), miss = [...new Set([...code.matchAll(/put\([gb], '([a-z-]+)'/g)].map(m => m[1]))].filter(n => !all[n]);
if (miss.length) { console.error('없는 시트: ' + miss.join(', ')); process.exit(1); }
fs.mkdirSync(OUT, { recursive: true }); const T = {};
for (const n of used.sort()) { const d = path.join(IN, all[n], n, 'strict/grid'), m = JSON.parse(fs.readFileSync(path.join(d, 'manifest.json'))); let t = 0; fs.copyFileSync(path.join(d, 'sprite-sheet.png'), path.join(OUT, n + '.png')); T[n] = { size: m.source_size, pivot: m.pivot, loop: m.loop_mode !== 'none', at: m.frames.map(f => [f.sheet.x, f.sheet.y]), ms: [0, ...m.frames.map(f => t += Math.round(f.duration.numerator_ms / f.duration.denominator))] }; }
fs.writeFileSync(path.join(OUT, 'sheets.js'), 'window.DOT_SHEETS = ' + JSON.stringify(T) + ';\n'); console.log(used.length + '장', Object.entries(T).map(([n, s]) => `${n} ${s.size} p${s.pivot} ${s.ms.at(-1)}${s.loop ? 'L' : ''}`).join('\n'));
