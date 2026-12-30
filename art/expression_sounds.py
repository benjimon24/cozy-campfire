"""Short voices and music for the forty expressions: python3 art/expression_sounds.py

Each sound is drawn from a few syllables, bells and puffs of noise, timed to the
poses in game/characters/expressions.gd. voice.gd shifts the pitch per species.
"""
import pathlib, wave
import numpy as np

RATE = 22050
OUT = pathlib.Path(__file__).resolve().parents[1] / 'game/sounds/expressions'
rng = np.random.default_rng(5)
# First two mouth resonances, in hertz.
VOWEL = {'a': (850, 1500), 'e': (560, 2050), 'i': (380, 2500), 'o': (520, 980), 'u': (380, 860), 'm': (260, 700)}

def fade(n, attack, release):
    t = np.arange(n) / RATE
    return np.clip(t / attack, 0, 1) * np.clip((n / RATE - t) / release, 0, 1)

def say(at, long, start, end, vowel='a', to=None, loud=1., breath=.05, shake=0., bow=1.):
    """One sung syllable that glides from one pitch to another."""
    n = int(long * RATE)
    k = np.linspace(0, 1, n)
    f = start * (end / start) ** (k ** bow) * (1 + shake * np.sin(2 * np.pi * 7. * k * long))
    phase = 2 * np.pi * np.cumsum(f) / RATE
    a, b = np.array(VOWEL[vowel]), np.array(VOWEL[to or vowel])
    voice = np.zeros(n)
    for h in range(1, 15):
        hz = f * h
        shape = .10
        for i, gain in ((0, 1.), (1, .5)):
            centre = a[i] + (b[i] - a[i]) * k
            shape = shape + gain * np.exp(-((hz - centre) / (170 + 90 * i)) ** 2)
        voice += np.sin(phase * h) * shape / h ** .75 * (hz < 7500)
    voice += breath * np.convolve(rng.normal(size=n), np.ones(5) / 5, 'same')
    return at, voice * fade(n, .018, min(.09, long * .5)) * loud * .5

def bell(at, hz, loud=1., long=.6):
    """Soft wooden chime, like the tunes already in the village."""
    t = np.arange(int(long * RATE)) / RATE
    return at, (np.sin(2*np.pi*hz*t) + .3*np.sin(2*np.pi*hz*2.01*t) + .12*np.sin(2*np.pi*hz*3*t)) * np.exp(-8*t) * np.clip(t*150, 0, 1) * np.clip((long-t)*20, 0, 1) * .34 * loud

def puff(at, long, low, high, loud=1., attack=.01):
    """Filtered noise: breath, pats and sneezes."""
    n = int(long * RATE)
    s = np.fft.rfft(rng.normal(size=n))
    f = np.fft.rfftfreq(n, 1 / RATE)
    s *= np.exp(-np.clip(low - f, 0, None) / (low * .3)) * np.exp(-np.clip(f - high, 0, None) / (high * .3))
    x = np.fft.irfft(s, n)
    return at, x / (np.abs(x).max() + 1e-9) * fade(n, attack, long * .8) ** 1.5 * .42 * loud

def pat(at, loud=1.):return puff(at, .06, 500, 2300, loud, .002)
def thud(at, loud=1.):
    t = np.arange(int(.12 * RATE)) / RATE
    return at, np.sin(2*np.pi*(95 - 220*t)*t) * np.exp(-32*t) * .55 * loud

C, D, E, F, G, A, B = 261.6, 293.7, 329.6, 349.2, 392., 440., 493.9
def ha(times, top=520, fall=.80, vowel='a', loud=1.):
    return [say(t, .10, top * (1 - .03*i), top * fall * (1 - .03*i), vowel, None, loud * (1 - .06*i), .12) for i, t in enumerate(times)]
def tune(notes, beat, loud=.8, start=0.):
    return [bell(start + i * beat, hz, loud) for i, hz in enumerate(notes) if hz]

SOUNDS = {
    # joy
    'Happy': [say(.05, .16, 430, 560, 'e'), say(.25, .30, 560, 660, 'e', 'i'), bell(.27, 2*C, .4), bell(.38, 2*E, .4)],
    'Cheer': [say(.08, .16, 400, 620, 'i', 'e'), say(.28, .62, 560, 800, 'e', 'i', 1.), *tune([2*C, 2*E, 2*G], .10, .45, .28)],
    'Giggle': ha([.12, .27, .41, .54, .72, .85, .98, 1.10], 640, .82, 'i', .8),
    'Love': [say(.15, .75, 420, 520, 'a', 'u', .8, .1), bell(.35, 2*E, .4), bell(.65, 2*G, .4), bell(.95, 2*B, .4), say(1.25, .50, 500, 410, 'm', None, .5)],
    'Proud': [say(.12, .20, 330, 360, 'm'), say(.40, .48, 350, 520, 'm', 'a', .9), *tune([C, E, 2*C], .11, .5, .45)],
    'Delight': [say(.06, .14, 560, 720, 'u'), say(.26, .14, 600, 760, 'u'), say(.46, .40, 640, 880, 'i', None, .9), *tune([2*G, 2*A, 2*B, 4*C], .08, .35, .5)],
    'Cozy': [say(.25, .85, 330, 290, 'm', None, .8, .04, .008), say(1.35, .70, 300, 260, 'm', None, .6, .04, .008)],
    'Sing': [say(.15 + i*.46, .42, hz, hz, v, None, .9, .03, .012) for i, (hz, v) in enumerate([(D*1.5, 'a'), (F*1.5, 'a'), (A*1.5, 'o'), (B*1.5, 'e'), (A*1.5, 'a'), (F*1.5, 'o'), (G*1.5, 'a'), (D*1.5, 'a')])],
    # friendly
    'Wave': [say(.12, .13, 470, 540, 'e'), say(.29, .32, 600, 470, 'o', 'u')],
    'Blush': [say(.20, .16, 480, 440, 'e'), say(.42, .22, 500, 420, 'e'), *ha([.95, 1.10, 1.25], 560, .85, 'i', .5)],
    'Bow': [say(.25, .30, 380, 330, 'm', 'a', .7), bell(.60, G, .45), bell(.75, 2*C, .45)],
    'Clap': [*[pat(t, 1.) for t in np.arange(1/3.2, 2.2, 1/3.2)], *[pat(t + .012, .5) for t in np.arange(1/3.2, 2.2, 1/3.2)], say(.50, .34, 480, 660, 'e', None, .55)],
    'Agree': [say(.22, .16, 400, 350, 'm'), say(.62, .26, 390, 470, 'm', 'e')],
    'Hug': [say(.15, .40, 430, 540, 'a', 'o', .8), say(.95, .75, 400, 320, 'm', None, .8, .05, .010), bell(1.0, 2*C, .35), bell(1.2, 2*E, .35)],
    # thinking
    'Gasp': [puff(.02, .20, 900, 4200, .7, .10), say(.16, .20, 520, 860, 'a', 'o', 1.)],
    'Wonder': [say(.30, .52, 360, 600, 'm', 'e', .9, .05, 0., 2.)],
    'Idea': [say(.10, .22, 350, 330, 'm', None, .6), bell(.50, 4*C, .7, .9), bell(.58, 4*E, .5, .9), say(.62, .32, 500, 720, 'a', None, .9)],
    'Think': [say(.25, .55, 340, 310, 'm', None, .8), say(1.35, .20, 330, 350, 'm', None, .6), say(1.75, .60, 370, 330, 'm', 'o', .7)],
    'Dizzy': [say(.10, 1.05, 420, 320, 'o', 'u', .8, .05, .10), say(1.30, 1.10, 370, 250, 'u', 'o', .7, .05, .13)],
    'Fluster': [say(.10 + i*.17, .12, 520 + 90*(i % 2), 560 - 60*(i % 2), 'a' if i % 2 else 'e', None, .75, .1) for i in range(9)],
    'Scared': [puff(.03, .14, 900, 3800, .5, .06), say(.22, 1.25, 560, 480, 'i', 'e', .7, .10, .06)],
    # blue
    'Sigh': [puff(.10, .45, 700, 2600, .30, .30), say(.62, .85, 400, 225, 'a', 'u', .75, .22), puff(.70, .90, 500, 1900, .28, .05)],
    'Cry': [say(.20, .42, 560, 430, 'a', None, .8, .10, .05), puff(.70, .12, 900, 3000, .3), say(.88, .52, 580, 400, 'a', 'u', .85, .10, .06), puff(1.48, .12, 900, 3000, .3), say(1.66, .28, 520, 430, 'u', None, .7, .1, .05), say(2.02, .70, 540, 330, 'a', 'u', .8, .12, .06)],
    'Gloom': [say(.40, .95, 290, 200, 'm', 'o', .8, .10), bell(1.55, D, .35), bell(1.85, C*.944, .35)],
    'Worry': [say(.20, .22, 430, 480, 'm'), say(.55, .22, 420, 470, 'm'), say(1.00, .50, 480, 390, 'o', 'u', .8, .08, .03)],
    'Sorry': [say(.30, .30, 400, 350, 'o', 'a', .7), say(.68, .60, 370, 270, 'e', 'i', .7, .1)],
    # bold
    'Pout': [say(.20, .22, 400, 330, 'm', None, 1.), puff(.50, .22, 700, 2600, .5), thud(.95, .6), thud(1.40, .6)],
    'Fume': [say(.12, .70, 270, 340, 'm', 'a', 1., .25, .05), *[thud(t, .9) for t in (.43, .71, 1.00, 1.28, 1.57)], puff(1.10, .50, 1200, 4500, .5, .03)],
    'Resolve': [say(.10, .14, 350, 350, 'o'), say(.30, .42, 470, 620, 'o', 'a', 1.), *tune([G, 2*C, 2*G], .09, .5, .32)],
    'Mischief': ha([.25, .45, .65, .92, 1.10, 1.28], 340, .86, 'e', .9),
    'Refuse': [say(.12, .18, 400, 340, 'm', None, 1.), say(.42, .18, 380, 320, 'm', None, 1.), say(.75, .36, 400, 290, 'u', None, .8)],
    # sleepy
    'Doze': [puff(.10, .95, 350, 1100, .45, .55), say(1.10, .50, 230, 205, 'u', None, .35, .15), puff(1.90, .95, 350, 1100, .45, .55), say(2.90, .50, 230, 205, 'u', None, .35, .15)],
    'Stretch': [say(.20, .95, 300, 560, 'm', 'a', .8, .08, .02, 1.6), say(1.30, .50, 500, 330, 'a', 'm', .6, .12)],
    'Yawn': [say(.30, 1.05, 340, 480, 'a', 'o', .75, .20, 0., .6), say(1.36, .75, 470, 240, 'o', 'm', .65, .15)],
    'Sneeze': [say(.20, .22, 430, 520, 'a'), say(.52, .34, 470, 640, 'a', None, .9), puff(.96, .26, 1300, 6000, 1.2, .004), say(.96, .20, 700, 420, 'u', None, .9)],
    # dances, on the beat of each step
    'Sway': tune([C, E, G, E, D, F, A, F, C, E, G, 2*C], .403, .85),
    'Bop': [*tune([2*C, 0, 2*E, 2*C, 0, 2*G, 2*E, 0, 2*D, 0, 2*F, 2*D, 0, 2*A, 2*G, 2*E, 2*C, 0, 2*E, 2*G, 2*C, 0], .2083, .7), *[pat(t, .45) for t in np.arange(.4167, 4.6, .8333)]],
    'Twirl': tune([G, B, 2*D, 2*G, 2*D, B, A, 2*C, 2*E, 2*A, 2*E, 2*C, G, B, 2*D, 2*G, 2*B, 2*G], .2333, .7),
    'Jig': [*tune([2*D, 2*F*1.059, 2*A, 2*F*1.059, 2*D, 0, 2*E, 2*G, 2*B, 2*A, 2*F*1.059, 0, 2*D, 2*F*1.059, 2*A, 4*D, 2*A, 0, 2*G, 2*E], .238, .7), *[thud(t, .5) for t in np.arange(0, 4.6, .476)]],
    'Wiggle': [*tune([2*C, 2*C, 2*E*.944, 2*F, 0, 2*G, 2*F, 2*E*.944, 2*C, 0, 2*C, 2*E*.944, 2*F, 2*G, 4*C, 0, 2*G, 2*C], .23, .7), *[pat(t, .4) for t in np.arange(.345, 4.0, .69)]],
}

def render(parts):
    n = int((max(at + len(x) / RATE for at, x in parts) + .03) * RATE)
    mix = np.zeros(n)
    for at, x in parts:
        i = int(at * RATE)
        mix[i:i + len(x)] += x
    # Even loudness across the set, with a soft ceiling instead of clipping.
    active = np.abs(mix) > .02 * np.abs(mix).max()
    mix *= .17 / np.sqrt(np.mean(mix[active] ** 2))
    return np.tanh(mix * 1.1) * .88

if __name__ == '__main__':
    OUT.mkdir(parents=True, exist_ok=True)
    for name, parts in SOUNDS.items():
        x = render(parts)
        with wave.open(str(OUT / (name.lower() + '.wav')), 'wb') as f:
            f.setnchannels(1);f.setsampwidth(2);f.setframerate(RATE)
            f.writeframes((x * 32767).astype('<i2').tobytes())
        print('%-9s %.2f s  peak %.2f  rms %.3f' % (name, len(x) / RATE, np.abs(x).max(), np.sqrt(np.mean(x ** 2))))
