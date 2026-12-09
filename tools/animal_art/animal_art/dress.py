"""Royal dress for the castle's animals (owner, 7 Dec: "very obviously royal: armour, a crown and a gown", each in
its role at court): the King (pig) in a crown and an ermine-trimmed robe, the Queen (chicken) in a tiara and a
cape, the Knight (goat) in a helmet with a plume and a breastplate, the Steed (horse) in a caparison, a face plate
and a plume. Pieces are soft shapes blended thinly (they read as worn, not grown), placed from each family's own
measures (`at`), so the rig carries them with the body and the head."""
import math

import numpy as np

from .geometry import cone, hx, sphere, tube
from .shapes import C, E, both, field

GOLD = hx("f2c230")
GOLD_DARK = hx("c8901c")
RUBY = hx("c8283a")
SILVER = hx("8e9aac")   # (steel: silver on a white coat vanished)
PURPLE = hx("5a2f8a")
VELVET_RED = hx("a8243a")
WORN = 0.02   # how thinly a piece melts into the animal: worn, not grown
FOLD = 0.08   # how a mantle's folds melt into each other: one cloth, its folds still read
HEM_LOWEST = 0.3   # a mantle's hem stays this far over the ground
FOLDS = 13.0   # folds along the body: this many radians of them a unit of its length
FOLD_DEEP = 0.15   # a fold's depth at the hem, of the body's half width
FLARE = 0.18   # how far the cloth stands out at the hem, of the body's half width
HEM_WAVE = 0.12   # how far the hem rises in a fold, of the body's half height
CLOTH_THICK = 0.025   # the mantle's two faces this far apart


def _ermine(P):
    """White fur with the small black tail-tips of ermine."""
    spot = (np.sin(P[:, 0] * 13.0 + P[:, 1] * 4.0) * np.sin(P[:, 2] * 12.0 + P[:, 1] * 9.0)) > 0.78   # (big enough to read)
    return np.where(spot[:, None], np.array([0.12, 0.11, 0.1])[None, :], np.array([0.98, 0.97, 0.94])[None, :])


def crown(top, r, points=5, jewel=RUBY):
    """A gold crown sitting on `top` (the head's crown), `r` across: a band, its points with gold balls, a jewel."""
    top = np.array(top, float)
    s = [E(top + (0, r * 0.22, 0), (r, r * 0.38, r), GOLD, k=WORN)]
    for i in range(points):
        a = math.pi * 2 * i / points + math.pi / 2
        base = top + np.array([math.cos(a) * r * 0.82, r * 0.35, math.sin(a) * r * 0.82])
        tip = base + np.array([0, r * 0.95, 0])
        s.append(C(base, tip, r * 0.24, r * 0.08, GOLD, k=WORN))
        s.append(E(tip, (r * 0.17,) * 3, (0.97, 0.95, 0.9), k=WORN))   # a pearl
    s.append(E(top + (0, r * 0.2, r * 0.98), (r * 0.18, r * 0.2, r * 0.1), jewel, k=WORN))
    return s


def robe(yb, rx, ry, rz, colour):
    """A velvet robe over the back and down the flanks, its hem and collar in ermine."""
    col = np.array(colour)
    def paint(P):
        trim = (P[:, 1] < yb + ry * 0.2) | (P[:, 2] > rz * 0.72)
        return np.where(trim[:, None], _ermine(P), col[None, :])
    return [E((0, yb + ry * 0.32, -rz * 0.08), (rx * 1.24, ry * 0.92, rz * 1.02), paint, k=WORN)]


def steed(at):
    """A knight's horse: a purple caparison to the knees with a gold hem and a gold crest each side, a silver face
    plate down the nose, a red and gold plume between the ears."""
    yb, rx, ry, rz = at["yb"], at["rx"], at["ry"], at["rz"]
    hy, hz, hw, hh, hl = at["hy"], at["hz"], at["hw"], at["hh"], at["hl"]
    purple = np.array(PURPLE); gold = np.array(GOLD)
    def cloth(P):
        return np.where((P[:, 1] < yb - ry * 1.4)[:, None], gold[None, :], purple[None, :])
    s = [E((0, yb - ry * 0.35, -rz * 0.02), (rx * 1.26, ry * 1.62, rz * 1.12), cloth, k=WORN)]
    s += both(E, (rx * 1.27, yb - ry * 0.1, rz * 0.05), (0.07, ry * 0.5, ry * 0.5), GOLD, k=WORN)
    s += both(E, (rx * 1.32, yb - ry * 0.1, rz * 0.05), (0.05, ry * 0.25, ry * 0.25), RUBY, k=WORN)
    s.append(E((0, hy - hh * 0.2, hz + hl * 0.7), (hw * 0.5, hh * 1.0, hl * 0.55), SILVER, rx=0.55, k=WORN))
    top = np.array([0.0, hy + hh * 0.95, hz - hl * 0.25])
    s.append(C(top, top + (0, 0.42, -0.18), 0.07, 0.15, RUBY, k=WORN))
    s.append(E(top + (0, 0.5, -0.22), (0.14, 0.2, 0.14), GOLD, k=WORN))
    return s


def knight(at):
    """A castle guard: a silver helmet with a red plume over the head, a silver breastplate with a gold cross."""
    yb, rx, ry, rz = at["yb"], at["rx"], at["ry"], at["rz"]
    hy, hz, hw, hh, hl = at["hy"], at["hz"], at["hw"], at["hh"], at["hl"]
    s = [E((0, hy + hh * 0.48, hz - hl * 0.1), (hw * 1.22, hh * 0.85, hl * 1.08), SILVER, k=WORN)]
    s.append(E((0, hy + hh * 0.1, hz - hl * 0.1), (hw * 1.26, hh * 0.16, hl * 1.1), GOLD, k=WORN))
    crest = np.array([0.0, hy + hh * 1.3, hz - hl * 0.1])
    s.append(C(crest + (0, -0.05, hl * 0.6), crest + (0, 0.2, -hl * 0.9), 0.16, 0.1, RUBY, k=WORN))
    s.append(E((0, yb + ry * 0.1, rz * 0.92), (rx * 0.95, ry * 0.95, rz * 0.42), SILVER, k=WORN))
    s.append(E((0, yb + ry * 0.1, rz * 1.33), (0.07, ry * 0.6, 0.05), GOLD, k=WORN))
    s.append(E((0, yb + ry * 0.3, rz * 1.33), (rx * 0.42, 0.07, 0.05), GOLD, k=WORN))
    return s


OUTFITS = {   # the royal outfit's options (one is picked; every royal animal then wears it alike)
    "crimson": dict(robe="a8243a", trim="ermine", chain=False),
    "sapphire": dict(robe="2a4aa8", trim="gold", chain=False, flecks=True),
    "amethyst": dict(robe="5a2f8a", trim="gold", chain=True),
}


def royal(at, outfit="crimson"):
    """The royal outfit is all worn pieces (regalia): nothing soft melts into the animal any more."""
    return []


def apply(kind, at):
    """The royal pieces of `kind` (king, queen, knight, steed) for an animal measured `at`."""
    if kind == "royal":
        return royal(at)
    if kind.startswith("royal:"):   # ("royal:sapphire": one of the outfit's options)
        return royal(at, kind.split(":")[1])
    if kind == "king":
        return crown((0, at["hy"] + at["hh"] * 0.95, at["hz"] - at["hl"] * 0.05), at["hw"] * 0.85) \
            + robe(at["yb"], at["rx"], at["ry"], at["rz"], VELVET_RED)
    if kind == "queen":
        return crown((0, at["hy"] + at["hh"] * 1.05, at["hz"] - at["hl"] * 0.1), at["hw"] * 0.75, points=3,
                     jewel=hx("3a7ad0")) \
            + robe(at["yb"], at["rx"], at["ry"], at["rz"], PURPLE)
    if kind == "knight":
        return knight(at)
    if kind == "steed":
        return steed(at)
    return []


def ring(c, R, r, n=12, k=4):
    """A level ring (a band round a leg, a crown's band): a torus lying flat, its middle at `c`."""
    vs, ts = [], []
    for i in range(n):
        a = 2 * math.pi * i / n
        for j in range(k):
            bb = 2 * math.pi * j / k
            rr = R + r * math.cos(bb)
            vs.append([c[0] + rr * math.cos(a), c[1] + r * math.sin(bb), c[2] + rr * math.sin(a)])
    for i in range(n):
        for j in range(k):
            a0, a1 = i * k + j, i * k + (j + 1) % k
            b0, b1 = ((i + 1) % n) * k + j, ((i + 1) % n) * k + (j + 1) % k
            ts += [[a0, a1, b0], [a1, b1, b0]]
    return np.array(vs, float), np.array(ts)


def ring_around(c, d, R, r, n=14, k=4):
    """A ring round an axis `d` (a collar round a neck that leans), its middle at `c`."""
    d = np.array(d, float); d /= np.linalg.norm(d)
    u = np.cross(d, [0.0, 1.0, 0.0] if abs(d[1]) < 0.9 else [1.0, 0.0, 0.0]); u /= np.linalg.norm(u); w = np.cross(d, u)
    vs, ts = [], []
    for i in range(n):
        a = 2 * math.pi * i / n
        out = math.cos(a) * u + math.sin(a) * w
        for j in range(k):
            bb = 2 * math.pi * j / k
            vs.append(np.array(c, float) + (R + r * math.cos(bb)) * out + r * math.sin(bb) * d)
    for i in range(n):
        for j in range(k):
            a0, a1 = i * k + j, i * k + (j + 1) % k
            b0, b1 = ((i + 1) % n) * k + j, ((i + 1) % n) * k + (j + 1) % k
            ts += [[a0, a1, b0], [a1, b1, b0]]
    return np.array(vs), np.array(ts)


def regalia(at, outfit="crimson"):
    """The hard pieces of the royal outfit (metal and stitched cuffs, crisp, not melted into the animal), the same on
    every royal animal: a gold crown with a velvet cap, pearls and jewels; a gold collar round the neck with a
    medallion; and on every leg a crimson velvet cuff, ermine at its top and a gold band at its foot."""
    hy, hz, hw, hh, hl = at["hy"], at["hz"], at["hw"], at["hh"], at["hl"]
    hard = []
    o = OUTFITS[outfit]
    velvet = hx(o["robe"])   # (the outfit's colour: its cap, mantle and cuffs alike)
    fur = GOLD if o["trim"] == "gold" else (0.98, 0.97, 0.94)
    r = hw * 0.9
    top = np.array([0.0, hy + hh * 0.9, hz - hl * 0.1])
    hard.append((sphere(top + (0, r * 0.45, 0), (r * 0.82, r * 0.55, r * 0.82), None, 8), velvet))   # the cap
    hard.append((ring(top + (0, r * 0.12, 0), r, r * 0.16), GOLD, "gold"))
    hard.append((ring(top + (0, r * 0.38, 0), r * 0.96, r * 0.1), GOLD_DARK, "gold"))
    for i in range(5):
        a = 2 * math.pi * i / 5 + math.pi / 2
        base = top + np.array([math.cos(a) * r, r * 0.3, math.sin(a) * r])
        tip = base + (0, r * 0.75, 0)
        hard.append((cone(base, tip, r * 0.2, 8), GOLD, "gold"))
        hard.append((sphere(tip, (r * 0.15,) * 3, None, 4), (0.97, 0.95, 0.9), "pearl"))
    for i, a in enumerate((-0.55, 0.0, 0.55)):
        hard.append((sphere(top + (math.sin(a) * r * 1.12, r * 0.14, math.cos(a) * r * 1.12), (r * 0.14, r * 0.16, r * 0.08),
                            None, 4), RUBY if i != 1 else hx("3a7ad0"), "pearl"))
    # The collar sits round the neck square to it (round the head's back where a pig has no neck), clear of the
    # fur, its medallion hanging at its lowest, most forward point (owner, 7 Dec: the necklace hid on some animals)
    nb, nr, d = np.array(at["neck"], float), at["neck_r"], np.array(at["neck_dir"], float)
    d /= np.linalg.norm(d)
    hard.append((ring_around(nb, d, nr, nr * 0.13), GOLD, "gold"))
    down = np.array([0.0, -1.0, 0.0]) - d * (-d[1]); down /= np.linalg.norm(down)
    pend = nb + down * nr * 1.08 + d * nr * 0.12
    hard.append((sphere(pend, (nr * 0.3, nr * 0.3, nr * 0.3), None, 6), GOLD, "gold"))
    hard.append((sphere(pend + down * nr * 0.06 + d * nr * 0.22, (nr * 0.15, nr * 0.15, nr * 0.15), None, 4), RUBY, "pearl"))
    if o.get("chain"):   # a second, longer chain lying lower on the chest
        hard.append((ring_around(nb - d * nr * 0.3, d, nr * 1.16, nr * 0.07), GOLD_DARK, "gold"))
    hard += mantle(at, outfit)
    for x, z in at["legs"]:   # a velvet cuff on every leg, ermine round its top, gold round its foot
        y0, lr = at["ankle"], at["leg_r"]
        hard.append((tube((x, y0, z), (x, y0 + lr * 2.2, z), lr * 1.28, lr * 1.38, 10), velvet))
        hard.append((ring((x, y0 + lr * 2.2, z), lr * 1.4, lr * 0.32), fur))
        hard.append((ring((x, y0, z), lr * 1.3, lr * 0.22), GOLD, "gold"))
    return hard


def _surface(body, origin, way, reach):
    """Where a ray from `origin` going `way` leaves the animal's skin (the field of its own shapes)."""
    lo, hi = 0.0, reach
    for _ in range(22):   # (bisect the field's crossing; the origin is inside, `reach` is outside)
        mid = (lo + hi) / 2
        if field((origin + way * mid)[None, :], body)[0] < 0:
            lo = mid
        else:
            hi = mid
    return origin + way * hi


def _grid(P, rows, cols, keep):
    """Triangles of a rows x cols grid of points `P` (row-major), only the cells `keep(r, c)` says, both faces."""
    T = []
    for r in range(rows - 1):
        for c in range(cols - 1):
            if keep(r, c):
                a, b, d, e = r * cols + c, r * cols + c + 1, (r + 1) * cols + c, (r + 1) * cols + c + 1
                T += [[a, d, b], [b, d, e]]
    return np.array(T) if T else np.zeros((0, 3), int)


def mantle(at, outfit="crimson"):
    """The royal mantle as cloth draped over the animal (owner, 7 Dec: "it looks as if the dress is not draped on the
    animals, it is just drawn"): across the body from the shoulders to the rump, it lies on the back, follows the
    body round to its widest, then falls straight down each side to a hem near the ground, flaring a little and
    gathering into soft folds as it falls; the hem and the front edge are ermine, a gold line runs above the hem."""
    body = at["shapes"]; yb, rx, ry, rz = at["yb"], at["rx"], at["ry"], at["rz"]
    # A bird wears it as a short cape over the back and the folded wings (owner, 7 Dec: down to the ground on a
    # round hen it looked weird): its hem stops just below the wings, clear of the legs
    low = yb - ry * at["cape"] if at.get("cape") else max(HEM_LOWEST, yb - ry * 1.9)
    o = OUTFITS[outfit]
    NZ, NA, ND = 18, 7, 6   # along the body; round the back to the widest (each side); the fall to the hem
    lift = 0.045             # the cloth's distance off the skin
    # From the shoulders, where the neck rises, to the rump, no further (owner, 7 Dec: it left a gap in front and ran
    # on past the back)
    zs = np.linspace(rz * at.get("mantle_front", 0.78), -rz * at.get("mantle_back", 0.9), NZ)
    rows = []
    for z in zs:
        origin = np.array([0.0, yb + ry * 0.05, z])
        if field(origin[None, :], body)[0] >= 0:   # (past the rump's end: keep the last cross-section's shape)
            origin = np.array([0.0, yb + ry * 0.05, max(z, zs[-1])])
        side_pts = []
        for sx in (-1, 1):
            arc = []
            for j in range(NA):
                th = (math.pi / 2) * j / (NA - 1)   # 0 at the top, pi/2 level out to the side
                way = np.array([sx * math.sin(th), math.cos(th), 0.0])
                p = _surface(body, origin, way, rx * 3.0)
                arc.append(p + way * lift)
            widest = max(range(NA), key=lambda j: abs(arc[j][0]))
            arc = arc[:widest + 1]
            top = arc[-1]
            fall = []
            for j in range(1, ND + 1):
                f = j / ND
                wave = math.sin(z * FOLDS + sx * 0.7)
                # (the hem rises and dips with the folds: cloth hanging, not a board's straight edge)
                y = top[1] + (low + (wave + 1.0) * ry * HEM_WAVE - top[1]) * f
                fold = wave * rx * FOLD_DEEP * f   # folds gather as it falls
                x = top[0] + sx * (rx * FLARE * f + fold)
                fall.append(np.array([x, y, z + rz * 0.05 * f * math.sin(z * FOLDS)]))
            side_pts.append(arc + fall)
        n = min(len(side_pts[0]), len(side_pts[1]))
        left, right = side_pts[0][:n], side_pts[1][:n]
        rows.append(list(reversed(left)) + right[1:])
    cols = min(len(r) for r in rows)
    rows = [r[:cols // 2] + r[len(r) - (cols - cols // 2):] if len(r) > cols else r for r in rows]
    P = np.array([p for r in rows for p in r])
    hem = max(2, cols // 9)   # the ermine hem: this many points in from each bottom edge
    def part(r, c):
        if c < hem or c >= cols - 1 - hem:
            return "ermine"
        if c < hem + 1 or c >= cols - 2 - hem:
            return "gold"
        if r == 0:
            return "ermine"   # the front edge
        return "velvet"
    # Both faces of the cloth, the inner one a hair nearer the body: drawn on the same points the two fought over
    # every pixel and the velvet came out speckled.
    inward = P - np.stack([np.zeros(len(P)), np.full(len(P), yb), P[:, 2]], 1)
    inward = -inward / np.maximum(np.linalg.norm(inward, axis=1), 1e-6)[:, None]
    both_sides = np.vstack([P, P + inward * CLOTH_THICK])
    out = []
    gilt = o["trim"] == "gold"   # (a gold hem in the ermine's place, with no tail-tips)
    for name, col in (("velvet", hx(o["robe"])), ("gold", GOLD), ("ermine", GOLD_DARK if gilt else (0.98, 0.97, 0.94))):
        T = _grid(P, NZ, cols, lambda r, c, name=name: part(r, c) == name)
        if len(T):
            out.append(((both_sides.copy(), np.vstack([T, T[:, ::-1] + len(P)])), col,
                        "cloth+gold" if name == "gold" or (gilt and name == "ermine") else "cloth"))
    for r in range(1, NZ, 2) if not gilt else []:   # the ermine's black tail-tips (a few triangles each)
        for c in (hem // 2, cols - 1 - hem // 2):
            way = P[r * cols + c] - np.array([0.0, P[r * cols + c][1], P[r * cols + c][2]])
            p = P[r * cols + c] + way / max(np.linalg.norm(way), 1e-6) * 0.02   # (standing just off the fur)
            out.append((sphere(p, (0.035, 0.06, 0.035), None, 3), (0.12, 0.11, 0.1), "cloth"))
    if o.get("flecks"):   # small gold flecks sewn over the velvet
        for r in range(2, NZ - 1, 3):
            for c in range(hem + 3, cols - hem - 3, 4):
                out.append((sphere(P[r * cols + c + (r // 3) % 2], (0.03, 0.03, 0.03), None, 2), GOLD, "cloth+gold"))
    return out
