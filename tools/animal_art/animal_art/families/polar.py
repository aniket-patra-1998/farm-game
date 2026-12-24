"""The ice's animals (owner, 25 Dec: the polar home), each built to its own real proportions as the forest's are (wild.py),
heads a little bigger than life. Those that lie on their bellies (seals, the walrus) have flippers and no legs."""
import math
import numpy as np
from ..anatomy import fine
from ..geometry import cone, hx, sphere, tube
from ..shapes import C, E, both
from .wild import CANIDS, DEER, OWLS, _by, _fore, _hind, _paws, _toes, canid, deer, owl

INK = (0.07, 0.06, 0.07)


# ---------------------------------------------------------------- penguins
PENGUINS = {
    "penguin": dict(coat="121722", pale="fbf8ee", gold="ee8e0c", beak="e05c14", feet="2c2730", head=1.0, tall=1.0, rel=0.17),
    "penguin chick": dict(coat="77828f", pale="e9ebea", gold=None, beak="26262c", feet="2c2730", head=1.22, tall=0.72, cap="171b25", rel=0.075),
}


def penguin(b):
    """Upright: a long egg of a body, white in front, flippers held a little out, gold behind the cheeks and on the throat."""
    coat, pale = (np.array(hx(b[k])) for k in ("coat", "pale")); t, h = b["tall"], b["head"]; chick = b["gold"] is None
    yb = 1.22 * t + 0.1; hy, hz = 2.26 * t + 0.12, 0.1; at = lambda x, y, z: (x * h, hy + y * h, hz + z * h)
    gold = np.array(hx(b["gold"])) if not chick else pale; cap = np.array(hx(b.get("cap", b["coat"])))

    def bodyc(P):
        front = P[:, 2] > 0.06 + 0.62 * np.abs(P[:, 0])
        out = np.where(front[:, None], pale, coat)
        if not chick:
            glow = np.clip((P[:, 1] - (hy - 0.72)) / 0.4, 0, 1)[:, None] * 0.75
            out = np.where(front[:, None], pale * (1 - glow) + gold * glow, out)
        return out

    def headc(P):
        x, y, z = np.abs(P[:, 0]) / h, (P[:, 1] - hy) / h, (P[:, 2] - hz) / h
        if chick:            # a white face under a black cap
            return np.where(((z > -0.02) & (y < 0.2 - 0.1 * x))[:, None], pale, cap)
        patch = np.hypot((z + 0.02) / 0.17, (y + 0.1 + 0.5 * z) / 0.24) < 1
        return np.where((patch & (x > 0.2))[:, None], gold, cap)
    s = [E((0, yb, 0), (0.6, 0.98 * t, 0.55), bodyc), E((0, yb - 0.42 * t, 0.05), (0.66, 0.7 * t + 0.02, 0.61), bodyc),
         C((0, yb + 0.55 * t, 0.02), at(0, -0.12, -0.04), 0.46, 0.36 * h, bodyc, k=0.2)]
    s += [E(at(0, 0, 0), (0.42 * h, 0.4 * h, 0.43 * h), headc, head=True)]
    s += both(E, (0.29, 0.22, 0.12), (0.2, 0.17, 0.24), bodyc, k=0.12)      # (its thighs, down to its feet)
    f0 = np.array([0.55, yb + 0.5 * t, -0.02]); f1 = np.array([0.93, yb - 0.42 * t, -0.1])
    s += both(E, (f0 + f1) / 2, (0.085, 0.56 * t, 0.2), tuple(coat * 0.92), rz=0.38, k=0.05, part="wing")
    s += [C((0, 0.46, -0.44), (0, 0.3, -0.76), 0.16, 0.05, tuple(coat), k=0.12)]
    hard = []; feet = hx(b["feet"]); beak = hx(b["beak"])
    for sx in (-1, 1):
        hard.append((sphere((sx * 0.29, 0.075, 0.18), (0.17, 0.075, 0.27), None, 7), feet))
        for x, z in ((-0.11, 0.38), (0.0, 0.44), (0.11, 0.38)):
            hard.append((sphere((sx * 0.29 + x, 0.055, z), (0.062, 0.05, 0.12), None, 5), feet))
    long = 0.5 if not chick else 0.28; dark = tuple(np.array(cap) * 0.8)
    hard += [(cone(at(0, -0.02, 0.36), at(0, -0.1, 0.42 + long), 0.115 * h, 8), dark), (cone(at(0, -0.09, 0.35), at(0, -0.125, 0.34 + long), 0.095 * h, 8), beak)]
    eye = dict(kind="bead", at=at(0.27, 0.09, 0.24), dir=(0.95, 0.16, 0.8), size=h * (0.82 if not chick else 0.8), iris=hx("6a3d1a"), lid=tuple(cap * 0.9))
    return s, hard, fine(res=52, light=42, most=900, gaze=eye)


# ---------------------------------------------------------------- polar bears
BEARS = {
    "polar bear": dict(rx=0.76, ry=0.78, rz=1.62, legs=0.98, leg_r=0.27, head=1.2, up=0.5, out=0.66, short=1.0, coat="efe8d8", pale="faf6ec", dark="c9bda6", rel=1.5),
    "polar cub": dict(rx=0.6, ry=0.6, rz=0.92, legs=0.62, leg_r=0.21, head=1.14, up=0.44, out=0.34, short=0.78, coat="f5efe2", pale="fdfaf2", dark="d4c9b4", rel=0.33),
}


def bear(b):
    """Long and low-shouldered, highest at the hips, a long neck to a narrow wedge of a head, small round ears, furred feet."""
    coat, pale, dark = (np.array(hx(b[k])) for k in ("coat", "pale", "dark")); rx, ry, rz, ll, lr, h, sh = (b[k] for k in ("rx", "ry", "rz", "legs", "leg_r", "head", "short"))
    yb = ll + ry * 0.84; hy, hz = yb + ry * b["up"], rz + b["out"]; at = lambda x, y, z: (x * h, hy + y * h, hz + z * h * sh); body = tuple(coat)
    bodyc = _by(lambda P: P[:, 1] < yb - ry * 0.62, dark * 0.5 + coat * 0.5, coat)
    s = [E((0, yb, 0), (rx * 0.98, ry * 0.96, rz), bodyc), E((0, yb - ry * 0.02, rz * 0.56), (rx * 0.94, ry * 1.0, rz * 0.46), bodyc),
         E((0, yb + ry * 0.12, -rz * 0.56), (rx * 1.08, ry * 1.06, rz * 0.46), bodyc),
         C((0, yb + ry * 0.12, rz * 0.72), at(0, -0.02, -0.26), ry * 0.86, 0.44 * h, body, k=0.24)]
    s += [E(at(0, 0, 0), (0.44 * h, 0.41 * h, 0.5 * h * sh), body, head=True), C(at(0, 0.05, 0.24), at(0, -0.1, 0.78), 0.29 * h, 0.175 * h, body, head=True, k=0.14),
          E(at(0, -0.22, 0.58), (0.15 * h, 0.1 * h, 0.24 * h * sh), tuple(pale), head=True, k=0.06)]
    s += both(E, at(0.27, -0.1, -0.02), (0.22 * h, 0.27 * h, 0.32 * h), body, head=True, k=0.1)
    s += both(E, at(0.33, 0.36, -0.2), (0.125 * h, 0.13 * h, 0.075 * h), body, rz=-0.45, k=0.05, part="ear") + both(E, at(0.325, 0.35, -0.145), (0.07 * h, 0.075 * h, 0.05 * h), tuple(dark * 0.72), rz=-0.45, k=0.02, part="ear")
    lx, zf, zh = rx * 0.64, rz * 0.66, -rz * 0.7
    s += _fore(lx, yb - ry * 0.1, zf, lr, body, 0.24) + _hind(lx, yb, zh, lr, body, 0.24, back=0.1) + _paws(lx, (zf, zh - 0.06), lr * 1.16, body, long=1.6)
    s.append(E((0, yb + ry * 0.4, -rz * 1.03), (0.12, 0.15, 0.12), body, k=0.06))
    mouth = [([at(sx * x, y, z) for x, y, z in ((0.02, -0.2, 0.96), (0.09, -0.23, 0.8), (0.17, -0.2, 0.58))], (sx, -0.1, 0.6), 0.013 * h, (0.2, 0.16, 0.15)) for sx in (-1, 1)]
    eye = dict(kind="bear", at=at(0.19, 0.12, 0.34), dir=(0.62, 0.16, 1.0), size=h * (0.96 if sh == 1.0 else 1.12), iris=hx("4a2c16"), lid=tuple(coat * 0.93))
    hard = [(sphere(at(0, -0.05, 0.95), (0.1 * h, 0.072 * h, 0.07 * h), None, 6), INK)] + _toes(lx, (zf, zh - 0.06), lr * 1.16, tuple(coat * 1.2), long=1.6)      # (so pale, their toes would come out grey)
    return s, hard, fine(res=56, light=46, most=1300 if sh == 1.0 else 1000, gaze=eye, strokes=mouth)


# ---------------------------------------------------------------- seals and the walrus
SEALS = {
    "seal": dict(coat="566270", pale="cfd4d4", dark="272e37", fat=1.0, long=1.0, head=1.0, spots=9, rel=0.5),
    "seal pup": dict(coat="f3f1ea", pale="ffffff", dark="d8d4c8", fat=0.98, long=0.74, head=1.12, spots=0, rel=0.2),
}


def _whiskers(at, h, xs, ys, z, ink, wide=0.017):
    return [(at(sx * x, y, z), (sx * 0.7, 0.05, 1), (wide * h, wide * h), ink, 0) for sx in (-1, 1) for x in xs for y in ys]


def seal(b):
    """On its belly with its chest and head up: a fat spindle, flippers flat beside it, its tail flippers together behind."""
    coat, pale, dark = (np.array(hx(b[k])) for k in ("coat", "pale", "dark")); f, l, h = b["fat"], b["long"], b["head"]
    hy, hz = 1.3, 1.34 * l; at = lambda x, y, z: (x * h, hy + y * h, hz + z * h)
    bodyc = _by(lambda P: P[:, 1] < 0.34 + 0.42 * np.clip((P[:, 2] - 0.5 * l) / (0.9 * l), 0, 1), pale, coat)
    headc = _by(lambda P: (P[:, 2] > hz + 0.24 * h) & (P[:, 1] < hy - 0.02 * h), pale, coat)
    s = [E((0, 0.6 * f, 0), (0.7 * f, 0.6 * f, 1.12 * l), bodyc), C((0, 0.56 * f, 0.44 * l), at(0, -0.22, -0.16), 0.56 * f, 0.4 * h, bodyc, k=0.26),
         C((0, 0.46 * f, -0.7 * l), (0, 0.2, -1.62 * l), 0.44 * f, 0.13, bodyc, k=0.2)]
    s += [E(at(0, 0, 0), (0.44 * h, 0.41 * h, 0.45 * h), headc, head=True)]
    s += both(E, at(0.11, -0.13, 0.4), (0.175 * h, 0.145 * h, 0.16 * h), tuple(pale), head=True, k=0.05) + [E(at(0, -0.25, 0.32), (0.16 * h, 0.09 * h, 0.16 * h), tuple(pale), head=True, k=0.05)]
    fl = tuple(coat * 0.6 + dark * 0.4)
    s += both(C, (0.5 * f, 0.36, 0.52 * l), (0.78 * f, 0.13, 0.5 * l), 0.2, 0.13, fl, k=0.12, part="wing") + both(E, (0.92 * f, 0.09, 0.36 * l), (0.27, 0.07, 0.2), fl, ry=0.7, k=0.1, part="wing")
    s += both(E, (0.2, 0.1, -1.82 * l), (0.14, 0.06, 0.4 * l), fl, ry=-0.36, k=0.06)
    marks = _whiskers(at, h, (0.09, 0.17), (-0.1, -0.17), 0.5, INK)
    if b["spots"]:
        rs = np.random.RandomState(b["spots"])
        for z in np.linspace(-0.9 * l, 0.75 * l, 8):
            for a in (0.15, 0.75, 1.25):
                for sx in (-1, 1):
                    if rs.uniform() < 0.72:
                        k = rs.uniform(0.045, 0.09); q = a + rs.uniform(-0.15, 0.15); d = (sx * math.sin(q), math.cos(q), 0.0)
                        marks.append(((d[0] * 0.7 * f, 0.6 * f + d[1] * 0.6 * f, z + rs.uniform(-0.07, 0.07)), d, (k * 1.3, k), tuple(dark * 0.75 + coat * 0.25), 0))
    mouth = [([at(sx * x, y, 1) for x, y in ((0.0, -0.2), (0.08, -0.25), (0.18, -0.24))], (sx * 0.2, 0, 1), 0.014 * h, INK) for sx in (-1, 1)]
    eye = dict(kind="deer", at=at(0.22, 0.09, 0.3), dir=(0.66, 0.2, 1.0), size=h * (0.95 if b["spots"] else 1.1), iris=hx("2f2320"), lid=tuple(coat * (0.86 if b["spots"] else 0.95)))
    return s, [(sphere(at(0, -0.03, 0.54), (0.085 * h, 0.055 * h, 0.05 * h), None, 6), INK)], fine(res=56, light=46, most=1100, spots=marks, gaze=eye, strokes=mouth)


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


FOXES = {"arctic fox": dict(CANIDS["fox"], rx=0.5, ry=0.5, rz=0.86, legs=0.7, leg_r=0.135, head=1.12, muzzle=0.5, ear=0.38, up=0.22, out=0.26, tail=(1.16, 0.36),
                            coat="e9eef1", pale="ffffff", dark="f7f9fa", tip="ffffff", iris="c98a1e", rel=0.5)}

def reindeer(b):
    """A stag's build, lower and heavier, a thick pale mane down its throat and pale over the hooves."""
    s, hard, opt = deer(b); pale = tuple(hx(b["pale"])); rx, ry, rz = b["rx"], b["ry"], b["rz"]; yb = b["legs"] + ry * 0.86; hy, hz = yb + ry + b["up"], rz + b["out"]
    a, e = np.array([0, hy - 0.42, hz - 0.12]), np.array([0, yb - ry * 0.28, rz * 0.98])
    s += [C(a, e, 0.3, 0.42, pale, k=0.1), C(e, e + np.array([0, -0.36, 0.02]), 0.3, 0.1, pale, k=0.08), E((0, yb + ry * 0.24, rz * 0.98), (rx * 0.72, ry * 0.7, 0.34), pale, k=0.12)]
    return s, hard, opt


REINDEER = {"reindeer": dict(DEER["stag"], rx=0.62, ry=0.64, rz=1.06, legs=1.04, leg_r=0.15, neck=(0.54, 0.38), up=0.36, out=0.5, head=1.26, ear=0.28, antlers=1.16,
                             coat="46301f", pale="efe3cd", dark="2a1c13", rel=0.95)}
SNOWY = {"snowy owl": dict(OWLS["barn owl"], coat="eef0ee", pale="ffffff", dark="6b655e", rel=0.1)}

POLAR = {}
for _rows, _fn in ((PENGUINS, penguin), (BEARS, bear), (SEALS, seal), (WALRUSES, walrus), (FOXES, canid), (REINDEER, reindeer), (SNOWY, owl)):
    for _n, _b in _rows.items():
        POLAR[_n] = (_fn, _b)
