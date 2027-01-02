"""Locks of coat that stand out of the skin (owner, 22 Dec: "that hairy 3d look", not "polished and plastiky"): many
small soft pieces, each growing from a point of the skin along the way the coat lies, dark at its root and light at
its tip, and lit as the skin under it is, so together they read as one soft coat (as the trees' leaves do). Hair is
long and combed back and down, wool short and broad and every way, feathers broad and lying close."""
import numpy as np
from scipy.spatial import cKDTree

# how many of each the whole skin would carry; length and half width in the animal's heights; how far it stands off the
# skin (0 lying, 1 straight up); how much each strays from the way the coat lies; its root's and its tip's light
KINDS = {   # (combed: owner, 31 Dec, "too haphazard and coarse": each lies the way its neighbours do, close to the skin)
    "sleek": dict(n=400, long=0.058, wide=0.02, up=0.1, stray=0.05, root=0.97, tip=1.02),        # horses, cattle, goats, dogs
    "shaggy": dict(n=560, long=0.115, wide=0.027, up=0.2, stray=0.1, root=0.92, tip=1.04),       # highland cattle, ponies
    "soft": dict(n=440, long=0.066, wide=0.024, up=0.17, stray=0.1, root=0.96, tip=1.02),        # rabbits, foals
    "short": dict(n=440, long=0.05, wide=0.02, up=0.1, stray=0.06, root=0.96, tip=1.02),         # the big cats
    "down": dict(n=460, long=0.056, wide=0.026, up=0.26, stray=0.2, root=0.96, tip=1.02),        # chicks, a silkie hen
    "wool": dict(n=380, long=0.07, wide=0.045, up=0.2, stray=0.35, root=0.94, tip=1.03),
    "feathers": dict(n=330, long=0.115, wide=0.05, up=0.06, stray=0.03, root=0.95, tip=1.02),
}
WIDEST = 0.62                     # how far along it a lock is widest: past that a short round end, never a point
FALL = 0.3                        # how much of its lift its end keeps: it curves over and lies back down (owner, 22 Dec: straight
# ones were "too sharp and pointed")
WAVY = dict(long=2.6, up=0.6, wide=0.62)    # a sleek animal's mane and tail: this much longer, lying closer and finer
ON_HEAD, ON_LEG = 0.5, 0.55       # how long they are there, against the body's
EYE_CLEAR = 1.75                  # none this near an eye (its own sizes), nor over the muzzle's front
CROWN = 1.05                      # the head's hair ends this many eye sizes above its eyes (horns and ears are bare)
UNDER = 0.07                      # ..and none this near a hard part, in the animal's heights
BORDER = 0.12                     # colours further apart than this are two coats, not two tones of one
DRESSED, DRESSED_FROM = 0.6, 1500  # an animal in cloth and gold (this many triangles of it) grows this share: the rest is covered
LONGEST = 0.25                    # tiles: a lock's length that counts as wholly loose in the wind (coat_hair.gdshaderinc)
HANGS = (0.0, 0.4, 0.4, 1.0)      # a lock's points: how much of its length each swings with
SEED = 11


def _spread(P, n, rng):
    """About `n` of the points `P`, evenly apart: each taken in turn unless one is already too near."""
    span = np.linalg.norm(np.ptp(P, axis=0)); lo, hi = 0.0, span; best = np.arange(min(n, len(P)))
    order = rng.permutation(len(P)); Q = P[order]; tree = cKDTree(Q)
    for _ in range(11):
        r = (lo + hi) / 2; free = np.ones(len(Q), bool); got = []
        for i in range(len(Q)):
            if free[i]:
                got.append(i); free[tree.query_ball_point(Q[i], r)] = False
        if len(got) > n:
            lo = r
        else:
            hi = r; best = np.array(got)
    return order[best]


# A lion's mane (owner, 27 Dec: "mane does not look hairy, instead looks like a clump"): long loose locks, one over another.
# n: how many; long, wide: in the animal's heights, round the face and down the neck; up: how far they stand off; curl: how
# far each bends to a side; tones: the light at its root, its two middles and its tip
MANE_NEAR = 0.3        # skin this near one of the mane's shapes is the mane's..
MANE_SHADE = 0.05      # ..when its colour is this near one of these mixes of the mane's own colour with its dark
MANE_MIXES = (0.35, 0.7, 1.0)
MANED_COAT = 0.45      # a maned animal's coat has this share of its kind's short locks: the mane hides the rest
TRESS = dict(n=430, crown=120, ring=0.225, fall=0.19, wide=0.034, up=(0.5, 0.26), curl=0.1, droop=0.12, stray=0.08, tones=(0.62, 0.9, 1.06, 1.22))


def tresses(a, W, on, cols, tile):
    """The model with a mane grown on the skin triangles `on`: from round the face the hair goes out and back, from the neck
    and the breast it falls. `cols`: gold (next to the face), the mane's own and its dark, mixed lock by lock."""
    k = TRESS; rng = np.random.RandomState(SEED + 1); T = a["T"]; V, N = a["V"], a["vn"]; tall = float(V[:a["nsoft"], 1].max())
    skin = np.nonzero(on)[0]; eye = np.mean([e[2] for e in a["eyes"]], 0); A, B, D = (V[T[skin][:, i]] for i in range(3)); area = np.linalg.norm(np.cross(B - A, D - A), axis=1)
    m = k["n"] * 8; f = rng.choice(len(skin), m, p=area / area.sum()); u, v = rng.rand(m), rng.rand(m); o = u + v > 1; u[o], v[o] = 1 - u[o], 1 - v[o]
    bary = np.stack([1 - u - v, u, v], 1); P = (V[T[skin[f]]] * bary[:, :, None]).sum(1)
    top = (P[:, 1] > eye[1] + 0.05 * tall) & (P[:, 2] > eye[2] - 0.3 * tall); over, rest = np.nonzero(top)[0], np.nonzero(~top)[0]   # over the brow, thickest
    pick = np.concatenate([over[_spread(P[over], k["crown"], rng)], rest[_spread(P[rest], k["n"] - k["crown"], rng)]])
    P, f, bary = P[pick], f[pick], bary[pick]; crown = (np.arange(len(pick)) < k["crown"])[:, None]
    nrm = (N[T[skin[f]]] * bary[:, :, None]).sum(1); nrm /= np.maximum(np.linalg.norm(nrm, axis=1, keepdims=True), 1e-9)
    w = (W[T[skin[f]]] * bary[:, :, None]).sum(1)
    face = eye * [0.0, 1.0, 1.0]; rel = P - face
    behind = np.clip((face[2] - P[:, 2]) / (0.42 * tall), 0, 1); low = np.clip((face[1] - P[:, 1]) / (0.34 * tall), 0, 1)
    ring = (1 - low) * (1 - 0.75 * behind); ring = ring[:, None]           # 1 round the face .. 0 on the neck and the breast
    out = rel * [1.0, 1.0, 0.0]; out /= np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-9)
    lies = ring * (out * 0.9 + [0.0, -0.25, -0.6]) + (1 - ring) * np.array([0.0, -1.0, -0.28]) + rng.normal(0, k["stray"], P.shape)
    lies -= (lies * nrm).sum(1, keepdims=True) * nrm; lies /= np.maximum(np.linalg.norm(lies, axis=1, keepdims=True), 1e-9)
    across = np.cross(nrm, lies); n = len(P)
    long = (ring * k["ring"] + (1 - ring) * k["fall"]) * tall * rng.uniform(0.75, 1.2, (n, 1)) * np.where(crown, 0.72, 1.0); wide = k["wide"] * tall * rng.uniform(0.8, 1.25, (n, 1)) * (1 - 0.35 * ring)
    up = ring * k["up"][0] + (1 - ring) * k["up"][1]; curl = across * rng.uniform(-1, 1, (n, 1)) * k["curl"] * long
    down = np.array([0.0, -1.0, 0.0]) * k["droop"] * long
    at = lambda s, bow: P - nrm * 0.012 * tall + lies * long * s * np.sqrt(1 - up ** 2) + nrm * long * up * bow + curl * s * s + down * s * s
    # a lock is six points and four triangles: its root, two across it a third of the way, two at three quarters, its tip
    a1, a2 = at(0.36, 0.42), at(0.74, 0.5)
    pts = np.stack([at(0.0, 0.0), a1 - across * wide, a1 + across * wide, a2 - across * wide * 0.72, a2 + across * wide * 0.72, at(1.0, 0.32)], 1)
    tris = np.array([[0, 1, 2], [1, 3, 2], [2, 3, 4], [3, 5, 4]]); tone = np.array(k["tones"])[[0, 1, 1, 2, 2, 3]]
    gold, own, dark = (np.array(c, float) for c in cols); depth = np.clip(1.25 * (1 - ring[:, 0]) + rng.uniform(-0.35, 0.35, n), 0, 1)[:, None]
    col = np.where(depth < 0.5, gold + (own - gold) * depth * 2, own + (dark - own) * (depth * 2 - 1)); base = len(V)
    more = (tris[None] + (base + np.arange(n) * 6)[:, None, None]).reshape(-1, 3)
    far = np.array([0.0, 0.3, 0.3, 0.7, 0.7, 1.0])[None, :] * long * tile / LONGEST
    lit = (tone[None, :, None] * np.ones((n, 6, 1))).reshape(-1, 1) * np.repeat(a["bake"][T[skin[f]]].mean(1), 6, 0)
    out = dict(a, V=np.vstack([V, pts.reshape(-1, 3)]), vn=np.vstack([N, np.repeat(nrm, 6, 0)]), T=np.vstack([T, more]),
               C=list(a["C"]) + [tuple(np.clip(c, 0, 1)) for c in col for _ in tris], bake=np.vstack([a["bake"], lit]),
               loose=np.concatenate([a["loose"], np.clip(far, 0, 1).reshape(-1)]))
    return out, np.vstack([W, np.repeat(w, 6, 0)])


def grow(a, W, kind, share, tile, long_hair=None, some=1.0):
    """The model `a` and its weights `W` with its locks added after everything else (from point a["locks"] on).
    `share`: how much coat each skin triangle wears (0: none grows there); `long_hair`: which are mane or tail;
    `tile`: the model's own measure to a tile. a["loose"]: how far each new point is from its lock's root, of LONGEST."""
    k = KINDS[kind]; rng = np.random.RandomState(SEED)
    T = a["T"]; n0 = a["nsoft"]; skin = np.nonzero((T[:a["nbody"]] < n0).all(1))[0]
    V, N = a["V"], a["vn"]; tall = float(V[:n0, 1].max())
    A, B, C = (V[T[skin][:, i]] for i in range(3)); area = 0.5 * np.linalg.norm(np.cross(B - A, C - A), axis=1)
    want = area * (share[skin] > 0); m = k["n"] * 9
    f = rng.choice(len(skin), m, p=want / want.sum()); u, v = rng.rand(m), rng.rand(m); out = u + v > 1; u[out], v[out] = 1 - u[out], 1 - v[out]
    bary = np.stack([1 - u - v, u, v], 1); P = (V[T[skin[f]]] * bary[:, :, None]).sum(1)
    nrm = (N[T[skin[f]]] * bary[:, :, None]).sum(1); nrm /= np.maximum(np.linalg.norm(nrm, axis=1, keepdims=True), 1e-9)
    w = (W[T[skin[f]]] * bary[:, :, None]).sum(1)
    head = w[:, 1:3].sum(1) > 0.5; legs = w[:, 4:12].sum(1) > 0.5
    ok = (P[:, 1] > 0.07 * tall) & ~(((w[:, 3] > 0.3) | head) & (kind == "feathers"))   # (a bird's tail feathers are shaped whole; its round head shows them as slivers)
    for e0, e1, at, _up in a["eyes"]:
        r = np.linalg.norm(V[e0:e1] - at, axis=1).max()
        ok &= (np.linalg.norm(P - at, axis=1) > EYE_CLEAR * r * 0.72) & ~(head & (P[:, 1] > at[1] + CROWN * r))   # (nor on horns)
    if head.any():
        front = P[head][:, 2].max(); back = P[head][:, 2].min()
        ok &= ~(head & (P[:, 2] > front - 0.34 * (front - back)))
    if a["nvb"] > n0:             # (none under what it wears: a cape, a cuff, a collar)
        ok &= cKDTree(V[n0:a["nvb"]]).query(P)[0] > UNDER * tall
    pick = np.nonzero(ok)[0]; most = int(k["n"] * some * (DRESSED if a["nbody"] - len(skin) > DRESSED_FROM else 1)); pick = pick[_spread(P[pick], most, rng)]
    P, nrm, w, f = P[pick], nrm[pick], w[pick], f[pick]; size = np.where(head[pick], ON_HEAD, np.where(legs[pick], ON_LEG, 1.0))
    mane = (long_hair[skin[f]] if long_hair is not None else np.zeros(len(f), bool)) | (w[:, 3] > 0.5)
    if kind == "short":           # (a lion: his mane, told by its colour; no cat's tail)
        mane &= w[:, 3] <= 0.5
    mane &= kind in ("sleek", "soft", "shaggy", "short"); size = np.where(mane, WAVY["long"] if kind in ("sleek", "short") else 1.25, size); up = np.where(mane, k["up"] * WAVY["up"], k["up"])[:, None]
    if kind in ("wool", "short"):
        size = np.where(w[:, 3] > 0.5, 0.5, size)   # (a little tail keeps its shape)
    lies = np.where(mane[:, None], [0.0, -0.93, -0.37], [0.0, -0.6, -0.8]) + rng.normal(0, k["stray"] * 0.5, (len(P), 3))
    lies -= (lies * nrm).sum(1, keepdims=True) * nrm; lies /= np.maximum(np.linalg.norm(lies, axis=1, keepdims=True), 1e-9)
    across = np.cross(nrm, lies)
    long = (k["long"] * tall * size * rng.uniform(0.8, 1.2, len(P)))[:, None]; wide = (k["wide"] * tall * np.sqrt(size) * np.where(mane, WAVY["wide"], 1.0))[:, None]
    root = P - nrm * 0.006 * tall
    # (one whose end would lie over another colour is left out: a patch, a dark face keeps its clean edge)
    mids = V[T[skin]].mean(1); cols = np.array([a["C"][t] for t in skin], float)
    _d, over = cKDTree(mids).query(P + lies * long * 0.8)
    clean = np.where(mane, lies[:, 1] < -0.5, np.abs(cols[over] - cols[f]).max(1) < BORDER)   # (and no strand of a mane straight out)
    P, nrm, w, f, root, lies, across, long, wide, up = (x[clean] for x in (P, nrm, w, f, root, lies, across, long, wide, up))
    # a petal: out of the skin at one point, widest well along it, its round end curved back down
    lift = nrm * up * long; along = lies * np.sqrt(1 - up ** 2) * long
    mid = root + along * WIDEST + lift * WIDEST * 1.25
    pts = np.stack([root, mid - across * wide, mid + across * wide, root + along + lift * FALL], 1)
    tris = [[0, 1, 2], [1, 3, 2]]; light = [k["root"], 1.0, 1.0, k["tip"]]
    per = pts.shape[1]; base = len(V); tone = rng.uniform(0.98, 1.02, len(P))
    more = (np.array(tris)[None, :, :] + (base + np.arange(len(P)) * per)[:, None, None]).reshape(-1, 3)
    out = dict(a, V=np.vstack([V, pts.reshape(-1, 3)]), vn=np.vstack([N, np.repeat(nrm, per, 0)]), T=np.vstack([T, more]),
               C=list(a["C"]) + [a["C"][skin[f[i]]] for i in range(len(P)) for _ in tris],
               bake=np.vstack([a["bake"], (np.array(light)[None, :] * tone[:, None]).reshape(-1, 1) * np.repeat(a["bake"][T[skin[f]]].mean(1), per, 0)]),
               locks=base, loose=np.clip(np.array(HANGS)[None, :] * long * tile / LONGEST, 0, 1).reshape(-1))
    return out, np.vstack([W, np.repeat(w, per, 0)])
