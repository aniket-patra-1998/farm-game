"""The forest's animals: a fox and a wolf, deer and the moose, a raccoon and a barn owl, by the farm animals' rules (soft
shapes, heads a quarter bigger than life, the same eyes). Their builds and markings follow the owner's pack
(claude/wild-habitats-design-2026-12-24.md); no part of a pack file is used."""
import math
import numpy as np
from ..anatomy import dog_hind, fine, fore_leg, hind_leg, lit, muscles, stick_leg, strands
from ..geometry import cone, hx, sphere, tube
from ..shapes import C, E, both

HOOF, NOSE = (0.17, 0.14, 0.12), (0.1, 0.08, 0.08)


def _by(test, yes, no):
    """A coat in two colours: `yes` where `test` (of the points) holds."""
    a, b = np.array(yes)[None, :], np.array(no)[None, :]
    return lambda P: np.where(test(P)[:, None], a, b)


def _run(pts, radii, col, k=0.1, part=None):
    """A bent limb through `pts`, as thick at each as `radii` says (a tail, an antler's beam)."""
    return [C(pts[i], pts[i + 1], radii[i], radii[i + 1], col, k=k, part=part) for i in range(len(pts) - 1)]


# ---------------------------------------------------------------- fox and wolf
CANIDS = {
    "fox": dict(body=(0.5, 0.54, 1.22), legs=1.12, leg_r=0.145, neck=0.36, skull=(0.5, 0.46, 0.5), muzzle=(0.21, 0.19, 0.56), ear=0.82,
                coat="e04e0a", pale="fbf4e8", dark="1f181a", tail=1.35, brush=0.36, tip="fbf4e8", ruff=0.6, rel=0.62),
    "wolf": dict(body=(0.66, 0.72, 1.5), legs=1.6, leg_r=0.2, neck=0.5, skull=(0.56, 0.52, 0.56), muzzle=(0.27, 0.25, 0.54), ear=0.66,
                 coat="6c717b", pale="eceae4", dark="2f323b", tail=1.1, brush=0.28, tip="4c4f58", ruff=1.0, saddle=True, rel=0.88),
}


def canid(b):
    coat, pale, dark, tip = (np.array(hx(b[k])) for k in ("coat", "pale", "dark", "tip"))
    rx, ry, rz = b["body"]; ll = b["legs"]; lr = b["leg_r"]; H = 1.25; ruff = b["ruff"]; wolf = b.get("saddle")
    skw, skh, skl = (v * H for v in b["skull"]); mw, mh, ml = (v * H for v in b["muzzle"])
    yb = ll + ry * 0.72; hz, hy = rz * 0.78 + 0.74, yb + ry * 0.45 + 0.92
    my, mz = hy - skh * 0.34, hz + skl * 0.5 + ml * 0.6
    if wolf:      # a grey back darker along its top, pale below
        bodyc = lambda P: np.where((P[:, 1] > yb + ry * 0.5)[:, None], dark * 0.45 + coat * 0.55, np.where((P[:, 1] < yb - ry * 0.55)[:, None], pale, coat))
        legc = tuple(coat * 0.45 + pale * 0.55); paw = legc
    else:
        bodyc = _by(lambda P: P[:, 1] < yb - ry * 0.62, pale, coat)
        legc = _by(lambda P: P[:, 1] < ll * 0.72, dark, coat); paw = tuple(dark)
    # the face: the coat above, white cheeks and jaw below a line that runs up from the nose
    line = lambda P: hy - skh * 0.2 - (P[:, 2] - hz) * (mh * 0.62 / (skl + ml)) + 0.0
    facec = _by(lambda P: P[:, 1] < line(P), pale, coat)
    s = [E((0, yb, 0), (rx, ry, rz), bodyc),
         E((0, yb - 0.02, rz * 0.5), (rx * 1.04, ry * 1.08, rz * 0.54), bodyc),
         E((0, yb + 0.05, -rz * 0.56), (rx * 0.94, ry * 0.9, rz * 0.48), bodyc),
         C((0, yb + ry * 0.4, rz * 0.72), (0, hy - 0.2, hz - 0.36), b["neck"] * 1.25, b["neck"], tuple(coat)),
         E((0, hy, hz), (skw, skh, skl), facec, head=True),
         C((0, my + 0.05, hz + skl * 0.4), (0, my - 0.04, mz + ml * 0.32), mw * 1.35, mw * 0.72, facec, head=True, k=0.16)]
    s += both(E, (skw * 0.72, hy - skh * 0.36, hz - 0.02), (skw * 0.5, skh * 0.5, skl * 0.52), facec, head=True, k=0.12)     # full cheeks
    lx, lz = rx * 0.6, rz * 0.68
    s += stick_leg(lx, yb - ry * 0.3, lz, lr, legc, 0.24, thick=1.4, slim=0.86) + dog_hind(lx, yb - ry * 0.3, -lz, lr, legc, 0.24)
    for z in (lz, -lz):
        s += both(E, (lx, 0.16, z + 0.11), (lr * 1.3, 0.16, lr * 1.7), paw, k=0.09)
    s += both(E, (rx * 0.66, yb, rz * 0.62), (rx * 0.46, ry * 0.76, 0.4), lit(bodyc, coat), k=0.08)
    s += both(E, (lx * 1.06, yb - ry * 0.18, -lz + 0.1), (lr * 1.8, ry * 0.72, 0.46), lit(bodyc, coat), k=0.08)
    # a white bib from the throat to the chest, fluffed
    s.append(E((0, yb + ry * 0.12, rz * 0.98), (rx * 0.66, ry * 0.86, 0.34), tuple(pale), k=0.14))
    s.append(E((0, yb + ry * 0.7, rz * 1.02), (rx * 0.52, ry * 0.6, 0.3), tuple(pale), k=0.14))
    if ruff > 0.8:
        s += both(E, (skw * 0.72, hy - skh * 0.75, hz - 0.28), (0.26, 0.42, 0.34), tuple(coat), k=0.14)
        s.append(E((0, yb + ry * 0.62, rz * 0.66), (rx * 1.02, ry * 0.8, 0.52), bodyc, k=0.2))
    # ears: tall triangles, dark behind and at the tips
    eh = b["ear"]; e0 = np.array([skw * 0.56, hy + skh * 0.62, hz - 0.16]); e1 = e0 + np.array([skw * 0.24, eh, -0.06])
    earc = _by(lambda P: P[:, 1] > e0[1] + eh * 0.42, dark, coat)
    s += both(C, e0, e1, 0.27, 0.05, earc, k=0.08, part="ear")
    # the brush: thin at its root, thickest two thirds along, its tip another colour
    tl, fat = b["tail"], b["brush"]; t0 = np.array([0.0, yb + ry * 0.45, -rz * 0.92])
    pts = [t0, t0 + np.array([0, -0.12, -0.42]) * tl, t0 + np.array([0, -0.24, -0.95]) * tl, t0 + np.array([0, -0.2, -1.4]) * tl,
           t0 + np.array([0, -0.06, -1.78]) * tl]
    tipz = pts[3][2] + 0.12 * tl
    s += _run(pts, [fat * 0.5, fat * 0.86, fat * 1.12, fat * 0.92, fat * 0.2], _by(lambda P: P[:, 2] < tipz, tip, coat), k=0.12)
    nose = (sphere((0, my + mw * 0.34, mz + ml * 0.32 + mw * 0.58), (0.13, 0.1, 0.1), None, 6), NOSE)
    return s, [nose], fine(nostril=False, eye_k=1.32, eye_set="forward")


# ---------------------------------------------------------------- deer and moose
DEER = {
    "stag": dict(body=(0.7, 0.76, 1.4), legs=1.72, leg_r=0.155, neck=0.4, neck_up=1.15, skull=(0.4, 0.42, 0.52), muzzle=(0.25, 0.24, 0.5),
                 ear=0.5, coat="a3541f", pale="fbf1df", dark="4c2812", antlers=1.0, rel=0.92),
    "doe": dict(body=(0.64, 0.7, 1.32), legs=1.68, leg_r=0.142, neck=0.34, neck_up=1.1, skull=(0.39, 0.41, 0.5), muzzle=(0.23, 0.22, 0.48),
                ear=0.58, coat="b36829", pale="fbf1df", dark="5c3417", rel=0.82),
    "spotted stag": dict(body=(0.7, 0.76, 1.4), legs=1.72, leg_r=0.155, neck=0.4, neck_up=1.15, skull=(0.4, 0.42, 0.52), muzzle=(0.25, 0.24, 0.5),
                         ear=0.5, coat="b85214", pale="fff6e6", dark="54280e", antlers=1.0, spots=5, rel=0.92),
    "spotted doe": dict(body=(0.64, 0.7, 1.32), legs=1.68, leg_r=0.142, neck=0.34, neck_up=1.1, skull=(0.39, 0.41, 0.5), muzzle=(0.23, 0.22, 0.48),
                        ear=0.58, coat="c0641e", pale="fff6e6", dark="5c3012", spots=8, rel=0.82),
    "fawn": dict(body=(0.56, 0.6, 0.94), legs=1.42, leg_r=0.15, neck=0.32, neck_up=0.8, skull=(0.44, 0.46, 0.52), muzzle=(0.23, 0.22, 0.34),
                 ear=0.56, coat="c06a26", pale="fff6e6", dark="5c3417", spots=3, spot_r=1.1, rel=0.5, eye=1.2),
    "moose": dict(body=(1.0, 1.08, 1.62), legs=2.05, leg_r=0.24, neck=0.62, neck_up=0.5, neck_out=0.95, skull=(0.5, 0.52, 0.62), muzzle=(0.38, 0.4, 0.44),
                  ear=0.44, coat="4f2c1a", pale="a5835f", dark="2f1a10", palms=1.0, hump=0.5, bell=1.0, long_nose=True, rel=1.32),
}


def _antlers(st, sx, k, col):
    """A stag's, as hard parts (so thin a soft shape breaks up on the phone's mesh): a beam that sweeps out, back and
    forward again, with four points rising from it."""
    p = [st + k * np.array([sx * a, b, c]) for a, b, c in ((-0.04, -0.12, 0.02), (0.26, 0.4, -0.2), (0.58, 0.82, -0.28), (0.76, 1.24, -0.08), (0.7, 1.56, 0.24))]
    rad = [0.12, 0.105, 0.09, 0.075, 0.03]; out = []
    for i in range(4):
        out.append((tube(p[i], p[i + 1], rad[i], rad[i + 1], 6), col))
        if i:
            out.append((sphere(p[i], (rad[i] * 1.02,) * 3, None, 3), col))
    for at, to in ((p[0] + (p[1] - p[0]) * 0.5, (0.12, 0.2, 0.46)), (p[1], (-0.02, 0.56, 0.26)), (p[2], (-0.04, 0.6, 0.26)), (p[3], (0.26, 0.42, -0.2))):
        out.append((cone(at, at + k * np.array([sx * to[0], to[1], to[2]]), 0.078, 6), col))
    return out


def _palms(st, sx, k, col):
    """A moose's: a short beam to a broad dished palm, with points along its outer edge."""
    lean = np.array([sx * 0.88, 0.47, 0.0]); n = np.array([-sx * 0.47, 0.88, 0.0]); f = np.array([0.0, 0.0, 1.0])
    c = st + k * (lean * 0.98 - f * 0.34)
    out = [(tube(st - np.array([sx * 0.12, 0.12, 0]), st + k * (lean * 0.66), 0.17, 0.15, 7), col), (sphere(c, (0.46 * k, 0.12, 0.8 * k), np.stack([lean, n, f]), 7), col)]
    for z, long in ((-0.62, 0.26), (-0.22, 0.32), (0.18, 0.34), (0.54, 0.3)):       # a row of points up from its outer edge
        a = c + k * (f * z + lean * 0.36 * math.sqrt(max(0.1, 1 - (z / 0.8) ** 2)))
        out.append((cone(a, a + k * long * (lean * 0.62 + n * 0.78 + f * z * 0.4), 0.17, 6), col))
    a = st + k * (lean * 0.7 + f * 0.1)                                                 # the brow point, forward over the face
    out.append((cone(a, a + k * 0.72 * (f * 0.86 + n * 0.42 + lean * 0.2), 0.125, 6), col))
    return out


def deer(b):
    coat, pale, dark = (np.array(hx(b[k])) for k in ("coat", "pale", "dark")); H = 1.3
    rx, ry, rz = b["body"]; ll = b["legs"]; lr = b["leg_r"]; big = b.get("long_nose")
    skw, skh, skl = (v * H for v in b["skull"]); mw, mh, ml = (v * H for v in b["muzzle"])
    yb = ll + ry * 0.7
    nb = np.array([0.0, yb + ry * 0.36, rz * 0.78]); nt = nb + np.array([0.0, b["neck_up"], b.get("neck_out", 0.56)])
    hy, hz = nt[1] + 0.2, nt[2] + 0.26
    spots = []
    if b.get("spots"):     # rows of soft white spots along the back and flanks
        rs = np.random.RandomState(b["spots"]); r = 0.1 * b.get("spot_r", 1.0)
        for row, a in enumerate((0.26, 0.74, 1.2)):
            for z in np.linspace(-rz * 0.98, rz * 0.8, 7 if rz > 1.1 else 5):
                z += (row % 2) * 0.17 + rs.uniform(-0.05, 0.05)
                for sx in (-1, 1):
                    k = r * rs.uniform(0.8, 1.15); d = (sx * math.sin(a), math.cos(a), 0.0)
                    spots.append(((d[0] * rx, yb + d[1] * ry, z), d, (k * 1.25, k), tuple(pale), 0))

    def bodyc(P):
        out = np.where((P[:, 1] < yb - ry * 0.6)[:, None], pale if not big else coat * 0.86, coat)
        rump = (P[:, 2] < -rz * 0.9) & (np.abs(P[:, 0]) < rx * 0.62) & (P[:, 1] < yb + ry * 0.62)
        if not big:
            out = np.where(rump[:, None], pale, out)
        return out
    legc = _by(lambda P: P[:, 1] < ll * 0.62, pale * 0.55 + coat * 0.45, coat) if big else tuple(coat * 0.94)
    throat = _by(lambda P: (P[:, 2] - nb[2]) * (nt[1] - nb[1]) - (P[:, 1] - nb[1]) * (nt[2] - nb[2]) > b["neck"] * 0.72 * np.linalg.norm(nt - nb), pale, coat)
    s = [E((0, yb, 0), (rx, ry, rz), bodyc), E((0, yb + 0.03, rz * 0.52), (rx * 1.0, ry * 1.06, rz * 0.48), bodyc),
         E((0, yb + 0.05, -rz * 0.58), (rx * 1.0, ry * 1.0, rz * 0.46), bodyc),
         C(nb, nt, b["neck"] * 1.42, b["neck"], tuple(coat) if big else throat, k=0.28)]
    tilt = 0.5 if big else 0.36
    s.append(E((0, hy, hz), (skw, skh, skl), tuple(coat), head=True, rx=tilt))
    if big:      # a long face that ends in a broad soft nose
        a, e = np.array([0, hy - skh * 0.3, hz + skl * 0.5]), np.array([0, hy - skh * 1.12, hz + skl * 0.92 + ml * 0.86])
        s.append(C(a, e, mw * 0.92, mw * 0.86, tuple(coat), head=True, k=0.2))
        s.append(E(e + np.array([0, -0.03, 0.12]), (mw * 1.0, mh * 0.86, ml * 0.5), tuple(dark), head=True, rx=0.5, k=0.12)); tip = e + np.array([0, 0.1, 0.12 + ml * 0.46])
    else:
        a, e = np.array([0, hy - skh * 0.22, hz + skl * 0.5]), np.array([0, hy - skh * 0.72, hz + skl * 0.86 + ml * 0.6])
        white = _by(lambda P: (P[:, 1] < hy - skh * 0.5 - (P[:, 2] - hz) * 0.24) | (P[:, 2] > e[2] + mw * 0.2), pale, coat)
        s.append(C(a, e, mw * 1.06, mw * 0.68, white, head=True, k=0.18)); tip = e + np.array([0, mw * 0.32, mw * 0.56])
    s += both(E, (skw * 0.6, hy - skh * 0.36, hz + skl * 0.05), (skw * 0.42, skh * 0.52, skl * 0.5), tuple(coat), head=True, k=0.1)
    lx, lz = rx * 0.58, rz * 0.7; top = yb - ry * 0.35; mid = 0.3 + (top - 0.3) * 0.46
    s += fore_leg(lx, top, mid, lz, lr, legc, foot=0.28, slim=0.82) + hind_leg(lx, top, mid, lz, lr, legc, foot=0.28, back=0.2, rise=0.12, toe=0.03)
    s += muscles(rx, ry, rz, yb, lx, lz, lr, bodyc, coat)
    for z in (lz, -lz - 0.03):
        s += both(E, (lx, 0.17, z + 0.03), (lr * 1.15, 0.18, lr * 1.35), HOOF, k=0.06)
    if b.get("hump"):
        s.append(E((0, yb + ry * 0.92, rz * 0.5), (rx * 0.62, b["hump"], rz * 0.42), tuple(coat), k=0.24))
    # ears: leaves held out to the sides, pale inside
    el = b["ear"]
    s += both(E, (skw * 0.72 + el * 0.7, hy + skh * 0.8, hz - skl * 0.5), (el, 0.13, 0.23), tuple(coat * 0.86), rz=0.42, k=0.07, part="ear")
    s += both(E, (skw * 0.72 + el * 0.72, hy + skh * 0.8, hz - skl * 0.5 + 0.09), (el * 0.7, 0.09, 0.15), tuple(pale) if not big else tuple(dark), rz=0.42, k=0.03, part="ear")
    hard = [] if big else [(sphere(tip, (0.13, 0.095, 0.09), None, 6), NOSE)]
    # a short tail, white beneath (a moose has next to none)
    t0 = np.array([0.0, yb + ry * 0.62, -rz * 0.98])
    s.append(C(t0, t0 + np.array([0, -0.2, -0.16]) if big else t0 + np.array([0, -0.34, -0.28]), 0.15, 0.11, tuple(coat) if big else tuple(dark * 0.5 + coat * 0.5), k=0.08))
    for sx in (-1, 1):
        st = np.array([sx * skw * 0.46, hy + skh * 0.78, hz - skl * 0.22])
        if b.get("antlers"):
            hard += _antlers(st, sx, b["antlers"], hx("6b472a"))
        if b.get("palms"):
            hard += _palms(st, sx, b["palms"], hx("b08a55"))
    if b.get("bell"):     # the flap of hair under a moose's chin
        c = np.array([0.0, hy - skh * 0.95, hz + skl * 0.25]); s.append(C(c, c + np.array([0, -0.5 * b["bell"], -0.05]), 0.17, 0.09, tuple(dark), k=0.1))
    return s, hard, fine(res=54, light=40, spots=spots, nostril=bool(big), eye_k=1.42 * b.get("eye", 1.0) * (0.8 if big else 1.0) * (0.86 if rz < 1.0 else 1.0))


# ---------------------------------------------------------------- raccoon
RACCOONS = {"raccoon": dict(coat="6a6666", pale="f2eee6", dark="1d1b1f", rel=0.52)}


def raccoon(b):
    coat, pale, dark = (np.array(hx(b[k])) for k in ("coat", "pale", "dark")); H = 1.25
    rx, ry, rz = 0.68, 0.7, 1.1; ll = 0.66; lr = 0.17; yb = ll + ry * 0.76
    skw, skh, skl = 0.6 * H, 0.5 * H, 0.52 * H; hy, hz = yb + ry * 0.3 + 0.46, rz * 0.8 + 0.62; ny = hy - skh * 0.36

    def facec(P):      # white brows and muzzle, a black mask across the eyes, grey above
        y, z, x = P[:, 1] - hy, P[:, 2] - hz, np.abs(P[:, 0])
        out = np.where((y > skh * 0.46)[:, None], coat, pale)
        mask = (y < skh * 0.26 - x * 0.16) & (y > -skh * 0.42 - x * 0.3) & (x > 0.1) & (z > -skl * 0.35)
        ridge = (x < 0.1) & (y > -skh * 0.3)
        return np.where(mask[:, None], dark, np.where(ridge[:, None], coat * 0.62, out))
    bodyc = _by(lambda P: P[:, 1] < yb - ry * 0.6, pale * 0.5 + coat * 0.5, coat)
    s = [E((0, yb, 0), (rx, ry, rz), bodyc), E((0, yb + 0.1, -rz * 0.42), (rx * 1.06, ry * 1.06, rz * 0.62), bodyc),   # (round behind)
         E((0, yb - 0.02, rz * 0.5), (rx * 0.94, ry * 0.94, rz * 0.5), bodyc),
         C((0, yb + ry * 0.24, rz * 0.7), (0, hy - 0.1, hz - 0.3), 0.5, 0.46, tuple(coat)),
         E((0, hy, hz), (skw, skh, skl), facec, head=True),
         C((0, ny + 0.04, hz + skl * 0.5), (0, ny - 0.06, hz + skl * 0.98), 0.25, 0.15, facec, head=True, k=0.14)]
    s += both(E, (skw * 0.72, hy - skh * 0.24, hz - 0.06), (skw * 0.46, skh * 0.56, skl * 0.5), facec, head=True, k=0.12)
    lx, lz = rx * 0.62, rz * 0.6
    s += stick_leg(lx, yb - ry * 0.3, lz, lr, tuple(coat * 0.9), 0.2, thick=1.4, slim=0.95) + dog_hind(lx, yb - ry * 0.3, -lz, lr * 1.05, tuple(coat * 0.9), 0.2)
    for z in (lz, -lz):
        s += both(E, (lx, 0.14, z + 0.13), (lr * 1.25, 0.14, lr * 1.85), tuple(dark), k=0.08)
    s += both(E, (lx * 1.08, yb - ry * 0.16, -lz + 0.06), (lr * 1.9, ry * 0.74, 0.44), lit(bodyc, coat), k=0.08)
    # round ears with pale rims
    s += both(E, (skw * 0.66, hy + skh * 0.86, hz - 0.14), (0.24, 0.28, 0.12), tuple(pale), rz=-0.3, k=0.06, part="ear")
    s += both(E, (skw * 0.66, hy + skh * 0.8, hz - 0.06), (0.15, 0.19, 0.1), tuple(dark), rz=-0.3, k=0.02, part="ear")
    # the ringed tail: fat, curling up at its end
    t0 = np.array([0.0, yb + ry * 0.2, -rz * 0.94]); pts = [t0, t0 + [0, -0.1, -0.44], t0 + [0, -0.06, -0.92], t0 + [0, 0.12, -1.36], t0 + [0, 0.42, -1.66]]
    ax = np.array(pts); seg = np.linalg.norm(np.diff(ax, axis=0), axis=1); cum = np.concatenate([[0], np.cumsum(seg)])

    def rings(P):
        best = np.full(len(P), 1e9); along = np.zeros(len(P))
        for i in range(len(seg)):
            d = (ax[i + 1] - ax[i]) / seg[i]; t = np.clip((P - ax[i]) @ d, 0, seg[i]); q = np.linalg.norm(P - (ax[i] + t[:, None] * d), axis=1)
            near = q < best; best = np.where(near, q, best); along = np.where(near, cum[i] + t, along)
        f = along / cum[-1]
        return np.where((((f * 4.4 + 0.1) % 1.0 < 0.45) | (f > 0.9))[:, None], dark, pale * 0.45 + coat * 0.55)
    s += _run(pts, [0.2, 0.29, 0.31, 0.27, 0.13], rings, k=0.12)
    nose = (sphere((0, ny + 0.02, hz + skl * 0.98 + 0.13), (0.12, 0.09, 0.09), None, 6), NOSE)
    return s, [nose], fine(res=54, light=46, most=1700, nostril=False, eye_k=1.2, eye_set="forward")


# ---------------------------------------------------------------- barn owl
OWLS = {"barn owl": dict(coat="c87222", pale="fdf6ea", dark="783f12", rel=0.17)}


def owl(b):
    coat, pale, dark = (np.array(hx(b[k])) for k in ("coat", "pale", "dark"))
    rx, ry, rz = 0.7, 0.98, 0.68; ll = 0.3; yb = ll + ry * 0.92; hy, hz = yb + ry * 0.86 + 0.28, 0.1; hw, hh, hl = 0.8, 0.66, 0.62
    rs = np.random.RandomState(4); flecks = [((x + rs.uniform(-0.04, 0.04), y, rz), (x * 0.9, 0, 1), (0.045, 0.045), tuple(dark), 0)
                                               for y, xs in ((yb + 0.3, (-0.3, 0.0, 0.3)), (yb + 0.05, (-0.17, 0.17)), (yb - 0.2, (-0.32, 0.0, 0.32)), (yb - 0.44, (-0.16, 0.16))) for x in xs]

    def bodyc(P):
        return np.where((P[:, 2] > rz * 0.12 + np.abs(P[:, 0]) * 0.35)[:, None], pale, coat)
    headc = tuple(coat)
    s = [E((0, yb, 0), (rx, ry, rz), bodyc, rx=-0.12), E((0, yb + ry * 0.3, 0.1), (rx * 0.94, ry * 0.7, rz * 0.94), bodyc),
         E((0, hy, hz), (hw, hh, hl), headc, head=True)]
    # the heart of the face: two pale dishes meeting over the beak, edged in the coat's dark
    for sx in (-1, 1):
        s.append(E((sx * 0.31, hy + 0.04, hz + hl * 0.62), (0.43, 0.5, 0.24), tuple(dark), head=True, rz=sx * -0.3, ry=sx * 0.3, k=0.04))
        s.append(E((sx * 0.3, hy + 0.04, hz + hl * 0.7), (0.37, 0.44, 0.24), tuple(pale), head=True, rz=sx * -0.3, ry=sx * 0.3, k=0.03))
    wingc = tuple(coat * 0.92)
    s += both(E, (rx * 0.92, yb + 0.04, -0.1), (0.2, ry * 0.8, rz * 0.72), wingc, rx=-0.22, k=0.07, part="wing")
    s += both(E, (rx * 0.74, yb - ry * 0.5, -rz * 0.62), (0.15, ry * 0.46, 0.26), tuple(dark), rx=-0.36, k=0.05, part="wing")
    s.append(E((0, yb - ry * 0.58, -rz * 0.92), (0.34, 0.4, 0.15), tuple(dark), rx=-0.5, k=0.08))      # the tail
    s += both(C, (0.28, ll + 0.2, 0.12), (0.28, 0.16, 0.16), 0.17, 0.11, tuple(pale), k=0.08)                 # feathered legs
    hard = [(cone((0, hy + 0.03, hz + hl * 0.96), (0, hy - 0.3, hz + hl * 1.34), 0.135, 8), hx("eaa85c"))]
    for sx in (-1, 1):
        for dx in (-0.1, 0.0, 0.1):
            hard.append((sphere((sx * 0.28 + dx, 0.06, 0.3 - abs(dx) * 0.4), (0.05, 0.055, 0.15), None, 5), hx("c9a27a")))
    return s, hard, dict(mouth=False, nostril=False, lashes=False, blush=False, eye_k=1.28, eye_set="front", lid=0.8, res=52, light=42, spots=flecks)


# ---------------------------------------------------------------- the big cats
CATS = {
    "tiger": dict(coat="ec6414", pale="fff6ea", dark="1c1518", marks="stripes", rel=1.32),
    "lion": dict(coat="d08030", pale="f3d9a8", dark="54280e", mane="7a3410", mane2="532008", tuft=True, rel=1.34),
    "lioness": dict(coat="cc8038", pale="f3dcb0", dark="5a3216", tuft=True, slim=0.92, rel=1.24),
    "leopard": dict(coat="e28a22", pale="fff4dc", dark="24170f", inner="a85a14", marks="rosettes", slim=0.88, rel=1.08),
    "black panther": dict(coat="211f27", pale="2e2b35", dark="151318", slim=0.88, rel=1.08),
}


def cat(b):
    coat, pale, dark = (np.array(hx(b[k])) for k in ("coat", "pale", "dark")); H = 1.25; f = b.get("slim", 1.0)
    rx, ry, rz = 0.8 * f, 0.78 * f, 1.62; ll = 1.16; lr = 0.235 * f; yb = ll + ry * 0.74
    skw, skh, skl = 0.62 * H, 0.56 * H, 0.54 * H; hy, hz = yb + ry * 0.36 + 0.66, rz * 0.78 + 0.86; my, mz = hy - skh * 0.36, hz + skl * 0.74
    kind = b.get("marks"); marks = []; inner = np.array(hx(b.get("inner", b["coat"])))
    if kind == "rosettes":     # dark rings with a warm middle down the back and flanks, plain spots on the legs and brow
        rs = np.random.RandomState(7)
        for row, a in enumerate((0.0, 0.62, 1.18, 1.66)):
            for z in np.linspace(-rz * 1.0, rz * 0.98, 8):
                z += (row % 2) * 0.2 + rs.uniform(-0.05, 0.05)
                for sx in ((-1, 1) if a else (1,)):
                    k = rs.uniform(0.125, 0.155) * (0.85 if row == 3 else 1.0); d = (sx * math.sin(a), math.cos(a), 0.0); at = (d[0] * rx, yb + d[1] * ry, z)
                    marks.append((at, d, (k * 1.2, k), tuple(dark), 0)); marks.append((at, d, (k * 0.6, k * 0.5), tuple(inner), 1))
        for z in (rz * 0.68, -rz * 0.68):
            for y in (0.52, 0.78, 1.04):
                marks += [((sx * rx * 0.86, y, z + rs.uniform(-0.08, 0.08)), (sx, 0, 0), (0.06, 0.06), tuple(dark), 0) for sx in (-1, 1)]
        marks += [((x, hy + skh, hz + zz), (x * 0.5, 1, 0.35), (0.055, 0.055), tuple(dark), 0) for x, zz in ((0, 0.1), (-0.2, 0.16), (0.2, 0.16), (-0.1, 0.32), (0.1, 0.32), (0, -0.14))]

    def coated(P, base, legs=False):
        """`base` with the cat's own marks on it."""
        if kind == "stripes":
            x, y, z = np.abs(P[:, 0]), P[:, 1], P[:, 2]
            if legs:
                on = (np.sin(y * 11.0 + 0.8 * np.sin(x * 9 + z * 3)) > 0.62) & (y > 0.36)
            else:       # bands down from the spine that waver, thin out low and never meet
                down = np.clip((yb + ry - y) / (ry * 1.75), 0, 1)
                on = np.sin(z * 9.6 + 0.9 * np.sin(y * 4.2 + z * 1.7) + 1.2 * np.sin(z * 2.3)) > 0.34 + 0.62 * down ** 1.6
            return np.where(on[:, None], dark, base)
        return base
    under = lambda P: np.where((P[:, 1] < yb - ry * 0.62)[:, None], pale, coat)
    bodyc = lambda P: coated(P, under(P)); legc = lambda P: coated(P, np.where((P[:, 1] < 0.32)[:, None], pale if kind else coat, coat), True)

    def headc(P):
        x, y, z = np.abs(P[:, 0]), P[:, 1] - hy, P[:, 2] - hz
        white = (y < -skh * 0.3) | ((y > skh * 0.3) & (y < skh * 0.62) & (x > skw * 0.24) & (x < skw * 0.68) & (z > skl * 0.35) & bool(kind))
        out = np.where(white[:, None], pale, coat)
        if kind == "stripes":      # three bars on the brow, bands on the cheeks and over the crown
            brow = (z > skl * 0.05) & (y > skh * 0.44) & (np.sin(y * 21) > 0.35) & (x < skw * (0.72 - 0.3 * (y / skh)))
            cheek = (x > skw * 0.72) & (y < skh * 0.34) & (np.sin(y * 17 + x * 5) > 0.42)
            crown = (z < skl * 0.05) & (np.sin(z * 13 + 0.5 * np.sin(x * 6)) > 0.45)
            out = np.where((brow | cheek | crown)[:, None], dark, out)
        return out
    s = [E((0, yb, 0), (rx * 0.94, ry * 0.94, rz), bodyc), E((0, yb + 0.03, rz * 0.54), (rx * 1.06, ry * 1.1, rz * 0.5), bodyc),
         E((0, yb + 0.04, -rz * 0.58), (rx * 1.0, ry * 1.0, rz * 0.46), bodyc),
         C((0, yb + ry * 0.4, rz * 0.72), (0, hy - 0.16, hz - 0.36), 0.62 * f, 0.54 * f, bodyc),
         E((0, hy, hz), (skw, skh, skl), headc, head=True)]
    s += both(E, (skw * 0.66, hy - skh * 0.3, hz + 0.02), (skw * 0.5, skh * 0.56, skl * 0.6), headc, head=True, k=0.12)         # cheeks
    s.append(E((0, hy - skh * 0.02, hz + skl * 0.62), (0.22, 0.25, 0.36), headc, head=True, k=0.12))                             # the bridge of the nose
    s += both(E, (0.15, my - 0.02, mz + 0.14), (0.235, 0.2, 0.25), tuple(pale), head=True, k=0.06)                                # two soft pads
    s.append(E((0, my - 0.22, mz + 0.02), (0.2, 0.13, 0.2), tuple(pale), head=True, k=0.08))                                      # the chin
    lx, lz = rx * 0.6, rz * 0.68
    s += stick_leg(lx, yb - ry * 0.3, lz, lr, legc, 0.26, thick=1.42, slim=0.95) + dog_hind(lx, yb - ry * 0.3, -lz, lr * 1.04, legc, 0.26)
    for z in (lz, -lz):
        s += both(E, (lx, 0.18, z + 0.14), (lr * 1.42, 0.18, lr * 1.75), tuple(pale) if kind else tuple(coat * 0.6 + pale * 0.4), k=0.09)
    s += both(E, (rx * 0.68, yb + 0.04, rz * 0.62), (rx * 0.5, ry * 0.86, 0.48), bodyc, k=0.08)
    s += both(E, (lx * 1.08, yb - ry * 0.12, -lz + 0.1), (lr * 1.95, ry * 0.8, 0.56), bodyc, k=0.08)
    # round ears, dark behind with a pale spot in front
    s += both(E, (skw * 0.68, hy + skh * 0.84, hz - 0.12), (0.26, 0.27, 0.13), tuple(dark if kind else coat * 0.86), rz=-0.35, k=0.06, part="ear")
    s += both(E, (skw * 0.67, hy + skh * 0.8, hz - 0.03), (0.16, 0.17, 0.1), tuple(pale), rz=-0.35, k=0.02, part="ear")
    # a long tail, low and then up at its end
    t0 = np.array([0.0, yb + ry * 0.5, -rz * 0.96]); pts = [t0, t0 + [0, -0.42, -0.5], t0 + [0, -0.78, -1.0], t0 + [0, -0.72, -1.52], t0 + [0, -0.3, -1.86]]
    tailc = tuple(coat)
    if kind:
        tailc = lambda P: np.where(((np.sin((P[:, 2] - t0[2]) * 9.5) > 0.35) | (P[:, 2] < t0[2] - 1.72))[:, None], dark, coat)
    s += _run(pts, [0.19, 0.155, 0.135, 0.13, 0.11], tailc, k=0.1)
    if b.get("tuft"):
        s.append(E(pts[-1] + np.array([0, 0.1, -0.08]), (0.17, 0.3, 0.19), tuple(dark), rx=-0.4, k=0.07))
    if b.get("mane"):       # a mane of locks all round the face, a second row behind it, and a beard down the chest
        m1, m2 = np.array(hx(b["mane"])), np.array(hx(b["mane2"])); mc = np.array([0.0, hy - 0.06, hz - 0.3])
        s.append(E(mc + np.array([0, -0.1, -0.12]), (skw * 1.32, skh * 1.42, 0.5), tuple(m1), k=0.1))
        s.append(E((0, yb + ry * 0.42, rz * 0.74), (rx * 1.02, ry * 1.12, 0.62), tuple(m2), k=0.14))
        for ring, (n, rad, zz, thick, col) in enumerate(((13, 1.3, 0.06, 0.27, m1), (15, 1.5, -0.32, 0.3, m2))):
            for i in range(n):
                g = 2 * math.pi * (i + 0.5 * ring) / n; d = np.array([math.sin(g), math.cos(g), 0.0])
                a = mc + d * np.array([skw, skh, 0]) * 0.92 + np.array([0, 0, zz]); low = max(0.0, -d[1])
                e = mc + d * np.array([skw * rad * 1.06, skh * (rad + 0.16 + 0.34 * low), 0]) + np.array([0, -0.06, zz - 0.2 + 0.14 * low])
                s.append(C(a, e, thick, 0.17, tuple(col * (0.93 if i % 2 else 1.06)), k=0.07))
    nose = (sphere((0, my + 0.15, mz + 0.34), (0.14, 0.085, 0.09), None, 6), hx("d98a86") if b["coat"] != "211f27" else hx("5a4a52"))
    return s, [nose], fine(res=58, light=46, most=1600 if kind == "stripes" or b.get("mane") else 1100, spots=marks, nostril=False, eye_k=1.12, eye_set="forward")


# ---------------------------------------------------------------- bear and squirrel
BEARS = {"brown bear": dict(coat="63341a", pale="ad7440", dark="3c1f0f", rel=1.08)}


def bear(b):
    coat, pale, dark = (np.array(hx(b[k])) for k in ("coat", "pale", "dark")); H = 1.25
    rx, ry, rz = 1.08, 1.06, 1.5; ll = 0.98; lr = 0.33; yb = ll + ry * 0.76
    skw, skh, skl = 0.64 * H, 0.58 * H, 0.58 * H; hy, hz = yb + ry * 0.34 + 0.42, rz * 0.82 + 0.78; my, mz = hy - skh * 0.32, hz + skl * 0.7
    legc = _by(lambda P: P[:, 1] < ll * 0.6, dark, coat); body = tuple(coat)
    s = [E((0, yb, 0), (rx, ry, rz), body), E((0, yb + 0.1, rz * 0.5), (rx * 0.98, ry * 1.06, rz * 0.5), body),
         E((0, yb + 0.06, -rz * 0.5), (rx * 1.05, ry * 1.04, rz * 0.56), body), E((0, yb + ry * 0.86, rz * 0.56), (rx * 0.6, 0.36, 0.5), body, k=0.22),   # (its hump)
         C((0, yb + ry * 0.3, rz * 0.74), (0, hy - 0.1, hz - 0.34), 0.8, 0.66, body),
         E((0, hy, hz), (skw, skh, skl), body, head=True),
         C((0, my + 0.04, hz + skl * 0.5), (0, my - 0.03, mz + 0.34), 0.36, 0.27, tuple(pale), head=True, k=0.12)]
    s += both(E, (skw * 0.7, hy - skh * 0.26, hz - 0.04), (skw * 0.5, skh * 0.6, skl * 0.56), body, head=True, k=0.12)
    s += both(E, (skw * 0.74, hy + skh * 0.84, hz - 0.18), (0.27, 0.27, 0.15), body, rz=-0.3, k=0.07, part="ear")
    s += both(E, (skw * 0.73, hy + skh * 0.82, hz - 0.07), (0.16, 0.16, 0.1), tuple(pale), rz=-0.3, k=0.02, part="ear")
    lx, lz = rx * 0.6, rz * 0.64
    s += stick_leg(lx, yb - ry * 0.3, lz, lr, legc, 0.28, thick=1.35, slim=1.0) + dog_hind(lx, yb - ry * 0.3, -lz, lr * 1.04, legc, 0.28)
    for z in (lz, -lz):
        s += both(E, (lx, 0.19, z + 0.16), (lr * 1.25, 0.19, lr * 1.6), tuple(dark), k=0.1)
    s += both(E, (rx * 0.7, yb, rz * 0.6), (rx * 0.46, ry * 0.86, 0.5), lit(body, coat), k=0.1)
    s += both(E, (lx * 1.1, yb - ry * 0.12, -lz + 0.08), (lr * 1.7, ry * 0.8, 0.6), lit(body, coat), k=0.1)
    s.append(E((0, yb + ry * 0.42, -rz * 1.04), (0.2, 0.2, 0.17), body, k=0.08))
    nose = (sphere((0, my + 0.13, mz + 0.56), (0.17, 0.12, 0.11), None, 6), NOSE)
    return s, [nose], fine(res=50, nostril=False, eye_k=1.0, eye_set="forward")


SQUIRRELS = {"squirrel": dict(coat="a63f0c", pale="fdf0dc", dark="66270a", rel=0.24)}


def squirrel(b):
    """Sitting up with its hands to its chest, its tail in an S behind it."""
    coat, pale, dark = (np.array(hx(b[k])) for k in ("coat", "pale", "dark"))
    s = [E((0, 0.9, -0.1), (0.62, 0.72, 0.66), _by(lambda P: (P[:, 2] > 0.2) & (np.abs(P[:, 0]) < 0.4), pale, coat)),
         E((0, 1.36, 0.14), (0.48, 0.56, 0.46), _by(lambda P: (P[:, 2] > 0.32) & (np.abs(P[:, 0]) < 0.34), pale, coat))]
    hy, hz = 2.08, 0.42; facec = _by(lambda P: P[:, 1] < hy - 0.16 - (P[:, 2] - hz) * 0.12, pale, coat)
    s += [E((0, hy, hz), (0.54, 0.5, 0.56), facec, head=True), C((0, hy - 0.12, hz + 0.34), (0, hy - 0.18, hz + 0.6), 0.27, 0.17, facec, head=True, k=0.12)]
    s += both(E, (0.32, hy - 0.2, hz + 0.14), (0.24, 0.24, 0.28), facec, head=True, k=0.1)
    s += both(C, (0.3, hy + 0.36, hz - 0.12), (0.38, hy + 0.8, hz - 0.16), 0.17, 0.06, _by(lambda P: P[:, 1] > hy + 0.64, dark, coat), k=0.07, part="ear")
    s += both(E, (0.46, 0.58, 0.1), (0.3, 0.44, 0.48), tuple(coat), k=0.12) + both(E, (0.36, 0.13, 0.42), (0.18, 0.13, 0.28), tuple(dark), k=0.08)
    s += both(C, (0.4, 1.42, 0.3), (0.36, 1.16, 0.62), 0.16, 0.12, tuple(coat), k=0.08) + both(C, (0.36, 1.16, 0.62), (0.13, 1.3, 0.78), 0.12, 0.1, tuple(dark), k=0.06)
    pts = [np.array(p) for p in ((0, 0.4, -0.62), (0, 0.72, -1.16), (0, 1.36, -1.26), (0, 1.98, -1.06), (0, 2.46, -1.16), (0, 2.56, -1.5))]
    s += _run(pts, [0.24, 0.4, 0.46, 0.43, 0.32, 0.12], _by(lambda P: P[:, 2] < -1.36, tuple(coat * 0.55 + pale * 0.45), coat), k=0.12)
    nose = (sphere((0, hy - 0.1, hz + 0.76), (0.085, 0.065, 0.06), None, 5), NOSE)
    return s, [nose], fine(res=54, light=42, nostril=False, eye_k=1.4)


WILD = {}
for _rows, _fn in ((CANIDS, canid), (DEER, deer), (RACCOONS, raccoon), (OWLS, owl), (CATS, cat), (BEARS, bear), (SQUIRRELS, squirrel)):
    for _n, _b in _rows.items():
        WILD[_n] = (_fn, _b)
