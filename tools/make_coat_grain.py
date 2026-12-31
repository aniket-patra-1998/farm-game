"""The fine coats the animals wear (art/textures/coat_grain.png): one small tile, a coat to a channel, each a height
round the middle grey: red combed hair, green curly wool, blue feathers laid in rows. Down the tile is the way the
coat lies. Made here; run again to make it again: python3 tools/make_coat_grain.py"""
import math

import cv2
import numpy as np

SIZE = 256
UP = 3              # drawn this many times bigger, then brought down (soft edges)
N = SIZE * UP
OUT = "art/textures/coat_grain.png"
rng = np.random.RandomState(7)


def _soft(img, across, along):
    """`img` smoothed by so many points across and along the tile, round its edges too (so it still repeats)."""
    pad = int(3 * max(across, along)) + 1
    big = cv2.copyMakeBorder(img, pad, pad, pad, pad, cv2.BORDER_WRAP)
    return cv2.GaussianBlur(big, (0, 0), sigmaX=across, sigmaY=along)[pad:-pad, pad:-pad]


def _even(img):
    return (img - img.mean()) / img.std()


def hair():
    """Combed hair (owner, 31 Dec: the coat was "too haphazard and coarse"): long fine strands side by side that all
    flow one way in a slow wave, in soft locks a little lighter and darker; no strand has an end or an edge."""
    noise = lambda: rng.normal(0, 1, (N, N)).astype(np.float32)
    fine, lock = _even(_soft(noise(), 2.3, 42)), _even(_soft(noise(), 9, 60))
    y, x = np.mgrid[0:N, 0:N].astype(np.float32); turn = 2 * np.pi / N
    bend = 5 * np.sin(y * turn * 2) + 3 * np.sin(y * turn * 3 + x * turn)
    return cv2.remap(0.8 * fine + 0.25 * lock, (x + bend) % N, y, cv2.INTER_LINEAR, borderMode=cv2.BORDER_WRAP)


def _rounds(at, shape):
    """The highest of the soft rounds `at` ((x, y, how big)) at each point, by `shape` (of the way out from its middle)."""
    y, x = np.mgrid[0:N, 0:N].astype(np.float32); img = np.zeros((N, N), np.float32)
    for px, py, r in at:
        dx, dy = np.abs(x - px), np.abs(y - py); dx, dy = np.minimum(dx, N - dx), np.minimum(dy, N - dy)
        img = np.maximum(img, shape(np.sqrt(dx * dx + dy * dy) / r))
    return img


def wool():
    """Fleece: soft round puffs close together, each fading into the next."""
    at = []
    for _want in range(60000):
        r = rng.uniform(0.056, 0.064) * N; p = rng.uniform(0, N, 2)
        if all(math.hypot(*np.minimum(np.abs(p - q[:2]), N - np.abs(p - q[:2]))) > (r + q[2]) * 0.62 for q in at):
            at.append(np.array([p[0], p[1], r]))
    return _soft(_rounds(at, lambda d: np.sqrt(np.clip(1 - (d / 1.35) ** 2, 0, 1))), 5, 5)


def feathers():
    """Round-ended feathers in even rows, each paler to its tip, with the next row in its soft shade: no lines."""
    img = np.zeros((N, N), np.float32); cols, rows = 8, 10; w, h = N / cols, N / rows
    y, x = np.mgrid[0:N, 0:N].astype(np.float32)
    for r in range(rows * 2, -3, -1):                         # (from the far rows up, so each lies over the one behind)
        for c in range(-1, cols + 1):
            cx, top = (c + 0.5 * (r % 2) + 0.5) * w, (r - rows * 0.5) * h
            u, v = (x - cx) / (w * 0.56), (y - top) / (h * 1.7)
            inside = (np.abs(u) < 1) & (v > 0) & (v < 0.55 + 0.45 * np.sqrt(np.clip(1 - u * u, 0, 1)))
            shade = 0.25 + 0.75 * np.clip(v, 0, 1) ** 1.6 - 0.1 * np.abs(u)
            img = np.where(inside, shade, img)
    return _soft(img, 4.5, 4.5)


def levelled(img, reach):
    """Its middle at grey and its light and dark within `reach` of it, small once averaged: far off it is no coat at all."""
    img = cv2.resize(img, (SIZE, SIZE), interpolation=cv2.INTER_AREA)
    img = img - img.mean()
    return np.clip(0.5 + img / max(np.abs(np.percentile(img, [2, 98])).max(), 1e-6) * reach, 0, 1)


def main():
    out = np.stack([levelled(hair(), 0.42), levelled(wool(), 0.42), levelled(feathers(), 0.42)], -1)
    cv2.imwrite(OUT, np.round(out[:, :, ::-1] * 255).astype(np.uint8))   # (OpenCV writes blue first)


if __name__ == "__main__":
    main()
