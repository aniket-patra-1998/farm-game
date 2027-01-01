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

# Drawn as our farm animals' eyes are (decal.eye: a dark rim, a white, an iris, a big pupil, two glints, a lid in the
# coat's colour and a lash line: owner, 24 Dec, of plain coloured almonds, "the eyes are just bad"), in each kind's own shape.
# wide, high: half sizes of the opening; tilt: how far the outer corner is lifted; iris: its half size, of `high` (over 1:
# the lids cover its top and foot); pupil: of the iris; lid: how much of the opening the upper lid hides; inward: how far the
# iris sits towards the nose, of `wide`
KINDS = {
    "cat": dict(wide=0.17, high=0.158, tilt=0.07, iris=1.0, pupil=0.62, lid=0.08, inward=0.08),
    "lion": dict(wide=0.145, high=0.126, tilt=0.07, iris=1.04, pupil=0.56, lid=0.09, inward=0.1),   # small, deep under the brow
    "fox": dict(wide=0.15, high=0.132, tilt=0.12, iris=0.98, pupil=0.64, lid=0.13, inward=0.08),
    "wolf": dict(wide=0.145, high=0.122, tilt=0.14, iris=1.0, pupil=0.58, lid=0.18, inward=0.08),
    "bear": dict(wide=0.115, high=0.108, tilt=0.06, iris=0.98, pupil=0.7, lid=0.14, inward=0.06),
    "bead": dict(wide=0.125, high=0.124, tilt=0.04, iris=1.0, pupil=0.74, lid=0.1, inward=0.04),
    "polar": dict(wide=0.112, high=0.118, tilt=0.0, iris=1.0, pupil=0.72, lid=0.08, inward=0.02),
    "seal": dict(wide=0.15, high=0.155, tilt=0.0, iris=1.02, pupil=0.8, lid=0.07, inward=0.0),
    "penguin": dict(wide=0.115, high=0.135, tilt=0.0, iris=1.0, pupil=0.74, lid=0.03, inward=0.02),
    "elephant": dict(wide=0.128, high=0.132, tilt=0.0, iris=1.0, pupil=0.7, lid=0.07, inward=0.02),
    "deer": dict(wide=0.17, high=0.15, tilt=0.05, iris=1.04, pupil=0.74, lid=0.16, inward=0.0),
    "owl": dict(wide=0.115, high=0.13, tilt=0.1, iris=1.04, pupil=0.84, lid=0.03, inward=0.02),
    "snowy": dict(wide=0.125, high=0.12, tilt=0.04, iris=1.0, pupil=0.55, lid=0.12, inward=0.02),
}


def _lid(k, wide, high):
    """The opening's outline, a leaf with rounded corners: a > 0 is its outer corner."""
    out = []
    for i in range(SIDES):
        t = 2 * math.pi * i / SIDES; x, y = math.cos(t), math.sin(t)
        out.append((x * wide, y * high * (1 - 0.16 * x * x) + k["tilt"] * x * wide))
    return out


def _round(m, p, u, up, out, pts, layer, col):
    """A fan with a ring half way in, so it follows the curve of the face (a plain one cuts through it, and what is drawn
    on it goes under)."""
    a, b = np.mean(pts, 0); k = len(pts); P = [decal.lay(p, u, up, out, a + (x - a) * f, b + (y - b) * f, layer) for f in (0.0, 0.5, 1.0) for x, y in (pts if f else pts[:1])]
    m.add(P, [t for i in range(k) for j in ((i + 1) % k,) for t in ([0, 1 + i, 1 + j], [1 + i, 1 + k + i, 1 + k + j], [1 + i, 1 + k + j, 1 + j])], col)


def look(m, V, T, spec):
    """Both eyes drawn on the skin (V, T): `spec` has the `kind`, where the right one sits (`at`), the way it faces (`dir`),
    its `size`, its `iris`, its `lid` (the coat round it) and maybe a pale `ring` round it. Gives back each eye's points,
    middle and up, for its blink."""
    k = KINDS[spec["kind"]]; size = spec.get("size", 1.0); made = []; iris = np.array(spec["iris"], float)
    for sx in (-1, 1):
        flip = np.array([sx, 1.0, 1.0]); d = np.array(spec["dir"], float) * flip; d /= np.linalg.norm(d)
        p, n, _k = cast(V, T, np.array(spec["at"], float) * flip + d * 3.0, -d)
        if p is None:
            continue
        out = 0.85 * n + 0.15 * d; out /= np.linalg.norm(out)
        up = np.array([0.0, 1.0, 0.0]) - out * out[1]; up /= np.linalg.norm(up); u = np.cross(up, out)
        if u @ np.array([sx * 0.7, 0.0, -0.7]) < 0:
            u = -u

        def onto(P, _o, o=out):
            q, _n, _i = cast(V, T, P + o * 0.8, -o)
            return q if q is not None and np.linalg.norm(q - P) < 0.35 else None
        decal.PROJ = onto; decal.LIFT = spec.get("lift", 1.0); e0 = m.n; w, h, r = k["wide"] * size, k["high"] * size, 0.02 * size
        edge = lambda x, f=1.0: h * f * math.sqrt(max(0.0, 1 - (x / w) ** 2)) * (1 - 0.16 * (x / w) ** 2)
        mid = -k["inward"] * w; inside = lambda pts: [(max(-w * 0.97, min(w * 0.97, a)), max(k["tilt"] * a - edge(a), min(k["tilt"] * a + edge(a), b))) for a, b in pts]
        if spec.get("ring"):
            _round(m, p, u, up, out, _lid(k, w + r * 2.4, h + r * 2.4), 0, spec["ring"])
        _round(m, p, u, up, out, _lid(k, w + r, h + r), 1, INK)
        _round(m, p, u, up, out, _lid(k, w, h), 2, (1.0, 0.985, 0.95))
        ir = h * k["iris"]; cy = -0.06 * h
        _round(m, p, u, up, out, inside(ell(ir, ir, mid, cy, 16)), 3, tuple(iris * 0.62))                 # its dark edge
        _round(m, p, u, up, out, inside(ell(ir * 0.88, ir * 0.88, mid, cy, 16)), 4, tuple(iris))
        _round(m, p, u, up, out, inside(ell(ir * k["pupil"], ir * k["pupil"], mid, cy + 0.03 * h, 14)), 5, INK)
        fan(m, p, u, up, out, ell(ir * 0.27, ir * 0.27, mid + 0.26 * ir, cy + 0.34 * ir, 10), 6, (1, 1, 1))
        fan(m, p, u, up, out, ell(ir * 0.13, ir * 0.13, mid - 0.3 * ir, cy - 0.36 * ir, 8), 6, (1, 1, 1))
        # the upper lid in the coat's colour, its lash line under it, thicker to the outer corner
        A = w + r * 1.6; xs = [A * math.cos(math.pi * i / 12) for i in range(13)]; hang = 1 - 2 * k["lid"]
        fold = lambda x: k["tilt"] * x + h * (hang - (hang + 0.1) * (x / A) ** 2 * 0.62)
        top = [(x, max(k["tilt"] * x + (h + r * 1.6) * math.sqrt(max(0.0, 1 - (x / A) ** 2)), fold(x))) for x in xs]
        decal.strip(m, p, u, up, out, top, [(x, fold(x)) for x in xs], 7, spec.get("lid", INK))
        thick = lambda x: r * (0.75 + 0.55 * max(0.0, x / A))
        decal.strip(m, p, u, up, out, [(x, fold(x) + thick(x)) for x in xs], [(x, fold(x) - thick(x)) for x in xs], 8, INK)
        decal.PROJ = None; decal.LIFT = 1.0; made.append((e0, m.n, p.copy(), up.copy()))
    return made


def lines(m, V, T, strokes):
    """Dark strokes on the face (a cat's mouth, a stripe down a nose): (points to pass over, the way they are looked at from,
    half width, colour, and maybe True: thin at both ends, and how near to look from: a ring round one leg of two) each, laid on the skin. The way may be one for each point."""
    for pts, look_from, wide, col, *both_ends in strokes:
        ways = np.array(look_from, float); ways = np.repeat(ways[None], len(pts), 0) if ways.ndim == 1 else ways
        ways = ways / np.linalg.norm(ways, axis=1, keepdims=True); on, d = [], []
        for q, w in zip(pts, ways):
            p, n, _k = cast(V, T, np.array(q, float) + w * (both_ends[1] if len(both_ends) > 1 else 2.0), -w)
            if p is not None:
                on.append(p + n * 0.016); d.append(w)
        if len(on) < 2:
            continue
        on = np.array(on); way = np.gradient(on, axis=0); side = np.cross(way, np.array(d)); side /= np.maximum(np.linalg.norm(side, axis=1, keepdims=True), 1e-9)
        k = len(on); share = np.linspace(0, 1, k)
        w = wide * (np.sin(np.pi * np.clip(share * 0.9 + 0.05, 0, 1)) ** 0.7 if both_ends else 1.0 - 0.45 * share)[:, None]
        m.add(list(on + side * w) + list(on - side * w), [t for i in range(k - 1) for t in ([i, i + 1, k + i], [i + 1, k + i + 1, k + i])], col)
