"""A wild animal's eyes (owner, 24 Dec: "carnivore eyes should be different. Why are all eyes round and big"): each kind's
own shape, colour and pupil, set where they sit on the real animal. A hunter's look ahead from beside the nose: almonds
with a dark rim, a coloured iris and a heavy upper lid; a grazer's sit on the sides of the head, large, soft and dark."""
import math
import numpy as np
from . import decal
from .decal import ell, fan
from .geometry import cast

INK = (0.07, 0.05, 0.05)
SIDES = 16

# wide, high: half sizes of the opening; tilt: how far the outer corner is lifted; upper: how round the upper lid is (1: as
# the lower); point: how pointed the corners are; pupil: its half sizes, of `high`; rim: the dark line round it; tear: how
# far the line runs down from the inner corner
KINDS = {
    "cat": dict(wide=0.165, high=0.15, tilt=0.07, upper=0.9, point=0.24, pupil=(0.6, 0.64), rim=0.021, tear=0.025),
    "fox": dict(wide=0.145, high=0.13, tilt=0.09, upper=0.9, point=0.26, pupil=(0.5, 0.72), rim=0.021, tear=0.025),
    "wolf": dict(wide=0.145, high=0.126, tilt=0.08, upper=0.86, point=0.26, pupil=(0.58, 0.62), rim=0.021, tear=0.025),
    "bear": dict(wide=0.104, high=0.1, tilt=0.06, upper=0.94, point=0.12, pupil=(0.7, 0.7), rim=0.021, tear=0.0),
    "bead": dict(wide=0.115, high=0.112, tilt=0.06, upper=0.95, point=0.1, pupil=(0.72, 0.72), rim=0.022, tear=0.0),
    "deer": dict(wide=0.155, high=0.135, tilt=0.05, upper=0.96, point=0.2, pupil=(0.84, 0.74), rim=0.021, tear=0.02),
    "owl": dict(wide=0.15, high=0.145, tilt=-0.12, upper=0.9, point=0.16, pupil=(0.8, 0.8), rim=0.02, tear=0.0),
}


def _lid(k, wide, high):
    """The opening's outline: a > 0 is its outer corner."""
    out = []
    for i in range(SIDES):
        t = 2 * math.pi * i / SIDES; x, y = math.cos(t), math.sin(t)
        y *= (1 - k["point"] * x * x) * (k["upper"] if y > 0 else 1.0)
        out.append((x * wide, y * high + k["tilt"] * x * wide))
    return out


def _round(m, p, u, up, out, pts, layer, col):
    """A fan with a ring half way in, so it follows the curve of the face (a plain one cuts through it, and what is drawn
    on it goes under)."""
    a, b = np.mean(pts, 0); k = len(pts); P = [decal.lay(p, u, up, out, a + (x - a) * f, b + (y - b) * f, layer) for f in (0.0, 0.5, 1.0) for x, y in (pts if f else pts[:1])]
    m.add(P, [t for i in range(k) for j in ((i + 1) % k,) for t in ([0, 1 + i, 1 + j], [1 + i, 1 + k + i, 1 + k + j], [1 + i, 1 + k + j, 1 + j])], col)


def look(m, V, T, spec):
    """Both eyes drawn on the skin (V, T): `spec` has the `kind`, where the right one sits (`at`), the way it faces (`dir`),
    its `size` and its `iris`, and maybe a pale `ring` round it. Gives back each eye's points, middle and up, for its blink."""
    k = KINDS[spec["kind"]]; size = spec.get("size", 1.0); made = []
    for sx in (-1, 1):
        flip = np.array([sx, 1.0, 1.0]); d = np.array(spec["dir"], float) * flip; d /= np.linalg.norm(d)
        p, n, _k = cast(V, T, np.array(spec["at"], float) * flip + d * 3.0, -d)
        if p is None:
            continue
        out = 0.55 * n + 0.45 * d; out /= np.linalg.norm(out)
        up = np.array([0.0, 1.0, 0.0]) - out * out[1]; up /= np.linalg.norm(up); u = np.cross(up, out)
        if u @ np.array([sx * 0.7, 0.0, -0.7]) < 0:
            u = -u

        def onto(P, _o, o=out):
            q, _n, _i = cast(V, T, P + o * 0.8, -o)
            return q if q is not None and np.linalg.norm(q - P) < 0.35 else None
        decal.PROJ = onto; e0 = m.n; w, h, r = k["wide"] * size, k["high"] * size, k["rim"] * size
        if spec.get("ring"):
            fan(m, p, u, up, out, _lid(k, w + r * 2.0, h + r * 2.0), 0, spec["ring"])
        rim = _lid(k, w + r, h + r)
        if k["tear"]:     # the dark line that runs on from the inner corner, down beside the nose
            i = SIDES // 2; a, b = rim[i]; rim[i] = (a - k["tear"] * size * 0.55, b - k["tear"] * size)
        _round(m, p, u, up, out, rim, 1, INK)
        _round(m, p, u, up, out, _lid(k, w, h), 2, spec["iris"])
        _round(m, p, u, up, out, [(a, min(b, h * k["upper"] * 0.86 + k["tilt"] * a)) for a, b in ell(h * k["pupil"][0], h * k["pupil"][1], -0.06 * w, -0.02 * h, 12)], 4, INK)
        g = 0.3 * h
        fan(m, p, u, up, out, ell(g, g, sx * 0.24 * h - 0.06 * w, 0.26 * h, 8), 6, (1, 1, 1))
        fan(m, p, u, up, out, ell(g * 0.5, g * 0.5, -sx * 0.3 * h, -0.36 * h, 7), 6, (1, 1, 1))
        # the upper lid: a thick dark line that shades the eye
        top = [(a, b) for a, b in _lid(k, w + r * 0.6, h + r * 0.4) if b >= k["tilt"] * a - 1e-6]
        top.sort(); decal.strip(m, p, u, up, out, [(a, b + r * 1.1) for a, b in top], [(a, b - h * 0.1) for a, b in top], 7, INK)
        decal.PROJ = None; made.append((e0, m.n, p.copy(), up.copy()))
    return made


def lines(m, V, T, strokes):
    """Dark strokes on the face (a cat's mouth, a stripe down a nose): (points to pass over, the way they are looked at from,
    half width, colour, and maybe True: thin at both ends) each, laid on the skin. The way may be one for each point."""
    for pts, look_from, wide, col, *both_ends in strokes:
        ways = np.array(look_from, float); ways = np.repeat(ways[None], len(pts), 0) if ways.ndim == 1 else ways
        ways = ways / np.linalg.norm(ways, axis=1, keepdims=True); on, d = [], []
        for q, w in zip(pts, ways):
            p, n, _k = cast(V, T, np.array(q, float) + w * 2.0, -w)
            if p is not None:
                on.append(p + n * 0.016); d.append(w)
        if len(on) < 2:
            continue
        on = np.array(on); way = np.gradient(on, axis=0); side = np.cross(way, np.array(d)); side /= np.maximum(np.linalg.norm(side, axis=1, keepdims=True), 1e-9)
        k = len(on); share = np.linspace(0, 1, k)
        w = wide * (np.sin(np.pi * np.clip(share * 0.9 + 0.05, 0, 1)) ** 0.7 if both_ends else 1.0 - 0.45 * share)[:, None]
        m.add(list(on + side * w) + list(on - side * w), [t for i in range(k - 1) for t in ([i, i + 1, k + i], [i + 1, k + i + 1, k + i])], col)
