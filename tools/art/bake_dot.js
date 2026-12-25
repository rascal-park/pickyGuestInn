// 새 도트 이펙트(PVFX Foundry, CC0)를 앱용 그림 시트로 굽는다. 조각 이름은 bake_fx.js의 것과 같아서 앱이 그대로 바꿔 끼운다.
//   node tools/art/bake_dot.js     assets/fx/dot/(그림 + fxd_sheets.json), ios/native-assets.txt의 fxd_ 줄을 새로 쓴다
// 여기 없는 이름(평타, 상태 표시, 몬스터·보스)은 앱이 기존 그림을 쓴다. 원본 시트는 art-src/art-compare-preview/fx, 확대와 색칠은 fx-dot.js.
// 조각: [길이(초), (g 앞, b 뒤, q 지난 시간) => 그리기, 도는 그림이면 1]. (0, 0) = 앱이 놓는 자리(발밑, 가슴, 손), 아래가 +y, 단위 pt.
const { grab, pack } = require('./fx_pack.js'), fs = require('fs'), path = require('path'), ROOT = path.join(__dirname, '../..'), OUT = path.join(ROOT, 'assets/fx/dot'), SRC = path.join(ROOT, 'art-src/art-compare-preview/fx');
global.window = global; global.Image = class {}; global.document = { createElement: () => ({ getContext: () => ({ createImageData: (w, h) => ({ data: new Uint8ClampedArray(w * h * 4) }), putImageData() {} }) }) };
require(path.join(SRC, 'sheets.js')); for (const f of ['engine', 'new', 'guests', 'foes', 'scene', 'big', 'dot']) require(path.join(ROOT, 'art-src/battle-preview/fx-' + f + '.js'));
const { readPng } = require('./restyle_monsters.js'), { Px, D, lerp, clamp } = FX, { P } = FXNEW.H, { S } = FXDOT, OX = 450, OY = 525, put = (px, n, x, y, t, o) => FXDOT.put(px, n, x + OX / D, y + OY / D, t, o);      // 기준점은 그림판 안쪽
for (const n in DOT_SHEETS) { const im = readPng(path.join(SRC, n + '.png')), d = Uint8Array.from(im.d); S[n] = { ...DOT_SHEETS[n], W: im.w, d: new Uint32Array(d.buffer) }; }
const out = (q, s, d = .25) => 1 - clamp((q - s) / d), CH = -46;       // CH: 발밑에서 가슴까지
const glint = ramp => [.4, (g, b, q) => put(g, 'weapon-charge-glint', 0, 0, q, { ramp, sp: 1.9 })], cast = (ramp, len) => [len, (g, b, q) => put(b, 'arcane-cast', 0, 0, q, { ramp, sp: .9 / len })], none = [.05, () => {}];
const T = {};

// ---- 불씨
T.hunter_charge = glint(P.fire); T.hunter_loose = [.3, (g, b, q) => put(g, 'iaijutsu-sheathe-flash', 0, 0, q + .06, { ramp: P.fire, sp: 2 })];
T.hunter_bolt = [.42, (g, b, q) => { put(g, 'fireball-flight', 0, 0, q, { ramp: P.fire }); put(g, 'arrow-flight', 6, 0, q); }, 1];
T.hunter_burst = [.72, (g, b, q) => { put(g, 'crit-hit', 0, 0, q + .03, { z: 3, sp: 1.5 }); put(b, 'fireball-impact', 0, 0, q, { z: 3, ramp: P.fire, sp: 1.3 }); }];
T.hunter_aim = [.59, (g, b, q) => put(b, 'lock-on-reticle', 0, 0, q, { ramp: P.fire })]; T.hunter_unlock = [.6, (g, b, q) => put(b, 'super-flash-ring', 0, 0, q, { ramp: P.fire, sp: 1.4 })];
T.witch_charge = cast(P.arc, .56);
const ring = (b, q) => put(b, 'shockwave-ring', 0, 0, q, { z: 4, ramp: P.arc }), shade = (b, q, a) => put(b, 'meteor-shadow', 0, 0, q, { ramp: P.arc, a: q < a ? 1 : 0 });
T.witch_circle = [1.2, (g, b, q) => { shade(b, q, .3); ring(b, q - .3); }]; T.witch_circle2 = [1.6, (g, b, q) => { shade(b, q, .72); ring(b, q - .3); ring(b, q - .72); }];
T.witch_fall = T.witch_fall2 = T.witch_fall3 = [.3, (g, b, q) => put(g, 'holy-lance-flight', lerp(-62, 0, clamp(q / .28)), lerp(-190, -30, clamp(q / .28)), q, { z: 3, ramp: P.arc })];
T.witch_burst = T.witch_burst2 = [.75, (g, b, q) => put(g, 'arcane-burst', 0, 0, q + .06, { z: 4, ramp: P.arc, sp: 1.8 })];
T.dragon_inhale = T.dragon_inhale2 = cast(P.fire, .38);
T.dragon_breath = T.dragon_breath2 = [1, (g, b, q) => [0, 1, 2].forEach(i => put(g, 'fire-breath', i * 6, i * 3 - 3, q - i * .08, { z: 3, ramp: P.fire, sp: 1.6 }))];
T.dragon_burst = T.dragon_burst2 = [1, (g, b, q) => { put(g, 'fireball-impact', 0, 0, q, { z: 3, ramp: P.fire, sp: 1.3 }); put(b, 'ground-flames', 0, 46, q, { ramp: P.fire, a: out(q, .75) }); }];
T.librarian_charge = cast(P.ink, .5);
T.librarian_mark = T.librarian_mark2 = [1.3, (g, b, q) => { put(b, 'necro-summon-circle', 0, 0, q + .3, { z: 3, ramp: P.ink, a: out(q, .9) }); put(b, 'hex-sigil', 0, CH, q + .3, { ramp: P.ink }); put(g, 'shadow-tendrils', 0, 0, q, { ramp: P.ink }); put(g, 'shadow-burst', 0, CH, q + .06, { z: 3, ramp: P.ink.slice(1), sp: 1.5 }); put(b, 'super-flash-ring', 0, CH, q, { ramp: P.ink.slice(1), sp: 1.3 }); }];

// ---- 방벽 (tailor_thread: 실은 기존 그림)
T.tailor_charge = glint(P.thread); T.tailor_sew = T.tailor_sew2 = [1.2, (g, b, q) => { put(b, 'healing-circle', 0, 0, q + .15, { ramp: P.thread, a: out(q, .9) }); put(g, 'shield-bubble', 0, 0, q, { ramp: P.thread, a: out(q, .95) }); put(g, 'shielded-orbit', 0, -34, q, { ramp: P.gold, a: out(q, .95) }); }];
T.potter_charge = glint(P.clay); T.potter_ward = [1.2, (g, b, q) => { put(b, 'fire-pillar', 0, 0, q + .25, { ramp: P.fire, a: out(q, .95) }); [-40, 40].forEach(d => put(b, 'incinerate', d, 0, q + .1, { ramp: P.fire, a: out(q, .95) })); put(g, 'fortify-armor', 0, 0, q, { z: 3, ramp: P.clay, a: out(q, .9) }); put(g, 'aegis-ward', 0, CH, q + .1, { ramp: P.clay, a: out(q, .9) }); }];
T.potter_bond = [1.2, (g, b, q) => { put(g, 'rock-shatter', 0, 0, q, { z: 3, ramp: P.clay, sp: 1.3 }); put(b, 'radiant-burst', 0, CH, q, { ramp: P.fire, sp: 1.3 }); put(g, 'mana-regen', 0, 0, q - .25, { ramp: P.mana, a: out(q, .9) }); }];
T.giant_charge = [.4, (g, b, q) => put(b, 'power-up-aura', 0, 0, q, { ramp: P.dust, a: out(q, .25, .15) })]; T.giant_swing = none;
const slam = z => [1, (g, b, q) => { put(b, 'fissure', -12, 0, q + .08, { z: 3, ramp: P.stone, sp: 1.8 }); put(b, 'crater-impact', 34, 8, q + .08, { z, ramp: P.dust, sp: 1.8 }); }], spike = z => [.85, (g, b, q) => { put(b, 'counter-hit-burst', 0, CH, q + .05, { z: 2, ramp: P.dust, sp: 1.3 }); put(g, 'rock-shatter', 0, 0, q, { z, ramp: P.stone, sp: 1.5 }); }];
T.giant_slam = slam(3); T.giant_slam2 = slam(4); T.giant_spike = spike(2); T.giant_spike2 = spike(3);
T.swordsman_dust = [.45, (g, b, q) => put(b, 'speed-lines', 0, -40, q, { ramp: P.steel, a: out(q, .2) })];
const cut = n => [.8, (g, b, q) => { put(g, 'iaijutsu-sheathe-flash', 0, 0, q + .1, { z: 3, ramp: P.steel }); put(g, n, 0, 0, q + .06, { z: 3, ramp: P.steel, mid: 1 }); put(g, 'clash-sparks', 0, 0, q, { ramp: P.gold, a: out(q, .3) }); put(b, 'shockwave-ring', 0, 46, q, { z: 3, ramp: P.steel, sp: 1.3 }); }];
T.swordsman_skill = cut('heavy-cleave'); T.swordsman_bond = cut('x-slash');

// ---- 발걸음
T.courier_charge = glint(P.step); T.haste_up = [.85, (g, b, q) => { put(b, 'speed-lines', 0, -40, q, { ramp: P.step, a: out(q, .5) }); put(g, 'haste', 0, 0, q, { ramp: P.step, a: out(q, .55) }); }];
T.courier_express = [.48, (g, b, q) => put(g, 'arcane-bolt-flight', 0, 0, q, { ramp: P.step }), 1];
T.courier_stamp = [.6, (g, b, q) => put(g, 'arcane-bolt-impact', 0, 0, q + .03, { sp: 1.4, ramp: P.step })]; T.courier_stamp2 = [.5, (g, b, q) => put(g, 'counter-hit-burst', 0, 0, q + .03, { z: 3, sp: 1.3, ramp: P.gold })];
T.rabbit_leap = [.6, (g, b, q) => put(b, 'super-jump-launch', 0, 0, q + .06, { ramp: P.moon })]; T.rabbit_veil = [1, (g, b, q) => put(g, 'invincible-shimmer', 0, 0, q, { ramp: P.moon, a: out(q, .7) })];
T.rabbit_smash = [.75, (g, b, q) => { put(b, 'super-flash-ring', 0, CH, q, { ramp: P.moon }); put(g, 'kick-arc', 0, CH, q + .08, { z: 3, ramp: P.moon }); put(g, 'star-burst-pickup', 0, CH, q + .06, { z: 3, ramp: P.gold, sp: 1.4 }); }];
T.clockmaker_charge = cast(P.brass, .36); T.clockmaker_dial = T.clockmaker_dial2 = [1.15, (g, b, q) => put(b, 'time-stop', 0, CH, q + .1, { z: 4, ramp: P.brass, mid: 1, a: out(q, .85) })];
T.clockmaker_wind = T.clockmaker_wind2 = [1.1, (g, b, q) => put(g, 'mana-regen', 0, 0, q, { ramp: P.mana, a: out(q, .85) })]; T.clock_stop = [.85, (g, b, q) => put(g, 'slowed', 0, 0, q, { ramp: P.brass, a: out(q, .6) })];
T.bard_charge = glint(P.song); T.bard_chime = [1.1, (g, b, q) => { put(b, 'shockwave-ring', 0, 0, q, { z: 4, ramp: P.song }); put(b, 'shockwave-ring', 0, 0, q - .18, { z: 3, ramp: P.song, sp: 1.2 }); }]; T.bard_staff = T.bard_staff2 = none;       // bard_door(인연의 문)는 기존 그림
T.bard_song = T.bard_song2 = [1.2, (g, b, q) => { put(b, 'power-up-aura', 0, 0, q, { ramp: P.song, a: out(q, .95) }); put(g, 'music-notes', 4, -74, q, { ramp: P.song, a: out(q, .95) }); put(g, 'music-notes', -22, -48, q - .25, { ramp: P.gold, a: out(q, .95) }); }];

// ---- 온기
T.cook_steam = [.6, (g, b, q) => put(g, 'cooking-simmer', 2, 22, q, { ramp: P.soup.slice(2), a: out(q, .45, .15) })]; T.cook_glob = [.42, (g, b, q) => put(g, 'fireball-flight', 0, 0, q, { ramp: P.soup }), 1];
T.cook_meal = [1.2, (g, b, q) => { put(b, 'healing-circle', 0, 0, q + .2, { ramp: P.soup, a: out(q, .9) }); put(b, 'healing-wave', 0, 0, q + .08, { ramp: P.soup, sp: 1.3 }); put(g, 'regen-aura', 0, 0, q, { ramp: P.soup, a: out(q, .95) }); }];
T.cook_rescue = [1.3, (g, b, q) => { put(b, 'blessing-beam', 0, 0, q + .1, { z: 3, ramp: P.soup, sp: 1.2 }); put(b, 'healing-wave', 0, 0, q, { z: 3, ramp: P.soup }); put(g, 'heal-plus', 0, -40, q - .2, { ramp: P.gold }); }];
T.bathkeeper_charge = glint(P.water); T.bathkeeper_water = T.bathkeeper_water2 = [1.25, (g, b, q) => { put(b, 'healing-spring', 0, 6, q + .1, { z: 3, ramp: P.water, a: out(q, .95) }); put(b, 'water-geyser', 0, 0, q, { ramp: P.water, sp: 1.2 }); put(g, 'bubble-shield', 0, 0, q - .2, { ramp: P.water, a: out(q, .95) }); put(g, 'steam-burst', 26, 0, q - .3, { ramp: P.steam }); }];
T.guide_charge = glint(P.gold); T.guide_mark = [1.15, (g, b, q) => { put(b, 'holy-smite', 0, 0, q + .12, { ramp: P.gold }); put(b, 'taunt-aura', 0, 0, q, { ramp: P.gold, a: out(q, .9) }); put(g, 'target-mark', 0, CH, q, { ramp: P.fire, a: out(q, .9) }); }];
T.guide_lights = [1.1, (g, b, q) => { put(b, 'regen-aura', 0, 0, q, { ramp: P.gold, a: out(q, .85) }); put(g, 'mana-regen', 0, 0, q, { ramp: P.mana, a: out(q, .85) }); }];
T.ferryman_charge = [.5, (g, b, q) => put(b, 'water-splash', 0, 2, q, { ramp: P.water, sp: 3 })]; const wave = far => [.72, (g, b, q) => put(g, 'tidal-wave', lerp(14, far, clamp(q / .5)), 6, q + .3, { z: 3, ramp: P.water, sp: 1.15 })];
T.ferryman_wave = wave(200); T.ferryman_wave2 = wave(230); T.ferryman_crash = [1, (g, b, q) => put(g, 'water-splash', 0, 0, q + .06, { z: 3, ramp: P.water, sp: 1.4 })];

// ---- 루미에
const bless = (g, b, q) => { put(b, 'consecrated-ground', 0, 0, q + .2, { ramp: P.gold, a: out(q, .9) }); put(g, 'aegis-ward', 0, CH, q, { ramp: P.gold, a: out(q, .9) }); };
T.key_charge = glint(P.gold); T.key_ward = [1.15, bless]; T.key_lock = [1.15, (g, b, q) => { bless(g, b, q); put(g, 'lock-unlock', 34, -70, q + .05, { ramp: P.brass }); }]; T.taunt = [.8, (g, b, q) => put(b, 'taunt-aura', 0, 0, q, { ramp: P.gold, a: out(q, .5) })];
T.lantern_charge = glint(P.gold); T.lantern_raise = [1.2, (g, b, q) => { put(g, 'light-orb-heal', 27, -78, q + .05, { z: 3, ramp: P.gold }); put(b, 'shockwave-ring', 0, 0, q, { z: 3, ramp: P.gold }); }];
T.lantern_fall = [1.2, (g, b, q) => { put(b, 'blessing-beam', 0, 0, q + .15, { ramp: P.gold }); put(g, 'radiant-burst', 0, CH, q + .08, { ramp: P.gold, sp: 1.4 }); put(b, 'holy-nova', 0, 0, q, { z: 2, ramp: P.gold, sp: 1.4 }); }]; T.lantern_bless = [1.1, (g, b, q) => put(b, 'regen-aura', 0, 0, q, { ramp: P.gold, a: out(q, .85) })];

// ---- 시너지
T.syn_blaze = [1.1, (g, b, q) => { put(b, 'flame-ring', 0, 0, q + .2, { ramp: P.fire }); put(g, 'big-explosion', 0, 0, q + .04, { sp: 1.7 }); put(b, 'fire-nova', 0, 0, q, { z: 3, ramp: P.fire }); }];
T.ember_glob = [.42, (g, b, q) => put(g, 'fireball-flight', 0, 0, q, { ramp: P.fire }), 1]; T.ember_catch = [.7, (g, b, q) => put(g, 'fireball-impact', 0, 0, q, { ramp: P.fire, sp: 1.3 })];
T.syn_bastion_ring = [.7, (g, b, q) => put(b, 'crater-impact', 0, 0, q + .08, { z: 3, ramp: P.wall, sp: 1.8 })]; T.syn_bastion = [1.2, (g, b, q) => { put(g, 'barrier-block', 30, -38, q + .1, { ramp: P.wall, mid: 1 }); put(g, 'shield-bubble', 0, 0, q, { ramp: P.wall, a: out(q, .9) }); }];
T.syn_shard = [.7, (g, b, q) => put(g, 'rock-shatter', 0, -10, q, { ramp: P.wall, sp: 1.5 })];
T.syn_dash_wind = [1.1, (g, b, q) => { [0, 1, 2, 3, 4].forEach(i => put(i & 1 ? g : b, 'wind-gust', i * 60 - 110, (i * 37) % 70 - 84, q + .1 - i * .05, { ramp: P.step })); const k = clamp(q / .8); if (k < 1) put(g, 'whirlwind', lerp(-130, 200, k), 10, q, { ramp: P.step }); }];
T.syn_dash = [1.1, (g, b, q) => { put(b, 'haste', 0, 0, q, { ramp: P.step, a: out(q, .5) }); put(g, 'mana-regen', 0, 0, q - .1, { ramp: P.mana, a: out(q, .85) }); }]; T.syn_express = [.65, (g, b, q) => { put(b, 'speed-lines', 0, -40, q, { ramp: P.step, a: out(q, .35) }); put(b, 'haste', 0, 0, q, { ramp: P.step, a: out(q, .4) }); }];
T.syn_warmth_fire = [1.25, (g, b, q) => { put(b, 'healing-circle', 0, 0, q + .2, { z: 4, ramp: P.soup, a: out(q, 1) }); put(g, 'campfire', 0, 14, q, { ramp: P.fire, a: out(q, 1) }); }];
T.syn_warmth = T.syn_meal = [1.1, (g, b, q) => { put(b, 'healing-wave', 0, 0, q, { ramp: P.soup }); put(g, 'regen-aura', 0, 0, q, { ramp: P.gold, a: out(q, .85) }); put(g, 'shield-gain', 0, -44, q - .3, { ramp: P.gold, sp: 1.2 }); }];

// ---- 굽기: 1초에 16칸. 이름만 다른 같은 조각은 그림을 한 번만 굽는다
const W = 1160, H = 860, FPS = 16, g = new Px(W, H), b = new Px(W, H), made = new Map(), table = {}, list = [], keep = new Set(); let bytes = 0, mem = 0; const big = [];
fs.mkdirSync(OUT, { recursive: true });
for (const n in T) { const [len, draw, loop] = T[n]; if (made.has(T[n])) { table[n] = { ...table[made.get(T[n])], file: made.get(T[n]) }; continue; } made.set(T[n], n);
  const k = Math.max(1, Math.round(len * FPS)), ms = [...Array(k + 1)].map((_, i) => Math.round(len * i / k * 1000)), cells = [];
  for (let i = 0; i < k; i++) { g.clear(); b.clear(); draw(g, b, len * (i + .3) / k); cells.push([b, g].map(p => { const [c, edge] = grab(p, OX, OY); if (edge) console.log('그림판 끝에 닿음:', n, i); return c; })); }
  const L = pack(cells); table[n] = { ms, loop: !!loop }; for (const l of L) { const f = 'fxd_' + n + (l.back ? '_b' : '') + '.png'; keep.add(f); fs.writeFileSync(path.join(OUT, f), l.png); list.push(`${f} assets/fx/dot/${f}`); table[n][l.back ? 'back' : 'front'] = l.at; bytes += l.png.length; mem += l.iw * l.ih * 4; if (l.ih > 4096) console.log('너무 긴 시트:', f, l.ih); }
  big.push([n, L.reduce((a, l) => a + l.iw * l.ih * 4, 0) / 1e6]); }
for (const f of fs.readdirSync(OUT)) if (/^fxd_.*\.png$/.test(f) && !keep.has(f)) fs.unlinkSync(path.join(OUT, f));
fs.writeFileSync(path.join(OUT, 'fxd_sheets.json'), '{\n' + Object.entries(table).map(([k, v]) => JSON.stringify(k) + ':' + JSON.stringify(v)).join(',\n') + '\n}\n'); list.push('fxd_sheets.json assets/fx/dot/fxd_sheets.json');
const na = path.join(ROOT, 'ios/native-assets.txt'); fs.writeFileSync(na, fs.readFileSync(na, 'utf8').split('\n').filter(l => l && !l.startsWith('fxd_')).concat(list).join('\n') + '\n');
console.log(`조각 ${Object.keys(T).length}개, 그림 ${keep.size}장, ${(bytes / 1e6).toFixed(2)}MB (펼치면 ${(mem / 1e6).toFixed(0)}MB)`); big.sort((a, c) => c[1] - a[1]).slice(0, 8).forEach(r => console.log(' ', r[0], r[1].toFixed(1) + 'MB'));
