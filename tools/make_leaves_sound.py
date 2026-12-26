#!/usr/bin/env python3
"""Makes art/sound/ambience/leaves.ogg: Leaf Fall's rustle, a loop (data/sounds.json `leaves`; our own, made in code). Soft
wind (low filtered noise) that swells and falls, and in it hundreds of short dry rustles, more of them as it swells. Its
end runs into its beginning. Needs numpy, scipy and ffmpeg. Run: python3 tools/make_leaves_sound.py
"""
import subprocess
from pathlib import Path

import numpy as np
from scipy.signal import butter, sosfilt

RATE = 44100
SECONDS = 26
JOIN = 2.0          # its end is mixed into its beginning over this long
PEAK = 0.5
OUT = Path(__file__).resolve().parent.parent / "art" / "sound" / "ambience" / "leaves.ogg"


def band(x, low, high):
    return sosfilt(butter(2, [low, high], "band", fs=RATE, output="sos"), x)


def main():
    rng = np.random.default_rng(27)
    n = int(RATE * (SECONDS + JOIN))
    t = np.arange(n) / RATE
    swell = np.clip(0.45 + 0.3 * np.sin(t * 0.52) + 0.22 * np.sin(t * 0.31 + 1.3) + 0.12 * np.sin(t * 1.13 + 0.4), 0.08, 1)
    out = np.zeros((n, 2))
    for ch in range(2):
        out[:, ch] += band(rng.standard_normal(n), 140, 700) * swell * 0.35
        out[:, ch] += band(rng.standard_normal(n), 1800, 6500) * swell ** 2 * 0.10
    for _ in range(1500):
        at = rng.integers(0, n - RATE // 4)
        if rng.random() > swell[at] ** 1.5:
            continue
        length = int(RATE * rng.uniform(0.03, 0.16))
        low = rng.uniform(1500, 3800)
        grain = band(rng.standard_normal(length), low, low * 2.1)
        # (a leaf scrapes: a few quick catches inside one rustle)
        shape = np.hanning(length) * (0.55 + 0.45 * np.abs(np.sin(np.arange(length) / RATE * rng.uniform(60, 160))))
        side = rng.uniform(0.2, 0.8)
        grain *= shape * rng.uniform(0.15, 0.6)
        out[at:at + length, 0] += grain * (1 - side)
        out[at:at + length, 1] += grain * side
    join = int(RATE * JOIN)
    ramp = np.linspace(0, 1, join)[:, None]
    loop = out[: n - join].copy()
    loop[:join] = loop[:join] * np.sqrt(ramp) + out[n - join:] * np.sqrt(1 - ramp)
    loop *= PEAK / np.abs(loop).max()
    raw = (loop * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(RATE), "-ac", "2", "-i", "-", "-c:a", "libvorbis",
                    "-q:a", "4", str(OUT)], input=raw, check=True)


if __name__ == "__main__":
    main()
