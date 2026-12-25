// 코드로 그린 전투 이펙트(art-src/battle-preview/fx-*.js)를 앱용 그림 시트로 굽는다. 비교 페이지와 같은 그림 코드를 쓴다.
//   node tools/art/bake_fx.js --list            조각 목록만 본다
//   node tools/art/bake_fx.js                   assets/fx/baked/(그림 + fxb_sheets.json), ios/native-assets.txt의 fxb_ 줄을 새로 쓴다
// 조각 하나 = 앞 그림 + 뒤 그림(있을 때만). 칸마다 여백을 잘라 빈틈없이 채운다. 점 하나 = 1/1.5pt.
const { grab, pack } = require('./fx_pack.js'), fs = require('fs'), path = require('path'), os = require('os'), { Worker, isMainThread, workerData, parentPort } = require('worker_threads');
global.window = global; global.document = { createElement: () => ({ getContext: () => ({ createImageData: (w, h) => ({ data: new Uint8ClampedArray(w * h * 4) }), putImageData() {} }) }) };
const ROOT = path.join(__dirname, '../..'), OUT = path.join(ROOT, 'assets/fx/baked');
for (const f of ['engine', 'new', 'guests', 'foes', 'scene']) require(path.join(ROOT, 'art-src/battle-preview/fx-' + f + '.js'));
const { Scene } = FXSCENE, { Px, D } = FX, FPS = 20, W = 760, H = 560, DX = 170, DY = 300, WARN = 16;
// 도는 그림: 이름 -> [시작 시각, 한 바퀴 길이]
const LOOPS = { thread_ring: [.8, .8], regen: [.8, .8], mark: [.8, .8], focus: [.8, .8], haste: [1, .5], song: [1, 1], bless: [.8, .8], evade: [.8, .8], taunt_on: [.8, .8], stop_on: [.8, .8], link: [.8, .8], burn: [.3, .6], stun: [.35, .7], burn_mark: [.3, .6], cook_glob: [.02, .3], ember_glob: [.02, .3], boss_ant_queen_glob: [.02, .3], boss_nol_captain_bomb: [.02, .3], shard_bit: [.05, .3], needle_bit: [.05, .3] };

const SKIP = new Set(['burn2']);      // 앱에서는 도는 불(burn)을 쓴다
const scenes = [];
for (const g in FXNEW.NEW) for (const m of ['basic', 'skill', 'bond']) if (!(g.startsWith('innkeeper') && m === 'bond')) scenes.push([g, m]);
for (const s in FXNEW.SYN) scenes.push([s, 'skill']);
for (const m in FXFOE.MON) scenes.push([m, 'basic']);
for (const b in FXFOE.BOSS) { scenes.push([b, 'basic']); FXFOE.BOSS[b].moves.forEach((_, i) => scenes.push([b, ['skill', 'bond', 'third'][i]])); }
for (const c in FXFOE.COMMON) scenes.push([c, 'skill']);

function frame(s, t, g, b, want) { g.clear(); b.clear(); g.mute = b.mute = true; const E = s.env(t, g, b, want); if (!s.p.syn && !s.p.common) { const m = s.mover(t); s.u.x = m.x; s.u.y = m.y; } s.run(E); return E.got; }
// 조각마다 처음 나오는 장면과 시각
function discover() {
  const g = new Px(8, 8), b = new Px(8, 8), found = new Map(); g.mute = b.mute = true;
  for (const [id, mode] of scenes) { const s = new Scene(id, mode, { dx: DX, dy: DY }); for (let t = 0; t < s.dur; t += .02) { const E = s.env(t, g, b), part = E.part, fly = E.fly; let flying = false; E.fly = (n, q, fn) => { flying = true; fly(n, q, fn); flying = false; }; E.part = (n, x, y, q, fn, end = 99, start = 0) => { if (!found.has(n)) found.set(n, { name: n, id, mode, t, q, x, y, end, start, fly: flying, near: near(s, x, y), rel: whenOf(s, t - q) }); part(n, x, y, q, fn, end, start); }; if (!s.p.syn && !s.p.common) { const m = s.mover(t); s.u.x = m.x; s.u.y = m.y; } s.run(E); } }
  found.set('link', { name: 'link', id: 'link', mode: 'skill', t: .2, q: .2, x: 0, y: 0, end: 9, start: 0, near: '80pt 한 토막', rel: '' });      // 비교 페이지는 거리에 맞춰 그리고, 앱은 토막을 이어 붙인다
  return [...found.values()].filter(p => !SKIP.has(p.name));
}
const near = (s, x, y) => { const c = []; for (const [n, l] of [['foe', s.foes], ['team', s.team]]) l.forEach((f, i) => { c.push([n + i + '.foot', f.x, f.y]); c.push([n + i + '.chest', ...FXSCENE.chest(f)]); }); c.push(['muz', ...s.muz]); const best = c.map(k => [k[0], x - k[1], y - k[2]]).sort((a, b) => Math.hypot(a[1], a[2]) - Math.hypot(b[1], b[2]))[0]; return best[0] + (Math.hypot(best[1], best[2]) > .6 ? ` (${best[1].toFixed(0)},${best[2].toFixed(0)})` : ''); };
const whenOf = (s, t0) => 'h' + (t0 - s.p.h[0] >= 0 ? '+' : '') + (t0 - s.p.h[0]).toFixed(2);

function bake(part) {
  const warn = part.name.startsWith('warn_'), loop = LOOPS[part.name] || (part.fly ? [.8, .4] : null), g = new Px(W, H), b = new Px(W, H);
  const s = new Scene(part.id, part.mode, { dx: DX, dy: DY, flat: part.fly && !/_bit$/.test(part.name) }), P = [];
  let t0; if (part.fly) t0 = 0; else { const got = frame(s, part.t, g, b, part.name); t0 = part.t - got.t; }
  const from = loop ? loop[0] : part.start, len = loop ? loop[1] : warn ? part.end : part.end - part.start, times = [];
  // 도는 그림과 경고는 고르게, 한 번 나오는 그림은 맞는 순간부터 0.45초까지 촘촘하게 그 뒤 여운은 성기게
  if (loop || warn) { const k = warn ? WARN : Math.max(1, Math.round(len * FPS)); for (let i = 0; i < k; i++) times.push(len * i / k); } else for (let q = 0; q < len - .02; q += from + q < .45 ? 1 / FPS : 1 / 12) times.push(q);
  const n = times.length;
  const cells = []; let box = [1e9, 1e9, -1e9, -1e9];
  for (let i = 0; i < n; i++) {
    const got = frame(s, t0 + from + times[i] + (loop ? 0 : Math.min(.025, len - times[i]) * .8) + (part.fly && s.p.rel ? s.p.rel : 0), g, b, part.name); if (!got.name) throw Error('no ' + part.name + ' at frame ' + i);
    const ox = Math.floor(got.x * D), oy = Math.floor(got.y * D), cell = [];
    for (const px of [b, g]) { const [c, edge] = grab(px, ox, oy); cell.push(c); if (edge) part.clipped = true; }
    cells.push(cell);
  }
  const out = { name: part.name, n, times, len, loop: !!loop, lead: loop || warn ? 0 : Math.max(0, -part.start), clipped: part.clipped, layers: [] };
  out.layers = pack(cells);
  return out;
}
if (!isMainThread) { for (const p of workerData) { try { parentPort.postMessage(bake(p)); } catch (e) { parentPort.postMessage({ name: p.name, error: e.stack }); } } }
else {
  const all = discover();
  if (process.argv.includes('--list')) { for (const p of all) console.log([p.name, p.id + ':' + p.mode, p.near, p.rel, `${p.start}~${+p.end.toFixed(2)}`, p.fly ? 'fly' : ''].join(' | ')); process.exit(0); }
  const n = Math.max(2, Math.min(8, os.cpus().length - 2)), done = []; let left = n;
  const finish = () => {
    const bad = done.filter(d => d.error); if (bad.length) { bad.forEach(d => console.error(d.name, d.error)); process.exit(1); }
    fs.mkdirSync(OUT, { recursive: true }); const keep = new Set, order = all.map(a => done.find(d => d.name === a.name)); let bytes = 0, mem = 0; const list = [];
    for (const d of order) for (const l of d.layers) { l.file = 'fxb_' + d.name + (l.back ? '_b' : ''); keep.add(l.file + '.png'); fs.writeFileSync(path.join(OUT, l.file + '.png'), l.png); bytes += l.png.length; mem += l.iw * l.ih * 4; list.push(`${l.file}.png assets/fx/baked/${l.file}.png`); }
    for (const f of fs.readdirSync(OUT)) if (/^fxb_.*\.png$/.test(f) && !keep.has(f)) fs.unlinkSync(path.join(OUT, f));       // 이 스크립트가 만든 옛 시트만
    // lead: 맞는 순간이 시트의 몇 ms째인지 (앞부분은 휘두르는 그림)
    // ms: 칸이 시작하는 시각들과 끝나는 시각. 칸: [x, y, w, h, 기준점 x, 기준점 y] (점, 왼쪽 위에서). null = 그 순간 아무것도 없음
    const table = {}; for (const d of order) { const L = b => d.layers.find(l => l.back === b)?.at; table[d.name] = { ms: [...d.times, d.len].map(t => Math.round(t * 1000)), loop: d.loop, ...(d.lead && { lead: Math.round(d.lead * 1000) }), ...(L(false) && { front: L(false) }), ...(L(true) && { back: L(true) }) }; }
    fs.writeFileSync(path.join(OUT, 'fxb_sheets.json'), '{\n' + Object.entries(table).map(([k, v]) => JSON.stringify(k) + ':' + JSON.stringify(v)).join(',\n') + '\n}\n'); list.push('fxb_sheets.json assets/fx/baked/fxb_sheets.json');
    const na = path.join(ROOT, 'ios/native-assets.txt'), txt = fs.readFileSync(na, 'utf8'), eol = txt.includes('\r\n') ? '\r\n' : '\n', rest = txt.split(/\r?\n/).filter(l => l && !l.startsWith('fxb_')); fs.writeFileSync(na, [...rest, ...list].join(eol) + eol);
    const cut = order.filter(d => d.clipped).map(d => d.name); if (cut.length) console.log('캔버스 끝에 닿음:', cut.join(', '));
    console.log(`조각 ${order.length}개, 그림 ${keep.size}장, ${(bytes / 1e6).toFixed(2)}MB (펼치면 ${(mem / 1e6).toFixed(0)}MB)`);
    order.map(d => [d.name, d.layers.reduce((a, l) => a + l.iw * l.ih * 4, 0) / 1e6]).sort((a, b) => b[1] - a[1]).slice(0, 12).forEach(r => console.log(' ', r[0], r[1].toFixed(1) + 'MB'));
  };
  for (let i = 0; i < n; i++) { const w = new Worker(__filename, { workerData: all.filter((_, j) => j % n === i) }); w.on('message', m => done.push(m)); w.on('error', e => { console.error(e); process.exit(1); }); w.on('exit', () => { if (--left === 0) finish(); }); }
}
