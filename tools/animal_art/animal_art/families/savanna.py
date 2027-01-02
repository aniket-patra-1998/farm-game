"""The Savanna Habitat's animals (owner, 25 Dec: "way simpler and better. Including animals"): a few round shapes each, heads a
little bigger than life, no more marks than it takes to know them. Measured by eye against the owner's animal pack, as the
forest's and the ice's are (wild.py, polar.py); no part of a pack file is used."""
import math
import numpy as np
from ..anatomy import fine
from ..geometry import cone, sphere, tube
from ..geometry import hx as _raw
from ..shapes import C, E, both
from .polar import INK, _feet, _soft
from .wild import LINE, _by, _fore, _hind, _ringed, _run



def hx(code):
    """A colour as it should look on the farm. The game takes a skin's colours as amounts of light, so one written as a
    screen colour comes out pale and a black comes out blue-grey (owner, 25 Dec: "they look bad compared to the 2d art")."""
    c = np.array(_raw(code), float)
    return tuple(np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4))


def lit(row):
    """A plain animal's row with its colours as amounts of light (hx). A gem type's stay as they are written: the types'
    colours were chosen so, on the forest's and the ice's (limited.WILD_TYPES)."""
    out = {k: "".join("%02x" % round(c * 255) for c in hx(v)) if k in ("coat", "pale", "dark", "low", "patch") else v for k, v in row.items()}
    return out


def _eye(kind, at, look, size, iris, lid, ring=None):
    out = dict(kind=kind, at=at, dir=look, size=size, lift=0.45, iris=_raw(iris), lid=tuple(lid))
    return dict(out, ring=tuple(ring)) if ring is not None else out


def _around(n0, n1, r0, r1, t, half, w, ink, n=9, back=1.0):
    """A stripe over a round limb from n0 to n1, `t` along it: from its back round each side to `half` radians, tapering."""
    way = (n1 - n0) / np.linalg.norm(n1 - n0); side = np.array([1.0, 0, 0]); up = np.cross(way, side) * back; c = n0 + (n1 - n0) * t; r = r0 + (r1 - r0) * t; out = []
    for sx in (-1, 1):
        D = [sx * math.sin(a) * side + math.cos(a) * up for a in np.linspace(0.02, half, n)]
        out.append(([c + d * r for d in D], [tuple(d) for d in D], w, ink, True))
    return out


def _folds(n0, n1, r0, r1, ts, half, w, ink):
    """Folds of thick skin over the front of a round limb from n0 to n1, one at each of `ts` along it."""
    return [st for t in ts for st in _around(np.array(n0, float), np.array(n1, float), r0, r1, t, half, w, ink, n=7)]


def _nails(x, z, rx, rz, y, col, n=4, big=0.072):
    """Broad toenails round the front of a round foot standing at (x, z)."""
    out = []
    for a in np.linspace(-0.95, 0.95, n):
        out.append((sphere((x + math.sin(a) * rx, y, z + math.cos(a) * rz), (big, big * 0.86, big * 0.74), None, 5), col))
    return out


def elephant(b):
    """The biggest of them all (owner, 2 Jan: "they are the premium animals and they should look the part"): a high domed
    brow, wide fan ears, a trunk in rings of skin that curls up at its end, long curved tusks, a back that falls to the rump,
    and legs like pillars on round feet with their toenails."""
    coat, pale, dark = (np.array(_raw(b[k])) for k in ("coat", "pale", "dark")); rx, ry, rz, ll, lr, h = 0.84, 0.86, 1.06, 0.8, 0.27, 1.38
    yb = ll + ry * 0.84; hy, hz = yb + ry * 0.62, rz + 0.3; at = lambda x, y, z: (x * h, hy + y * h, hz + z * h); deep = np.minimum(1, dark * 0.86); skin = _soft(coat, deep, 0.1, yb + 0.1); own = tuple(coat); fold = tuple(dark * 0.7)
    s = [E((0, yb, -0.04), (rx, ry, rz), skin), E((0, yb + 0.16, rz * 0.5), (rx * 0.9, ry * 0.9, rz * 0.52), skin, k=0.25), E((0, yb - 0.02, -rz * 0.56), (rx * 0.98, ry * 0.94, rz * 0.48), skin, k=0.25)]
    s.append(C((0, yb + ry * 0.66, rz * 0.5), (0, yb + ry * 0.5, -rz * 0.7), 0.34, 0.3, own, k=0.24))                                    # the spine, falling to the rump
    s.append(C((0, yb + ry * 0.3, rz * 0.7), at(0, 0.0, -0.1), 0.66, 0.5 * h, own, k=0.24))                                               # a short thick neck
    s += [E(at(0, 0.04, 0), (0.5 * h, 0.5 * h, 0.48 * h), own, head=True, k=0.2), E(at(0, -0.22, 0.2), (0.38 * h, 0.3 * h, 0.34 * h), own, head=True, k=0.18)]
    s += both(E, at(0.17, 0.35, 0.0), (0.27 * h, 0.25 * h, 0.33 * h), own, head=True, k=0.14) + both(E, at(0.3, 0.27, 0.27), (0.15 * h, 0.06 * h, 0.12 * h), own, head=True, rz=-0.3, k=0.12)
    s += both(E, at(0.24, -0.27, 0.3), (0.17 * h, 0.17 * h, 0.2 * h), own, head=True, k=0.1)                                              # where the tusks grow
    tr = [np.array(at(*p)) for p in ((0, -0.04, 0.34), (0, -0.28, 0.6), (0, -0.56, 0.74), (0, -0.84, 0.8), (0, -1.08, 0.88), (0, -1.2, 1.06), (0, -1.1, 1.25), (0, -0.9, 1.31))]
    tw = [q * h for q in (0.27, 0.225, 0.19, 0.165, 0.146, 0.132, 0.12, 0.112)]
    s += [dict(q, head=True) for q in _run(tr, tw, own, k=0.1, part="trunk")] + [dict(E(tr[-1] + [0, 0.03, 0.0], (0.125 * h, 0.06 * h, 0.13 * h), own, k=0.05, part="trunk_end"), head=True), dict(E(tr[-1] + [0, 0.085, 0.0], (0.072 * h, 0.03 * h, 0.075 * h), tuple(pale * 0.86), k=0.01, part="trunk_end"), head=True)]
    ear = lambda f, z, thick, col, k: (both(E, at(0.76, 0.16, -0.16 + z), (0.5 * h * f, 0.48 * h * f, thick * h), col, ry=0.55, rz=-0.12, k=k, part="ear")
                                       + both(E, at(0.94, 0.08, -0.27 + z), (0.3 * h * f, 0.42 * h * f, thick * h), col, ry=0.55, rz=-0.2, k=k, part="ear")
                                       + both(E, at(0.7, -0.26, -0.13 + z), (0.3 * h * f, 0.36 * h * f, thick * h), col, ry=0.55, rz=0.18, k=k, part="ear"))
    s += ear(1.0, 0.0, 0.07, own, 0.1) + ear(0.68, 0.07, 0.045, tuple(pale), 0.06)
    lx = rx * 0.6; zf, zh = rz * 0.6, -rz * 0.66; knee = 0.5
    for z in (zf, zh):
        s += both(C, (lx * 0.94, yb - ry * 0.16, z), (lx, knee, z), 0.43, lr * 1.08, skin, k=0.2) + both(C, (lx, knee, z), (lx, 0.16, z), lr * 1.04, lr * 1.02, skin, k=0.1) + both(E, (lx, 0.115, z + 0.03), (lr * 1.2, 0.13, lr * 1.25), skin, k=0.08)
    t0 = np.array([0.0, yb + ry * 0.42, -rz * 1.0]); s += _run([t0, t0 + [0, -0.34, -0.16], t0 + [0, -0.78, -0.16]], [0.085, 0.052, 0.045], own, k=0.05) + [E(t0 + [0, -0.95, -0.15], (0.085, 0.2, 0.085), tuple(dark * 0.5), k=0.03)]
    hard = []; ivory = hx("fbf0d8"); nail = hx("f1e2cb")
    for sx in (-1, 1):
        way = [np.array(at(sx * x, y, z)) for x, y, z in ((0.25, -0.32, 0.4), (0.3, -0.46, 0.55), (0.335, -0.56, 0.73), (0.34, -0.585, 0.93), (0.32, -0.53, 1.11), (0.28, -0.42, 1.24))]; thick = [q * h for q in (0.08, 0.076, 0.068, 0.056, 0.04, 0.016)]
        hard += [(tube(way[i], way[i + 1], thick[i], thick[i + 1], 9), ivory, "whole") for i in range(5)] + [(sphere(way[i], (thick[i] * 1.0,) * 3, None, 5), ivory) for i in range(1, 6)]
        for z in (zf, zh):
            hard += _nails(sx * lx, z + 0.03, lr * 1.13, lr * 1.19, 0.085, nail)
    lines = []
    for i, ts in ((1, (0.1, 0.55)), (2, (0.05, 0.5)), (3, (0.0, 0.5)), (4, (0.1, 0.7))):       # rings down the trunk
        lines += _folds(tr[i], tr[i + 1], tw[i], tw[i + 1], ts, 1.15, 0.017, fold)
    for z in (zf, zh):                                                                          # folds at the knees
        for sx in (-1, 1):
            for y, r in ((knee + 0.1, 0.3), (knee, 0.285), (knee - 0.1, 0.28)):
                g = np.linspace(-0.85, 0.85, 7); lines.append(([(sx * lx + r * math.sin(q), y - 0.035 * math.cos(q * 1.6), z + r * math.cos(q)) for q in g], [(math.sin(q), 0.0, math.cos(q)) for q in g], 0.015, fold, True, 0.3))
    for sx in (-1, 1):
        lines += [([at(sx * x, y, z) for x, y, z in way], (sx * 0.8, 0.0, 0.8), 0.011 * h, fold, True) for way in (((0.2, -0.1, 0.44), (0.3, -0.15, 0.4), (0.4, -0.13, 0.3)), ((0.24, -0.16, 0.44), (0.33, -0.2, 0.38), (0.41, -0.19, 0.28)))]     # under its eye
        lines += [([at(sx * x, y, z) for x, y, z in way], (sx * 0.35, 0.0, 1.0), 0.014 * h, tuple(pale * 0.84), True) for way in (((0.56, 0.2, 0.0), (0.78, 0.32, -0.1), (0.98, 0.36, -0.2)), ((0.56, 0.06, 0.0), (0.8, 0.08, -0.1), (1.02, 0.06, -0.22)), ((0.56, -0.08, 0.0), (0.7, -0.24, -0.05), (0.78, -0.42, -0.1)))]     # the veins of its ears
    return s, hard, fine(res=92, light=74, most=2500, strokes=lines, gaze=_eye("elephant", at(0.335, 0.06, 0.31), (0.85, 0.1, 1.0), h * 1.16, "5a3520", coat * 0.9))


def giraffe(b):
    """The giraffe in a few round shapes: a small body, one smooth neck, straight fine legs, big clean patches."""
    coat, pale, dark = (np.array(_raw(b[k])) for k in ("coat", "pale", "dark")); rx, ry, rz, ll, lr, h = 0.42, 0.44, 0.66, 1.0, 0.085, 1.16
    yb = ll + ry * 0.84; n0, n1 = np.array([0, yb + ry * 0.2, rz * 0.62]), np.array([0, yb + 1.46, rz + 0.3]); hy, hz = n1[1] + 0.16, n1[2] + 0.14; at = lambda x, y, z: (x * h, hy + y * h, hz + z * h)
    skin = _soft(coat, pale, ll * 0.3, yb - ry * 0.2); headc = lambda P: np.where(((P[:, 2] - hz) / h > 0.34)[:, None], pale, coat)
    s = [E((0, yb, 0), (rx, ry, rz), skin, rx=-0.2), C(n0, n1, 0.31, 0.17, tuple(coat), k=0.3), E(at(0, 0, 0), (0.27 * h, 0.27 * h, 0.29 * h), headc, head=True), E(at(0, -0.09, 0.3), (0.19 * h, 0.16 * h, 0.22 * h), headc, head=True, k=0.12)]
    s += _run([n0 + (n1 - n0) * t + np.array([0, 0.05, -(0.31 - 0.14 * t) * 0.96]) for t in (0.1, 0.5, 0.96)], [0.07, 0.08, 0.075], tuple(dark), k=0.04)
    lx, zf, zh = rx * 0.58, rz * 0.62, -rz * 0.66
    for z in (zf, zh):
        s += both(C, (lx, yb - ry * 0.3, z), (lx, ll * 0.45, z), lr * 1.9, lr * 1.1, skin, k=0.14) + both(C, (lx, ll * 0.45, z), (lx, 0.16, z), lr * 1.1, lr * 1.0, skin, k=0.06) + both(C, (lx, 0.13, z), (lx, 0.06, z + 0.02), lr * 1.15, lr * 1.25, tuple(dark * 0.75), k=0.02)
    e = np.array(at(0.22, 0.12, -0.08)); s += both(E, e + [0.2, 0.05, 0], (0.23 * h, 0.09 * h, 0.12 * h), tuple(coat * 0.96), rz=0.3, k=0.05, part="ear") + both(E, e + [0.2, 0.05, 0.06], (0.15 * h, 0.05 * h, 0.075 * h), tuple(pale), rz=0.3, k=0.02, part="ear")
    t0 = np.array([0.0, yb + ry * 0.2, -rz * 0.98]); s += _run([t0, t0 + [0, -0.44, -0.12], t0 + [0, -0.66, -0.1]], [0.05, 0.04, 0.08], tuple(dark), k=0.04)
    hard = []
    for sx in (-1, 1):
        a, q = np.array(at(sx * 0.11, 0.2, -0.04)), np.array(at(sx * 0.14, 0.42, -0.06)); hard += [(tube(a, q, 0.05 * h, 0.045 * h, 7), tuple(coat)), (sphere(q + [0, 0.02, 0], (0.075 * h,) * 3, None, 7), tuple(dark))]
        hard.append((sphere(at(sx * 0.07, -0.06, 0.505), (0.02 * h, 0.026 * h, 0.014 * h), None, 4), tuple(dark * 0.8)))
    marks = []; patch = tuple(_raw(b["patch"])); way = (n1 - n0) / np.linalg.norm(n1 - n0); side = np.array([1.0, 0, 0]); fore = np.cross(side, way); fore = fore if fore[2] > 0 else -fore
    for i, z in enumerate(np.linspace(-rz * 0.74, rz * 0.62, 4)):
        for a in (0.42, 1.2):
            a += (i % 2) * 0.34
            for sx in (-1, 1):
                d = (sx * math.sin(a), math.cos(a), 0.0); marks.append(((d[0] * rx, yb + ry * 0.2 * max(0.0, z / rz) + d[1] * ry, z), d, (0.15, 0.135, 0.2), patch, 0))
    for i, t in enumerate(np.linspace(0.2, 0.86, 4)):
        for a in (0.7, 1.9):
            a += (i % 2) * 0.5
            for sx in (-1, 1):
                d = sx * math.sin(a) * side + math.cos(a) * fore; k = 0.125 - 0.04 * t; marks.append((n0 + (n1 - n0) * t + d * (0.31 - 0.14 * t), tuple(d), (k, k * 1.25, 0.26), patch, 0))
    marks += [(at(sx * 0.21, -0.08, 0.24), (sx, -0.1, 0.5), (0.07 * h, 0.055 * h, 0.2), hx("f2a98c"), 0) for sx in (-1, 1)]
    return s, hard, fine(res=92, light=76, most=2300, spots=marks, spot_sides=9, gaze=_eye("penguin", at(0.215, 0.05, 0.17), (1.0, 0.12, 0.8), h * 0.8, "3a2620", coat * 0.92))


def zebra(b):
    """The zebra in a few round shapes under a stiff mane, its stripes broad and one flow (owner, 25 Dec, of the first: "stripes and
    color are not good"): round the neck, upright on the barrel, swinging back over the haunch."""
    pale, ink = np.array(_raw(b["coat"])), tuple(_raw(b["dark"])); rx, ry, rz, ll, lr, h = 0.44, 0.47, 0.8, 0.86, 0.12, 1.3; w = 1.2
    yb = ll + ry * 0.84; n0, n1 = np.array([0, yb + ry * 0.24, rz * 0.74]), np.array([0, yb + ry + 0.6, rz + 0.34]); hy, hz = n1[1] + 0.04, n1[2] + 0.1; at = lambda x, y, z: (x * h, hy + y * h, hz + z * h); white = _soft(pale, _raw(b["low"]), yb - ry, yb); r0, r1 = 0.33, 0.2
    headc = lambda P: np.where(((P[:, 2] - hz) / h - 0.5 * (P[:, 1] - hy) / h > 0.62)[:, None], np.array(ink) * 1.5, pale)
    s = [E((0, yb + 0.02, 0), (rx * 0.96, ry * 0.88, rz), white), E((0, yb - ry * 0.02, rz * 0.56), (rx * 0.98, ry * 1.06, rz * 0.42), white), E((0, yb + ry * 0.08, -rz * 0.6), (rx * 1.08, ry * 0.98, rz * 0.4), white), C(n0, n1, r0, r1, tuple(pale), k=0.2)]
    s += [E(at(0, 0, 0), (0.235 * h, 0.27 * h, 0.32 * h), headc, head=True, rx=0.45), C(at(0, -0.04, 0.14), at(0, -0.3, 0.57), 0.195 * h, 0.13 * h, headc, head=True, k=0.12)] + both(E, at(0.11, -0.13, 0.06), (0.12 * h, 0.2 * h, 0.22 * h), headc, head=True, k=0.08)
    e = np.array(at(0.13, 0.25, -0.1)); s += both(E, e + [0.03, 0.1, 0], (0.075 * h, 0.165 * h, 0.055 * h), tuple(pale), rz=-0.2, k=0.04, part="ear") + both(E, e + [0.035, 0.1, 0.042], (0.04 * h, 0.11 * h, 0.032 * h), ink, rz=-0.2, k=0.02, part="ear")
    way = n1 - n0; back = np.cross(way / np.linalg.norm(way), [1.0, 0, 0]); back = back if back[2] < 0 else -back
    pts = [n0 + way * t + back * (r0 + (r1 - r0) * t + 0.03) for t in (0.16, 0.44, 0.74, 1.0)] + [np.array(at(0, 0.3, 0.02))]; s += _run(pts, [0.05, 0.085, 0.095, 0.09, 0.06], _ringed(pts, ink, pale, 9, ink), k=0.03)
    lx, zf, zh = rx * 0.6, rz * 0.7, -rz * 0.74; low = ll * 0.47; leg = tuple(pale); hock = zh - 0.15; ankle = zh - 0.08
    s += both(C, (lx, yb - ry * 0.1, zf - 0.04), (lx, low + 0.12, zf), lr * 2.3, lr * 1.08, leg, k=0.13) + both(E, (lx, low + 0.08, zf + 0.01), (lr * 1.1, lr * 1.35, lr * 1.16), leg, k=0.05) + both(C, (lx, low + 0.08, zf), (lx, 0.18, zf), lr * 0.9, lr * 0.82, leg, k=0.06)
    s += both(C, (lx * 0.98, yb - 0.02, zh), (lx, ll * 0.66, zh + 0.08), lr * 3.0, lr * 1.6, leg, k=0.15) + both(C, (lx, ll * 0.66, zh + 0.08), (lx, low + 0.05, hock), lr * 1.5, lr * 1.0, leg, k=0.08) + both(C, (lx, low + 0.05, hock), (lx, 0.18, ankle), lr * 0.92, lr * 0.82, leg, k=0.06)
    for z in (zf, ankle):
        s += both(C, (lx, 0.12, z + 0.02), (lx, 0.05, z + 0.05), lr * 0.98, lr * 1.18, ink, k=0.03)
    t0 = np.array([0.0, yb + ry * 0.56, -rz * 0.98]); s += _run([t0, t0 + [0, -0.26, -0.15], t0 + [0, -0.58, -0.17]], [0.062, 0.045, 0.04], leg, k=0.04) + [E(t0 + [0, -0.78, -0.17], (0.072, 0.21, 0.072), ink, k=0.03)]
    lines = []
    for i, z in enumerate(np.linspace(rz * 0.56, -rz * 0.2, 4)):       # its barrel, upright
        for sx in (-1, 1):
            a = np.linspace(0.02, 2.25 if i % 2 else 2.0, 10); lines.append(([(sx * math.sin(q) * rx, yb + math.cos(q) * ry, z - 0.004 * i * q) for q in a], [(sx * math.sin(q), math.cos(q), 0.0) for q in a], 0.041, ink, True))
    for y0, z0, y1 in ((0.52, -0.5, 0.56), (0.04, -0.5, 0.14), (-0.44, -0.5, -0.28)):      # its haunch: from the flank, swinging back
        for sx in (-1, 1):
            g = np.linspace(0, 1, 9); Y = y0 + (y1 - y0) * g + (0.0 if y0 > 0.8 else 0.1) * np.sin(np.pi * g)
            lines.append(([(sx * rx * 0.9, yb + ry * y, z0 * rz - 0.55 * q) for q, y in zip(g, Y)], [(sx, 0.9 * max(0.0, y), -1.1 * q ** 3) for q, y in zip(g, Y)], 0.046 * w, ink, True))
    for i, t in enumerate(np.linspace(0.4, 0.92, 3)):
        lines += _around(n0, n1, r0, r1, t, 2.0 + 0.5 * t, (0.046 - 0.015 * t) * w, ink, n=10, back=-1.0 if np.cross(way, [1.0, 0, 0])[2] > 0 else 1.0)
    axis_f = lambda y: zf; axis_h = lambda y: np.interp(y, [0.18, low + 0.05, ll * 0.66, yb], [ankle, hock, zh + 0.08, zh])
    for axis, ys, wide in ((axis_f, np.arange(0.27, 0.6, 0.2), np.array([1, 1.3])), (axis_h, np.arange(0.27, 0.6, 0.2), np.array([1, 1.7]))):
        for y in ys:
            up = max(0.0, (y - low) / (ll - low)); rad = lr * (0.95 + up * wide[1]); reach = math.pi * 0.96 if y < ll * 0.72 else 1.25      # (up by the belly the outer side alone)
            for sx in (-1, 1):
                g = np.linspace(-reach, reach, 13); lines.append(([(sx * (lx + rad * math.cos(q)), y + 0.03 * math.cos(q), axis(y) + rad * math.sin(q)) for q in g], [(sx * math.cos(q), 0.0, math.sin(q)) for q in g], (0.026 + 0.012 * up) * w, ink, True, 0.12))
    for sx in (-1, 1):       # its face: lines down the nose, bars over the cheek
        lines += [([at(sx * x, y, z) for x, y, z in ((x0 * 1.1, 0.26, 0.12), (x0, 0.13, 0.28), (x0 * 0.6, -0.04, 0.46))], (sx * 0.25, 0.8, 0.7), 0.019 * h, ink, True) for x0 in (0.0, 0.075, 0.15) if x0 or sx > 0]
        lines.append(([at(sx * 0.085, y, z) for y, z in ((-0.38, 0.6), (-0.37, 0.48), (-0.31, 0.36))], (sx, -0.2, 0.2), 0.011 * h, LINE))
    return s, [], fine(res=88, light=74, most=1900, strokes=lines, gaze=_eye("penguin", at(0.2, 0.06, 0.12), (1.0, 0.18, 0.6), h * 0.66, "4a2a16", pale * 0.8))


def hippo(b):
    """A barrel nearly on the ground, a great square muzzle wider than its brow, eyes and tiny ears on top."""
    coat, pale, dark = (np.array(_raw(b[k])) for k in ("coat", "pale", "dark")); rx, ry, rz, ll, lr, h = 0.84, 0.8, 1.24, 0.5, 0.27, 1.34
    yb = ll + ry * 0.86; hy, hz = yb + ry * 0.36, rz + 0.36; at = lambda x, y, z: (x * h, hy + y * h, hz + z * h); body = _soft(coat, pale, ll * 0.75, yb + 0.05); headc = _soft(coat, pale, hy - 0.42 * h, hy - 0.02 * h)
    s = [E((0, yb, -0.04), (rx, ry * 0.98, rz), body), E((0, yb + ry * 0.03, rz * 0.5), (rx * 0.94, ry * 0.98, rz * 0.48), body), E((0, yb, -rz * 0.5), (rx * 1.02, ry * 1.0, rz * 0.52), body), C((0, yb + ry * 0.16, rz * 0.66), at(0, -0.02, -0.14), ry * 0.86, 0.46 * h, body, k=0.24)]
    s += [E(at(0, 0, 0), (0.38 * h, 0.37 * h, 0.4 * h), headc, head=True), C(at(0, -0.04, 0.16), at(0, -0.13, 0.5), 0.3 * h, 0.28 * h, headc, head=True, k=0.14), E(at(0, -0.17, 0.56), (0.42 * h, 0.27 * h, 0.28 * h), headc, head=True, k=0.12)]
    s += both(E, at(0.17, 0.06, 0.66), (0.115 * h, 0.09 * h, 0.12 * h), headc, head=True, k=0.07) + both(E, at(0.22, 0.27, 0.12), (0.13 * h, 0.13 * h, 0.14 * h), headc, head=True, k=0.07)
    s += both(E, at(0.29, 0.4, -0.12), (0.085 * h, 0.105 * h, 0.05 * h), tuple(coat * 0.9), rz=-0.5, k=0.03, part="ear") + both(E, at(0.29, 0.395, -0.085), (0.05 * h, 0.065 * h, 0.035 * h), tuple(pale), rz=-0.5, k=0.015, part="ear")
    lx, zf, zh = rx * 0.62, rz * 0.6, -rz * 0.62; leg = _soft(coat, dark, 0.02, ll * 1.2)
    for z in (zf, zh):
        s += both(C, (lx * 0.96, yb - ry * 0.2, z), (lx, ll * 0.5, z), lr * 1.6, lr * 1.1, leg, k=0.16) + both(C, (lx, ll * 0.5, z), (lx, lr * 0.8, z + 0.02), lr * 1.06, lr * 1.1, leg, k=0.1)
    t0 = np.array([0.0, yb + ry * 0.3, -rz * 1.02]); s.append(C(t0, t0 + [0, -0.3, -0.12], 0.09, 0.05, tuple(coat * 0.85), k=0.05))
    hard = [(sphere(at(sx * 0.17, 0.09, 0.765), (0.036 * h, 0.03 * h, 0.022 * h), None, 5), tuple(dark * 0.35)) for sx in (-1, 1)]
    fold = tuple(dark * 0.72); folds = []
    for sx in (-1, 1):
        for z in (zf, zh):
            hard += _nails(sx * lx, z + 0.02, lr * 1.06, lr * 1.1, 0.07, hx("f1e2cb"), n=3, big=0.066)
            folds += [([(sx * lx + 0.3 * math.sin(q), y - 0.03 * math.cos(q * 1.6), z + 0.3 * math.cos(q)) for q in np.linspace(-0.85, 0.85, 7)], [(math.sin(q), 0.0, math.cos(q)) for q in np.linspace(-0.85, 0.85, 7)], 0.014, fold, True, 0.3) for y in (0.36, 0.27)]
        for z, y1 in ((rz * 0.86, 0.5), (rz * 0.98, 0.42)):                                                # where its thick neck folds
            g = np.linspace(0.5, 1.7, 8); folds.append(([(sx * math.sin(q) * rx * 0.8, yb + ry * 0.12 + math.cos(q) * ry * 0.8, z + 0.05 * math.sin(q * 2)) for q in g], [(sx * math.sin(q), math.cos(q), 0.1) for q in g], 0.017, fold, True))
        folds.append(([at(sx * x, y, z) for x, y, z in ((0.19, 0.17, 0.34), (0.28, 0.16, 0.34), (0.36, 0.19, 0.26))], (sx * 0.7, 0.2, 1.0), 0.011 * h, fold, True))      # under its eye
    mouth = folds + [([at(sx * x, y, z) for x, y, z in ((0.0, -0.27, 0.86), (0.2, -0.28, 0.8), (0.36, -0.24, 0.62), (0.41, -0.15, 0.44))], [(0.1 * sx, -0.1, 1), (0.4 * sx, -0.1, 0.9), (0.9 * sx, -0.1, 0.4), (sx, 0, 0)], 0.013 * h, tuple(dark * 0.5)) for sx in (-1, 1)]
    return s, hard, fine(res=90, light=74, most=2200, strokes=mouth, gaze=_eye("penguin", at(0.27, 0.29, 0.2), (0.8, 0.14, 1.0), h * 0.72, "5a3a24", coat * 0.84))


def lemur(b):
    """A slim grey body, hind legs longer than its forelegs, a white mask with black round its amber eyes, its ringed tail held high."""
    coat, pale, dark = (np.array(_raw(b[k])) for k in ("coat", "pale", "dark")); rx, ry, rz, ll, lr, h = 0.36, 0.4, 0.74, 0.72, 0.115, 1.0
    yb = ll + ry * 0.84; hy, hz = yb + ry * 1.0, rz + 0.32; at = lambda x, y, z: (x * h, hy + y * h, hz + z * h); body = _by(lambda P: P[:, 1] < yb - ry * 0.52, pale, coat); legc = _soft(coat, pale, 0.2, ll * 0.9)
    headc = lambda P: np.where((((P[:, 1] - hy) / h > 0.14 + 0.1 * np.clip(-(P[:, 2] - hz) / h, -0.2, 1)) | ((P[:, 2] - hz) / h < -0.1))[:, None], coat * 0.72, pale)
    s = [E((0, yb, 0), (rx * 0.94, ry * 0.9, rz), body, rx=0.1), E((0, yb - ry * 0.04, rz * 0.56), (rx * 0.96, ry * 0.98, rz * 0.42), body), E((0, yb + ry * 0.12, -rz * 0.56), (rx * 1.08, ry * 1.04, rz * 0.44), body), C((0, yb + ry * 0.2, rz * 0.74), at(0, -0.06, -0.18), ry * 0.76, 0.29 * h, body, k=0.16)]
    s += [E(at(0, 0, 0), (0.34 * h, 0.33 * h, 0.34 * h), headc, head=True), C(at(0, -0.07, 0.18), at(0, -0.13, 0.46), 0.17 * h, 0.095 * h, _by(lambda P: P[:, 2] > hz + 0.36 * h, dark, pale), head=True, k=0.08)] + both(E, at(0.17, 0.02, 0.24), (0.125 * h, 0.125 * h, 0.075 * h), tuple(dark), head=True, ry=0.4, rz=0.3, k=0.02)
    e = np.array(at(0.25, 0.26, -0.08)); s += both(E, e, (0.13 * h, 0.17 * h, 0.07 * h), tuple(pale), rz=-0.45, k=0.04, part="ear") + both(E, e + [0.0, -0.01, 0.045], (0.075 * h, 0.105 * h, 0.045 * h), tuple(coat * 0.6), rz=-0.45, k=0.02, part="ear")
    lx, zf, zh = rx * 0.7, rz * 0.74, -rz * 0.72; s += _fore(lx, yb - ry * 0.1, zf, lr, legc, 0.14) + _hind(lx, yb, zh, lr * 1.12, legc, 0.14, back=0.14); paws, lines = _feet(lx, (zf, zh - 0.09), lr * 1.12, tuple(dark * 0.5 + coat * 0.5), tuple(dark)); s += paws
    t0 = np.array([0.0, yb + ry * 0.62, -rz * 0.94]); pts = [t0 + np.array(p) for p in ((0, 0, 0), (0, 0.42, -0.3), (0, 0.96, -0.4), (0, 1.46, -0.24), (0, 1.72, 0.12), (0, 1.66, 0.46), (0, 1.42, 0.62))]
    s += _run(pts, [0.09, 0.125, 0.14, 0.145, 0.14, 0.125, 0.07], _ringed(pts, dark, pale, 11, dark), k=0.04)
    return s, [(sphere(at(0, -0.1, 0.555), (0.05 * h, 0.038 * h, 0.035 * h), None, 5), INK)] + lines, fine(res=64, light=54, most=1400, gaze=_eye("bead", at(0.165, 0.03, 0.32), (0.55, 0.1, 1.0), h * 0.98, "e08a1c", dark * 1.6, dark * 0.9))


def meerkat(b):
    """On the lookout: bolt upright on its hind legs, forepaws hung before it, a pointed face with dark round its eyes."""
    coat, pale, dark = (np.array(_raw(b[k])) for k in ("coat", "pale", "dark")); h = 0.92; hy, hz = 1.98, 0.1; at = lambda x, y, z: (x * h, hy + y * h, hz + z * h)
    front = lambda P: np.where((P[:, 2] > 0.1 + 0.5 * np.abs(P[:, 0]))[:, None], pale, coat); headc = lambda P: np.where((((P[:, 1] - hy) / h < -0.1) & (P[:, 2] > hz - 0.05))[:, None], pale, coat)
    s = [E((0, 0.66, -0.02), (0.36, 0.42, 0.34), front), C((0, 0.72, 0.0), (0, 1.5, 0.02), 0.32, 0.235, front, k=0.18), C((0, 1.46, 0.02), (0, 1.8, 0.05), 0.225, 0.2, front, k=0.12)]
    s += [E(at(0, 0, 0), (0.335 * h, 0.31 * h, 0.34 * h), headc, head=True), C(at(0, -0.06, 0.18), at(0, -0.12, 0.47), 0.17 * h, 0.085 * h, headc, head=True, k=0.1)] + both(E, at(0.165, 0.035, 0.25), (0.12 * h, 0.115 * h, 0.075 * h), tuple(dark), head=True, ry=0.45, rz=0.3, k=0.02)
    s += both(E, at(0.31, 0.02, -0.06), (0.06 * h, 0.1 * h, 0.085 * h), tuple(dark), k=0.03, part="ear")
    s += both(C, (0.22, 1.36, 0.1), (0.25, 1.08, 0.24), 0.1, 0.075, tuple(coat), k=0.05, part="arm") + both(C, (0.25, 1.08, 0.24), (0.15, 0.9, 0.36), 0.072, 0.06, tuple(coat * 0.9), k=0.04, part="arm")
    s += both(C, (0.2, 0.56, 0.0), (0.22, 0.12, 0.02), 0.22, 0.12, tuple(coat), k=0.12) + both(E, (0.22, 0.07, 0.14), (0.12, 0.075, 0.24), tuple(coat * 0.8), k=0.05)
    pts = [np.array(p) for p in (((0, 0.46, -0.26), (0, 0.32, -0.52), (0, 0.3, -0.8), (0, 0.4, -1.04)))]; s += _run(pts, [0.12, 0.085, 0.07, 0.045], _ringed(pts, coat, coat, 6, dark), k=0.05)
    lines = [([at(sx * x, y, z) for x, y, z in ((0.0, -0.17, 0.53), (0.045, -0.2, 0.49), (0.1, -0.185, 0.4))], (sx * 0.4, -0.2, 1), 0.011 * h, LINE) for sx in (-1, 1)]
    return s, [(sphere(at(0, -0.105, 0.55), (0.052 * h, 0.04 * h, 0.036 * h), None, 5), INK)], fine(res=62, light=52, most=800, strokes=lines, gaze=_eye("bead", at(0.16, 0.04, 0.31), (0.6, 0.1, 1.0), h * 0.86, "6a3f1e", dark * 1.5, dark * 0.9))


def _flamingo_legs(s, dark, pale, yb, on):
    """Its legs, added to `s`; gives back its feet. `on`: 0 it stands on both; 1 or -1 on that one, the other folded up under it."""
    legc = tuple(dark * 0.75 + pale * 0.25); hard = []
    for sx in (-1, 1):
        if on in (0, sx):
            x = sx * (0.17 if on == 0 else 0.07)
            s += [C((sx * 0.17, yb - 0.24, 0.0), (x, 0.98, 0.02), 0.13, 0.07, legc, k=0.08), E((x, 0.94, 0.02), (0.09, 0.1, 0.09), tuple(dark), k=0.03), C((x, 0.94, 0.02), (x, 0.1, 0.0), 0.066, 0.062, legc, k=0.04)]
            hard.append((sphere((x, 0.04, 0.13), (0.15, 0.035, 0.18), None, 6), tuple(dark)))
        else:       # (up: the shin folded back along the thigh, the foot hanging under the belly)
            s += [C((sx * 0.17, yb - 0.26, 0.05), (sx * 0.19, yb - 0.74, -0.2), 0.12, 0.068, legc, k=0.07), E((sx * 0.19, yb - 0.76, -0.22), (0.085, 0.09, 0.09), tuple(dark), k=0.03), C((sx * 0.19, yb - 0.74, -0.2), (sx * 0.17, yb - 0.52, 0.3), 0.062, 0.055, legc, k=0.03)]
            hard.append((sphere((sx * 0.17, yb - 0.58, 0.36), (0.075, 0.13, 0.05), None, 6), tuple(dark)))
    return hard


def flamingo(b):
    """A small body high on two long legs, its neck in an S, a bent bill dipped in black. `on`: the leg it stands on in the
    water, the other folded up (owner, 25 Dec: "stand on one leg... a bunch of them"); 0: on both."""
    coat, pale, dark = (np.array(_raw(b[k])) for k in ("coat", "pale", "dark")); ll, yb = 1.62, 2.02; body = _soft(coat, pale, yb - 0.42, yb + 0.2)
    s = [E((0, yb, -0.04), (0.42, 0.42, 0.66), body, rx=-0.12), E((0, yb + 0.02, 0.3), (0.38, 0.4, 0.4), body), E((0, yb + 0.04, -0.62), (0.2, 0.17, 0.4), tuple(dark), rx=0.24, k=0.12)]
    on = b.get("on", 0)
    nk = [np.array(p) for p in ((0, yb + 0.08, 0.46), (0, yb + 0.12, 0.82), (0, yb + 0.38, 1.08), (0, yb + 0.74, 1.04), (0, yb + 1.1, 0.74), (0, yb + 1.44, 0.6), (0, yb + 1.7, 0.74))]
    s += _run(nk, [0.3, 0.2, 0.13, 0.112, 0.106, 0.104, 0.12], tuple(coat), k=0.1)
    hy, hz = yb + 1.78, 0.9; s += [E((0, hy, hz), (0.22, 0.22, 0.26), tuple(coat), head=True), E((0, hy - 0.05, hz + 0.19), (0.13, 0.13, 0.16), tuple(pale), head=True, k=0.07)]
    s += both(E, (0.39, yb + 0.06, -0.12), (0.1, 0.33, 0.58), tuple(coat * 0.94), rx=-0.12, k=0.07, part="wing") + both(E, (0.35, yb - 0.04, -0.52), (0.07, 0.17, 0.32), tuple(dark), rx=0.12, k=0.05, part="wing")
    feet = _flamingo_legs(s, dark, pale, yb, on)
    a, m, e = np.array([0, hy - 0.06, hz + 0.32]), np.array([0, hy - 0.14, hz + 0.52]), np.array([0, hy - 0.4, hz + 0.62]); bill = hx("f4e2d2"); hard = [(tube(a, m, 0.115, 0.095, 8), bill), (sphere(m, (0.095, 0.095, 0.095), None, 6), bill), (cone(m, e, 0.095, 8), INK)]
    return s, hard + feet, fine(res=70, light=58, most=560, gaze=_eye("penguin", (0.17, hy + 0.04, hz + 0.1), (1.0, 0.08, 0.85), 0.62, "e8b83a", coat * 0.9))


SAVANNA = {
    "elephant": (elephant, dict(coat="b9b8c4", pale="cf9fa4", dark="9c98a8", rel=2.0)),
    "giraffe": (giraffe, dict(coat="f2c777", pale="f7dca0", dark="7a4a2a", patch="c4793c", rel=1.6)),
    "zebra": (zebra, dict(coat="fdf4e4", dark="3a302c", low="f0ddba", rel=0.9)),
    "hippo": (hippo, dict(coat="a897a4", pale="e8b8b0", dark="7d6a78", rel=1.7)),
    "ring tailed lemur": (lemur, dict(coat="9c9793", pale="f6f2ea", dark="38363b", rel=0.4)),
    "meerkat": (meerkat, dict(coat="c9a478", pale="f6e6c8", dark="4a3426", rel=0.14)),
    "flamingo": (flamingo, dict(coat="f58c9a", pale="fcc4c0", dark="e0506a", rel=0.6)),
    "flamingo one": (flamingo, dict(coat="f58c9a", pale="fcc4c0", dark="e0506a", on=1, rel=0.6)),   # (as one of the flock in the lake: HourPosts)
}
