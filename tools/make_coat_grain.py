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


def lines(img, pts, col, wide):
    """A line through `pts`, drawn wherever the tile's repeats of it fall."""
    p = np.array(pts, float)
    for dx in (-N, 0, N):
        for dy in (-N, 0, N):
            q = p + (dx, dy)
            if q[:, 0].max() < -40 or q[:, 0].min() > N + 40 or q[:, 1].max() < -40 or q[:, 1].min() > N + 40:
                continue
            cv2.polylines(img, [np.round(q * 8).astype(np.int32)], False, float(col), max(1, int(round(wide))), cv2.LINE_AA, 3)


def hair():
    """Hairs in small locks: every lock one tone and one lean, its hairs a little apart, dark where one lies on the next."""
    img = np.full((N, N), 0.42, np.float32).copy()
    spots = [(x + 0.5 * (r % 2), r) for r in range(22) for x in range(16)]
    for sx, r in spots:                                      # (from the root rows down, so tips lie over roots)
        x0, y0 = (sx + rng.uniform(-0.3, 0.3)) * N / 16, (r + rng.uniform(-0.4, 0.4)) * N / 22
        lean, tone = rng.uniform(-0.2, 0.2), rng.uniform(0.51, 0.56)
        long = N * rng.uniform(0.11, 0.17)
        for h in range(13):
            off = (h - 6) * 3.9 + rng.uniform(-1.5, 1.5); L = long * (1 - 0.035 * abs(h - 6)) * rng.uniform(0.85, 1.05)
            pts = [(x0 + off * (1 - 0.55 * t) + lean * L * t * t, y0 + L * t) for t in np.linspace(0, 1, 7)]
            shade = tone + rng.uniform(-0.17, 0.17) - (0.12 if h in (0, 12) else 0.0)
            lines(img, pts, shade, 2.6)
    return img


def wool():
    """Small round curls of different sizes, each a ring turning in on itself, dark between them."""
    img = np.full((N, N), 0.38, np.float32).copy(); at = []
    for want in range(5000):
        r = rng.uniform(0.036, 0.062) * N; p = rng.uniform(0, N, 2)
        if all(math.hypot(*(np.abs(np.abs(p - q) - N * (np.abs(p - q) > N / 2)))) > (r + s) * 0.6 for q, s in at):
            at.append((p, r))
    for p, r in at:
        turn, way, tone = rng.uniform(0, 6.28), rng.choice((-1, 1)), rng.uniform(0.56, 0.7)
        for wide, dark in ((r * 0.62, -0.16), (r * 0.34, 0.06)):
            pts = [(p[0] + r * (1 - 0.74 * t) * 0.86 * math.cos(turn + way * 8.2 * t), p[1] + r * (1 - 0.74 * t) * 0.86 * math.sin(turn + way * 8.2 * t))
                   for t in np.linspace(0, 1, 26)]
            lines(img, pts, tone + dark, wide)
    return img


def feathers():
    """Round-ended feathers in rows, each over the root of the next row's: a dark edge, a pale shaft, fine barbs."""
    img = np.full((N, N), 0.4, np.float32).copy(); cols, rows = 8, 10; w, h = N / cols, N / rows
    for r in range(rows * 2, -2, -1):                         # (from the far rows up, so each lies over the one behind)
        for c in range(-1, cols + 1):
            cx, top = (c + 0.5 * (r % 2) + 0.5) * w, (r - rows * 0.5) * h
            tone = 0.56 + 0.05 * math.sin((c % cols) * 2.4 + (r % rows) * 1.7)
            t = np.linspace(0, math.pi, 24); rx, ry = w * 0.56, h * 0.95
            shape = np.vstack([[(cx - rx, top)], np.stack([cx - rx * np.cos(t), top + h * 0.75 + ry * np.sin(t)], 1), [(cx + rx, top)]])
            cv2.fillPoly(img, [np.round(shape * 8).astype(np.int32)], tone, cv2.LINE_AA, 3)
            for k in range(-4, 5):                           # (barbs, out from the shaft towards the tip)
                x = cx + rx * k / 5.0
                cv2.line(img, (int(cx + (x - cx) * 0.3), int(top + h * 0.5)), (int(x), int(top + h * 1.62 - abs(k) * h * 0.08)), tone + (0.05 if k % 2 else -0.05), 3, cv2.LINE_AA)
            cv2.line(img, (int(cx), int(top)), (int(cx), int(top + h * 1.6)), tone + 0.12, 4, cv2.LINE_AA)
            cv2.polylines(img, [np.round(shape[1:-1] * 8).astype(np.int32)], False, 0.26, 7, cv2.LINE_AA, 3)
    return img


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
