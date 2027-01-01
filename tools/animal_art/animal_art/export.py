"""An animal for the game: one glTF file (.glb) with its finished mesh (colours and painted light in its vertex
colours), the bones it hangs on, and its moves, each as where every bone goes:

    walk_00 .. walk_07   the walk cycle at full stride (the game blends between the two nearest, by its gait)
    head                 head down: grazing, pecking
    jaw                  chewing (four-legged grazers)
    hop                  the top of a hop (hoppers: the rabbit)
    sleep                asleep, its family's own way (motion.asleep): lying, a round ball, dozing on its feet
    crouch, fore, hind, kick, reared, bucked   what the legs do in a trick (motion.limbs)
    sit                  a pig's legs as it sits (motion.sat; the game tips its body)
    ear_flick            ears turned out (each about its root)
    wing_flap            wings lifted open (birds), or a bee's wings at the top of a beat
    display              a turkey's tail fan tipped up and spread
    look_left, look_right
    blink
    tail
    breath

A move is stored as bones, not as every point's new place (17 copies of the mesh were most of a file): each point
follows up to four bones (`weights`), a move says how far each bone goes from where it rests (`_rigged`), and the
game adds the moves it wants, bone by bone, exactly as it added the points before. A part that moves on its own
(an eye closing, an ear, a wing, a fan) gets bones of its own. Only a long coat's shake, which no bone can
make, is still stored point by point (`_shake_moves`).

The game sets their weights from the same pose values it already works out (scripts/world3d/animal_3d.gd), so
the animal moves as the previews show. Game axes: 1 unit = 1 tile, up +Y, facing +X, standing on y = 0 over its
middle; its length along +X is the animal's size (`rel` in registry.py, a cow ~1), drawn closer to a cow's than in
life (`shown`): FarmVille's animals read at farm zoom next to their homes, a chicken half a cow."""
import json
import math
import struct

import numpy as np

from . import locks
from .build import lightest
from .limited import plain_of
from .motion import FLIPPER_BEAT, LIMBS, deform, flipper, paws, pose
from .geometry import hx
from .paint import coat_colours
from .registry import COATED, LIMITED, MADE, row_of
from .rig import rig_of
from .shapes import sdf
from .wings import BEAT, spread

WALK_FRAMES = 8          # (the game blends between neighbours; more frames add size, not smoothness)


def _rest():
    return dict(time=0.0, breath=0.0, tail=0.0, look=0.0, jaw=0.0, head=0.0, gait=0.0, stride=0.0, blink=0.0, hop=0.0)


EAR_FLICK = 0.55         # radians an ear turns at the top of a flick
FLATTENS = 0.3          # how much of its thickness a folded wing keeps as the spread one comes out
WING_COAT = 0.12         # how much of the feather grain the long feathers wear (they are shaped one by one)
FAN_LIFT = 0.45          # radians a turkey's tail fan tips up on display, and it spreads by FAN_SPREAD
FAN_SPREAD = 1.2
BEE_BEAT = (math.pi / 2) / 60.0   # the bee's wing beat's top (motion.deform's wing angle peaks at this time)


def moves():
    """[(name, pose values)] for every blend shape made by the builder's own motion, in file order."""
    out = []
    for k in range(WALK_FRAMES):
        p = _rest(); p.update(gait=k / WALK_FRAMES, stride=1.0); out.append(("walk_%02d" % k, p))
    for name, change in (("head", dict(head=1.0)), ("jaw", dict(head=0.0, jaw=1.0)), ("look_left", dict(look=1.0)), ("look_right", dict(look=-1.0)),
                         ("blink", dict(blink=1.0)), ("tail", dict(tail=1.0)), ("breath", dict(breath=1.0)),
                         ("hop", dict(hop=1.0)), ("sleep", dict(sleep=1.0)), ("sit", dict(sit=1.0)), ("rest", dict(rest=1.0)),
                         *((m, {m: 1.0}) for m in LIMBS)):
        p = _rest(); p.update(change); out.append((name, p))
    return out


SIZE_EVEN = 0.6         # sizes are drawn as rel ** SIZE_EVEN: a chicken (0.35) as 0.53, a pig (0.73) 0.83, a horse 1.11
TRUE_SIZE = ("bee",)    # drawn at their own size (a bee by its hive stays a bee)


def shown(name, rel):
    """The length an animal is drawn at, in tiles: its size brought toward a cow's (FarmVille's proportions)."""
    return rel if name in TRUE_SIZE else rel ** SIZE_EVEN


VIVID = 1.12            # a coat's colour is drawn this much stronger than its row gives (greys and whites stay)


def _vivid(c):
    grey = float(np.mean(c))
    return np.clip(grey + (c - grey) * VIVID, 0.0, 1.0)


def export(name, path):
    fn, rel = MADE[name]
    a = lightest(fn)
    rig, W = rig_of(a, name)
    if weave_of(name):
        a, W = _with_locks(a, W, rig, name)
    if not rig.get("flippers"):
        a, W = spread(a, W, rig, _owner(a))
    V0, N0 = deform(a, W, pose(rig, _rest()), _rest(), rig)
    T = a["T"]; cols = np.array(a["C"], np.float32); bake = a["bake"]
    # one vertex per (point, colour): neighbouring triangles of different colours keep their own edge
    key = {}; src = []; vcol = []; raw = []; idx = np.zeros(T.shape, np.uint32)
    for ti, t in enumerate(T):
        c = cols[ti]
        for j, v in enumerate(t):
            k = (int(v), c.tobytes())
            if k not in key:
                key[k] = len(src); src.append(int(v)); vcol.append(_vivid(c) * bake[v]); raw.append(c)
            idx[ti, j] = key[k]
    src = np.array(src)
    _blend_coats(a, T, cols, src, raw, bake, vcol)
    # every point needs a normal: a face drawing's points (eyes, blush) have none of their own, so they take the
    # nearest skin point's; then each triangle is wound to face the way its points' normals do, so a drawing on
    # the far side (the other eye) faces out too and is not culled away
    from scipy.spatial import cKDTree
    n0 = a["nsoft"]
    bare = np.linalg.norm(N0, axis=1) < 1e-6
    near = np.arange(len(V0))
    if bare.any():
        near[bare] = cKDTree(V0[:n0]).query(V0[bare])[1]
    fix = lambda N: N[near] if bare.any() else N
    N0 = fix(N0)
    tri = idx.reshape(-1, 3)
    P = V0[src]; Nn = N0[src]
    face = np.cross(P[tri[:, 1]] - P[tri[:, 0]], P[tri[:, 2]] - P[tri[:, 0]])
    flip = (face * (Nn[tri[:, 0]] + Nn[tri[:, 1]] + Nn[tri[:, 2]])).sum(1) < 0
    tri[flip] = tri[flip][:, [0, 2, 1]]
    idx = tri
    # into the game's frame: forward +z here is +X there; standing on y = 0 over the body's middle; sized
    lo, hi = V0.min(0), V0.max(0)
    centre = np.array([(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2])
    scale = shown(name, rel) / max(hi[2] - lo[2], 1e-6)
    turn = lambda P: np.stack([P[:, 2], P[:, 1], -P[:, 0]], 1)
    place = lambda P: turn((P - centre) * scale).astype(np.float32)
    Wn, rest, changes = _rigged(a, rig, W, V0); hair = {}
    if "locks" in a:
        Wn, rest, changes, hair = _hair_bones(a, Wn, rest, changes, place)
    bones, follow = _follows(Wn)
    built = a["vn"] / np.maximum(np.linalg.norm(a["vn"], axis=1, keepdims=True), 1e-9)
    pos = place(a["V"][src]); nor = turn(fix(built)[src]).astype(np.float32)
    # into the game's frame, each bone's 4x4 too
    G = np.eye(4); G[:3, :3] = np.array([[0, 0, 1], [0, 1, 0], [-1, 0, 0]], float) * scale; G[:3, 3] = -G[:3, :3] @ centre
    Gi = np.linalg.inv(G); there = lambda M: G @ M @ Gi
    stands = place(V0[src])   # (the box of the animal as it stands: the game's taps and sizes are measured by it)
    targets = []
    uv = uv2 = coat = None
    row = LIMITED.get(name)
    if row is not None and row.get("touch"):
        uv, uv2 = _touch_points(a, row, src, np.array(raw))
        if row["touch"] == "shake":
            for mname, V in _shake_moves(a, V0).items():
                targets.append((mname, place(V[src]) - place(V0[src]), None))
    elif name in COATED:
        uv, uv2 = _coat_points(a, row_of(name), src, np.array(raw))
        coat = coat_record(name, uv, uv2)
    weave = weave_of(name)
    colours = np.c_[np.clip(np.array(vcol, np.float32), 0, 1), _alpha(a, src, np.array(raw), name)]
    rigging = dict(hair=hair, bones=bones[src], follow=follow[src], rest=[_flat(there(R)) for R in rest],
                   moves={m: {str(k): _flat(G @ D @ Gi) for k, D in c.items()} for m, c in changes},
                   box=[[round(float(v), 6) for v in stands.min(0)], [round(float(v), 6) for v in stands.max(0)]])
    _write(path, name, pos, nor, colours, idx.reshape(-1), targets, uv=uv, uv2=uv2, rigging=rigging, lies=_weave_points(a, src, built), weave=weave)
    return dict(name=name, vertices=len(pos), triangles=len(T), targets=[m for m, _c in changes] + [t[0] for t in targets],
                bones=len(rest), scale=scale, nose=_sleeping_nose(rig, place), coat=coat)


def _flat(M):
    """A 4x4 as the game reads it: its three axes, then where it moves to (12 numbers)."""
    return [round(float(v), 6) for v in np.concatenate([M[:3, 0], M[:3, 1], M[:3, 2], M[:3, 3]])]


def _sleeping_nose(rig, place):
    """Where the animal's nose is when it sleeps, in the game's frame (tiles from its middle on the ground, facing +X):
    its little "z z z" rises from there (data/animal_sleep.json). None for one with no sleeping pose (a bee)."""
    if not (rig["legs"] or rig.get("shell") or rig.get("belly")):
        return None
    p = _rest(); p["sleep"] = 1.0
    at = (pose(rig, p)[2] @ np.append(np.array(rig["nose"], float), 1.0))[:3]
    return [round(float(v), 4) for v in place(at[None, :])[0]]


def _head_of(a):
    """How much of each point is the head (0..1): the skin's own measure, and for the hard parts the skin nearest them."""
    from scipy.spatial import cKDTree
    n0 = a["nsoft"]; wh = np.clip(np.asarray(a["wh"], float) * 1.6, 0, 1); rest = a["V"][n0:]
    return np.concatenate([wh, wh[cKDTree(a["V"][:n0]).query(rest)[1]]]) if len(rest) else wh


def _touch_points(a, row, src, raw):
    """What a limited coat's touch needs to know of each point, carried in the file's two UV sets (the game's shader
    reads them: shaders/coat_touch.gdshaderinc). UV: how far along the animal the point is (0 at the nose, 1 at the
    tail), and whether it is part of what the touch moves (the stars of a starry coat; otherwise the painted coat).
    UV2: how much of the point is the head, and a number of the point's own (a star's place in the twinkling; how
    high up the animal the point is, for embers)."""
    P = a["V"][src]; z = a["V"][:, 2]; top = a["V"][:, 1].max()
    along = (z.max() - P[:, 2]) / max(z.max() - z.min(), 1e-6)
    if row["touch"] == "stars":
        mark = np.abs(raw - np.array(hx(row["paint"]["c2"]))).max(axis=1) < 0.02
        own = np.modf(np.abs(np.floor(P[:, 0] * 3.1) * 0.37 + np.floor(P[:, 2] * 2.3) * 0.61 + np.floor(P[:, 1] * 2.7) * 0.83))[0]
    else:
        mark = np.abs(raw[:, None, :] - coat_colours(row)[None, :, :]).max(axis=2).min(axis=1) < 0.02
        own = P[:, 1] / max(top, 1e-6)
    return (np.stack([along, mark.astype(float)], 1).astype(np.float32),
            np.stack([_head_of(a)[src], own], 1).astype(np.float32))


WEAVES = {"sheep": "wool", "camelid": "wool", "chicken": "feathers", "turkey": "feathers", "duck": "feathers", "goose": "feathers",
          "swan": "feathers", "pig": "", "turtle": "", "bee": "", "gopher": "hair",
          "songbird": ""}   # (the rest: hair)
WEAVE_ROWS = {"zebra": "", "elephant": "", "hippo": "", "giraffe": "", "flamingo": "feathers", "flamingo one": "feathers", "woolly pig": "wool", "woolly piglet": "wool", "angora goat": "wool", "boar": "hair", "mouflon sheep": "hair", "llama": "hair",
              "rubber duck": "", "chick": "hair", "duckling": "hair", "baby turkey": "hair", "ugly duckling": "hair", "silkie chicken": "hair",
              "barn owl": "feathers", "snowy owl": "feathers"}
WEAVE_HEAD = 0.55        # how much of its coat shows on the head, round the face


def weave_of(name):
    """Which fine coat an animal wears (owner, 22 Dec: "fine hairs" in place of lumps): hair, wool, feathers or none."""
    name = plain_of(name)
    if name in WEAVE_ROWS:
        return WEAVE_ROWS[name]
    from .registry import GAME
    kinds = [f for f, names in GAME.items() if name in names]
    for f in kinds + [w for w in WEAVES if w in name]:
        if f in WEAVES:
            return WEAVES[f]
    return "wool" if any(w in name for w in ("lamb", "ram", "alpaca")) else "hair"


BARE_LEGS = {"flamingo": 0.45, "flamingo one": 0.45}      # a wader's long legs wear no feathers: up to this much of its height
LOCKS = {"ring tailed lemur": "short", "shorn sheep": "sleek", "shorn lamb": "sleek", "highland cow": "shaggy", "highland calf": "shaggy", "pony": "shaggy", "black pony": "shaggy", "boar": "shaggy", "mouflon sheep": "soft",
         "indie dog": "sleek", "chick": "down", "duckling": "down", "baby turkey": "down", "ugly duckling": "down", "silkie chicken": "down",
         "fox": "soft", "raccoon": "soft", "squirrel": "soft", "fawn": "soft", "tiger": "short", "lion": "short", "lioness": "short", "leopard": "short", "black panther": "short", "wolf": "soft", "barn owl": "feathers", "brown bear": "shaggy", "moose": "shaggy",
         "polar bear": "soft", "polar cub": "soft", "arctic fox": "soft", "reindeer": "soft", "penguin": "short", "penguin chick": "down", "snowy owl": "feathers", "seal": "short", "seal pup": "down",
         "walrus": "short"}


def locks_of(name):
    """Which locks its coat grows in (locks.KINDS): its weave's, or for hair sleek, or soft on young ones and rabbits."""
    name = plain_of(name)
    if name in LOCKS:
        return LOCKS[name]
    return weave_of(name) if weave_of(name) != "hair" else "soft" if any(w in name for w in ("rabbit", "foal", "calf", "gopher")) else "sleek"


def _mane_skin(a, own, dark):
    """Which of the model's triangles a lion's mane grows on: those of its colours beside one of the shapes it is made of (a
    golden lion's paws are its mane's gold too)."""
    tris = a["T"][:a["nbody"]]
    cols = np.array([a["C"][t] for t in range(len(tris))], float)
    mid = a["V"][tris].mean(1)
    off = np.min([np.abs(cols - (own * f + dark * (1 - f))).max(1) for f in locks.MANE_MIXES], 0)
    near = np.min([sdf(mid, s) for s in a["shapes"] if s.get("part") == "mane"], 0)
    on = np.zeros(len(a["T"]), bool)
    on[:len(tris)] = (off < locks.MANE_SHADE) & (near < locks.MANE_NEAR) & (mid[:, 2] > 0) & (tris < a["nsoft"]).all(1)
    return on


def _with_locks(a, W, rig, name):
    """The animal with its coat's locks grown on it (locks.py): none where the skin moves on its own (a wing, a fan, an
    ear), which they would not follow."""
    from .locks import grow
    V0, _n = deform(a, W, pose(rig, _rest()), _rest(), rig); own = np.zeros(len(a["V"]), bool)
    for idx in [m[0] for m in _own_moves(a, rig)] + [m[1] for m in _part_moves(a, rig, V0)]:
        own[idx] = True
    T = a["T"]; share = np.min([_weave_share(a, T[:, k], np.array(a["C"], float), name) for k in range(3)], axis=0)
    share[own[T].any(1)] = 0.0
    if plain_of(name) in BARE_LEGS:
        share[a["V"][T].mean(1)[:, 1] < BARE_LEGS[plain_of(name)] * a["V"][:, 1].max()] = 0.0
    row = row_of(name); points = hx(row["points"]) if isinstance(row, dict) and row.get("points") else None
    mane = None if points is None else _shade_of(np.array(a["C"], float), np.array(points, float)) & (a["V"][T].mean(1)[:, 1] > 0.5 * a["V"][:, 1].max())
    if isinstance(row, dict) and row.get("mane2"):       # (a lion's mane is hair of its own: locks.tresses)
        own, dark = np.array(hx(row["mane"])), np.array(hx(row["mane2"]))
        gold = np.array(hx(row["coat"])) * 0.5 + own * 0.5
        on = _mane_skin(a, own, dark)
        share = np.where(on, 0.0, share)
        tile = shown(name, MADE[name][1]) / max(np.ptp(V0[:, 2]), 1e-6)
        a, W = grow(a, W, locks_of(name), share, tile, np.zeros(len(T), bool), locks.MANED_COAT)
        return locks.tresses(a, W, on, (gold, own, dark), tile)
    return grow(a, W, locks_of(name), share, shown(name, MADE[name][1]) / max(np.ptp(V0[:, 2]), 1e-6), mane)


def _alpha(a, src, raw, name):
    """What each point's alpha tells the coat's shader (coat_hair.gdshaderinc): on the skin, half of how much coat it
    wears; on a lock, a half and half of how loose it is in the wind."""
    out = 0.5 * _weave_share(a, src, raw, name)
    if "wings" in a:
        out[src >= a["wings"]] = WING_COAT
    if "locks" in a:
        on = (src >= a["locks"]) & (src < a.get("wings", len(a["V"]))); out[on] = 0.5 + 0.5 * a["loose"][src[on] - a["locks"]]
    return out.astype(np.float32)


def _weave_share(a, src, raw, name):
    """How much of the coat each point wears: none on the drawn face and hard parts, hooves, bare pink skin and horn;
    less on the head."""
    P = a["V"][src]; tall = max(float(P[:, 1].max()), 1e-6); row = row_of(name)
    coat = np.array(hx(row["coat"])) if isinstance(row, dict) and row.get("coat") else raw[src < a["nsoft"]].mean(0)
    pink = lambda c: (c[..., 0] - c[..., 1] > 0.12) & (c[..., 0] > 0.7) & (c[..., 2] > 0.5)
    on = ((src < a["nsoft"]) | (src >= a.get("locks", len(a["V"])))) & ~((raw.mean(1) < 0.2) & (P[:, 1] < 0.12 * tall) & (coat.mean() > 0.25))
    if not pink(coat):   # (a muzzle, an udder: but not a mane or a mark that is that colour)
        worn = [hx(row[k]) for k in ("points", "coat2", "wing", "tail_col") if isinstance(row, dict) and row.get(k)]
        worn += list(coat_colours(row)) if isinstance(row, dict) and row.get("paint") and row.get("coat") else []
        on &= ~pink(raw) | (np.any([_shade_of(raw, np.array(c, float)) for c in worn], axis=0) if worn else False)
    return (on * (1.0 - (1.0 - WEAVE_HEAD) * (_head_of(a)[src] > 0.5))).astype(np.float32)


def _weave_points(a, src, normals):
    """Where each point lies on the animal as it was built, in its heights: how far back, how high, how far to the
    side; and how much it faces sideways (the shader lays the coat on from the side there, else from above and before)."""
    P = a["V"][src]; tall = max(float(P[:, 1].max()), 1e-6)
    n = normals[src]; side = np.abs(n[:, 0]) / np.maximum(np.linalg.norm(n, axis=1), 1e-9)
    return np.stack([(P[:, 2].max() - P[:, 2]) / tall, P[:, 1] / tall, P[:, 0] / tall, np.clip((side - 0.45) / 0.3, 0, 1)], 1).astype(np.float32)


COAT_PARTS = dict(none=0, second=1, patterned=2, plain=3)   # (the shader's parts: coat_pattern.gdshaderinc;
# patterned and plain are next to each other: a triangle with points of both reads as one or the other, never another)
COAT_LOW = 0.95          # a coat point this far below the spine (of the body's height) is a leg: recoloured, no pattern


def _coat_points(a, row, src, raw):
    """Where each point is on a breeding animal's coat, carried in the file's two UV sets for the game's shader
    (shaders/coat_pattern.gdshaderinc), which draws any pattern and colour on it from the same file. Lengths are in
    the animal's heights, so a mark is the same size on every animal of a size.
    UV.x: how far behind the middle of the coat (negative towards the nose). UV.y: which part the point is
    (COAT_PARTS: the coat the pattern is drawn on; the second trait's part, a horse's mane, tail and points; coat that
    takes the colour but no pattern, the head and legs; or none of it), plus 0..0.98 how far round the body from the
    top line (0) to the belly (0.98), the same on both sides. UV2.x: how far round from the middle of the flank
    (negative towards the back), so a mark on one flank is mirrored on the other. UV2.y: how high up (0..1).
    Each point is one colour (a point on a colour border is one point per colour), so a part never blends into
    another, and the seam where the two sides meet is under the belly."""
    P = a["V"][src]; tall = max(float(P[:, 1].max()), 1e-6)
    body = a["shapes"][0]
    spine = float(body["c"][1]) if body["kind"] == "ell" else float((body["a"][1] + body["b"][1]) / 2)
    deep = float(body["r"][1]) if body["kind"] == "ell" else float(body["ra"])
    near = lambda cols: np.any([_shade_of(raw, np.array(c, float)) for c in cols], axis=0)
    coat = near(list(coat_colours(row)) + ([hx(row["wing"])] if row.get("wing") else []))
    second = near([hx(row["points"])]) if row.get("points") else np.zeros(len(P), bool)
    bare = (_head_of(a)[src] > 0.5) | (P[:, 1] < spine - COAT_LOW * deep)
    part = np.where(coat, np.where(bare, COAT_PARTS["plain"], COAT_PARTS["patterned"]),
                    np.where(second, COAT_PARTS["second"], COAT_PARTS["none"]))
    along = (P[:, 2].max() - P[:, 2]) / tall
    body_pts = along[part == COAT_PARTS["patterned"]]
    middle = float(body_pts.min() + body_pts.max()) / 2 if len(body_pts) else float(along.mean())
    turn = np.arctan2(np.abs(P[:, 0]), P[:, 1] - spine)          # 0 on the top line, pi under the belly
    return (np.stack([along - middle, part + 0.98 * turn / math.pi], 1).astype(np.float32),
            np.stack([(turn - math.pi / 2) * deep / tall, P[:, 1] / tall], 1).astype(np.float32))


COAT_SHADES = (0.6, 1.15)  # a colour this many times a coat colour is a shade of it (a sheep's under-wool): coat too


def _shade_of(raw, col):
    """Which points' colours are the colour `col` or a shade of it (COAT_SHADES)."""
    k = raw @ col / max(float(col @ col), 1e-9)
    return (np.abs(raw - k[:, None] * col[None, :]).max(axis=1) < 0.02) & (k > COAT_SHADES[0]) & (k < COAT_SHADES[1])


def coat_record(name, uv, uv2):
    """What the game needs to know of a breeding animal's file to put a coat on it (data/animal_coats.json, CoatLook):
    the colours it was painted in, as its points carry them (with VIVID), which a coat is tinted from; and how big
    its coat is (`scale`: the body's length and the flank's height together, in its heights), so a mark is the same
    share of every family's body."""
    row = row_of(name)
    hexed = lambda h: "#" + "".join("%02x" % int(round(v * 255)) for v in _vivid(np.array(hx(h))))
    body = np.floor(uv[:, 1]) == COAT_PARTS["patterned"]
    long = float(np.ptp(uv[body, 0])) if body.any() else 1.0
    flank = float(np.abs(uv2[body, 0]).max()) if body.any() else 1.0
    out = {"coat": hexed(row["coat"]), "scale": round(math.sqrt(long * flank), 4)}
    if row.get("points"):
        out["second"] = hexed(row["points"])
    return out


SHAKE = dict(turn=0.2, locks=0.22, late=1.1, waves=7.5)   # a coat's shake: radians, the locks' extra and delay, waves along it


def _shake_moves(a, V0):
    """A long coat's shake as two moves the game blends in turn (weights sin and cos of the shake's time: together a
    twist that runs from the shoulders to the rump). Everything above the hooves turns about the spine, the long hair
    on the flanks further and a beat late; the head stays still."""
    rest = a["V"]; body = a["shapes"][0]
    spine = float(body["c"][1]) if body["kind"] == "ell" else float((body["a"][1] + body["b"][1]) / 2)
    wide = float(body["r"][0]) if body["kind"] == "ell" else float(body["ra"]); long = rest[:, 2].max() - rest[:, 2].min()
    y = rest[:, 1]; hold = np.clip((y - 0.13 * spine) / (0.3 * spine), 0, 1) * (1.0 - _head_of(a))
    locks = np.clip((np.abs(rest[:, 0]) - 0.55 * wide) / (0.3 * wide), 0, 1) * np.clip((spine - y) / (0.45 * spine), 0, 1)
    kz = SHAKE["waves"] * rest[:, 2] / long
    turns = {"shake_a": hold * (SHAKE["turn"] * np.cos(kz) + SHAKE["locks"] * locks * np.cos(kz + SHAKE["late"])),
             "shake_b": -hold * (SHAKE["turn"] * np.sin(kz) + SHAKE["locks"] * locks * np.sin(kz + SHAKE["late"]))}
    out = {}
    for mname, ang in turns.items():
        c, s = np.cos(ang), np.sin(ang); V = V0.copy(); x, yy = V0[:, 0], V0[:, 1] - spine
        V[:, 0] = x * c - yy * s; V[:, 1] = spine + x * s + yy * c
        out[mname] = V
    return out


def _owner(a):
    """Each skin point's own shape (the nearest), so a part's points (an ear, a wing) can be moved on their own."""
    from .shapes import sdf
    P = a["V"][:a["nsoft"]]
    D = np.stack([sdf(P, s) for s in a["shapes"]], 1)
    return np.argmin(D, 1)


def _about(pivot, axis, ang, grow=1.0):
    """The move that turns points about `pivot` (and spreads them from it by `grow`), as one 4x4."""
    from .motion import R4, T4, rot
    return T4(pivot) @ R4(rot(axis, ang) * grow) @ T4(-np.array(pivot, float))


TRUNK_UP = (0.15, 0.7, 1.2, 1.6, 2.1, 2.7)   # radians each length of a lifted trunk points up from straight ahead: over its head, its end back
DRAWN_MOST = 0.25        # a piece of skin may be drawn out by this share of its height, no more
TRUNK_BANDS = 14         # it bends in this many bands, each a bone of its own


def _holds_together(a, moves):
    """Nothing stays behind when `moves` are made: a piece of its skin drawn out to many times its length hangs from
    the animal like a slab (the new elephant's trunk did, 2 Jan: the shapes at its end were not counted to it)."""
    V = np.array(a["V"], float); to = V.copy()
    for _, mine, M in moves:
        to[mine] = V[mine] @ M[:3, :3].T + M[:3, 3]
    F = np.array(a["T"]); edge = np.r_[F[:, :2], F[:, 1:3], F[:, [2, 0]]]
    long = lambda P: np.linalg.norm(P[edge[:, 0]] - P[edge[:, 1]], axis=1)
    drawn = long(to) - long(V)
    if drawn.max() > DRAWN_MOST * np.ptp(V[:, 1]):
        raise ValueError("a part of its trunk stays behind when it is lifted (drawn out by %.2f)" % drawn.max())


def _trunk_up(a, parts):
    """An elephant's trunk lifted over its head, for its bath (owner, 25 Dec), as its `display`: band by band along its
    length, each carried on by the one before it."""
    run = [s for s in a["shapes"] if s.get("part") == "trunk"]
    if not run:
        return []
    P = np.array([run[0]["a"]] + [s["b"] for s in run])
    long = np.linalg.norm(np.diff(P, axis=0), axis=1); ends = np.r_[0, np.cumsum(long)]
    V = a["V"]; best = np.full(len(V), np.inf); along = np.zeros(len(V))
    for i in range(len(long)):
        d = P[i + 1] - P[i]; u = np.clip((V - P[i]) @ d / (d @ d), 0, 1); far = np.linalg.norm(V - P[i] - u[:, None] * d, axis=1)
        near = far < best; best[near] = far[near]; along[near] = (ends[i] + u * long[i])[near]
    mine = np.zeros(len(V), bool); mine[:len(parts)] = np.isin(parts, ("trunk", "trunk_end"))
    from scipy.spatial import cKDTree
    mine[a["nvb"]:] = mine[cKDTree(V[:len(parts)]).query(V[a["nvb"]:])[1]]      # (a crease goes with the skin it is drawn on)
    mine &= along > ends[1] * 0.35                                         # (its root stays in the face)
    cuts = np.linspace(ends[1] * 0.35, ends[-1], TRUNK_BANDS + 1); mids = (cuts[1:] + cuts[:-1]) / 2; seg = (ends[1:] + ends[:-1]) / 2
    was = np.unwrap([math.atan2(d[1], d[2]) for d in np.diff(P, axis=0)]); at = lambda s: np.array([np.interp(s, ends, P[:, k]) for k in range(3)])
    up = np.interp(np.linspace(0, 1, len(seg)), np.linspace(0, 1, len(TRUNK_UP)), TRUNK_UP)   # (a trunk of any number of lengths)
    turn = lambda s: np.interp(s, seg, up) - np.interp(s, seg, was)
    out = []; old = at(cuts[0]); new = old.copy(); s0 = cuts[0]
    from .motion import R4, T4, rot
    for k in range(TRUNK_BANDS):
        for s in np.linspace(s0, mids[k], 9)[1:]:                           # its middle line, carried to its new place
            p = at(s); new = new + rot((1, 0, 0), -turn(s)) @ (p - old); old = p
        s0 = mids[k]; M = T4(new) @ R4(rot((1, 0, 0), -turn(s0))) @ T4(-old)
        out.append(("display", np.where(mine & (along >= cuts[k] - (k == 0)) & (along < cuts[k + 1] + (k == TRUNK_BANDS - 1)))[0], M))
    _holds_together(a, out)
    return out


def _part_moves(a, rig, V0):
    """[(move, its points, the 4x4 that moves them)] for the parts that move on their own, as the animal stands:
    each ear turns out about its root, each wing opens and goes round its beat (wings.py), a turkey's fan tips up
    and spreads."""
    out = []
    own = _owner(a); parts = np.array([s.get("part") or "" for s in a["shapes"]])[own]
    out += _trunk_up(a, parts)
    head = np.array(rig["head"], float); body = np.array(rig["body"], float)
    for part, name in (("ear", "ear_flick"), ("wing", "wing_flap")):
        idx = np.where(parts == part)[0]
        if len(idx) < 10 or (part == "wing" and rig.get("flippers")):
            continue
        for side in (-1.0, 1.0):
            one = idx[np.sign(V0[idx, 0]) == side]
            if len(one) < 5:
                continue
            if part == "ear":       # its root: its point nearest the head's middle; it turns out and back about the body's length
                root = V0[one][np.argmin(np.linalg.norm(V0[one] - head, axis=1))]
                out.append((name, one, _about(root, (0, 0, 1), side * EAR_FLICK)))
            else:                   # (the folded wing sinks into the side as the spread one comes out of it: wings.py)
                flat = np.eye(4); inner = np.abs(V0[one, 0]).min() * side; flat[0, 0] = FLATTENS; flat[0, 3] = inner * (1 - FLATTENS)
                out += [(move, one, flat) for move in BEAT]
    out += a.get("wing_moves", [])
    fan = np.where(parts == "fan")[0]
    if len(fan) >= 10:
        q = V0[fan]; base = q[np.argmin(np.linalg.norm(q - body, axis=1))]
        out.append(("display", fan, _about(base, (1, 0, 0), FAN_LIFT, FAN_SPREAD)))
    return out


BLINK = 0.93             # how far an eye's drawing closes to a line (motion.deform)
BONES_EACH = 4           # the bones a point may follow (what the game's renderer reads without a second set)
STILL = 1e-6             # a bone that a move carries less than this is not written for it


def _own_moves(a, rig):
    """[(points, {move: 4x4}, the 4x4 at rest or None)] for what motion.deform moves by hand before the bones do:
    each eye closing, a rabbit's ears lying back as it sleeps, a bee's wings beating."""
    from .motion import EARS_BACK, R4, T4, hop_at, rot
    out = []
    for s, e, c, up in a["eyes"]:
        A = np.eye(4); A[:3, :3] -= BLINK * np.outer(up, up); A[:3, 3] = BLINK * np.array(up, float) * float(np.dot(up, c))
        out.append((np.arange(s, e), {"blink": A}, None))
    if rig.get("paws"):                  # (each paw flat on the ground, whatever its shin does: motion.paws)
        turned = [{} for _ in rig["paws"]]
        for name, p in moves():
            if name in ("sit", "hop"):
                continue
            for k, (_idx, A) in enumerate(paws(rig, pose(rig, p), p)):
                turned[k][name] = A
        out += [(np.asarray(paw[1]), t, None) for paw, t in zip(rig["paws"], turned)]
    for idx, at, side in rig.get("flippers") or []:
        turned = {}
        for name, p in moves():
            t = flipper(rig["flipper"], side, p)
            if t is not None:
                turned[name] = _about(at, *t)
        if not rig["flipper"].get("push"):
            turned.update({m: _about(at, (0, 0, 1), side * a) for m, a in FLIPPER_BEAT.items()})
        out.append((np.asarray(idx), turned, None))
    if rig.get("ears") and rig.get("sleep") in EARS_BACK:
        for idx, at in rig["ears"]:
            turned = {"sleep": _about(at, (1, 0, 0), -EARS_BACK[rig["sleep"]])}
            if rig.get("hop"):               # (and hopping they fly back, and swing forward as it lands)
                turned.update({name: _about(at, (1, 0, 0), hop_at(p["gait"])[7]) for name, p in moves() if p["stride"] > 0})
            out.append((np.asarray(idx), turned, None))
    for idx, piv, sx in rig.get("wings") or []:
        beat = lambda t: _about(piv, (0, 0, 1), sx * (0.2 + math.sin(t * 60.0) * 0.32))
        out.append((np.asarray(idx), {"wing_flap": beat(BEE_BEAT)}, beat(0.0)))
    return out


def _rigged(a, rig, W, V0):
    """The animal's bones and moves. A point follows the rig's bones by `W`; a part that also moves on its own (an
    eye, an ear, a wing, a fan) gets its own copy of each bone it follows, so its move is that bone's too. Returns
    (weights per point over all bones, each bone's 4x4 at rest, [(move, {bone: 4x4 change})]): a point's place is
    the sum over its bones of weight x (rest + each wanted move's change x its strength) x the point as built,
    which is what the builder's own motion gives for every move alone and what the game's sums gave before."""
    n = len(a["V"]); own = _own_moves(a, rig); parts = _part_moves(a, rig, V0)
    touched = np.zeros((n, len(own) + len(parts)), bool)
    for k, (idx, _m, _r) in enumerate(own):
        touched[idx, k] = True
    for k, (_name, idx, _m) in enumerate(parts):
        touched[idx, len(own) + k] = True
    kinds, kind_of = np.unique(touched, axis=0, return_inverse=True); kind_of = kind_of.reshape(-1)
    kinds = [tuple(np.where(row)[0]) for row in kinds]
    order = sorted(range(len(kinds)), key=lambda g: len(kinds[g]))   # (the bones of the body first, as rig.weights numbers them)
    nb = W.shape[1]; bones = []; Wn = []
    for g in order:
        mine = kind_of == g
        for b in range(nb):
            col = np.where(mine, W[:, b], 0.0)
            if kinds[g] and not (col > STILL).any():
                continue
            bones.append((g, b)); Wn.append(col)
    Wn = np.stack(Wn, 1)

    def before(g, move):
        """What the animal's own parts in `g` do before the bones move them, for `move` (None: at rest)."""
        A = np.eye(4)
        for k in kinds[g]:
            if k < len(own):
                at_rest = own[k][2] if own[k][2] is not None else np.eye(4)
                A = A @ own[k][1].get(move, at_rest)
        return A

    M0 = pose(rig, _rest())
    rest = [M0[b] @ before(g, None) for g, b in bones]
    made = []
    for mname, p in moves():
        if mname == "hop" and not rig.get("hop"):
            continue   # (only a hopper hops)
        if mname == "rest" and (not rig["legs"] or rig.get("shell")):   # (no legs to fold; a turtle is always lying)
            continue
        if mname == "sleep" and not (rig["legs"] or rig.get("shell") or rig.get("belly")):
            continue   # (a bee has no pose of its own to sleep in)
        if mname == "sit" and rig.get("sleep") != "side":
            continue   # (only pigs sit: in the mud trough, HomeEvents)
        if mname in LIMBS and (not rig["legs"] or rig.get("shell") or (rig["kind"] == "bird" and mname != "crouch")):
            continue   # (a bird's trick only bends its knees; a turtle and a bee have none)
        made.append((mname, p))
    if rig.get("wings"):          # a bee: its wings at the top of a beat (the builder's motion beats them by time)
        p = _rest(); p["time"] = BEE_BEAT; made.append(("wing_flap", p))
    if rig.get("flippers") and not rig["flipper"].get("push"):   # (a penguin shakes its flippers out: _own_moves)
        made += [(m, _rest()) for m in FLIPPER_BEAT]
    out = []
    for mname, p in made:
        M = pose(rig, p)
        out.append((mname, {k: M[b] @ before(g, mname) - rest[k] for k, (g, b) in enumerate(bones)}))
    for mname in dict.fromkeys(name for name, _i, _m in parts):   # (ears flick, wings open, a turkey's fan)
        change = {}
        for k, (g, _b) in enumerate(bones):
            P = np.eye(4)
            for t in kinds[g]:
                if t >= len(own) and parts[t - len(own)][0] == mname:
                    P = parts[t - len(own)][2] @ P
            change[k] = (P - np.eye(4)) @ rest[k]
        out.append((mname, change))
    return Wn, rest, [(m, {k: D for k, D in c.items() if np.abs(D).max() > STILL}) for m, c in out]


def posed(a, Wn, rest, changes, strengths):
    """Every point where the bones put it: `strengths` {move: how much of it} (none: as the animal stands)."""
    Vh = np.c_[a["V"], np.ones(len(a["V"]))]; out = np.zeros_like(a["V"]); by = dict(changes)
    for k, R in enumerate(rest):
        w = Wn[:, k:k + 1]
        if not w.any():
            continue
        M = R + sum((by[m].get(k, 0.0) * s for m, s in strengths.items()), np.zeros((4, 4)))
        out += w * (Vh @ M.T)[:, :3]
    return out



def _blend_coats(a, T, cols, src, raw, bake, vcol):
    """A coat's soft turn from one colour to the next blended across each point (every body triangle round it of a
    near colour), not stepped triangle by triangle; hard borders (a patch, a mask) stay cut (owner, 17 Dec: "blocky")."""
    from .skin import HARD
    inc = [[] for _ in range(a["V"].shape[0])]
    for ti, t in enumerate(T[:a["nbody"]]):
        for v in t:
            inc[int(v)].append(cols[ti])
    for i, (v, c) in enumerate(zip(src, raw)):
        near = [cc for cc in inc[v] if np.abs(cc - c).max() < HARD]
        if len(near) > 1:
            vcol[i] = _vivid(np.mean(near, 0)) * bake[v]

HAIR_ON = (0, 1, 2, 3)     # the rig's bones whose hair swings: the body, the neck, the head, the tail


def _hair_bones(a, Wn, rest, changes, place):
    """The loose hair's own bones (the game's HairSwing hangs each a little behind the bone it copies): one for each of
    HAIR_ON that has any. A lock's point follows the copy as far as it is loose, and its root not at all. Returns the
    weights, bones and moves with them added, and what the game reads: each one's bone, the bone it copies, and the
    middle of its hair."""
    on = np.arange(a["locks"], len(a["V"])); loose = np.minimum(a["loose"], 0.96); W = Wn.copy()
    two = np.argsort(-W[on], axis=1)[:, :2]; w = np.take_along_axis(W[on], two, 1); w /= np.maximum(w.sum(1, keepdims=True), 1e-9)
    mine = np.zeros_like(W[on]); np.put_along_axis(mine, two, w, 1)     # (two bones at most: with their copies, four)
    more, rest, moves, hair = [], list(rest), [(m, dict(c)) for m, c in changes], dict(bone=[], of=[], at=[])
    for b in HAIR_ON:
        share = mine[:, b] * loose
        if share.max() < 0.02:
            continue
        copy = len(rest); rest.append(rest[b]); hair["bone"].append(copy); hair["of"].append(b)
        hair["at"].append([round(float(v), 4) for v in place(((a["V"][on] * share[:, None]).sum(0) / share.sum())[None, :])[0]])
        for _m, c in moves:
            if b in c:
                c[copy] = c[b]
        col = np.zeros(len(W)); col[on] = share; more.append(col); mine[:, b] -= share
    W[on] = mine
    return (np.column_stack([W] + more) if more else W), rest, moves, hair


def _follows(Wn):
    """Each point's strongest BONES_EACH bones and how much it follows each (summing to 1)."""
    top = np.argsort(-Wn, axis=1)[:, :BONES_EACH]; w = np.take_along_axis(Wn, top, 1)
    w = w / w.sum(1, keepdims=True); top = np.where(w > 0, top, 0)
    return top.astype(np.uint16), w.astype(np.float32)


def _whole(follow):
    """Each point's four shares as 16-bit whole numbers that still add up to one."""
    w = np.round(follow / np.maximum(follow.sum(1, keepdims=True), 1e-9) * 65535).astype(np.int64)
    w[np.arange(len(w)), w.argmax(1)] += 65535 - w.sum(1)
    return w.astype(np.uint16)


FLOAT, UINT, USHORT, UBYTE = 5126, 5125, 5123, 5121
FINE = 4096        # steps to a tile a model's points are kept to


def _write(path, name, pos, nor, col, ind, targets, uv=None, uv2=None, rigging=None, lies=None, weave=""):
    blob = bytearray(); views = []; accs = []

    def add(arr, comps, ctype, target=None, minmax=False, even=False):
        if ctype == FLOAT:   # (no finer than anyone can see: the same model, and a much smaller download)
            arr = (np.round(np.asarray(arr, np.float64) * FINE) / FINE).astype(np.float32)
        data = np.ascontiguousarray(arr).tobytes()
        while len(blob) % 4:
            blob.append(0)
        view = dict(buffer=0, byteOffset=len(blob), byteLength=len(data))
        if target:
            view["target"] = target
        blob.extend(data); views.append(view)
        acc = dict(bufferView=len(views) - 1, componentType=ctype, count=int(len(arr) if comps != "SCALAR" else arr.size),
                   type=comps)
        if even:   # (whole numbers that stand for 0 to 1)
            acc["normalized"] = True
        if minmax:
            acc["min"] = [float(x) for x in arr.min(0)]; acc["max"] = [float(x) for x in arr.max(0)]
        accs.append(acc)
        return len(accs) - 1

    attrs = dict(POSITION=add(pos, "VEC3", FLOAT, 34962, True), NORMAL=add(nor, "VEC3", FLOAT, 34962),
                 COLOR_0=add(np.round(np.clip(col, 0, 1) * 255).astype(np.uint8), "VEC4", UBYTE, 34962, even=True),
                 TEXCOORD_0=add(np.zeros((len(pos), 2), np.float32) if uv is None else uv, "VEC2", FLOAT,
                                34962))   # (importers want UVs; the farmer's say whose colour a point wears)
    if uv2 is not None:
        attrs["TEXCOORD_1"] = add(uv2, "VEC2", FLOAT, 34962)   # (a limited coat's touch: _touch_points)
    if lies is not None and weave:   # (Godot reads a third and fourth set as CUSTOM0)
        if uv2 is None:
            attrs["TEXCOORD_1"] = add(np.zeros((len(pos), 2), np.float32), "VEC2", FLOAT, 34962)
        attrs["TEXCOORD_2"] = add(lies[:, :2], "VEC2", FLOAT, 34962); attrs["TEXCOORD_3"] = add(lies[:, 2:], "VEC2", FLOAT, 34962)
    node = dict(name=name.replace(" ", "_"), mesh=0)
    nodes = [node]; skins = []
    if rigging is not None:   # (the bones: nodes with nothing of their own; the game places them, move by move)
        attrs["JOINTS_0"] = add(rigging["bones"].astype(np.uint8), "VEC4", UBYTE, 34962)
        attrs["WEIGHTS_0"] = add(_whole(rigging["follow"]), "VEC4", USHORT, 34962, even=True)
        count = len(rigging["rest"])
        nodes += [dict(name="rig", children=list(range(2, 2 + count)))]
        nodes += [dict(name="bone_%02d" % k) for k in range(count)]
        skins = [dict(joints=list(range(2, 2 + count)), skeleton=1)]
        node["skin"] = 0
        node["extras"] = dict(rest=rigging["rest"], moves=rigging["moves"], box=rigging["box"], **({"hair": rigging["hair"]} if rigging.get("hair") else {}))
    indices = add(ind.astype(np.uint32), "SCALAR", UINT, 34963)
    # (positions only: a move's change of shading is too small to see, and normals would double the file)
    tgts = [dict(POSITION=add(dp, "VEC3", FLOAT, 34962, True)) for _n, dp, _dn in targets]
    gltf = dict(
        asset=dict(version="2.0", generator="farm-game animal_art"),
        scene=0, scenes=[dict(nodes=[0, 1] if skins else [0])], nodes=nodes,
        meshes=[dict(name=name.replace(" ", "_"), primitives=[dict(attributes=attrs, indices=indices, material=0, mode=4,
                                                                  targets=tgts)],
                     weights=[0.0] * len(tgts), extras=dict(targetNames=[t[0] for t in targets]))],
        materials=[dict(name="coat_" + weave if weave else "coat", pbrMetallicRoughness=dict(baseColorFactor=[1, 1, 1, 1], metallicFactor=0.0,
                                                               roughnessFactor=0.9))],
        buffers=[dict(byteLength=0)], bufferViews=views, accessors=accs)
    if skins:
        gltf["skins"] = skins
    if not tgts:
        del gltf["meshes"][0]["primitives"][0]["targets"], gltf["meshes"][0]["weights"], gltf["meshes"][0]["extras"]
    while len(blob) % 4:
        blob.append(0)
    gltf["buffers"][0]["byteLength"] = len(blob)
    js = json.dumps(gltf, separators=(",", ":")).encode()
    while len(js) % 4:
        js += b" "
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(blob)))
        f.write(struct.pack("<II", len(js), 0x4E4F534A)); f.write(js)
        f.write(struct.pack("<II", len(blob), 0x004E4942)); f.write(bytes(blob))
