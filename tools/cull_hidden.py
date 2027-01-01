#!/usr/bin/env python3
"""Leaves out of a building's file every face nobody can ever see (tools/export_buildings.gd runs it).

The farm's camera never turns and sees without perspective, and a building never turns either. So whatever is buried in a
hill, stands behind a wall or lies inside another part is hidden for good, and is only work for the phone. The faces that
merely point away are gone already (ExportBuildings._seen_only).

First a rounded shape gives up the faces that only make it rounder than the phone can show (a reed's head had 129 of them on
five dots): none moves its outline by more than SLACK. Then each face of the solid surfaces is looked at from the farm's eye, and from the eye of the water that mirrors it: it stays
if any of its points is in sight of either. Only still, solid parts hide others: not the leaves, water, glass and flowers,
and nothing that moves. Needs numpy and meshoptimizer (pip). Run: python3 tools/cull_hidden.py <eye x,y,z> <file.glb> ...
"""
import ctypes
import json
import struct
import sys

import numpy as np
from meshoptimizer import SIMPLIFY_ERROR_ABSOLUTE
from meshoptimizer.simplifier import lib

SOLID = {"paint", "wall", "kit_yard"}    # what hides, and is thinned
SHADE = "shade_only"                     # the shape that casts its shadow (ModelKit.SHADE)
LEAVES = "leaves"                        # its leaf cards, and the plain shapes under them (ModelKit.LEAVES)
TURNS = "spin_"                          # a part that goes round, seen from every side (DecorMotion.SPIN): only made simpler
YARD = "yard_parts"                      # the farm's own things in it, drawn from here in its picture alone (FarmParts.YARD)
BODY = "body"                            # the still part of the model (ModelKit.BODY)
PIXELS = 520.0                           # how finely it is looked at: dots a tile (a phone shows about 150 at its closest)
SLACK = 0.003                            # how far a simpler shape may be off (tiles): under half a dot at the closest zoom
SOFT = 0.02                              # ..and how far the shape that casts its shadow may be: a shadow's edge is soft
INNER = 0.012                            # ..and the plain shape under a crown's leaves, seen only in their gaps
ROUND = 0.004                            # ..and a part that goes round, never looked at still
BENDS = 0.004                            # ..and what a normal a whole turn off counts as, in the same measure
LEAN = {"paint", "wall", "kit_glass"}     # what is made simpler
NEAR = 0.006                             # a face this little behind another still counts as seen (tiles)
SPOTS = np.array([[1, 1, 1], [8, 1, 1], [1, 8, 1], [1, 1, 8], [4, 4, 1], [1, 4, 4], [4, 1, 4], [5, 2, 1], [1, 5, 2], [2, 1, 5],
                  [2, 5, 1], [1, 2, 5], [5, 1, 2]], float)
SPOTS /= SPOTS.sum(1, keepdims=True)
KINDS = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32, 5120: np.int8, 5122: np.int16}
WIDE = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def read(path):
    raw = open(path, "rb").read()
    size = struct.unpack("<I", raw[12:16])[0]
    return json.loads(raw[20:20 + size]), bytes(raw[20 + size + 8:])


def numbers(doc, blob, at):
    acc = doc["accessors"][at]
    view = doc["bufferViews"][acc["bufferView"]]
    kind, wide = KINDS[acc["componentType"]], WIDE[acc["type"]]
    start = view.get("byteOffset", 0) + acc.get("byteOffset", 0)
    step = view.get("byteStride", 0) or kind().itemsize * wide
    rows = np.ndarray((acc["count"], step), np.uint8, blob, start)[:, :kind().itemsize * wide]
    return np.frombuffer(rows.tobytes(), kind).reshape(-1, wide)


def frame(eye):
    """The picture's right and down, and the way towards the eye."""
    way = np.array(eye, float)
    way /= np.linalg.norm(way)
    right = np.cross([0.0, 1.0, 0.0], way)
    right /= np.linalg.norm(right)
    return np.stack([right, np.cross(way, right), way])


def seen_from(eye, faces):
    """Which of `faces` (n, 3, 3) have a point in sight of `eye`."""
    at = faces @ frame(eye).T
    low = at[:, :, :2].min((0, 1))
    flat = (at[:, :, :2] - low) * PIXELS
    deep = at[:, :, 2]
    size = np.ceil(flat.max((0, 1))).astype(int) + 2
    nearest = np.full((size[1], size[0]), -np.inf)
    turn = np.cross(faces[:, 1] - faces[:, 0], faces[:, 2] - faces[:, 0]) @ np.array(eye, float)
    for k in np.nonzero(turn > 0)[0]:
        p, z = flat[k], deep[k]
        x0, y0 = np.maximum(np.floor(p.min(0)).astype(int), 0)
        x1, y1 = np.ceil(p.max(0)).astype(int) + 1
        area = (p[1, 0] - p[0, 0]) * (p[2, 1] - p[0, 1]) - (p[2, 0] - p[0, 0]) * (p[1, 1] - p[0, 1])
        if abs(area) < 1e-9:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1) + 0.5, np.arange(y0, y1) + 0.5)
        b = ((gx - p[0, 0]) * (p[2, 1] - p[0, 1]) - (p[2, 0] - p[0, 0]) * (gy - p[0, 1])) / area
        c = ((p[1, 0] - p[0, 0]) * (gy - p[0, 1]) - (gx - p[0, 0]) * (p[1, 1] - p[0, 1])) / area
        inside = (b >= 0) & (c >= 0) & (b + c <= 1)
        here = nearest[y0:y1, x0:x1]
        depth = z[0] + b * (z[1] - z[0]) + c * (z[2] - z[0])
        here[inside] = np.maximum(here[inside], depth[inside])
    spots = np.einsum("sk,fkd->fsd", SPOTS, np.concatenate([flat, deep[:, :, None]], 2))
    col = np.clip(spots[:, :, 0].astype(int), 0, size[0] - 1)
    row = np.clip(spots[:, :, 1].astype(int), 0, size[1] - 1)
    slope = np.abs(turn) / np.maximum(np.linalg.norm(np.cross(faces[:, 2] - faces[:, 0], faces[:, 1] - faces[:, 0]), axis=1), 1e-12)
    give = NEAR + 1.5 / PIXELS / np.maximum(slope, 0.15)   # (a face seen edge on runs deep across one dot)
    clear = spots[:, :, 2] >= nearest[row, col] - give[:, None]
    # (big faces are looked at all over, not at a few spots: a long wall may show at one end only)
    out = clear.any(1)
    for k in np.nonzero(~out & (turn > 0))[0]:
        p, z = flat[k], deep[k]
        n = int(np.ceil(np.ptp(p, 0).max() / 3.0))
        if n < 4:
            continue
        u, v = np.meshgrid(np.linspace(0, 1, n + 1), np.linspace(0, 1, n + 1))
        ok = u + v <= 1
        u, v = u[ok], v[ok]
        q = p[0] + u[:, None] * (p[1] - p[0]) + v[:, None] * (p[2] - p[0])
        d = z[0] + u * (z[1] - z[0]) + v * (z[2] - z[0])
        cx = np.clip(q[:, 0].astype(int), 0, size[0] - 1)
        cy = np.clip(q[:, 1].astype(int), 0, size[1] - 1)
        out[k] = bool((d >= nearest[cy, cx] - give[k]).any())
    return out


def leaner(points, normals, colours, index, slack):
    """`index` with fewer faces, the shape it draws within `slack`."""
    # (points alike in place, facing and colour are one: a ball's seam would hold it as it is)
    _, first, same = np.unique(np.round(np.concatenate([points * 1e4, normals * 50.0, colours * 255.0], 1)), axis=0,
                               return_index=True, return_inverse=True)
    flat = first[same.reshape(-1)][index.reshape(-1)].astype(np.uint32)
    extra = np.concatenate([normals, colours], 1).astype(np.float32)
    weigh = np.array([BENDS] * normals.shape[1] + [BENDS * 2.0] * colours.shape[1], np.float32)
    out = np.zeros(len(flat), np.uint32)
    spots = points.astype(np.float32)
    free = np.zeros(len(points), np.uint8)
    off = ctypes.c_float(0.0)
    # (called by hand: the package's own wrapper leaves out what kind each number is)
    call = lib.meshopt_simplifyWithAttributes
    call.restype = ctypes.c_size_t
    call.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_size_t, ctypes.c_void_p, ctypes.c_size_t, ctypes.c_size_t,
                     ctypes.c_void_p, ctypes.c_size_t, ctypes.c_void_p, ctypes.c_size_t, ctypes.c_void_p, ctypes.c_size_t,
                     ctypes.c_float, ctypes.c_uint, ctypes.c_void_p]
    n = call(out.ctypes.data, flat.ctypes.data, len(flat), spots.ctypes.data, len(spots), 12, extra.ctypes.data,
             extra.shape[1] * 4, weigh.ctypes.data, len(weigh), free.ctypes.data, 0, slack, SIMPLIFY_ERROR_ABSOLUTE,
             ctypes.byref(off))
    return out[:n].reshape(-1, 3)


def simpler(doc, blob, prim, name, slack, inner=False):
    """`prim` with fewer faces. `inner`: only the plain shapes under leaf cards (TEXCOORD_1.x: 0 on them), the cards as they are."""
    at = prim["attributes"]
    points = numbers(doc, blob, at["POSITION"])
    tint = numbers(doc, blob, at["COLOR_0"]) if "COLOR_0" in at else np.zeros((len(points), 1))
    tint = tint / (np.iinfo(tint.dtype).max if tint.dtype.kind == "u" else 1.0)
    was = numbers(doc, blob, prim["indices"]).reshape(-1, 3)
    plain = numbers(doc, blob, at["TEXCOORD_1"])[was[:, 0], 0] >= 0.0 if inner else np.ones(len(was), bool)
    now = np.concatenate([leaner(points, numbers(doc, blob, at["NORMAL"]), tint, was[plain], slack), was[~plain].astype(np.uint32)])
    print("  %s: %d faces, %d do" % (name, len(was), len(now)))
    used, fresh = np.unique(now, return_inverse=True)
    made = bytearray(blob)
    for key in list(at):
        at[key] = put(doc, made, numbers(doc, blob, at[key])[used], doc["accessors"][at[key]], key == "POSITION")
    prim["indices"] = put(doc, made, fresh.reshape(-1, 1).astype(np.uint32), {"type": "SCALAR"}, False)
    return bytes(made)


def under(doc, name):
    """Every node somewhere under one whose name begins with `name`."""
    found, todo = set(), [c for n in doc["nodes"] if n.get("name", "").startswith(name) for c in n.get("children", [])]
    while todo:
        found.add(todo[-1])
        todo.extend(doc["nodes"][todo.pop()].get("children", []))
    return found


def thin(path, eye):
    doc, blob = read(path)
    names = [m.get("name", "") for m in doc.get("materials", [])]
    found = []
    turning = under(doc, TURNS)
    yard = under(doc, YARD)
    for at, node in enumerate(doc["nodes"]):
        if "mesh" in node and node.get("name", "").startswith(SHADE):
            for prim in doc["meshes"][node["mesh"]]["primitives"]:
                points = numbers(doc, blob, prim["attributes"]["POSITION"])
                was = numbers(doc, blob, prim["indices"]).reshape(-1, 3)
                none = np.zeros((len(points), 1))
                now = leaner(points, none, none, was, SOFT)
                print("  its shadow: %d faces, %d do" % (len(was), len(now)))
                used, fresh = np.unique(now, return_inverse=True)
                made = bytearray(blob)
                prim["attributes"]["POSITION"] = put(doc, made, points[used], {"type": "VEC3"}, True)
                prim["indices"] = put(doc, made, fresh.reshape(-1, 1).astype(np.uint32), {"type": "SCALAR"}, False)
                blob = bytes(made)
            continue
        inner = node.get("name", "").startswith(LEAVES)
        if "mesh" in node and (inner or at in turning or at in yard):
            for prim in doc["meshes"][node["mesh"]]["primitives"]:
                blob = simpler(doc, blob, prim, LEAVES if inner else TURNS if at in turning else YARD, INNER if inner else ROUND, inner)
            continue
        if "mesh" not in node or not node.get("name", "").startswith(BODY):
            continue
        for prim in doc["meshes"][node["mesh"]]["primitives"]:
            kind = names[prim.get("material", 0)]
            if kind in LEAN and "indices" in prim:
                blob = simpler(doc, blob, prim, kind, SLACK)
            if kind in SOLID and "indices" in prim:
                found.append(prim)
    if not found:
        return 0, 0
    parts = []
    for prim in found:
        points = numbers(doc, blob, prim["attributes"]["POSITION"]).astype(float)
        index = numbers(doc, blob, prim["indices"]).reshape(-1, 3)
        parts.append((points[index], index))
    faces = np.concatenate([p[0] for p in parts])
    low = [eye[0], -eye[1], eye[2]]
    keep = seen_from(eye, faces) | seen_from(low, faces)
    added = bytearray(blob)
    begin = 0
    for prim, (own, index) in zip(found, parts):
        stays = index[keep[begin:begin + len(own)]]
        begin += len(own)
        used, fresh = np.unique(stays, return_inverse=True)
        for name in list(prim["attributes"]):
            at = prim["attributes"][name]
            prim["attributes"][name] = put(doc, added, numbers(doc, blob, at)[used], doc["accessors"][at], name == "POSITION")
        small = np.uint16 if len(used) < 65536 else np.uint32
        prim["indices"] = put(doc, added, fresh.reshape(-1, 1).astype(small), {"type": "SCALAR"}, False)
    write(path, *tidy(doc, bytes(added)))
    return len(faces), int(keep.sum())


def put(doc, blob, rows, like, bounds):
    while len(blob) % 4:
        blob.append(0)
    doc["bufferViews"].append({"buffer": 0, "byteOffset": len(blob), "byteLength": rows.nbytes})
    if rows.nbytes % 4 and rows.shape[1] * rows.itemsize % 4 and rows.shape[1] > 1:
        raise ValueError("a row of %d bytes is not on a step of four" % (rows.shape[1] * rows.itemsize))
    blob.extend(rows.tobytes())
    made = {"bufferView": len(doc["bufferViews"]) - 1, "componentType": {v: k for k, v in KINDS.items()}[rows.dtype.type],
            "count": len(rows), "type": like["type"]}
    if like.get("normalized"):
        made["normalized"] = True
    if bounds:
        made["min"] = [float(v) for v in rows.min(0)]
        made["max"] = [float(v) for v in rows.max(0)]
    doc["accessors"].append(made)
    return len(doc["accessors"]) - 1


def tidy(doc, blob):
    """Only the numbers something still uses, one after the other."""
    used = {}
    views, accs, out = [], [], bytearray()

    def moved(at):
        if at not in used:
            acc = dict(doc["accessors"][at])
            rows = numbers(doc, blob, at)
            while len(out) % 4:
                out.append(0)
            views.append({"buffer": 0, "byteOffset": len(out), "byteLength": rows.nbytes})
            out.extend(rows.tobytes())
            acc["bufferView"] = len(views) - 1
            acc.pop("byteOffset", None)
            accs.append(acc)
            used[at] = len(accs) - 1
        return used[at]

    for mesh in doc["meshes"]:
        for prim in mesh["primitives"]:
            prim["attributes"] = {k: moved(v) for k, v in prim["attributes"].items()}
            if "indices" in prim:
                prim["indices"] = moved(prim["indices"])
    if doc.get("images") or doc.get("skins") or doc.get("animations"):
        raise ValueError("a building's file has shapes alone")
    doc["bufferViews"], doc["accessors"] = views, accs
    return doc, bytes(out)


def write(path, doc, blob):
    blob += b"\0" * (-len(blob) % 4)
    doc["buffers"] = [{"byteLength": len(blob)}]
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 20 + len(text) + 8 + len(blob)))
        f.write(struct.pack("<II", len(text), 0x4E4F534A) + text + struct.pack("<II", len(blob), 0x004E4942) + blob)


if __name__ == "__main__":
    at = [float(v) for v in sys.argv[1].split(",")]
    for name in sys.argv[2:]:
        was, now = thin(name, at)
        print("%s: %d faces, %d of them ever seen" % (name.split("/")[-1], was, now))
