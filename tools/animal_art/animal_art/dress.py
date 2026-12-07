"""Royal dress for the castle's animals (owner, 7 Dec: "very obviously royal: armour, a crown and a gown", each in
its role at court): the King (pig) in a crown and an ermine-trimmed robe, the Queen (chicken) in a tiara and a
cape, the Knight (goat) in a helmet with a plume and a breastplate, the Steed (horse) in a caparison, a face plate
and a plume. Pieces are soft shapes blended thinly (they read as worn, not grown), placed from each family's own
measures (`at`), so the rig carries them with the body and the head."""
import math

import numpy as np

from .geometry import cone, hx, sphere, tube
from .shapes import C, E, both

GOLD = hx("f2c230")
GOLD_DARK = hx("c8901c")
RUBY = hx("c8283a")
SILVER = hx("8e9aac")   # (steel: silver on a white coat vanished)
PURPLE = hx("5a2f8a")
VELVET_RED = hx("a8243a")
WORN = 0.02   # how thinly a piece melts into the animal: worn, not grown
FOLD = 0.08   # how a mantle's folds melt into each other: one cloth, its folds still read
HEM_LOWEST = 0.3   # a mantle's hem stays this far over the ground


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
    """The royal outfit every animal of the castle wears alike (owner, 7 Dec: "the animals in this theme have to
    have the same clothes"), designed as a king's coronation dress: a long velvet mantle hung from the shoulders,
    open at the chest, falling down both flanks almost to the ground and trailing past the tail, bordered all round
    in wide ermine; a gold clasp at the throat; and a tall crown, a velvet cap inside its band of jewels, its points
    tipped with pearls."""
    o = OUTFITS[outfit]
    yb, rx, ry, rz = at["yb"], at["rx"], at["ry"], at["rz"]
    hy, hz, hw, hh, hl = at["hy"], at["hz"], at["hw"], at["hh"], at["hl"]
    robe = np.array(hx(o["robe"])); gold = np.array(GOLD)
    low = max(HEM_LOWEST, yb - ry * 1.9)   # the hem: near the ground (a horse's long legs show below it)
    band = (yb - low) * 0.2
    def trim(P):
        return _ermine(P) if o["trim"] == "ermine" else np.repeat(gold[None, :], len(P), 0)
    def velvet(P):
        hem = P[:, 1] < low + band
        line = (P[:, 1] < low + band * 1.35) & ~hem   # a gold line above the ermine hem
        out = np.where(line[:, None], gold[None, :], robe[None, :])
        return np.where(hem[:, None], trim(P), out)
    # The mantle hangs like cloth (owner, 7 Dec: "it should flow down the body"): over the back, then down each
    # side as a row of soft folds from the back line to the hem, flaring a little as they fall, the front fold
    # bordered in ermine; and a short train falling behind the tail.
    s = [E((0, yb + ry * 0.62, -rz * 0.22), (rx * 1.0, ry * 0.7, rz * 1.0), velvet, k=FOLD, part="cloth")]
    folds = 7
    for side in (-1, 1):
        for i in range(folds):
            f = i / (folds - 1)
            z = rz * 0.5 - f * rz * 1.45
            top = np.array([side * rx * 0.72, yb + ry * 0.8, z])
            hem = np.array([side * rx * (1.2 + 0.1 * (i % 2)), low, z - rz * 0.1])   # (flaring as it falls)
            s.append(C(top, hem, rx * 0.2, rx * (0.27 + 0.05 * (i % 2)), trim if i == 0 else velvet, k=FOLD,
                       part="cloth"))
    for x in (-0.45, 0.0, 0.45):   # the train
        s.append(C((x * rx, yb + ry * 0.45, -rz * 0.92), (x * rx * 1.3, low, -rz * 1.35), rx * 0.22, rx * 0.3, velvet,
                   k=FOLD, part="cloth"))
    # (no ermine tippet over the shoulders: as a lump of its own it read as a blob at the neck, owner 7 Dec; the
    # mantle's own front edges carry the ermine there)
    return s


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


def ring(c, R, r, n=18, k=6):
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


def regalia(at):
    """The hard pieces of the royal outfit (metal and stitched cuffs, crisp, not melted into the animal), the same on
    every royal animal: a gold crown with a velvet cap, pearls and jewels; a gold collar round the neck with a
    medallion; and on every leg a crimson velvet cuff, ermine at its top and a gold band at its foot."""
    hy, hz, hw, hh, hl = at["hy"], at["hz"], at["hw"], at["hh"], at["hl"]
    hard = []
    r = hw * 0.9
    top = np.array([0.0, hy + hh * 0.9, hz - hl * 0.1])
    hard.append((sphere(top + (0, r * 0.45, 0), (r * 0.82, r * 0.55, r * 0.82), None, 10), VELVET_RED))   # the cap
    hard.append((ring(top + (0, r * 0.12, 0), r, r * 0.16), GOLD))
    hard.append((ring(top + (0, r * 0.38, 0), r * 0.96, r * 0.1), GOLD_DARK))
    for i in range(5):
        a = 2 * math.pi * i / 5 + math.pi / 2
        base = top + np.array([math.cos(a) * r, r * 0.3, math.sin(a) * r])
        tip = base + (0, r * 0.75, 0)
        hard.append((cone(base, tip, r * 0.2, 8), GOLD))
        hard.append((sphere(tip, (r * 0.15,) * 3, None, 6), (0.97, 0.95, 0.9)))   # a pearl
    for i, a in enumerate((-0.55, 0.0, 0.55)):
        hard.append((sphere(top + (math.sin(a) * r * 1.12, r * 0.14, math.cos(a) * r * 1.12), (r * 0.14, r * 0.16, r * 0.08),
                            None, 6), RUBY if i != 1 else hx("3a7ad0")))
    nb, nr = np.array(at["neck"], float), at["neck_r"]
    hard.append((ring(nb, nr * 1.08, nr * 0.14), GOLD))   # the collar
    pend = nb + np.array([0.0, -nr * 0.45, nr * 1.05])
    hard.append((sphere(pend, (nr * 0.34, nr * 0.34, nr * 0.1), None, 10), GOLD))
    hard.append((sphere(pend + (0, 0, nr * 0.08), (nr * 0.16, nr * 0.16, nr * 0.06), None, 8), RUBY))
    for x, z in at["legs"]:   # a velvet cuff on every leg, ermine round its top, gold round its foot
        y0, lr = at["ankle"], at["leg_r"]
        hard.append((tube((x, y0, z), (x, y0 + lr * 2.2, z), lr * 1.28, lr * 1.38, 10), VELVET_RED))
        hard.append((ring((x, y0 + lr * 2.2, z), lr * 1.4, lr * 0.32), (0.98, 0.97, 0.94)))
        hard.append((ring((x, y0, z), lr * 1.3, lr * 0.22), GOLD))
    return hard
