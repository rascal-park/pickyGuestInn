"""손님 그림(일러스트, 대기 4컷, 전투 18컷) 프롬프트의 공통 틀. 빙결 4인과 겨울 스킨이 함께 쓴다."""
ILL_STYLE = '''Style: polished 2D fantasy game illustration with crisp dark brown line art, rich fabric embroidery, leather stitching and metal detail, painterly but clean coloring, 7.5 to 8 heads tall. Not 3D, not a photo, not pixel art.
Tone: charming, elegant and full of life, suitable for a mobile game store page. The outfit is complete and stays properly in place.
Composition: 2:3 portrait, one person only, the whole body from head to feet visible, exactly two arms, two hands with five fingers, two legs and two shoes. Keep the bottom right corner a quiet, simple area. No text, no letters, no numbers, no logo, no watermark, no frame.'''
def px(bg): return f'''Style: crisp 16-bit pixel art with hand-placed square pixels, chibi proportions about 3 heads tall with a big head, short legs, large hands and a large weapon. Clean 1-pixel outline in a very dark shade of each part's own color. 4 to 6 shades per material, cool shadows and warm lights, 48 colors at most. No smooth gradients, no blur, no glow, no anti-aliasing, no transparency.
Direction: three-quarter side view facing RIGHT in every frame.
Background: one flat solid {bg} everywhere, no floor, no shadow. Never use {bg} on the character. No text, no numbers, no grid lines, no borders, no watermark.'''
def idle(look, hold, bg, head):
    return head + f'''A pixel art idle animation sheet of ONE character: 16:9 canvas, EXACTLY 4 frames in a single row, equal spacing.
{look}
{px(bg)}
Frames: 1 standing calmly with eyes open. 2 breathing in, chest and shoulders one or two pixels higher. 3 the same as frame 1 with eyes closed in a blink. 4 breathing out, hair and cloth settling by a pixel or two.
In all 4 frames the character has exactly the same size, the same outfit and the same foot line. The feet never move. {hold}
Each character stays inside its own quarter of the canvas with clear empty space on both sides.'''
def motion(hold, attack, bg):
    return f'''Use the attached 4-frame sheet as the ONLY reference for this character. Keep the face, hair, outfit, colors, outline thickness, pixel size and proportions exactly the same.

A pixel art battle animation sheet of this ONE character: 16:9 canvas, 18 frames in 4 rows of equal height. All rows share the same character scale, and every row has its own fixed foot line.
Row 1, 4 frames, idle: breathing gently, one blink in the third frame.
Row 2, 4 frames, walking to the right: contact, passing, contact with the other leg, passing. Eyes WIDE OPEN in all 4 frames.
Row 3, 4 frames, attack to the right: {attack}
Row 4, 6 frames: 2 frames of being hit, leaning back with a pained face, then 4 frames of falling: stumbling, down on one knee, sinking to the floor, lying asleep on the floor. No blood, no wounds.
{hold}
{px(bg)}
Draw no attack effects, no motion lines and no projectiles: only the character and what they hold. Rows 1 to 3 have 4 equal columns, row 4 has 6 equal columns. Nothing crosses into the next cell. Keep the bottom right corner of the canvas free of the character's outline if possible.'''
def hold(w): return f'In ALL frames {w}. It never floats, disappears or changes shape.'
