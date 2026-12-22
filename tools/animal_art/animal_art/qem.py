"""Fewer triangles, the same shape: quadric edge collapse (qem.c, built here with the system's C compiler on first use
and kept beside the tool's caches; nothing of it ships)."""
import ctypes
import os
import subprocess

import numpy as np

_HERE = os.path.dirname(__file__)
_LIB = None


def _lib():
    global _LIB
    if _LIB is None:
        src = os.path.join(_HERE, "qem.c")
        out = os.path.join(_HERE, "__pycache__", "qem.so")
        if not os.path.exists(out) or os.path.getmtime(out) < os.path.getmtime(src):
            os.makedirs(os.path.dirname(out), exist_ok=True)
            subprocess.run(["gcc", "-O3", "-shared", "-fPIC", "-o", out, src, "-lm"], check=True)
        _LIB = ctypes.CDLL(out)
        _LIB.simplify.restype = ctypes.c_int
    return _LIB


def simplify(V, T, target, hold=None):
    """(V, T) cut to about `target` triangles: the points that are left, renumbered, and their triangles. With `hold`
    (a strength for each triangle's three sides, 0 for a side free to move) also the old number of each point and
    triangle left: (V, T, points, triangles)."""
    V = np.ascontiguousarray(V, dtype=np.float64).copy()
    T = np.ascontiguousarray(T, dtype=np.int32).copy()
    keep = np.zeros(len(V), dtype=np.int32); src = np.zeros(len(T), dtype=np.int32); at = lambda a: a.ctypes.data_as(ctypes.c_void_p)
    held = None if hold is None else np.ascontiguousarray(hold, dtype=np.float64)
    n = _lib().simplify(at(V), len(V), at(T), len(T), int(target), at(keep), None if held is None else at(held), at(src))
    T = T[:n]
    used = np.zeros(len(V), bool); used[T.ravel()] = True
    remap = -np.ones(len(V), np.int64); remap[used] = np.arange(used.sum())
    return (V[used], remap[T]) if hold is None else (V[used], remap[T], np.nonzero(used)[0], src[:n])
