// Who may be heard when four guests and a pack of monsters fight at once (docs/art/04_SOUND_PLAN.md §4). Decides only from what already sounded, so the app can use the same rules.
// sounds: [{ t, file, kind: swing|land|cast|burst|bite|down, len }] in time order -> { voices: [{ ...sound, t, gain, pan, rate, fades: [[time, level]] }], ducks: [[from, to]], dropped }
const MIX = { rank: { swing: 0, down: 1, bite: 1, land: 2, cast: 3, burst: 4 }, gain: { swing: 0.34, down: 0.42, bite: 0.42, land: 0.72, cast: 0.6, burst: 0.95 },
  most: 5, step: 0.05, wait: 0.1, same: 0.22, hush: 0.45, hushTo: 0.35 };
function mixFight(sounds, rnd) {
  const voices = [], ducks = [], last = {}; let dropped = 0, front = -9, hush = -9, burst = -9;
  for (const s of sounds) {
    const mine = MIX.rank[s.kind], foe = mine === 1, big = mine >= 3; let t = s.t, gain = MIX.gain[s.kind];
    const busy = voices.filter((v) => v.t <= t && v.end > t);
    if (foe && t - (last[s.file] ?? -9) < MIX.same) { dropped++; continue; }                 // one pack, one voice
    if (s.kind === 'swing' && (busy.length >= 3 || t < hush)) { dropped++; continue; }          // the hit matters, not the swing
    if (!big) { t = Math.max(t, front + MIX.step); if (t - s.t > MIX.wait) { dropped++; continue; } }   // hits line up one behind the other
    if (busy.length >= MIX.most) { const weak = busy.filter((v) => MIX.rank[v.kind] < mine).sort((a, b) => MIX.rank[a.kind] - MIX.rank[b.kind] || a.t - b.t)[0]; if (!weak) { dropped++; continue; } weak.fades.push([t, 0]); weak.end = t; }
    if (!big && busy.length >= 3) gain *= 0.78;
    if (!big && t < hush) gain *= MIX.hushTo + (mine === 2 ? 0.2 : 0);
    if (s.kind === 'burst') { if (t - burst < 0.35) gain *= 0.7; burst = t; hush = t + MIX.hush; ducks.push([t, hush]); for (const v of busy) if (MIX.rank[v.kind] < 3 && v.end > t) v.fades.push([t, MIX.hushTo]); }
    last[s.file] = t; if (!big) front = t;
    const rate = big ? 1 : 0.94 + rnd() * 0.12; voices.push({ ...s, t, gain, pan: foe ? 0.3 : -0.25, rate, end: t + s.len / rate * 0.7, fades: [] });
  }
  return { voices, ducks, dropped };
}
/** The rule of the app today: only the same file within 60 ms is held back. */
function mixToday(sounds, rnd) {
  const last = {}, voices = []; let dropped = 0;
  for (const s of sounds) { if (s.t - (last[s.file] ?? -9) < 0.06) { dropped++; continue; } last[s.file] = s.t; voices.push({ ...s, gain: { swing: 0.7, down: 0.5, bite: 0.5, land: 0.7, cast: 0.75, burst: 0.95 }[s.kind], pan: 0, rate: 1, end: s.t + s.len * 0.7, fades: [] }); }
  return { voices, ducks: [], dropped };
}
/** A made-up fight of `length` seconds: the same seed gives the same fight. */
const COOLDOWN = { hunter: 1, giant: 2, swordsman: 1.1, witch: 1.6, dragon: 1.5, ferryman: 1.1, innkeeper_key: 1.2, innkeeper_lantern: 1.2, librarian: 1.6, tailor: 1.3, potter: 1.4, courier: 0.7, rabbit: 0.9, clockmaker: 1.4, bard: 1, cook: 1.4, bathkeeper: 1.4, guide: 1.1 };
function makeFight(party, pack, gaps, lens, length, seed) {
  const rnd = () => { seed = (seed * 1664525 + 1013904223) % 4294967296; return seed / 4294967296; }, sounds = [], acts = [];
  const say = (t, kind, id) => sounds.push({ t, kind, file: 'sfx_' + kind + '_' + id + '.wav', len: lens['sfx_' + kind + '_' + id + '.wav'] });
  const g = party.map((id, i) => ({ id, i, next: 0.7 + rnd() * 0.5, skill: 3 + i * 1.3 + rnd() * 0.8 })), jobs = []; let foes = [], wave = 0, calm = 0;
  for (let t = 0; t < length; t += 0.01) {
    if (!foes.length && t >= calm && t < length - 3) { foes = pack.map((id, i) => ({ id, i, hp: 3 + Math.floor(rnd() * 3), next: t + 1 + rnd() * 0.35, cd: 1.3 + rnd() * 0.6 })); wave++; acts.push([t, 'wave', foes.map((f) => f.id)]); }
    const hurt = (f, n) => { if (!foes.includes(f)) return; f.hp -= n; if (f.hp <= 0) { foes.splice(foes.indexOf(f), 1); say(t + 0.02, 'down', f.id); acts.push([t, 'down', f.i]); if (!foes.length) calm = t + 1.3; } else acts.push([t, 'hurt', f.i]); };
    for (const j of jobs.filter((x) => !x.done && x.t <= t)) { j.done = true; if (j.kind === 'land') { say(t, 'land', j.g.id); hurt(foes[0], 1); } else { say(t, 'burst', j.g.id); [...foes].forEach((f) => hurt(f, 2)); } }
    if (foes.length) for (const x of g) if (t >= x.next) {
      const [a, b] = gaps[x.id], big = t >= x.skill; say(t, big ? 'cast' : 'swing', x.id); acts.push([t, big ? 'skill' : 'hit', x.i, big ? b : a]); jobs.push({ t: t + (big ? b : a) / 1000, kind: big ? 'burst' : 'land', g: x });
      x.next = t + COOLDOWN[x.id] * (0.96 + rnd() * 0.08) + (big ? 0.5 : 0); if (big) x.skill = t + 7 + rnd();
    }
    for (const f of foes) if (t >= f.next) { say(t, 'bite', f.id); acts.push([t, 'bite', f.i]); f.next = t + f.cd; }
  }
  return { sounds: sounds.sort((a, b) => a.t - b.t), acts, rnd };
}
