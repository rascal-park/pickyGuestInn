// 확정된 새 화풍을 앱용 그림으로 옮긴다: node tools/art/pack_monsters.js
// 받는 것: docs/battle-preview/style-monsters/ (restyle_monsters.js 가 구운 시트) + style-draw.js, style-doors.js (슬라임·문은 코드 그림)
// 만드는 것: assets/monsters/<폴더>/pixel/<동작>_<n>.png, assets/doors/door_<방>.png, ios/PickyGuestsInn/MonsterArt.swift, ios/native-assets.txt 의 몬스터·문 줄
// 새벽 문 수호자는 docs/dawn-boss-trial/app/ (make/export_app.py) 에서 읽는다
// 이어서 swift tools/art/gen_body_width.swift 를 돌린다. 안드로이드 포팅 때도 같은 표를 쓴다.
const fs = require('fs'), path = require('path'), { readPng, writePng, OUT } = require('./restyle_monsters.js'), ROOT = path.join(__dirname, '../..');
global.window = {}; for (const f of ['style-draw.js', 'style-doors.js']) (0, eval)('var STYLE = window.STYLE;' + fs.readFileSync(path.join(ROOT, 'docs/battle-preview', f), 'utf8'));
const STYLE = window.STYLE, { floor, max, min, ceil, round } = Math;
const GAME = { alpha_wolf: 'wolf_alpha', cave_bat: 'bat' };                       // 폴더 → 게임 id (이름이 다른 둘)
const PT = 1.5, DOTS = { dawn_guardian: 1 };                                      // 1pt에 몇 점. 수호자는 128 규격(키 176칸)이라 한 칸이 1pt
const FPS = 10, CODE = { slime: 'slime', slime_warrior: 'slime_warrior', slime_mage: 'slime_mage', slime_king: 'king' };
// 컷이 많은 동작: [길이, 힘을 모은 때, 닿는 때](초). 전투 판정에 맞춰 재생한다
const TIMES = { slime: { attack: [.25, .36] }, dawn_guardian: { attack: [.46, .6], seal: [.5, .55], summon: [.5, .55] } }, NEW = path.join(ROOT, 'docs/dawn-boss-trial/app');

const cut = (im, x0, y0, w, h, ox, oy) => ({ w, h, ox, oy, at: (x, y) => (( (y0 + y) * im.w + x0 + x) * 4), d: im.d });
const mons = {};
for (const f of [...new Set([OUT, NEW].flatMap(d => fs.readdirSync(d)))].filter(f => f.endsWith('.json')).sort()) {
  const dir = fs.existsSync(path.join(NEW, f)) ? NEW : OUT, m = JSON.parse(fs.readFileSync(path.join(dir, f))), poses = {}, clips = {};
  if (m.kinds) for (const [k, v] of Object.entries(m.kinds)) {
    const [ph, name] = k.split('_'), pose = /phase|down/.test(name) || ph === '1' ? name : 'p' + ph + name, im = readPng(path.join(dir, `${m.id}_${k}.png`));
    poses[pose] = [...Array(v.n)].map((_, i) => cut(im, i % v.cols * v.w, floor(i / v.cols) * v.h, v.w, v.h, v.ox, v.oy)); clips[pose] = [v.len, ...(v.t || TIMES[m.id][name] || [0, 0])];
  } else { const im = readPng(path.join(dir, m.id + '.png')); for (const [k, [r, n]] of Object.entries(m.rows)) poses[k] = [...Array(n)].map((_, i) => cut(im, i * m.w, r * m.h, m.w, m.h, m.ox, m.oy)); }
  mons[m.id] = { poses, clips };
}
for (const [id, fn] of Object.entries(CODE)) {
  const [W, H, ox, oy] = fn === 'king' ? [440, 270, 205, 255] : [250, 160, 95, 145], poses = {}, clips = {};
  for (const k of ['idle', 'walk', 'attack', 'hit', 'down', ...(fn === 'king' ? ['split'] : [])]) {
    const len = STYLE.LEN[k]; clips[k] = [len, ...(TIMES.slime[k] || [0, 0])];
    poses[k] = [...Array(round(len * FPS))].map((_, i) => { const cv = new STYLE.Cv(W, H); STYLE[fn](cv, ox, oy, k, i / FPS); return cut({ w: W, d: new Uint8Array(cv.px.buffer) }, 0, 0, W, H, ox, oy); });
  }
  mons[id] = { poses, clips };
}

const lines = [], table = [], clipRows = [];
for (const folder of Object.keys(mons).sort()) {
  const id = GAME[folder] || folder, { poses, clips } = mons[folder], all = Object.values(poses).flat(); let l = 0, r = 0, up = 0, dn = 0;
  for (const c of all) for (let y = 0; y < c.h; y++) for (let x = 0; x < c.w; x++) if (c.d[c.at(x, y) + 3]) { l = max(l, c.ox - x); r = max(r, x + 1 - c.ox); up = max(up, c.oy - y); dn = max(dn, y + 1 - c.oy); }
  const half = max(l, r) + 1, W = half * 2, H = up + dn + 2, feet = up + 1, dir = path.join(ROOT, 'assets/monsters', folder, 'pixel'); fs.rmSync(dir, { recursive: true, force: true }); fs.mkdirSync(dir, { recursive: true });
  for (const k of Object.keys(poses).sort()) poses[k].forEach((c, i) => { const o = new Uint8Array(W * H * 4); for (let y = 0; y < c.h; y++) for (let x = 0; x < c.w; x++) { const p = c.at(x, y); if (c.d[p + 3]) o.set(c.d.subarray(p, p + 4), ((y - c.oy + feet) * W + x - c.ox + half) * 4); } writePng(path.join(dir, `${k}_${i}.png`), W, H, o); lines.push(`b_${id}_${k}_${i}.png assets/monsters/${folder}/pixel/${k}_${i}.png`); });
  // 보이는 키: 서 있는 첫 컷에서 발부터, 가로로 여섯 점 이상 찬 가장 높은 줄까지 (가는 창끝과 불티는 빼고)
  const c = poses.idle[0]; let top = 0; for (let y = 0; y < c.h && !top; y++) { let n = 0; for (let x = 0; x < c.w; x++) if (c.d[c.at(x, y) + 3]) n++; if (n >= 6) top = c.oy - y; }
  const dot = DOTS[id] || PT, f1 = v => (round(v * 10) / 10).toString();
  table.push(`        "${id}": Entry(size: CGSize(width: ${W}, height: ${H}), feet: ${(feet / H).toFixed(4)}, dots: ${dot}, body: ${f1(top / dot)}, counts: [${Object.keys(poses).sort().map(k => `"${k}": ${poses[k].length}`).join(', ')}]),`);
  if (Object.keys(clips).length) clipRows.push(`        "${id}": [${Object.keys(clips).sort().map(k => `"${k}": Clip(length: ${clips[k][0]}, wind: ${clips[k][1]}, hit: ${clips[k][2]})`).join(', ')}],`);
}
fs.writeFileSync(path.join(ROOT, 'ios/PickyGuestsInn/MonsterArt.swift'), `// 자동 생성: node tools/art/pack_monsters.js (손으로 고치지 않는다)
import CoreGraphics

/// 몬스터·보스 그림 연결표. size = 컷 크기(점), feet = 발 위치(위에서 비율), dots = 1pt에 몇 점, body = 화면에서 보이는 키(pt), counts = 동작별 컷 수.
enum MonsterArt {
    struct Entry { let size: CGSize, feet: CGFloat, dots: CGFloat, body: CGFloat, counts: [String: Int] }
    /// 컷이 많은 동작의 시간(초): 전체 길이, 힘을 모은 때, 닿는 때.
    struct Clip { let length: Double, wind: Double, hit: Double }
    static let table: [String: Entry] = [
${table.join('\n')}
    ]
    static let clips: [String: [String: Clip]] = [
${clipRows.join('\n')}
    ]
}
`);

// 문: 6초를 48컷으로. 첫 컷은 전체, 나머지는 첫 컷과 다른 점만 남겨 파일을 줄인다 (8칸 x 6줄)
const DOORS = { slimeDoor: 'slime', mushroomDoor: 'mushroom', graveyard: 'graveyard', antNest: 'antNest', wolfDen: 'wolfDen', plains: 'plains', dock: 'dock', clocktower: 'clocktower', mountain: 'mountain', abyss: 'abyss', dawn: 'dawn', mystery: 'mystery' };
fs.mkdirSync(path.join(ROOT, 'assets/doors'), { recursive: true });
for (const [fn, name] of Object.entries(DOORS)) { const S = 240, sh = new Uint32Array(S * 8 * S * 6); let base; for (let n = 0; n < 48; n++) { const { px } = STYLE[fn](n / 8); base = base || px.slice(); for (let i = 0; i < S * S; i++) if (!n || px[i] !== base[i]) sh[(floor(n / 8) * S + floor(i / S)) * S * 8 + n % 8 * S + i % S] = px[i]; } writePng(path.join(ROOT, `assets/doors/door_${name}.png`), S * 8, S * 6, new Uint8Array(sh.buffer)); lines.push(`door_${name}.png assets/doors/door_${name}.png`); }

const list = path.join(ROOT, 'ios/native-assets.txt'), keep = fs.readFileSync(list, 'utf8').split('\n').filter(l => l && !/ assets\/(monsters|doors)\//.test(l));
fs.writeFileSync(list, [...keep, ...lines].join('\n') + '\n'); console.log('monsters', table.length, 'files', lines.length);
