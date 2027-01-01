"""Makes the sounds of two homes becoming one (the Poultry Farm's egg: HatchShow), from scratch (our own work, CC0):
the homes going into their lights, the lights' flight, the egg taking them in, its rocking, its crack, and the new home
in its light. All in G major, the key of the farm's own day music, on the same small instruments (its
ending is the owner's pick, 1 Jan 2027: flute and guitar).

python3 tools/sound_cuts/make_hatching.py [folder, else art/sound/moments]

Needs numpy, scipy and ffmpeg. Seeded: the same files every run.
"""
import pathlib
import sys

import numpy as np
from scipy import signal

import make_generated as kit
from make_sounds import OUT, SR, level, stamp, write

RNG = np.random.default_rng(11)
LOUD_DB = {"merge_gather": -27, "merge_fly": -28, "merge_in": -23, "egg_cracks": -27, "merge_reveal": -20}   # (on a phone)
KNOCK_DB = -24
QUALITY = 5


def bell(f, length, soft=0.004):
    """A small bell: a few partials, the high ones gone first."""
    t = np.arange(int(length * SR)) / SR
    x = sum(g * np.sin(2 * np.pi * f * k * t) * np.exp(-t * d / length)
            for k, g, d in ((1, 1.0, 5), (2.0, 0.45, 8), (3.01, 0.2, 13), (5.4, 0.1, 26)))
    return x * np.clip(t / soft, 0, 1)


def air(length, curve, width, shape):
    """Moving air: noise through a band whose middle follows `curve` (share, Hz), as loud as `shape` (share, gain)."""
    n = int(length * SR)
    x, mid, out = RNG.standard_normal(n), kit.curve(curve, n), np.zeros(n)
    low = band = 0.0
    for i in range(n):
        f = 2 * np.sin(np.pi * min(mid[i], SR / 6) / SR)
        low += f * band
        band += f * (x[i] - low - width * band)
        out[i] = band
    return out * kit.curve(shape, n)


def mixed(length, parts, wet=0.25, seconds=1.4):
    """`parts` ([when, how loud, where from -1 to 1, sound]) together in a little room, ending in silence."""
    n = int(length * SR)
    track = np.zeros((n, 2))
    for at, gain, pan, x in parts:
        a = int(at * SR)
        x = x[: max(n - a, 0)]
        track[a:a + len(x), 0] += x * gain * np.sqrt((1 - pan) / 2)
        track[a:a + len(x), 1] += x * gain * np.sqrt((1 + pan) / 2)
    out = kit.room(track, seconds, wet)
    fade = int(0.12 * SR)
    out[-fade:] *= np.linspace(1, 0, fade)[:, None]
    return out


def knock(f):
    t = np.arange(int(0.12 * SR)) / SR
    return (np.sin(2 * np.pi * f * t) * np.exp(-t * 60) + 0.5 * np.sin(2 * np.pi * f * 2.7 * t) * np.exp(-t * 110)
            + 0.25 * RNG.standard_normal(len(t)) * np.exp(-t * 500))


def crack():
    """A shell breaking: a dozen tiny snaps close together, and a soft thump under them."""
    t = np.arange(int(0.05 * SR)) / SR
    parts = [[0.0, 0.5, 0.0, np.sin(2 * np.pi * 130 * t) * np.exp(-t * 50)]]
    for k in range(13):
        b, a = signal.butter(2, [RNG.uniform(1500, 2600) / (SR / 2), RNG.uniform(5000, 8000) / (SR / 2)], "band")
        snap = signal.lfilter(b, a, RNG.standard_normal(len(t))) * np.exp(-t * RNG.uniform(120, 320))
        parts.append([0.17 * (k / 13) ** 1.5 + RNG.uniform(0, 0.012), RNG.uniform(0.5, 1.2), RNG.uniform(-0.3, 0.3), snap])
    return parts


def sounds():
    hz = kit.hz
    made = {}
    made["merge_gather"] = mixed(1.2, [[0.07 * k, 0.20 + 0.02 * k, -0.4 + 0.16 * k, bell(hz(m), 0.9, 0.02)]
                                       for k, m in enumerate((67, 71, 74, 79, 83, 86))]
                                 + [[0, 0.10, 0, air(0.8, [(0, 500), (1, 2600)], 0.5, [(0, 0), (0.7, 1), (1, 0)])]])
    made["merge_fly"] = mixed(1.5, [[0, 0.30, -0.5, air(1.05, [(0, 500), (0.6, 1900), (1, 900)], 0.4, [(0, 0), (0.6, 1), (1, 0)])],
                                    [0.06, 0.26, 0.5, air(1.0, [(0, 700), (0.6, 2400), (1, 1100)], 0.4, [(0, 0), (0.6, 1), (1, 0)])]]
                              + [[0.1 + 0.075 * k, 0.07, RNG.uniform(-0.8, 0.8), bell(hz(RNG.choice([91, 95, 98, 103])), 0.45)]
                                 for k in range(12)])
    t = np.arange(int(0.5 * SR)) / SR
    made["merge_in"] = mixed(1.1, [[0, 0.5, 0, np.sin(2 * np.pi * (98 + 60 * np.exp(-t * 18)) * t) * np.exp(-t * 9)],
                                   [0.01, 0.28, -0.2, bell(hz(79), 1.0)], [0.05, 0.24, 0.2, bell(hz(86), 1.0)]])
    for name, f in (("egg_rocks_1", 330), ("egg_rocks_2", 290), ("egg_rocks_3", 365)):
        made[name] = mixed(0.45, [[0, 0.9, -0.15, knock(f)], [0.13, 0.7, 0.15, knock(f * 1.12)], [0.25, 0.45, 0, knock(f * 0.94)]],
                           0.1, 0.4)
    made["egg_cracks"] = mixed(0.5, crack(), 0.12, 0.4)
    strum = [[0.02 * k, 0.34, -0.3 + 0.1 * k, kit.pluck(hz(m), 2.4, 0.5, 0.998)] for k, m in enumerate((43, 50, 55, 59, 62, 67))]
    tune = [[0.10, 0.20, 0.1, kit.flute(hz(74), 0.18)], [0.26, 0.20, 0.1, kit.flute(hz(79), 0.18)],
            [0.42, 0.20, 0.1, kit.flute(hz(83), 0.18)], [0.58, 0.24, 0.1, kit.flute(hz(86), 1.5)]]
    made["merge_reveal"] = mixed(3.2, strum + tune + [[0.58 + 0.02 * k, 0.3, 0.2 - 0.1 * k, kit.pluck(hz(m), 2.2, 0.5, 0.998)]
                                                        for k, m in enumerate((55, 62, 67, 71, 74))]
                                   + [[0.6, 0.12, 0, bell(hz(91), 1.8)]], 0.3, 1.8)
    return made


def main():
    out = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else OUT / "moments"
    for name, x in sounds().items():
        write(level(x, LOUD_DB.get(name, KNOCK_DB)), out / (name + ".ogg"), QUALITY)
        print(name, "%.1f s" % (len(x) / SR))
    if len(sys.argv) < 2:
        stamp()


if __name__ == "__main__":
    main()
