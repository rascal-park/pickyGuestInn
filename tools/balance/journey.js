#!/usr/bin/env node
/* 12-night journey check (docs/31, docs/32). Uses the fight of sim.js with the REAL rooms, waves, bosses and enemy scale of the app.
   node tools/balance/journey.js waves      foes per wave (3 / 4 / 5 / 6) and the witch's blast
   node tools/balance/journey.js clear      clear rate and where journeys end
   node tools/balance/journey.js wishes     when 소망 and 소원 come true (goals: wishes.json)
   node tools/balance/journey.js value      how much stronger a party gets from 소망 and 소원
   node tools/balance/journey.js nights     win chance, time and which guests shine, night by night
   --plan uses the night plan of nights.json (docs/32 §5) in any mode
   --moves=now|tele|rules|slim   boss moves and elite abilities: as in the app / with wind-up / + 끊기·도발 / + only 슬라임킹 slams (docs/38)
   --moves=plan|nowait   slim + bosses levelled with nights.json "bosses" [hp, atk], front-row moves reach the back when the front is empty + 거인 holds 쿵! for a wind-up / the same without holding
   Options: --hard=<enemy strength by night n>  --boss12=<final boss hp>  --blast=<witch radius>  --size=a,b  --quick  --scan  --lead=<guest in front>
   Candidate of docs/32: "--hard=n===1?1.1:1.5" --boss12=1.5 --blast=150. Without --hard and --boss12 the app's present numbers are used.
   Not modelled: items and rule cards, events, changing guests, player skill. */
const { Worker, isMainThread, workerData, parentPort } = require('worker_threads');
const S = require('./sim.js'), { G, NAME, NEW, trios, mean, fight, lineup } = S;
const rnd = Math.random;

// waves of JourneyState.encounter, stats of BattleScene.variant: [kind, hp x, atk x, cooldown x]
const s = (h, a, c) => ['slime', h, a, c], w = (h, a, c) => ['warrior', h, a, c], m = (h, a, c) => ['mage', h, a, c];
const R = {
  graveyard: { z: [1], k: [w(.95, 1.1, .95), w(1.3, .95, 1.2), m(.8, 1.2, .9)], w: ['aac', 'abbc'], heal: 0 },
  antNest: { z: [1], k: [s(.9, 1, .8), w(1.1, 1.05, 1), m(.9, 1.1, .9)], w: ['aaac', 'aabc'], heal: .25, hp: .9 },
  wolfDen: { z: [1, 2], k: [w(1, 1.1, .9), s(.8, 1, .8), m(.8, 1.15, .85)], w: ['abc', 'aabc'], heal: .1 },
  mushroom: { z: [1], k: [s(1.3, 1, 1.1), w(1.1, 1.15, 1), m(1.1, 1.1, 1)], w: ['abc', 'abcc'], heal: 0 },
  plains: { z: [2], k: [s(1.5, 1.15, 1.1), w(1.3, 1.15, 1.1), m(1.1, 1.25, 1)], w: ['abc', 'abbc'], heal: 0 },
  mountain: { z: [3], k: [w(1.45, 1.3, 1), w(1.6, 1.4, 1.1), m(1.2, 1.35, .95)], w: ['aac', 'abcc'], heal: .1 },
  dock: { z: [2, 3], k: [s(1.4, 1.2, 1), w(1.2, 1.2, 1), m(1.1, 1.25, .95)], w: ['abc', 'abbc'], heal: .25 },
  clocktower: { z: [2, 3], k: [s(1.6, 1.2, 1.1), w(1.4, 1.2, 1.1), m(1.2, 1.35, 1)], w: ['abc', 'abbc'], heal: 0 },
  abyss: { z: [3], k: [w(1.45, 1.4, .8), s(1.5, 1.4, .9), m(1.3, 1.5, .9)], w: ['abc', 'aabc'], heal: .1 },
};
const DAWN = [[w(1.4, 1.2, 1.1), w(1.45, 1.4, .8), m(1.1, 1.25, .95), m(1.3, 1.5, .9)], [w(1, 1.1, .9), w(.95, 1.1, .95), m(1.1, 1.1, 1), w(1.45, 1.4, .8)]];
const BOSS = { 1: [1, 1], 4: [1, 1], 8: [1.15, 1.05], 11: [1.4, 1.1], 12: [1.9, 1.2] }, ELITE = [2, 3, 6, 7, 10];
const FO = { slime: [40, 6, 1.3], warrior: [75, 10, 1.5], mage: [45, 9, 1.9] };
/// Waves with other head counts. Same mix (all three kinds first, melee in front); `keep` = same total hp and damage as the app's waves.
function resize(waves, size, keep) {
  if (!size) return waves;
  return waves.map((wave, i) => {
    const n = size[Math.min(i, size.length - 1)], out = []; const uniq = wave.filter((f, j) => wave.findIndex(g => g + '' === f + '') === j);
    const order = uniq.concat(wave.filter((f, j) => !uniq.includes(f) || uniq.indexOf(f) !== uniq.findIndex(g => g + '' === f + '')));
    for (let j = 0; j < n; j++) out.push(order[j % order.length].slice());
    out.sort((a, b) => (a[0] === 'mage') - (b[0] === 'mage'));
    if (keep) { const T = (L, f) => L.reduce((x, e) => x + f(e), 0), hp = e => FO[e[0]][0] * e[1], dps = e => FO[e[0]][1] * e[2] / (FO[e[0]][2] * e[3]);
      const kh = T(wave, hp) / T(out, hp), ka = T(wave, dps) / T(out, dps); out.forEach(e => { e[1] *= kh; e[2] *= ka; }); }
    return out; });
}
const BOSS_OF = { graveyard: 'skeleton_captain', antNest: 'ant_queen', wolfDen: 'wolf_alpha', mushroom: 'mushroom_lord', plains: 'orc_chief', dock: 'nol_captain', clocktower: 'clock_keeper', mountain: 'dragon_king', abyss: 'abyss_being' }, BOSS_NAME = { slime_king: '슬라임킹', skeleton_captain: '해골 기사단장', ant_queen: '여왕개미', wolf_alpha: '우두머리 늑대', mushroom_lord: '버섯 군주', orc_chief: '오크 대장', nol_captain: '놀 대장', clock_keeper: '시계탑 관리자', dragon_king: '용왕', abyss_being: '심연의 존재', dawn_guardian: '새벽 문 수호자' };
/// Boss moves: now = the app today, tele = wind-up of docs/38, rules = + 끊기 and 도발, slim = + only 슬라임킹 slams
const MOVES = { now: {}, tele: { tele: 1 }, rules: { tele: 1, cut: 1, taunt: 1 }, slim: { tele: 1, cut: 1, taunt: 1, oneSlam: 1 }, plan: { tele: 1, cut: 1, taunt: 1, oneSlam: 1, fix: 1, wait: 1 }, nowait: { tele: 1, cut: 1, taunt: 1, oneSlam: 1, fix: 1 } };
function encounter(n, room, elite, O) {
  if (n === 1) return { n, hard: O.plan ? O.plan.first || 1 : 1, w: resize([[s(.96, .82, 1), s(.96, .82, 1), s(.96, .82, 1)], [s(.96, .82, 1), m(.96, .82, 1), m(.96, .82, 1)]], O.size, O.keep).concat([[['king', .96, .82, 1]]]) };
  const r = R[room], extra = (r && n !== 12 && r.hp || 1), B12 = O.boss12 || O.plan && O.plan.boss12, boss = n === 12 && B12 ? [B12, BOSS[12][1]] : BOSS[n];
  let waves = n === 12 ? DAWN.map(x => x.map(y => y.slice())) : r.w.map(t => [...t].map(c => r.k['abc'.indexOf(c)].slice()));
  const P = O.plan && O.plan.nights[n];      // docs/32 §5: the first wave belongs to the room, the later waves to the night. l = light, h = heavy, r = ranged
  if (P && P.waves) { const role = O.plan.roles[room]; waves = [waves[0]].concat(P.waves.map(t => [...t].map(c => r.k['abc'.indexOf(role['lhr'.indexOf(c)])].slice()))); }
  waves = resize(waves, O.size, O.keep);
  const over = boss ? 1 + .05 / (1 + .11 * (n - 1)) : 1; waves.forEach(x => x.forEach(e => { e[1] *= extra * over; }));
  if (elite) { const e = waves[waves.length - 1][0]; e[1] *= 2.5; e[2] *= 1.3; e[4] = ['barrier', 'charge', 'summon', 'rage'][Math.floor(rnd() * 4)]; }
  const who = n === 12 ? 'dawn_guardian' : BOSS_OF[room], tune = O.plan && O.moves && O.moves.fix && O.plan.bosses && O.plan.bosses[who] || [1, 1];
  if (boss) waves.push([['king', boss[0] * over * tune[0], boss[1] * tune[1], 1]]);
  return { n, boss: n === 12 ? 'dawn_guardian' : BOSS_OF[room], hard: (P ? P.k : O.hard ? O.hard(n) : 1.45 - .022 * (n - 1)), w: waves };
}
/// One journey. The same three guests all the way (two on night 1). Records every night; `retry` keeps going after a lost night so late nights are measured too.
function journey(trio, front, O) {
  const out = []; let hp = null, room = 'graveyard', dead = 0, seen = [];
  const gift = {}; let sent = false; trio = trio.slice();
  for (let n = 1; n <= 12; n++) {
    if (O.sendoff && n === 8) { const out = trio.shift(), t = NEW.guests[out].theme, left = G.filter(g => g !== out && !trio.includes(g)); gift[t] = 1; trio.push(left[Math.floor(rnd() * left.length)]); sent = true; if (hp) hp[trio[2]] = 1; }      // docs/39 §4: the first guest with a 인연 leaves after night 7
    const zone = Math.ceil(n / 4), pool = Object.keys(R).filter(k => R[k].z.includes(zone)), fresh = pool.filter(k => !seen.includes(k));
    if (!BOSS[n]) { room = (fresh.length > 1 ? fresh : pool)[Math.floor(rnd() * (fresh.length > 1 ? fresh.length : pool.length))]; seen.push(room); }
    const elite = ELITE.includes(n) && rnd() < .7 * .5;      // a red door is there 70% of the time; half of the players take it
    if (n > 2 && !BOSS[n] && !elite && rnd() < .1) { if (hp) for (const k in hp) hp[k] = Math.min(1, hp[k] + .7); out.push(null); continue; }      // candle room or mystery door: no fight
    const party = n === 1 ? trio.slice(0, 2) : trio, enc = encounter(n, room, elite, O);
    const buff = { atk: O.grow[0] * (n - 1), hp: O.grow[1] * (n - 1), haste: Math.min(.5, O.grow[2] * (n - 1)) };
    if (gift.ember) buff.atk += .10; if (O.table && n >= 5) { const T = {}; [...trio.map(g => NEW.guests[g].theme), ...(NEW.num.keeperThemes)[front ? 0 : 1]].forEach(t => T[t] = (T[t] || 0) + 1); const lit = Object.values(T).filter(x => x > 1).length; buff.atk += .08 * lit; buff.hp += .08 * lit; }
    const hopes = n >= 5 ? trio : [], bonds = sent ? (n >= 11 && O.sendoff < 2 ? [trio[0], trio[2]] : n >= 10 ? [trio[0]] : []) : n >= 10 ? trio.slice(0, 2) : n >= 7 ? trio.slice(0, 1) : [];
    let f = null, tries = 0;
    while (tries < (O.retry ? 4 : 1)) { tries++; f = fight(O.lead && party.includes(O.lead) ? ['innkeeper', O.lead, ...party.filter(x => x !== O.lead)] : lineup(party, front), enc, enc.hard, { grow: [0, 0], buff, hp0: tries > 1 ? null : hp, hopes, bonds, gift, crest: n >= 5 && O.crest, moves: O.moves }); if (f.win) break; }
    if (tries > 1 || !f.win) dead = dead || n;
    if (!f.win && !O.retry) { out.push({ n, win: false, t: f.t }); break; }
    out.push(Object.assign({ n, win: f.win, first: tries === 1, t: f.t, elite, casts: f.casts, castBy: f.castBy, tally: f.tally, M: f.M, end: f.end, fallen: f.fallen, shields: f.shields, party: party.length + 1, who: BOSS[n] && (enc.boss || 'slime_king'), cuts: f.cuts, foes: enc.w.slice(0, 2).map(x => x.length), boss: !!BOSS[n] }));
    const heal = .6 + (n > 1 && R[room] ? R[room].heal : 0) + (trio.includes('bathkeeper') ? .1 : 0);
    hp = {}; for (const id of ['innkeeper', ...trio]) hp[id] = Math.min(1, (f.end[id] == null ? 1 : f.end[id]) + heal);
  }
  return { trio, front, nights: out, dead };
}
module.exports = { journey, encounter, R };

// ---- wishes: what one won night adds to the 소망, and whether the 소원 scene happened. Goals live in wishes.json.
const HOPE = {
  hunter: r => r.castBy.hunter || 0, witch: r => r.M.witch.filter(x => x[0] >= 2).length, dragon: r => r.M.lit, librarian: r => r.castBy.librarian || 0,
  tailor: r => r.tally.tailor || 0, potter: r => r.tally.potter || 0, giant: r => r.tally.giant || 0, swordsman: r => r.castBy.swordsman || 0,
  courier: r => 3 * (r.castBy.courier || 0), rabbit: r => r.castBy.rabbit || 0, clockmaker: r => r.M.given, bard: r => r.castBy.bard || 0,
  cook: r => r.tally.cook || 0, bathkeeper: r => r.tally.bathkeeper || 0, guide: r => r.castBy.guide || 0, ferryman: r => r.fallen ? 0 : 1 };
const minEnd = r => Math.min(...Object.values(r.end));
const WISH = {      // value of the scene; the wish needs value >= goal
  hunter: r => r.M.bossShots,
  witch: r => Math.max(0, ...r.M.witch.map(x => x[0])), dragon: r => r.M.burn3, librarian: r => r.M.marks, tailor: r => r.shields, potter: r => r.end.potter > 0 ? r.M.breaks : 0,
  giant: r => r.end.giant > 0 ? r.M.giantHits : 0, swordsman: r => r.M.waveEnds.filter(x => x === 'swordsman').length, courier: r => -r.t, rabbit: r => r.end.rabbit > 0 ? r.tally.rabbit || 0 : 0, clockmaker: r => -r.M.win4,
  bard: r => r.M.song, cook: r => minEnd(r), bathkeeper: r => r.M.rescue, guide: r => r.elite ? 1 : 0, ferryman: r => r.fallen ? 0 : 1 - r.M.low };

if (!isMainThread) { if (workerData.value) { const out = []; for (const i of workerData.list) for (const g of trios[i]) { const v = [0, 0, 0]; for (const e of S.ENC) { const line = lineup(trios[i], i % 2); [{}, { hopes: [g] }, { hopes: [g], bonds: [g] }].forEach((o, k) => { v[k] += S.power(line, e, 24, o) / 3; }); } out.push([g, v[1] - v[0], v[2] - v[0]]); } parentPort.postMessage(out); }
  else if (workerData.journey) { const { list, per, O, pick } = workerData; if (O.blast) NEW.num.blast = O.blast; if (O.hardExpr) O.hard = eval(O.hardExpr);
  const res = []; for (const i of list) for (let j = 0; j < per; j++) { const q = trios[i].slice().sort(() => rnd() - .5), J = journey(q, j % 2, O); res.push(pick === 'rec' ? { trio: J.trio, dead: J.dead, nights: J.nights.map(r => r && r.win ? { n: r.n, boss: r.boss, t: r.t, g: Object.fromEntries(J.trio.slice(0, r.party - 1).map(g => [g, [HOPE[g](r), WISH[g](r)]])) } : null) } : { trio: J.trio, front: J.front, dead: J.dead, nights: J.nights.map(r => r && { n: r.n, win: r.win, first: r.first, t: r.t, boss: r.boss, casts: r.casts, end: r.end, who: r.who, cuts: r.cuts, witch: r.M && r.M.witch }) }); }
  parentPort.postMessage(res); } }
const run = (O, per, pick) => { const n = Math.min(8, Math.max(2, require('os').cpus().length >> 1)); return Promise.all(Array.from({ length: n }, (_, k) => new Promise((ok, no) => {
  const list = trios.map((_, i) => i).filter(i => i % n === k); new Worker(__filename, { workerData: { journey: true, mode: 'design', runs: 1, design: { num: NEW.num, guests: NEW.guests }, seed: 1, list, per, O, pick } }).on('message', ok).on('error', no); }))).then(x => x.flat()); };

const GROW = { 보통: [.075, .06, .02], 잘키움: [.10, .08, .025] };      // attack, hp, attack interval per night. A picked stat card gives +12% / +12% / -8%
const pct = x => (x * 100).toFixed(0).padStart(3) + '%';
async function clear(O, per = 4) { const J = await run(O, per); const surv = n => J.filter(j => !j.dead || j.dead > n).length / J.length; return { J, rate: surv(12), z1: surv(4), z2: surv(8), surv }; }
const byGuest = J => { const all = J.filter(j => !j.dead).length / J.length; return G.map(g => { const L = J.filter(j => j.trio.includes(g)); return [g, L.filter(j => !j.dead).length / L.length - all]; }).sort((a, b) => b[1] - a[1]); };

if (isMainThread && require.main === module) (async () => {
  const mode = process.argv[2] || 'clear', extra = process.argv.find(a => a.startsWith('--hard=')), hardExpr = extra && 'n => ' + extra.slice(7), size = process.argv.find(a => a.startsWith('--size=')), b12 = process.argv.find(a => a.startsWith('--boss12=')), blast = process.argv.find(a => a.startsWith('--blast=')), mvArg = process.argv.find(a => a.startsWith('--moves=')), base = { moves: mvArg && MOVES[mvArg.slice(8)], blast: blast && +blast.slice(8), plan: process.argv.includes('--plan') && JSON.parse(require('fs').readFileSync(require('path').join(__dirname, 'nights.json'), 'utf8')), grow: GROW.보통, boss12: b12 && +b12.slice(9), hardExpr, size: size && size.slice(7).split(',').map(Number), keep: true };
  if (mode === 'clear') for (const g in GROW) { const c = await clear({ ...base, grow: GROW[g] }, process.argv.includes('--quick') ? 2 : 6);
    console.log(`[${g}] 완주 ${pct(c.rate)}  밤별 생존 ` + Array.from({ length: 12 }, (_, i) => pct(c.surv(i + 1))).join(' '));
    const T = n => mean(c.J.flatMap(j => j.nights.filter(r => r && r.n === n && r.win).map(r => r.t)).concat([])); console.log('  이긴 전투 길이(초) ' + Array.from({ length: 12 }, (_, i) => T(i + 1).toFixed(0)).join(' '));
    console.log('  손님별 완주율 차이(%p) ' + byGuest(c.J).map(x => NAME[x[0]] + ' ' + (x[1] * 100).toFixed(0)).join(', ')); }
  if (mode === 'nights') { const [J, Jg] = [await run({ ...base, retry: true }, 6), await run({ ...base, grow: GROW.잘키움, retry: true }, 4)], at = (L, n) => L.map(j => [j.trio, j.nights[n - 1]]).filter(x => x[1] && x[1].win);
    const left = r => mean(Object.values(r.end)), dead = r => Object.values(r.end).some(v => v <= 0) ? 1 : 0, first = L => L.filter(x => x[1].first).length / L.length, eff = {};
    for (let n = 1; n <= 12; n++) { const L = at(J, n), all = mean(L.map(x => left(x[1]))); eff[n] = Object.fromEntries(G.map(g => { const w = L.filter(x => x[0].includes(g)); return [g, w.length ? mean(w.map(x => left(x[1]))) - all : 0]; })); }
    for (let n = 1; n <= 12; n++) { const L = at(J, n), K = at(Jg, n), d = G.map(g => [g, eff[n][g] - mean(Object.values(eff).map(e => e[g]))]).sort((a, b) => b[1] - a[1]), show = L2 => L2.map(x => NAME[x[0]] + ' ' + (x[1] * 100).toFixed(0)).join(', ');
      console.log(String(n).padStart(2) + '밤  이길 확률 ' + pct(first(L)) + ' / ' + pct(first(K)) + '  시간 ' + mean(L.map(x => x[1].t)).toFixed(0) + '초  남은 체력 ' + pct(mean(L.map(x => left(x[1])))) + '  누군가 쓰러짐 ' + pct(mean(L.map(x => dead(x[1])))) + '  빛나는 손님: ' + show(d.slice(0, 4)) + ' | 힘든 손님: ' + show(d.slice(-3))); }
    for (const n of [4, 8, 11, 12]) { const L = at(J, n), K = at(Jg, n), ids = [...new Set(L.map(x => x[1].who))]; console.log('  ' + n + '밤 보스별 이길 확률: ' + ids.map(id => { const a = L.filter(x => x[1].who === id), b = K.filter(x => x[1].who === id); return BOSS_NAME[id] + ' ' + pct(first(a)).trim() + '/' + pct(first(b)).trim() + ' (' + mean(a.map(x => x[1].t)).toFixed(0) + '초)'; }).join(', ')); }
    const gi = J.filter(j => j.trio.includes('giant')).flatMap(j => j.nights.filter(r => r && r.boss)); console.log('  거인이 있을 때 보스전 한 번에 끊기 ' + mean(gi.map(r => r.cuts || 0)).toFixed(2) + '회'); }
  if (mode === 'waves') { const only = (process.argv.find(a => a.startsWith('--only=')) || '--only=').slice(7);
  for (const [name, O] of [['지금 3+4', {}], ['3+3 총량 유지', { size: [3, 3], keep: true }], ['3+3 그냥 줄임', { size: [3, 3], keep: false }], ['4+4 총량 유지', { size: [4, 4], keep: true }], ['4+5 총량 유지', { size: [4, 5], keep: true }], ['5+6 총량 유지', { size: [5, 6], keep: true }], ['4+5 그냥 늘림', { size: [4, 5], keep: false }], ['지금 3+4, 폭발 150', { blast: 150 }], ['4+4, 폭발 150', { size: [4, 4], keep: true, blast: 150 }]].filter(x => x[0].includes(only))) {
    const c = await clear({ ...base, size: undefined, ...O }, 3), nw = c.J.flatMap(j => j.nights).filter(r => r && r.win), W = nw.flatMap(r => r.witch).filter(x => x[1] > 1), g = byGuest(c.J);
    const sd = Math.sqrt(mean(g.map(x => x[1] ** 2))), of = id => ((g.find(x => x[0] === id)[1]) * 100).toFixed(0);
    console.log(name.padEnd(16) + ` 완주 ${pct(c.rate)}  전투 ${mean(nw.map(r => r.t)).toFixed(0)}초  손님 편차 ${(sd * 100).toFixed(1)}%p  마녀 ${of('witch')} 용 ${of('dragon')} 사냥꾼 ${of('hunter')} 검사 ${of('swordsman')}  폭발당 ${mean(W.map(x => x[0])).toFixed(2)}마리  3마리+ ${pct(W.filter(x => x[0] >= 3).length / W.length)}  4마리+ ${pct(W.filter(x => x[0] >= 4).length / W.length)}`); } }
  if (mode === 'value') { const k = 8, L = trios.map((_, i) => i).filter(i => i % 3 === 0), part = await Promise.all(Array.from({ length: k }, (_, j) => new Promise((ok, no) => new Worker(__filename, { workerData: { journey: true, value: true, mode: 'design', runs: 1, design: { num: NEW.num, guests: NEW.guests }, seed: j * 77 + 5, list: L.filter((_, i) => i % k === j) } }).on('message', ok).on('error', no)))), all = part.flat();
    console.log('파티 전투력이 오르는 정도: 소망만 / 소망+소원'); for (const g of G) { const v = all.filter(x => x[0] === g), p = i => ((2 ** mean(v.map(x => x[i])) - 1) * 100).toFixed(1).padStart(5) + '%'; console.log(NAME[g].padEnd(6, '　') + p(1) + ' / ' + p(2)); } }
  if (mode === 'wishes') {
    const goals = JSON.parse(require('fs').readFileSync(require('path').join(__dirname, 'wishes.json'), 'utf8')), lead = process.argv.find(a => a.startsWith('--lead=')), J = await run({ ...base, retry: true, lead: lead && lead.slice(7) }, 8, 'rec');
    console.log('손님      소망(처음부터)  소원(처음부터)  12밤까지 소원 | 5밤 합류: 소망·소원 달성 | 소원 장면이 나올 확률 1~4 / 5~8 / 9~12밤 | 하룻밤 소망 진행 중앙값 2·6·10밤');
    const show2 = x => x > 12 ? '못 이룸' : x + '밤', med = L => L.length ? L.slice().sort((a, b) => a - b)[L.length >> 1] : NaN;
    for (const g of G) { const q = goals[g], L = J.filter(j => j.trio.includes(g));
      const play = from => L.map(j => { let sum = 0, h = 0, goal = Math.max(1, Math.round(q.hope * (from > 8 ? .4 : from > 4 ? .6 : 1))); for (let n = from; n <= 12; n++) { const r = j.nights[n - 1], v = r && r.g[g]; if (!v) continue; if (h && v[1] >= q.wish) return [h, n]; sum += v[0]; if (!h && sum >= goal) h = n; } return [h || 99, 99]; });
      const a = play(1), b = play(5), show = x => x > 12 ? ' - ' : String(x).padStart(2) + '밤', p = (lo, hi) => { const v = L.flatMap(j => j.nights.filter(r => r && r.n >= lo && r.n <= hi && r.g[g]).map(r => r.g[g][1])); return pct(v.filter(x => x >= q.wish).length / v.length); };
      const at = n => med(L.map(j => j.nights[n - 1]).filter(r => r && r.g[g]).map(r => r.g[g][0]));
      console.log(NAME[g].padEnd(6, '　') + show(med(a.map(x => x[0]))) + '           ' + show(med(a.map(x => x[1]))) + '           ' + pct(a.filter(x => x[1] <= 12).length / a.length) + '          | ' + pct(b.filter(x => x[0] <= 12).length / b.length) + ' ' + pct(b.filter(x => x[1] <= 12).length / b.length) + ' | ' + [p(1, 4), p(5, 8), p(9, 12)].join(' / ') + ' | ' + [at(2), at(6), at(10)].map(x => x.toFixed(0)).join(' ')); }
    if (process.argv.includes('--scan')) for (const g of G) { const v = J.flatMap(j => j.nights.filter(r => r && r.n >= 4 && r.n <= 9 && r.g[g]).map(r => r.g[g][1])).sort((a, b) => b - a), at = p => +v[Math.floor(v.length * p)].toFixed(2); console.log('  ' + NAME[g].padEnd(6, '　') + ' 4~9밤에 상위 15·25·35·45·60% 값: ' + [.15, .25, .35, .45, .6].map(at).join(' · ')); }
    const when = J.map(j => j.trio.map(g => { const q = goals[g]; let sum = 0, h = 0; for (const r of j.nights) { const v = r && r.g[g]; if (!v) continue; if (h && v[1] >= q.wish) return r.n; sum += v[0]; if (sum >= q.hope) h = 1; } return 99; }).sort((a, b) => a - b)), cnt = when.map(x => x.filter(n => n < 99).length);
    console.log('첫 소원 중앙값 ' + show2(med(when.map(x => x[0]))) + ' · 두 번째 ' + show2(med(when.map(x => x[1]))) + ' · 세 번째 ' + show2(med(when.map(x => x[2]))));
    console.log('같은 손님 3명으로 12밤을 다 갔을 때 이룬 소원 수: 평균 ' + mean(cnt).toFixed(2) + ' · 0개 ' + [0, 1, 2, 3].map(k => pct(cnt.filter(x => x === k).length / cnt.length)).join(' · ')); }
})();
