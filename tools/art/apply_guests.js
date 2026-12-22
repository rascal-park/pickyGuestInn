#!/usr/bin/env node
// 통일안(docs/guest-preview/game)을 앱에 넣는다: 손님마다 같은 크기의 컷으로 맞춰 assets/characters/<id>/cuts·sheets·frames.json 을 쓰고, 연결표 ios/PickyGuestsInn/GuestArt.swift 를 만든다.
// 쓰는 법: node tools/art/unify_guests.js [id ...] && node tools/art/apply_guests.js && swift tools/art/gen_body_width.swift
const fs = require('fs'), path = require('path'), ROOT = path.join(__dirname, '../..'), { readPng, writePng } = require('./restyle_monsters.js'), { max, round } = Math;
const SRC = path.join(ROOT, 'docs/guest-preview/game'), M = JSON.parse(fs.readFileSync(path.join(SRC, 'meta.js'), 'utf8').replace(/^window.GAME = |;\s*$/g, ''));
// 이펙트가 나가는 자리. 예전 컷(assets/characters/old)의 점 좌표이고, 여기서 새 컷 좌표로 바꾼다. 새로 그린 네 명은 docs/guest-preview/poses/cuts16 의 점 좌표다
const MUZZLE = { dragon: [365, 77], bard: [295, 234], librarian: [329, 127], clockmaker: [326, 142], courier: [330, 255], rabbit: [333, 204], guide: [442, 135], ferryman: [335, 325], hunter: [262, 92], witch: [262, 105], innkeeper: [251, 132] };
const HAND = { witch: [275, 135], cook: [420, 190], bard: [239, 276], tailor: [311, 100], bathkeeper: [330, 150], librarian: [355, 135], clockmaker: [326, 142], guide: [442, 135], hunter: [262, 92], potter: [167, 295], dragon: [326, 156], innkeeper_key: [288, 50], innkeeper_lantern: [251, 128], dragon_mouth: [262, 148] };
const at = {}, rows = [];
for (const id in M) { const m = M[id], acts = m.acts; let side = 0, up = 0, dn = 0; for (const a in acts) for (const f of acts[a]) if (f) { side = max(side, f[2], f[0] - f[2]); up = max(up, f[3]); dn = max(dn, f[1] - f[3]); }
  const w = side * 2 + 4, h = up + dn + 3, cx = side + 2, foot = up + 2, dir = path.join(ROOT, 'assets/characters', id), count = {}; let box = [w, h, 0, 0];
  const cell = (a, n) => { const o = new Uint8Array(w * h * 4), f = acts[a][n], im = readPng(path.join(SRC, `${id}_${a}_${n}.png`)), X = cx - f[2], Y = foot - f[3]; for (let y = 0; y < im.h; y++) o.set(im.d.subarray(y * im.w * 4, (y + 1) * im.w * 4), ((Y + y) * w + X) * 4); if (a === 'idle') box = [Math.min(box[0], X), Math.min(box[1], Y), max(box[2], X + im.w), max(box[3], Y + im.h)]; return o; };
  for (const a in acts) { const list = acts[a].map((f, n) => f ? cell(a, n) : null), N = list.length; list.forEach((o, n) => o && writePng(path.join(dir, 'cuts', `${a}_${n}.png`), w, h, o)); if (list.every(Boolean)) count[a] = N;
    if (['idle', 'walk', 'attack', 'hit', 'down'].includes(a)) { const sh = new Uint8Array(w * N * h * 4); list.forEach((o, n) => { for (let y = 0; y < h; y++) sh.set(o.subarray(y * w * 4, (y + 1) * w * 4), (y * w * N + n * w) * 4); }); writePng(path.join(dir, 'sheets', a + '.png'), w * N, h, sh); } }
  fs.writeFileSync(path.join(dir, 'frames.json'), JSON.stringify({ anchor: { x: .5, yFromTop: +(foot / h).toFixed(4) }, facing: 'right', dotsPerPoint: 1.5, frameSize: [w, h], motions: Object.fromEntries(Object.keys(count).map(a => [a, { count: count[a], frames: acts[a].map((_, n) => `${a}_${n}.png`) }])) }, null, 2) + '\n');
  at[id] = ([x, y]) => { const t = m.map; return `CGPoint(x: ${round(cx + (x - t.fx) * t.slim / t.k)}, y: ${round(foot - (t.foot - (y - t.grow)) / t.k)})`; };
  rows.push(`        "${id}": Entry(size: CGSize(width: ${w}, height: ${h}), feet: ${(foot / h).toFixed(4)}, body: ${(acts.idle[0][3] / 1.5).toFixed(1)}, box: CGRect(x: ${box[0]}, y: ${box[1]}, width: ${box[2] - box[0]}, height: ${box[3] - box[1]}), counts: [${Object.keys(count).map(a => `"${a}": ${count[a]}`).join(', ')}]),`); console.log(id, w, h, m.h); }
const pts = o => Object.keys(o).map(k => `        "${k}": ${at[k.split('_')[0]](o[k])}`).join(',\n');
fs.writeFileSync(path.join(ROOT, 'ios/PickyGuestsInn/GuestArt.swift'), `// 자동 생성: node tools/art/apply_guests.js (손으로 고치지 않는다)
import CoreGraphics

/// 손님 17명 그림 연결표. 1pt = 1.5점. size = 컷 크기(점), feet = 발 위치(위에서 비율), body = 서 있을 때 키(pt), box = 컷 안에서 서 있는 몸의 자리(점), counts = 동작별 컷 수.
enum GuestArt {
    struct Entry { let size: CGSize, feet: CGFloat, body: CGFloat, box: CGRect, counts: [String: Int] }
    static let dots: CGFloat = 1.5
    static let table: [String: Entry] = [
${rows.join('\n')}
    ]
    /// 공격할 때 탄이 나가는 자리 (컷의 점).
    static let muzzle: [String: CGPoint] = [
${pts(MUZZLE)}]
    /// 스킬 전에 힘이 모이는 손 (컷의 점). 없으면 발밑.
    static let hand: [String: CGPoint] = [
${pts(HAND)}]
}
`);
