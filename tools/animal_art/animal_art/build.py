"""From a template to a finished model: skin the shapes, add the hard parts, draw the face; and the lightest version
of it that still holds together (for phones)."""
import numpy as np

from .decal import Mesh
from . import decal
from .face import EYES, face
from .gaze import lines, look
from .geometry import cast, vnormals
from .look import bake
from .shapes import EDGE_SPLITS, RES, field
from .skin import HARD, skin

LIGHT_STEPS = (30, 36, 42, 50)     # cells along the longest side, tried in turn for the phone-weight mesh
LIGHT_SPLITS = 0                   # times the phone-weight mesh is refined along colour borders before they are cut
SMOOTH_SHARE = 0.5                 # the smooth skin has this share of the grid skin's triangles (owner, 17 Dec: "half")


SKIN_MOST = 1100        # the most triangles a phone's skin has, whatever is painted on it (a striped hen had 8250)..
SKIN_LEAST = 900        # ..and what a simple one is never cut below
SKIN_SHARE = 0.45       # ..in between, this share of what the pattern's cutting left
BORDER_HOLD = 6.0       # how firmly the line between two colours is held where it is while the skin is thinned
HARD_SHARE = 0.45       # a hard part (a crown, a hoof) keeps this share of its triangles..
SHEET_SHARE = 0.6       # ..a sheet with an open edge this much
CLOTH_FROM = 160        # ..and one of more triangles than this is cloth: left as it is
CLOTH_NEAR, CLOTH_TUCK = 0.3, 0.09   # skin this near cloth is drawn in this much, in the animal's own measure
EDGE_HOLD = 200.0       # how firmly that edge is held
HARD_LEAST = 24         # ..and never fewer than these


def _thin(V, T, cols, wh, limit=SKIN_MOST):
    """The skin with its flat places in fewer, larger triangles: its outline and the lines between its colours stay
    (owner, 22 Dec: lighter, "keeping the looks and feels")."""
    from .qem import simplify
    C = np.array(cols, float); ed = {}
    hold = np.zeros((len(T), 3))
    for f, t in enumerate(T):
        for k in range(3):
            i, j = int(t[k]), int(t[(k + 1) % 3])
            ed.setdefault((i, j) if i < j else (j, i), []).append((f, k))
    for sides in ed.values():
        if len(sides) == 2 and np.abs(C[sides[0][0]] - C[sides[1][0]]).max() > HARD:
            for f, k in sides:
                hold[f, k] = BORDER_HOLD
    most = int(np.clip(len(T) * SKIN_SHARE, SKIN_LEAST, limit))
    if len(T) <= most:
        return V, T, cols, wh
    V, T, pts, tri = simplify(V, T, most, hold)
    return V, T, [cols[k] for k in tri], wh[pts]


def _thin_part(part):
    """A hard part in fewer triangles: a sheet's open edge (a cape's hem, a bill's rim) stays where it is."""
    from .qem import simplify
    V, T = np.array(part[0], float), np.array(part[1])
    _u, first, same = np.unique(np.round(V, 6), axis=0, return_index=True, return_inverse=True)
    V, T = V[first], same.reshape(-1)[T]      # (points on top of each other are one, or a seam would open)
    T = T[(T[:, 0] != T[:, 1]) & (T[:, 1] != T[:, 2]) & (T[:, 2] != T[:, 0])]
    sides = np.sort(np.vstack([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]]), 1)
    _s, back, count = np.unique(sides, axis=0, return_inverse=True, return_counts=True)
    open_ = (count[back.reshape(-1)] == 1).reshape(3, -1).T
    most = max(int(len(T) * (SHEET_SHARE if open_.any() else HARD_SHARE)), HARD_LEAST)
    if len(T) <= most or open_.any() and len(T) > CLOTH_FROM:   # (cloth lies close on the skin: cut, it shows through)
        return part
    V, T, _p, _t = simplify(V, T, most, open_ * EDGE_HOLD)
    return V, T


NORMAL_STEP = 0.02      # how far apart the shapes are read to find which way the skin faces..
NORMAL_WIDE = 0.2       # ..and again, wider: a fleece's curls and a hen's feathers are lit as one soft form
NORMAL_AGREE = 0.0      # the wide reading is used where it agrees this well with the near one (not on an ear or a leg)


def _facing(V, shapes, step):
    g = np.zeros_like(V)
    for k in range(3):
        d = np.zeros(3); d[k] = step
        g[:, k] = field(V + d, shapes) - field(V - d, shapes)
    ln = np.linalg.norm(g, axis=1)
    return g / np.maximum(ln, 1e-9)[:, None], ln > 1e-9


def _true_normals(V, mesh_n, shapes):
    """Which way the skin faces at each point, read off the shapes themselves (smooth however coarse the mesh):
    the mesh's own normal is kept where the shapes give none, or disagree with it (a thin part)."""
    near, ok = _facing(V, shapes, NORMAL_STEP); wide, ok2 = _facing(V, shapes, NORMAL_WIDE)
    n = mesh_n.copy(); n[ok] = near[ok]
    soft = ok & ok2 & ((near * wide).sum(1) > NORMAL_AGREE)
    n[soft] = wide[soft]
    bad = (n * mesh_n).sum(1) < 0.2
    n[bad] = mesh_n[bad]
    return n


def build(template, res=None, splits=None, **more):
    """`template()` gives (shapes, hard parts, face options). Returns the model as a dict:
    V, T, C (points, triangles, a colour per triangle), vn (normals), shapes, wh (how much each soft point is head),
    eyes (each eye's own points, for blinking), and the counts that tell soft skin, hard parts and drawings apart:
    points [0, nsoft) are skin, [nsoft, nvb) hard parts, the rest drawings; triangles [0, nbody) are skin and hard parts."""
    shapes, hard, opt = template()
    opt.update(more)
    if opt.pop("bare_face", False):   # (without the shapes that only shape the face: the face is drawn as it always was)
        shapes = [s for s in shapes if s.get("part") != "face"]
    res = res or opt.pop("res", None) or RES
    opt.pop("res", None)
    opt.pop("light", None)
    tris = opt.pop("tris", 0)
    spots, sides, limit, wild, strokes = opt.pop("spots", ()), opt.pop("spot_sides", SPOT_SIDES), opt.pop("most", SKIN_MOST), opt.pop("gaze", None), opt.pop("strokes", ())
    V, T, cols, wh = skin(shapes, res=res, splits=EDGE_SPLITS if splits is None else splits, fine=opt.pop("fine", False),
                          tris=tris)
    if tris:   # (the phone's: thinned)
        V, T, cols, wh = _thin(V, T, cols, wh, limit)
        hard = [item if len(item) > 2 and item[2] == "whole" else (_thin_part(item[0]),) + tuple(item[1:]) for item in hard]
    cloth = [np.array(h[0][0], float) for h in hard if len(h[0][1]) > CLOTH_FROM]
    if cloth:   # (the skin drawn in a little under cloth, so none of it comes through)
        from scipy.spatial import cKDTree
        n, _ok = _facing(V, shapes, NORMAL_STEP); under = cKDTree(np.vstack(cloth)).query(V)[0] < CLOTH_NEAR
        V = V - n * (under * CLOTH_TUCK)[:, None]
    face_of = opt.pop("face_of", None)
    Vs, Ts, Cs, n = [V], [T], list(cols), len(V)
    for item in hard:   # (a part, its colour, and maybe its role: dress.py tags its gold and pearls)
        (hv, ht), col = item[0], item[1]
        Vs.append(np.array(hv)); Ts.append(np.array(ht) + n); Cs += [tuple(col)] * len(ht)
        n += len(hv)
    VB, TB = np.vstack(Vs), np.vstack(Ts)
    vn = vnormals(VB, TB); mesh_n = vn[:len(V)].copy()
    vn[:len(V)] = _true_normals(V, vn[:len(V)], shapes)
    m = Mesh(VB, TB, Cs)
    if wild:     # (a wild animal's own eyes, drawn on this very skin: gaze.py)
        soft = np.array(TB[(TB < len(V)).all(1)])
        lines(m, VB, soft, strokes); eyes = look(m, VB, soft, wild)
    elif face_of is None:
        decal.PROJ = None
        EYES.clear()
        face(m, VB, TB, Cs, np.concatenate([wh, np.zeros(len(VB) - len(wh))]), **opt)
        eyes = list(EYES)
    else:
        # the face exactly as drawn on another skin of the same shapes (its eyes, blush, mouth: owner, 17 Dec, "keep
        # the eyes as is"): both skins lie on the shapes' one surface, so its drawings sit where they sat
        a0 = face_of["nvb"]; shift = len(VB) - a0
        m.add(face_of["V"][a0:], face_of["T"][face_of["nbody"]:] - a0, None)
        m.C[-1] = list(face_of["C"][face_of["nbody"]:])
        eyes = [(e0 + shift, e1 + shift, p, up) for e0, e1, p, up in face_of["eyes"]]
    if tris or splits is None:   # (not on the grid skin the phone's face is drawn on: they lie on the finished one)
        _lay_spots(m, V, T, spots, sides)
    Vf, Tf, C2 = m.done()
    return dict(V=Vf, T=Tf, C=C2, vn=np.vstack([vn, np.zeros((len(Vf) - len(vn), 3))]), shapes=shapes, wh=wh, eyes=eyes,
                nsoft=len(V), nvb=len(VB), nbody=len(TB), tris=len(TB), res=res, mesh_n=mesh_n)


SPOT_SIDES = 6      # (a builder whose marks are large asks for more: fine(spot_sides=9))
SPOT_LIFT = 0.014


def _lay_spots(m, V, T, spots, sides=SPOT_SIDES):
    """Small round marks laid on the skin as drawings, as the eyes are: (a point near the skin, the way it faces, its two
    half sizes, colour, layer) each. Painted into the skin they came out in shards: a phone's triangles are bigger."""
    for at, out, size, col, layer in spots:
        out = np.array(out, float); out /= np.linalg.norm(out); p, n, _k = cast(V, T, np.array(at, float) + out * 1.5, -out)
        if p is None or n @ out < 0.35:
            continue
        along = np.array([0.0, 0.0, 1.0]) - n * n[2]; along /= np.linalg.norm(along); up = np.cross(n, along); rim = []
        uneven = np.random.RandomState(int(abs(p[1] * 971 + p[2] * 613) * 10) % 9973) if len(size) > 2 else None   # (a third size: how uneven, as a giraffe's)
        for i in range(sides):
            a = 2 * np.pi * (i + 0.5 * (layer % 2)) / sides; far = 1.0 if uneven is None else uneven.uniform(1 - size[2], 1 + size[2])
            q, qn, _k = cast(V, T, p + along * np.cos(a) * size[0] * far + up * np.sin(a) * size[1] * far + n * 0.4, -n)
            if q is None or np.linalg.norm(q - p) > 1.6 * max(size):
                rim = []; break
            rim.append(q + qn * SPOT_LIFT * (1 + layer * 0.7))
        if rim:
            m.add([p + n * SPOT_LIFT * (1 + layer * 0.7)] + rim, [[0, 1 + i, 1 + (i + 1) % sides] for i in range(sides)], col)


def pieces(model):
    """How many separate pieces the soft skin is in (1: it holds together)."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    n0 = model["nsoft"]; T = model["T"][:model["nbody"]]; T = T[(T < n0).all(1)]
    e = np.vstack([T[:, [0, 1]], T[:, [1, 2]]])
    return connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), shape=(n0, n0)), directed=False)[0]


def lightest(template):
    """The lightest mesh that still holds together: fewer cells, until a thin part (a tail, a leg) would come away.
    Returned with its light painted in."""
    floor = template()[2].get("light", 0)   # (a family whose detail needs it asks for more cells: anatomy.fine)
    for res in sorted({max(r, floor) for r in LIGHT_STEPS}):
        model = build(template, res=res, splits=LIGHT_SPLITS, bare_face=True)
        if pieces(model) == 1:
            break
    # then the same shapes skinned fine and cut to half its triangles, round where they curve (owner, 17 Dec), with
    # the face drawn on the grid skin carried over unchanged; kept only if it too holds together
    skin_tris = int((model["T"][:model["nbody"]] < model["nsoft"]).all(1).sum())
    smooth = build(template, splits=LIGHT_SPLITS, tris=int(skin_tris * SMOOTH_SHARE), face_of=model)
    return bake(smooth if pieces(smooth) == 1 else model)
