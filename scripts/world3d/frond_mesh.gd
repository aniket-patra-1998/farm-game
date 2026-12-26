class_name FrondMesh
extends RefCounted
## The leaves of palms and banana trees, added to a tree's own SurfaceTool: each a strip bent along its arch, folded
## along its rib, with a feather frond or a banana's paddle cut out of it (art/textures/frond_leaves.png,
## frond3d.gdshader). Each is laid along `at`'s +x from its base at `at`'s origin. Its vertices carry its leaf colour
## and how lit it is there, in UV how far along it each point is (x) and the leaf's own beat (y): what the shader bobs
## it by; in UV2 its place in the picture.

const ARCH_PULL := 0.18       # how much a leaf's droop also pulls its tip in toward the trunk
const STEPS := 7              # pieces along a leaf
const TIP_SHADE := 0.3        # light falls off down its arch: its tip is this much less lit than its base
# How far a leaf's edges fall below its rib, of its half width; where it is in the picture, of its height; and how
# nearly before its tree's fruit it may hang (a cosine towards the farm's eye).
const FEATHER := {"fold": 0.45, "top": 0.0, "tall": 0.5, "clear": 0.9}
const PADDLE := {"fold": 0.34, "top": 0.5, "tall": 0.375, "clear": 0.72}
const PICTURE_X := Vector2(0.01, 0.985)   # ..and the ends of it there
const PICTURE_HALF := 0.485               # how far from its rib the picture's edge is, of its height in it


## A point `s` (0..1) along a leaf `length` long that climbs by `rise` and falls by `droop`.
static func along(length: float, rise: float, droop: float, s: float) -> Vector3:
	return Vector3(length * s * (1.0 - ARCH_PULL * s * droop), length * (rise * s - droop * s * s), 0)


## A leaf `length` long and `wide` to each side (`kind`: FEATHER, PADDLE), of leaf colour `paint`, lit `lit` at its
## base.
static func leaf(st: SurfaceTool, at: Transform3D, length: float, rise: float, droop: float, wide: float,
		kind: Dictionary, paint: Color, lit: float, beat: float) -> void:
	for k in STEPS:
		for side: float in [-1.0, 1.0]:
			for corner: Array in [[k, 0.0], [k + 1, 0.0], [k + 1, side], [k, 0.0], [k + 1, side], [k, side]]:
				var s := float(corner[0]) / STEPS
				var out: float = corner[1]
				st.set_color(Color(paint.r, paint.g, paint.b, clampf(lit - TIP_SHADE * s * s, 0.0, 1.0)))
				st.set_uv(Vector2(s, beat))
				st.set_uv2(Vector2(lerpf(PICTURE_X.x, PICTURE_X.y, s),
					float(kind["top"]) + (0.5 + PICTURE_HALF * out) * float(kind["tall"])))
				var off := Vector3(0, -wide * float(kind["fold"]) * absf(out), wide * out)
				st.add_vertex(at * (along(length, rise, droop, s) + off))
