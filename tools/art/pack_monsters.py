# 승인된 시안(art-src/monster-75/sprites)을 앱용 그림으로 옮긴다: python3 tools/art/pack_monsters.py  (PIL, numpy 필요. 저장소 루트에서)
# 만드는 것: assets/monsters/<id>/pixel/<동작>_<n>.png, ios/PickyGuestsInn/MonsterArt.swift, ios/native-assets.txt 의 몬스터 줄
# 그림은 자르기만 한다: 크기 바꾸기, 색 바꾸기, 다시 그리기 없음. 발 위치(foot)가 모든 컷에서 같은 점에 온다.
# 새벽 문 수호자는 이미 앱용으로 나온 그림(art-src/dawn-boss-trial/app 에서 뽑은 것)을 그대로 두고 표의 줄만 다시 쓴다.
# 이어서 swift tools/art/gen_body_width.swift 를 돌린다. 안드로이드 포팅 때도 같은 표를 쓴다.
import json, os, re, shutil
import numpy as np
from PIL import Image
SRC, DST, SWIFT, LIST = 'art-src/monster-75/sprites', 'assets/monsters', 'ios/PickyGuestsInn/MonsterArt.swift', 'ios/native-assets.txt'
IDS = dict(zip([p + '%02d' % (r + 5 * k) for k in range(4) for p in 'abc' for r in range(5)], '''
slime skeleton ant wolf orc nol gear snowball bookworm quilt_ghost mushroom dragon_red shade puppet key_soldier
slime_warrior zombie ant_soldier wolf_pup orc_warrior nol_soldier gear_soldier frost_fox biting_book walking_bag mushroom_toxic dragon_blue tentacle jack_box lock_guard
slime_mage ghost ant_winged bat orc_shaman nol_archer gear_knight icicle_hunter ink_ghost lamp_servant mushroom_vine dragon_black eyeball mask_dancer door_plate
slime_honey coffin_keeper ant_honey boar orc_drummer rope_crab cuckoo ice_porter paper_knight chair_guard mushroom_shaman egg_keeper name_eater candle_tech dead_lantern'''.split()))
# 보스: 스킬 1, 스킬 2, 변신을 앱에서 부르는 동작 이름 (BossMoves.swift 의 pose). 빈 이름 = 아직 쓰는 기술이 없어 넣지 않는다
BOSS = {'z00': ('slime_king', 'slam', 'leap', 'split'), 'z01': ('skeleton_captain', 'sweep', 'guard', 'phase2'), 'z02': ('ant_queen', 'summon', 'spit', 'phase2'),
        'z03': ('wolf_alpha', 'howl', 'bite', 'phase2'), 'z04': ('mushroom_lord', 'spore', '', 'phase2'), 'z05': ('orc_chief', 'charge', '', 'phase2'),
        'z06': ('dragon_king', 'breath', 'wing', 'phase2'), 'z07': ('nol_captain', 'call', 'throw', 'phase2'), 'z08': ('clock_keeper', 'seal', 'wind', 'phase2'),
        'z09': ('abyss_being', 'tentacle', 'darkness', 'phase2'), 'z10': ('frost_stag', 'charge', 'storm', 'phase2'), 'z11': ('puppet_master', 'bind', 'curtain', 'phase2'),
        'z12': ('blank_archivist', 'erase', 'turn', 'phase2'), 'z13': ('empty_butler', 'bell', 'sheet', 'phase2')}
ATTACK_HIT = 4                      # 공격 8컷 중 닿는 컷. 그 앞에서 가장 긴 컷이 힘을 모은 자세다
figs = json.load(open(SRC + '/all.json'))['figs']
assert set(figs) == set(IDS) | set(BOSS)

old = open(SWIFT).read()
dawn = [re.search(r'^ +"dawn_guardian": Entry.*$', old, re.M)[0], re.search(r'^ +"dawn_guardian": \[.*$', old, re.M)[0]]
table, clips, lines = {'dawn_guardian': dawn[0]}, {'dawn_guardian': dawn[1]}, []
for d in os.listdir(DST):
    if d != 'dawn_guardian': shutil.rmtree(f'{DST}/{d}')
for key, f in figs.items():
    boss = BOSS.get(key); id = boss[0] if boss else IDS[key]; poses = {}
    for k, c in f['clips'].items():
        if boss:
            ph, _, n = k.rpartition('_')
            if k == 'change': name = boss[3]
            elif n == 'down': name = n
            else:
                n = {'skill1': boss[1], 'skill2': boss[2]}.get(n, n)
                if not n: continue
                name = ('p2' if ph == 'p2' else '') + n
        else: name = k
        poses[name] = (c, ATTACK_HIT if name.endswith('attack') else c.get('hit'))
    im = np.array(Image.open(f'{SRC}/{key}.png').convert('RGBA')); w, h, ox, oy = f['w'], f['hh'], *f['foot']
    cut = lambda i: im[i // f['col'] * h:i // f['col'] * h + h, i % f['col'] * w:i % f['col'] * w + w]
    cuts = {n: [cut(c['at'] + i) for i in range(len(c['ms']))] for n, (c, _) in poses.items()}
    solid = np.any([c[..., 3] > 0 for l in cuts.values() for c in l], 0); ys, xs = np.where(solid)
    half, up, dn = max(ox - xs.min(), xs.max() + 1 - ox) + 1, oy - ys.min() + 1, max(0, ys.max() + 1 - oy) + 1
    W, H, out = int(half * 2), int(up + dn), f'{DST}/{id}/pixel'; os.makedirs(out)
    for n in sorted(cuts):
        for i, c in enumerate(cuts[n]):
            o = np.zeros((H, W, 4), np.uint8); a = c[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
            y, x = up - oy + ys.min(), half - ox + xs.min(); o[y:y + a.shape[0], x:x + a.shape[1]] = a; o[o[..., 3] == 0] = 0
            Image.fromarray(o).save(f'{out}/{n}_{i}.png', optimize=True)
            lines.append(f'b_{id}_{n}_{i}.png {out}/{n}_{i}.png')
    first = cuts['idle'][0][..., 3] > 0; top = oy - int(np.argmax(first.sum(1) >= 6))      # 보이는 키: 가로로 여섯 점 이상 찬 가장 높은 줄까지
    table[id] = f'        "{id}": Entry(size: CGSize(width: {W}, height: {H}), feet: {up / H:.4f}, dots: 1, body: {top}, counts: [' + ', '.join(f'"{n}": {len(cuts[n])}' for n in sorted(cuts)) + ']),'
    row = []
    for n in sorted(poses):
        c, hit = poses[n]; ms = c['ms']; ends = [round(sum(ms[:i + 1]) / 1000, 3) for i in range(len(ms))]; at = [0] + ends; wind = 0
        if hit: hold = max(range(hit), key=lambda i: ms[i]); wind = at[hold]
        row.append(f'"{n}": Clip(length: {ends[-1]:g}, wind: {wind:g}, hit: {at[hit or 0]:g}, ends: {ends})')
    clips[id] = f'        "{id}": [' + ', '.join(row) + '],'
for p in sorted(os.listdir(f'{DST}/dawn_guardian/pixel')): lines.append(f'b_dawn_guardian_{p} {DST}/dawn_guardian/pixel/{p}')
nl = '\n'
open(SWIFT, 'w').write(f'''// 자동 생성: python3 tools/art/pack_monsters.py (손으로 고치지 않는다)
import CoreGraphics

/// 몬스터·보스 그림 연결표. size = 컷 크기(점), feet = 발 위치(위에서 비율), dots = 1pt에 몇 점, body = 화면에서 보이는 키(pt), counts = 동작별 컷 수.
enum MonsterArt {{
    struct Entry {{ let size: CGSize, feet: CGFloat, dots: CGFloat, body: CGFloat, counts: [String: Int] }}
    /// 컷이 많은 동작의 시간(초): 전체 길이, 힘을 모은 때, 닿는 때, 컷마다 끝나는 때(비면 고르게 나눈다).
    struct Clip {{
        let length: Double, wind: Double, hit: Double
        var ends: [Double] = []
        func cut(at t: Double, of n: Int) -> Int {{ min(n - 1, ends.isEmpty ? Int(t / length * Double(n)) : ends.firstIndex {{ t < $0 }} ?? n - 1) }}
    }}
    static let table: [String: Entry] = [
{nl.join(table[k] for k in sorted(table))}
    ]
    static let clips: [String: [String: Clip]] = [
{nl.join(clips[k] for k in sorted(clips))}
    ]
}}
''')
keep = [l for l in open(LIST).read().split('\n') if l and ' assets/monsters/' not in l]
open(LIST, 'w').write('\n'.join(keep + lines) + '\n'); print('monsters', len(table), 'files', len(lines))
