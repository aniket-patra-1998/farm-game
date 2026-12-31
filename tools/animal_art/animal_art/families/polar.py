"""The ice's animals (owner, 25 Dec: the polar home), each built to its own real proportions as the forest's are (wild.py),
heads a little bigger than life. Those that lie on their bellies (seals, the walrus) have flippers and no legs."""
import math
import numpy as np
from ..anatomy import fine
from ..geometry import cone, hx, sphere, tube
from ..shapes import C, E, both
from .wild import CANIDS, DEER, OWL_HEAD, OWLS, _by, _fore, _hind, _paws, _toes, canid, deer, owl

INK = (0.07, 0.06, 0.07)


def _soft(top, low, y0, y1):
    """A coat that deepens from its back (`top`, above y1) to its belly and legs (`low`, below y0): one flat pale colour
    reads as plastic (owner, 25 Dec)."""
    a, b = np.array(top, float)[None, :], np.array(low, float)[None, :]
    return lambda P: b + (a - b) * (lambda u: u * u * (3 - 2 * u))(np.clip((P[:, 1] - y0) / (y1 - y0), 0, 1))[:, None]


# ---------------------------------------------------------------- penguins
# One of the farm's own birds, stood upright (owner, 25 Dec, of a lifelike one with hunter's eyes: "horrible"): a duck's
# round head and short beak, a duck's webbed feet, and soft round dark eyes.
PENGUINS = {
    "penguin": dict(coat="20232d", pale="fdf8ea", beak="f08a2e", feet="ee8a30", tall=1.0, head=1.0, eye=1.0, rel=0.2),
    "penguin chick": dict(coat="8f98a6", pale="fbfaf4", beak="4a4a54", feet="6a6a74", cap="3a3f4c", tall=0.74, head=1.08, eye=1.06, rel=0.095),
}


def penguin(b):
    """Upright: a smooth pear of a body, white in front, small flippers at its sides."""
    coat, pale = (np.array(hx(b[k])) for k in ("coat", "pale")); t, h = b["tall"], b["head"]; chick = "cap" in b; cap = np.array(hx(b.get("cap", b["coat"])))
    yb = 0.98 * t + 0.08; hy, hz = 2.12 * t + (0.1 if chick else 0.04), 0.1; hw, hh, hl = 0.39 * h, 0.4 * h, 0.43 * h

    def bodyc(P):
        front = P[:, 2] > 0.08 + 0.55 * np.abs(P[:, 0])
        u = np.clip((P[:, 1] - 0.25) / (1.5 * t), 0, 1)[:, None]      # (its front creamier low down, its back near black)
        return np.where(front[:, None], pale * (0.84 + 0.16 * u) - np.array([0.0, 0.015, 0.05]) * (1 - u), coat * (0.8 + 0.3 * u))

    def headc(P):
        x, y, z = np.abs(P[:, 0]) / hw, (P[:, 1] - hy) / hh, (P[:, 2] - hz) / hl
        # a white face under a dark cap
        return np.where(((z > -0.02) & (y < 0.56 - 0.42 * np.exp(-(x / 0.3) ** 2) - 0.3 * np.maximum(x - 0.7, 0)))[:, None], pale, cap)
    s = [E((0, yb, 0), (0.5, 0.88 * t, 0.46), bodyc), E((0, yb - 0.32 * t, 0.04), (0.58, 0.56 * t, 0.53), bodyc),
         C((0, yb + 0.4 * t, 0.02), (0, hy - 0.16 * h, hz - 0.05), 0.42, 0.3 * h, bodyc, k=0.24)]
    s += [E((0, hy, hz), (hw, hh, hl), headc, head=True)]
    f = hh / 0.5
    s += [E((0, hy - 0.05 * f, hz + hl * 0.5), (hw * 0.58, hh * 0.54, hl * 0.6), headc, k=0.14, part="face"),
          E((0, hy - 0.1 * f, hz + hl * 0.86), (0.13 * f, 0.11 * f, 0.15 * f), hx(b["beak"]), k=0.07, part="face")]
    s += both(E, (0.65, yb + 0.04 * t, -0.04), (0.1, 0.52 * t, 0.21), tuple(coat * 0.92), rz=0.25, k=0.1, part="wing")
    s += [E((0, 0.46, -0.46), (0.16, 0.12, 0.2), tuple(coat), rx=0.35, k=0.1)] + both(E, (0.24, 0.24, 0.1), (0.2, 0.2, 0.25), bodyc, k=0.12)
    feet, beak = hx(b["feet"]), hx(b["beak"]); hard = []
    for sx in (-1, 1):
        hard.append((sphere((sx * 0.25, 0.055, 0.3), (0.2, 0.055, 0.29), None, 7), feet))
    by, bz, k = hy - 0.08 * f, hz + hl * 0.84, f * (0.84 if chick else 1.0)
    hard += [(cone((0, by, bz - 0.06), (0, by - 0.12 * k, bz + 0.44 * k), 0.17 * k, 8), beak),
             (cone((0, by - 0.09 * k, bz - 0.06), (0, by - 0.15 * k, bz + 0.29 * k), 0.12 * k, 8), tuple(np.array(beak) * 0.85))]
    eye = dict(kind="penguin", at=(0.24 * h, hy + 0.05 * h, hz + 0.26 * h), dir=(0.95, 0.12, 1.0), size=h * b["eye"] * 0.8, iris=hx("4a2f1e"), lid=tuple(pale * 0.9))
    return s, hard, fine(res=52, light=42, most=950, gaze=eye)


# ---------------------------------------------------------------- polar bears
# (measured on the owner's animal pack: a trunk 1.35 times as deep as wide, legs .42 of its height, feet hardly wider
# than the leg, a long neck and a small head)
BEARS = {
    "polar bear": dict(rx=0.6, ry=0.66, rz=1.52, legs=1.0, leg_r=0.2, head=1.12, up=0.5, out=0.66, short=1.0, coat="ecdcb6", pale="f6ead0", dark="9c8558", low="b9a071", rel=1.3),
    "polar cub": dict(rx=0.46, ry=0.47, rz=0.8, legs=0.68, leg_r=0.155, head=1.04, up=0.5, out=0.32, short=0.82, coat="f2e5c6", pale="f9f0dc", dark="ab9468", low="c7b184", rel=0.3),
}


def _feet(lx, zs, r, col, ink):
    """Feet hardly wider than the leg, all in the skin, two short dark lines between the toes."""
    s, hard = [], []
    for z in zs:
        s += both(E, (lx, r * 0.6, z + r * 0.42), (r * 1.1, r * 0.66, r * 1.42), col, k=0.06)
        for sx in (-1, 1):
            for x in (-0.36, 0.36):
                a = sx * lx + x * r; f = z + r * 1.72; hard.append((tube((a, r * 0.98, f - r * 0.3), (a, r * 0.46, f + r * 0.0), r * 0.05, r * 0.04, 4), ink))
    return s, hard


def bear(b):
    """Long and lean, highest at the hips, a long neck to a small wedge of a head, round ears, dark bright eyes."""
    coat, pale, dark = (np.array(hx(b[k])) for k in ("coat", "pale", "dark")); rx, ry, rz, ll, lr, h, sh = (b[k] for k in ("rx", "ry", "rz", "legs", "leg_r", "head", "short"))
    yb = ll + ry * 0.84; hy, hz = yb + ry * b["up"] + 0.1, rz + b["out"]; at = lambda x, y, z: (x * h, hy + y * h, hz + z * h * sh); body = _soft(coat, hx(b["low"]), ll * 0.2, yb + ry * 0.55); headc = _soft(coat, coat * 0.55 + np.array(hx(b["low"])) * 0.45, hy - 0.3 * h, hy + 0.15 * h)
    s = [E((0, yb, 0), (rx * 0.94, ry * 0.92, rz), body), E((0, yb - ry * 0.04, rz * 0.56), (rx * 0.96, ry * 1.04, rz * 0.44), body),
         E((0, yb + ry * 0.12, -rz * 0.56), (rx * 1.06, ry * 1.04, rz * 0.44), body), C((0, yb + ry * 0.14, rz * 0.74), at(0, -0.02, -0.24), ry * 0.84, 0.4 * h, body, k=0.22)]
    s += [E(at(0, 0, 0), (0.43 * h, 0.4 * h, 0.46 * h * sh), headc, head=True), C(at(0, 0.0, 0.26), at(0, -0.09, 0.62), 0.28 * h, 0.195 * h, headc, head=True, k=0.12),
          E(at(0, -0.22, 0.54), (0.13 * h, 0.08 * h, 0.2 * h * sh), tuple(pale), head=True, k=0.05)]
    s += both(E, at(0.24, -0.12, 0.0), (0.2 * h, 0.24 * h, 0.28 * h), headc, head=True, k=0.1)
    s += both(E, at(0.32, 0.35, -0.16), (0.13 * h, 0.135 * h, 0.075 * h), body, rz=-0.45, k=0.05, part="ear") + both(E, at(0.315, 0.34, -0.105), (0.072 * h, 0.076 * h, 0.05 * h), tuple(dark * 0.8), rz=-0.45, k=0.02, part="ear")
    lx, zf, zh = rx * 0.64, rz * 0.66, -rz * 0.7; back = zh - 0.06
    s += _fore(lx, yb - ry * 0.1, zf, lr, body, 0.2) + _hind(lx, yb, zh, lr, body, 0.2, back=0.1)
    paws, lines = _feet(lx, (zf, back), lr * 1.08, body, tuple(dark * 0.62)); s += paws
    s.append(E((0, yb + ry * 0.42, -rz * 1.0), (0.1, 0.13, 0.11), body, k=0.06))
    mouth = [([at(sx * x, y, z) for x, y, z in ((0.02, -0.21, 0.82), (0.09, -0.24, 0.7), (0.17, -0.2, 0.52))], (sx, -0.1, 0.6), 0.012 * h, (0.3, 0.25, 0.23)) for sx in (-1, 1)]
    eye = dict(kind="polar", at=at(0.21, 0.09, 0.32), dir=(0.62, 0.14, 1.0), size=h * (1.0 if sh == 1.0 else 1.18), iris=hx("4a2c16"), lid=tuple(coat * 0.9))
    return s, [(sphere(at(0, -0.03, 0.82), (0.105 * h, 0.075 * h, 0.07 * h), None, 6), INK)] + lines, fine(res=56, light=46, most=1300 if sh == 1.0 else 1000, gaze=eye, strokes=mouth)


# ---------------------------------------------------------------- seals and the walrus
SEALS = {
    "seal": dict(coat="66727d", pale="e2e5e2", dark="343c46", side="a3adb2", fat=1.0, long=1.0, head=1.0, spots=9, rel=0.36),
    "seal pup": dict(coat="f0ece2", pale="fdfcf8", dark="cfc8b8", side="d9cfba", fat=0.92, long=0.7, head=1.04, spots=0, rel=0.15),
}


def _whiskers(at, h, xs, ys, z, ink, wide=0.017):
    return [(at(sx * x, y, z), (sx * 0.7, 0.05, 1), (wide * h, wide * h), ink, 0) for sx in (-1, 1) for x in xs for y in ys]


def seal(b):
    """On its belly, chest and head lifted: a long slim spindle, flippers flat beside it, its tail flippers behind."""
    coat, pale, dark = (np.array(hx(b[k])) for k in ("coat", "pale", "dark")); f, l, h = b["fat"], b["long"], b["head"]
    hy, hz = 1.28, 1.3 * l; at = lambda x, y, z: (x * h, hy + y * h, hz + z * h)
    bodyc = _soft(coat, hx(b["side"]), 0.2 * f, 0.85 * f); headc = _soft(coat, pale, hy - 0.3 * h, hy + 0.2 * h)
    s = [E((0, 0.46 * f, -0.1 * l), (0.52 * f, 0.46 * f, 1.2 * l), bodyc), C((0, 0.46 * f, 0.5 * l), at(0, -0.2, -0.12), 0.46 * f, 0.36 * h, bodyc, k=0.24),
         C((0, 0.36 * f, -0.9 * l), (0, 0.17, -1.86 * l), 0.34 * f, 0.1, bodyc, k=0.2)]
    s += [E(at(0, 0, 0), (0.43 * h, 0.4 * h, 0.43 * h), headc, head=True)]
    s += both(E, at(0.1, -0.12, 0.36), (0.155 * h, 0.125 * h, 0.15 * h), tuple(pale), head=True, k=0.05) + [E(at(0, -0.24, 0.29), (0.14 * h, 0.08 * h, 0.14 * h), tuple(pale), head=True, k=0.05)]
    fl = tuple(coat * 0.75 + dark * 0.25)
    s += both(C, (0.4 * f, 0.34, 0.6 * l), (0.64 * f, 0.11, 0.6 * l), 0.16, 0.1, fl, k=0.1, part="wing") + both(E, (0.78 * f, 0.075, 0.46 * l), (0.24, 0.06, 0.16), fl, ry=0.8, k=0.08, part="wing")
    s += both(E, (0.17, 0.1, -2.04 * l), (0.14, 0.075, 0.34 * l), fl, ry=-0.36, k=0.06)
    marks = _whiskers(at, h, (0.09, 0.16), (-0.1, -0.16), 0.46, INK, 0.015)
    if b["spots"]:
        rs = np.random.RandomState(b["spots"])
        for z in np.linspace(-1.05 * l, 0.6 * l, 8):
            for a in (0.2, 0.8, 1.25):
                for sx in (-1, 1):
                    if rs.uniform() < 0.6:
                        k = rs.uniform(0.035, 0.07); q = a + rs.uniform(-0.15, 0.15); d = (sx * math.sin(q), math.cos(q), 0.0)
                        marks.append(((d[0] * 0.52 * f, 0.46 * f + d[1] * 0.46 * f, z + rs.uniform(-0.07, 0.07)), d, (k * 1.3, k), tuple(dark * 0.55 + coat * 0.45), 0))
    mouth = [([at(sx * x, y, 1) for x, y in ((0.0, -0.18), (0.07, -0.22), (0.15, -0.21))], (sx * 0.2, 0, 1), 0.012 * h, INK) for sx in (-1, 1)]
    eye = dict(kind="seal", at=at(0.23, 0.07, 0.28), dir=(0.7, 0.16, 1.0), size=h * (0.92 if b["spots"] else 1.0), iris=hx("33231c"), lid=tuple(coat * 0.92))
    return s, [(sphere(at(0, -0.03, 0.49), (0.078 * h, 0.052 * h, 0.05 * h), None, 6), INK)], fine(res=56, light=46, most=1100, spots=marks, gaze=eye, strokes=mouth)


WALRUSES = {"walrus": dict(coat="6d4130", pale="c99a78", dark="3a2018", rel=1.35)}


def walrus(b):
    """A heap of a thing, folds at its neck, a small head all moustache, two long tusks."""
    coat, pale, dark = (np.array(hx(b[k])) for k in ("coat", "pale", "dark")); h = 1.12; hy, hz = 1.86, 1.42; at = lambda x, y, z: (x * h, hy + y * h, hz + z * h)
    bodyc = _by(lambda P: P[:, 1] < 0.36, dark * 0.35 + coat * 0.65, coat)
    s = [E((0, 0.88, -0.1), (1.08, 0.88, 1.46), bodyc), E((0, 1.04, 0.62), (1.0, 0.98, 0.86), bodyc), C((0, 1.12, 0.74), at(0, -0.1, -0.2), 0.9, 0.56 * h, bodyc, k=0.26),
         C((0, 0.62, -1.0), (0, 0.24, -1.98), 0.62, 0.18, bodyc, k=0.22)]
    s += [E(at(0, 0, 0), (0.52 * h, 0.46 * h, 0.48 * h), tuple(coat), head=True)] + both(E, at(0.17, -0.2, 0.42), (0.27 * h, 0.23 * h, 0.23 * h), tuple(pale), head=True, k=0.06)
    s.append(E(at(0, -0.42, 0.3), (0.2 * h, 0.12 * h, 0.17 * h), tuple(coat), head=True, k=0.07))
    fl = tuple(coat * 0.55 + dark * 0.45)
    s += both(C, (0.74, 0.5, 0.86), (1.08, 0.2, 0.86), 0.34, 0.2, fl, k=0.16, part="wing") + both(E, (1.24, 0.12, 0.68), (0.36, 0.1, 0.27), fl, ry=0.75, k=0.12, part="wing") + both(E, (0.26, 0.15, -2.2), (0.2, 0.08, 0.46), fl, ry=-0.4, k=0.08)
    ivory = hx("f6ecd2"); hard = [(sphere(at(0, -0.06, 0.62), (0.13 * h, 0.07 * h, 0.06 * h), None, 6), tuple(dark * 0.6))]
    for sx in (-1, 1):
        a, m, e = (np.array(at(sx * x, y, z)) for x, y, z in ((0.17, -0.32, 0.5), (0.2, -0.68, 0.56), (0.19, -1.02, 0.5)))
        hard += [(tube(a, m, 0.075 * h, 0.062 * h, 8), ivory), (cone(m, e, 0.062 * h, 8), ivory)]
    marks = _whiskers(at, h, (0.1, 0.2, 0.3), (-0.12, -0.2, -0.28), 0.6, tuple(dark * 0.6), 0.02)
    folds = []
    for z, y in ((0.98, 1.72), (0.72, 1.86)):            # creases over the neck
        g = np.linspace(-1.2, 1.2, 9); folds.append(([(math.sin(t) * 0.92, y - 0.62 + math.cos(t) * 0.86, z) for t in g], [(math.sin(t), math.cos(t), 0.15) for t in g], 0.03, tuple(dark * 0.8 + coat * 0.2), True))
    eye = dict(kind="bear", at=at(0.27, 0.14, 0.3), dir=(0.75, 0.2, 1.0), size=h * 1.0, iris=hx("5a3418"), lid=tuple(coat * 0.8))
    return s, hard, fine(res=58, light=46, most=1300, spots=marks, gaze=eye, strokes=folds)


# the Zoo's own fox in its winter coat, with smaller ears
FOXES = {"arctic fox": dict(CANIDS["fox"], ear=0.4, muzzle=0.54, tail=(1.16, 0.33), coat="ece6da", pale="fbf8f0", dark="cfc5b4", tip="fbfbf8", iris="a8701c", rel=0.5)}


def snowy(b):
    """A snowy owl: the round white head without a heart, small golden eyes under a level lid, a dark beak sunk in its
    down, and rows of small grey bars over its crown and folded wings."""
    s, hard, opt = owl(b); dark = tuple(hx(b["dark"])); hy = OWL_HEAD
    opt["gaze"] = dict(kind="snowy", at=(0.25, hy + 0.08, 0.66), dir=(0.2, 0.0, 1.0), size=1.22, iris=hx("e0a01e"), lid=tuple(np.array(hx(b["coat"])) * 0.9))
    bars = [((sx * x, y, z), (sx * x * 1.4, y - hy + 0.35, z - 0.1), (0.07, 0.026), dark, 0) for sx in (-1, 1) for x, y, z in ((0.14, hy + 0.49, 0.16), (0.34, hy + 0.4, 0.1), (0.0, hy + 0.52, -0.04), (0.22, hy + 0.46, -0.14), (0.48, hy + 0.27, -0.04))]
    bars += [((sx * 0.74, y, z), (sx, 0.1, 0.1), (0.075, 0.028), dark, 0) for sx in (-1, 1) for y, z in ((1.86, 0.1), (1.8, -0.18), (1.62, 0.02), (1.56, -0.26), (1.38, -0.08), (1.3, -0.34), (1.12, -0.2))]
    opt["spots"] = bars
    return s, hard, opt


def snow_fox(b):
    """The fox, its toes no paler than its feet (on white paws they read as bare toenails)."""
    s, hard, opt = canid(b); paw = np.array(hx(b["dark"]))
    return s, hard[:1] + [(m, tuple(paw * 0.52) if max(c) > 0.5 else tuple(paw * 0.3)) for m, c in hard[1:]], opt


def reindeer(b):
    """A stag's build, lower and heavier, a thick pale mane down its throat and pale over the hooves."""
    s, hard, opt = deer(b); pale = tuple(hx(b["pale"])); rx, ry, rz = b["rx"], b["ry"], b["rz"]; yb = b["legs"] + ry * 0.86; hy, hz = yb + ry + b["up"], rz + b["out"]
    a, e = np.array([0, hy - 0.42, hz - 0.12]), np.array([0, yb - ry * 0.28, rz * 0.98])
    s += [C(a, e, 0.27, 0.36, pale, k=0.1), C(e, e + np.array([0, -0.3, 0.02]), 0.26, 0.09, pale, k=0.08)]
    return s, hard, opt


REINDEER = {"reindeer": dict(DEER["stag"], ear=0.28, antlers=1.1, coat="6b5140", pale="efe6d4", dark="3f2f25", rel=0.72)}
SNOWY = {"snowy owl": dict(OWLS["barn owl"], coat="eef0ee", pale="ffffff", dark="8b867f", beak="3a3632", round=True, rel=0.1)}

POLAR = {}
for _rows, _fn in ((PENGUINS, penguin), (BEARS, bear), (SEALS, seal), (WALRUSES, walrus), (FOXES, snow_fox), (REINDEER, reindeer), (SNOWY, snowy)):
    for _n, _b in _rows.items():
        POLAR[_n] = (_fn, _b)
