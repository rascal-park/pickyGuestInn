#!/usr/bin/env node
/* Guest and synergy balance check (docs/game/03). Compares the CURRENT battle rules (mirror of BattleScene.swift at c4df0ce)
   with the mana/skill DESIGN of docs/game/03. Approximation: no cards, relics, elite or room-boss moves (only the slam).
   node tools/balance/sim.js [current|design] [fights per measurement] [--synergy | --bonds | --all-bonds] [--grow=attack,hp per night]
   Measure = "power": the enemy strength multiplier at which a party wins half of its fights (staircase search). 100 = average party. */
const { Worker, isMainThread, workerData, parentPort } = require('worker_threads');
const MODE = isMainThread ? process.argv[2] || 'design' : workerData.mode, RUNS = isMainThread ? (parseInt(process.argv[3], 10) || 14) : workerData.runs;
let seed = isMainThread ? 7 : workerData.seed; const rnd = () => { seed = (seed * 1664525 + 1013904223) >>> 0; return seed / 4294967296; };
const W = 844, SLOT = [[238, 175], [218, 100], [135, 205], [118, 128], [176, 152], [60, 170]];   // 5th and 6th: only for tools/balance/journey.js (the app has 4)
const dist = (a, b) => Math.hypot(a.x - b.x, (a.y - b.y) * 1.6);
const G = ['hunter','witch','tailor','clockmaker','bard','cook','swordsman','librarian','potter','courier','ferryman','giant','bathkeeper','guide','rabbit','dragon'];
const NAME = { innkeeper:'루미에', hunter:'사냥꾼', witch:'마녀', tailor:'재단사', clockmaker:'시계공', bard:'음유시인', cook:'요리사', swordsman:'검사', librarian:'사서', potter:'도공', courier:'배달부', ferryman:'뱃사공', giant:'거인', bathkeeper:'목욕탕지기', guide:'안내인', rabbit:'토끼', dragon:'용' };

// [hp, atk, cooldown, ranged]
const CUR = { innkeeper:[120,8,1.2,1], hunter:[80,14,1,1], tailor:[95,6,1.4,0], witch:[70,12,1.8,1], clockmaker:[63,10,1.8,1], bard:[68,11,1,1], cook:[114,5,1.68,0],
  swordsman:[105,7,1.26,0], librarian:[56,14,2.16,1], potter:[124,5,1.54,0], courier:[64,10,.7,1], ferryman:[80,13,1,1], giant:[171,7,2.1,0], bathkeeper:[105,5,1.54,0], guide:[72,10,1,1], rabbit:[56,11,.8,1], dragon:[56,19,2.34,1] };
// front preference (higher stands in front)
const TANK = { giant:9, potter:8, swordsman:7, cook:6, bathkeeper:5, tailor:4, ferryman:3, dragon:2, bard:1 };

// DESIGN: stats by role + mana cost + themes. Attack +10 mana, hit taken +5 (at most once per 0.5 s).
const NEW = isMainThread ? JSON.parse(require('fs').readFileSync(require('path').join(__dirname, 'design.json'), 'utf8')) : workerData.design;
if (isMainThread && process.env.DES) Object.assign(NEW.num, JSON.parse(process.env.DES));      // try other numbers without touching design.json

const FO = { slime:[40,6,1.3,0], warrior:[75,10,1.5,0], mage:[45,9,1.9,1], king:[400,14,1.8,0] };
const ENC = [   // night, waves [kind, hp x, atk x, cd x], boss hp x, boss atk x
  { n:3, w:[[['warrior',1,1.1,.9],['slime',.8,1,.8],['mage',.8,1.15,.85]],[['warrior',1,1.1,.9],['warrior',1,1.1,.9],['slime',.8,1,.8],['mage',.8,1.15,.85]]] },
  { n:8, w:[[['slime',1.5,1.15,1.1],['warrior',1.3,1.15,1.1],['mage',1.1,1.25,1]],[['slime',1.5,1.15,1.1],['warrior',1.3,1.15,1.1],['warrior',1.3,1.15,1.1],['mage',1.1,1.25,1]],[['king',1.15,1.05,1]]] },
  { n:12, w:[[['warrior',1.4,1.2,1.1],['warrior',1.45,1.4,.8],['mage',1.1,1.25,.95],['mage',1.3,1.5,.9]],[['warrior',1,1.1,.9],['warrior',.95,1.1,.95],['mage',1.1,1.1,1],['warrior',1.45,1.4,.8]],[['king',1.9,1.2,1]]] } ];

const PAIRS = { fire:['hunter','witch'], needle:['tailor'], warp:['clockmaker','witch'], chorus:['bard'], meal:['cook','tailor'], blades:['swordsman','hunter'], tome:['librarian','witch'],
  shard:['potter','tailor'], express:['courier','hunter'], farewell:['ferryman'], bastion:['giant','potter'], warmth:['bathkeeper','cook'], beacon:['guide','ferryman'], dash:['rabbit','courier'],
  breath:['dragon','witch'], chime:['clockmaker','bard'], spring:['bathkeeper','rabbit'] };

// Room-boss moves and elite abilities (docs/game/09, docs/game/08). Only used when opt.moves is set (journey.js --moves). Minion: [kind, hp x, atk x, cooldown x, hp share]
const MINION = { slime:['slime',1,1,1,.6], wolf_pup:['slime',.8,1,.8,.8], skeleton:['warrior',.95,1.1,.95,.8], gate:['warrior',.95,1.1,.95,.7], ant:['slime',.9,1,.8,.7], nol_archer:['mage',1.1,1.25,.95,.7], eyeball:['mage',1.3,1.5,.9,.7], puppet:['slime',1.5,1.2,1,.5], walking_bag:['slime',1.1,1.05,.9,.7] };
/// Plain blows of the bosses with a timer (docs/game/27): sweep = the others of the row, pierce = who stands behind (or in front), splash = one more, double = twice the same
const BASIC = { skeleton_captain: ['sweep', .6], ant_queen: ['splash', .6], wolf_alpha: ['double', .6], mushroom_lord: ['splash', .6], orc_chief: ['sweep', .7], nol_captain: ['splash', .6], clock_keeper: ['pierce', .7], dragon_king: ['sweep', .7], abyss_being: ['splash', .7], frost_stag: ['pierce', .7], puppet_master: ['splash', .6], blank_archivist: ['pierce', .6], empty_butler: ['double', .6], dawn_guardian: ['sweep', .8] };
const EVERY = { skeleton_captain:[9,9], ant_queen:[15,10], wolf_alpha:[12,8], mushroom_lord:[7,6], orc_chief:[10,10], nol_captain:[10,8], clock_keeper:[12,8], dragon_king:[15,15], abyss_being:[8,8], dawn_guardian:[10,20], frost_stag:[9,8], puppet_master:[9,8], blank_archivist:[9,8], empty_butler:[11,9] };
/// The two synergies of 루미에. keeperFree: the player picks them (3 before 2 before nothing); otherwise they follow her row.
function keeperPick(party, lum) {
  if (!NEW.num.keeperFree) return (NEW.num.keeperThemes || [['wall'], ['ember']])[lum];
  const n = t => party.filter(g => NEW.guests[g] && NEW.guests[g].theme === t).length, v = { 0: 0, 1: 2, 2: 3, 3: 0 };
  return ['ember', 'warm', 'wall', 'step'].sort((a, b) => v[n(b)] - v[n(a)]).slice(0, 2);
}
/// Cards and relics (opt.rules = ids of ShopData.swift). Numbers that may be tuned; the app has the same ones in BattleScene.swift.
const RV = { cc_opener:1.6, cc_finisher:[1.5,.4], cc_focus:.08, cc_relay:.6, cc_crowd:[.5,4], cc_revenge:[.3,.3], c_dagger:2.2, r_wind:18, r_morn:.15, c_scarf:.6, cc_duel:.55, r_fang:[.04,10], r_wall:1.22,
  k_fire:1.35, sc_fire:[2,5,2], e_promise:1.25, sc_needle:[3,5,.3], sc_gate:14, k_shield:1.2, sc_chorus:.02, sc_lunar:[3,.7], sc_table:.15, sc_steam:1.24, e_keys:.8, x_blood:[.04,3], x_glass:.22, crest:[1,1.1,2,1.1],
  c_socks:.1, c_whetstone:.15, c_candle:10, cc_broom:[3,1], cc_peek:1.6, cc_tea:2, cc_firewood:6, cc_snack:.06, cc_stance:[3,.7], r_lastlamp:[10,2,.5,.3], r_steps:[3,1.6], e_candle:.2, e_gatekey:[5,1], e_thirteen:[13,8], k_match:3, k_umbrella:.92, k_shard:.6, k_grandclock:[1.5,1.5], k_firstlamp:.15,
  pc_fan:1, pc_mend:[.06,2], pc_brave:[3,2], pc_oar:2, pc_meal:1.3, pc_post:12, pc_period:.5, pc_boil:5, x_hush:[1.4,1.1], x_lone:1.3, x_curfew:1.12,
  k_candle:1.15, k_bell:[25,1], k_dew:.15, k_quilt:.2, k_knob:[.1,20], k_stopped:.75, k_first:1.25, k_front:.9, cc_hush:[1,.5], k_thread:.2, k_lamp:.5, k_chime:8, k_pin:2, k_solo:1.4, k_last:[.35,1.3], cc_aftercare:[.85,.9], k_ticket:25 };
/// 전용 카드. dmg = skill damage, cost = mana, the rest is explained in cast()
const GV = { innkeeper:{ cost:-20 }, hunter:{ dmg:1.6, burn:8 }, witch:{ dmg:1.5 }, tailor:{ n:3, ward:1.25 }, bard:{ time:10, song:1.4 }, cook:{ heal:1.6 }, potter:{ self:1, mate:2.5 }, courier:{ dmg:1.35 }, rabbit:{ dodge:3, dmg:1.7 }, giant:{ stun:.8, dmg:2 }, dragon:{ dmg:1.5, burn:8 },
  clockmaker:{ stop:2, mana:1.15 }, swordsman:{ back:2, dmg:1.25 }, librarian:{ time:10, mark:1.5, dmg:1.3 }, ferryman:{ heal:1.8 }, bathkeeper:{ time:2, heal:1.3 }, guide:{ time:8, heal:1.4 } };
if (process.env.GV) { const o = JSON.parse(process.env.GV); for (const k in o) Object.assign(GV[k], o[k]); }
if (process.env.RV) Object.assign(RV, JSON.parse(process.env.RV));
function fight(party, enc, hard, opt = {}) {
  let keep = [];
  const X = new Set(opt.rules || []), has2 = id => X.has(id), gc = u => X.has('gc_' + u.id) ? GV[u.id] : null; let kills = 0, firstK = null, waveFirst = true, bellT = 0, herb = false, thread = false, lamp = false, later = [];
  const mv = opt.moves, boss = enc.boss || 'slime_king', cuts = { n: 0 };
  const cur = MODE === 'current', grow = opt.grow && opt.grow.length === 2 ? opt.grow : [.12, .10], B = opt.buff || {}, atkB = 1 + grow[0] * (enc.n - 1) + (B.atk || 0), hpB = 1 + grow[1] * (enc.n - 1) + (B.hp || 0);
  const bonds2 = new Set(opt.bonds === 'all' ? party : opt.bonds || []), bd = id => bonds2.has(id), tally = {}, wish = (id, v = 1) => { tally[id] = (tally[id] || 0) + v; };
  const fhp = (1 + .11 * (enc.n - 1)) * hard, fatk = (1 + .03 * (enc.n - 1)) * Math.sqrt(hard) * (mv && mv.skills ? +process.env.FOE_ATK || 1.35 : 1);
  const has = id => party.includes(id), S = {};
  if (cur) for (const k in PAIRS) S[k] = !opt.noSyn && PAIRS[k].every(has);
  const lum = party.indexOf('innkeeper') < 2 ? 0 : 1;
  const T = { ember:0, wall:0, step:0, warm:0 };
  if (!cur && !opt.noSyn) {
    for (const id of party) if (NEW.guests[id].theme) T[NEW.guests[id].theme]++;
    keep = opt.keep || keeperPick(party, lum); for (const t of keep) T[t]++;      // 루미에 is the bridge: two groups per row
    if (opt.crest) for (const t in T) if (T[t] && (opt.crest === 'top' ? T[t] === Math.max(...Object.values(T)) && !T.done : opt.crest === t)) { T[t]++; Object.defineProperty(T, 'done', { value: 1, enumerable: false }); }      // docs/game/04: 문장
  }
  if (!cur) for (const [c, t] of [['e_ember', 'ember'], ['e_wall', 'wall'], ['e_step', 'step'], ['e_warm', 'warm']]) if (has2(c) && T[t]) T[t]++;
  if (has2('x_lone')) for (const t in T) T[t] = Math.min(1, T[t]);
  if (opt.force) { for (const t in T) T[t] = opt.force[t] || 0; keep = Object.keys(opt.force).filter(t => opt.force[t] >= 2); }      // journey.js syn: one synergy alone
  const themes = u => u.id === 'innkeeper' ? keep : [NEW.guests[u.id].theme], mates = u => alive(A).filter(a => a !== u && themes(u).some(t => T[t] >= 2 && themes(a).includes(t))), nLit = Object.values(T).filter(n => n >= 2).length;
  const gift = opt.gift || {}, N = NEW.num, KEEP = cur ? [[1.3, .7], [.8, 1.4]] : N.keeper;
  let lit = null, fallen = 0, revived = false, clock = 0, song = [], chor = [], legacy = 1, clockT = 6, cookT = 12, casts = 0, first = 0;
  const dealt = {}, castBy = {}, M = { witch: [], bossBy: '', last: '', burn2: 0, burn3: 0, marks: 0, breaks: 0, taken: 0, win4: 99, song: 0, rescue: 0, low: 1, skillHits: 0, backHits: 0, lit: 0, given: 0, giantHits: 0, bossShots: 0, waveEnds: [] };   // M: what journey.js needs for 소망·소원
  const lastCast = {}; let songers = new Set(), b2 = 0, b3 = 0; const hopes = new Set(opt.hopes || []), up = id => hopes.has(id) ? (bd(id) ? N.wishUp : N.hopeUp) : 1;
  const mk = (id, ally, st, i, hx, ax) => ({ id, ally, lane: i, sw: 0, vn: 0, vt: 0, vh: 0, melt: 0, blind: 0, row: i < 2 ? 0 : 1, x: ally ? SLOT[i % 6][0] : W - SLOT[i % 6][0], y: SLOT[i % 6][1], hpM: st[0] * hx, hp: st[0] * hx, atk: st[1] * ax, cdb: st[2], rg: st[3],
    cd: .2 + rnd() * .6, busy: ally ? 0 : 1, pend: null, on: true, sh: 0, burn: 0, bt: 0, n: 0, nb: 1, haste: 0, mark: 0, mul: 1, dodge: 0, mana: 0, cost: 0, hitAt: -9, guard: 0, buff: 0, bm: 1, regen: 0, taunt: 0, kill: 1, dmgT: 0 });
  const A = party.map((id, i) => {
    const st = cur ? CUR[id] : NEW.guests[id].stats;
    const r = i < 2 ? 0 : 1, k = id === 'innkeeper';
    const u = mk(id, true, st, i, hpB * (k ? KEEP[r][0] : 1), (k ? KEEP[r][1] : 1));
    if (!cur) { u.cost = k ? NEW.guests[id].mana[r] : NEW.guests[id].mana; u.mana = N.start + (T.step >= 2 ? N.stepStart : 0) + 20 * (gift.step || 0) + (has2('k_ticket') && bd(id) ? RV.k_ticket : 0) + (has2('c_candle') ? RV.c_candle : 0); if (gc(u)) u.cost += GV[id].cost || 0; }
    if (has2('x_lone')) { u.hpM *= RV.x_lone; u.hp = u.hpM; } if (has2('c_socks') && !r) { u.hpM *= 1 + RV.c_socks / hpB; u.hp = u.hpM; }
    if (opt.hp0 && opt.hp0[id] != null) u.hp = u.hpM * opt.hp0[id];
    return u; });
  const alive = L => L.filter(u => u.on); let F = [], wave = 0, gap = 0;
  const low = (n = 1) => alive(A).sort((a, b) => a.hp / a.hpM - b.hp / b.hpM).slice(0, n);
  const heal = (u, v, src) => { if (!u.on) return; v *= (cur && S.warmth ? 1.25 : 1) * (T.warm >= 2 ? N.warmHeal : 1); if (has2('e_warm')) v *= RV.crest[3]; if (has2('pc_meal') && u.buff > clock) v *= RV.pc_meal; if (has2('cc_aftercare')) { v *= RV.cc_aftercare[1]; u.soft = clock + 3; } if (has2('k_lamp') && !lamp) { const m = mates(u)[0]; if (m) { lamp = true; heal(m, v / (T.warm >= 2 ? N.warmHeal : 1) * RV.k_lamp); lamp = false; } } const o = u.hp + v - u.hpM; u.hp = Math.min(u.hpM, u.hp + v); if (src === 'bathkeeper' && u.wasLow && u.hp >= u.hpM * .6) { u.wasLow = false; M.rescue++; }
    if (src) wish(src, Math.min(v, v - Math.max(0, o))); if (T.warm >= 5 && o > 0) soaked += o * N.warm5Burn; if (T.warm >= 3 && o > 0) u.sh = Math.max(u.sh, Math.min(u.hpM * N.warmWall, u.sh + o)); };
  const wall = (u, v) => { u.sh += v * (T.wall >= 2 ? N.wallUp : 1) * (has2('e_wall') ? RV.crest[1] : 1); };
  const five = !cur && Object.values(T).some(n => n >= 5); let saved4 = -1, hearth = false, soaked = 0, pulse = 3; const again4 = [];      // synergies of four and five
  let candled = false, gateUsed = false, lampUsed = false, braveAt = 0, bloodW = -1, bloodN = 0, blows = 0;      // docs/game/05 §2
  const ignite = (f, t) => { f.burn = Math.max(f.burn, t + (T.ember >= 2 ? N.emberTime : 0) + (has2('e_ember') ? RV.crest[0] : 0)); if (f.bt <= 0) f.bt = 1; if (T.ember >= 4 && !leap) { leap = true; const q = near(f, alive(F).filter(x => x !== f && !(x.burn > 0)))[0]; if (q) ignite(q, 4); leap = false; } }; let leap = false;
  const gain = (u, v) => { if (!cur && u.on) u.mana = X.size ? Math.min(u.cost, u.mana + v) : u.mana + v; };
  const addCh = () => { if (!S.chorus) return; chor = chor.filter(t => t > clock); for (let i = 0; i < (S.chime ? 2 : 1); i++) if (chor.length < (S.chime ? 4 : 3)) chor.push(clock + 6); };
  const near = (p, L) => L.sort((a, b) => dist(a, p) - dist(b, p));
  function explode(s, c) { if (c > 2) return; addCh(); s.burn = 0; for (const f of alive(F)) if (f !== s && dist(f, s) <= (S.tome ? 156 : 120)) { hurt(f, 10, null); if (c < 2) { f.burn = 3; f.bt = 1; explode(f, c + 1); } } }
  const least5 = f => f.id === 'king' ? 0 : f.elite ? f.hpM * N.eliteHit5 : f.hp + (f.sh || 0);      // nothing ordinary lives through a great scene
  function minion(name, share) { const n = alive(F).length; if (n >= 5) return; const m = MINION[name], s = FO[m[0]], u = mk(m[0], false, [s[0] * m[1] * (share || m[4]), s[1] * m[2], s[2] * m[3], s[3]], Math.min(n, 3), fhp, fatk); u.row = n < 2 ? 0 : 1; u.busy = 0; F.push(u); }
  const someone = L => L[Math.floor(rnd() * L.length)], phase = u => u.p3 ? 3 : u.p2 ? 2 : 1;
  /// One boss move: whom it hits is fixed when the wind-up starts. [wind-up, action]
  function moveOf(u) {
    const al = alive(A), row = al.filter(a => !a.row), front = row.length || !mv.fix ? row : al, p2 = u.p2, single = L => { const t = mv.taunt && al.find(a => a.taunt > clock); return t || someone(L); }, strike = (L, m, t = 1) => [t, () => L.forEach(a => hurt(a, u.atk * m, u))];
    if (mv.skills) {      // docs/game/08 §4: one mark of its own for every boss
      u.tn = (u.tn || 0) + 1; const odd = u.tn % 2 === 1, hit = (L, m, after, t = 1, splash = 1) => [t, () => L.filter(a => a.on).forEach((a, i) => { const h = a.hp + a.sh; hurt(a, u.atk * m * (i ? splash : 1), u); if (after && a.on && a.hp + a.sh !== h) after(a); })];
      const backOf = t => al.filter(a => a.row && !t.row).sort((a, b) => Math.abs(a.y - t.y) - Math.abs(b.y - t.y)).slice(0, 1), T0 = mv.taunt && al.find(a => a.taunt > clock);
      const two = () => al.slice().sort(() => rnd() - .5).slice(0, 2), back = al.filter(a => a.row), grip = s => a => { a.busy = Math.max(a.busy, s); a.pend = null; }, venom = a => { a.vn = 3; a.vt = clock + 1; a.vh = u.atk * .08; };
      if (boss !== 'slime_king') { const c = u.tn, weak = T0 || al.slice().sort((a, b) => a.hp / a.hpM - b.hp / b.hpM)[0], drain = a => { a.mana = Math.max(0, a.mana - 20); }, blind = a => { a.blind = clock + 5; }, line = m => { const t = T0 || someone(front); return hit([t, ...backOf(t)], m, null, 1.4, .6); }, act = f => [1, f], pick3 = L => L[(c - 1) % L.length]();
        switch (boss) {
          case 'skeleton_captain': return pick3([() => [hit(front, 1)].concat(p2 ? [act(() => minion('skeleton', .4))] : []), () => [hit([weak], 1.3)], () => [act(() => { u.sh += u.hpM * .05; })]]);
          case 'ant_queen': return pick3([() => [act(() => { minion('ant'); minion('ant'); })], () => [hit([single(al)], .8, a => { a.sh = 0; a.melt = clock + 5; })], () => [hit(al, .35, venom)]]);
          case 'wolf_alpha': return pick3([() => [act(() => minion('wolf_pup'))], () => [hit([weak], 1.2, () => { u.hp = Math.min(u.hpM, u.hp + u.hpM * .03); })], () => [hit(back.length ? back : al, .7)]]);
          case 'mushroom_lord': return pick3([() => [hit(p2 ? al : two(), .3, venom)], () => [hit(front, .9)], () => [hit([single(al)], .7, grip(1.5))]]);
          case 'orc_chief': return pick3([() => [line(1.2)], () => [hit(front, 1)], () => [act(() => { u.howl = clock + 5; })]]);
          case 'nol_captain': return pick3([() => [hit(two(), .8)], () => [p2 ? act(() => F.forEach(f => { if (f !== u) f.howl = clock + 5; })) : act(() => minion('nol_archer'))], () => [hit(two(), .3, blind)]]);
          case 'clock_keeper': return pick3([() => { const t = someone(al); return [act(() => { if (has2('k_herb') && !herb) { herb = true; return; } grip(3)(t); })]; }, () => [line(.7)], p2 ? () => [[1.4, () => { u.hp = Math.min(u.hpM, u.hp + u.hpM * .05); }]] : () => [hit(al, .35)]]);
          case 'dragon_king': return pick3([() => [hit(p2 ? al : front, 1.15, a => { a.vn = 3; a.vt = clock + 1; a.vh = 3; }, 1.4)], () => [hit(al, .3, drain)], () => [hit(front, .9)]]);
          case 'abyss_being': return pick3([() => [hit([single(al)], 1.1, grip(1.5), 1.4)], () => [hit(al, .5)], () => [act(() => minion('eyeball'))]]);
          case 'frost_stag': return pick3([() => [line(1.1)], () => [hit(p2 ? al : two(), .35, drain)], () => [hit(two(), .7, grip(1))]]);
          case 'puppet_master': return pick3([() => [hit([single(al)], 1, grip(1.5), 1.4)].concat(p2 ? [act(() => minion('puppet', .5))] : []), () => [hit(front, .9)], () => [hit(back.length ? back : al, .7)]]);
          case 'blank_archivist': return pick3([() => [hit(p2 ? al : front, p2 ? .75 : 1)], () => [hit(two(), .3, blind)], () => [hit([weak], 1.2)]]);
          case 'empty_butler': return pick3([() => [act(() => { minion('walking_bag'); if (p2) minion('walking_bag'); })], () => [hit(two(), .6, grip(1.5))], () => [hit(front, .9)]]);
          case 'dawn_guardian': if (!p2) return pick3([() => [hit(front, .75)], () => [act(() => minion('gate'))]]); if (u.p3) return pick3([() => [hit(al, .5, null, 1.4)], () => [hit(front, .75)]]);
            if (c % 2 === 0) return [hit(al, .35)]; break;
        } }
      if (boss === 'slime_king') return []; }
    switch (boss) {
      case 'skeleton_captain': return [strike(front, 1)].concat(p2 && (!mv.fix || (u.odd = !u.odd)) ? [[1, () => minion('skeleton', mv.fix ? .4 : 0)]] : []);
      case 'ant_queen': return [[1, () => { minion('ant'); minion('ant'); }]].concat(p2 ? [strike([single(al)], .8)] : []);
      case 'wolf_alpha': return [[1, () => minion('wolf_pup')]];
      case 'mushroom_lord': return [strike(p2 ? al : al.slice().sort(() => rnd() - .5).slice(0, 2), .4)];
      case 'orc_chief': return [strike([mv.taunt && al.find(a => a.taunt > clock) || front[0] || al[0]], 1.5, 1.4)];
      case 'nol_captain': return [p2 ? [1, () => F.forEach(f => { if (f !== u) f.howl = clock + 5; })] : [1, () => minion('nol_archer')]];
      case 'clock_keeper': { const t = someone(al); return [[1, () => { t.busy = Math.max(t.busy, 3); t.pend = null; }]]; }
      case 'dragon_king': return [strike(p2 ? al : front, 1.2, 1.4)];
      case 'abyss_being': u.eyes = (u.eyes || 0) + 1; return [strike([single(al)], 1.3, 1.4)].concat(u.eyes % 2 ? [] : [[1, () => minion('eyeball')]]);
      case 'dawn_guardian': { if (!p2) return [[1, () => minion('gate')]]; if (al.length < 2) return []; const t = someone(al.filter(a => a !== u.last)); u.last = t; return [[1.4, () => { if (has2('k_herb') && !herb) { herb = true; return; } if (t.on) { t.busy = Math.max(t.busy, 10); t.pend = null; t.sealed = true; } }]]; }
    } return []; }
  function bossTick(u, dt) {
    if (u.immune > clock) return;
    if (u.wind) { if (u.busy <= 0) u.wind[0][0] -= dt; if (u.wind[0][0] <= 0) { const f = u.wind.shift()[1]; if (!u.wind.length) u.wind = null; f(); } return; }
    if (!EVERY[boss]) return; if (u.bt2 == null) u.bt2 = mv.skills ? 3 : 8; u.bt2 -= dt * (has2('k_stopped') ? RV.k_stopped : 1); const every = mv.skills ? (boss === 'dawn_guardian' && u.p2 && !u.p3 ? 6.75 : u.p2 ? 4.5 : 5) : EVERY[boss][u.p2 ? 1 : 0];
    if (!mv.tele) { if (u.bt2 <= 0) { u.bt2 = every; moveOf(u).forEach(m => m[1]()); } return; }
    const lead = ['orc_chief', 'dragon_king', 'abyss_being', 'frost_stag', 'puppet_master'].includes(boss) || boss === 'dawn_guardian' && u.p2 ? 1.4 : 1;
    if (u.bt2 <= lead && u.busy <= 0 && !u.pend) { const m = moveOf(u); u.bt2 = every; if (m.length) u.wind = m; } }
  function bossPhase(u) { const q = u.hp / u.hpM, d = boss === 'dawn_guardian';
    if (!u.p2 && q <= (d ? .66 : .5)) u.p2 = true; else if (d && u.p2 && !u.p3 && q <= .33) u.p3 = true; else return;
    if (has2('k_knob')) alive(A).forEach(a => { wall(a, a.hpM * RV.k_knob[0]); gain(a, RV.k_knob[1]); });
    u.immune = clock + 1.5; u.busy = 1.5; u.pend = null; u.wind = null; u.tn = 0; if (u.p3) return;
    if (boss === 'slime_king') { minion('slime'); minion('slime'); } if (boss === 'skeleton_captain') { minion('skeleton', mv.fix ? .4 : 0); if (!mv.fix) minion('skeleton'); }
    if (boss === 'wolf_alpha') u.howl = clock + 8; if (boss === 'orc_chief') u.bt2 = Math.min(u.bt2, 3); if (d) u.bt2 = 3; }
  function eliteTick(u, dt) { if (u.elite === 'rage') { if (u.hp <= u.hpM * .5) u.p2 = true; return; } if (u.elite === 'barrier') return;
    if (u.et == null) u.et = u.elite === 'charge' ? 10 : 15; u.et -= dt; if (u.et > 0) return;
    if (u.elite === 'charge') { u.et = 10; const al = alive(A), t = mv.taunt && al.find(a => a.taunt > clock) || al.find(a => !a.row) || al[0]; if (t) hurt(t, u.atk * 1.5, u); }
    else if (alive(F).length < 4) { u.et = 15; const w = enc.w[wave][1], s = FO[w[0]], n = alive(F).length, m = mk(w[0], false, [s[0] * w[1], s[1] * w[2], s[2] * w[3], s[3]], n, fhp, fatk); m.row = n < 2 ? 0 : 1; m.busy = 0; F.push(m); } }
  const foeSpeed = u => { let c = 1; if (F.some(f => f.on && f.p3)) c *= .75; else if (u.p2) c *= u.elite ? .77 : .85; if (u.id === 'king' && boss === 'orc_chief' && u.p2) c *= .77; if (u.howl > clock) c *= .77; if (u.id !== 'king' && boss === 'wolf_alpha' && F.some(f => f.on && f.id === 'king' && f.howl > clock)) c *= .77; return c; };
  function hurt(u, v, src) {
    if (!u.on) return; if (u.ally && u.safe > clock) return;
    if (mv && !u.ally) { if (u.immune > clock) return; if (boss === 'abyss_being' && src && src.ally && F.some(f => f.on && f.p2 && f.id === 'king') && rnd() < .2) return; }
    if (u.ally && src && (u.dodge > 0 || (S.spring && u.id === 'rabbit' && rnd() < .15))) { if (u.id === 'rabbit') { wish('rabbit'); } if (u.dodge > 0) u.dodge--; if (has2('pc_brave') && u.id === 'rabbit' && clock >= braveAt && src.on) { const g = A.find(a => a.on && a.id === 'giant'); if (g) { braveAt = clock + RV.pc_brave[1]; hurt(src, pow(g) * RV.pc_brave[0], g); } } if (S.dash) hurt(src, 8, null); if (S.spring) heal(u, u.hpM * .05); return; }
    if (u.ally && src && u.id === 'rabbit') M.taken++; if (!u.ally && src && src.casting) { M.skillHits += src.id === 'hunter' ? 1 : 0; if (src.id === 'hunter' && u.id === 'king') M.bossShots++; M.backHits += src.id === 'hunter' && u.row ? 1 : 0; }
    if (!u.ally && u.mark > clock) v *= cur ? 1.25 : has2('gc_librarian') ? GV.librarian.mark : N.mark;
    if (cur && u.id === 'giant') v *= .85;
    if (!cur && u.guard > clock) v *= N.guard; if (u.melt > clock) v *= 1.2;
    if (five && u.ally) v *= N.fiveGuard;
    if (X.size) {
      if (u.ally && src && !src.ally) {
        if (u.stance > clock) v *= RV.cc_stance[1]; if (u.lamp > clock) v *= RV.r_lastlamp[2]; if (has2('k_umbrella') && src.rg) v *= RV.k_umbrella; if (has2('k_shard') && F.some(f => f.on && f.wind)) v *= RV.k_shard;
        if (has2('pc_boil') && u.guard > clock && src.on) ignite(src, RV.pc_boil);
        if (has2('x_curfew') && clock > 60) v *= RV.x_curfew;
        if (has2('k_front') && !u.row) v *= RV.k_front;
        if (has2('c_scarf') && !u.scarf) { u.scarf = true; v *= RV.c_scarf; }
        if (u.soft > clock) v *= RV.cc_aftercare[0];
        if (has2('k_thread') && !thread) { const m = mates(u)[0]; if (m) { thread = true; hurt(m, v * RV.k_thread, null); thread = false; v *= 1 - RV.k_thread; } }
      }
      if (!u.ally && src && src.ally) { if (has2('k_candle') && !F.some(f => f.on && f.hp > u.hp)) v *= RV.k_candle; if (has2('k_fire') && u.burn > 0) v *= RV.k_fire; }
    }
    if (u.ally && src && !cur && clock - u.hitAt >= .5) { u.hitAt = clock; gain(u, N.hit); }
    if (src && src.casting && src.ally && !u.ally && X.size) {
      if (has2('k_firstlamp')) v *= 1 + RV.k_firstlamp * nLit; if (has2('pc_oar') && src.id === 'ferryman' && u.focus > clock) v *= RV.pc_oar;
      if (has2('r_steps')) { if (u.sBy && u.sBy !== src && clock - u.sAt <= RV.r_steps[0]) v *= RV.r_steps[1]; u.sBy = src; u.sAt = clock; }
      if (has2('pc_period') && src.id === 'swordsman' && u.mark > clock && clock - (src.pAt || -9) > 1) { src.pAt = clock; gain(src, src.cost * RV.pc_period); } }
    const v0 = v;
    if (u.sh > 0) { const s = Math.min(u.sh, v); u.sh -= s; v -= s; if (u.ally) { if (T.wall >= 5) soaked += s * N.wall5Back; if (has2('sc_gate') && src && !src.ally && src.on) hurt(src, RV.sc_gate * atkB, null); wish('tailor', s); if (u.id === 'potter') wish('potter', s); }
      if (u.sh <= 0 && u.ally) { if (has2('pc_mend') && u.sewn && (u.mended || 0) < RV.pc_mend[1] && A.some(a => a.on && a.id === 'potter')) { u.mended = (u.mended || 0) + 1; wall(u, u.hpM * RV.pc_mend[0]); } u.sewn = false; if (u.id === 'potter') M.breaks++; if (u.id === 'potter' && bd('potter')) gain(u, N.bondPotter);
        const nd = (n, d) => near(u, alive(F)).slice(0, n).forEach(f => hurt(f, d, null));
        if (S.needle) { nd(2, 9); addCh(); } if (S.shard) { nd(2, 8); addCh(); } if (S.meal) heal(u, u.hpM * .08);
        if (has2('sc_needle')) near(u, alive(F)).slice(0, RV.sc_needle[0]).forEach(f => { hurt(f, RV.sc_needle[1] * atkB, null); f.busy = Math.max(f.busy, RV.sc_needle[2]); });
        if (T.wall >= 3) nd(2, N.shard * atkB); if (T.wall >= 4 && u.again !== wave) { u.again = wave; again4.push([clock + 3, u]); } } }
    if (lit && src === lit && !u.ally) ignite(u, 1); if (u.id === 'giant') wish('giant', v); u.hp -= v; if (u.ally && src && !src.ally && has2('cc_revenge')) u.grudge = Math.min(u.hpM * RV.cc_revenge[1], (u.grudge || 0) + v0 * RV.cc_revenge[0]); if (src && src.ally) dealt[src.id] = (dealt[src.id] || 0) + v0;
    if (S.bastion && u.id === 'giant' && src && src.on) hurt(src, 6, null);
    if (u.ally) { const q = u.hp / u.hpM; if (q < M.low) M.low = q; if (q < .5) u.wasLow = true; if (u.id === 'giant' && src) M.giantHits++; }
    if (u.ally && u.hp <= 0 && T.warm >= 5 && !hearth) { hearth = true; alive(A).forEach(a => { a.hp = a.hpM; }); } if (u.ally && u.hp <= 0 && T.warm >= 4 && saved4 !== wave) { saved4 = wave; u.hp = u.hpM * N.warm4; }
    if (u.ally && X.size) { if (u.hp <= 0 && has2('cc_grit') && !u.grit) { u.grit = true; u.hp = 1; } if (u.hp <= 0 && has2('e_candle') && !candled) { candled = true; u.hp = u.hpM * RV.e_candle; } if (has2('cc_stance') && !u.row && !u.stanced && u.hp > 0 && u.hp <= u.hpM * .5) { u.stanced = true; u.stance = clock + RV.cc_stance[0]; } if (has2('sc_table') && !u.fed && u.hp > 0 && u.hp <= u.hpM * .3) { u.fed = true; heal(u, u.hpM * RV.sc_table); } }
    if (mv && u.id === 'king' && u.hp > 0) bossPhase(u);
    if (u.hp <= 0 && u.id === 'king') A.forEach(a => { if (a.sealed) { a.sealed = false; a.busy = 0; } });
    if (u.hp <= 0) { u.on = false; u.pend = null; if (!u.ally) { M.last = src ? src.id : ''; if (u.id === 'king') M.bossBy = M.last; if (!alive(F).length) M.waveEnds.push(M.last); }
      if (X.size) { if (!u.ally) { kills++; if (!firstK && src && src.ally) firstK = src; if (has2('x_blood')) { if (bloodW !== wave) { bloodW = wave; bloodN = 0; } if (++bloodN <= RV.x_blood[1]) alive(A).forEach(a => heal(a, a.hpM * RV.x_blood[0])); }
          if (has2('cc_relay') && src && src.ally) { alive(A).forEach(m => m.relay = true); } if (has2('sc_fire') && u.burn > 0) { near(u, alive(F)).slice(0, RV.sc_fire[0]).forEach(f => ignite(f, RV.sc_fire[1])); } }
        else { const L = alive(A); if (has2('r_lastlamp') && !lampUsed && L.length === 1) { lampUsed = true; L[0].lamp = clock + RV.r_lastlamp[0]; heal(L[0], L[0].hpM * RV.r_lastlamp[3]); } if (has2('k_quilt')) alive(A).forEach(a => wall(a, a.hpM * RV.k_quilt)); if (has2('cu_lastcall')) alive(A).forEach(a => gain(a, a.cost)); } }
      if (!u.ally) {
        if (cur) { if (rnd() < .3) { const r = A.find(a => a.on && a.id === 'rabbit'); if (r) r.dodge = 1; } if (src && src.id === 'swordsman') src.nb = 1.3; if (src && src.id === 'courier') src.cd = Math.max(0, src.cd - .4);
          if (S.blades) { const h = A.find(a => a.on && a.id === 'hunter'), f = h && near(h, alive(F))[0]; if (f) hurt(f, h.atk * .6 * atkB, null); }
          if (S.breath && u.burn > 0) for (const f of alive(F)) if (dist(f, u) <= 110) { hurt(f, 8, null); f.burn = 3; f.bt = 1; } }
        else { if (src && src.ally) wish('kill_' + src.id); if (u.burn > 0) wish('dragon'); if (u.mark > clock) { wish('librarian'); } if (u.focus > clock) { wish('guide'); if (bd('guide')) alive(A).forEach(a => gain(a, N.bondGuide)); }
          if (T.ember >= 3 && u.burn > 0) for (const f of alive(F)) if (dist(f, u) <= 150) { hurt(f, N.emberPop * atkB, null); ignite(f, 3); }
          }
      } else if (S.farewell) { legacy *= 1.08; for (const a of alive(A)) a.hp = Math.min(a.hpM, a.hp + a.hpM * .1); }
      else { fallen++; }
    } else if (u.busy <= 0 && !u.wind) u.busy = .18; }
  function bonds(k, t) { if (opt.noBond) return; const tm = alive(A); const w = (a, p) => a.sh += a.hpM * p, h = (a, p) => a.hp = Math.min(a.hpM, a.hp + a.hpM * p);
    for (const g of tm) switch (g.id) { case 'tailor': w(g,.08); w(k,.08); break; case 'giant': w(g,.08); w(k,.08); if (alive(F)[0]) alive(F)[0].busy = Math.max(alive(F)[0].busy, .5); break;
      case 'potter': w(g, g.sh > 0 ? .12 : .08); w(k,.08); break; case 'swordsman': w(g,.08); w(k,.08); g.nb *= 1.2; break; case 'bathkeeper': w(g,.08); w(k,.08); h(low()[0],.03); break;
      case 'hunter': g.nb *= 1.5; g.bm = 1.2; break; case 'witch': case 'ferryman': g.nb *= 1.5; break; case 'librarian': g.bm = 1.5; break; case 'dragon': g.nb *= 1.5; for (const f of alive(F)) if (f.burn > 0) f.burn++; break;
      case 'cook': tm.forEach(a => h(a,.03)); g.cd = Math.max(0, g.cd - .3); break; case 'bard': tm.forEach(a => h(a,.03)); song = song.filter(s => s > clock); if (song.length < 5) song.push(clock + 8); break;
      case 'clockmaker': tm.forEach(a => h(a,.03)); alive(F).forEach(f => f.busy = Math.max(f.busy, .3)); break; case 'guide': tm.forEach(a => h(a,.03)); break;
      case 'courier': g.haste = Math.max(g.haste, clock + 4); k.cd = Math.max(0, k.cd - .2); break; case 'rabbit': if (g.hp <= g.hpM * .5) g.dodge = 1; else h(g,.03); } }
  const pick = u => { const L = alive(u.ally ? F : A); if (!L.length) return null; if (!u.ally) { const t = L.find(a => a.taunt > clock); if (t) return t; } else { const m = L.filter(f => f.focus > clock)[0]; if (m) return m; }
    if (!u.ally && mv && mv.skills) { const f = L.filter(x => !x.row), b = L.filter(x => x.row), n = u.lane + u.sw, r = f.length ? f : L; return u.rg && b.length && n % 3 === 2 ? b[Math.floor(n / 3) % b.length] : r[n % r.length]; }      // as in the app: blows are shared out, every third shot goes to the back row
    const fr = L.filter(x => !x.row); return near(u, fr.length ? fr : L)[0]; };
  // docs/game/05 §3: one guest at a time. Skills start QUEUE seconds apart, whoever has waited longest goes first; the others go on with their blows
  const QUEUE = process.env.QUEUE == null ? .75 : +process.env.QUEUE; let castAt = -9;
  const myTurn = u => { for (const a of A) if (a.on && a.mana >= a.cost && a.rd == null) a.rd = clock; return !QUEUE || clock - castAt >= QUEUE && !A.some(a => a !== u && a.on && a.mana >= a.cost && a.busy <= 0 && a.rd < u.rd && a.id !== 'giant'); };
  const pow = u => u.atk * atkB * legacy * (five ? N.fiveAtk : 1) * (u.buff > clock ? ((has2('gc_bard') ? GV.bard.song : N.song) - 1) * up('bard') + 1 : 1) * (X.size ? edge(u) : 1);
  const edge = u => { let p = 1; if (has2('x_lone')) p *= RV.x_lone; if (has2('c_whetstone') && u.row) p *= 1 + RV.c_whetstone / atkB; if (u.lamp > clock) p *= RV.r_lastlamp[1]; if (has2('e_promise') && bd(u.id)) p *= RV.e_promise; if (has2('x_hush') && clock < 10) p *= RV.x_hush[0]; if (has2('r_fang')) p *= 1 + RV.r_fang[0] * Math.min(RV.r_fang[1], kills); if (has2('r_wall') && u.row && A.every(a => a.row || a.on)) p *= RV.r_wall;
    if (has2('k_shield') && u.sh > 0) p *= RV.k_shield; if (has2('sc_steam') && u.hp >= u.hpM * .9) p *= RV.sc_steam; if (has2('k_first') && firstK === u) p *= RV.k_first; if (has2('k_solo') && !themes(u).some(t => T[t] >= 2)) p *= RV.k_solo; if (has2('k_last') && u.hp <= u.hpM * RV.k_last[0]) p *= RV.k_last[1]; return p; };
  function cast(u, t, again) {      // docs/game/03 skills. k = values of design.json. again = 두 번째 종소리
    const c0 = gc(u); if (!again) casts++; castBy[u.id] = (castBy[u.id] || 0) + 1; u.casting = true; wish('cast_' + u.id); if (!first) first = clock; lastCast[u.id] = clock;
    if (party.length > 3 && party.every(x => lastCast[x] != null)) M.win4 = Math.min(M.win4, clock - Math.min(...party.map(x => lastCast[x])));
    if (u.id === 'bard') songers = new Set(); else if (u.buff > clock) { songers.add(u.id); M.song = Math.max(M.song, songers.size); }
    if (T.ember >= 2 && (u.id === 'innkeeper' ? keep.includes('ember') : NEW.guests[u.id].theme === 'ember')) lit = u; const k = NEW.guests[u.id].k.map((x, i) => u.id === 'swordsman' && i ? x : x * up(u.id)), p = pow(u) * (lit === u ? (T.ember >= 4 ? N.emberSkill4 : N.emberSkill) || 1 : 1) * (c0 && c0.dmg || 1), blast = N.blast, al = alive(A), fo = alive(F), hitAll = (L, m, b) => L.forEach(f => { hurt(f, p * m, u); if (b) ignite(f, b); });
    switch (u.id) {
      case 'innkeeper': if (!u.row) { wall(u, u.hpM * k[0]); u.taunt = clock + 4; al.forEach(a => a !== u && wall(a, a.hpM * k[1])); } else { hitAll(fo, k[2], 0); al.forEach(a => { if (a !== u) a.nb = Math.max(a.nb, k[3]); }); } break;
      case 'hunter': hurt(t, p * k[0], u); ignite(t, c0 ? c0.burn : 4); if (has2('pc_fan')) { const w = A.find(a => a.on && a.id === 'witch'); if (w) alive(F).filter(f => dist(f, t) <= blast).forEach(f => hurt(f, pow(w) * NEW.guests.witch.k[0] * RV.pc_fan * up('witch'), w)); } if (bd('hunter')) { const b = near(t, alive(F).filter(f => f !== t))[0]; if (b) { hurt(b, p * k[0] * N.bondHunter, u); ignite(b, c0 ? c0.burn : 4); } } break;
      case 'witch': hitAll(fo.filter(f => dist(f, t) <= blast), k[0], 0); fo.forEach(f => { if (f.burn > 0) hurt(f, p * k[1], u); }); { const c = fo.filter(f => dist(f, t) <= blast).length; wish('witch', c); M.witch.push([c, fo.length]); } if (bd('witch')) hitAll(alive(F).filter(f => dist(f, t) <= blast), k[0] * N.bondWitch, 0); break;
      case 'dragon': M.lit += fo.length; hitAll(fo, k[0] * (bd('dragon') ? N.bondDragon : 1), bd('dragon') ? 99 : c0 ? c0.burn : 4); break;
      case 'librarian': { const b = fo.slice().sort((a, c) => c.hp - a.hp)[0]; if (b) { hurt(b, p * k[0], u); b.mark = clock + (c0 ? c0.time : 6); if (!b.booked) { b.booked = true; M.marks++; } if (bd('librarian')) { const c = fo.filter(f => f !== b && f.on).sort((x, y) => y.hp - x.hp)[0]; if (c) { hurt(c, p * k[0] * N.bondBook, u); c.mark = clock + (c0 ? c0.time : 6); } } } break; }
      case 'swordsman': { const b = fo.slice().sort((a, c) => a.hp - c.hp)[0]; if (b) { hurt(b, p * k[0], u); if (!b.on) gain(u, u.cost * k[1] * (c0 ? c0.back : 1)); if (bd('swordsman')) { const c = alive(F).sort((x, y) => x.hp - y.hp)[0]; if (c) { hurt(c, p * k[0] * N.bondSword, u); if (!c.on && b.on) gain(u, u.cost * k[1] * (c0 ? c0.back : 1)); } } } break; }
      case 'courier': for (let i = 0; i < (bd('courier') ? 5 : 3); i++) { const f = near(u, alive(F))[0]; if (f) hurt(f, p * k[0], u); } u.haste = clock + 4; break;
      case 'ferryman': near(u, fo).slice(0, bd('ferryman') ? 9 : 2).forEach(f => { hurt(f, p * k[0], u); if (bd('ferryman')) f.busy = Math.max(f.busy, N.bondFerry); }); (bd('ferryman') ? al : low()).forEach(a => heal(a, a.hpM * k[1] * (c0 ? c0.heal : 1))); break;
      case 'rabbit': { const b = fo.filter(f => f.row)[0] || t; hurt(b, p * k[0], u); u.dodge = c0 ? c0.dodge : 2; if (bd('rabbit')) al.forEach(a => { if (!a.row) a.dodge = Math.max(a.dodge, 1); }); break; }
      case 'tailor': low(c0 ? c0.n : 2).forEach(a => { wall(a, a.hpM * k[0] * (c0 ? c0.ward : 1)); a.sewn = true; if (bd('tailor')) gain(a, N.bondTailor); }); break;
      case 'potter': wall(u, u.hpM * k[0] * (c0 ? c0.self : 1)); al.forEach(a => a !== u && !a.row && wall(a, a.hpM * k[1] * (c0 ? c0.mate : 1))); break;
      case 'giant': fo.filter(f => !f.row || bd('giant')).forEach(f => { f.busy = Math.max(f.busy, (bd('giant') ? N.bondGiant : k[0]) + (c0 ? c0.stun : 0)); f.pend = null; if (mv && mv.cut && f.wind) { f.wind = null; f.bt2 = EVERY[boss][f.p2 ? 1 : 0] / 2; cuts.n++; } hurt(f, p * k[1], u); }); u.taunt = clock + 4; break;
      case 'cook': al.forEach(a => heal(a, a.hpM * k[0] * (c0 ? c0.heal : 1), 'cook')); low().forEach(a => heal(a, a.hpM * k[1] * (c0 ? c0.heal : 1), 'cook')); break;
      case 'bathkeeper': al.forEach(a => { a.regen = (bd('bathkeeper') ? N.bondBath : 4) + (c0 ? c0.time : 0); a.rv = a.hpM * k[0] * (c0 ? c0.heal : 1); a.guard = clock + 4; if (mv && bd('bathkeeper') && a !== u && a.busy > .6) { a.busy = 0; a.sealed = false; } }); break;
      case 'bard': al.forEach(a => a.buff = clock + (c0 ? c0.time : 6)); break;
      case 'clockmaker': M.given += k[0] * (al.length - 1); al.forEach(a => a !== u && gain(a, k[0] * (c0 ? c0.mana : 1))); if (bd('clockmaker')) { const q = al.find(a => a.id === 'innkeeper'); if (q) gain(q, N.bondClock); } fo.forEach(f => f.busy = Math.max(f.busy, k[1] * (c0 ? c0.stop : 1))); break;
      case 'guide': { const b = fo.slice().sort((a, c) => c.atk / c.cdb - a.atk / a.cdb)[0]; if (b) { b.focus = b.mark = clock + (c0 ? c0.time : 5); hurt(b, p * k[1], u); } low().forEach(a => heal(a, a.hpM * k[0] * (c0 ? c0.heal : 1))); break; }
    }
    if (u.id === 'innkeeper' && has2('e_keys')) { if (!u.row) { const q = p / KEEP[0][1] * KEEP[1][1] * k[2] * RV.e_keys; fo.forEach(f => hurt(f, q, u)); al.forEach(a => { if (a !== u) a.nb = Math.max(a.nb, 1 + (k[3] - 1) * RV.e_keys); }); } else al.forEach(a => wall(a, a.hpM * (a === u ? k[0] : k[1]) * RV.e_keys)); }
    if (u.id === 'innkeeper' && has2('e_gatekey') && !gateUsed) { gateUsed = true; alive(F).forEach(f => { f.busy = Math.max(f.busy, RV.e_gatekey[1]); hurt(f, pow(u) * RV.e_gatekey[0], u); }); }
    if (again) { lit = null; u.casting = false; return; }
    if (X.size) { if (has2('e_step')) gain(u, RV.crest[2]); if (has2('cc_tea')) u.tea = true; if (has2('pc_post') && u.id === 'courier') { const c = A.find(a => a.on && a.id === 'clockmaker'); if (c) gain(c, RV.pc_post); } if (has2('sc_chorus')) al.forEach(a => wall(a, a.hpM * RV.sc_chorus)); if (has2('sc_lunar')) u.lunar = clock + RV.sc_lunar[0]; if (has2('k_chime')) mates(u).forEach(a => gain(a, RV.k_chime));
      if (has2('sc_fire') && themes(u).includes('ember')) { const h = alive(F).find(f => f.burn > 0), c = h ? near(h, alive(F).filter(f => !(f.burn > 0))).slice(0, RV.sc_fire[0]) : []; c.forEach(f => ignite(f, RV.sc_fire[1])); }
      if (has2('e_bell') && !u.rang) { u.rang = true; later.push([clock + ({ bard: 6, guide: 5, bathkeeper: 4, rabbit: 3 }[u.id] || .9), u]); } }
    lit = null; u.casting = false; if (T.step >= 3) al.forEach(a => a !== u && gain(a, N.stepCast));
    }
  function strike(u, t) {
    if (!u.on) return; if (!t.on) { t = alive(u.ally ? F : A)[0]; if (!t) return; } u.n++;
    if (!u.ally) { if (mv && mv.skills && u.id === 'king' && boss === 'slime_king' && u.n % 12 === 0) { alive(A).sort(() => rnd() - .5).slice(0, 2).forEach(a => hurt(a, u.atk * .3, u)); return; }
      if (mv && mv.skills && u.id === 'king' && boss === 'slime_king' && u.n % 12 === 8) { const L = alive(A), b = L.filter(a => a.row), q = L.find(a => a.taunt > clock) || someone(b.length ? b : L); hurt(q, u.atk, u); return; }
      if (u.id === 'king' && u.n % 4 === 0 && !(mv && mv.oneSlam && boss !== 'slime_king')) alive(A).filter(a => !a.row).forEach(a => hurt(a, u.atk * .9, u)); else if (mv && mv.skills && u.id === 'king' && BASIC[boss]) { const [kind, m] = BASIC[boss], rest = alive(A).filter(a => a !== t); if (kind === 'double') { hurt(t, u.atk * m, u); if (t.on) hurt(t, u.atk * m, u); } else { hurt(t, u.atk, u);
        (kind === 'sweep' ? rest.filter(a => a.row === t.row) : kind === 'pierce' ? rest.filter(a => a.row !== t.row).sort((a, b) => Math.abs(a.y - t.y) - Math.abs(b.y - t.y)).slice(0, 1) : rest.sort(() => rnd() - .5).slice(0, 1)).forEach(a => hurt(a, u.atk * m, u)); } }
      else hurt(t, u.atk, u); return; }
    let d = pow(u) * u.nb; u.nb = 1;
    if (X.size) { const n = alive(F).length; if (has2('cc_opener') && u.opened !== wave) { u.opened = wave; d *= RV.cc_opener; } if (has2('cc_finisher') && t.hp <= t.hpM * RV.cc_finisher[1]) d *= RV.cc_finisher[0]; if (has2('c_dagger') && u.n % 5 === 0) d *= RV.c_dagger;
      if (has2('cc_focus')) { u.fn = u.ft === t ? Math.min(5, u.fn + 1) : 0; u.ft = t; d *= 1 + RV.cc_focus * u.fn; } if (has2('e_thirteen') && ++blows % RV.e_thirteen[0] === 0) alive(A).forEach(a => gain(a, RV.e_thirteen[1])); if (u.tea) { u.tea = false; d *= RV.cc_tea; } if (has2('cc_peek') && t.row) d *= RV.cc_peek; if (has2('cc_firewood') && t.burn > 0) gain(u, RV.cc_firewood); const side = () => near(t, alive(F).filter(f => f !== t))[0];
      if (has2('cc_broom') && u.n % RV.cc_broom[0] === 0) { const q = side(); if (q) hurt(q, d * RV.cc_broom[1], u); } if (u.grudge > 0) { d += u.grudge; u.grudge = 0; } if (has2('cc_crowd') && n >= RV.cc_crowd[1]) { const q = side(); if (q) hurt(q, d * RV.cc_crowd[0], u); } }
    if (!cur) { hurt(t, d, u); gain(u, N.attack); return; }
    d *= (1 + .04 * song.filter(s => s > clock).length) * (1 + .1 * chor.filter(s => s > clock).length); if (u.bm > 1) { if (t.burn > 0) d *= u.bm; u.bm = 1; }
    if (u.id === 'bard') { song = song.filter(s => s > clock); if (song.length < 5) song.push(clock + 8); }
    if (u.id === 'librarian') t.mark = clock + 4;
    if (u.id === 'dragon' && u.n % 3 === 0) { for (const f of alive(F)) if (dist(f, t) <= 150) { hurt(f, d * 1.2, u); f.burn = 3; f.bt = 1; } return; }
    if (u.id === 'witch') { const b = t.burn > 0; for (const f of alive(F)) if (dist(f, t) <= 95) hurt(f, d, u); if (b && S.fire) explode(t, 1); return; }
    hurt(t, d, u);
    if (u.id === 'hunter' && S.fire && u.n % 3 === 0) { t.burn = 3; t.bt = 1; }
    if (u.id === 'innkeeper') { if (u.n % 4 === 0) bonds(u, t); if (u.n % 5 === 0) alive(A).forEach(a => a.hp = Math.min(a.hpM, a.hp + (S.warmth ? 6 : 5))); }
    if (u.id === 'tailor' && u.n % 3 === 0) low()[0].sh += 18; }
  function spawn() { F = enc.w[wave].map((w, i) => { const s = FO[w[0]], k = w[0] === 'king'; const u = mk(w[0], false, [s[0] * w[1], s[1] * w[2], s[2] * w[3], s[3]], i, fhp, fatk); if (k) { u.x = W - 170; u.y = 105; } if (mv && w[4]) { u.elite = w[4]; if (u.elite === 'barrier') u.sh = 40; } return u; });
    for (const a of alive(A)) { if (cur && a.id === 'potter') a.sh = Math.max(a.sh, 25); if (S.bastion && !a.row) a.sh += 15; if (S.dash && !a.row) a.dodge = 1; if (T.wall >= 2) wall(a, a.hpM * N.wallWave); if (gift.wall) wall(a, a.hpM * .05 * gift.wall); if (T.step >= 4) a.mana = a.cost; if (T.warm >= 2) heal(a, a.hpM * (T.warm >= 3 && N.warmWave3 || N.warmWave)); if (gift.warm) heal(a, a.hpM * .06 * gift.warm); } }
  const spawn0 = spawn; spawn = function () { spawn0(); if (!X.size) return; firstK = null; waveFirst = true; const L = alive(A);
    pulse = N.five5Start; if (wave === 0) { if (has2('x_glass')) L.forEach(a => wall(a, a.hpM * RV.x_glass)); if (has2('k_match')) ignite(F[0], RV.k_match); if (has2('k_grandclock')) F.forEach(f => f.busy = 1 + RV.k_grandclock[f.id === 'king' ? 1 : 0]); } else if (has2('cc_snack')) L.forEach(a => heal(a, a.hpM * RV.cc_snack));
    if (has2('r_wind') && wave > 0) L.forEach(a => gain(a, RV.r_wind)); if (has2('r_morn') && wave === enc.w.length - 1) L.forEach(a => heal(a, a.hpM * RV.r_morn)); if (has2('k_dew')) low().forEach(a => wall(a, a.hpM * RV.k_dew));
    if (has2('cc_hush')) { F.forEach(f => f.cd += RV.cc_hush[0]); L.forEach(a => a.cd += RV.cc_hush[1]); } };
  if (has2('k_pin') && nLit >= 2) A.forEach(a => a.safe = RV.k_pin);
  if (cur && has('bathkeeper')) A.forEach(a => a.hp = Math.min(a.hpM, a.hp * 1)); spawn();
  const dt = .05, lim = 240;
  while (clock < lim) { clock += dt; if (X.size) { for (const q of later.filter(q => q[0] <= clock)) { later = later.filter(x => x !== q); const t = q[1].on && pick(q[1]); if (t) cast(q[1], t, true); else q[1].rang = false; }
      if (has2('k_bell') && (bellT += dt) >= RV.k_bell[0]) { bellT = 0; alive(F).forEach(f => { f.busy = Math.max(f.busy, RV.k_bell[1]); f.pend = null; }); } } { let c = 0; for (const f of F) if (f.on && f.burn > 0) c++; b2 = c >= 2 ? b2 + dt : 0; b3 = c >= 3 ? b3 + dt : 0; if (b2 > M.burn2) M.burn2 = b2; if (b3 > M.burn3) M.burn3 = b3; }
    for (const q of again4.filter(q => q[0] <= clock)) { again4.splice(again4.indexOf(q), 1); if (q[1].on) wall(q[1], q[1].hpM * N.wall4); }
    if (five && alive(F).length && (pulse -= dt) <= 0) {      // five: the whole room feels it
      const all = (d, stop) => alive(F).forEach(f => { const k = f.id === 'king' ? N.bossHalf : 1; if (stop) { f.busy = Math.max(f.busy, stop * k); f.pend = null; } if (d) hurt(f, Math.max(d * k, least5(f)), null); });
      pulse = N.five5Every; if (T.ember >= 5) { all(N.ember5 * atkB); alive(F).forEach(f => ignite(f, 6)); }
      if (T.wall >= 5) { alive(A).forEach(a => wall(a, a.hpM * N.wall5)); all(N.wall5Hit * atkB + soaked); soaked = 0; }
      if (T.step >= 5) { alive(A).forEach(a => gain(a, a.cost)); all(N.step5Hit * atkB, N.step5Stop); }
      if (T.warm >= 5) { alive(A).forEach(a => heal(a, a.hpM * N.warm5)); all(N.warm5Hit * atkB + soaked); soaked = 0; } }
    for (const u of A.concat(F)) { if (!u.on) continue;
      if (u.burn > 0) { u.burn -= dt; u.bt -= dt; if (u.bt <= 0) { u.bt = 1; hurt(u, cur ? 3 : N.burn * atkB * (T.ember >= 3 ? N.emberDmg3 : T.ember >= 2 ? N.emberDmg : 1) * (has2('sc_fire') ? RV.sc_fire[2] : 1) * (has2('k_fire') ? RV.k_fire : 1), null); } }
      if (mv && !u.ally) { if (u.id === 'king') bossTick(u, dt); else if (u.elite) eliteTick(u, dt); }
      if (u.regen > 0) { u.regen -= dt; heal(u, u.rv * dt, 'bathkeeper'); }
      if (u.vn > 0 && clock >= u.vt) { u.vn--; u.vt = clock + 1; hurt(u, u.vh, null); if (!u.on) continue; }
      if (u.busy > 0) u.busy -= dt; if (u.pend && clock >= u.pend[1]) { const p = u.pend; u.pend = null; u.sw++; if (u.ally && u.blind > clock && u.sw % 2 === 0) { u.n++; gain(u, N.attack == null ? 10 : N.attack); } else strike(u, p[0]); }
      if (!u.on || u.busy > 0 || u.wind) continue; u.cd -= dt; const t = pick(u); if (!t) continue;
      if (!cur && u.ally && u.mana >= u.cost && !(mv && mv.wait && u.id === 'giant' && F.some(f => f.on && f.id === 'king' && !f.wind && EVERY[boss] && (f.bt2 == null ? 8 : f.bt2) < 4)) && myTurn(u)) { castAt = clock; u.rd = null; u.mana = 0; u.busy = .5; cast(u, t); continue; }
      if (u.cd <= 0) { let c = 1; if (u.ally) { if (u.haste > clock) c *= cur ? .8 : N.haste; if (S.express && clock < 10) c *= .7; if (S.warp && u.id === 'witch') c *= .75; }
        if (u.ally) { c *= 1 - (B.haste || 0); if (X.size) { if (u.relay) { u.relay = false; c *= RV.cc_relay; } if (has2('x_hush') && clock >= 10) c *= RV.x_hush[1]; if (has2('cc_duel') && alive(F).length === 1) c *= RV.cc_duel; if (u.lunar > clock) c *= RV.sc_lunar[1]; } } if (u.ally && u.buff > clock && bd('bard')) c *= .85; if (mv && !u.ally) c *= foeSpeed(u); u.cd = u.cdb * c; const rg = u.rg && !(u.id === 'innkeeper' && !u.row); u.busy = rg ? .34 : .42; u.pend = [t, clock + (rg ? .17 : .2)]; } }
    if (cur) { const ck = A.find(a => a.on && a.id === 'clockmaker'), co = A.find(a => a.on && a.id === 'cook');
      if (ck && (clockT -= dt) <= 0) { clockT = 8; const o = alive(A).filter(a => a !== ck).sort((a, b) => b.cd - a.cd)[0]; if (o) o.haste = clock + 4; }
      if (co && (cookT -= dt) <= 0) { const h = alive(A).filter(a => a.hp < a.hpM).sort((a, b) => a.hp / a.hpM - b.hp / b.hpM)[0]; cookT = h ? 12 : 3; if (h) heal(h, h.hpM * .12); } }
    if (!alive(F).length && (gap += dt) > 1) { gap = 0; if (++wave >= enc.w.length) break; spawn(); }
    if (!cur && !revived && bd('cook') && fallen && A.some(a => a.on && a.id === 'cook')) { const d = A.find(a => !a.on); if (d) { revived = true; d.on = true; d.hp = d.hpM * N.bondCook; d.burn = 0; d.busy = .5; } }
    if (!alive(A).length) break; }
  return { tally, fallen, cuts: cuts.n, win: alive(A).length > 0 && wave >= enc.w.length, t: clock, casts, first, dealt, castBy, T, S, M, shields: alive(A).filter(a => a.sh > 0).length, end: Object.fromEntries(A.map(a => [a.id, a.on ? a.hp / a.hpM : 0])) }; }

const lineup = (g, front) => { const s = g.slice().sort((a, b) => (TANK[b] || 0) - (TANK[a] || 0)); return front ? ['innkeeper', ...s] : [...s.slice(0, 2), 'innkeeper', ...s.slice(2)]; };
const trios = []; for (let a = 0; a < 16; a++) for (let b = a + 1; b < 16; b++) for (let c = b + 1; c < 16; c++) trios.push([G[a], G[b], G[c]]);
/// log2 of the enemy strength at which this lineup wins 50% of its fights.
function power(line, enc, runs, opt) { let h = .3, sum = 0, n = 0, step = .4; for (let i = 0; i < runs; i++) { const r = fight(line, enc, Math.pow(2, h), opt); h += r.win ? step : -step; if (i < 5) step *= .72; else { sum += h; n++; } } return sum / n; }
const mean = a => a.reduce((x, y) => x + y, 0) / a.length, idx = v => Math.pow(2, v) * 100;
const NIGHT = [{ n: 2, w: [[['slime', 1, 1, 1], ['warrior', 1, 1.1, .95], ['mage', .8, 1.2, .9]], [['warrior', 1, 1.1, .95], ['warrior', 1.3, .95, 1.2], ['warrior', 1, 1.1, .95], ['mage', .8, 1.2, .9]]] }, ENC[0]];
function bondJob(list) { return list.map(i => trios[i].map(g => mean(ENC.map(e => { const line = lineup(trios[i], 1); return power(line, e, RUNS, { bonds: [g] }) - power(line, e, RUNS, {}); })))); }
function wishJob(list) { return list.map(i => { const o = {}; NIGHT.forEach(e => { for (let j = 0; j < 6; j++) { const f = fight(lineup(trios[i], j % 2), e, 1.35, {}); if (f.win) trios[i].forEach(g => { const v = g === 'ferryman' ? (f.fallen ? 0 : 1) : ['hunter', 'swordsman', 'courier', 'rabbit'].includes(g) ? f.tally['kill_' + g] || 0 : ['bard', 'clockmaker'].includes(g) ? f.tally['cast_' + g] || 0 : f.tally[g] || 0; (o[g] = o[g] || []).push(v); }); } }); return o; }); }
function job(list, opts) { if (opts.job === 'bond') return bondJob(list); if (opts.job === 'wish') return wishJob(list); return list.map(i => ENC.map(e => [1, 0].map(f => power(lineup(trios[i], f), e, RUNS, opts)))); }
async function spread(design, opts) {
  const n = Math.min(8, Math.max(2, require('os').cpus().length >> 1)), out = new Array(560);
  await Promise.all([...Array(n).keys()].map(w => new Promise((ok, no) => { const list = trios.map((_, i) => i).filter(i => i % n === w);
    const k = new Worker(__filename, { workerData: { mode: MODE, runs: RUNS, seed: 101 + w * 977, design, list, opts } }); k.on('message', r => { list.forEach((i, j) => out[i] = r[j]); ok(); }); k.on('error', no); })));
  return out; }
async function measure(design, opts) {
  const out = await spread(design, opts);
  const enc = ENC.map((_, e) => mean(out.map(o => Math.max(...o[e]))));              // average best power per night
  const best = out.map(o => mean(o.map((p, e) => Math.max(...p) - enc[e])));
  const guest = {}; G.forEach(g => { guest[g] = mean(best.filter((_, i) => trios[i].includes(g))); });
  const nights = {}; G.forEach(g => { nights[g] = ENC.map((_, e) => mean(out.filter((_, i) => trios[i].includes(g)).map(o => Math.max(...o[e]) - enc[e]))); });
  const place = [0, 1].map(f => mean(out.map(o => mean(o.map((p, e) => p[f] - enc[e])))));
  const frontBest = mean(out.map(o => o.filter(p => p[0] >= p[1]).length / 3));
  return { out, enc, best, guest, nights, place, frontBest }; }
function report(m) {
  console.log('[' + MODE + '] 손님별 파티 전투력 (평균 100). 3밤 / 8밤 / 12밤');
  G.slice().sort((a, b) => m.guest[b] - m.guest[a]).forEach(g => console.log(NAME[g].padEnd(6, '　'), idx(m.guest[g]).toFixed(0).padStart(4), ' (' + m.nights[g].map(v => idx(v).toFixed(0)).join(' / ') + ')'));
  console.log('버티는 적 배율  ' + m.enc.map(v => 'x' + Math.pow(2, v).toFixed(2)).join(' / '));
  const s = m.best.slice().sort((a, b) => a - b), q = p => idx(s[Math.floor(p * 559)]).toFixed(0);
  console.log('조합 전투력  최저 ' + q(0) + '  하위10% ' + q(.1) + '  중앙 ' + q(.5) + '  상위10% ' + q(.9) + '  최고 ' + q(1));
  console.log('루미에 앞열 ' + idx(m.place[0]).toFixed(0) + ' / 뒷열 ' + idx(m.place[1]).toFixed(0) + '  (앞열이 더 나은 경우 ' + (m.frontBest * 100).toFixed(0) + '%)');
  const T = [], C = [], F1 = []; for (let i = 0; i < 240; i++) { const e = i % 3, r = fight(lineup(trios[(i * 37) % 560], i % 2), ENC[e], Math.pow(2, m.enc[e] - .35)); T.push(r.t); C.push(r.casts); if (r.first) F1.push(r.first); }
  console.log('전투 길이 ' + mean(T).toFixed(0) + '초, 스킬 ' + mean(C).toFixed(1) + '회, 첫 스킬 ' + (F1.length ? mean(F1).toFixed(1) : '-') + '초');
  const rk = m.best.map((v, i) => [v, trios[i]]).sort((a, b) => b[0] - a[0]), nm = r => r[1].map(x => NAME[x]).join('+') + ' ' + idx(r[0]).toFixed(0);
  console.log('최강  ' + rk.slice(0, 5).map(nm).join(' | ')); console.log('최약  ' + rk.slice(-5).map(nm).join(' | ')); }
module.exports = { measure, spread, report, G, NAME, NEW, ENC, trios, idx, mean, fight, lineup, power, keeperPick, RV, GV };
const useDesign = d => { Object.assign(NEW, d); };
module.exports.useDesign = useDesign;
if (!isMainThread && !workerData.journey) parentPort.postMessage(job(workerData.list, workerData.opts));
else if (require.main === module) (async () => { if (process.argv.includes('--bonds')) { const [b, w] = await Promise.all([spread(NEW, { job: 'bond' }), spread(NEW, { job: 'wish' })]);
    for (const g of G) { const v = [], q = []; trios.forEach((t, i) => { const j = t.indexOf(g); if (j < 0) return; v.push(b[i][j]); q.push(...(w[i][g] || [])); }); console.log(NAME[g].padEnd(6, '　'), '인연 가치 ' + ((Math.pow(2, mean(v)) - 1) * 100).toFixed(1).padStart(5) + '%', ' 소원 진행/밤 ' + mean(q).toFixed(1)); } return; }
  const m = await measure(NEW, { noSyn: process.argv.includes('--no-synergy'), bonds: process.argv.includes('--all-bonds') ? 'all' : [], grow: (process.argv.find(a => a.startsWith('--grow=')) || '').slice(7).split(',').map(Number) }); report(m);
  if (process.argv.includes('--synergy')) { const z = await measure(NEW, { noSyn: true }); console.log('\n시너지 가치(켜짐 - 꺼짐, 전투력 %)');
    const add = m.out.map((o, i) => mean(o.map((p, e) => Math.max(...p) - Math.max(...z.out[i][e]))));
    const sets = MODE === 'current' ? PAIRS : {}; for (const k in sets) { const L = trios.map((t, i) => i).filter(i => sets[k].every(g => trios[i].includes(g))); console.log(k.padEnd(10), sets[k].filter(g => NAME[g]).map(g => NAME[g]).join('+').padEnd(14, '　'), ((Math.pow(2, mean(L.map(i => add[i]))) - 1) * 100).toFixed(0) + '%'); }
    if (MODE === 'design') for (const t of ['ember', 'wall', 'step', 'warm']) for (const n of [2, 3]) { const L = trios.map((_, i) => i).filter(i => trios[i].filter(g => NEW.guests[g].theme === t).length === n); if (L.length) console.log(t, n + '명', L.length + '조합', ((Math.pow(2, mean(L.map(i => add[i]))) - 1) * 100).toFixed(0) + '%'); } }
})();
