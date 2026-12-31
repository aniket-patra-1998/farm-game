"""One bird template, many kinds: chickens, turkeys, ducks, the swan and the goose. A kind is a row of settings."""
import numpy as np
import math
from ..geometry import blade, cone, hx, loft, sphere, tube
from ..shapes import C, E, both, plumage, shingle
from ..dress import regalia

LUMPS = False    # feathers shaped one by one over the body and neck: now drawn on (export.weave_of; owner, 22 Dec)
FEATHER = 1.4    # every bird's feathers are drawn this much bigger than its row gives: fewer, each one whole on the mesh


# ---------------------------------------------------------------- one bird template, many kinds
# A bird is a row too: build, legs, neck (length, thickness at each end), head, the kind of tail, beak and feet, and
# the plumage. Chickens, turkeys, ducks, the swan and the goose all come from this one function.
_H = dict(body=(0.85, 0.95, 1.15), legs=0.85, neck=(1.0, 0.5, 0.42), neck_lean=0.42, head=(0.5, 0.5, 0.54), tail="hen", tail_k=1.0,
          comb=1.0, wattle=1.0, beak="beak", beak_short=0.68, feet="toes", feathers=0.3, rel=0.35)


_T = dict(body=(1.15, 1.2, 1.3), legs=0.95, neck=(1.05, 0.42, 0.32), neck_lean=0.35, head=(0.42, 0.44, 0.47), tail="fan", fan_r=1.8,
          snood=True, beak="beak", beak_col="e8c060", leg_col="b8862e", feet="toes", head_col="dcb6c2", feathers=0.47, rel=0.55)


_D = dict(body=(0.85, 0.75, 1.3), legs=0.6, neck=(1.05, 0.42, 0.36), neck_lean=0.34, head=(0.5, 0.48, 0.54), tail="duck", beak="bill",
          feet="web", feathers=0.3, rel=0.38)


BIRDS = {
    "chicken": dict(_H, coat="fbfaf4", wing="ece8dc"),
    "brown chicken": dict(_H, coat="a8703e", coat2="d9b083", pattern="breast", tail_col="6a4022", wing="925c30"),
    "red chicken": dict(_H, coat="9c3a22", tail_col="2c2a30", wing="842e1a", tail_k=1.1),
    "grey chicken": dict(_H, coat="c9cdd3", coat2="868b93", pattern="barred", tail_col="6c7178"),
    "black chicken": dict(_H, coat="302e34", wing="26242a", tail_col="1f4a44", tail_k=1.3, comb=1.25),
    "golden chicken": dict(_H, coat="f2c230", coat2="fbe690", pattern="hackle", tail_col="a8701a", wing="dba520"),
    "cornish chicken": dict(_H, body=(1.0, 0.96, 1.12), legs=0.68, coat="c08a4a", coat2="2b2420", pattern="laced", comb=0.6, tail_k=0.72,
                            tail_col="3a2c22", leg_gap=1.25),
    "turkey": dict(_T, coat="8a5a3c", wing="6e452c", fan_tip="f4ece0"),
    "wild turkey": dict(_T, body=(1.05, 1.1, 1.36), legs=1.15, coat="5a3a22", wing="8a6a2e", fan_tip="c0703a", head_col="a9bbd6"),
    "baby turkey": dict(body=(0.8, 0.8, 0.92), legs=0.5, neck=(0.45, 0.46, 0.42), neck_lean=0.3, head=(0.58, 0.56, 0.6), tail="none",
                        beak="beak", beak_k=0.7, beak_col="e8c060", leg_col="d9a05a", feet="toes", coat="a07a5a", coat2="ecd7ae",
                        pattern="chick", fluff=True, wing_k=0.6, eye_k=1.28, rel=0.2),
    "duck": dict(_D, coat="fbfaf4", wing="ebe7da"),
    "belted duck": dict(_D, coat="302e34", coat2="f4f1ea", pattern="belt", wing="302e34"),
    "swan": dict(_D, body=(0.92, 0.78, 1.42), legs=0.55, neck=(3.0, 0.3, 0.2), neck_curve=True, head=(0.38, 0.36, 0.48), tail="swan",
                 coat="fbfaf4", wing="f4f1e8", wing_lift=0.16, wing_plain=True, beak_col="f2702a", knob=True, leg_col="45454a", rel=0.44),
    "ugly duckling": dict(body=(0.8, 0.76, 0.98), legs=0.42, neck=(0.5, 0.42, 0.38), neck_lean=0.3, head=(0.56, 0.54, 0.58), tail="none",
                          beak="bill", beak_k=0.8, beak_col="606066", leg_col="606066", feet="web", coat="9a9a8a", coat2="cfcfc2",
                          pattern="chick", fluff=True, scruffy=True, wing_k=0.6, eye_k=1.28, rel=0.2),
    # a duck's young, for show only (the duck pond's ducklings in a line behind their mother: owner, 17 Dec)
    "duckling": dict(body=(0.8, 0.76, 0.98), legs=0.42, neck=(0.5, 0.42, 0.38), neck_lean=0.3, head=(0.56, 0.54, 0.58),
                     tail="none", beak="bill", beak_k=0.8, beak_col="f0a040", leg_col="e8963a", feet="web", coat="f8d84a",
                     coat2="fff0a8", pattern="chick", fluff=True, wing_k=0.6, eye_k=1.28, rel=0.2),
    "goose": dict(_D, body=(0.9, 0.85, 1.45), legs=0.78, neck=(1.8, 0.4, 0.3), neck_lean=0.29, head=(0.44, 0.42, 0.5), coat="f4f4f4",
                  wing="e2e2e2", feathers=0.34, rel=0.56),
}


# Songbirds (owner, 9 Dec: the farm's wild birds as proper models, on the template every bird here is made from): a
# plump body on short legs, a big head on next to no neck, a short pointed beak and a straight tail held a little up.
_S = dict(body=(0.74, 0.76, 0.98), legs=0.42, neck=(0.34, 0.5, 0.46), neck_lean=0.5, head=(0.64, 0.62, 0.66), tail="song", tail_k=1.5, wing_k=0.9,
          beak="beak", beak_k=1.25, feet="toes", feathers=0.0, eye_k=1.5, lid=0.72, rel=0.12)   # (owner, 17 Dec: a bit smaller)
BIRDS.update({
    "sparrow": dict(_S, coat="9a6f48", coat2="eadcc4", pattern="breast", wing="6f4c30", tail_col="5d4029", beak_col="6b5a4a", leg_col="c79a78"),
    "robin": dict(_S, coat="7d7468", coat2="e2673a", pattern="breast", wing="655d53", tail_col="57504a", beak_col="e8b04a", leg_col="8a6a55"),
    "bluebird": dict(_S, coat="4f86d9", coat2="f0a068", pattern="breast", wing="3c6cbc", tail_col="3562ad", beak_col="3a3a42", leg_col="4a4a52"),
    "cardinal": dict(_S, coat="d8322a", wing="b82720", tail_col="a8221c", beak_col="f08a3a", leg_col="a8684a", crest=True, mask="2a2024"),
    "goldfinch": dict(_S, coat="f4cf3a", wing="2c2a30", tail_col="2c2a30", beak_col="f0a070", leg_col="c79a78", cap="2c2a30"),
    "blackbird": dict(_S, coat="2e2c33", wing="26242a", tail_col="222026", beak_col="f2b02a", leg_col="5a4a42"),
    # (the fruit trees' visitor: tiny, green, a red throat, a long thin beak)
    "hummingbird": dict(_S, body=(0.6, 0.62, 0.88), coat="1f9d6e", coat2="eef2e6", pattern="breast", wing="3a5a52", tail_col="2c4a42",
                        beak_col="2a2a2e", leg_col="4a4a52", beak_k=0.9, beak_long=2.6, beak_thin=0.45, mask="d43a5c", tail_k=1.0, rel=0.085),
})


def chunky_bird(b, body=0.9, girth=1.08, legs=0.72, head=1.3, neck=(0.8, 1.12), eye=1.25):
    """The approved chicken shape: a bigger head, a rounder body and shorter legs, by one rule for every chicken."""
    y = dict(b); rx, ry, rz = b["body"]; nl, n1, n2 = b["neck"]
    y.update(body=(rx * girth, ry * girth, rz * body), legs=b["legs"] * legs, head=tuple(v * head for v in b["head"]),
             neck=(nl * neck[0], n1 * neck[1], n2 * neck[1]), eye_k=b.get("eye_k", 1.15) * eye / 1.12,
             comb=b.get("comb", 0) * 1.15, wattle=b.get("wattle", 0) * 1.1, lid=0.72)
    return y


def round_duck(b, head=1.15, neck=0.75):
    """A duck by the songbirds' rule (owner, 17 Dec): a bigger, rounder head on a shorter neck. Its eyes stay the size
    they were ("keep the eyes as is"): the eye's share of the head shrinks as the head grows."""
    y = dict(b); nl, n1, n2 = b["neck"]
    y.update(head=tuple(v * head for v in b["head"]), neck=(nl * neck, n1, n2), eye_k=b.get("eye_k", 1.15) / head)
    return y


for _n in list(BIRDS):
    if _n.endswith("chicken"):
        BIRDS[_n] = chunky_bird(BIRDS[_n])
    elif "duck" in _n and BIRDS[_n]["beak"] == "bill":
        BIRDS[_n] = round_duck(BIRDS[_n])


# The chicken breeding line's father and young (owner's pick, 5 Dec: the white rooster and the plain yellow chick):
# white, so every coat colour takes on him as on the hen; a rooster by his tall comb, paired wattles and sickle tail.
_HEN = BIRDS["chicken"]
BIRDS["rooster"] = dict(_HEN, tail="sickle", tail_k=1.15, comb=1.45, comb_n=5, wattle=1.5, legs=_HEN["legs"] * 1.12,
                        neck=(_HEN["neck"][0] * 1.15, _HEN["neck"][1], _HEN["neck"][2]), neck_lean=0.3,
                        tail_col="2c2a30", sheen="1f4a44", rel=0.4)
BIRDS["chick"] = dict(body=(0.8, 0.8, 0.9), legs=0.48, neck=(0.42, 0.46, 0.42), neck_lean=0.3, head=(0.6, 0.58, 0.62),
                      tail="none", beak="beak", beak_k=0.65, beak_col="f2a33a", leg_col="f2a33a", feet="toes",
                      coat="f8dc5a", fluff=True, wing_k=0.55, eye_k=1.32, rel=0.17)


def true_fowl(b, cock=False):
    """A hen's or a rooster's head as it is (owner, 31 Dec, his rooster): small, one line from the breast up the neck
    into the beak, the comb rooted along the skull, the wattles under the beak, bare red skin round the eye."""
    y = dict(b); nl, _n1, _n2 = b["neck"]
    y.update(fowl=True, head=(0.4, 0.43, 0.5), neck=(nl * (1.42 if cock else 1.12), 0.7 if cock else 0.68, 0.38),
             neck_lean=0.26 if cock else 0.38, comb_n=6 if cock else 4, comb=0.46 if cock else 0.24, wattle=0.44 if cock else 0.22, eye_k=1.42, beak_col=b.get("beak_col", "e0a24a"))
    return y


def soft_bill(b, head, neck, **more):
    """A duck's or a goose's head as it is (owner, 31 Dec, his duck): the forehead runs in one curve into a broad bill
    held a little down, on a slim curved neck, and the body itself runs out into the tail."""
    return dict(b, softbill=True, head=head, neck=neck, s_neck=True, eye_k=0.94, tail="taper", **more)


def bare_head(b):
    """A turkey's: a small bare head on a bare curved neck, a snood over the hooked beak and a full red wattle."""
    nl = b["neck"][0]
    return dict(b, fowl=True, head=(0.33, 0.35, 0.42), neck=(nl * 1.12, 0.46, 0.22), s_neck=True, comb=0.0, comb_n=0,
                wattle=0.5, eye_k=1.34)


for _n in list(BIRDS):
    if _n.endswith("chicken") or _n == "rooster":
        BIRDS[_n] = true_fowl(BIRDS[_n], _n == "rooster")
for _n in ("turkey", "wild turkey"):
    BIRDS[_n] = bare_head(BIRDS[_n])
for _n in ("duck", "belted duck"):
    BIRDS[_n] = soft_bill(BIRDS[_n], (0.39, 0.43, 0.47), (1.12, 0.5, 0.24), body=(0.86, 0.82, 1.2), legs=0.66)
BIRDS["goose"] = soft_bill(BIRDS["goose"], (0.34, 0.37, 0.44), (1.85, 0.48, 0.21), beak_k=1.05, eye_t=0.42)


def _fowl_head(b, hy, hz, hw, hh, hl, acc, beakc):
    """The hard parts of a fowl's head: its hooked beak, comb, wattles and ear lobes."""
    red = np.array(acc) * 0.92; out = []; by, bz = hy - 0.02, hz + hl * 0.86
    out.append((loft([(0, by + 0.02, bz - 0.14), (0, by + 0.02, bz + 0.04), (0, by - 0.03, bz + 0.2), (0, by - 0.13, bz + 0.33), (0, by - 0.22, bz + 0.36)],
                     (0.15, 0.13, 0.09, 0.05, 0.012), (0.12, 0.105, 0.08, 0.05, 0.012), 6, True), beakc))
    out.append((loft([(0, by - 0.1, bz - 0.12), (0, by - 0.115, bz + 0.05), (0, by - 0.15, bz + 0.21)], (0.11, 0.09, 0.02), (0.06, 0.05, 0.015), 6, True),
                tuple(np.array(beakc) * 0.8)))
    if b.get("snood"):   # (over the beak and down one side)
        out.append((loft([(0, by + 0.12, bz - 0.06), (0.07, by + 0.13, bz + 0.1), (0.13, by - 0.02, bz + 0.2), (0.14, by - 0.24, bz + 0.2), (0.13, by - 0.4, bz + 0.17)],
                         (0.05, 0.065, 0.065, 0.07, 0.03), (0.05, 0.065, 0.065, 0.07, 0.03)), tuple(red)))
    ck, n = b["comb"], b["comb_n"]; root, tip, thick = [], [], []; steps = n * 2 + 1 if n else 0
    for i in range(steps):
        f = i / (steps - 1); a = math.radians(22 + 146 * f); ca, sa = math.cos(a), math.sin(a)
        ry, rz = hy + hh * 0.9 * sa, hz + hl * 0.92 * ca
        tall = ck * (0.4 + 0.8 * math.sin(math.pi * (0.1 + 0.78 * f))) * (1.0 if i % 2 else 0.56)
        if i in (0, steps - 1):
            tall = ck * 0.12
        lean = math.radians(-14 + 74 * f); up = 0.75 * np.array([math.cos(lean), -math.sin(lean)]) + 0.25 * np.array([sa, ca]); up /= np.linalg.norm(up)   # (upright over the beak, swept back behind)
        root.append((ry - 0.05 * sa, rz - 0.05 * ca)); tip.append((ry + tall * up[0], rz + tall * up[1]))
        thick.append(0.085 * (0.7 + 0.5 * math.sin(math.pi * f)))
    if n:
        out.append((blade(root, tip, thick), tuple(red)))
    w = b["wattle"]
    for sx in (-1, 1):
        x = sx * 0.095; y0, z0 = hy - hh * 0.36, hz + hl * 0.84
        out.append((loft([(x, y0 + 0.06, z0 - 0.02), (x * 1.1, y0 - w * 0.3, z0 + 0.03), (x * 1.15, y0 - w * 0.75, z0 + 0.02), (x * 1.05, y0 - w * 1.05, z0 - 0.02)],
                         (0.04, 0.065, 0.085, 0.03), (0.07, 0.11, 0.16, 0.05), 5, True), tuple(red)))
        if n:
            lx, ly, lz = sx * hw * 0.93, hy - hh * 0.3, hz - hl * 0.22
            out.append((loft([(lx, ly + 0.1, lz), (lx, ly, lz), (lx, ly - 0.1, lz)], (0.02, 0.05, 0.02), (0.05, 0.085, 0.05), 6), (0.95, 0.9, 0.84)))
    return [tuple(q) + ("whole",) for q in out]


def bird_t(b):
    coat = np.array(hx(b["coat"])); rx, ry, rz = b["body"]; ll = b["legs"]; pat = b.get("pattern", "solid")
    acc = hx(b.get("accent", "e2453c")); legc = hx(b.get("leg_col", "f2a33a")); beakc = hx(b.get("beak_col", "f2a33a"))
    wingc = np.array(hx(b["wing"])) if b.get("wing") else coat * 0.9
    tailc = np.array(hx(b["tail_col"])) if b.get("tail_col") else coat * 0.84
    c2 = np.array(hx(b["coat2"])) if b.get("coat2") else coat * 0.6
    yb = ll + ry * 0.8
    bodyc = breastc = neckc = tuple(coat); headc = hx(b["head_col"]) if b.get("head_col") else tuple(coat); wingf = tuple(wingc)
    if pat == "barred":
        bodyc = breastc = neckc = wingf = lambda P: np.where((np.sin(P[:, 1] * 19 + P[:, 2] * 8) > 0.0)[:, None], coat[None, :], c2[None, :])
    elif pat == "laced":
        # every feather edged in black: a staggered grid of dark flecks
        bodyc = breastc = wingf = lambda P: np.where((np.sin(P[:, 1] * 15) * np.sin(P[:, 2] * 15 + P[:, 1] * 7) > 0.45)[:, None], c2[None, :], coat[None, :])
    elif pat == "belt":
        bodyc = breastc = wingf = lambda P: np.where((np.abs(P[:, 2] - rz * 0.02) < rz * 0.3)[:, None], c2[None, :], coat[None, :])
    elif pat == "breast":
        breastc = tuple(c2); bodyc = lambda P: np.where((P[:, 1] < yb - ry * 0.35)[:, None], c2[None, :], coat[None, :])
        if b.get("tail") == "song":   # a songbird's breast: the whole front, up to the throat
            neckc = lambda P: np.where((P[:, 2] > rz * 0.7)[:, None], c2[None, :], coat[None, :])
    elif pat == "hackle":
        neckc = tuple(c2)
    elif pat == "chick":
        # down: a pale belly and face, darker stripes along the back and over the crown
        dk = coat * 0.66
        stripe = lambda P: (np.abs(P[:, 0]) < 0.14) | ((np.abs(P[:, 0]) > 0.4) & (np.abs(P[:, 0]) < 0.56))
        bodyc = lambda P: np.where((P[:, 1] < yb - ry * 0.15)[:, None], c2[None, :], np.where((stripe(P) & (P[:, 1] > yb + ry * 0.45))[:, None], dk[None, :], coat[None, :]))
        breastc = tuple(c2); neckc = tuple(coat * 0.5 + c2 * 0.5)
    s = [E((0, yb, 0), (rx, ry, rz), bodyc), E((0, yb + ry * 0.1, rz * 0.42), (rx * 0.92, ry * 0.98, rz * 0.6), breastc),
         E((0, yb + ry * 0.18, -rz * 0.5), (rx * 0.8, ry * 0.76, rz * 0.55), bodyc)]
    nl, nr1, nr2 = b["neck"]; lean = b.get("neck_lean", 0.4)
    nb = np.array([0.0, yb + ry * 0.42, rz * 0.65])
    if b.get("neck_curve"):
        pts = [nb + nl * np.array([0.0, yy, zz]) for yy, zz in ((0, 0), (0.15, 0.2), (0.36, 0.27), (0.58, 0.17), (0.78, 0.06), (0.94, 0.05), (1.02, 0.15))]
    elif b.get("s_neck"):   # (up from a full chest, back a little, and forward into the head: owner's duck, 31 Dec)
        pts = [nb + nl * np.array([0.0, yy, zz]) for yy, zz in ((-0.14, -0.1), (0.14, 0.1), (0.38, 0.12), (0.6, 0.02), (0.8, -0.04), (0.98, 0.02))]
    else:
        pts = [nb, nb + nl * np.array([0.0, math.cos(lean), math.sin(lean)])]
    if b.get("snood"):
        top = pts[-1][1]; red = np.array(acc) * 0.95
        neckc = lambda P: np.where((P[:, 1] > top - 0.5)[:, None], red[None, :], coat[None, :])
    for i in range(len(pts) - 1):
        f0, f1 = i / (len(pts) - 1), (i + 1) / (len(pts) - 1)
        s.append(C(pts[i], pts[i + 1], nr1 + (nr2 - nr1) * f0, nr1 + (nr2 - nr1) * f1, neckc, k=0.22 if i == 0 else 0.1))
    nt = pts[-1]; hw, hh, hl = b["head"]
    hc = nt + np.array([0.0, hh * 0.5, hl * 0.22]); hy, hz = hc[1], hc[2]; f = hh / 0.5
    if pat == "chick":
        headf = lambda P: np.where(((np.abs(P[:, 0]) < 0.15) & (P[:, 1] > hy + hh * 0.35))[:, None], (coat * 0.66)[None, :], (coat * 0.35 + c2 * 0.65)[None, :])
    elif pat == "hackle":
        headf = tuple(coat * 0.5 + c2 * 0.5)
    else:
        headf = headc
    if b.get("cap"):   # a dark cap over the crown
        capc = np.array(hx(b["cap"])); plainc = np.array(headc)
        headf = lambda P: np.where((P[:, 1] > hy + hh * 0.3)[:, None], capc[None, :], plainc[None, :])
    if b.get("mask"):   # a dark mask round the beak
        maskc = np.array(hx(b["mask"])); plainc = np.array(headc)
        headf = lambda P: np.where(((P[:, 2] > hz + hl * 0.5) & (P[:, 1] < hy + hh * 0.35))[:, None], maskc[None, :], plainc[None, :])
    s.append(E(hc, (hw, hh, hl), headf, head=True))
    # the face runs forward into the beak (owner, 17 Dec: a beak "glued to a small white ball"): a soft brow-to-beak
    # mass that tapers the head toward its front, and the beak's own root in the skin, so the beak grows out of it
    # (part "face": the face is drawn on the skin without them, so the eyes are exactly as before: owner, "keep the
    # eyes as is"; build's bare_face)
    if b.get("softbill"):
        s.append(C((0, hy + hh * 0.1, hz + hl * 0.1), (0, hy - hh * 0.16, hz + hl * 0.86), hh * 0.76, 0.19, headf, head=True, k=0.14))
    elif b["beak"] == "bill":
        s.append(E((0, hy - 0.06 * f, hz + hl * 0.55), (hw * 0.62, hh * 0.55, hl * 0.6), headf, k=0.14, part="face"))
        s.append(E((0, hy - 0.12 * f, hz + hl * 0.88), (0.2 * f * b.get("beak_k", 1.0), 0.1 * f * b.get("beak_k", 1.0),
                   0.14 * f * b.get("beak_k", 1.0)), beakc, k=0.07, part="face"))
    if b.get("fowl"):   # (the brow runs down into the beak: no ball)
        s.append(C((0, hy + hh * 0.05, hz + hl * 0.2), (0, hy - 0.02, hz + hl * 0.92), hh * 0.72, 0.13, headf, head=True, k=0.12))
        s.append(C(nt - (nt - nb) * 0.35, (0, hy - hh * 0.1, hz - hl * 0.25), nr2 * 1.12, hh * 0.8, neckc, k=0.16))
    elif b["beak"] == "beak":
        s.append(E((0, hy - 0.05 * f, hz + hl * 0.5), (hw * 0.6, hh * 0.58, hl * 0.62), headf, k=0.14, part="face"))
        s.append(E((0, hy - 0.1 * f, hz + hl * 0.86), (0.15 * f * b.get("beak_k", 1.0), 0.12 * f * b.get("beak_k", 1.0),
                   0.16 * f * b.get("beak_k", 1.0)), beakc, k=0.07, part="face"))
    if b.get("crest"):   # a pointed crest swept back from the crown
        s.append(E((0, hy + hh * 0.95, hz - hl * 0.3), (0.1, hh * 0.62, 0.17), tuple(coat), rx=-0.55, k=0.08))
    # wings: a folded wing on each side with three long feathers stepping back behind it
    wk = b.get("wing_k", 1.0); wy = yb + ry * (0.12 + b.get("wing_lift", 0.0))
    s += both(E, (rx * 0.9, wy, -rz * 0.05), (0.22, ry * 0.6 * wk, rz * 0.66 * wk), wingf, k=0.08, part="wing")
    dkw = (lambda i: tuple(wingc * (0.93 - 0.06 * i))) if (pat not in ("barred", "laced", "belt") and not b.get("wing_plain")) else (lambda i: wingf)
    fs = b.get("feathers", 0.0) * FEATHER
    if fs > 0:
        # real plumage: tiles of feathers over the back, sides and breast; a ruff where the neck meets the body; and
        # a wing made of two rows of short feathers with three long ones behind
        parts = [((0, yb, 0), (rx, ry, rz)), ((0, yb + ry * 0.1, rz * 0.42), (rx * 0.92, ry * 0.98, rz * 0.6)),
                 ((0, yb + ry * 0.18, -rz * 0.5), (rx * 0.8, ry * 0.76, rz * 0.55))]
        wyz = np.array([wy, -rz * 0.05]); wr = np.array([ry * 0.6 * wk, rz * 0.66 * wk]) * 0.92
        under_wing = lambda P: abs(P[0]) > rx * 0.55 and np.linalg.norm((P[1:] - wyz) / wr) < 1
        size = (fs * 0.36, fs * 0.9, fs * 1.3)
        nr_ = max(4, int(round(rz * 1.5 / (size[2] * 0.95))))
        if LUMPS:
            s += plumage(parts, np.linspace(-rz * 0.74, rz * 0.74, nr_), size, bodyc, skip=under_wing, tilt=0.36)
        ax = pts[1] - pts[0]; ax = ax / np.linalg.norm(ax)
        for ri, (fr, sc) in enumerate(((0.12, 1.0), (0.5, 0.8)) if LUMPS else ()):
            cen = pts[0] + (pts[1] - pts[0]) * fr; rr = (nr1 + (nr2 - nr1) * fr / max(1, len(pts) - 1)) * 0.96
            e1 = np.cross(ax, [1.0, 0, 0]); e1 /= np.linalg.norm(e1); e2 = np.cross(ax, e1)
            for j in range(8):
                a = 2 * math.pi * (j + 0.5 * ri) / 8; nrm = math.cos(a) * e1 + math.sin(a) * e2
                s.append(shingle(cen + nrm * rr, nrm, -ax, (fs * 0.32 * sc, fs * 0.66 * sc, fs * 1.1 * sc), neckc, 0.34))
        wxr, wyr, wzr = 0.22, ry * 0.6 * wk, rz * 0.66 * wk
        for sx in (-1, 1):
            wc = np.array([sx * rx * 0.9, wy, -rz * 0.05])

            def on_wing(dy, dz):
                q = max(0.05, 1 - dy * dy - dz * dz)
                P = wc + np.array([sx * wxr * math.sqrt(q), dy * wyr, dz * wzr]); return P, (P - wc) / np.array([wxr, wyr, wzr]) ** 2
            for dz, rows_ in ((0.42, (0.3, -0.3)), (-0.02, (0.42, -0.05, -0.5)), (-0.44, (0.36, -0.2))):
                for dy in rows_:
                    P, nrm = on_wing(dy, dz)
                    s.append(dict(shingle(P, nrm, (0, -0.25, -1), (0.095, wyr * 0.32, wzr * 0.34), wingf, 0.32), part="wing"))
            for i, dy in enumerate((0.42, 0.05, -0.32)):
                P, nrm = on_wing(dy, -0.7)
                s.append(shingle(P, nrm, (0, -0.1 + 0.18 * (1 - i), -1), (0.1, wyr * 0.2, wzr * 0.52), dkw(2), 0.16))
    for i in range(3 if (wk >= 1 and fs == 0) else 0):
        s += both(E, (rx * (0.9 - 0.07 * i), wy - ry * 0.1 + 0.1 * i + ry * b.get("wing_lift", 0.0) * 0.6 * i, -rz * (0.46 + 0.17 * i)),
                  (0.15, ry * (0.36 - 0.05 * i), rz * 0.36), dkw(i + 1), k=0.05, part="wing")
    # tail
    tk = b.get("tail_k", 1.0); tail = b["tail"]
    if tail == "hen":
        base = np.array([0.0, yb + ry * 0.4, -rz * 0.78])
        for i, a in enumerate((0.2, 0.52, 0.86)):
            L = tk * (1.25 - 0.14 * i)
            s.append(E(base + L * 0.5 * np.array([0.0, math.cos(a), -math.sin(a)]), (0.2 * tk, L * 0.55, 0.27 * tk), tuple(tailc * (1 - 0.05 * i)), rx=-a, k=0.06))
        s += both(E, tuple(base + np.array([0.22, 0.42 * tk, -0.3 * tk])), (0.15, 0.5 * tk, 0.25 * tk), tuple(tailc * 0.92), rx=-0.6, k=0.06)
    elif tail == "sickle":   # a rooster's: long arched sickle feathers over shorter coverts
        base = np.array([0.0, yb + ry * 0.45, -rz * 0.72]); sk = tk * b.get("sickle", 1.0); sheen = np.array(hx(b.get("sheen", "1f4a44")))
        for i, a in enumerate((0.15, 0.45, 0.75)):   # coverts
            L = tk * (1.0 - 0.1 * i)
            s.append(E(base + L * 0.5 * np.array([0.0, math.cos(a), -math.sin(a)]), (0.18 * tk, L * 0.5, 0.24 * tk), tuple(tailc * (1 - 0.06 * i)), rx=-a, k=0.06))
        # the plumes: broad at the root, up and over in one full curve, tapering to a tip that still points back
        for j, (side, reach, lift) in enumerate(((0.0, 1.0, 1.0), (0.2, 0.86, 0.84), (-0.2, 0.86, 0.84), (0.1, 0.62, 0.62), (-0.1, 0.62, 0.62))):
            pts = [base + np.array([side * 0.6, 0.0, 0.0])]
            for t in np.linspace(1.0 / 5, 1.0, 5):
                ang = math.pi * 0.74 * t
                pts.append(base + np.array([side * (1 + 0.7 * t), lift * sk * 1.65 * math.sin(ang) + 0.1, -reach * sk * (0.15 + 1.25 * t * t + 0.2 * t)]))
            colour = tuple(sheen if j < 3 else tailc * 0.9); wide = np.array([0.2, 0.23, 0.22, 0.19, 0.14, 0.07]) * tk
            for i, (a_, b_) in enumerate(zip(pts[:-1], pts[1:])):
                s.append(C(a_, b_, wide[i], wide[i + 1], colour, k=0.07, part="tail"))
    elif tail == "song":   # a songbird's: one straight narrow tail, held a little up
        L = 0.95 * tk
        base = np.array([0.0, yb + ry * 0.28, -rz * 0.8])
        for side, shade in ((-1.0, 0.92), (1.0, 0.92), (0.0, 1.0)):   # two outer feathers a little apart under a middle one
            s.append(E(base + L * 0.5 * np.array([side * rx * 0.2, 0.26 + 0.03 * abs(side), -0.96]), (rx * 0.24, 0.08, L * (0.62 - 0.05 * abs(side))),
                       tuple(tailc * shade), rx=-0.26, ry=side * 0.16, k=0.05, part="tail"))
    elif tail == "taper":   # (the body itself runs out into the tail, a little up)
        s.append(C((0, yb + ry * 0.12, -rz * 0.45), (0, yb + ry * 0.62, -rz * 1.42), ry * 0.66, 0.1, bodyc, k=0.2))
    elif tail == "duck":
        s.append(E((0, yb + ry * 0.38, -rz * 0.95), (rx * 0.42, 0.22, 0.52), tuple(tailc), rx=0.45, k=0.12))
    elif tail == "swan":
        s.append(E((0, yb + ry * 0.3, -rz * 0.98), (rx * 0.4, 0.24, 0.62), tuple(coat), rx=0.35, k=0.14))
    elif tail == "fan":
        # a fan of broad flat feathers, each whole from its root to its rounded tip and banded: pale edge, dark bar, coat
        base = np.array([0.0, yb + ry * 0.1, -rz * 0.66]); R = b["fan_r"] * 1.16; tip = np.array(hx(b["fan_tip"])); dk = coat * 0.5

        def fanc(P):
            d = np.linalg.norm(P - base, axis=1) / R
            return np.where((d > 0.87)[:, None], tip[None, :], np.where((d > 0.74)[:, None], dk[None, :], np.where((d > 0.62)[:, None], (coat * 1.12)[None, :], (coat * 0.8)[None, :])))
        for a in np.linspace(-1.45, 1.45, 9):   # (a stem that widens into a round end)
            way = np.array([math.sin(a), math.cos(a), -0.22]); lean = dict(rz=-a, rx=-0.2 * math.cos(a), k=0.05, part="fan")
            s.append(E(base + way * R * 0.44, (R * 0.17, R * 0.44, 0.14), fanc, **lean))
            s.append(E(base + way * R * 0.76, (R * 0.2, R * 0.24, 0.17), fanc, **lean))
    # down on a chick: a tuft on the crown; a scruffy one has tufts sticking out all over
    if b.get("fluff"):
        for dx, dz in ((0, 0), (-0.1, -0.12), (0.1, -0.12)):
            s.append(E((dx, hy + hh * 0.95, hz - 0.05 + dz), (0.09, 0.2, 0.09), tuple(coat * 0.66) if pat == "chick" else headf, rz=dx * 4, k=0.05))
    if b.get("scruffy"):
        for i, z in enumerate(np.linspace(-rz * 0.7, rz * 0.3, 5)):
            s.append(E(((-1) ** i * 0.22, yb + ry * 0.92, z), (0.1, 0.2, 0.12), tuple(coat * 0.8), rx=-0.5, k=0.05))
        s += both(E, (rx * 0.95, yb + ry * 0.25, -rz * 0.5), (0.12, 0.12, 0.24), tuple(coat * 0.8), k=0.05)
        s.append(E((0, yb + ry * 0.35, -rz * 0.98), (0.2, 0.18, 0.28), tuple(coat * 0.8), rx=0.5, k=0.08))
    # legs and feet
    lx = rx * 0.42 * b.get("leg_gap", 1.0); zl = 0.05; fk = max(0.7, min(1.25, rx / 0.85)); hard = []
    s += both(E, (lx, yb - ry * 0.72, zl), (0.27 * fk, 0.36, 0.3 * fk), bodyc, k=0.14)
    for sx in (-1, 1):
        x = sx * lx
        hard.append((tube((x, ll + 0.12, zl), (x, 0.06, zl), 0.105 * fk, 0.085 * fk), legc))
        if b["feet"] == "web":
            hard.append((sphere((x, 0.05, zl + 0.26 * fk), (0.28 * fk, 0.05, 0.38 * fk), None, 7), legc))
        else:
            for a in (-0.5, 0.0, 0.5):
                hard.append((cone((x, 0.07, zl), (x + 0.46 * fk * math.sin(a), 0.02, zl + 0.46 * fk * math.cos(a)), 0.075 * fk, 6), legc))
            hard.append((cone((x, 0.07, zl), (x, 0.02, zl - 0.24 * fk), 0.065 * fk, 6), legc))
    # beak or bill, and what hangs off the head
    bk = b.get("beak_k", 1.0) * f; by, bz = hy - 0.08 * f, hz + hl * 0.84
    if b.get("fowl"):
        hard += _fowl_head(b, hy, hz, hw, hh, hl, acc, beakc)
    elif b["beak"] == "beak":
        bl, bt = b.get("beak_long", 1.0), b.get("beak_thin", 1.0)   # (a hummingbird's: long and thin)
        bl *= b.get("beak_short", 1.0); bt *= 1.0 + 0.6 * (1.0 - b.get("beak_short", 1.0))   # (a hen's: short and broad)
        hard.append((cone((0, by, bz - 0.06), (0, by - 0.13 * bk, bz + 0.5 * bk * bl), 0.18 * bk * bt, 8), beakc))
        hard.append((cone((0, by - 0.1 * bk, bz - 0.06), (0, by - 0.17 * bk, bz + 0.3 * bk * bl), 0.12 * bk * bt, 8), tuple(np.array(beakc) * 0.85)))
    elif b.get("softbill"):
        q = bk * 1.18; dk = tuple(np.array(beakc) * 0.82); x0 = hz + hl * 0.72; y0 = hy - hh * 0.2
        top = [(0.06, -0.12, 0.17, 0.15), (0.035, 0.04, 0.17, 0.12), (-0.015, 0.16, 0.155, 0.085), (-0.05, 0.28, 0.165, 0.06), (-0.055, 0.39, 0.185, 0.048),
               (-0.04, 0.48, 0.165, 0.04), (-0.02, 0.535, 0.075, 0.022)]
        hard.append((loft([(0, y0 + a * q, x0 + c * q) for a, c, _w, _h in top], [w * q for _a, _c, w, _h in top], [h * q for _a, _c, _w, h in top], 12), beakc, "whole"))
        low = [(-0.08, -0.06, 0.145, 0.07), (-0.1, 0.15, 0.135, 0.045), (-0.11, 0.32, 0.145, 0.03), (-0.09, 0.44, 0.1, 0.018)]
        hard.append((loft([(0, y0 + a * q, x0 + c * q) for a, c, _w, _h in low], [w * q for _a, _c, w, _h in low], [h * q for _a, _c, _w, h in low], 10), dk, "whole"))
    else:
        hard.append((sphere((0, by - 0.06 * bk, bz + 0.3 * bk), (0.3 * bk, 0.1 * bk, 0.44 * bk), None, 8), beakc))
        hard.append((sphere((0, by - 0.15 * bk, bz + 0.2 * bk), (0.23 * bk, 0.06 * bk, 0.32 * bk), None, 8), tuple(np.array(beakc) * 0.85)))
        if b.get("knob"):
            hard.append((sphere((0, by + 0.07, bz + 0.02), (0.15, 0.14, 0.15), None, 6), (0.14, 0.13, 0.14)))
    if b.get("dress"):   # (the castle's royal set, crimson, owner's pick 9 Dec: dress.py)
        at = dict(shapes=list(s), yb=yb, rx=rx, ry=ry, rz=rz, hy=hy, hz=hz, hw=hw, hh=hh, hl=hl, ankle=ll * 0.35, leg_r=0.1 * fk,
                  legs=[(sx * lx, zl) for sx in (-1, 1)], neck=tuple(nb + (nt - nb) * 0.5), neck_r=(nr1 + nr2) * 0.5 + 0.12,
                  neck_dir=tuple(nt - nb), mantle_front=0.55, mantle_back=0.75, cape=0.45)
        hard = list(hard) + regalia(at, b["dress"].partition(":")[2] or "crimson")
    if b.get("fowl"):
        cock = b["comb_n"] > 4
        return s, hard, dict(mouth=False, nostril=False, eye_k=b["eye_k"], eye_t=0.6, eye_s=0.66, lid=0.5, wrap=True, calm=True, lashes=not cock, lash=0.75,
                             iris=(0.86, 0.46, 0.1) if b["comb_n"] else (0.3, 0.17, 0.1), ring=(0.36, 0.08, 0.07) if b["comb_n"] else None, blush=False, skin=tuple(np.array(acc) * 0.95) if b["comb_n"] else None, res=56 if fs > 0 else None)
    if b.get("softbill"):
        return s, hard, dict(mouth=False, nostril=False, eye_k=b["eye_k"], eye_t=b.get("eye_t", 0.5), eye_s=0.6, lid=0.5, wrap=True,
                             calm=True, lash=0.7, blush=False, res=56 if fs > 0 else None)
    return s, hard, dict(mouth=False, nostril=False, eye_k=b.get("eye_k", 1.15), eye_t=0.56, eye_s=0.6, lid=b.get("lid", 0.6), wrap=True, keep=b["tail"] == "song",
                         res=56 if fs > 0 else None)
