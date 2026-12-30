class_name GableKit
extends RefCounted
## The triangle of wall under a roof's end, and the roof's edges, dressed as a carpenter does and as the buildings pack
## does (owner, 30 Dec: "add certain other components... using the pack to make them look more beautiful"): a truss
## under the peak, brackets under the eaves, a hayloft door that sits in the wall of the gable and never on the slope.
## All of it is told by the roof itself (`crest`): which way its ridge runs, how high it rises, how far it hangs out.

const TRUSS := 0.026           # a truss's timbers are this thick..
const TRUSS_AT := 0.48         # ..its beam this far up the gable..
const TRUSS_IN := 0.035        # ..and it hangs this far in from the roof's edge
const LEAST_RISE := 0.24       # a lower roof wears none
const BRACKET := 0.022         # a bracket's thickness, how far down the wall its foot stands..
const BRACKET_DOWN := 0.13
const BRACKET_OUT := 0.8       # ..and how much of the overhang it reaches
const LOFT := Vector2(0.17, 0.52)   # a hayloft door: its share of the wall's width and of the gable's height..
const LOFT_MOST := Vector2(0.34, 0.36)
const LOFT_UP := 0.05          # ..standing this far over the walls' top
const HOOD := 0.045            # the beam over it, and how far that comes out
const HOOD_OUT := 0.2
const HAY := Color("#e2c25a")
const ROPE := Color("#c8a96a")


## What the roof on `lo`..`hi` tells the parts under it; the last one told is the topmost.
static func told(ctx: Dictionary, kind: String, lo: Vector3, hi: Vector3, rise: float, over: float) -> void:
	if not ctx.has("roofs"):
		ctx["roofs"] = []
	(ctx["roofs"] as Array).append({"kind": kind, "lo": lo, "hi": hi, "rise": rise, "over": over,
		"front": hi.z - lo.z > hi.x - lo.x})   # (its ridge runs to the front: that end is the one seen)


static func crest(ctx: Dictionary) -> Dictionary:
	var all: Array = ctx.get("roofs", [])
	return all.back() if not all.is_empty() else {}


static func ridged(r: Dictionary) -> bool:
	return str(r.get("kind", "")) in ["gable", "gambrel"]


## A point on the topmost ridge, `along` it (0 its end the camera sees, 1 the far one).
static func on_ridge(ctx: Dictionary, along: float) -> Vector3:
	var lo: Vector3 = ctx["lo"]
	var hi: Vector3 = ctx["hi"]
	var r := crest(ctx)
	if ridged(r):
		lo = r["lo"]
		hi = r["hi"]
	var mid := (lo + hi) / 2.0
	var top := float(ctx.get("top", hi.y))
	return Vector3(mid.x, top, lerpf(hi.z, lo.z, along)) if bool(r.get("front", false)) \
		else Vector3(lerpf(hi.x, lo.x, along), top, mid.z)


## A holder on the gable end the camera sees of roof `r`: x across it, y up from the walls' top, z out from the wall.
static func face(root: Node3D, r: Dictionary) -> Node3D:
	var lo: Vector3 = r["lo"]
	var hi: Vector3 = r["hi"]
	var at := Node3D.new()
	if bool(r["front"]):
		at.position = Vector3((lo.x + hi.x) / 2.0, hi.y, hi.z)
	else:
		at.transform = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(hi.x, hi.y, (lo.z + hi.z) / 2.0))
	root.add_child(at)
	return at


static func _wide(r: Dictionary) -> float:
	var size: Vector3 = (r["hi"] as Vector3) - (r["lo"] as Vector3)
	return size.x if bool(r["front"]) else size.z


## Half the gable's width `up` over the walls' top, inside the roof.
static func _half_at(r: Dictionary, up: float) -> float:
	var half := _wide(r) / 2.0
	var rise := float(r["rise"])
	if str(r["kind"]) == "gambrel":   # (steep to the knee, shallow over it: ModelKit._ridge_roof)
		var knee := rise * 0.62
		return lerpf(half, half * 0.7, up / knee) if up < knee else lerpf(half * 0.7, 0.0, (up - knee) / (rise - knee))
	return half * (1.0 - up / rise)


## A collar beam under the peak with a king post on it and a strut each side, in the overhang where the barge boards
## hang: the pack's own.
static func truss(ctx: Dictionary, r: Dictionary, trim: Color) -> void:
	var rise := float(r["rise"])
	if not ridged(r) or rise < LEAST_RISE:
		return
	var at := face(ctx["root"], r)
	var z := float(r["over"]) - TRUSS_IN
	var y := rise * (0.62 if str(r["kind"]) == "gambrel" else TRUSS_AT)
	var half := _half_at(r, y)
	var paint := ModelKit.paint(trim)
	TimberKit.beam(at, Vector3(-half, y, z), Vector3(half, y, z), TRUSS, paint)
	TimberKit.beam(at, Vector3(0, y, z), Vector3(0, rise, z), TRUSS, paint)
	for side: float in [-1.0, 1.0]:
		var to := lerpf(y, rise, 0.42)
		TimberKit.beam(at, Vector3(0, y, z), Vector3(side * _half_at(r, to), to, z), TRUSS * 0.85, paint)


## A knee brace from the wall out to the eave at each of `spots` along the eave the camera sees.
static func brackets(ctx: Dictionary, r: Dictionary, trim: Color, spots: Array[float]) -> void:
	if not ridged(r):
		return
	var root: Node3D = ctx["root"]
	var hi: Vector3 = r["hi"]
	var out := float(r["over"]) * BRACKET_OUT
	var drop := out * float(r["rise"]) / (_wide(r) / 2.0 + float(r["over"]))
	var paint := ModelKit.paint(trim)
	for s in spots:
		var foot := Vector3(hi.x, hi.y - BRACKET_DOWN - drop, s) if bool(r["front"]) else Vector3(s, hi.y - BRACKET_DOWN
			- drop, hi.z)
		var way := Vector3(out, 0, 0) if bool(r["front"]) else Vector3(0, 0, out)
		TimberKit.beam(root, foot, foot + way + Vector3(0, BRACKET_DOWN - BRACKET, 0), BRACKET, paint)


## The hayloft door in the topmost gable: a boarded leaf with its X in a frame, a tuft of hay on its sill, and over it
## the hoist's beam with its rope.
static func loft_door(ctx: Dictionary, trim: Color, wall: Color) -> void:
	var r := crest(ctx)
	if not ridged(r):
		return
	var rise := float(r["rise"])
	var tall := minf(rise * LOFT.y, LOFT_MOST.y)
	var half := minf(minf(_wide(r) * LOFT.x, LOFT_MOST.x), _half_at(r, LOFT_UP + tall) - 0.07)
	if half < 0.05 or tall < 0.1:
		return
	var at := face(ctx["root"], r)
	var white := ModelKit.paint(trim)
	ModelKit.box(at, Vector3(-half - 0.03, LOFT_UP - 0.03, 0.0), Vector3(half + 0.03, LOFT_UP + tall + 0.03, 0.022), white)
	BuildingModel.leaf(at, Vector3(-half, LOFT_UP, 0.004), Vector2(half * 2.0, tall), wall, trim)
	for k in 3:
		BuildingDress.bead(at, Vector3((k - 1) * half * 0.6, LOFT_UP - 0.015, 0.05), 0.03, ModelKit.paint(HAY),
			Vector3(1.5, 0.7, 1.0))
	var y := LOFT_UP + tall + 0.05
	if y + HOOD < rise * 0.94:
		ModelKit.box(at, Vector3(-HOOD / 2.0, y, 0.0), Vector3(HOOD / 2.0, y + HOOD, HOOD_OUT), white)
		ModelKit.box(at, Vector3(-0.006, y - 0.16, HOOD_OUT - 0.035), Vector3(0.006, y, HOOD_OUT - 0.023),
			ModelKit.paint(ROPE), false)
