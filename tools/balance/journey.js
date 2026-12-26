#!/usr/bin/env node
/* 15-night journey check (docs/game/03, docs/game/06). Uses the fight of sim.js with the REAL rooms, waves, bosses and enemy scale of the app.
   node tools/balance/journey.js waves      foes per wave (3 / 4 / 5 / 6) and the witch's blast
   node tools/balance/journey.js clear      clear rate and where journeys end
   node tools/balance/journey.js wishes     when 소망 and 소원 come true (goals: wishes.json)
   node tools/balance/journey.js value      how much stronger a party gets from 소망 and 소원
   node tools/balance/journey.js nights     win chance, time and which guests shine, night by night
   --plan uses the night plan of nights.json (docs/game/06 §5) in any mode
   --moves=now|tele|rules|slim   boss moves and elite abilities: as in the app / with wind-up / + 끊기·도발 / + only 슬라임킹 slams (docs/game/08)
   --moves=skills   plan + what the app does since 2026-12-23: foes share their blows out, every boss has a skill of its own
   --moves=plan|nowait   slim + bosses levelled with nights.json "bosses" [hp, atk], front-row moves reach the back when the front is empty + 거인 holds 쿵! for a wind-up / the same without holding
   node tools/balance/journey.js items [ids]  clear rate with one card or relic held from night 5 on, against the same journeys without it (level 3 unless --level)
   node tools/balance/journey.js syn        how much stronger enemies a party holds with one synergy alone at 2 / 3 guests, against none   --n=400
   node tools/balance/journey.js cards      whole journeys with the rewards, shop and gold of the app; the player picks by items.json   --levels=0,1,2
   Options: --hard=<enemy strength by night n>  --boss12=<final boss hp>  --blast=<witch radius>  --size=a,b  --quick  --scan  --lead=<guest in front>
   Candidate of docs/game/06: "--hard=n===1?1.1:1.5" --boss12=1.5 --blast=150. Without --hard and --boss12 the app's present numbers are used.
   Not modelled: events, changing guests, where the player puts the guests. */
const { Worker, isMainThread, workerData, parentPort } = require('worker_threads');
const S = require('./sim.js'), { G, NAME, NEW, trios, mean, fight, lineup } = S;
const rnd = Math.random;
// the shape of a journey, as in JourneyState.swift: zones of five nights, room bosses on 5, 10 and 14, the dawn door on 15
const LAST = 15, zoneOf = n => Math.min(3, Math.ceil(n / 5)), THEMES = ['ember', 'wall', 'step', 'warm'];

// waves of JourneyState.encounter, stats of BattleScene.variant: [kind, hp x, atk x, cooldown x]
const s = (h, a, c) => ['slime', h, a, c], w = (h, a, c) => ['warrior', h, a, c], m = (h, a, c) => ['mage', h, a, c];
const R = {
  graveyard: { z: [1], k: [w(.95, 1.1, .95), w(1.3, .95, 1.2), m(.8, 1.2, .9)], w: ['aac', 'abbc'], heal: 0 },
  antNest: { z: [1], k: [s(.9, 1, .8), w(1.1, 1.05, 1), m(.9, 1.1, .9)], w: ['aaac', 'aabc'], heal: .25, hp: .9 },
  wolfDen: { z: [2], k: [w(1, 1.1, .9), s(.8, 1, .8), m(.8, 1.15, .85)], w: ['abc', 'aabc'], heal: .1 },
  mushroom: { z: [1], k: [s(1.3, 1, 1.1), w(1.1, 1.15, 1), m(1.1, 1.1, 1)], w: ['abc', 'abcc'], heal: 0 },
  plains: { z: [2], k: [s(1.5, 1.15, 1.1), w(1.3, 1.15, 1.1), m(1.1, 1.25, 1)], w: ['abc', 'abbc'], heal: 0 },
  mountain: { z: [3], k: [w(1.45, 1.3, 1), w(1.6, 1.4, 1.1), m(1.2, 1.35, .95)], w: ['aac', 'abcc'], heal: .1 },
  dock: { z: [2], k: [s(1.4, 1.2, 1), w(1.2, 1.2, 1), m(1.1, 1.25, .95)], w: ['abc', 'abbc'], heal: .25 },
  clocktower: { z: [3], k: [s(1.6, 1.2, 1.1), w(1.4, 1.2, 1.1), m(1.2, 1.35, 1)], w: ['abc', 'abbc'], heal: 0 },
  frost: { z: [3], k: [s(1.55, 1.35, .95), w(1.35, 1.3, .85), m(1.2, 1.4, .95), w(1.6, 1.4, 1.1)], w: ['abc', 'adbc'], heal: 0 },
  theater: { z: [2], k: [s(1.5, 1.2, 1), w(1.1, 1.15, .9), m(1.1, 1.25, 1), w(1.35, 1.2, 1.1)], w: ['abc', 'adbc'], heal: 0 },
  library: { z: [3], k: [s(1.4, 1.2, 1), w(1.2, 1.2, 1), m(1.1, 1.3, 1), w(1.4, 1.2, 1.1)], w: ['abc', 'adbc'], heal: 0 },
  rooms: { z: [1], k: [s(1.1, 1.05, .9), w(1.05, 1.05, 1), m(.9, 1.1, .9), w(1.2, 1, 1.15)], w: ['abc', 'adbc'], heal: 0 },
  abyss: { z: [3], k: [w(1.45, 1.4, .8), s(1.5, 1.4, .9), m(1.3, 1.5, .9)], w: ['abc', 'aabc'], heal: .1 },
};
const DAWN = [[w(1.4, .95, 1.1), w(1.45, 1.1, .8), m(1.1, 1, .95), m(1.3, 1.2, .9)], [w(1, 1.1, .9), w(.95, 1.1, .95), m(1.1, 1.1, 1), w(1.45, 1.4, .8)]];
const BOSS = Object.assign({ 1: [1, 1], 5: [1.25, 1.3], 10: [1.4, 1.4], 14: [1.7, 1.35], 15: [1.9, 1.73] }, process.env.BOSS ? JSON.parse(process.env.BOSS) : {}), ELITE = [2, 4, 7, 9, 12];
/// `JourneyState.nightK`: how much stronger every foe is on top of the plain growth per night
const K = process.env.K ? JSON.parse(process.env.K) : [0, 1.33, 1.39, 1.41, 1.43, 1.41, 1.46, 1.48, 1.51, 1.52, 1.55, 1.6, 1.61, 1.63, 1.62, 1.57];
/// `JourneyState.roomScale` and `bossScale` of the app: [hp, attack] so that the rooms of one zone, and the bosses of one night, are about as hard
const ROOM = Object.assign({ graveyard: [.92, .88], antNest: [1.15, 1.1], wolfDen: [1.06, 1.05], theater: [.97, .97], mountain: [.9, .92], clocktower: [1.1, 1.08], library: [1.12, 1.12], frost: [1.02, 1.02], abyss: [.9, .88] }, process.env.ROOM ? JSON.parse(process.env.ROOM) : {}), GUARD = Object.assign({ skeleton_captain: [0.8, 0.94], ant_queen: [0.96, 1.19], empty_butler: [0.96, 1.3], mushroom_lord: [1, 1.24], orc_chief: [0.95, 1.14], puppet_master: [0.97, 1.21], wolf_alpha: [1.15, 1.36], nol_captain: [1, 1.16], abyss_being: [0.92, 1.29], blank_archivist: [1.12, 1.2], clock_keeper: [1.05, 1.57], dragon_king: [0.92, 1.08], frost_stag: [1.08, 1.4] }, process.env.GUARD ? JSON.parse(process.env.GUARD) : {});
/// Seconds between two blows, against 1.8 (`Spec.cooldown` of each boss in the app, docs/game/27)
const TEMPO = { skeleton_captain: .94, wolf_alpha: .78, mushroom_lord: 1.06, orc_chief: 1.22, nol_captain: .89, clock_keeper: .89, dawn_guardian: .83, dragon_king: 1.17, frost_stag: 1.06, puppet_master: .94, empty_butler: .83 };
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
const BOSS_OF = { graveyard: 'skeleton_captain', antNest: 'ant_queen', wolfDen: 'wolf_alpha', mushroom: 'mushroom_lord', plains: 'orc_chief', dock: 'nol_captain', clocktower: 'clock_keeper', mountain: 'dragon_king', abyss: 'abyss_being', frost: 'frost_stag', theater: 'puppet_master', library: 'blank_archivist', rooms: 'empty_butler' }, BOSS_NAME = { frost_stag: '서리 사슴왕', puppet_master: '인형 단장', blank_archivist: '지워진 기록관', empty_butler: '빈방의 집사', slime_king: '슬라임킹', skeleton_captain: '해골 기사단장', ant_queen: '여왕개미', wolf_alpha: '우두머리 늑대', mushroom_lord: '버섯 군주', orc_chief: '오크 대장', nol_captain: '놀 대장', clock_keeper: '시계탑 관리자', dragon_king: '용왕', abyss_being: '심연의 존재', dawn_guardian: '새벽 문 수호자' };
/// Boss moves: now = the app today, tele = wind-up of docs/game/08, rules = + 끊기 and 도발, slim = + only 슬라임킹 slams
const MOVES = { now: {}, tele: { tele: 1 }, rules: { tele: 1, cut: 1, taunt: 1 }, slim: { tele: 1, cut: 1, taunt: 1, oneSlam: 1 }, plan: { tele: 1, cut: 1, taunt: 1, oneSlam: 1, fix: 1, wait: 1 }, skills: { tele: 1, cut: 1, taunt: 1, oneSlam: 1, fix: 1, wait: 1, skills: 1 }, nowait: { tele: 1, cut: 1, taunt: 1, oneSlam: 1, fix: 1 } };
/// every foe from night 2 on, by difficulty (NightLevel.tough in the app)
const TOUGH = process.env.TOUGH ? JSON.parse(process.env.TOUGH) : [1, 1.02, 1.05, 1.15, 1.21, 1.26];
/// how much of it already counts on nights 2-5 (NightLevel.early)
const EARLY = +process.env.EARLY || .4;
function encounter(n, room, elite, O) {
  if (n === 1) return { n, hard: O.plan ? O.plan.first || 1 : 1, w: resize([[s(.96, .82, 1), s(.96, .82, 1), s(.96, .82, 1)], [s(.96, .82, 1), m(.96, .82, 1), m(.96, .82, 1)]], O.size, O.keep).concat([[['king', .96, .82, 1]]]) };
  const r = R[room], extra = (r && n !== LAST && r.hp || 1), B12 = O.boss12 || O.plan && O.plan.boss12, boss = n === LAST && B12 ? [B12, BOSS[LAST][1]] : BOSS[n];
  let waves = n === LAST ? DAWN.map(x => x.map(y => y.slice())) : r.w.map(t => [...t].map(c => r.k['abcd'.indexOf(c)].slice()));
  const P = O.plan && O.plan.nights[n];      // docs/game/06 §5: the first wave belongs to the room, the later waves to the night. l = light, h = heavy, r = ranged
  if (P && P.waves) { const role = O.plan.roles[room]; waves = [waves[0]].concat(P.waves.map(t => [...t].map(c => r.k['abc'.indexOf(role['lhr'.indexOf(c)])].slice()))); }
  waves = resize(waves, O.size, O.keep);
  const over = boss ? 1 + .05 / (1 + .11 * (n - 1)) : 1; const rs = n !== LAST && ROOM[room] || [1, 1]; waves.forEach(x => x.forEach(e => { e[1] *= extra * over * rs[0]; e[2] *= rs[1]; }));
  // docs/game/05 §1, `--level=1..5`: rules of the longer nights, each on top of the ones before
  const LV = +process.env.LEVEL || 0;
  if (LV >= 1 && n >= 3 && !boss) waves.slice(0, LV >= 5 ? 2 : 1).forEach((x, i) => { const e = x[elite && i === waves.length - 1 ? 1 : 0]; e[1] *= 1.2; e[2] *= 1.4; });
  if (LV >= 4 && n >= (+process.env.EXTRA_FROM || 11)) waves[0].push(R[room] && n !== LAST ? r.k[0].map((v, i) => i === 1 ? v * extra * over * rs[0] : i === 2 ? v * rs[1] : v) : DAWN[0][0].slice());
  if (elite) { const e = waves[waves.length - 1][0]; e[1] *= 2.5; e[2] *= 1.3; e[4] = ['barrier', 'charge', 'summon', 'rage'][Math.floor(rnd() * 4)]; }
  const who = n === LAST ? 'dawn_guardian' : BOSS_OF[room], tune = O.plan && O.moves && O.moves.fix && O.plan.bosses && O.plan.bosses[who] || GUARD[who] || [1, 1];
  if (boss) waves.splice(1, 1);      // docs/game/27: one ordinary wave, then the boss
  if (boss) waves.push([['king', boss[0] * over * tune[0], boss[1] * tune[1], TEMPO[who] || 1]]);
  return { n, boss: n === LAST ? 'dawn_guardian' : BOSS_OF[room], hard: (n < 6 ? 1 + (TOUGH[LV] - 1) * EARLY : TOUGH[LV]) * (P ? P.k : O.hard ? O.hard(n) : K[n]), w: waves };
}
// ---- cards and relics, read from the app so the numbers never drift apart
const SHOP = (() => { const src = require('fs').readFileSync(require('path').join(__dirname, '../../ios/PickyGuestsInn/ShopData.swift'), 'utf8'), out = {}, num = (l, k) => { const m = l.match(new RegExp('[ (]' + k + ': (-?[\\d.]+)')); return m ? +m[1] : null; }, str = (l, k) => { const m = l.match(new RegExp(k + ': "([^"]*)"')); return m && m[1]; };
  for (const l of src.split('\n')) { const m = l.match(/Shop(Card|Relic)\(id: "(\w+)", name: "([^"]+)"/); if (!m) continue;
    out[m[2]] = m[1] === 'Relic' ? { id: m[2], name: m[3], relic: true, base: num(l, 'base'), kind: str(l, 'kind'), grade: ['common', 'uncommon', 'rare', 'epic'].indexOf(l.match(/grade: \.(\w+)/)[1]) } : { id: m[2], name: m[3], grade: ['common', 'uncommon', 'rare', 'epic'].indexOf(l.match(/grade: \.(\w+)/)[1]), atk: (num(l, 'attack') || 1) - 1, hp: (num(l, 'hp') || 1) - 1, haste: (num(l, 'haste') || 1) - 1, heal: num(l, 'heal') || 0, cursed: / cursed: true/.test(l), rule: str(l, 'rule'), guest: str(l, 'needsGuest'), syn: { 불씨: 'ember', 방벽: 'wall', 발걸음: 'step', 온기: 'warm' }[str(l, 'needsSynergy')], pair: (l.match(/pair: \["(\w+)", "(\w+)"\]/) || []).slice(1, 3) }; }
  return out; })();
const count = (trio, front, rules = [], keep) => { const T = { ember: 0, wall: 0, step: 0, warm: 0 }; [...trio.map(g => NEW.guests[g].theme), ...(keep || S.keeperPick(trio, front ? 0 : 1))].forEach(t => T[t]++); for (const [c, t] of [['e_ember', 'ember'], ['e_wall', 'wall'], ['e_step', 'step'], ['e_warm', 'warm']]) if (rules.includes(c) && T[t]) T[t]++; if (rules.includes('x_lone')) for (const t in T) T[t] = Math.min(1, T[t]); return T; };
const lit = T => Object.values(T).filter(n => n >= 2).length, fits = (c, trio, T) => (!c.guest || c.guest === 'innkeeper' || trio.includes(c.guest)) && (!c.syn || T[c.syn] >= 2) && (!c.pair || c.pair.every(g => trio.includes(g))), mine = c => c.guest || c.syn || c.pair && c.pair.length;
const PRICE = [30, 45, 85, 150], ODDS = n => n <= 4 ? [55, 35, 10, 0] : n <= 9 ? [35, 40, 20, 5] : [20, 40, 30, 10], some = L => L[Math.floor(rnd() * L.length)];
const pickW = L => { if (!L.length) return null; const w = c => mine(c) ? 2 : 1; let x = rnd() * L.reduce((a, c) => a + w(c), 0); for (const c of L) if ((x -= w(c)) < 0) return c; return L[0]; };
let VALUE = {}; try { VALUE = JSON.parse(require('fs').readFileSync(require('path').join(__dirname, 'items.json'), 'utf8')); } catch (e) {}
/// What the player owns in a `cards` journey. O.cards = how far the player's judgement is off, in %p.
function purse(O, trio, front) {
  const LV = +process.env.LEVEL || 0, P = { atk: 0, hp: 0, haste: 0, gold: 0, rules: (O.rules || []).filter(() => false), streak: 0, rolls: 0, gamble: -1, epics: 0 };
  const own = id => P.rules.includes(id), T = () => count(trio, front, P.rules, P.keep), healAll = f => { for (const k in P.hpNow) if (P.hpNow[k] > 0) P.hpNow[k] = f < 0 ? Math.max(.1, P.hpNow[k] + f) : Math.min(1, P.hpNow[k] + f); }, avg = () => P.hpNow ? mean(Object.values(P.hpNow)) : 1;
  const pool = () => { const t = T(); return Object.values(SHOP).filter(c => !c.relic && c.id !== 'x_tight' && c.id !== 'e_chair' && !(c.id === 'x_lone' && Math.max(...Object.values(t)) >= 4) && !(c.rule && own(c.id)) && !(c.grade === 3 && P.epics >= 2) && fits(c, trio, t)); }, relics = () => Object.values(SHOP).filter(c => c.relic && !own(c.id));
  const relic = (n, but = []) => { const L = relics().filter(c => !but.includes(c) && (n >= 5 || c.grade < 3)); let x = rnd() * 100, g = 0; const o = n <= 4 ? [45, 40, 15, 0] : [35, 35, 23, 7]; for (; g < 3; g++) if ((x -= o[g]) < 0) break; for (; g >= 0; g--) { const q = L.filter(c => c.grade === g); if (q.length) return some(q); } return some(L); };
  const worth = c => { let v = VALUE[c.id] == null ? 0 : VALUE[c.id]; if (c.heal > 0) v = c.heal * 20 * (avg() < .6 ? 1 : 0); if (c.guest || c.syn) v += 0; return v + (c.relic && O.relics != null ? O.relics : O.cards || 0) * (rnd() + rnd() + rnd() - 1.5) * 2; };      // O.relics: judgement on 소품 alone (journey.js audit)
  P.take = c => { if (!c) return; if (c.relic) { P.rules.push(c.id); return; } if (c.rule) P.rules.push(c.id); if (c.grade === 3) P.epics++; if (c.id === 'x_gamble') { P.gold += 120; P.gamble = P.n; } const k = c.cursed && own('k_clean') ? .5 : 1, bad = (d, b) => b ? d * k : d; P.atk += bad(c.atk, c.atk < 0); P.hp += bad(c.hp, c.hp < 0); P.haste -= bad(c.haste, c.haste > 0); if (c.heal) healAll(bad(c.heal, c.heal < 0)); };
  const draw = (L, n) => { let x = rnd() * 100, g = 0; for (; g < 3; g++) if ((x -= ODDS(n)[g]) < 0) break; for (; g >= 0; g--) { const q = pickW(L.filter(c => c.grade === g)); if (q) return q; } return null; };
  const deal = (n, gift, elite, boss, only) => { const all = pool(), good = all.filter(c => !c.cursed), bad = all.filter(c => c.cursed); if (elite && !boss) { const o = []; for (let i = 0; i < 3; i++) { const q = relic(n, o); if (q) o.push(q); } return o; }
    let size = Math.min(5, 3 + (LV >= 2 ? 1 : 0) + (boss ? 1 : 0) + (gift === 'choice' ? 1 : 0) + ({ relic: 1, fit: 1, rare: 1, curse: 2 }[gift] || 0) + (trio.includes('ferryman') ? 1 : 0) + (own('k_hourglass') ? 1 : 0)); if (P.gamble === n - 1) size = Math.max(2, size - 1);
    const o = [SHOP[some(['c_blade', 'c_coat', 'c_gear'])]], add = c => { if (c && !o.includes(c)) o.push(c); }, rare = good.filter(c => c.grade >= 2);
    if (boss) add(pickW(good.filter(c => c.grade === (rnd() < .3 ? 3 : 2))) || pickW(rare)); if (gift === 'relic') add(relic(n, o)); if (gift === 'fit') add(pickW(good.filter(mine)) || pickW(rare)); if (gift === 'rare' || gift === 'curse') add(pickW(rare.filter(c => c.grade === 2))); if (gift === 'curse') add(some(bad));
    for (let i = 0; o.length < size && i < 80; i++) { const x = n === 1 ? 0 : rnd() * 100; add(x < 65 ? draw(good, n) : x < 90 ? (only ? draw(good, n) : relic(n, o)) : n >= 3 ? some(bad) : null); } return o; };
  const choose = L => L.map(c => [c, worth(c)]).sort((a, b) => b[1] - a[1])[0];
  /// After a won night: gold, reward(s), rest, shop. Returns the hp fractions of the next night.
  P.after = (n, end, gift, elite, boss, bonds, tip, base) => { P.n = n; P.hpNow = end; let g = 8 + n * 2 + (boss ? 40 : 0) + bonds * 10; if (elite) g = Math.round(g * 1.5); g += ({ gold: 45, purse: 25 }[gift] || 0) + tip; if (own('k_key')) g = Math.round(g * 1.4); if (own('k_coin')) g += 50 * bonds; if (LV >= 3 && (boss || n === 1)) g += 30; if (own('x_curfew') && P.fast) g += 40; if (elite && own('k_cane')) g += 20; if (own('cu_map')) g += Math.round((({ gold: 45, purse: 25 }[gift] || 0) + tip) * .5); if (own('cu_receipt') && Object.values(end).every(v => v > 0)) g += 12; P.gold += g + (P.tips || 0);
    const zoneN = zoneOf(n), keys = own('k_twokeys') && (P.keys || 0) < zoneN; if (keys) P.keys = zoneN; const picks = (LV >= 4 && (n === 5 || n === 10) ? 2 : 1) + (keys ? 1 : 0); if (own('k_window') && !elite && !boss) { const g2 = some(GIFTS); P.gold += { gold: 45, purse: 25 }[g2] || 0; if (g2 === 'heal') healAll(.25); }
    for (let i = 0; i < picks; i++) { let best = choose(deal(n, gift, elite, boss, i > 0)); const cost = own('k_dice') || gift === 'choice' ? 0 : 20 + 10 * P.rolls; if (best && best[1] < 3 && P.gold >= cost) { P.gold -= cost; if (cost) P.rolls++; best = choose(deal(n, gift, elite, boss, i > 0)); }
      if (!best || best[1] < (own('k_purse') ? 2 : 0)) { P.gold += own('k_purse') ? 60 : 15; if (own('k_purse')) healAll(.15); } else P.take(best[0]); }
    let h = base + (gift === 'heal' ? .25 : gift === 'purse' || gift === 'shop' ? .1 : 0) * (own('cu_map') ? 1.5 : 1) - (own('cc_grit') ? .1 : 0); if (own('cc_aftercare')) h *= .9; const worst = Object.keys(P.hpNow).sort((a, b) => P.hpNow[a] - P.hpNow[b])[0]; for (const k in P.hpNow) P.hpNow[k] = Math.min(1, P.hpNow[k] + (own('k_stove') || own('k_cushion') && k === worst ? 1 : h));
    const open = gift === 'shop' || own('k_card') || n > 1 && (boss || P.streak >= 2 || rnd() < .3); P.streak = open ? 0 : P.streak + 1; if (!open) return P.hpNow;
    const zone = zoneOf(n), price = b => Math.round(b * (1 + .1 * (zone - 1)) * (own('k_ledger') ? .85 : 1)), all = pool().filter(c => !c.cursed), rares = all.filter(c => c.grade === 2);
    if (avg() < .6 && P.gold >= 50) { P.gold -= 50; healAll(.8); } else if (avg() < .8 && P.gold >= 25) { P.gold -= 25; healAll(.4); }
    let stock = all.filter(c => c.grade < 2).sort(() => rnd() - .5).slice(0, 2).concat(pickW(all.filter(c => c.grade === (zone >= 2 && rnd() < .2 ? 3 : 2))) || pickW(rares) || [], own('k_scale') ? pickW(rares) || [] : [], relic(n) || []);
    stock = [...new Set(stock)].map(c => [c, worth(c), price(c.relic ? c.base : PRICE[c.grade])]).filter(x => x[1] > 1.5).sort((a, b) => b[1] / b[2] - a[1] / a[2]);
    for (const [c, , cost] of stock) if (P.gold >= cost && !(c.grade === 3 && P.epics >= 2)) { P.gold -= cost; P.take(c); } return P.hpNow; };
  P.table = () => own('e_table') ? .08 * lit(T()) : 0; P.coin = () => own('cr_coin') ? Math.min(.25, Math.floor(P.gold / 5) * .01) : 0; P.own = own; return P; }
const GIFTS = ['relic', 'gold', 'fit', 'heal', 'choice', 'purse', 'shop', 'rare', 'curse'], TIP = (r, z) => r === 'clocktower' ? 20 : r === 'mountain' ? 25 : r === 'abyss' ? 30 : 0;
/// One journey. The same three guests all the way (two on night 1). Records every night; `retry` keeps going after a lost night so late nights are measured too.
function journey(trio, front, O) {
  const out = []; let hp = null, room = 'graveyard', dead = 0, seen = [];
  const gift = {}; let sent = false; trio = trio.slice(); const P = O.cards != null ? purse(O, trio, front) : null, held = O.rules || [];
  let keep = THEMES.slice().sort(() => rnd() - .5).slice(0, 2), five = 0;      // 루미에: two at random on the first night, between the nights the player may turn one at random and does so when that is better on average (TURN=always|never to compare); a synergy of five holds hers
  const turn = () => { const T = count(trio, front, P ? P.rules : n0 >= (O.from || 5) ? held : [], keep), loose = keep.filter(t => T[t] < 5); if (!loose.length) return; const rules = P ? P.rules : [], val = k => Object.values(count(trio, front, rules, k)).reduce((a, n) => a + [0, 0, 1, 2, 3.5, 9, 9][n], 0), swap = (o, x) => keep.map(t => t === o ? x : t); if (process.env.TURN === 'never' || process.env.TURN !== 'always' && mean(loose.flatMap(o => THEMES.filter(t => !keep.includes(t)).map(x => val(swap(o, x))))) <= val(keep)) return; const out = some(loose), next = some(THEMES.filter(t => !keep.includes(t))); keep = keep.map(t => t === out ? next : t); if (P) P.keep = keep; }; let n0 = 0; if (P) P.keep = keep;
  for (let n = 1; n <= LAST; n++) { if (n > 1) turn(); n0 = n;
    if (O.sendoff && n === 10) { const out = trio.shift(), t = NEW.guests[out].theme, left = G.filter(g => g !== out && !trio.includes(g)); gift[t] = 1; trio.push(left[Math.floor(rnd() * left.length)]); sent = true; if (hp) hp[trio[2]] = 1; }      // docs/game/04 §4: the first guest with a 인연 leaves after night 7
    const zone = zoneOf(n), pool = Object.keys(R).filter(k => R[k].z.includes(zone)), fresh = pool.filter(k => !seen.includes(k));
    if (!BOSS[n]) { room = (fresh.length > 1 ? fresh : pool)[Math.floor(rnd() * (fresh.length > 1 ? fresh.length : pool.length))]; seen.push(room); }
    const elite = ELITE.includes(n) && rnd() < .7 * .5;      // a red door is there 70% of the time; half of the players take it
    if (n > 2 && !BOSS[n] && !elite && rnd() < .1) { if (hp) for (const k in hp) hp[k] = Math.min(1, hp[k] + .7); out.push(null); continue; }      // candle room or mystery door: no fight
    const party = n === 1 ? trio.slice(0, 2) : trio, enc = encounter(n, room, elite, O);
    const more = +process.env.LEVEL >= 4 ? (n > 5) + (n > 10) : 0;      // one more card after nights 5 and 10
    const buff = { atk: O.grow[0] * (n - 1) + more * .075, hp: O.grow[1] * (n - 1) + more * .06, haste: Math.min(.5, O.grow[2] * (n - 1)) };
    let rules = ['none'].concat(n >= (O.from || 5) ? held : []);
    if (P) { if (n === (O.from || 5)) held.forEach(id => { if (SHOP[id] && !P.own(id)) P.take(SHOP[id]); }); rules = rules.concat(P.rules); buff.atk = P.atk + P.table() + P.coin(); buff.hp = P.hp + P.table(); buff.haste = Math.min(.5, P.haste); }
    else if (n >= (O.from || 5)) for (const id of held) { const c = SHOP[id]; if (!c) continue; if (!c.relic) { buff.atk += c.atk; buff.hp += c.hp; buff.haste -= c.haste; if (c.heal && n === (O.from || 5) && hp) for (const k in hp) hp[k] = Math.max(.1, Math.min(1, hp[k] + c.heal)); } if (id === 'e_table') { const L = lit(count(trio, front, held, keep)); buff.atk += .08 * L; buff.hp += .08 * L; } if (id === 'cr_coin') buff.atk += .12; }
    if (gift.ember) buff.atk += .10; if (O.table && n >= 5) { const T = {}; [...trio.map(g => NEW.guests[g].theme), ...S.keeperPick(trio, front ? 0 : 1)].forEach(t => T[t] = (T[t] || 0) + 1); const lit = Object.values(T).filter(x => x > 1).length; buff.atk += .08 * lit; buff.hp += .08 * lit; }
    const early = rules.includes('k_wish') ? 1 : 0, soon = early + (rules.includes('e_promise') ? 1 : 0), hopes = n >= 5 - early ? trio : [], bonds = sent ? (n >= 13 && O.sendoff < 2 ? [trio[0], trio[2]] : n >= 12 ? [trio[0]] : []) : n >= 13 - soon ? trio : n >= 10 - soon ? trio.slice(0, 2) : n >= 7 - soon ? trio.slice(0, 1) : [];
    const lit5 = Object.values(count(trio, front, P ? P.rules : n >= (O.from || 5) ? held : [], keep)).some(x => x >= 5) && n > 1; if (lit5 && !five) five = n;
    let f = null, tries = 0;
    while (tries < (O.retry ? 4 : 1)) { tries++; f = fight(O.lead && party.includes(O.lead) ? ['innkeeper', O.lead, ...party.filter(x => x !== O.lead)] : lineup(party, front), enc, enc.hard, { grow: [0, 0], buff, hp0: tries > 1 ? null : hp, hopes, bonds, gift, keep, crest: n >= 5 && O.crest, moves: O.moves, rules, force: O.force }); if (f.win) break; if (P && P.own('k_spring') && !P.sprung) { P.sprung = true; f = fight(lineup(party, front), enc, enc.hard, { grow: [0, 0], buff, hp0: hp, hopes, bonds, gift, keep, moves: O.moves, rules }); if (f.win) break; } }
    if (tries > 1 || !f.win) dead = dead || n;
    if (!f.win && !O.retry) { out.push({ n, win: false, t: f.t }); break; }
    out.push(Object.assign({ n, room, win: f.win, first: tries === 1, t: f.t, elite, casts: f.casts, castBy: f.castBy, tally: f.tally, M: f.M, end: f.end, fallen: f.fallen, shields: f.shields, party: party.length + 1, who: BOSS[n] && (enc.boss || 'slime_king'), cuts: f.cuts, foes: enc.w.slice(0, 2).map(x => x.length), boss: !!BOSS[n] }));
    const heal = (+process.env.LEVEL >= 5 ? (+process.env.HEAL5 || .45) : +process.env.LEVEL >= 2 ? .5 : .6) + (n > 1 && R[room] ? R[room].heal : 0) + (trio.includes('bathkeeper') ? .1 : 0);
    if (P) { if (n === LAST) break; const roomy = !BOSS[n] && n > 1 && !elite, g = roomy ? (O.cards < 3 ? some(GIFTS) : some(GIFTS)) : null, e = {}; for (const id of ['innkeeper', ...trio]) e[id] = f.end[id] == null ? 1 : f.end[id];
      P.fast = f.t <= 60; hp = P.after(n, e, g, elite, !!BOSS[n], n === 6 || n === 9 || n === 12 ? 1 : 0, roomy ? TIP(room, zone) : 0, (LV2 => LV2 >= 5 ? (+process.env.HEAL5 || .45) : LV2 >= 2 ? .5 : .6)(+process.env.LEVEL || 0) + (BOSS[n] ? .1 : 0) + (trio.includes('bathkeeper') ? .1 : 0)); if (n === LAST - 1) out.push({ n: 14.5, own: P.rules.slice(), gold: P.gold, atk: P.atk, hpB: P.hp, haste: P.haste, win: true }); continue; }
    hp = {}; for (const id of ['innkeeper', ...trio]) hp[id] = Math.min(1, (f.end[id] == null ? 1 : f.end[id]) + heal);
  }
  return { trio, front, nights: out, dead, five };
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
  const res = []; for (const i of list) for (let j = 0; j < per; j++) { const q = trios[i].slice().sort(() => rnd() - .5), J = journey(q, j % 2, O); res.push(pick === 'rec' ? { trio: J.trio, dead: J.dead, nights: J.nights.map(r => r && r.win ? { n: r.n, boss: r.boss, t: r.t, g: Object.fromEntries(J.trio.slice(0, r.party - 1).map(g => [g, [HOPE[g](r), WISH[g](r)]])) } : null) } : { trio: J.trio, front: J.front, dead: J.dead, five: J.five, nights: J.nights.map(r => r && { room: r.room, own: r.own, gold: r.gold, atk: r.atk, hpB: r.hpB, haste: r.haste, n: r.n, win: r.win, first: r.first, t: r.t, boss: r.boss, casts: r.casts, end: r.end, who: r.who, cuts: r.cuts, witch: r.M && r.M.witch }) }); }
  parentPort.postMessage(res); } }
const run = (O, per, pick) => { const n = Math.min(8, Math.max(2, require('os').cpus().length >> 1)); return Promise.all(Array.from({ length: n }, (_, k) => new Promise((ok, no) => {
  const list = trios.map((_, i) => i).filter(i => !O.only || O.only.includes(i)).filter((_, i) => i % n === k); new Worker(__filename, { workerData: { journey: true, mode: 'design', runs: 1, design: { num: NEW.num, guests: NEW.guests }, seed: 1, list, per, O, pick } }).on('message', ok).on('error', no); }))).then(x => x.flat()); };

const GROW = { 보통: [.075, .06, .02], 잘키움: [.10, .08, .025] };      // attack, hp, attack interval per night. A picked stat card gives +12% / +12% / -8%
const pct = x => (x * 100).toFixed(0).padStart(3) + '%';
async function clear(O, per = 4) { const J = await run(O, per); const surv = n => J.filter(j => !j.dead || j.dead > n).length / J.length; return { J, rate: surv(LAST), z1: surv(5), z2: surv(10), surv }; }
const byGuest = J => { const all = J.filter(j => !j.dead).length / J.length; return G.map(g => { const L = J.filter(j => j.trio.includes(g)); return [g, L.filter(j => !j.dead).length / L.length - all]; }).sort((a, b) => b[1] - a[1]); };

/// Trios in which a card can be offered (its guest is there, its synergy is lit) and enough journeys on them.
const sorted = t => trios.map((x, i) => i).filter(i => t(trios[i])), rateOf = async (O, want) => { const only = O.only || trios.map((_, i) => i), J = await run({ ...O, only }, Math.max(1, Math.ceil(want / only.length))); return [J.filter(j => !j.dead).length / J.length, J.length, J]; };
if (isMainThread && require.main === module) (async () => {
  const lv = process.argv.find(a => a.startsWith('--level=')); if (lv) process.env.LEVEL = lv.slice(8);
  const mode = process.argv[2] || 'clear', extra = process.argv.find(a => a.startsWith('--hard=')), hardExpr = extra && 'n => ' + extra.slice(7), size = process.argv.find(a => a.startsWith('--size=')), b12 = process.argv.find(a => a.startsWith('--boss12=')), blast = process.argv.find(a => a.startsWith('--blast=')), mvArg = process.argv.find(a => a.startsWith('--moves=')), base = { moves: mvArg && MOVES[mvArg.slice(8)], blast: blast && +blast.slice(8), plan: process.argv.includes('--plan') && JSON.parse(require('fs').readFileSync(require('path').join(__dirname, 'nights.json'), 'utf8')), grow: GROW.보통, boss12: b12 && +b12.slice(9), hardExpr, size: size && size.slice(7).split(',').map(Number), keep: true };
  const want = +((process.argv.find(a => a.startsWith('--n=')) || '--n=2400').slice(4));
  if (mode === 'items') { if (!lv) process.env.LEVEL = 3; }
  if (mode === 'syn') { const hold = async O => { let m = 0, step = .28, sum = 0, w = 0; for (let i = 0; i < 7; i++) { const q = (await rateOf({ ...O, hardExpr: 'n => (' + hardExpr.slice(5) + ') * ' + Math.exp(m) }, want))[0] - .5; if (i > 2) { sum += m + q * .8; w++; } m += Math.max(-1, Math.min(1, q * 4)) * step; step = Math.max(.08, step * .7); } return Math.exp(sum / w); };      // enemy strength at which half of the journeys are cleared
    const only2 = (process.argv.find(a => a.startsWith('--only=')) || '--only=ember,wall,step,warm').slice(7).split(',');
    for (const t of only2) { const only = sorted(x => x.filter(g => NEW.guests[g].theme === t).length === 2), v = []; for (const k of [0, 2, 3, 4, 5]) v.push(await hold({ ...base, only, force: { [t]: k } })); console.log(t.padEnd(6) + ' 없음 ×' + v[0].toFixed(2) + '  2명 +' + ((v[1] / v[0] - 1) * 100).toFixed(0) + '%' + [2, 3, 4].map(i => '  ' + (i + 1) + '명 +' + ((v[i] / v[0] - 1) * 100).toFixed(0) + '%').join('')); } }
  if (mode === 'five') for (const t of THEMES) {      // three guests of one synergy, its crest from night `from` on: what happens once five are lit?
    const only = trios.map((x, i) => i).filter(i => trios[i].every(g => NEW.guests[g].theme === t)), J = await run({ ...base, cards: 4, only, rules: ['e_' + t], from: 6 }, Math.ceil(want / 4 / only.length)), F = J.filter(j => j.five), lost = F.filter(j => j.dead);
    console.log(t.padEnd(6) + ' 전체 완주 ' + pct(J.filter(j => !j.dead).length / J.length) + '  다섯이 켜진 여정 ' + pct(F.length / J.length) + '  켜진 뒤 완주 ' + (100 - 100 * lost.length / F.length).toFixed(1) + '% (' + F.length + '판)  진 밤 ' + Array.from({ length: LAST }, (_, i) => lost.filter(j => j.dead === i + 1).length).join(' ') + '  켜진 밤 전투 ' + mean(F.flatMap(j => j.nights.filter(r => r && r.t && r.n >= j.five).map(r => r.t))).toFixed(0) + '초'); }
  if (mode === 'rooms') { const J = await run({ ...base, cards: 5, retry: true }, Math.ceil(want / 560)), L = J.flatMap(j => j.nights.filter(r => r && r.t)), left = r => mean(Object.values(r.end)), row = (name, x) => name.padEnd(18) + ' 첫 승리 ' + (100 * x.filter(r => r.first).length / x.length).toFixed(1) + '%  남은 체력 ' + (100 * mean(x.map(left))).toFixed(0) + '%  ' + mean(x.map(r => r.t)).toFixed(0) + '초  ' + x.length;
    for (const z of [1, 2, 3]) for (const r of Object.keys(R).filter(k => R[k].z[0] === z)) console.log(z + ' ' + row(r, L.filter(x => x.room === r && !BOSS[x.n])));
    for (const n of [1, 5, 10, 14, 15]) for (const w of [...new Set(L.filter(x => x.n === n).map(x => x.who))].sort()) console.log(n + '밤 ' + row(w, L.filter(x => x.n === n && x.who === w))); }
  if (mode === 'items') { const ids = (process.argv[3] && !process.argv[3].startsWith('--') ? process.argv[3].split(',') : Object.keys(SHOP)), kept = {}, full = process.argv.includes('--cards') ? { cards: 4 } : {};
    for (const id of ids) { const c = SHOP[id], key = c.guest && c.guest !== 'innkeeper' ? 'g' + c.guest : c.syn ? 's' + c.syn : c.pair && c.pair.length ? 'p' + c.id : 'all', only = key === 'all' ? null : sorted(x => c.pair && c.pair.length ? c.pair.every(g => x.includes(g)) : c.guest ? x.includes(c.guest) : count(x, 1)[c.syn] >= 2);
      if (!kept[key]) kept[key] = await rateOf({ ...base, ...full, only }, want * 3); const v = await rateOf({ ...base, ...full, only, rules: [id] }, want); console.log([id, c.name, c.relic ? '소품' : c.cursed ? '저주' : ['일반', '고급', '희귀', '에픽'][c.grade], ((v[0] - kept[key][0]) * 100).toFixed(1), pct(kept[key][0]).trim(), v[1]].join('\t')); } }
  if (mode === 'cards') for (const l of (process.argv.find(a => a.startsWith('--levels=')) || '--levels=0,1,2,3,4,5').slice(9).split(',')) { process.env.LEVEL = l; const o = [], more = []; for (const k of [8, 2]) { const v = await rateOf({ ...base, cards: k }, want), at = v[2].flatMap(j => j.nights.filter(r => r && r.own)); o.push(pct(v[0])); more.push('공격+' + (mean(at.map(r => r.atk)) * 100).toFixed(0) + ' 체력+' + (mean(at.map(r => r.hpB)) * 100).toFixed(0) + ' 간격-' + (mean(at.map(r => r.haste)) * 100).toFixed(0) + ' 규칙 ' + mean(at.map(r => r.own.length)).toFixed(1) + '장 골드 ' + mean(at.map(r => r.gold)).toFixed(0)); if (process.argv.includes('--where')) more.push('쓰러진 밤 ' + Array.from({ length: LAST }, (_, i) => v[2].filter(j => j.dead === i + 1).length).join(' ')); } console.log('난이도 ' + l + '  보통 ' + o[0] + '  잘 고름 ' + o[1] + '  | ' + more.join(' / ')); }
  if (mode === 'audit') {      // docs/game/05: random picks against good picks (cards and 소품 apart), then combos, synergies and guests. --levels=0,3,5 --n=2400
    const MAK = 999, GOOD = 2, ofT = g => NEW.guests[g].theme, TN = { ember: '불씨', wall: '방벽', step: '발걸음', warm: '온기' }, win = L => L.filter(j => !j.dead).length / L.length;
    const shape = t => { const c = {}; t.forEach(g => c[ofT(g)] = (c[ofT(g)] || 0) + 1); const v = Object.values(c).sort((a, b) => b - a); return v.join('+'); };
    const where = L => Array.from({ length: LAST }, (_, i) => L.filter(j => j.dead === i + 1).length), zoneDead = L => [5, 10, 15].map((e, i) => pct(L.filter(j => j.dead && j.dead <= e && j.dead > e - 5).length / L.length).trim()).join('/');
    const levels = (process.argv.find(a => a.startsWith('--levels=')) || '--levels=0,1,2,3,4,5').slice(9).split(',');
    console.log('[1] 고르는 방식별 완주율 (구역1/2/3에서 진 비율)');
    const keepJ = {};
    for (const l of levels) { process.env.LEVEL = l; const row = [];
      for (const [name, c, r] of [['둘 다 막', MAK, MAK], ['카드만 잘', GOOD, MAK], ['소품만 잘', MAK, GOOD], ['둘 다 잘', GOOD, GOOD]]) { const v = await rateOf({ ...base, cards: c, relics: r }, want); row.push(name + ' ' + pct(v[0]).trim() + ' (' + zoneDead(v[2]) + ')'); if (name === '둘 다 막' || name === '둘 다 잘') keepJ[l + name] = v[2]; }
      console.log('난이도 ' + l + '  ' + row.join('  |  ')); }
    const L3 = levels.includes('3') ? '3' : levels[Math.floor(levels.length / 2)];
    for (const name of ['둘 다 막', '둘 다 잘']) { const J = keepJ[L3 + name]; if (!J) continue;
      console.log('\n[2] 조합 모양 (난이도 ' + L3 + ', ' + name + ')  3 = 한 시너지 3명, 2+1, 1+1+1');
      for (const sh of ['3', '2+1', '1+1+1']) { const x = J.filter(j => shape(j.trio) === sh); if (x.length) console.log('  ' + sh.padEnd(6) + pct(win(x)) + '  (' + x.length + '판)'); }
      console.log('[3] 시너지별 (그 시너지 손님 2명 이상)');
      for (const t of THEMES) { const x = J.filter(j => j.trio.filter(g => ofT(g) === t).length >= 2), y = J.filter(j => j.trio.filter(g => ofT(g) === t).length === 3); console.log('  ' + TN[t].padEnd(4, '　') + ' 2명+ ' + pct(win(x)) + '  3명 ' + (y.length ? pct(win(y)) : '  -  ') + '  (' + x.length + '판)'); }
      console.log('[4] 손님별 완주율 (그 손님이 있는 판 - 전체, %p)');
      const all = win(J), gs = G.map(g => { const x = J.filter(j => j.trio.includes(g)); return [g, win(x) - all, x.length]; }).sort((a, b) => b[1] - a[1]);
      console.log('  전체 ' + pct(all).trim() + '  ' + gs.map(x => NAME[x[0]] + '(' + TN[ofT(x[0])] + ') ' + (x[1] >= 0 ? '+' : '') + (x[1] * 100).toFixed(1)).join(', '));
      const tr = {}; for (const j of J) { const k = j.trio.slice().sort().join(','); (tr[k] = tr[k] || []).push(j); }
      const T = Object.entries(tr).filter(x => x[1].length >= 5).map(x => [x[0], win(x[1]), x[1].length]).sort((a, b) => b[1] - a[1]), nm = k => k.split(',').map(g => NAME[g]).join('·');
      console.log('[5] 3인 조합 상위/하위 5 (5판 이상, ' + T.length + '조합)');
      console.log('  상위 ' + T.slice(0, 5).map(x => nm(x[0]) + ' ' + pct(x[1]).trim()).join(', ')); console.log('  하위 ' + T.slice(-5).map(x => nm(x[0]) + ' ' + pct(x[1]).trim()).join(', '));
      console.log('  쓰러진 밤 ' + where(J).join(' ')); } }
  if (mode === 'clear') for (const g in GROW) { const c = await clear({ ...base, grow: GROW[g] }, process.argv.includes('--quick') ? 2 : 6);
    console.log(`[${g}] 완주 ${pct(c.rate)}  밤별 생존 ` + Array.from({ length: LAST }, (_, i) => pct(c.surv(i + 1))).join(' '));
    const T = n => mean(c.J.flatMap(j => j.nights.filter(r => r && r.n === n && r.win).map(r => r.t)).concat([])); console.log('  이긴 전투 길이(초) ' + Array.from({ length: LAST }, (_, i) => T(i + 1).toFixed(0)).join(' '));
    console.log('  손님별 완주율 차이(%p) ' + byGuest(c.J).map(x => NAME[x[0]] + ' ' + (x[1] * 100).toFixed(0)).join(', ')); }
  if (mode === 'nights') { const [J, Jg] = [await run({ ...base, retry: true }, 6), await run({ ...base, grow: GROW.잘키움, retry: true }, 4)], at = (L, n) => L.map(j => [j.trio, j.nights[n - 1]]).filter(x => x[1] && x[1].win);
    const left = r => mean(Object.values(r.end)), dead = r => Object.values(r.end).some(v => v <= 0) ? 1 : 0, first = L => L.filter(x => x[1].first).length / L.length, eff = {};
    for (let n = 1; n <= LAST; n++) { const L = at(J, n), all = mean(L.map(x => left(x[1]))); eff[n] = Object.fromEntries(G.map(g => { const w = L.filter(x => x[0].includes(g)); return [g, w.length ? mean(w.map(x => left(x[1]))) - all : 0]; })); }
    for (let n = 1; n <= LAST; n++) { const L = at(J, n), K = at(Jg, n), d = G.map(g => [g, eff[n][g] - mean(Object.values(eff).map(e => e[g]))]).sort((a, b) => b[1] - a[1]), show = L2 => L2.map(x => NAME[x[0]] + ' ' + (x[1] * 100).toFixed(0)).join(', ');
      console.log(String(n).padStart(2) + '밤  이길 확률 ' + pct(first(L)) + ' / ' + pct(first(K)) + '  시간 ' + mean(L.map(x => x[1].t)).toFixed(0) + '초  남은 체력 ' + pct(mean(L.map(x => left(x[1])))) + '  누군가 쓰러짐 ' + pct(mean(L.map(x => dead(x[1])))) + '  빛나는 손님: ' + show(d.slice(0, 4)) + ' | 힘든 손님: ' + show(d.slice(-3))); }
    for (const n of [5, 10, 14, 15]) { const L = at(J, n), K = at(Jg, n), ids = [...new Set(L.map(x => x[1].who))]; console.log('  ' + n + '밤 보스별 이길 확률: ' + ids.map(id => { const a = L.filter(x => x[1].who === id), b = K.filter(x => x[1].who === id); return BOSS_NAME[id] + ' ' + pct(first(a)).trim() + '/' + pct(first(b)).trim() + ' (' + mean(a.map(x => x[1].t)).toFixed(0) + '초)'; }).join(', ')); }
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
    const show2 = x => x > 15 ? '못 이룸' : x + '밤', med = L => L.length ? L.slice().sort((a, b) => a - b)[L.length >> 1] : NaN;
    for (const g of G) { const q = goals[g], L = J.filter(j => j.trio.includes(g));
      const play = from => L.map(j => { let sum = 0, h = 0, goal = Math.max(1, Math.round(q.hope * (from > 10 ? .4 : from > 5 ? .6 : 1))); for (let n = from; n <= 15; n++) { const r = j.nights[n - 1], v = r && r.g[g]; if (!v) continue; if (h && v[1] >= q.wish) return [h, n]; sum += v[0]; if (!h && sum >= goal) h = n; } return [h || 99, 99]; });
      const a = play(1), b = play(6), show = x => x > 15 ? ' - ' : String(x).padStart(2) + '밤', p = (lo, hi) => { const v = L.flatMap(j => j.nights.filter(r => r && r.n >= lo && r.n <= hi && r.g[g]).map(r => r.g[g][1])); return pct(v.filter(x => x >= q.wish).length / v.length); };
      const at = n => med(L.map(j => j.nights[n - 1]).filter(r => r && r.g[g]).map(r => r.g[g][0]));
      console.log(NAME[g].padEnd(6, '　') + show(med(a.map(x => x[0]))) + '           ' + show(med(a.map(x => x[1]))) + '           ' + pct(a.filter(x => x[1] <= 12).length / a.length) + '          | ' + pct(b.filter(x => x[0] <= 12).length / b.length) + ' ' + pct(b.filter(x => x[1] <= 12).length / b.length) + ' | ' + [p(1, 4), p(5, 8), p(9, 12)].join(' / ') + ' | ' + [at(2), at(6), at(10)].map(x => x.toFixed(0)).join(' ')); }
    if (process.argv.includes('--scan')) for (const g of G) { const v = J.flatMap(j => j.nights.filter(r => r && r.n >= 4 && r.n <= 9 && r.g[g]).map(r => r.g[g][1])).sort((a, b) => b - a), at = p => +v[Math.floor(v.length * p)].toFixed(2); console.log('  ' + NAME[g].padEnd(6, '　') + ' 4~9밤에 상위 15·25·35·45·60% 값: ' + [.15, .25, .35, .45, .6].map(at).join(' · ')); }
    const when = J.map(j => j.trio.map(g => { const q = goals[g]; let sum = 0, h = 0; for (const r of j.nights) { const v = r && r.g[g]; if (!v) continue; if (h && v[1] >= q.wish) return r.n; sum += v[0]; if (sum >= q.hope) h = 1; } return 99; }).sort((a, b) => a - b)), cnt = when.map(x => x.filter(n => n < 99).length);
    console.log('첫 소원 중앙값 ' + show2(med(when.map(x => x[0]))) + ' · 두 번째 ' + show2(med(when.map(x => x[1]))) + ' · 세 번째 ' + show2(med(when.map(x => x[2]))));
    console.log('같은 손님 3명으로 15밤을 다 갔을 때 이룬 소원 수: 평균 ' + mean(cnt).toFixed(2) + ' · 0개 ' + [0, 1, 2, 3].map(k => pct(cnt.filter(x => x === k).length / cnt.length)).join(' · ')); }
})();
