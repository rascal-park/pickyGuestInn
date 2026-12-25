#!/usr/bin/env python3
"""12-night balance simulator for Inn the Night (mirrors ios/PickyGuestsInn/BattleScene.swift + JourneyState.swift).

Usage: python3 tools/balance/sim.py [runs] [--policy smart|casual] [--table]
It is an APPROXIMATION of the Swift combat (no synergies except a flat attack bonus, simplified guest solo effects).
Use it to compare number sets, then confirm by playing. Keep the tables below in sync with BattleScene.specs.
"""
import math, random, sys

import os
BONDS = os.environ.get('BONDS', '1') == '1'   # docs/game/20 inn bonds (every 4th keeper attack)
KEEPER_MODE = os.environ.get('KEEPER', 'front')   # front | back | off (compare keeper placements)
KEEPER = {'off': {0: (1, 1), 1: (1, 1)}}.get(KEEPER_MODE, {0: (1.3, 0.7), 1: (0.8, 1.4)})   # (hp x, atk x) docs/game/19: back row atk 1.4
W = 844.0  # scene width in points (landscape iPhone)
ALLY_SLOTS = [(238, 175), (218, 100), (135, 205), (118, 128)]

def foe_slot(i, boss):
    if boss: return (W - 170, 105)
    x, y = ALLY_SLOTS[i % 4]
    return (W - x, y)

def dist(a, b): return math.hypot(a[0] - b[0], (a[1] - b[1]) * 1.6)

# ---- base specs: hp, atk, cooldown, ranged
CORE = {
    "innkeeper": (120, 8, 1.2, True), "hunter": (80, 14, 1.0, True), "tailor": (95, 6, 1.4, False), "witch": (70, 12, 1.8, True),
    "slime": (40, 6, 1.3, False), "slime_warrior": (75, 10, 1.5, False), "slime_mage": (45, 9, 1.9, True), "slime_king": (460, 16, 1.7, False),
}

# ---- FOE variants: id -> (base, hp x, atk x, cd x). Edit THESE when tuning, then copy to BattleScene.swift.
FOES = {
    "slime": ("slime", 1, 1, 1), "slime_warrior": ("slime_warrior", 1, 1, 1), "slime_mage": ("slime_mage", 1, 1, 1),
    "slime_king": ("slime_king", 1, 1, 1),
    "skeleton": ("slime_warrior", 0.95, 1.1, 0.95), "zombie": ("slime_warrior", 1.3, 0.95, 1.2), "ghost": ("slime_mage", 0.8, 1.2, 0.9),
    "ant": ("slime", 0.9, 1.0, 0.8), "ant_soldier": ("slime_warrior", 1.1, 1.05, 1.0), "ant_winged": ("slime_mage", 0.9, 1.1, 0.9),
    "wolf": ("slime_warrior", 1.0, 1.1, 0.9), "wolf_pup": ("slime", 0.8, 1.0, 0.8), "bat": ("slime_mage", 0.8, 1.15, 0.85),
    "mushroom": ("slime", 1.3, 1.0, 1.1), "mushroom_toxic": ("slime_warrior", 1.1, 1.15, 1.0), "mushroom_vine": ("slime_mage", 1.1, 1.1, 1.0),
    "orc": ("slime", 1.5, 1.15, 1.1), "orc_warrior": ("slime_warrior", 1.3, 1.15, 1.1), "orc_shaman": ("slime_mage", 1.1, 1.25, 1.0),
    "nol": ("slime", 1.4, 1.2, 1.0), "nol_soldier": ("slime_warrior", 1.2, 1.2, 1.0), "nol_archer": ("slime_mage", 1.1, 1.25, 0.95),
    "gear": ("slime", 1.6, 1.2, 1.1), "gear_soldier": ("slime_warrior", 1.4, 1.2, 1.1), "gear_knight": ("slime_mage", 1.2, 1.35, 1.0),
    "dragon_blue": ("slime_mage", 1.2, 1.35, 0.95), "dragon_red": ("slime_warrior", 1.45, 1.3, 1.0), "dragon_black": ("slime_warrior", 1.6, 1.4, 1.1),
    "shade": ("slime_warrior", 1.45, 1.4, 0.8), "tentacle": ("slime", 1.5, 1.4, 0.9), "eyeball": ("slime_mage", 1.3, 1.5, 0.9),
}
# room bosses: all use the slime_king numbers for now (docs/game/09: own moves come with the boss combat code)
for _b in ["skeleton_captain", "ant_queen", "wolf_alpha", "mushroom_lord", "orc_chief", "nol_captain", "clock_keeper", "dragon_king", "abyss_being", "dawn_guardian"]:
    FOES[_b] = ("slime_king", 1, 1, 1)
BOSS_OF = {"graveyard": "skeleton_captain", "antNest": "ant_queen", "wolfDen": "wolf_alpha", "mushroom": "mushroom_lord", "plains": "orc_chief",
           "dock": "nol_captain", "clocktower": "clock_keeper", "mountain": "dragon_king", "abyss": "abyss_being", "dawn": "dawn_guardian"}

# ---- ALLY guests: id -> (base, hp x, atk x, cd x)
ALLIES = {
    "innkeeper": ("innkeeper", 1, 1, 1), "hunter": ("hunter", 1, 1, 1), "tailor": ("tailor", 1, 1, 1), "witch": ("witch", 1, 1, 1),
    "hunter_b": ("hunter", 0.9, 0.8, 0.75), "tailor_b": ("tailor", 1.3, 1.25, 1.0), "witch_b": ("witch", 0.85, 1.3, 1.15),
    "clockmaker": ("witch", 0.9, 0.8, 1.0), "bard": ("hunter", 0.85, 0.8, 1.0), "cook": ("tailor", 1.2, 0.7, 1.2),
    "swordsman": ("tailor", 1.1, 1.2, 0.9), "librarian": ("witch", 0.8, 1.2, 1.2), "potter": ("tailor", 1.3, 0.7, 1.1),
    "courier": ("hunter", 0.8, 0.8, 0.7), "ferryman": ("hunter", 1.0, 0.9, 1.0), "giant": ("tailor", 1.8, 1.0, 1.5),
    "bathkeeper": ("tailor", 1.1, 0.6, 1.1), "guide": ("hunter", 0.9, 0.7, 1.0), "rabbit": ("hunter", 0.7, 0.9, 0.8),
    "dragon": ("witch", 0.8, 1.6, 1.3),
}
GUEST_POOL = ["witch", "hunter_b", "tailor_b", "witch_b", "clockmaker", "bard", "cook", "swordsman", "librarian", "potter",
              "courier", "ferryman", "giant", "bathkeeper", "guide", "rabbit", "dragon"]

# ---- area waves (JourneyState.encounter). hp/atk = door multipliers
AREAS = {
    "graveyard": ([["skeleton", "skeleton", "ghost"], ["skeleton", "zombie", "zombie", "ghost"]], 1, 1),
    "antNest": ([["ant", "ant", "ant", "ant_winged"], ["ant", "ant", "ant_soldier", "ant_winged"]], 0.9, 1),
    "wolfDen": ([["wolf", "wolf_pup", "bat"], ["wolf", "wolf", "wolf_pup", "bat"]], 1.0, 1.0),
    "mushroom": ([["mushroom", "mushroom_toxic", "mushroom_vine"], ["mushroom", "mushroom_toxic", "mushroom_vine", "mushroom_vine"]], 1, 1),
    "plains": ([["orc", "orc_warrior", "orc_shaman"], ["orc", "orc_warrior", "orc_warrior", "orc_shaman"]], 1, 1),
    "mountain": ([["dragon_red", "dragon_red", "dragon_blue"], ["dragon_red", "dragon_black", "dragon_blue", "dragon_blue"]], 1, 1),
    "dock": ([["nol", "nol_soldier", "nol_archer"], ["nol", "nol_soldier", "nol_soldier", "nol_archer"]], 1, 1),
    "clocktower": ([["gear", "gear_soldier", "gear_knight"], ["gear", "gear_soldier", "gear_soldier", "gear_knight"]], 1, 1),
    "abyss": ([["shade", "tentacle", "eyeball"], ["shade", "shade", "tentacle", "eyeball"]], 1, 1),
    "dawn": ([["gear_soldier", "shade", "nol_archer", "eyeball"], ["wolf", "skeleton", "mushroom_vine", "shade"]], 1, 1),
}
ZONE_DOORS = {1: ["graveyard", "antNest", "wolfDen", "mushroom"], 2: ["wolfDen", "plains", "dock", "clocktower"],
              3: ["mountain", "dock", "clocktower", "abyss"]}

# ---- night scaling (JourneyState.scale). Tuned values live here and are copied to Swift.
SCALE = {"hp_step": 0.11, "atk_step": 0.03, "boss_hp": 0.05}
BOSS_KING = {4: (1.0, 1.0), 8: (1.15, 1.05), 11: (1.4, 1.1), 12: (1.9, 1.2)}   # night -> (hp x, atk x) on the boss unit only (slime_king placeholder)
PICK = {"attack": 0.20, "hp": 0.20, "haste": 0.12}   # reward gains, ADDITIVE on the base (1 + sum), not compounding
HASTE_FLOOR = 0.5

def zone(n): return (n - 1) // 4 + 1
def boss_night(n): return n in (4, 8, 11, 12)   # room bosses 4/8/11 + final 12
def scale(n):
    return (1 + SCALE["hp_step"] * (n - 1) + (SCALE["boss_hp"] if boss_night(n) else 0), 1 + SCALE["atk_step"] * (n - 1))

def encounter(n, area):
    if n == 1:
        return [["slime_warrior", "slime", "slime"], ["slime", "slime_mage", "slime_mage"], ["slime_king"]], 1, 1
    waves, hm, am = AREAS[area]
    waves = [list(w) for w in waves]
    s = scale(n)
    if boss_night(n): waves.append([BOSS_OF[area]])
    return waves, hm * s[0], am * s[1]

# ---- fight
class U:
    __slots__ = "id side base hp maxhp atk cdb ranged cd busy pend row alive pos shield burn tick att marks grown nb hasteu".split()

def mk(uid, side, table, hpm, atkm, slot, row, boss=False, grown=False, hpfrac=1.0, ehaste=1.0):
    b, h, a, c = table[uid]
    hp, at, cd, ranged = CORE[b]
    u = U(); u.id = uid; u.side = side; u.base = b
    u.maxhp = hp * h * hpm * (1.1 if grown else 1); u.atk = at * a * atkm * (1.1 if grown else 1)
    u.hp = u.maxhp * hpfrac; u.cdb = cd * c; u.ranged = ranged
    u.cd = random.uniform(0.2, 0.8) * (ehaste if side == "ally" else 1)
    u.busy = 0 if side == "ally" else 1.0
    u.pend = None; u.row = row; u.alive = u.hp > 0
    u.pos = slot; u.shield = 0.0; u.burn = 0.0; u.tick = 0.0; u.att = 0; u.marks = 0.0; u.grown = grown; u.nb = 1.0; u.hasteu = 0.0
    return u

def fight(party, buffs, foe_hp, foe_atk, waves, syn_attack=1.0, dt=0.05, limit=240.0, night=0):
    """party: list of dict(id, frac, grown). Returns (won, {id: frac}, kills). Mirrors BattleScene.step."""
    A = []
    for i, m in enumerate(party):
        row = 0 if i < 2 else 1
        kh, ka = (KEEPER[row] if m["id"] == "innkeeper" else (1.0, 1.0))   # docs/game/19: front = key tank, back = lantern dealer
        A.append(mk(m["id"], "ally", ALLIES, buffs["hp"] * kh, ka, ALLY_SLOTS[i % 4], row, grown=m["grown"], hpfrac=m["frac"], ehaste=buffs["haste"]))
    ids = {a.id for a in A}
    F = []; wave = 0; gap = 0.0; clock = 0.0; song = []; kills_total = 0
    clockT, cookT, fallen = 6.0, 12.0, 0
    for a in A:
        if a.id == "bathkeeper" and a.alive:
            for o in A:
                if o.alive: o.hp = min(o.maxhp, o.hp + o.maxhp * 0.1)

    def spawn():
        nonlocal F
        ws = waves[wave]; boss = FOES.get(ws[0], ("",))[0] == "slime_king"
        F = []
        for i, fid in enumerate(ws):
            u = mk(fid, "foe", FOES, foe_hp, foe_atk, foe_slot(i, boss), 0 if (boss or i < 2) else 1)
            if boss:
                bh, ba = BOSS_KING.get(night, (1.0, 1.0)); u.maxhp *= bh; u.hp = u.maxhp; u.atk *= ba
            F.append(u)
        for a in A:
            if a.alive and a.id == "potter": a.shield = max(a.shield, 25)
    spawn()

    def alive(L): return [u for u in L if u.alive]
    def pick(u):
        L = alive(F if u.side == "ally" else A)
        if not L: return None
        fr = [x for x in L if x.row == 0] or L
        return min(fr, key=lambda x: dist(x.pos, u.pos))

    def hurt(t, amt, src=None):
        if not t.alive: return
        if t.side == "foe" and t.marks > clock: amt *= 1.25
        if t.side == "ally" and t.id == "giant": amt *= 0.85
        left = amt
        if t.shield > 0:
            s = min(t.shield, left); t.shield -= s; left -= s
        t.hp -= left
        if t.hp <= 0:
            t.alive = False; t.pend = None
            if t.side == "foe":
                nonlocal kills_total
                kills_total += 1
                if src is not None and src.side == "ally":
                    if src.id == "swordsman": src.nb = 1.3
                    if src.id == "courier": src.cd = max(0, src.cd - 0.4)
            else:
                nonlocal fallen
                fallen += 1

    def bonds(k):
        team = alive(A)
        def wall(a, p): a.shield += a.maxhp * p
        def heal(a, p): a.hp = min(a.maxhp, a.hp + a.maxhp * p)
        for g in [x for x in team if x.id != "innkeeper"]:
            i = g.id.replace("_b", "")
            if i in ("tailor", "giant", "potter", "swordsman", "bathkeeper"):
                wall(g, 0.08); wall(k, 0.08)
                if i == "giant":
                    for f in alive(F)[:1]: f.busy = max(f.busy, 0.5)
                if i == "potter" and g.shield > 0: wall(g, 0.04)
                if i == "swordsman": g.nb *= 1.2
                if i == "bathkeeper": heal(min(team, key=lambda x: x.hp / x.maxhp), 0.03)
            elif i in ("hunter", "witch", "librarian", "dragon", "ferryman"):
                if i != "librarian": g.nb *= 1.5     # hunter/librarian burn-only bonus ignored (sim has little burn)
                if i == "hunter": g.nb = g.nb / 1.5 * 1.2   # hunter: 1.5 only vs burn; approx 1.2 avg
            elif i in ("cook", "bard", "clockmaker", "guide"):
                for a in team: heal(a, 0.03)
                if i == "cook": g.cd = max(0, g.cd - 0.3)
                if i == "bard": song.append(clock + 8); del song[:-5]
                if i == "clockmaker":
                    for f in alive(F): f.busy = max(f.busy, 0.3)
            elif i == "courier": g.hasteu = clock + 4; k.cd = max(0, k.cd - 0.2)
            elif i == "rabbit": heal(g, 0.03)

    def songbonus():
        return 1 + 0.04 * len([s for s in song if s > clock])

    def strike(u, t):
        if not u.alive: return
        if not t.alive:
            L = alive(F if u.side == "ally" else A)
            if not L: return
            t = L[0]
        u.att += 1
        dmg = u.atk * (syn_attack * buffs["atk"] * songbonus() * u.nb if u.side == "ally" else 1)
        if u.side == "ally": u.nb = 1.0
        if u.side == "ally" and u.id == "bard": song.append(clock + 8); del song[:-5]
        if u.id == "librarian": t.marks = clock + 4
        if u.id == "dragon" and u.att % 3 == 0:
            for f in alive(F):
                if dist(f.pos, t.pos) <= 150: hurt(f, dmg * 1.2, u); f.burn = 3; f.tick = 1
            return
        b = u.base
        if u.side == "foe" and u.base == "slime_king":
            if u.att % 4 == 0:
                for a in alive(A):
                    if a.row == 0: hurt(a, dmg * 0.9, u)
            else: hurt(t, dmg, u)
            return
        if b == "witch" and u.side == "ally":
            for f in alive(F):
                if dist(f.pos, t.pos) <= 95: hurt(f, dmg, u)
            return
        hurt(t, dmg, u)
        if b == "innkeeper" and u.side == "ally" and u.att % 5 == 0:
            for a in alive(A): a.hp = min(a.maxhp, a.hp + 5)
        if b == "innkeeper" and u.side == "ally" and BONDS and u.att % 4 == 0: bonds(u)
        if b == "tailor" and u.side == "ally" and u.att % 3 == 0:
            L = alive(A)
            if L: min(L, key=lambda x: x.hp / x.maxhp).shield += 18

    t_end = 0.0
    while clock < limit:
        clock += dt
        for u in alive(A) + alive(F):
            if u.burn > 0:
                u.burn -= dt; u.tick -= dt
                if u.tick <= 0: u.tick = 1; hurt(u, 3)
            if u.busy > 0: u.busy -= dt
            if u.pend and clock >= u.pend[1]:
                p = u.pend; u.pend = None; strike(u, p[0])
            if not u.alive or u.busy > 0: continue
            u.cd -= dt
            t = pick(u)
            if t is None: continue
            if u.cd <= 0:
                cdm = buffs["haste"] if u.side == "ally" else 1
                if u.side == "ally" and clock < u.hasteu: cdm *= 0.8
                u.cd = u.cdb * cdm
                u.busy = 0.34 if u.ranged else 0.42
                u.pend = (t, clock + (0.17 if u.ranged else 0.2))
        # guest solo timers (clockmaker: 4 s of -20% interval on one ally every 8 s; cook: weakest eats 12%)
        for a in alive(A):
            if a.id == "clockmaker":
                clockT -= dt
                if clockT <= 0:
                    clockT = 8; o = [x for x in alive(A) if x is not a]
                    if o: max(o, key=lambda x: x.cd).hasteu = clock + 4
            if a.id == "cook":
                cookT -= dt
                if cookT <= 0:
                    cookT = 12; hurt_ = [x for x in alive(A) if x.hp < x.maxhp]
                    if hurt_:
                        w = min(hurt_, key=lambda x: x.hp / x.maxhp); w.hp = min(w.maxhp, w.hp + w.maxhp * 0.12)
                    else: cookT = 3
        if not alive(F):
            gap += dt
            if gap > 1.0:
                gap = 0
                wave += 1
                if wave >= len(waves): break
                spawn()
        if not alive(A): break
    won = bool(alive(A)) and wave >= len(waves)
    out = {a.id: (max(0.05, a.hp / a.maxhp) if a.alive else 0.0) for a in A}
    return won, out, fallen

# ---- the run
SEEN = {}   # guest id -> [(night, won)] per fight (per process)
def price(base, z, ledger): return round(base * (1 + 0.1 * (z - 1)) * (0.9 if ledger else 1))

CARDS = [  # id, rare, base, attack, hp, haste, heal, cursed  (mirrors ShopData.swift)
    ("c_blade",0,30,1.08,1,1,0,0),("c_coat",0,30,1,1.08,1,0,0),("c_gear",0,30,1,1,0.96,0,0),("c_soup",0,35,1,1,1,0.3,0),
    ("c_pair",0,35,1.05,1.05,1,0,0),("c_step",0,35,1,1.04,0.97,0,0),("c_tea",0,40,1,1.03,1,0.2,0),("c_edge",0,40,1.04,1,0.98,0,0),
    ("c_wick",0,35,1.06,1,1,0,0),("c_vest",0,35,1,1.06,1,0,0),("c_oil",0,40,1,1,0.95,0,0),("c_bread",0,40,1,1,1,0.4,0),
    ("c_scarf",0,40,1,1.10,1,0,0),("c_dagger",0,45,1.10,1,1,0,0),
    ("r_fang",1,80,1.18,1,1,0,0),("r_wall",1,80,1,1.18,1,0,0),("r_wind",1,80,1,1,0.90,0,0),("r_morn",1,90,1,1.05,1,1.0,0),
    ("r_twin",1,85,1.10,1.10,1,0,0),("r_clock",1,85,1,1.08,0.93,0,0),("r_feast",1,85,1.06,1,1,0.7,0),("r_lantern",1,85,1.08,1,0.94,0,0),
    ("x_greed",0,40,1.30,0.85,1,0,1),("x_glass",0,40,1,1.30,1.10,0,1),("x_chase",0,40,1,0.88,0.82,0,1),("x_toll",0,40,1.20,1,1,-0.25,1),
]
# relics: id, base price. Effects applied in apply_relic(). S = active synergies (sim assumes 2 with 3+ guests, 3 with 4).
RELICS = [("k_key",120),("k_cushion",110),("k_candle",120),("k_ledger",100),("k_bell",130),("k_herb",120),("k_coin",110),("k_dew",140),
          ("k_thread",110),("k_lamp",110),("k_chime",120),("k_guestbook",120),("k_pot",100),("k_pin",130),("k_quilt",110),("k_ticket",110),
          ("k_scale",120),("k_dice",100),("k_purse",90),("k_hourglass",130)]
REWARDS = ["attack", "hp", "haste", "heal"]

DOOR_EXTRA = ("plains",)   # doors that add a reward choice (rare in the real game)
def synergies(party):   # rough: 1 active synergy at 2 guests incl. innkeeper, 2 at 3, 3 at 4
    return {1: 0, 2: 1, 3: 2, 4: 3}.get(len(party), 3)

def gain(o, party, buffs, relics):
    k, x = o
    if k == "stat":
        if x == "attack": buffs["atk"] += PICK["attack"]
        elif x == "hp": buffs["hp"] += PICK["hp"]
        elif x == "haste": buffs["haste"] = max(HASTE_FLOOR, buffs["haste"] - PICK["haste"])
        else:
            for m in party:
                if m["frac"] > 0: m["frac"] = min(1, m["frac"] + 0.4)
    elif k == "card":
        buffs["atk"] = max(0.5, buffs["atk"] + x[3] - 1); buffs["hp"] = max(0.5, buffs["hp"] + x[4] - 1)
        buffs["haste"] = max(HASTE_FLOOR, buffs["haste"] + x[5] - 1)
        if x[6]:
            for m in party:
                if m["frac"] > 0: m["frac"] = max(0.05, min(1, m["frac"] + x[6]))
    else:
        relics.append(x[0]); S = synergies(party); Sg = len(party) - 1
        d = {"k_candle": ("atk", 0.05), "k_herb": ("hp", 0.06), "k_thread": ("atk", 0.04 * S), "k_lamp": ("hp", 0.04 * S),
             "k_guestbook": ("both", 0.08 if len(party) == 4 else 0), "k_pin": ("atk", 0.12 if S >= 3 else 0),
             "k_quilt": ("hp", 0.03 * min(Sg, 3)), "k_ticket": ("atk", 0.03 * 0.5 * Sg)}
        if x[0] == "k_bell": buffs["haste"] = max(HASTE_FLOOR, buffs["haste"] - 0.05)
        elif x[0] == "k_chime": buffs["haste"] = max(HASTE_FLOOR, buffs["haste"] - 0.02 * S)
        elif x[0] in d:
            t, v = d[x[0]]
            if t in ("atk", "both"): buffs["atk"] += v
            if t in ("hp", "both"): buffs["hp"] += v

def play(policy="smart", syn=1.06, trace=None):
    party = [dict(id="innkeeper", frac=1.0, grown=False), dict(id="tailor", frac=1.0, grown=False), dict(id="hunter", frac=1.0, grown=False)]
    if KEEPER_MODE == "back": party = [party[1], party[2], party[0]]
    buffs = dict(atk=1.0, hp=1.0, haste=1.0)
    relics = []; gold = 0; streak = 0; visited = []; refused = set()
    night = 1; door = None
    while night <= 12:
        if night == 1: area = "first"
        elif night == 12: area = "dawn"
        elif boss_night(night): area = visited[-1] if visited else "graveyard"
        else:
            area = door
        waves, hm, am = encounter(night, area)
        s = syn if len(party) >= 3 else 1.0
        won, left, fallen = fight(party, buffs, hm, am, waves, syn_attack=s, night=night)
        if trace is not None:
            trace.append((night, won, sum(left.values()) / len(left), fallen, dict(buffs)))
            for m in party: SEEN.setdefault(m["id"], []).append((night, won))
        for m in party: m["frac"] = left.get(m["id"], 0.0)
        if not won: return night - 1, False, trace
        if night == 12: return 12, True, trace
        # wishes: each guest not yet granted has ~10% per night
        wished = 0
        for m in party:
            if m["id"] not in ("innkeeper",) and not m["grown"] and random.random() < 0.10: m["grown"] = True; wished += 1
        g = 8 + night * 2 + wished * 10 + (40 if boss_night(night) else 0)
        if "k_key" in relics: g = round(g * 1.15)
        if "k_coin" in relics: g += 10 * wished
        gold += g
        # --- night-end reward: 3-pick (mirrors JourneyState.makeRewardOptions)
        count = min(5, 3 + wished + (1 if "k_hourglass" in relics else 0) + (1 if area in DOOR_EXTRA else 0))
        def card_val(c):
            return (c[3] - 1) * 3 + (c[4] - 1) * 2 + (1 - c[5]) * 3 + max(c[6], 0) * 0.2 + min(c[6], 0) * 1.5
        def make_opts():
            commons = [c for c in CARDS if not c[1] and not c[7]]
            if night == 1: return [("card", c) for c in random.sample(commons, count)]
            opts = [("stat", random.choice(["attack", "hp", "haste"]))]
            tries = 0
            while len(opts) < count and tries < 80:
                tries += 1; r = random.randrange(100)
                if r < 35: o = ("card", random.choice(commons))
                elif r < 50: o = ("card", random.choice([c for c in CARDS if c[1]])) if night >= 3 else None
                elif r < 60: o = ("card", random.choice([c for c in CARDS if c[7]])) if night >= 3 else None
                elif r < 85:
                    rl = [x for x in RELICS if x[0] not in relics]; o = ("relic", random.choice(rl)) if rl else None
                elif r < 93: o = ("stat", "heal")
                else: o = ("stat", random.choice(["attack", "hp", "haste"]))
                if o and o not in opts: opts.append(o)
            return opts
        def opt_val(o):
            k, x = o
            if k == "card": return card_val(x)
            if k == "relic": return 0.35 if x[0] in ("k_thread","k_lamp","k_chime","k_pin","k_candle","k_bell","k_herb","k_guestbook","k_quilt","k_ticket") else 0.1
            return {"attack": 0.6, "hp": 0.4, "haste": 0.36, "heal": 0.05}[x] + (0.5 if x == "heal" and avg < 0.45 else 0)
        avg = sum(m["frac"] for m in party) / len(party)
        opts = make_opts()
        if policy == "smart" and "k_dice" in relics and max(opt_val(o) for o in opts) < 0.4: opts = make_opts()
        safe = [o for o in opts if not (o[0] == "card" and o[1][7])] or opts   # a casual player reads the text and avoids cursed cards
        pick = max(opts, key=opt_val) if policy == "smart" else max(safe, key=lambda o: opt_val(o) * random.uniform(0.2, 1.8))   # casual: roughly sensible, noisy
        if policy == "casual" and random.random() < 0.05: gold += 15; pick = None   # rarely skips
        if pick: gain(pick, party, buffs, relics)
        # maintenance
        heal = 0.6 + (0.1 if "k_cushion" in relics else 0) + (0.15 if "k_dew" in relics else 0) + (0.1 if any(m["id"] == "bathkeeper" for m in party) else 0)
        for m in party: m["frac"] = min(1, m["frac"] + heal)
        shop = night > 1 and random.random() < (1 if (boss_night(night) or streak >= 2) else 0.3)   # night 1: always a guest (the witch)
        streak = 0 if shop else streak + 1
        if shop:
            z = zone(night)
            stock = random.sample([c for c in CARDS if not c[1] and not c[7]], 3 if "k_scale" in relics else 2) + [random.choice([c for c in CARDS if c[1]])]
            owned_ledger = "k_ledger" in relics
            items = [("card", c) for c in stock]
            rl = [r for r in RELICS if r[0] not in relics]
            if rl: items.append(("relic", random.choice(rl)))
            items.append(("heal", None))
            cand = [g_ for g_ in GUEST_POOL if g_ not in [m["id"] for m in party]]
            if cand and len(party) < 4: items.append(("guest", random.choice(cand)))
            def val(it):
                k, x = it
                if k == "card": return -card_val(x)
                if k == "relic": return -opt_val(it)
                if k == "guest": return -0.5
                return 0.5
            for k, x in sorted(items, key=val):
                if k == "heal": p = 25
                elif k == "guest": p = price(110 if x == "dragon" else 70, z, owned_ledger)
                else: p = price(x[2] if k == "card" else x[1], z, owned_ledger)
                if gold < p: continue
                if k == "heal" and avg > 0.7: continue
                if k == "guest" and len(party) >= 4: continue
                gold -= p
                if k == "heal":
                    for m in party:
                        if m["frac"] > 0: m["frac"] = min(1, m["frac"] + 0.4)
                elif k == "guest": party.append(dict(id=x, frac=1.0, grown=False))
                else: gain((k, x), party, buffs, relics); owned_ledger = owned_ledger or (k == "relic" and x[0] == "k_ledger")
        else:
            cand = [g_ for g_ in GUEST_POOL if g_ not in [m["id"] for m in party]]
            vis = random.sample(cand, min(3, len(cand)))
            sc = lambda g_: ALLIES[g_][1] * 0.5 + ALLIES[g_][2] * 1.2 / ALLIES[g_][3]
            if len(party) < 4:
                best = max(vis, key=sc) if policy == "smart" else random.choice(vis)
                party.append(dict(id=best, frac=1.0, grown=False))
            elif policy == "smart":
                best = max(vis, key=sc)
                worst = min([m for m in party if m["id"] != "innkeeper"], key=lambda m: sc(m["id"]))
                if sc(best) > sc(worst["id"]) * 1.15: party[party.index(worst)] = dict(id=best, frac=1.0, grown=False)
        # doors for next night (rest rooms are ignored: the sim is conservative)
        nxt = night + 1
        door = None
        if nxt != 12 and nxt not in (4, 8, 11):
            pool = [d for d in ZONE_DOORS[zone(nxt)] if d not in visited] or ZONE_DOORS[zone(nxt)]
            door = random.choice(pool)
            visited.append(door)
        night = nxt
    return 12, True, trace

def _chunk(args):
    seed, n, policy = args
    random.seed(seed)
    out = []; SEEN.clear()
    for _ in range(n):
        tr = []
        _, cleared, _ = play(policy, trace=tr)
        out.append((cleared, tr))
    return out, {k: list(v) for k, v in SEEN.items()}

def first_night(runs=100):
    """--first-night [runs]: night-1 win rate for every 2-guest pair (innkeeper + 2). Mirrors the 'exactly 2 guests' rule."""
    import itertools
    random.seed(11)
    rows = []
    for a, b in itertools.combinations(GUEST_POOL, 2):
        w = 0
        for _ in range(runs):
            party = [dict(id="innkeeper", frac=1.0, grown=False), dict(id=a, frac=1.0, grown=False), dict(id=b, frac=1.0, grown=False)]
            waves, hm, am = encounter(1, "first")
            won, _, _ = fight(party, dict(atk=1.0, hp=1.0, haste=1.0), hm, am, waves, syn_attack=1.0, night=1)
            w += won
        rows.append((w / runs, a, b))
    rows.sort()
    print(f"night 1, innkeeper + 2 guests, {runs} runs per pair, {len(rows)} pairs")
    for lo, hi, name in [(0, .5, "<50%"), (.5, .8, "50-79%"), (.8, .95, "80-94%"), (.95, 1.01, ">=95%")]:
        print(f"  {name}: {sum(1 for r in rows if lo <= r[0] < hi)}")
    print("worst 12:", ", ".join(f"{a}+{b} {r:.0%}" for r, a, b in rows[:12]))

def main():
    if "--first-night" in sys.argv:
        i = sys.argv.index("--first-night")
        return first_night(int(sys.argv[i + 1]) if len(sys.argv) > i + 1 and sys.argv[i + 1].isdigit() else 100)
    """usage: sim.py [runs=400] [--policy casual] [--jobs N]. Runs are split across CPU cores (fixed seeds -> reproducible for a given jobs count)."""
    import multiprocessing as mp, os
    runs = int(sys.argv[1]) if len(sys.argv) > 1 and sys.argv[1].isdigit() else 400
    policy = "casual" if "--policy" in sys.argv and sys.argv[sys.argv.index("--policy") + 1] == "casual" else "smart"
    jobs = int(sys.argv[sys.argv.index("--jobs") + 1]) if "--jobs" in sys.argv else min(8, os.cpu_count() or 1)
    jobs = max(1, min(jobs, runs))
    per = [runs // jobs + (1 if i < runs % jobs else 0) for i in range(jobs)]
    tasks = [(7 + i, per[i], policy) for i in range(jobs)]
    if jobs == 1: results = [_chunk(tasks[0])]
    else:
        with mp.Pool(jobs) as p: results = p.map(_chunk, tasks)
    reach = [0] * 13; clears = 0; hpavg = [[] for _ in range(13)]; bfs = [[] for _ in range(13)]; wins = [0] * 13; tries = [0] * 13
    gw = {}
    for chunk, seen in results:
        for k, v in seen.items():
            for night, won in v:
                if night >= 2: gw.setdefault(k, []).append(won)
        for cleared, tr in chunk:
            clears += cleared
            for night, won, avg, fallen, bf in tr:
                tries[night] += 1; wins[night] += won; hpavg[night].append(avg); bfs[night].append(bf)
    print(f"policy={policy} runs={runs} jobs={jobs} clear={clears / runs:.0%}")
    print("night  reached  win%  avgHPleft  player buffs (average, before the night)")
    for n in range(1, 13):
        if tries[n]:
            B = bfs[n]; m = lambda k: sum(b[k] for b in B) / len(B)
            print(f"{n:>5} {tries[n] / runs:>7.0%} {wins[n] / tries[n]:>5.0%}  {sum(hpavg[n]) / len(hpavg[n]):.2f}   atk x{m('atk'):.2f} hp x{m('hp'):.2f} haste x{m('haste'):.2f}{'  BOSS' if boss_night(n) else ''}")
    report_guests(gw)

def report_guests(gw):
    print("guest win% per fight (night>=2, while in party):")
    rows = sorted((sum(v) / len(v), k, len(v)) for k, v in gw.items() if k != "innkeeper" and len(v) >= 20)
    for r, k, n in rows: print(f"  {k:<11} {r:.0%}  (n={n})")
    if rows: print(f"  spread {(rows[-1][0] - rows[0][0]) * 100:.1f}%p")

if __name__ == "__main__":
    main()
