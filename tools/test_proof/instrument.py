#!/usr/bin/env python3
"""Readies a copy of the game for the test proof (tools/test_proof/run.sh): every function first asks `Proof.at(its
number)`, which notes that it was used and, when that function is the broken one, makes it do nothing. Writes
proof_functions.json: number -> [file, function, line]. Only ever run on a copy: it changes the scripts."""
import glob
import json
import os
import re
import sys

ROOT = sys.argv[1]
assert os.path.exists(os.path.join(ROOT, ".proof-copy")), "not a copy made by run.sh"
FUNC = re.compile(r"^(\t*)(?:static )?func (\w+)\(((?:[^()]|\((?:[^()]|\([^()]*\))*\))*)\)"
                  r"(?:\s*->\s*([\w\.\[\], ]+?))?\s*:[ \t]*(#.*)?$", re.M)
PLAIN = {"bool": "false", "int": "0", "float": "0.0", "String": '""', "Error": "OK", "StringName": '&""', "Dictionary": "{}",
         "Array": "[]", "Variant": "null", "Vector2": "Vector2.ZERO", "Vector3": "Vector3.ZERO",
         "Vector4": "Vector4.ZERO", "Vector2i": "Vector2i.ZERO", "Vector3i": "Vector3i.ZERO"}
MADE = {"Color", "Rect2", "Rect2i", "Transform3D", "Transform2D", "Basis", "AABB", "Callable", "NodePath", "RID",
        "Quaternion", "Plane", "Signal", "Projection"}
NEVER = {"_init", "_get_property_list", "_get", "_set", "_notification"}   # (what the engine calls while a thing is made)


def nothing(kind, enums):
    """What a function of this kind gives back when it does nothing (None: cannot be said)."""
    if kind is None or kind == "void":
        return ""
    if kind in PLAIN:
        return PLAIN[kind]
    if kind.startswith("Array["):
        return "[]"
    if kind.startswith("Dictionary["):
        return "{}"
    if kind in MADE or (kind.startswith("Packed") and kind.endswith("Array")):
        return kind + "()"
    if kind in enums or ("." in kind and kind.split(".")[1] not in inner):   # (the engine's own: Side, WindowMode)
        return "0 as " + kind
    return "null"


files = sorted(glob.glob(ROOT + "/scripts/**/*.gd", recursive=True) + glob.glob(ROOT + "/autoload/*.gd"))
files = [p for p in files if not p.endswith("/debug/proof.gd")]   # (the one that counts does not count itself)
texts = {p: open(p, encoding="utf-8").read() for p in files}
inner = {c for t in texts.values() for c in re.findall(r"^\s*class (\w+)", t, re.M)}
of_class = {p: re.search(r"^class_name (\w+)", t, re.M) for p, t in texts.items()}
named = {"%s.%s" % (of_class[p].group(1), e) for p, t in texts.items() if of_class[p]
         for e in re.findall(r"^\s*enum (\w+)", t, re.M)}
functions = []
for p in files:
    text = texts[p]
    enums = named | set(re.findall(r"^\s*enum (\w+)", text, re.M))
    out, last = [], 0
    for m in FUNC.finditer(text):
        name = m.group(2)
        kind = (m.group(4) or "").strip() or None
        body = text[m.end():m.end() + 4000]
        end = re.search(r"\n%s(?=[^\s#])" % m.group(1), body)
        body = body[:end.start()] if end else body
        gives = re.search(r"^\t+return\b[ \t]+\S", body, re.M) is not None
        if name in NEVER or (kind is None and gives):
            continue
        # (one that waits for frames gives back what it gives, like any other: `await` on it goes straight on)
        number = len(functions)
        functions.append([os.path.relpath(p, ROOT), name, text.count("\n", 0, m.start()) + 1, kind == "bool"])
        out.append(text[last:m.end()])
        tabs = m.group(1) + "\t"
        if kind == "bool":
            out.append("\n%sif Proof.at(%d): return Proof.says" % (tabs, number))
        else:
            out.append(("\n%sif Proof.at(%d): return %s" % (tabs, number, nothing(kind, enums))).rstrip())
        last = m.end()
    out.append(text[last:])
    open(p, "w", encoding="utf-8").write("".join(out))
json.dump(functions, open(os.path.join(ROOT, "proof_functions.json"), "w"))
print("%d functions in %d files" % (len(functions), len(files)))
