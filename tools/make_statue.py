#!/usr/bin/env python3
"""Turns a bought statue model (a binary STL, as 3D-printing sites give them) into the game's statue file:
reduced to a few thousand triangles, smoothed, stood on the ground facing +x, one unit tall, with a shade
painted into its hollows so the statue stone (shaders/statue3d.gdshader) reads its carving.

    python3 tools/make_statue.py DOWNLOADED.stl art/licensed/lion_statue.obj [--tris 9000]

Licensed models are NOT in this repository (docs/ASSETS.md, "Licensed models"): art/licensed/ is ignored by git.
Whoever builds the game with the statue needs their own licensed copy of the original and runs this once."""
import struct
import sys

import numpy as np

SMOOTH = ((0.5, 1), (-0.53, 1))   # Taubin smoothing: a step in, a step out, so the shape does not shrink
SHADE = (0.06, 0.3, 9.0)          # a hollow's shade, the stone's own, and how fast a hollow darkens


def read_stl(path):
    b = open(path, "rb").read()
    n = struct.unpack("<I", b[80:84])[0]
    if 84 + 50 * n != len(b):
        sys.exit("not a binary STL: %s" % path)
    rec = np.dtype([("n", "<f4", 3), ("v", "<f4", (3, 3)), ("a", "<u2")])
    return np.frombuffer(b, offset=84, dtype=rec, count=n)["v"].astype(np.float64).reshape(-1, 3)


def cluster(v, cell):
    """Every point in a cell of the grid becomes one (their middle); triangles that collapse or repeat go."""
    _, inv = np.unique(np.floor(v / cell).astype(np.int64), axis=0, return_inverse=True)
    inv = inv.ravel()
    count = np.bincount(inv)
    pos = np.stack([np.bincount(inv, weights=v[:, i]) / count for i in range(3)], 1)
    f = inv.reshape(-1, 3)
    f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2])]
    _, first = np.unique(np.sort(f, axis=1), axis=0, return_index=True)
    return pos, f[np.sort(first)]


def neighbour_mean(pos, f):
    total = np.zeros_like(pos)
    count = np.zeros(len(pos))
    for a, b in ((0, 1), (1, 2), (2, 0)):
        for i, j in ((a, b), (b, a)):
            np.add.at(total, f[:, i], pos[f[:, j]])
            np.add.at(count, f[:, i], 1)
    return total / np.maximum(count, 1)[:, None]


def normals(pos, f):
    n = np.cross(pos[f[:, 1]] - pos[f[:, 0]], pos[f[:, 2]] - pos[f[:, 0]])
    out = np.zeros_like(pos)
    for i in range(3):
        np.add.at(out, f[:, i], n)
    return out / np.maximum(np.linalg.norm(out, axis=1), 1e-9)[:, None]


def main():
    args = sys.argv[1:]
    want = 9000
    if "--tris" in args:
        at = args.index("--tris")
        want = int(args[at + 1])
        args = args[:at] + args[at + 2:]
    if len(args) != 2:
        sys.exit(__doc__)
    v = read_stl(args[0])
    lo, hi = np.ptp(v, axis=0).max() / 200.0, np.ptp(v, axis=0).max() / 10.0
    for _ in range(18):   # the finest grid that keeps it within the wanted triangles
        cell = (lo + hi) / 2.0
        pos, f = cluster(v, cell)
        lo, hi = (cell, hi) if len(f) > want else (lo, cell)
    pos, f = cluster(v, hi)
    for step, times in SMOOTH:
        for _ in range(times):
            pos = pos + step * (neighbour_mean(pos, f) - pos)
    pos = np.stack([-pos[:, 1], pos[:, 2], -pos[:, 0]], 1)   # z up and facing -y -> y up and facing +x
    pos[:, 1] -= pos[:, 1].min()
    pos /= pos[:, 1].max()
    for i in (0, 2):
        pos[:, i] -= (pos[:, i].min() + pos[:, i].max()) / 2.0
    n = normals(pos, f)
    hollow = np.einsum("ij,ij->i", neighbour_mean(pos, f) - pos, n)   # above 0: its neighbours stand over it
    shade = SHADE[1] - (SHADE[1] - SHADE[0]) * np.clip(hollow * SHADE[2] / np.ptp(pos[:, 0]) * 20.0, -0.5, 1.0)
    with open(args[1], "w") as out:
        out.write("# made by tools/make_statue.py from a licensed model: not for redistribution\n")
        for p, s in zip(pos, shade):
            out.write("v %.4f %.4f %.4f %.3f %.3f %.3f\n" % (p[0], p[1], p[2], s, s, s))
        for q in n:
            out.write("vn %.3f %.3f %.3f\n" % tuple(q))
        for a, b, c in f + 1:
            out.write("f %d//%d %d//%d %d//%d\n" % (a, a, b, b, c, c))
    print("%s: %d points, %d triangles" % (args[1], len(pos), len(f)))


if __name__ == "__main__":
    main()
