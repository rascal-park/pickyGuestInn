"""The four synergies of five, cut and layered from CC0 recordings (assets/incoming/sfx-five/NOTE.md). Same layers as the hub's 스킬 이펙트 tab.
Writes sfx_cast_five_* (up to the blow, which falls at 88% of the file) and sfx_burst_five_* (from the blow on). Needs numpy and macOS afconvert.
Usage: python3 -I tools/audio/mix_five.py [outDir]"""
import os, subprocess, sys, tempfile, wave
import numpy as np
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); SRC = ROOT + '/assets/incoming/sfx-five/'; OUT = sys.argv[1] if len(sys.argv) > 1 else ROOT + '/assets/audio'
R = 44100; SM, GS, GF, TT, IA, AH, CF, FC, WE, GY, BW, FE = 570853, 244238, 336425, 264065, 709888, 321129, 350757, 370938, 519008, 222641, 442773, 186932
# (sound, start in seconds from the blow, from where in the file, how long, volume, fade out)
LAYERS = {
 'ember': (.62, 2.3, [(FE, -.45, 1.05, 2.4, 1, .12)]),
 'wall': (.62, 2.3, [(SM, -.5, 0, .6, 1.7, .12), (GS, 0, .3, 1.2, 1.5, .12), (GF, .35, .75, 1.9, 2.5, .12)]),
 'step': (1.2, 2.0, [(TT, -1.12, 0, .72, .9, .12), (IA, -.38, .17, 1.9, 1.6, .12)] + [(AH, d - .05, .2, .9, .8, .12) for d in (0, .04, .09, .14)]),
 'warm': (.62, 3.5, [(FC, -.58, .55, 4.2, 11, 1.3), (FC, -.3, 9, 3.9, 9, 1.4), (CF, -.5, 2.3, 4.1, 5, 1.4), (GY, -.12, .3, 1.5, 1.4, .9), (BW, 0, 0, 1.3, 1.5, .8), (WE, 0, 0, .35, 1.5, .12)])}
CAST, BURST = .6, .95      # FightSound.Kind.gain: the two halves must join at the same loudness

def read(n, tmp, memo={}):
    if n not in memo:
        p = f'{tmp}/{n}.wav'; subprocess.run(['afconvert', '-f', 'WAVE', '-d', f'LEI16@{R}', '-c', '1', f'{SRC}{n}.mp3', p], check=True)
        with wave.open(p) as w: memo[n] = np.frombuffer(w.readframes(w.getnframes()), '<i2') / 32768
    return memo[n]
def write(name, x):
    with wave.open(f'{OUT}/{name}.wav', 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((np.clip(x, -1, 1) * 32767).astype('<i2').tobytes())
def ramp(x, a, b):
    x = x.copy(); a, b = int(a * R), int(b * R)
    if a: x[:a] *= np.linspace(0, 1, a)
    if b: x[-b:] *= np.linspace(1, 0, b)
    return x
with tempfile.TemporaryDirectory() as tmp:
    for name, (pre, post, layers) in LAYERS.items():
        mix = np.zeros(int((pre + post) * R) + R)
        for n, at, start, dur, vol, fade in layers:
            x = ramp(read(n, tmp)[int(start * R):int((start + dur) * R)], .003, fade) * vol; i = int((pre + at) * R); x = x[:len(mix) - i]; mix[i:i + len(x)] += x
        mix = mix[:int((pre + post) * R)]; loud = np.sqrt(np.convolve(mix ** 2, np.ones(4410) / 4410, 'same')).max(); mix = np.tanh(mix * .32 / loud * 1.1) * .97
        cut = int(pre * R); cast = np.zeros(int(pre / .88 * R)); cast[:cut] = np.tanh(ramp(mix[:cut], .003, .012) * BURST / CAST)      # quiet halves only grow, a loud one is rounded
        write('sfx_cast_five_' + name, cast); write('sfx_burst_five_' + name, ramp(mix[cut:], .002, .15))
