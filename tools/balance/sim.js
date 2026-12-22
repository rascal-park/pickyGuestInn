#!/usr/bin/env node
/* Guest and synergy balance check (docs/31). Compares the CURRENT battle rules (mirror of BattleScene.swift at c4df0ce)
   with the mana/skill DESIGN of docs/31. Approximation: no cards, relics, elite or room-boss moves (only the slam).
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

const FO = { slime:[40,6,1.3,0], warrior:[75,10,1.5,0], mage:[45,9,1.9,1], king:[400,14,1.8,0] };
const ENC = [   // night, waves [kind, hp x, atk x, cd x], boss hp x, boss atk x
  { n:3, w:[[['warrior',1,1.1,.9],['slime',.8,1,.8],['mage',.8,1.15,.85]],[['warrior',1,1.1,.9],['warrior',1,1.1,.9],['slime',.8,1,.8],['mage',.8,1.15,.85]]] },
  { n:8, w:[[['slime',1.5,1.15,1.1],['warrior',1.3,1.15,1.1],['mage',1.1,1.25,1]],[['slime',1.5,1.15,1.1],['warrior',1.3,1.15,1.1],['warrior',1.3,1.15,1.1],['mage',1.1,1.25,1]],[['king',1.15,1.05,1]]] },
  { n:12, w:[[['warrior',1.4,1.2,1.1],['warrior',1.45,1.4,.8],['mage',1.1,1.25,.95],['mage',1.3,1.5,.9]],[['warrior',1,1.1,.9],['warrior',.95,1.1,.95],['mage',1.1,1.1,1],['warrior',1.45,1.4,.8]],[['king',1.9,1.2,1]]] } ];

const PAIRS = { fire:['hunter','witch'], needle:['tailor'], warp:['clockmaker','witch'], chorus:['bard'], meal:['cook','tailor'], blades:['swordsman','hunter'], tome:['librarian','witch'],
  shard:['potter','tailor'], express:['courier','hunter'], farewell:['ferryman'], bastion:['giant','potter'], warmth:['bathkeeper','cook'], beacon:['guide','ferryman'], dash:['rabbit','courier'],
  breath:['dragon','witch'], chime:['clockmaker','bard'], spring:['bathkeeper','rabbit'] };

// Room-boss moves and elite abilities (docs/16, docs/38). Only used when opt.moves is set (journey.js --moves). Minion: [kind, hp x, atk x, cooldown x, hp share]
const MINION = { slime:['slime',1,1,1,.6], wolf_pup:['slime',.8,1,.8,.8], skeleton:['warrior',.95,1.1,.95,.8], gate:['warrior',.95,1.1,.95,.7], ant:['slime',.9,1,.8,.7], nol_archer:['mage',1.1,1.25,.95,.7], eyeball:['mage',1.3,1.5,.9,.7] };
const EVERY = { skeleton_captain:[9,9], ant_queen:[15,10], wolf_alpha:[12,8], mushroom_lord:[7,6], orc_chief:[10,10], nol_captain:[10,8], clock_keeper:[12,8], dragon_king:[15,15], abyss_being:[8,8], dawn_guardian:[10,20] };
/// The two synergies of 루미에. keeperFree: the player picks them (3 before 2 before nothing); otherwise they follow her row.
function keeperPick(party, lum) {
  if (!NEW.num.keeperFree) return (NEW.num.keeperThemes || [['wall'], ['ember']])[lum];
  const n = t => party.filter(g => NEW.guests[g] && NEW.guests[g].theme === t).length, v = { 0: 0, 1: 2, 2: 3, 3: 0 };
  return ['ember', 'warm', 'wall', 'step'].sort((a, b) => v[n(b)] - v[n(a)]).slice(0, 2);
}
function fight(party, enc, hard, opt = {}) {
  let keep = [];
  const mv = opt.moves, boss = enc.boss || 'slime_king', cuts = { n: 0 };
  const cur = MODE === 'current', grow = opt.grow && opt.grow.length === 2 ? opt.grow : [.12, .10], B = opt.buff || {}, atkB = 1 + grow[0] * (enc.n - 1) + (B.atk || 0), hpB = 1 + grow[1] * (enc.n - 1) + (B.hp || 0);
  const bonds2 = new Set(opt.bonds === 'all' ? party : opt.bonds || []), bd = id => bonds2.has(id), tally = {}, wish = (id, v = 1) => { tally[id] = (tally[id] || 0) + v; };
  const fhp = (1 + .11 * (enc.n - 1)) * hard, fatk = (1 + .03 * (enc.n - 1)) * Math.sqrt(hard);
  const has = id => party.includes(id), S = {};
  if (cur) for (const k in PAIRS) S[k] = !opt.noSyn && PAIRS[k].every(has);
  const lum = party.indexOf('innkeeper') < 2 ? 0 : 1;
  const T = { ember:0, wall:0, step:0, warm:0 };
  if (!cur && !opt.noSyn) {
    for (const id of party) if (NEW.guests[id].theme) T[NEW.guests[id].theme]++;
    keep = keeperPick(party, lum); for (const t of keep) T[t]++;      // 루미에 is the bridge: two groups per row
    if (opt.crest) for (const t in T) if (T[t] && (opt.crest === 'top' ? T[t] === Math.max(...Object.values(T)) && !T.done : opt.crest === t)) { T[t]++; Object.defineProperty(T, 'done', { value: 1, enumerable: false }); }      // docs/39: 문장
  }
  const gift = opt.gift || {}, N = NEW.num, KEEP = cur ? [[1.3, .7], [.8, 1.4]] : N.keeper;
  let lit = null, fallen = 0, revived = false, clock = 0, song = [], chor = [], legacy = 1, clockT = 6, cookT = 12, casts = 0, first = 0;
  const dealt = {}, castBy = {}, M = { witch: [], bossBy: '', last: '', burn2: 0, burn3: 0, marks: 0, breaks: 0, taken: 0, win4: 99, song: 0, rescue: 0, low: 1, skillHits: 0, backHits: 0, lit: 0, given: 0, giantHits: 0, bossShots: 0, waveEnds: [] };   // M: what journey.js needs for 소망·소원
  const lastCast = {}; let songers = new Set(), b2 = 0, b3 = 0; const hopes = new Set(opt.hopes || []), up = id => hopes.has(id) ? (bd(id) ? N.wishUp : N.hopeUp) : 1;
  const mk = (id, ally, st, i, hx, ax) => ({ id, ally, row: i < 2 ? 0 : 1, x: ally ? SLOT[i % 6][0] : W - SLOT[i % 6][0], y: SLOT[i % 6][1], hpM: st[0] * hx, hp: st[0] * hx, atk: st[1] * ax, cdb: st[2], rg: st[3],
    cd: .2 + rnd() * .6, busy: ally ? 0 : 1, pend: null, on: true, sh: 0, burn: 0, bt: 0, n: 0, nb: 1, haste: 0, mark: 0, mul: 1, dodge: 0, mana: 0, cost: 0, hitAt: -9, guard: 0, buff: 0, bm: 1, regen: 0, taunt: 0, kill: 1, dmgT: 0 });
  const A = party.map((id, i) => {
    const st = cur ? CUR[id] : NEW.guests[id].stats;
    const r = i < 2 ? 0 : 1, k = id === 'innkeeper';
    const u = mk(id, true, st, i, hpB * (k ? KEEP[r][0] : 1), (k ? KEEP[r][1] : 1));
    if (!cur) { u.cost = k ? NEW.guests[id].mana[r] : NEW.guests[id].mana; u.mana = N.start + (T.step >= 2 ? N.stepStart : 0) + 20 * (gift.step || 0); }
    if (opt.hp0 && opt.hp0[id] != null) u.hp = u.hpM * opt.hp0[id];
    return u; });
  const alive = L => L.filter(u => u.on); let F = [], wave = 0, gap = 0;
  const low = (n = 1) => alive(A).sort((a, b) => a.hp / a.hpM - b.hp / b.hpM).slice(0, n);
  const heal = (u, v, src) => { if (!u.on) return; v *= (cur && S.warmth ? 1.25 : 1) * (T.warm >= 2 ? N.warmHeal : 1); const o = u.hp + v - u.hpM; u.hp = Math.min(u.hpM, u.hp + v); if (src === 'bathkeeper' && u.wasLow && u.hp >= u.hpM * .6) { u.wasLow = false; M.rescue++; }
    if (src) wish(src, Math.min(v, v - Math.max(0, o))); if (T.warm >= 3 && o > 0) u.sh = Math.max(u.sh, Math.min(u.hpM * N.warmWall, u.sh + o)); };
  const wall = (u, v) => { u.sh += v * (T.wall >= 2 ? N.wallUp : 1); };
  const ignite = (f, t) => { f.burn = Math.max(f.burn, t + (T.ember >= 2 ? N.emberTime : 0)); if (f.bt <= 0) f.bt = 1; };
  const gain = (u, v) => { if (!cur && u.on) u.mana += v; };
  const addCh = () => { if (!S.chorus) return; chor = chor.filter(t => t > clock); for (let i = 0; i < (S.chime ? 2 : 1); i++) if (chor.length < (S.chime ? 4 : 3)) chor.push(clock + 6); };
  const near = (p, L) => L.sort((a, b) => dist(a, p) - dist(b, p));
  function explode(s, c) { if (c > 2) return; addCh(); s.burn = 0; for (const f of alive(F)) if (f !== s && dist(f, s) <= (S.tome ? 156 : 120)) { hurt(f, 10, null); if (c < 2) { f.burn = 3; f.bt = 1; explode(f, c + 1); } } }
  function minion(name, share) { const n = alive(F).length; if (n >= 5) return; const m = MINION[name], s = FO[m[0]], u = mk(m[0], false, [s[0] * m[1] * (share || m[4]), s[1] * m[2], s[2] * m[3], s[3]], Math.min(n, 3), fhp, fatk); u.row = n < 2 ? 0 : 1; u.busy = 0; F.push(u); }
  const someone = L => L[Math.floor(rnd() * L.length)], phase = u => u.p3 ? 3 : u.p2 ? 2 : 1;
  /// One boss move: whom it hits is fixed when the wind-up starts. [wind-up, action]
  function moveOf(u) {
    const al = alive(A), row = al.filter(a => !a.row), front = row.length || !mv.fix ? row : al, p2 = u.p2, single = L => { const t = mv.taunt && al.find(a => a.taunt > clock); return t || someone(L); }, strike = (L, m, t = 1) => [t, () => L.forEach(a => hurt(a, u.atk * m, u))];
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
      case 'dawn_guardian': { if (!p2) return [[1, () => minion('gate')]]; if (al.length < 2) return []; const t = someone(al.filter(a => a !== u.last)); u.last = t; return [[1.4, () => { if (t.on) { t.busy = Math.max(t.busy, 10); t.pend = null; t.sealed = true; } }]]; }
    } return []; }
  function bossTick(u, dt) {
    if (u.immune > clock) return;
    if (u.wind) { if (u.busy <= 0) u.wind[0][0] -= dt; if (u.wind[0][0] <= 0) { const f = u.wind.shift()[1]; if (!u.wind.length) u.wind = null; f(); } return; }
    if (!EVERY[boss]) return; if (u.bt2 == null) u.bt2 = 8; u.bt2 -= dt; const every = EVERY[boss][u.p2 ? 1 : 0];
    if (!mv.tele) { if (u.bt2 <= 0) { u.bt2 = every; moveOf(u).forEach(m => m[1]()); } return; }
    const lead = ['orc_chief', 'dragon_king', 'abyss_being'].includes(boss) || boss === 'dawn_guardian' && u.p2 ? 1.4 : 1;
    if (u.bt2 <= lead && u.busy <= 0 && !u.pend) { const m = moveOf(u); u.bt2 = every; if (m.length) u.wind = m; } }
  function bossPhase(u) { const q = u.hp / u.hpM, d = boss === 'dawn_guardian';
    if (!u.p2 && q <= (d ? .66 : .5)) u.p2 = true; else if (d && u.p2 && !u.p3 && q <= .33) u.p3 = true; else return;
    u.immune = clock + 1.5; u.busy = 1.5; u.pend = null; u.wind = null; if (u.p3) return;
    if (boss === 'slime_king') { minion('slime'); minion('slime'); } if (boss === 'skeleton_captain') { minion('skeleton', mv.fix ? .4 : 0); if (!mv.fix) minion('skeleton'); }
    if (boss === 'wolf_alpha') u.howl = clock + 8; if (boss === 'orc_chief') u.bt2 = Math.min(u.bt2, 3); if (d) u.bt2 = 3; }
  function eliteTick(u, dt) { if (u.elite === 'rage') { if (u.hp <= u.hpM * .5) u.p2 = true; return; } if (u.elite === 'barrier') return;
    if (u.et == null) u.et = u.elite === 'charge' ? 10 : 15; u.et -= dt; if (u.et > 0) return;
    if (u.elite === 'charge') { u.et = 10; const al = alive(A), t = mv.taunt && al.find(a => a.taunt > clock) || al.find(a => !a.row) || al[0]; if (t) hurt(t, u.atk * 1.5, u); }
    else if (alive(F).length < 4) { u.et = 15; const w = enc.w[wave][1], s = FO[w[0]], n = alive(F).length, m = mk(w[0], false, [s[0] * w[1], s[1] * w[2], s[2] * w[3], s[3]], n, fhp, fatk); m.row = n < 2 ? 0 : 1; m.busy = 0; F.push(m); } }
  const foeSpeed = u => { let c = 1; if (F.some(f => f.on && f.p3)) c *= .75; else if (u.p2) c *= u.elite ? .77 : .85; if (u.id === 'king' && boss === 'orc_chief' && u.p2) c *= .77; if (u.howl > clock) c *= .77; if (u.id !== 'king' && boss === 'wolf_alpha' && F.some(f => f.on && f.id === 'king' && f.howl > clock)) c *= .77; return c; };
  function hurt(u, v, src) {
    if (!u.on) return;
    if (mv && !u.ally) { if (u.immune > clock) return; if (boss === 'abyss_being' && src && src.ally && F.some(f => f.on && f.p2 && f.id === 'king') && rnd() < .2) return; }
    if (u.ally && src && (u.dodge > 0 || (S.spring && u.id === 'rabbit' && rnd() < .15))) { if (u.id === 'rabbit') { wish('rabbit'); } if (u.dodge > 0) u.dodge--; if (S.dash) hurt(src, 8, null); if (S.spring) heal(u, u.hpM * .05); return; }
    if (u.ally && src && u.id === 'rabbit') M.taken++; if (!u.ally && src && src.casting) { M.skillHits += src.id === 'hunter' ? 1 : 0; if (src.id === 'hunter' && u.id === 'king') M.bossShots++; M.backHits += src.id === 'hunter' && u.row ? 1 : 0; }
    if (!u.ally && u.mark > clock) v *= cur ? 1.25 : N.mark;
    if (cur && u.id === 'giant') v *= .85;
    if (!cur && u.guard > clock) v *= N.guard;
    if (u.ally && src && !cur && clock - u.hitAt >= .5) { u.hitAt = clock; gain(u, N.hit); }
    const v0 = v;
    if (u.sh > 0) { const s = Math.min(u.sh, v); u.sh -= s; v -= s; if (u.ally) { wish('tailor', s); if (u.id === 'potter') wish('potter', s); }
      if (u.sh <= 0 && u.ally) { if (u.id === 'potter') M.breaks++; if (u.id === 'potter' && bd('potter')) gain(u, N.bondPotter);
        const nd = (n, d) => near(u, alive(F)).slice(0, n).forEach(f => hurt(f, d, null));
        if (S.needle) { nd(2, 9); addCh(); } if (S.shard) { nd(2, 8); addCh(); } if (S.meal) heal(u, u.hpM * .08);
        if (T.wall >= 3) nd(2, N.shard * atkB); } }
    if (lit && src === lit && !u.ally) ignite(u, 1); if (u.id === 'giant') wish('giant', v); u.hp -= v; if (src && src.ally) dealt[src.id] = (dealt[src.id] || 0) + v0;
    if (S.bastion && u.id === 'giant' && src && src.on) hurt(src, 6, null);
    if (u.ally) { const q = u.hp / u.hpM; if (q < M.low) M.low = q; if (q < .5) u.wasLow = true; if (u.id === 'giant' && src) M.giantHits++; }
    if (mv && u.id === 'king' && u.hp > 0) bossPhase(u);
    if (u.hp <= 0 && u.id === 'king') A.forEach(a => { if (a.sealed) { a.sealed = false; a.busy = 0; } });
    if (u.hp <= 0) { u.on = false; u.pend = null; if (!u.ally) { M.last = src ? src.id : ''; if (u.id === 'king') M.bossBy = M.last; if (!alive(F).length) M.waveEnds.push(M.last); }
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
    const fr = L.filter(x => !x.row); return near(u, fr.length ? fr : L)[0]; };
  const pow = u => u.atk * atkB * legacy * (u.buff > clock ? (N.song - 1) * up('bard') + 1 : 1);
  function cast(u, t) {      // docs/31 skills. k = values of design.json
    casts++; castBy[u.id] = (castBy[u.id] || 0) + 1; u.casting = true; wish('cast_' + u.id); if (!first) first = clock; lastCast[u.id] = clock;
    if (party.length > 3 && party.every(x => lastCast[x] != null)) M.win4 = Math.min(M.win4, clock - Math.min(...party.map(x => lastCast[x])));
    if (u.id === 'bard') songers = new Set(); else if (u.buff > clock) { songers.add(u.id); M.song = Math.max(M.song, songers.size); }
    if (T.ember >= 2 && (u.id === 'innkeeper' ? keep.includes('ember') : NEW.guests[u.id].theme === 'ember')) lit = u; const k = NEW.guests[u.id].k.map((x, i) => u.id === 'swordsman' && i ? x : x * up(u.id)), p = pow(u), al = alive(A), fo = alive(F), hitAll = (L, m, b) => L.forEach(f => { hurt(f, p * m, u); if (b) ignite(f, b); });
    switch (u.id) {
      case 'innkeeper': if (!u.row) { wall(u, u.hpM * k[0]); u.taunt = clock + 4; al.forEach(a => a !== u && wall(a, a.hpM * k[1])); } else { hitAll(fo, k[2], 0); al.forEach(a => { if (a !== u) a.nb = Math.max(a.nb, k[3]); }); } break;
      case 'hunter': hurt(t, p * k[0], u); ignite(t, 4); if (bd('hunter')) { const b = near(t, alive(F).filter(f => f !== t))[0]; if (b) { hurt(b, p * k[0] * N.bondHunter, u); ignite(b, 4); } } break;
      case 'witch': hitAll(fo.filter(f => dist(f, t) <= N.blast), k[0], 0); fo.forEach(f => { if (f.burn > 0) hurt(f, p * k[1], u); }); { const c = fo.filter(f => dist(f, t) <= N.blast).length; wish('witch', c); M.witch.push([c, fo.length]); } if (bd('witch')) hitAll(alive(F).filter(f => dist(f, t) <= N.blast), k[0] * N.bondWitch, 0); break;
      case 'dragon': M.lit += fo.length; hitAll(fo, k[0] * (bd('dragon') ? N.bondDragon : 1), bd('dragon') ? 99 : 4); break;
      case 'librarian': { const b = fo.slice().sort((a, c) => c.hp - a.hp)[0]; if (b) { hurt(b, p * k[0], u); b.mark = clock + 6; if (!b.booked) { b.booked = true; M.marks++; } if (bd('librarian')) { const c = fo.filter(f => f !== b && f.on).sort((x, y) => y.hp - x.hp)[0]; if (c) { hurt(c, p * k[0] * N.bondBook, u); c.mark = clock + 6; } } } break; }
      case 'swordsman': { const b = fo.slice().sort((a, c) => a.hp - c.hp)[0]; if (b) { hurt(b, p * k[0], u); if (!b.on) gain(u, u.cost * k[1]); if (bd('swordsman')) { const c = alive(F).sort((x, y) => x.hp - y.hp)[0]; if (c) { hurt(c, p * k[0] * N.bondSword, u); if (!c.on && b.on) gain(u, u.cost * k[1]); } } } break; }
      case 'courier': for (let i = 0; i < (bd('courier') ? 5 : 3); i++) { const f = near(u, alive(F))[0]; if (f) hurt(f, p * k[0], u); } u.haste = clock + 4; break;
      case 'ferryman': near(u, fo).slice(0, bd('ferryman') ? 9 : 2).forEach(f => { hurt(f, p * k[0], u); if (bd('ferryman')) f.busy = Math.max(f.busy, N.bondFerry); }); (bd('ferryman') ? al : low()).forEach(a => heal(a, a.hpM * k[1])); break;
      case 'rabbit': { const b = fo.filter(f => f.row)[0] || t; hurt(b, p * k[0], u); u.dodge = 2; if (bd('rabbit')) al.forEach(a => { if (!a.row) a.dodge = Math.max(a.dodge, 1); }); break; }
      case 'tailor': low(2).forEach(a => { wall(a, a.hpM * k[0]); if (bd('tailor')) gain(a, N.bondTailor); }); break;
      case 'potter': wall(u, u.hpM * k[0]); al.forEach(a => a !== u && !a.row && wall(a, a.hpM * k[1])); break;
      case 'giant': fo.filter(f => !f.row || bd('giant')).forEach(f => { f.busy = Math.max(f.busy, bd('giant') ? N.bondGiant : k[0]); f.pend = null; if (mv && mv.cut && f.wind) { f.wind = null; f.bt2 = EVERY[boss][f.p2 ? 1 : 0] / 2; cuts.n++; } hurt(f, p * k[1], u); }); u.taunt = clock + 4; break;
      case 'cook': al.forEach(a => heal(a, a.hpM * k[0], 'cook')); low().forEach(a => heal(a, a.hpM * k[1], 'cook')); break;
      case 'bathkeeper': al.forEach(a => { a.regen = bd('bathkeeper') ? N.bondBath : 4; a.rv = a.hpM * k[0]; a.guard = clock + 4; if (mv && bd('bathkeeper') && a !== u && a.busy > .6) { a.busy = 0; a.sealed = false; } }); break;
      case 'bard': al.forEach(a => a.buff = clock + 6); break;
      case 'clockmaker': M.given += k[0] * (al.length - 1); al.forEach(a => a !== u && gain(a, k[0])); if (bd('clockmaker')) { const q = al.find(a => a.id === 'innkeeper'); if (q) gain(q, N.bondClock); } fo.forEach(f => f.busy = Math.max(f.busy, k[1])); break;
      case 'guide': { const b = fo.slice().sort((a, c) => c.atk / c.cdb - a.atk / a.cdb)[0]; if (b) { b.focus = clock + 5; b.mark = clock + 5; hurt(b, p * k[1], u); } low().forEach(a => heal(a, a.hpM * k[0])); break; }
    }
    lit = null; u.casting = false; if (T.step >= 3) al.forEach(a => a !== u && gain(a, N.stepCast)); }
  function strike(u, t) {
    if (!u.on) return; if (!t.on) { t = alive(u.ally ? F : A)[0]; if (!t) return; } u.n++;
    if (!u.ally) { if (u.id === 'king' && u.n % 4 === 0 && !(mv && mv.oneSlam && boss !== 'slime_king')) alive(A).filter(a => !a.row).forEach(a => hurt(a, u.atk * .9, u)); else hurt(t, u.atk, u); return; }
    let d = pow(u) * u.nb; u.nb = 1;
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
    for (const a of alive(A)) { if (cur && a.id === 'potter') a.sh = Math.max(a.sh, 25); if (S.bastion && !a.row) a.sh += 15; if (S.dash && !a.row) a.dodge = 1; if (T.wall >= 2) wall(a, a.hpM * N.wallWave); if (gift.wall) wall(a, a.hpM * .05 * gift.wall); if (T.warm >= 2) heal(a, a.hpM * N.warmWave); if (gift.warm) heal(a, a.hpM * .06 * gift.warm); } }
  if (cur && has('bathkeeper')) A.forEach(a => a.hp = Math.min(a.hpM, a.hp * 1)); spawn();
  const dt = .05, lim = 240;
  while (clock < lim) { clock += dt; { let c = 0; for (const f of F) if (f.on && f.burn > 0) c++; b2 = c >= 2 ? b2 + dt : 0; b3 = c >= 3 ? b3 + dt : 0; if (b2 > M.burn2) M.burn2 = b2; if (b3 > M.burn3) M.burn3 = b3; }
    for (const u of A.concat(F)) { if (!u.on) continue;
      if (u.burn > 0) { u.burn -= dt; u.bt -= dt; if (u.bt <= 0) { u.bt = 1; hurt(u, cur ? 3 : N.burn * atkB * (T.ember >= 3 ? N.emberDmg3 : T.ember >= 2 ? N.emberDmg : 1), null); } }
      if (mv && !u.ally) { if (u.id === 'king') bossTick(u, dt); else if (u.elite) eliteTick(u, dt); }
      if (u.regen > 0) { u.regen -= dt; heal(u, u.rv * dt, 'bathkeeper'); }
      if (u.busy > 0) u.busy -= dt; if (u.pend && clock >= u.pend[1]) { const p = u.pend; u.pend = null; strike(u, p[0]); }
      if (!u.on || u.busy > 0 || u.wind) continue; u.cd -= dt; const t = pick(u); if (!t) continue;
      if (!cur && u.ally && u.mana >= u.cost && !(mv && mv.wait && u.id === 'giant' && F.some(f => f.on && f.id === 'king' && !f.wind && EVERY[boss] && (f.bt2 == null ? 8 : f.bt2) < 4))) { u.mana = 0; u.busy = .5; cast(u, t); continue; }
      if (u.cd <= 0) { let c = 1; if (u.ally) { if (u.haste > clock) c *= cur ? .8 : N.haste; if (S.express && clock < 10) c *= .7; if (S.warp && u.id === 'witch') c *= .75; }
        if (u.ally) c *= 1 - (B.haste || 0); if (u.ally && u.buff > clock && bd('bard')) c *= .85; if (mv && !u.ally) c *= foeSpeed(u); u.cd = u.cdb * c; const rg = u.rg && !(u.id === 'innkeeper' && !u.row); u.busy = rg ? .34 : .42; u.pend = [t, clock + (rg ? .17 : .2)]; } }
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
module.exports = { measure, spread, report, G, NAME, NEW, ENC, trios, idx, mean, fight, lineup, power, keeperPick };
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
