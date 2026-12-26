"""카드와 소품 124개의 그림 프롬프트 21장. 이름과 등급은 docs/art/05_EFFECT_ICON_REQUESTS.md 표에서 읽고, 그릴 것(영어)은 여기에 적는다."""
import re
from prompt_ui import NO_TEXT, card, thumbs
EN = dict(l.split('|', 1) for l in '''
k_key|an old copper key with a round handle, its shaft visibly cracked in the middle
k_ledger|a thick closed ledger bound with two leather straps and buckles
k_scale|a small brass merchant's balance scale on a dark wooden stand, slightly tilted
k_dice|one worn ivory die with chipped, rounded corners and dark dots
k_purse|a brown cloth coin purse with a hole at the bottom, three gold coins falling out
k_hourglass|a wooden hourglass with golden sand, half run through
k_cushion|a worn red cushion with golden tassels and one patched corner
k_door|a slim silver secret key with a teal gem set in its handle
k_clean|an oval hand mirror with a wooden frame and one long crack across the glass
k_coin|one large lucky gold coin with a four-leaf clover pressed into it
k_cane|a dark wooden walking cane with a handle worn smooth and a red cord
k_flask|a copper travel flask with a cup lid beside it, a curl of steam rising
k_twokeys|two keys on one iron ring, one gold and one silver
k_window|a round wooden window with a cross frame, a deep blue night sky with stars behind it
k_stove|a small black cast-iron stove with a warm fire burning behind its open door
k_spring|an unwound brass clock spring, a loose spiral with its end sticking out
k_card|a cream business card with a dark red wax stamp in the shape of two rabbit ears, no writing
k_match|an open matchbox with a few matches, one lit match leaning on it
k_umbrella|an old folded-open umbrella with a patched dark canopy and a curved wooden handle
k_shard|a jagged broken piece of a steel shield with rivets along one edge
k_grandclock|a tall wooden grandfather clock, its pendulum stopped at one side, the clock face has only plain ticks
k_candle|an ornate silver candlestick with one tall lit candle
k_bell|a brass hand bell with a turned wooden handle
k_herb|a small cloth pouch tied with string, green herbs sticking out of the top
k_dew|a round glass bottle with a cork, holding clear pale blue dew
k_quilt|a folded patchwork quilt with squares in red, blue and cream
k_knob|a sturdy round brass doorknob on a thick iron plate
k_stopped|a round wall clock with cracked glass and bent hands, the clock face has only plain ticks
k_first|a small standing wooden reservation sign with an empty face and one tiny white flower lying in front of it
k_front|a wooden door plate with a carved shield in the middle and iron corners
cc_hush|a pair of soft fur slippers with two faint footprints behind them
k_thread|a tangled ball of pink thread with one loose end
k_lamp|two small clay oil lamps standing side by side, both lit
k_chime|two small golden bells hanging side by side from one wooden bar
k_pin|a golden star-shaped brooch pin with a sharp needle behind it
k_solo|a single purple wildflower with two green leaves
k_last|a silver goblet with a last sip of red wine
cc_aftercare|a rolled white bandage with a sprig of herbs tucked into it
k_ticket|a folded cream note closed with a round red wax seal
k_wish|a strip of cream paper folded into a chubby five-pointed star
k_guestbook|an open old guest book with blank yellowed pages and a green ribbon bookmark
k_firstlamp|an iron wall lantern hanging from a curved bracket, warm light inside
e_ember|EMBLEM with one bold orange flame
e_wall|EMBLEM with one bold teal shield
e_step|EMBLEM with one bold pale blue winged boot
e_warm|EMBLEM with one bold rose-brown steaming mug
e_keys|an old iron key and a small lit lantern hanging together from one iron ring
e_table|a long wooden dining table seen slightly from above, with a red runner, plates and candles
e_bell|two brass bells swinging together, tied with one cord
e_promise|a golden ring with a small star on top and a red thread tied around it
e_candle|a silver candlestick holding a candle that burns with a steady blue flame
e_gatekey|a heavy black iron key with a skull-shaped handle
e_thirteen|a huge bronze tower bell with one long crack
e_chair|an empty wooden chair with dark blue upholstery, seen from the front
cc_grit|a stone heart held together by riveted iron bands
cc_duel|two crossed dueling swords, one with a red tassel and one with a blue tassel
r_fang|one large curved red fang hanging from a leather cord
r_wall|a broken piece of an old castle wall with ivy growing over it
cr_coin|a short sword whose blade is a row of overlapping gold coins
r_lastlamp|a hanging lantern with broken glass, a weak flame still burning
r_steps|two overlapping pairs of golden footprints
gc_hunter|a large blue steel arrowhead with an orange glowing edge and two smaller notches
gc_witch|three purple spell scrolls stacked on each other, covered with plain star shapes
gc_innkeeper|a wooden ladle and a full jar of honey side by side
gc_tailor|a shield-shaped piece of double-layered red cloth with a needle and stitches along the edge
gc_bard|a small golden lute with a blue ribbon
gc_cook|a big round black cooking pot with steam and golden soup up to the rim
gc_potter|a finished terracotta vase with two handles and a green glazed band
gc_courier|a rolled map with one bold blue arrow taking a short way
gc_rabbit|one light cloth running shoe with a little white fluffy tail on the heel
gc_giant|one enormous heavy stone-soled boot
gc_dragon|a purple dragon scale with a curl of orange fire around it
gc_clockmaker|a golden pocket watch with stopped hands, the face has only plain ticks
gc_swordsman|two crossed short swords, one blade chipped
gc_librarian|a purple book locked with chains and a small padlock
gc_ferryman|a wooden rowing oar with a rope wound around its handle and a few water drops
gc_bathkeeper|a small copper bathtub full of boiling water and bubbles
gc_guide|a hand lantern with a clear blue light inside
sc_fire|two orange flames, the small one jumping off the big one
k_fire|a round clay jar with cracks, glowing embers inside
sc_needle|three silver needles spreading out from one point like a fan
sc_gate|a pair of closed wooden gates strengthened with thick iron plates
k_shield|one thick iron shield nail with a broad round head
sc_chorus|a rounded purple protective dome with golden music notes on it
sc_lunar|a thin crescent moon with two small footprints below it
sc_table|a small low table covered with bread, soup and fruit
sc_steam|a teal mug fogged with steam, water drops on its side
cc_opener|a sword drawn halfway out of its brown scabbard
cc_finisher|a sword stuck straight into cracked ground
cc_focus|a round target with one arrow in its exact center
cc_relay|two wooden relay batons tied together with a red ribbon
cc_crowd|four dark purple hooded figures standing close together, no faces, only shadow under the hoods
cc_revenge|an iron gauntlet closed into a fist, its knuckles glowing orange
c_dagger|a short wide dagger with a leather grip
r_wind|a pale curtain blown aside by curling blue wind
r_morn|a yellow-brown morning mug with steam rising from it
cu_tip|a glass jar half full of gold coins with a cloth tied over its neck
cu_lastcall|a brass counter bell tied with a red ribbon
cc_broom|a very wide straw broom
cc_peek|a wooden door open just a crack, two round shining eyes in the darkness behind it
cc_tea|a white teacup of green tea on a saucer, no steam
cc_firewood|a neat bundle of dry split logs tied with rope
cu_map|a folded parchment map with a dotted path and one red cross
cc_snack|a small plate with bread, cheese and grapes
cc_stance|a polished suit of chest armor on a wooden stand
cu_receipt|a long curling blank white receipt with one small red stamp
c_blade|one straight clean longsword
c_coat|a thick brown fur-lined coat
c_gear|one large oiled brass gear with a shining drop of oil
c_soup|a wooden bowl of orange soup with a spoon
c_scarf|a thick red knitted scarf, loosely looped
c_socks|a pair of thick cream wool socks with red stripes
c_whetstone|a small gray whetstone on a wooden block
c_candle|a short stubby candle on a small plate
x_greed|CURSED: a red sword with a jagged saw-toothed blade
x_glass|CURSED: a thick steel shield with a web of cracks
x_chase|CURSED: one running boot with torn strips of red cloth flying behind it
x_toll|CURSED: a lowered iron portcullis with a few coins in front of it
x_blood|CURSED: an old contract scroll with a large dripping red wax seal and no writing
x_hush|CURSED: a bell wrapped tightly in dark red cloth
x_gamble|CURSED: a dark leather account book closed with a padlock
x_lone|CURSED: a wooden chair seen from behind, turned toward a bare piece of wall
x_tight|CURSED: a narrow door squeezed between two leaning stone walls
x_curfew|CURSED: a closed door with a red paper seal across it, no writing
'''.strip().split('\n'))
EMBLEM = 'a round riveted iron medallion with a dark center and a thin gold rim,'
def flat(s): return s.replace('EMBLEM with', EMBLEM + ' showing').replace('CURSED: ', '')
def icons_prompt(descs, bg, attach='', extra=''):
    n = len(descs); W = ['top left', 'top center', 'top right', 'bottom left', 'bottom center', 'bottom right']
    return (attach + f'''A pixel art icon sheet for a cozy dark-fantasy inn game. EXACTLY {n} separate objects on one 16:9 canvas, in 2 rows x 3 columns. The three columns use only the left 88% of the canvas. The strip along the right edge stays empty background.
Style: crisp hand-placed 16-bit pixel art. Each object is drawn on a grid of 66 x 66 square pixels, and every pixel has the same size in all cells. Clean 1-pixel outline in a very dark shade of the object's own color. At most 16 solid colors per object, 3 or 4 shades per material. Cool dark shadows, warm lights. No smooth gradients, no glossy 3D look, no blur, no glow, no anti-aliasing, no transparency.
Light comes from the upper left. Every object is seen from slightly above at the same angle.
Each object fills about 80% of its cell, is centered, and is simple and bold enough to recognize at thumb size. Keep clear empty space around it.
Background: one flat solid {bg} everywhere. Never use {bg} inside an object. No frames, no tiles, no shadows on the ground.
{NO_TEXT}
''' + '\n'.join(f'{k+1}. {W[k]}: {flat(d)}.' for k, d in enumerate(descs)) + (
    '\nThe four medallions have the same size, the same metal and the same rim. Only the symbol and its color differ.' if sum('EMBLEM' in d for d in descs) > 1 else '') + (
    '\nThese are cursed items: worn, dark and a little unsettling, with muted colors and one strong dark red accent each.' if all('CURSED' in d for d in descs) else '') + extra)
KEEP = 'The attached picture shows the current icons of these objects in the same order. Keep WHAT each object is, but draw it fresh in the style described below, following the text wherever it differs from the picture. Do not copy the glossy shading.\n\n'
def bg_for(ids):
    green = {'k_door','k_coin','k_herb','k_guestbook','k_solo','r_wall','gc_potter','e_wall','cc_tea','sc_steam','k_dew'}; pink = {'k_thread','gc_witch','gc_dragon','gc_librarian','sc_chorus','cc_crowd','k_solo'}
    g, p = bool(green & set(ids)), bool(pink & set(ids))
    return '#0000FF' if g and p else '#FF00FF' if g else '#00FF00'
def rows(root):
    t = open(root + 'docs/art/05_EFFECT_ICON_REQUESTS.md').read()
    out = {}
    for s, c, i, n, g, _ in re.findall(r'^\| ([RC]\d+) \| (\d) \| `(\w+)` \| ([^|]+) \| ([^|]+) \| ([^|]+) \|', t, re.M): out.setdefault(s, []).append((i, n.strip(), g.strip()))
    assert sum(map(len, out.values())) == 124 and {i for v in out.values() for i, *_ in v} == set(EN), set(EN) ^ {i for v in out.values() for i, *_ in v}
    return out
def items(root):
    out = []
    for s, v in rows(root).items():
        ids = [i for i, *_ in v]; bg = bg_for(ids); relic = s[0] == 'R'
        att = thumbs(root, [f"assets/ui/skin/{'relic' if os_exists(root, 'relic_' + i) else 'card'}_{i}.png" for i in ids], bg)
        grade = sorted({g for *_, g in v}, key='에픽 희귀 고급 일반'.split().index)
        out.append(card(root, f=s, folder='relic-dot' if relic else 'card-dot', g='relic' if relic else 'curse' if all(i[0] == 'x' for i in ids) else 'card',
            ko=f"{'소품' if relic else '저주 카드' if ids[0][0] == 'x' else '카드'} {s} · " + ', '.join(n for _, n, _ in v), d='등급: ' + ', '.join(grade) + f' · {len(v)}개', r='16:9', bg=bg,
            attach='지금 그림 묶음 1장. 무엇을 그릴지 알려 주는 용도입니다.', save=(s + '_now.png', att), thumb=att, p=icons_prompt([EN[i] for i in ids], bg, KEEP, '' if len(v) == 6 else '\nLeave the last cells empty.')))
    return out
def os_exists(root, n):
    import os
    return os.path.exists(f'{root}assets/ui/skin/{n}.png')
