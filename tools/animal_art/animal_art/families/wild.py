"""The forest's animals, each built to its own real proportions (owner, 24 Dec: "body proportions are way off. All the big
cats have the same body"): measured by eye against the owner's animal pack and the castle's stone lion, heads a little
bigger than life as all our animals' are. No part of a pack file is used. Their eyes are gaze.py's."""
import math
import numpy as np
from ..anatomy import fine, lit
from ..geometry import cone, hx, loft, sphere, tube
from ..shapes import C, E, both

HOOF, NOSE, LINE = (0.13, 0.1, 0.09), (0.08, 0.06, 0.06), (0.16, 0.1, 0.08)


def _by(test, yes, no):
    """A coat in two colours: `yes` where `test` (of the points) holds."""
    a, b = np.array(yes, float)[None, :], np.array(no, float)[None, :]
    return lambda P: np.where(test(P)[:, None], a, b)


def _run(pts, radii, col, k=0.1, part=None):
    """A bent limb through `pts`, as thick at each as `radii` says (a tail, a neck)."""
    return [C(pts[i], pts[i + 1], radii[i], radii[i + 1], col, k=k, part=part) for i in range(len(pts) - 1)]


def _ringed(pts, a, b, n, tip=None):
    """A tail's colours: `n` rings of `a` and `b` along the line `pts`, its end `tip`."""
    P0 = np.array(pts, float); seg = P0[1:] - P0[:-1]; long = np.linalg.norm(seg, axis=1); run = np.concatenate([[0], np.cumsum(long)]); a, b = np.array(a), np.array(b)

    def col(P):
        best, at = np.full(len(P), 1e9), np.zeros(len(P))
        for i in range(len(seg)):
            t = np.clip((P - P0[i]) @ seg[i] / (long[i] ** 2), 0, 1); d = np.linalg.norm(P - (P0[i] + t[:, None] * seg[i]), axis=1); near = d < best
            best = np.where(near, d, best); at = np.where(near, run[i] + t * long[i], at)
        u = at / run[-1]; out = np.where((np.floor(u * n) % 2 == 0)[:, None], a, b)
        return out if tip is None else np.where((u > 1 - 1.0 / n)[:, None], np.array(tip), out)
    return col


def _paws(lx, zs, r, col, long=1.5):
    """Broad flat paws, a heel under the ankle and a pad before it (their toes are hard parts: _toes)."""
    s = []
    for z in zs:
        s += both(E, (lx, r * 0.62, z + r * 0.5), (r * 1.24, r * 0.7, r * long), col, k=0.06)
    return s


def _toes(lx, zs, r, col, long=1.5, n=6):
    """Three broad toes sunk in the front of each paw, in the paw's own coat, a dark line between each two. (Four pale
    balls read as bare toenails close up: owner, 24 Dec.)"""
    out = []; ink = tuple(np.array(col) * 0.42); col = tuple(np.array(col) * 0.74)      # (hard parts take no shade from the skin's own)
    for z in zs:
        for sx in (-1, 1):
            for x, ahead in ((-0.7, 0.0), (0.0, 0.2), (0.7, 0.0)):
                out.append((sphere((sx * lx + x * r, r * 0.46, z + r * (0.36 + long * 0.7 + ahead)), (r * 0.52, r * 0.52, r * 0.56), None, n), col))
            for x in (-0.36, 0.36):
                f = z + r * (0.36 + long * 0.7 + 0.5); a = sx * lx + x * r
                out.append((tube((a, r * 0.84, f - r * 0.12), (a, r * 0.12, f + r * 0.14), r * 0.06, r * 0.05, 4), ink))
    return out


def _fore(lx, top, z, r, col, foot):
    """A hunter's foreleg: a heavy shoulder, a straight forearm, a wrist that shows."""
    mid = foot + (top - foot) * 0.5
    return (both(C, (lx * 0.94, top, z - 0.06), (lx, mid, z - 0.02), r * 1.95, r * 1.16, col, k=0.16)
            + both(C, (lx, mid, z - 0.02), (lx, foot, z), r * 1.12, r * 0.9, col, k=0.1))


def _hind(lx, top, z, r, col, foot, back=0.2):
    """Its hind leg: a big thigh forward to the knee, back to the hock, straight down."""
    tall = top - foot; knee = (lx * 1.02, foot + tall * 0.58, z + 0.16); hock = (lx, foot + tall * 0.27, z - back)
    return (both(C, (lx * 0.92, top, z), knee, r * 2.3, r * 1.45, col, k=0.16)
            + both(C, knee, hock, r * 1.36, r * 0.86, col, k=0.1) + both(C, hock, (lx, foot, z - back * 0.62), r * 0.88, r * 0.84, col, k=0.08))


# ---------------------------------------------------------------- the big cats
# rx, ry, rz: half the trunk's width, depth and length; legs: from the ground to the belly; head: its size; up, out: where
# the head is held, over the back and before the chest; jaw: how heavy the muzzle; tail: (length, thickness)
CATS = {
    # the biggest and longest: deep in the chest, heavy in the forequarters, low on thick legs, white ruffs on its cheeks
    "tiger": dict(rx=0.71, ry=0.74, rz=1.62, legs=0.98, leg_r=0.26, head=1.48, up=0.26, out=0.48, jaw=1.06, ruff=1.0, hump=0.2, tail=(1.06, 0.15),
                  coat="c45a18", pale="f6ead6", dark="140a06", marks="stripes", iris="c98a1e", nose="d98078", rel=1.675),
    # tall and square, head held high over a deep chest, narrow in the loins
    "lion": dict(rx=0.62, ry=0.7, rz=1.46, legs=1.16, leg_r=0.262, head=1.32, up=0.5, out=0.44, jaw=1.16, tuck=0.64, brawn=1.0, tail=(1.02, 0.1),
                 coat="a8682c", pale="ecd0a0", dark="341a0e", mane="8c4212", mane2="4a220c", tuft=True, iris="b5761c", nose="2a130d", points="6e4526", rel=1.571),
    # lean and level, long legs, a long neck
    "lioness": dict(rx=0.55, ry=0.59, rz=1.34, legs=1.06, leg_r=0.195, head=1.34, up=0.32, out=0.48, jaw=1.0, tuck=0.84, ruff=0.45, tail=(1.0, 0.095),
                    coat="be8442", pale="efdcb8", dark="5e3c22", tuft=True, iris="b5761c", nose="4a2c24", rel=1.366),
    # long, low and slender, a small head, a very long tail
    "leopard": dict(rx=0.48, ry=0.51, rz=1.32, legs=0.84, leg_r=0.17, head=1.24, up=0.26, out=0.42, jaw=0.96, tuck=0.88, ruff=0.5, tail=(1.16, 0.125),
                    coat="c9863a", pale="f5e8cc", dark="24130a", inner="a8682c", marks="rosettes", iris="9aa83a", nose="b8645c", rel=1.364),
    # a leopard's length on heavier shoulders, stalking: its head carried below its back
    "black panther": dict(rx=0.54, ry=0.565, rz=1.4, legs=0.92, leg_r=0.195, head=1.3, up=0.1, out=0.52, jaw=1.06, tuck=0.84, hump=0.16, ruff=0.4, tail=(1.16, 0.12),
                          coat="151318", pale="1d1a20", dark="0c0b0e", iris="e0b81e", nose="3a3236", rel=1.527),
}


def cat(b):
    coat, pale, dark = (np.array(hx(b[k])) for k in ("coat", "pale", "dark")); inner = np.array(hx(b.get("inner", b["coat"])))
    rx, ry, rz, ll, lr, h, jaw = (b[k] for k in ("rx", "ry", "rz", "legs", "leg_r", "head", "jaw")); tuck = b.get("tuck", 0.92); kind = b.get("marks")
    yb = ll + ry * 0.86; hy, hz = yb + ry + b["up"], rz + b["out"]; black = coat.mean() < 0.2
    at = lambda x, y, z: (x * h, hy + y * h, hz + z * h)          # a place on the head, in the head's own size
    marks = []
    if kind == "rosettes":     # dark rings with a warm middle down the back and flanks, plain spots on the legs and brow
        rs = np.random.RandomState(7)
        for row, a in enumerate((0.0, 0.66, 1.24, 1.72)):
            for z in np.linspace(-rz * 0.98, rz * 1.0, 8):
                z += (row % 2) * 0.15 + rs.uniform(-0.04, 0.04)
                for sx in ((-1, 1) if a else (1,)):
                    k = rs.uniform(0.095, 0.118) * (0.8 if row == 3 else 1.0); d = (sx * math.sin(a), math.cos(a), 0.0); q = (d[0] * rx, yb + d[1] * ry, z)
                    marks.append((q, d, (k * 1.2, k), tuple(dark), 0)); marks.append((q, d, (k * 0.62, k * 0.5), tuple(inner), 1))
        for z in (rz * 0.72, -rz * 0.76):
            for y in (0.42, 0.62, 0.84, 1.06):
                marks += [((sx * rx * 0.8, y, z + rs.uniform(-0.07, 0.07)), (sx, 0, 0), (0.05, 0.05), tuple(dark), 0) for sx in (-1, 1)]
        marks += [(at(x, 0.5, zz), (x * 0.6, 1, 0.8), (0.036, 0.036), tuple(dark), 0) for x, zz in ((0, 0.2), (-0.15, 0.24), (0.15, 0.24), (-0.08, 0.36), (0.08, 0.36), (-0.24, 0.1), (0.24, 0.1))]

    bodyc = _by(lambda P: (P[:, 1] < yb - ry * 0.6) & (P[:, 2] < rz * 0.62), pale, coat); legc = tuple(coat)

    def headc(P):
        x, y, z = np.abs(P[:, 0]) / h, (P[:, 1] - hy) / h, (P[:, 2] - hz) / h
        white = (y < -0.2) & (z > -0.1)                                                    # the jaw and the lips
        white |= (y < (0.05 - 0.4 * np.clip(x - 0.34, 0, 1) if kind else -0.3)) & (x > 0.34) & (z > -0.3)      # cheeks
        return np.where(white[:, None], pale, coat)
    # the trunk: a deep chest, a waist, strong quarters
    if b.get("mane"):
        headc = _lion_coat(h, hy, hz, coat, pale); bodyc = tuple(coat * 0.87)
    slim = b.get("brawn")                # (a slim waist: narrower, its belly drawn up)
    s = [E((0, yb + ry * 0.5 * (0.92 - tuck) if slim else yb, 0), (rx * (0.8 if slim else 0.9), ry * tuck, rz), bodyc), E((0, yb - ry * 0.02, rz * 0.56), (rx * 1.04, ry * 1.08, rz * 0.46), bodyc),
         E((0, yb + ry * 0.06, -rz * 0.62), (rx * 0.98, ry * 0.96, rz * 0.4), bodyc)]
    if b.get("hump"):
        s += both(E, (rx * 0.42, yb + ry * 0.86, rz * 0.56), (rx * 0.46, b["hump"] + 0.14, 0.42), bodyc, k=0.18)      # shoulder blades over the back
    neck0, neck1 = np.array([0, yb + ry * 0.3, rz * 0.74]), np.array([0, hy - 0.04 * h, hz - 0.3 * h])
    s += [C(neck0, neck1, ry * 0.92, 0.46 * h, bodyc, k=0.24)]
    if b.get("brawn"):
        s += _brawn(rx, ry, rz, yb, coat, _mane_root(b))
    # the head: a flat brow, cheekbones, a long straight nose into a square muzzle, a chin
    if b.get("mane"):
        s += _lion_head(at, h, headc, pale)
    else:
        # (the brow falls in a step to the nose: one slope from crown to nose looked like an egg from the side)
        s += [E(at(0, 0.02, 0.0), (0.5 * h, 0.44 * h, 0.49 * h), headc, head=True), E(at(0, 0.12, 0.2), (0.38 * h, 0.25 * h, 0.29 * h), headc, head=True, k=0.14),
          C(at(0, 0.06, 0.36), at(0, -0.05, 0.66), 0.205 * h, 0.18 * h, headc, head=True, k=0.1)]
        s += both(E, at(0.33, -0.08, 0.12), (0.23 * h, 0.27 * h, 0.32 * h), headc, head=True, k=0.1)
        s += both(E, at(0.13 * jaw, -0.2, 0.58), (0.205 * h * jaw, 0.175 * h * jaw, 0.22 * h * jaw), headc, head=True, k=0.05)
        s.append(E(at(0, -0.38, 0.5), (0.2 * h * jaw, 0.13 * h, 0.2 * h * jaw), tuple(pale), head=True, k=0.06))
    if b.get("ruff"):          # the fur of its cheeks: a tiger's in long white whiskers, the others' short
        f = b["ruff"]; s += both(E, at(0.43 + 0.02 * f, -0.18, -0.06), (0.15 * h, 0.28 * h, 0.22 * h), headc, head=True, k=0.07)
        for y, dy in ((-0.06, -0.08), (-0.22, -0.15), (-0.37, -0.19)):
            s += both(C, at(0.46, y, -0.06), at(0.46 + (0.2 + y * 0.12) * f, y + dy * (0.5 + 0.5 * f), -0.2), 0.13 * h, 0.03 * h, headc, head=True, k=0.045)
    if not b.get("mane"):      # the fur of its breast, in soft points over the chest
        bib = tuple(pale); y0, z0 = yb + ry * 0.34, rz * 0.96
        for x, dy, dz in ((0.0, -1.0, 0.2), (0.17, -0.8, 0.19), (-0.17, -0.8, 0.19), (0.32, -0.5, 0.13), (-0.32, -0.5, 0.13)):
            s.append(C((x * 0.7, y0, z0), (x, y0 + ry * dy, z0 + dz + 0.08), 0.21, 0.045, bib, k=0.06))
    ex, ey, ez = (0.1, 0.04, 0.12) if b.get("mane") else (0.0, 0.0, 0.0)       # (a lion's stand out of his mane)
    s += both(E, at(0.38 + ex, 0.42 + ey, -0.08 + ez), (0.17 * h, 0.19 * h, 0.09 * h), tuple(dark if kind else coat * 0.8), rz=-0.45, k=0.05, part="ear")
    s += both(E, at(0.375 + ex, 0.4 + ey, 0.0 + ez), (0.11 * h, 0.125 * h, 0.075 * h), tuple(pale * 0.6 + coat * 0.4), rz=-0.45, k=0.02, part="ear")
    lx, zf, zh = rx * 0.66, rz * 0.7, -rz * 0.76
    arm = _by(lambda P: P[:, 1] > yb - ry * 0.3, _mane_root(b), coat) if b.get("mane") else legc
    s += _fore(lx, yb - ry * 0.1, zf, lr, arm, 0.26) + _hind(lx, yb - ry * 0.02, zh, lr, legc, 0.26)
    s += _paws(lx, (zf, zh - 0.12), lr * 1.14, tuple(coat))
    # the tail: down from the rump, then out and up at its end
    tl, tr = b["tail"]; t0 = np.array([0.0, yb + ry * 0.56, -rz * 0.98])
    # (down from the rump, out low behind, then up in a hook at its end, as they carry it)
    pts = [t0] + [t0 + np.array([0.0, y * tl, z * tl]) for y, z in ((-0.34, -0.3), (-0.74, -0.62), (-0.86, -1.04), (-0.62, -1.42), (-0.2, -1.58), (0.16, -1.48))]
    pts = [np.array([p[0], max(p[1], 0.42), p[2]]) for p in pts]; tailc = tuple(coat)
    if kind:
        tailc = _ringed(pts, coat, dark, 13, dark)
    s += _run(pts, [tr * q for q in (1.4, 1.12, 1.0, 1.0, 1.0, 1.02, 0.86)], tailc, k=0.07)
    if b.get("tuft"):
        s.append(E(pts[-1] + np.array([0, 0.12, 0.05]), (tr * 1.7, 0.27 if b.get("mane") else 0.22, tr * 1.7), tuple(dark), rx=0.3, k=0.05))
    if b.get("mane"):
        s += _mane(b, at, h, hy, hz, yb, rx, ry, rz, neck0, neck1)
    nz, nr = (0.93, 0.085) if b.get("mane") else (0.81, 0.08)
    nose = [(sphere(at(0, -0.045, nz), (0.135 * h * jaw, nr * h, 0.07 * h), None, 6), hx(b["nose"]))]
    nose += _toes(lx, (zf, zh - 0.12), lr * 1.14, tuple(coat), n=4 if b.get("mane") else 6)       # (his hair is where the triangles go)
    ink = tuple(dark) if not black else (0.02, 0.02, 0.02)
    mouth = [([at(0, y, 1) for y in (-0.12, -0.18, -0.25)], (0, 0, 1), 0.016 * h, ink)]
    mouth += [([at(sx * x, y, 1) for x, y in ((0.0, -0.25), (0.08, -0.29), (0.17, -0.29), (0.25, -0.24))], (sx * 0.25, 0, 1), 0.016 * h, ink) for sx in (-1, 1)]
    if kind:                   # a white flash over each eye
        mouth += [([at(sx * x, y, 0.4) for x, y in ((0.12, 0.3), (0.19, 0.36), (0.28, 0.375), (0.37, 0.34), (0.43, 0.28))], (sx * 0.4, 0.4, 1), 0.06 * h, tuple(pale), True) for sx in (-1, 1)]
    if not black:              # whisker dots
        marks += [(at(sx * x * jaw, y, 0.72), (sx * 0.7, 0.1, 1), (0.016 * h, 0.016 * h), ink, 0) for sx in (-1, 1) for x, y in ((0.17, -0.13), (0.23, -0.17), (0.17, -0.2))]
    if kind == "stripes":
        mouth += _stripes(at, h, yb, rx, ry, rz, lx, zf, zh, lr, tuple(dark))
    eye = dict(kind="lion", at=at(0.265, 0.13, 0.4), dir=(0.62, 0.1, 1.0), size=h * 1.02, iris=hx(b["iris"]), lid=tuple(coat * 0.72)) if b.get("mane") else dict(kind="cat", at=at(0.24, 0.075, 0.42), dir=(0.5, 0.12, 1.0), size=h * 1.02, iris=hx(b["iris"]), lid=tuple(coat * 0.86))
    return s, nose, fine(res=88, light=70, most=MANED_SKIN if b.get("mane") else 2700 if kind == "stripes" else 2080 if kind == "rosettes" else 2400, spots=marks, spot_sides=8, gaze=eye, strokes=mouth)


def _stripes(at, h, yb, rx, ry, rz, lx, zf, zh, lr, ink):
    """A tiger's stripes, few and clean, each a drawn mark that tapers to both ends (painted into the skin's triangles they
    came out thick and jagged close up: owner, 24 Dec): from the spine down each flank, round the legs, on brow and cheek."""
    out = []; rs = np.random.RandomState(4)
    for i, z in enumerate(np.linspace(-rz * 1.0, rz * 0.62, 9)):
        for sx in (-1, 1):
            lean = rs.uniform(-0.1, 0.1); a0, a1 = (0.04, 1.75) if i % 2 else (0.16, 1.3); a = np.linspace(a0, a1 + rs.uniform(-0.14, 0.14), 8)
            pts = [(sx * math.sin(t) * rx, yb + math.cos(t) * ry, z + lean * t + 0.05 * math.sin(t * 3.0)) for t in a]
            out.append((pts, [(sx * math.sin(t), math.cos(t), 0.0) for t in a], 0.075 if i % 2 else 0.06, ink, True))
    for z, ys in ((zf, (1.12, 0.86, 0.62)), (zh + 0.04, (1.2, 0.94)), (zh - 0.14, (0.6,))):
        for y in ys:
            for sx in (-1, 1):
                g = np.linspace(-1.15, 1.15, 6); out.append(([(sx * (lx + 0.2 * math.cos(t)), y - 0.05 * math.cos(t), z + 0.2 * math.sin(t)) for t in g], [(sx * math.cos(t), 0.0, math.sin(t)) for t in g], 0.046, ink, True))
    for y, w in ((0.5, 0.13), (0.4, 0.19), (0.3, 0.1)):       # the brow
        out.append(([at(x, y - 0.35 * abs(x), 0.3) for x in np.linspace(-w, w, 5)], (0, 0.75, 1), 0.024 * h, ink, True))
    for y in (0.12, -0.06, -0.22):                           # the cheeks
        for sx in (-1, 1):
            out.append(([at(sx * x, y - 0.5 * (x - 0.42), z) for x, z in ((0.38, 0.24), (0.5, 0.1), (0.58, -0.1))], (sx, 0.05, 0.45), 0.026 * h, ink, True))
    return out


MANED_SKIN = 2200       # a lion's skin in triangles: his hair is most of the rest (tools/content_rules.json: 5,600 in all)


def _mane_root(b):
    """The dark a lion's mane shows between its locks."""
    return np.array(hx(b["mane"])) * 0.35 + np.array(hx(b["mane2"])) * 0.65


def _brawn(rx, ry, rz, yb, coat, under):
    """A lion's strength (owner, 27 Dec: "a bit more muscular"): the shoulder, the upper arm, the breast and the thigh as
    masses of their own over a slim waist, each catching a little more light than the coat between them. `under`: the
    mane's, where it lies over the shoulder."""
    c = tuple(np.minimum(1, coat * 1.1)); sh = _by(lambda P: (P[:, 1] > yb - ry * 0.3) & (P[:, 2] > rz * 0.3), under, c)
    return (both(E, (rx * 0.74, yb + ry * 0.06, rz * 0.5), (rx * 0.38, ry * 0.7, 0.36), sh, rx=-0.25, k=0.07)          # shoulder
            + both(E, (rx * 0.84, yb - ry * 0.52, rz * 0.64), (rx * 0.33, ry * 0.46, 0.3), sh, k=0.06)                  # upper arm
            + both(E, (rx * 0.84, yb - ry * 0.22, -rz * 0.6), (rx * 0.46, ry * 0.86, 0.56), c, rx=0.2, k=0.05)         # thigh
            + both(E, (rx * 0.62, yb + ry * 0.34, -rz * 0.02), (rx * 0.34, ry * 0.42, 0.5), c, k=0.08))              # flank


def _lion_coat(h, hy, hz, coat, pale):
    """The colours of his face: his coat, pale round the mouth and on the chin."""
    def headc(P):
        x, y, z = np.abs(P[:, 0]) / h, (P[:, 1] - hy) / h, (P[:, 2] - hz) / h
        white = (y < -0.12 + 0.1 * np.clip((x - 0.1) / 0.2, 0, 1)) & (z > 0.5)              # the lips and the chin
        return np.where(white[:, None], pale, coat)
    return headc


def _lion_head(at, h, headc, pale):
    """A lion's own head (proportions looked at on the owner's carved lion: owner, 27 Dec): long, its nose a broad flat
    bridge running straight from the brow to a deep square muzzle; a heavy brow the eyes sit under; a strong chin."""
    s = [E(at(0, 0.02, 0.02), (0.46 * h, 0.44 * h, 0.46 * h), headc, head=True),
         E(at(0, 0.24, 0.2), (0.34 * h, 0.2 * h, 0.3 * h), headc, head=True, k=0.12),                                 # brow
         C(at(0, 0.17, 0.32), at(0, 0.0, 0.78), 0.2 * h, 0.17 * h, headc, head=True, k=0.08),                         # bridge
         E(at(0, -0.34, 0.6), (0.19 * h, 0.12 * h, 0.2 * h), tuple(pale), head=True, k=0.06)]                          # chin
    s.append(C(at(0, -0.24, 0.05), at(0, -0.3, 0.52), 0.24 * h, 0.17 * h, headc, head=True, k=0.06))                   # jaw
    s += both(C, at(0.09, 0.14, 0.34), at(0.09, -0.01, 0.76), 0.13 * h, 0.13 * h, headc, head=True, k=0.05)            # its two edges
    s += both(E, at(0.24, 0.25, 0.36), (0.14 * h, 0.06 * h, 0.1 * h), headc, rz=-0.2, head=True, k=0.05)               # over the eyes
    s += both(E, at(0.32, -0.12, 0.14), (0.2 * h, 0.25 * h, 0.3 * h), headc, head=True, k=0.1)                         # cheeks
    s += both(E, at(0.14, -0.2, 0.68), (0.205 * h, 0.18 * h, 0.235 * h), headc, head=True, k=0.045)                    # muzzle
    return s


def _mane(b, at, h, hy, hz, yb, rx, ry, rz, neck0, neck1):
    """What a lion's hair grows from (locks.tresses grows it): a soft ring round the face and a fall down the neck, over the
    shoulders and between the forelegs, dark, for it is what shows between the hair. (Shaped whole, its locks read as a
    hood on 24 Dec and as a clump on 27 Dec: "mane does not look hairy".)"""
    m1 = np.array(hx(b["mane"])); dark = tuple(_mane_root(b))
    return [E(at(0, 0.04, -0.2), (0.7 * h, 0.7 * h, 0.34 * h), tuple(m1), k=0.06, part="mane"),
            C(at(0, -0.4, 0.0), (0, yb + ry * 0.4, rz * 1.02), 0.34 * h, 0.4, dark, k=0.1, part="mane"),                               # under the chin
            C(at(0, 0.02, -0.42), (0, yb + ry * 0.55, rz * 0.46), 0.62 * h, 0.54, dark, k=0.16, part="mane"),
            E((0, yb + ry * 0.3, rz * 0.74), (rx * 1.2, ry * 0.84, 0.5), dark, k=0.12, part="mane"),
            C((0, yb + ry * 0.4, rz * 0.98), (0, yb - ry * 0.5, rz * 0.96), 0.5, 0.26, dark, k=0.12, part="mane")]


# ---------------------------------------------------------------- fox and wolf
CANIDS = {
    # light and narrow, thin black legs, a fine pointed face, huge ears and a brush nearly as long as itself
    "fox": dict(rx=0.46, ry=0.47, rz=0.92, legs=0.8, leg_r=0.125, head=1.1, up=0.24, out=0.3, wide=0.92, muzzle=0.62, slim=0.9, ear=0.52, tail=(1.2, 0.31),
                coat="c25420", pale="f6ecdc", dark="3a2a26", tip="fbf4e8", iris="d08a12", eye="fox", rel=0.572),
    # tall, a deep narrow chest, a thick maned neck, a broad head, the tail hanging
    "wolf": dict(rx=0.6, ry=0.66, rz=1.16, legs=1.08, leg_r=0.18, head=1.26, up=0.28, out=0.36, wide=1.0, muzzle=0.62, slim=1.08, ear=0.36, tail=(0.96, 0.23), ruff=1.0,
                 coat="5f574b", pale="eadfcb", dark="211b14", tip="211b14", iris="d9a02a", eye="wolf", rel=0.644),
}


def canid(b):
    coat, pale, dark, tip = (np.array(hx(b[k])) for k in ("coat", "pale", "dark", "tip")); wolf = bool(b.get("ruff"))
    rx, ry, rz, ll, lr, h = (b[k] for k in ("rx", "ry", "rz", "legs", "leg_r", "head")); w, mz, slim = b["wide"], b["muzzle"], b["slim"]
    yb = ll + ry * 0.86; hy, hz = yb + ry + b["up"], rz + b["out"]; at = lambda x, y, z: (x * h, hy + y * h, hz + z * h)
    if wolf:
        bodyc = lambda P: np.where((P[:, 1] > yb + ry * 0.42)[:, None], dark * 0.6 + coat * 0.4, np.where((P[:, 1] < yb - ry * 0.45)[:, None], pale, coat))
        paw = tuple(coat * 0.35 + pale * 0.65); legc = _by(lambda P: P[:, 1] < ll * 0.78, paw, coat)
    else:
        bodyc = _by(lambda P: P[:, 1] < yb - ry * 0.7, pale, coat); legc = _by(lambda P: P[:, 1] < ll * 0.74, dark, coat); paw = tuple(dark)

    def headc(P):
        x, y, z = np.abs(P[:, 0]) / h, (P[:, 1] - hy) / h, (P[:, 2] - hz) / h
        white = (y < -0.06 - 0.17 * np.clip(z, 0, 1)) & (z > -0.3)
        out = np.where(white[:, None], pale, coat)
        if wolf:
            out = np.where(((y > 0.1) & (x < 0.2 + 0.4 * (y - 0.1)) & (z < 0.62))[:, None], dark * 0.45 + coat * 0.55, out)
            out = np.where(((np.hypot((x - 0.2) / 0.1, (y - 0.21) / 0.06) < 1) & (z > 0.1))[:, None], pale, out)
        return out
    s = [E((0, yb, 0), (rx * 0.9, ry * 0.84, rz), bodyc), E((0, yb - ry * 0.06, rz * 0.56), (rx * 1.02, ry * 1.12, rz * 0.46), bodyc),
         E((0, yb + ry * 0.06, -rz * 0.62), (rx * 0.96, ry * 0.88, rz * 0.4), bodyc),
         C((0, yb + ry * 0.26, rz * 0.76), at(0, -0.06, -0.24), ry * 0.92, 0.36 * h, tuple(coat), k=0.2)]
    s += [E(at(0, 0, 0), (0.41 * h * w, 0.38 * h, 0.42 * h), headc, head=True),
          C(at(0, 0.0, 0.26), at(0, -0.13, 0.34 + mz * 0.6), 0.25 * h * slim, 0.15 * h * slim, headc, head=True, k=0.14)]
    s += both(E, at(0.27 * w, -0.12, -0.04), (0.2 * h, 0.25 * h, 0.27 * h), headc, head=True, k=0.1)
    s += both(E, at(0.4 * w, -0.2, -0.16), (0.1 * h, 0.23 * h, 0.17 * h), tuple(pale) if not wolf else headc, rz=0.35, head=True, k=0.06)     # cheek fur
    eh = b["ear"]; e0 = np.array(at(0.24 * w, 0.3, -0.12)); e1 = e0 + h * np.array([0.13, eh, -0.02])
    s += both(C, e0, e1, 0.17 * h, 0.03, _by(lambda P: P[:, 1] > e0[1] + eh * h * 0.45, dark, coat), k=0.06, part="ear")
    s += both(C, e0 + [0.0, 0.05, 0.08], e1 + [-0.02, -0.14 * h, 0.05], 0.1 * h, 0.02, tuple(pale), k=0.02, part="ear")
    lx, zf, zh = rx * 0.66, rz * 0.74, -rz * 0.76
    s += _fore(lx, yb - ry * 0.1, zf, lr, legc, 0.2) + _hind(lx, yb - ry * 0.02, zh, lr, legc, 0.2, back=0.18)
    s += _paws(lx, (zf, zh - 0.11), lr * 1.2, paw)
    s += [E((0, yb + ry * 0.02, rz * 1.0), (rx * 0.62, ry * 0.86, 0.24), tuple(pale), k=0.12), E(at(0, -0.5, -0.12), (0.27 * h, 0.4 * h, 0.24 * h), tuple(pale), k=0.12)]     # a white throat and breast
    if wolf:
        s.append(E((0, yb + ry * 0.66, rz * 0.8), (rx * 1.04, ry * 0.92, 0.5), bodyc, k=0.18))
    tl, fat = b["tail"]; t0 = np.array([0.0, yb + ry * 0.46, -rz * 0.96])
    way = ((0, 0), (-0.16, -0.3), (-0.42, -0.62), (-0.68, -0.92), (-0.8, -1.2)) if not wolf else ((0, 0), (-0.26, -0.2), (-0.62, -0.32), (-0.96, -0.42), (-1.2, -0.56))
    pts = [t0 + np.array([0, y, z]) * tl for y, z in way]; along = pts[4] - pts[0]; along /= np.linalg.norm(along); cut = (pts[3] - pts[0]) @ along + 0.02
    s += _run(pts, [fat * 0.5, fat * 0.86, fat * 1.12, fat * 0.98, fat * 0.22], _by(lambda P: (P - pts[0]) @ along > cut, tip, coat), k=0.1)
    end = at(0, -0.13, 0.34 + mz * 0.6); nose = [(sphere((0, end[1] + 0.05 * h, end[2] + 0.11 * h * slim), (0.075 * h, 0.058 * h, 0.06 * h), None, 6), NOSE)]
    nose += _toes(lx, (zf, zh - 0.11), lr * 1.2, tuple(paw))
    mouth = [([at(sx * x, y, z) for x, y, z in ((0.03, -0.2, 0.74), (0.09, -0.22, 0.6), (0.16, -0.2, 0.45), (0.22, -0.15, 0.32))], (sx, -0.25, 0.35), 0.012 * h, LINE) for sx in (-1, 1)]
    eye = dict(kind=b["eye"], at=at(0.17 * w, 0.075, 0.26), dir=(0.72, 0.26, 1.0), size=h, iris=hx(b["iris"]), lid=tuple(coat * 0.86))
    return s, nose, fine(res=60, light=50, most=1300, gaze=eye, strokes=mouth)


# ---------------------------------------------------------------- deer and moose
DEER = {
    "stag": dict(rx=0.56, ry=0.59, rz=1.04, legs=1.2, leg_r=0.135, neck=(0.46, 0.31), up=0.54, out=0.42, head=1.24, ear=0.34, antlers=1.0,
                 coat="7f4722", pale="f0e2c8", dark="5c3a22", rel=0.687),
    "doe": dict(rx=0.52, ry=0.54, rz=0.96, legs=1.14, leg_r=0.125, neck=(0.41, 0.28), up=0.58, out=0.36, head=1.18, ear=0.38,
                coat="8f552a", pale="f0e2c8", dark="6a4426", rel=0.541),
    "spotted stag": dict(rx=0.56, ry=0.59, rz=1.04, legs=1.2, leg_r=0.135, neck=(0.46, 0.31), up=0.54, out=0.42, head=1.24, ear=0.34, antlers=1.0,
                         coat="9a5524", pale="f6ead2", dark="643c20", spots=5, rel=0.688),
    "spotted doe": dict(rx=0.52, ry=0.54, rz=0.96, legs=1.14, leg_r=0.125, neck=(0.41, 0.28), up=0.58, out=0.36, head=1.18, ear=0.38,
                        coat="a3602b", pale="f6ead2", dark="6a4224", spots=8, rel=0.541),
    "fawn": dict(rx=0.42, ry=0.42, rz=0.62, legs=0.96, leg_r=0.11, neck=(0.31, 0.24), up=0.36, out=0.24, head=1.04, ear=0.36, short=0.8,
                 coat="b1733c", pale="f6ead2", dark="6a4426", spots=3, rel=0.211),
}


def _antlers(st, sx, k, col):
    """A stag's, as hard parts (so thin a soft shape breaks up on the phone's mesh): a beam that sweeps back, out and
    forward again, its points rising from it."""
    p = [st + k * np.array([sx * a, b, c]) for a, b, c in ((-0.03, -0.1, 0.0), (0.2, 0.3, -0.24), (0.52, 0.66, -0.3), (0.72, 1.02, -0.06), (0.68, 1.26, 0.3))]
    rad = [0.085, 0.075, 0.066, 0.055, 0.02]; out = []
    for i in range(4):
        out.append((tube(p[i], p[i + 1], rad[i], rad[i + 1], 6), col))
        if i:
            out.append((sphere(p[i], (rad[i] * 1.02,) * 3, None, 3), col))
    for a, to in ((p[0] + (p[1] - p[0]) * 0.45, (0.08, 0.2, 0.42)), (p[1], (-0.02, 0.5, 0.2)), (p[2], (-0.04, 0.54, 0.16)), (p[3], (0.2, 0.36, -0.2))):
        out.append((cone(a, a + k * np.array([sx * to[0], to[1], to[2]]), 0.058, 6), col))
    return out


def deer(b):
    coat, pale, dark = (np.array(hx(b[k])) for k in ("coat", "pale", "dark")); rx, ry, rz, ll, lr, h = (b[k] for k in ("rx", "ry", "rz", "legs", "leg_r", "head"))
    yb = ll + ry * 0.86; hy, hz = yb + ry + b["up"], rz + b["out"]; sh = b.get("short", 1.0); at = lambda x, y, z: (x * h, hy + y * h, hz + z * h * sh)
    spots = []
    if b.get("spots"):     # rows of soft white spots along the back and flanks
        rs = np.random.RandomState(b["spots"])
        for row, a in enumerate((0.26, 0.78, 1.26)):
            for z in np.linspace(-rz * 0.98, rz * 0.84, 6 if rz > 0.8 else 5):
                z += (row % 2) * 0.13 + rs.uniform(-0.04, 0.04)
                for sx in (-1, 1):
                    k = 0.078 * rs.uniform(0.8, 1.15); d = (sx * math.sin(a), math.cos(a), 0.0); spots.append(((d[0] * rx, yb + d[1] * ry, z), d, (k * 1.25, k), tuple(pale), 0))

    def bodyc(P):
        low = P[:, 1] < yb - ry * 0.62; rump = (P[:, 2] < -rz * 0.94) & (np.abs(P[:, 0]) < rx * 0.6) & (P[:, 1] < yb + ry * 0.55)
        return np.where((low | rump)[:, None], pale, coat)
    n0, n1 = np.array([0, yb + ry * 0.26, rz * 0.8]), np.array(at(0, -0.06, -0.16)); r0, r1 = b["neck"]; run = n1 - n0; long = np.linalg.norm(run)
    neckc = _by(lambda P: ((P[:, 2] - n0[2]) * run[1] - (P[:, 1] - n0[1]) * run[2]) / long > (r0 + r1) * 0.37, pale, coat)

    def headc(P):
        x, y, z = np.abs(P[:, 0]) / h, (P[:, 1] - hy) / h, (P[:, 2] - hz) / (h * sh)
        white = (y < -0.2 - 0.2 * np.clip(z, 0, 1)) | ((z > 0.56) & (y < -0.1))
        return np.where(white[:, None], pale, coat)
    s = [E((0, yb, 0), (rx * 0.94, ry * 0.92, rz), bodyc), E((0, yb - ry * 0.02, rz * 0.58), (rx, ry * 1.06, rz * 0.44), bodyc),
         E((0, yb + ry * 0.05, -rz * 0.62), (rx * 1.02, ry * 0.98, rz * 0.4), bodyc), C(n0, n1, r0, r1, neckc, k=0.22)]
    s += [E(at(0, 0, 0), (0.33 * h, 0.34 * h, 0.36 * h), headc, head=True, rx=0.3),
          C(at(0, -0.03, 0.18), at(0, -0.22, 0.6), 0.25 * h, 0.155 * h, headc, head=True, k=0.12)]
    s += both(E, at(0.15, -0.13, 0.1), (0.15 * h, 0.2 * h, 0.24 * h), headc, head=True, k=0.08)
    lx, zf, zh = rx * 0.62, rz * 0.76, -rz * 0.78; low = ll * 0.46
    s += both(C, (lx, yb - ry * 0.1, zf - 0.04), (lx, low + 0.14, zf), lr * 2.6, lr * 1.12, tuple(coat), k=0.14) + both(E, (lx, low + 0.1, zf + 0.01), (lr * 1.14, lr * 1.4, lr * 1.2), tuple(coat), k=0.05)
    s += both(C, (lx, low + 0.1, zf), (lx, 0.2, zf), lr * 0.92, lr * 0.84, tuple(coat), k=0.06)
    s += both(C, (lx * 0.96, yb, zh), (lx, ll * 0.66, zh + 0.08), lr * 3.4, lr * 1.7, tuple(coat), k=0.16) + both(C, (lx, ll * 0.66, zh + 0.08), (lx, low + 0.06, zh - 0.17), lr * 1.6, lr * 0.98, tuple(coat), k=0.08)
    s += both(C, (lx, low + 0.06, zh - 0.17), (lx, 0.2, zh - 0.1), lr * 0.94, lr * 0.84, tuple(coat), k=0.06)
    for z in (zf, zh - 0.1):
        s += both(C, (lx, 0.17, z + 0.02), (lx, 0.06, z + 0.07), lr * 1.0, lr * 1.2, HOOF, k=0.03)
    el = b["ear"] * h; e = np.array(at(0.2, 0.24, -0.2))
    s += both(E, e + [el * 0.72, el * 0.4, 0], (el, 0.085 * h, 0.17 * h), tuple(coat * 0.86), rz=0.5, k=0.05, part="ear")
    s += both(E, e + [el * 0.74, el * 0.4, 0.07 * h], (el * 0.72, 0.055 * h, 0.11 * h), tuple(pale), rz=0.5, k=0.02, part="ear")
    t0 = np.array([0.0, yb + ry * 0.62, -rz * 0.98]); s.append(C(t0, t0 + [0, -0.32, -0.16], 0.1, 0.075, tuple(dark * 0.5 + coat * 0.5), k=0.06))
    tip = at(0, -0.18, 0.63); hard = [(sphere((0, tip[1], tip[2] + 0.1 * h), (0.105 * h, 0.075 * h, 0.075 * h), None, 6), NOSE)]
    if b.get("antlers"):
        for sx in (-1, 1):
            hard += _antlers(np.array(at(sx * 0.13, 0.28, -0.08)), sx, b["antlers"], hx("6b472a"))
    mouth = [([at(sx * 0.1, y, z) for y, z in ((-0.33, 0.66), (-0.32, 0.54), (-0.28, 0.42))], (sx, -0.2, 0.2), 0.011 * h, LINE) for sx in (-1, 1)]
    eye = dict(kind="deer", at=at(0.29, 0.06, 0.16), dir=(1.0, 0.2, 0.42), size=h * (0.92 if sh == 1.0 else 1.1), iris=hx("5a3218"), lid=tuple(coat * 0.86), ring=tuple(np.minimum(1, coat * 0.45 + pale * 0.55)))
    return s, hard, fine(res=62, light=54, most=1300, spots=spots, gaze=eye, strokes=mouth)


MOOSE = {"moose": dict(coat="432b1e", pale="a08464", dark="38241a", rel=1.272)}


def moose(b):
    """High in the shoulder and sloping to the rump, on long pale legs, a long face that ends in an overhanging nose."""
    coat, pale, dark = (np.array(hx(b[k])) for k in ("coat", "pale", "dark")); rx, ry, rz, ll, lr, h = 0.74, 0.8, 1.2, 1.26, 0.19, 1.3
    yb = ll + ry * 0.86; hy, hz = yb + ry * 0.86, rz + 0.58; at = lambda x, y, z: (x * h, hy + y * h, hz + z * h); body = tuple(coat)
    legc = _by(lambda P: P[:, 1] < ll * 0.72, pale, coat)
    s = [E((0, yb, 0), (rx * 0.96, ry * 0.92, rz), body), E((0, yb + ry * 0.1, rz * 0.54), (rx * 1.04, ry * 1.12, rz * 0.46), body),
         E((0, yb - ry * 0.04, -rz * 0.62), (rx * 0.96, ry * 0.88, rz * 0.4), body), E((0, yb + ry * 1.02, rz * 0.5), (rx * 0.5, 0.36, rz * 0.36), body, k=0.26),
         C((0, yb + ry * 0.32, rz * 0.74), at(0, -0.02, -0.2), ry * 0.86, 0.36 * h, body, k=0.24)]
    s += [E(at(0, 0, 0), (0.37 * h, 0.38 * h, 0.42 * h), body, head=True, rx=0.4), C(at(0, -0.06, 0.24), at(0, -0.3, 0.52), 0.32 * h, 0.27 * h, body, head=True, k=0.16),
          E(at(0, -0.32, 0.62), (0.3 * h, 0.27 * h, 0.26 * h), tuple(dark), head=True, rx=0.5, k=0.1), E(at(0, -0.5, 0.5), (0.2 * h, 0.13 * h, 0.2 * h), tuple(dark), head=True, rx=0.4, k=0.06)]
    lx, zf, zh = rx * 0.62, rz * 0.72, -rz * 0.78; low = ll * 0.46
    s += both(C, (lx, yb - ry * 0.1, zf - 0.04), (lx, low + 0.16, zf), lr * 2.5, lr * 1.16, body, k=0.16) + both(E, (lx, low + 0.1, zf + 0.02), (lr * 1.16, lr * 1.4, lr * 1.2), legc, k=0.05)
    s += both(C, (lx, low + 0.1, zf), (lx, 0.26, zf), lr * 0.96, lr * 0.86, legc, k=0.07)
    s += both(C, (lx * 0.96, yb, zh), (lx, ll * 0.66, zh + 0.1), lr * 2.7, lr * 1.5, body, k=0.18) + both(C, (lx, ll * 0.66, zh + 0.1), (lx, low + 0.06, zh - 0.2), lr * 1.6, lr * 1.0, legc, k=0.1)
    s += both(C, (lx, low + 0.06, zh - 0.2), (lx, 0.26, zh - 0.12), lr * 0.96, lr * 0.88, legc, k=0.07)
    for z in (zf, zh - 0.12):
        s += both(C, (lx, 0.22, z + 0.02), (lx, 0.08, z + 0.09), lr * 1.0, lr * 1.22, HOOF, k=0.03)
    e = np.array(at(0.26, 0.28, -0.26)); s += both(E, e + [0.24, 0.16, 0], (0.34, 0.09, 0.16), tuple(coat * 0.8), rz=0.55, k=0.05, part="ear")
    t0 = np.array([0.0, yb + ry * 0.3, -rz * 0.94])
    s += _run([t0, t0 + [0, -0.02, -0.42], t0 + [0, -0.66, -0.7]], [0.17, 0.17, 0.12], tuple(coat * 0.5 + dark * 0.5), k=0.05)
    c = np.array(at(0, -0.4, 0.1)); s.append(C(c, c + [0, -0.36, -0.04], 0.13, 0.05, tuple(dark), k=0.08))                    # the bell under its chin
    hard = []; col = hx("b08a55")
    for sx in (-1, 1):       # broad blades held out level to each side, dished, points along the front and outer edge
        st = np.array(at(sx * 0.2, 0.28, -0.06)); lean = np.array([sx * 0.95, 0.31, 0.0]); n = np.array([-sx * 0.31, 0.95, 0.0]); f = np.array([0.0, 0.0, 1.0])
        c = st + lean * 0.98 - f * 0.16 + n * 0.08
        hard += [(tube(st - lean * 0.1, st + lean * 0.56, 0.1, 0.1, 7), col), (sphere(c, (0.7, 0.075, 0.46), np.stack([lean, n, f]), 7), col)]
        for g, far in ((-0.35, 0.3), (0.12, 0.34), (0.6, 0.36), (1.15, 0.36), (1.75, 0.4), (2.4, 0.44)):
            d = lean * math.cos(g) * 0.7 + f * math.sin(g) * 0.46; a = c + d * 0.78; w = d / np.linalg.norm(d)
            hard.append((cone(a, a + (w * 0.86 + n * 0.52) * far, 0.15, 6), col))
    eye = dict(kind="deer", at=at(0.34, 0.06, 0.14), dir=(1.0, 0.24, 0.42), size=h * 0.84, iris=hx("4a2a16"), lid=tuple(coat * 0.86), ring=tuple(np.minimum(1, coat * 1.7)))
    mouth = [([at(sx * 0.2, y, z) for y, z in ((-0.45, 0.78), (-0.47, 0.62), (-0.42, 0.46))], (sx, -0.1, 0.15), 0.014 * h, (0.06, 0.03, 0.02)) for sx in (-1, 1)]
    mouth += [([at(sx * 0.13, y, 0.9) for y in (-0.24, -0.3)], (sx * 0.5, 0.1, 1), 0.035 * h, (0.06, 0.03, 0.02)) for sx in (-1, 1)]      # its nostrils
    return s, hard, fine(res=62, light=54, most=1300, gaze=eye, strokes=mouth)


# ---------------------------------------------------------------- raccoon, bear, squirrel, owl
RACCOONS = {"raccoon": dict(coat="57504a", pale="f2ebdf", dark="0f0b09", rel=0.447)}


def raccoon(b):
    """Round-backed, higher behind than before, on short legs, a wide face that comes to a point."""
    coat, pale, dark = (np.array(hx(b[k])) for k in ("coat", "pale", "dark")); rx, ry, rz, ll, lr, h = 0.54, 0.56, 0.88, 0.54, 0.135, 1.24
    yb = ll + ry * 0.86; hy, hz = yb + ry * 0.66, rz + 0.3; at = lambda x, y, z: (x * h, hy + y * h, hz + z * h)

    def headc(P):      # white brows and muzzle, a black mask across the eyes, a dark line down the nose
        x, y, z = np.abs(P[:, 0]) / h, (P[:, 1] - hy) / h, (P[:, 2] - hz) / h
        mask = (y < 0.15 - 0.1 * x) & (y > -0.17 - 0.34 * x) & (x > 0.07) & (z > -0.2) & (z < 0.56)
        out = np.where((y > 0.27)[:, None], coat, pale); out = np.where(((x < 0.055) & (y > -0.12 - 0.2 * z) & (y < 0.3))[:, None], coat * 0.5, out)
        return np.where(mask[:, None], dark, out)
    bodyc = _by(lambda P: P[:, 1] < yb - ry * 0.55, pale * 0.4 + coat * 0.6, coat); legc = tuple(coat * 0.8)
    s = [E((0, yb, 0), (rx * 0.96, ry * 0.94, rz), bodyc), E((0, yb + ry * 0.16, -rz * 0.42), (rx * 1.1, ry * 1.12, rz * 0.6), bodyc), E((0, yb - ry * 0.05, rz * 0.56), (rx * 0.92, ry * 0.92, rz * 0.44), bodyc),
         C((0, yb + ry * 0.1, rz * 0.74), at(0, -0.04, -0.2), 0.44, 0.38 * h, tuple(coat), k=0.18), E(at(0, 0, 0), (0.47 * h, 0.38 * h, 0.38 * h), headc, head=True),
         C(at(0, -0.06, 0.24), at(0, -0.15, 0.62), 0.2 * h, 0.1 * h, headc, head=True, k=0.12)]
    s += both(E, at(0.36, -0.1, -0.06), (0.17 * h, 0.24 * h, 0.22 * h), headc, head=True, k=0.08)
    lx, zf, zh = rx * 0.66, rz * 0.7, -rz * 0.68
    s += _fore(lx, yb - ry * 0.1, zf, lr, legc, 0.16) + _hind(lx, yb, zh, lr, legc, 0.16, back=0.12) + _paws(lx, (zf, zh - 0.07), lr * 1.15, tuple(dark), long=1.8)
    s += both(E, at(0.33, 0.35, -0.08), (0.14 * h, 0.16 * h, 0.07 * h), tuple(pale), rz=-0.4, k=0.04, part="ear") + both(E, at(0.33, 0.33, -0.03), (0.085 * h, 0.1 * h, 0.06 * h), tuple(dark), rz=-0.4, k=0.02, part="ear")
    t0 = np.array([0.0, yb + ry * 0.4, -rz * 0.94]); pts = [t0, t0 + [0, -0.2, -0.4], t0 + [0, -0.36, -0.84], t0 + [0, -0.4, -1.26], t0 + [0, -0.3, -1.6]]; back = t0[2]
    rings = lambda P: np.where(((((back - P[:, 2] + 0.12 * (P[:, 1] - t0[1])) / 0.36 % 1.0) > 0.52) | (P[:, 2] < back - 1.44))[:, None], dark, pale * 0.35 + coat * 0.65)
    s += _run(pts, [0.15, 0.23, 0.25, 0.22, 0.09], rings, k=0.1)
    end = at(0, -0.12, 0.72); eye = dict(kind="bead", at=at(0.2, 0.01, 0.3), dir=(0.62, 0.16, 1.0), size=h * 0.78, iris=hx("6a4020"), lid=tuple(dark), ring=(0.42, 0.4, 0.4))
    return s, [(sphere(end, (0.075 * h, 0.06 * h, 0.06 * h), None, 6), NOSE)] + _toes(lx, (zf, zh - 0.07), lr * 1.15, tuple(dark), long=1.8), fine(res=60, light=50, most=1700, gaze=eye)


BEARS = {"brown bear": dict(coat="54301a", pale="a3794a", dark="371e11", rel=1.317)}


def bear(b):
    """Massive, a hump over the shoulders, low on thick legs, small eyes and ears on a broad head carried low."""
    coat, pale, dark = (np.array(hx(b[k])) for k in ("coat", "pale", "dark")); rx, ry, rz, ll, lr, h = 0.79, 0.82, 1.54, 0.86, 0.265, 1.36
    yb = ll + ry * 0.84; hy, hz = yb + ry * 0.7, rz + 0.5; at = lambda x, y, z: (x * h, hy + y * h, hz + z * h); body = tuple(coat)
    legc = _by(lambda P: P[:, 1] < ll * 0.62, coat * 0.5 + dark * 0.5, coat); headc = _by(lambda P: (P[:, 2] > hz + 0.42 * h) & (P[:, 1] < hy + 0.02 * h), pale, coat)
    s = [E((0, yb, 0), (rx * 0.98, ry * 0.98, rz), body), E((0, yb + ry * 0.08, rz * 0.54), (rx * 1.0, ry * 1.08, rz * 0.46), body), E((0, yb + ry * 0.02, -rz * 0.58), (rx * 1.06, ry * 1.0, rz * 0.46), body),
         E((0, yb + ry * 0.98, rz * 0.5), (rx * 0.56, 0.3, rz * 0.34), body, k=0.24), C((0, yb + ry * 0.2, rz * 0.76), at(0, -0.02, -0.24), ry * 0.92, 0.5 * h, body, k=0.24)]
    s += [E(at(0, 0, 0), (0.52 * h, 0.46 * h, 0.48 * h), headc, head=True), E(at(0, 0.14, 0.2), (0.38 * h, 0.27 * h, 0.3 * h), headc, head=True, k=0.12),
          C(at(0, -0.08, 0.36), at(0, -0.15, 0.78), 0.25 * h, 0.17 * h, headc, head=True, k=0.1), E(at(0, -0.29, 0.62), (0.15 * h, 0.09 * h, 0.2 * h), tuple(pale), head=True, k=0.05)]
    s += both(E, at(0.33, -0.1, 0.0), (0.24 * h, 0.3 * h, 0.32 * h), body, head=True, k=0.1)
    s += both(E, at(0.38, 0.4, -0.16), (0.15 * h, 0.15 * h, 0.08 * h), body, rz=-0.45, k=0.05, part="ear") + both(E, at(0.375, 0.385, -0.1), (0.085 * h, 0.085 * h, 0.06 * h), tuple(dark), rz=-0.45, k=0.02, part="ear")
    lx, zf, zh = rx * 0.64, rz * 0.66, -rz * 0.7
    s += _fore(lx, yb - ry * 0.1, zf, lr, legc, 0.24) + _hind(lx, yb, zh, lr, legc, 0.24, back=0.1) + _paws(lx, (zf, zh - 0.06), lr * 1.1, tuple(coat * 0.5 + dark * 0.5), long=1.7)
    s.append(E((0, yb + ry * 0.42, -rz * 1.02), (0.13, 0.13, 0.12), body, k=0.06))
    mouth = [([at(sx * x, y, z) for x, y, z in ((0.02, -0.24, 0.96), (0.1, -0.27, 0.8), (0.18, -0.25, 0.6))], (sx, -0.1, 0.6), 0.013 * h, (0.1, 0.05, 0.03)) for sx in (-1, 1)]
    eye = dict(kind="bear", at=at(0.2, 0.08, 0.4), dir=(0.52, 0.14, 1.0), size=h * 0.96, iris=hx("7a4a20"), lid=tuple(coat * 0.86))
    hard = [(sphere(at(0, -0.09, 0.94), (0.115 * h, 0.08 * h, 0.075 * h), None, 6), NOSE)] + _toes(lx, (zf, zh - 0.06), lr * 1.1, tuple(coat * 0.5 + dark * 0.5), long=1.7)
    return s, hard, fine(res=56, light=46, most=1300, gaze=eye, strokes=mouth)


SQUIRRELS = {"squirrel": dict(coat="a05020", pale="f4e6cc", dark="743c1c", rel=0.085)}


def squirrel(b):
    """Sitting up with its hands to its chest, its tail in an S behind it."""
    coat, pale, dark = (np.array(hx(b[k])) for k in ("coat", "pale", "dark"))
    s = [E((0, 0.86, -0.1), (0.54, 0.7, 0.62), _by(lambda P: (P[:, 2] > 0.2) & (np.abs(P[:, 0]) < 0.34), pale, coat)),
         E((0, 1.36, 0.12), (0.4, 0.54, 0.4), _by(lambda P: (P[:, 2] > 0.3) & (np.abs(P[:, 0]) < 0.28), pale, coat))]
    hy, hz = 2.02, 0.4; facec = _by(lambda P: P[:, 1] < hy - 0.15 - (P[:, 2] - hz) * 0.12, pale, coat)
    s += [E((0, hy, hz), (0.4, 0.39, 0.46), facec, head=True), C((0, hy - 0.08, hz + 0.28), (0, hy - 0.16, hz + 0.56), 0.21, 0.12, facec, head=True, k=0.1)]
    s += both(E, (0.24, hy - 0.16, hz + 0.12), (0.18, 0.19, 0.24), facec, head=True, k=0.08)
    s += both(C, (0.22, hy + 0.28, hz - 0.12), (0.29, hy + 0.68, hz - 0.16), 0.13, 0.04, _by(lambda P: P[:, 1] > hy + 0.52, dark, coat), k=0.06, part="ear")
    s += both(E, (0.42, 0.56, 0.1), (0.25, 0.42, 0.46), tuple(coat), k=0.1) + both(E, (0.34, 0.12, 0.42), (0.15, 0.12, 0.28), tuple(dark), k=0.07)
    s += both(C, (0.33, 1.42, 0.26), (0.3, 1.18, 0.56), 0.13, 0.095, tuple(coat), k=0.07) + both(C, (0.3, 1.18, 0.56), (0.1, 1.3, 0.72), 0.09, 0.08, tuple(dark), k=0.05)
    pts = [np.array(p) for p in ((0, 0.4, -0.6), (0, 0.74, -1.12), (0, 1.38, -1.22), (0, 1.98, -1.02), (0, 2.42, -1.12), (0, 2.5, -1.44))]
    s += _run(pts, [0.2, 0.36, 0.43, 0.4, 0.29, 0.1], _by(lambda P: P[:, 2] < -1.32, coat * 0.55 + pale * 0.45, coat), k=0.12)
    eye = dict(kind="bead", at=(0.3, hy + 0.05, hz + 0.16), dir=(1.0, 0.2, 0.62), size=0.92, iris=hx("4a2a16"), lid=tuple(coat * 0.86), ring=tuple(pale))
    return s, [(sphere((0, hy - 0.11, hz + 0.68), (0.06, 0.048, 0.045), None, 5), NOSE)], fine(res=58, light=46, gaze=eye)


OWLS = {"barn owl": dict(coat="c9853a", pale="fbf4e8", dark="8a5320", beak="e2b78c", rel=0.044)}
OWL_HEAD = 2.6         # how high the middle of its head is


def owl(b):
    """Upright: broad shoulders tapering to the tail, long folded wings, and a round head that stands clear of them
    (owner, 31 Dec: "owls look horrible": a lump with eyes on it). A barn owl's face is a flat white heart with a thin
    dark rim, a ridge down its middle to a small hooked beak and black almond eyes; `round`: a snowy owl's, no heart."""
    coat, pale, dark = (np.array(hx(b[k])) for k in ("coat", "pale", "dark")); ll = 0.42; yb = 1.36; round_face = b.get("round")
    hy, hz = OWL_HEAD, 0.1; hw, hh, hl = (0.68, 0.54, 0.56) if round_face else (0.7, 0.58, 0.5); rs = np.random.RandomState(4); front = hz + hl
    bodyc = _by(lambda P: P[:, 2] > 0.1 + np.abs(P[:, 0]) * 0.34, pale, coat)
    s = [E((0, yb + 0.02, 0.0), (0.54, 0.92, 0.52), bodyc, rx=-0.16), E((0, yb + 0.44, 0.05), (0.62, 0.5, 0.54), bodyc),
         E((0, hy, hz), (hw, hh, hl), tuple(coat), head=True, k=0.07)]
    if round_face:         # (only a shallow bowl round each eye)
        s += both(E, (0.25, hy - 0.01, front - 0.15), (0.37, 0.43, 0.13), tuple(coat * 0.86), head=True, ry=0.24, k=0.04)
        s += both(E, (0.245, hy - 0.01, front - 0.11), (0.32, 0.38, 0.13), tuple(pale), head=True, ry=0.24, k=0.04)
    else:
        s += both(E, (0.235, hy - 0.01, front - 0.14), (0.4, 0.5, 0.13), tuple(dark), head=True, rz=-0.36, ry=0.2, k=0.03)
        s += both(E, (0.23, hy - 0.01, front - 0.1), (0.345, 0.445, 0.13), tuple(pale), head=True, rz=-0.36, ry=0.2, k=0.03)
        s.append(C((0, hy + 0.2, front - 0.03), (0, hy - 0.16, front + 0.07), 0.05, 0.075, tuple(pale), head=True, k=0.07))
    # the wings: a broad shoulder and two long feathers under it, each darker, that meet over the tail
    for (x, y, z), r, lean, tone in (((0.55, yb + 0.26, -0.04), (0.16, 0.56, 0.42), -0.2, 1.0), ((0.5, yb - 0.12, -0.2), (0.13, 0.62, 0.3), -0.34, 0.88), ((0.36, yb - 0.42, -0.4), (0.11, 0.56, 0.2), -0.42, 0.74)):
        s += both(E, (x, y, z), r, tuple(coat * tone), rx=lean, k=0.045, part="wing")
    s.append(E((0, yb - 0.66, -0.5), (0.26, 0.44, 0.1), tuple(coat * 0.8), rx=-0.5, k=0.06))
    s += both(C, (0.22, ll + 0.26, 0.1), (0.22, 0.13, 0.15), 0.2, 0.115, tuple(pale), k=0.08)
    by, bz = hy - (0.1 if round_face else 0.17), front + (0.02 if round_face else 0.05); bk = tuple(hx(b["beak"]))
    hard = [(loft([(0, by + 0.05, bz - 0.06), (0, by, bz + 0.05), (0, by - 0.1, bz + 0.09), (0, by - 0.19, bz + 0.06)], (0.075, 0.07, 0.05, 0.012), (0.06, 0.06, 0.045, 0.012), 6, True), bk, "whole")]
    for sx in (-1, 1):
        hard += [(sphere((sx * 0.22 + dx, 0.05, 0.28 - abs(dx) * 0.4), (0.042, 0.045, 0.14), None, 5), hx("b89068")) for dx in (-0.085, 0.0, 0.085)]
    flecks = [((x + rs.uniform(-0.03, 0.03), y, 0.6), (x * 0.9, 0, 1), (0.026, 0.045), tuple(dark), 0)
              for y, xs in ((yb + 0.5, (-0.26, 0.0, 0.26)), (yb + 0.24, (-0.14, 0.14)), (yb - 0.02, (-0.27, 0.0, 0.27)), (yb - 0.28, (-0.14, 0.14))) for x in xs]
    eye = dict(kind="owl", at=(0.245, hy + 0.04, front), dir=(0.2, 0.0, 1.0), iris=hx("241710"), lid=tuple(pale * 0.93))
    return s, hard, fine(res=56, light=46, most=1200, spots=flecks, gaze=eye)


WILD = {}
for _rows, _fn in ((CATS, cat), (CANIDS, canid), (DEER, deer), (MOOSE, moose), (RACCOONS, raccoon), (BEARS, bear), (SQUIRRELS, squirrel), (OWLS, owl)):
    for _n, _b in _rows.items():
        WILD[_n] = (_fn, _b)
