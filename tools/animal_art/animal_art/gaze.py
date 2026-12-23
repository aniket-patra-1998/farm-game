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
    "cat": dict(wide=0.15, high=0.132, tilt=0.07, upper=0.84, point=0.3, pupil=(0.56, 0.6), rim=0.026, tear=0.05),
    "fox": dict(wide=0.135, high=0.118, tilt=0.1, upper=0.84, point=0.32, pupil=(0.44, 0.74), rim=0.026, tear=0.06),
    "wolf": dict(wide=0.135, high=0.114, tilt=0.08, upper=0.8, point=0.32, pupil=(0.54, 0.58), rim=0.026, tear=0.04),
    "bear": dict(wide=0.088, high=0.082, tilt=0.1, upper=0.86, point=0.2, pupil=(0.66, 0.66), rim=0.026, tear=0.03),
    "bead": dict(wide=0.115, high=0.112, tilt=0.06, upper=0.95, point=0.1, pupil=(0.72, 0.72), rim=0.022, tear=0.0),
    "deer": dict(wide=0.155, high=0.118, tilt=0.06, upper=0.92, point=0.28, pupil=(0.95, 0.62), rim=0.03, tear=0.06),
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
            fan(m, p, u, up, out, _lid(k, w + r * 2.6, h + r * 2.8), 0, spec["ring"])
        rim = _lid(k, w + r, h + r)
        if k["tear"]:     # the dark line that runs on from the inner corner, down beside the nose
            i = SIDES // 2; a, b = rim[i]; rim[i] = (a - k["tear"] * size * 0.55, b - k["tear"] * size)
        fan(m, p, u, up, out, rim, 1, INK)
        fan(m, p, u, up, out, _lid(k, w, h), 2, spec["iris"])
        fan(m, p, u, up, out, [(a, min(b, h * k["upper"] * 0.86 + k["tilt"] * a)) for a, b in ell(h * k["pupil"][0], h * k["pupil"][1], -0.06 * w, -0.02 * h, 12)], 3, INK)
        g = 0.24 * h
        fan(m, p, u, up, out, ell(g, g, sx * 0.24 * h - 0.06 * w, 0.26 * h, 8), 4, (1, 1, 1))
        fan(m, p, u, up, out, ell(g * 0.5, g * 0.5, -sx * 0.3 * h, -0.36 * h, 7), 4, (1, 1, 1))
        # the upper lid: a thick dark line that shades the eye
        top = [(a, b) for a, b in _lid(k, w + r * 0.6, h + r * 0.4) if b >= k["tilt"] * a - 1e-6]
        top.sort(); decal.strip(m, p, u, up, out, [(a, b + r * 1.1) for a, b in top], [(a, b - h * 0.2) for a, b in top], 5, INK)
        decal.PROJ = None; made.append((e0, m.n, p.copy(), up.copy()))
    return made


def lines(m, V, T, strokes):
    """Dark strokes on the face (a cat's mouth, a stripe down a nose): (points to pass over, the way they are looked at from,
    half width, colour) each, laid on the skin."""
    for pts, d, wide, col in strokes:
        d = np.array(d, float); d /= np.linalg.norm(d); on = []
        for q in pts:
            p, n, _k = cast(V, T, np.array(q, float) + d * 2.0, -d)
            if p is not None:
                on.append(p + n * 0.016)
        if len(on) < 2:
            continue
        on = np.array(on); way = np.gradient(on, axis=0); side = np.cross(way, d); side /= np.maximum(np.linalg.norm(side, axis=1, keepdims=True), 1e-9)
        w = wide * np.linspace(1.0, 0.55, len(on))[:, None]; k = len(on)
        m.add(list(on + side * w) + list(on - side * w), [t for i in range(k - 1) for t in ([i, i + 1, k + i], [i + 1, k + i + 1, k + i])], col)
