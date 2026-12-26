class_name BeehiveKit
## The Beehive's hives (owner, 26 Dec: "looks outdated and bad"): a straw skep wound of rope round a true dome, and
## a painted wooden hive, its boxes stepped and flared under a pitched roof. Each stands at its yard spot, its way in
## to the front.

const COIL := 0.052             # a rope of straw, thick
const SKEP_SIDES := 18
const ROPE_STEPS := 2           # the points of a rope's round
const ROPE_OUT := 0.32          # how far a rope stands out of the dome (of its thickness)
const STRAW := Color("#e3b04b")
const STRAW_DEEP := Color("#c58a2f")
const WOOD := Color("#8a5a34")
const WOOD_LIGHT := Color("#b98149")
const DARK := Color("#2b1a10")
const FLARE := 0.022            # a painted box is this much wider at its foot, each side
const SHADE := 0.2              # the soft shade under each reaches this far past it
const ROOF := Color("#a85a2e")
const LID_OVER := 0.045         # its lid reaches this far past it..
const LID_THICK := 0.02
const LIFT := 0.1               # a painted hive's legs


## Yard feature `f` (a bench, a straw hive or a painted one) of the building in `ctx`. The `lead` is the one a finished
## Beehive's star floats over.
static func add(ctx: Dictionary, f: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var spot := BuildingSpec.yard_spot(f, ctx["fw"], ctx["fd"])
	var at := Vector3(spot.x, 0, spot.y)
	var top := 0.0
	match str(f["type"]):
		"hive_bench":
			var size := Vector2(float(f["w"]), float(f["d"]))
			top = _bench(root, at, size.x, size.y, float(f["h"]))
			BuildingDress.shade_pool(root, at, size + Vector2.ONE * SHADE)
		"straw_hive":
			var r := float(f["r"])
			top = _straw(root, at + Vector3(0, float(f.get("up", 0.0)), 0), r, int(f["coils"]), bool(f.get("lead", false)))
			if f.get("lead", false):
				ctx["upper_lo"] = at + Vector3(-r, 0, -r)
				ctx["upper_hi"] = at + Vector3(r, top, r)
		"painted_hive":
			top = _painted(root, at, float(f["w"]), int(f["boxes"]), Color.html(str(f["color"])))
			BuildingDress.shade_pool(root, at, Vector2.ONE * (float(f["w"]) + SHADE))
	ctx["top"] = maxf(float(ctx.get("top", 0.0)), top)


## A plank bench of `w` by `d` for straw hives, on stout legs.
static func _bench(root: Node3D, at: Vector3, w: float, d: float, h: float) -> float:
	var wood := ModelKit.surface(WOOD_LIGHT, "boards", 0.2)
	var leg := ModelKit.paint(WOOD)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var c := at + Vector3(x * (w / 2.0 - 0.06), 0, z * (d / 2.0 - 0.06))
			ModelKit.box(root, c - Vector3(0.028, 0, 0.028), c + Vector3(0.028, h - 0.03, 0.028), leg)
	ModelKit.box(root, at + Vector3(-w / 2.0 + 0.04, h - 0.065, d / 2.0 - 0.05), at + Vector3(w / 2.0 - 0.04, h - 0.03,
		d / 2.0 - 0.03), leg)
	ModelKit.box(root, at + Vector3(-w / 2.0, h - 0.035, -d / 2.0), at + Vector3(w / 2.0, h, d / 2.0), wood)
	return h


## The dome's radius at `t` (0 its foot .. 1 its top), `r` at its widest.
static func _dome(r: float, t: float) -> float:
	var fat := 1.0 - pow(absf(t - 0.16) / 0.86, 2.5)
	return r * sqrt(maxf(fat, 0.0))


## A straw hive: a rope of straw wound round and up a dome, a loop of it at the top, an arched way in with a rim of
## rope and a landing board. The `lead` one of a finished Beehive wears a small shingled cone, and a gold collar
## under it.
static func _straw(root: Node3D, at: Vector3, r: float, coils: int, lead: bool) -> float:
	var tall := coils * COIL
	for k in coils:
		var mid := _dome(r, (k + 0.5) / coils)
		var below := _dome(r, float(k) / coils)
		var above := _dome(r, minf((k + 1.0) / coils, 0.985))
		var rope: Array = []
		for s in ROPE_STEPS + 1:
			var u := float(s) / ROPE_STEPS
			var on := lerpf(below, above, u)
			on = lerpf(on, mid, 4.0 * u * (1.0 - u) * 0.5) + sin(PI * u) * COIL * ROPE_OUT
			rope.append(Vector2(on, (k + u) * COIL))
		var part := ModelKit.lathe(root, rope, ModelKit.paint(STRAW if k % 2 == 0 else STRAW.lerp(STRAW_DEEP, 0.55)),
			SKEP_SIDES)
		part.position = at
	var top := at.y + tall
	if lead:
		_collar(root, at + Vector3(0, tall * 0.7 - 0.02, 0), _dome(r, 0.7) + 0.004)
		var cone := ModelKit.lathe(root, [Vector2(r * 0.98, 0.0), Vector2(r * 1.02, 0.025), Vector2(r * 0.5, r * 0.42),
			Vector2(0.012, r * 0.86)], ModelKit.surface(ROOF, "shingles", 0.0), SKEP_SIDES)
		cone.position = at + Vector3(0, tall * 0.8, 0)
		top = at.y + tall * 0.8 + r * 0.86
		ModelKit.ball(root, Vector3(at.x, top + 0.012, at.z), 0.026, ModelKit.paint(ROOF.darkened(0.2)))
	else:
		ModelKit.ball(root, at + Vector3(0, tall + 0.004, 0), r * 0.3, ModelKit.paint(STRAW_DEEP), Vector3(1.0, 0.55, 1.0))
		var loop := ModelKit.lathe(root, ModelKit.arc(Vector2(0.034, 0.0), 0.014, 0.0, TAU, 6), ModelKit.paint(STRAW), 10)
		loop.rotation.x = PI / 2.0
		loop.position = at + Vector3(0, tall + r * 0.16 + 0.028, 0)
		top += r * 0.16 + 0.07
	_arch(root, at, _dome(r, 0.1), 0.05 * r / 0.2, ModelKit.paint(STRAW_DEEP))
	ModelKit.box(root, at + Vector3(-0.062, -0.004, r * 0.86), at + Vector3(0.062, 0.014, r + 0.085), ModelKit.paint(WOOD))
	return top


## An arched way in at the front of a hive, `r` out from its middle and `half` wide each way, in a rim of `mat`.
static func _arch(root: Node3D, at: Vector3, r: float, half: float, mat: Material) -> void:
	var z := at.z + r + COIL * ROPE_OUT
	for ring: Array in [[half + 0.02, mat, 0.004], [half, ModelKit.paint(DARK), 0.011]]:
		var w: float = ring[0]
		var outline: Array = [Vector2(w, 0.0)]
		outline.append_array(ModelKit.arc(Vector2(0.0, half * 0.9), w, 0.0, PI, 8))
		outline.append(Vector2(-w, 0.0))
		var face: Array = []
		for k in range(1, outline.size() - 1):
			var tri: Array = []
			for p: Vector2 in [outline[0], outline[k], outline[k + 1]]:
				# (it leans back with the dome as it goes up)
				tri.append(Vector3(at.x + p.x, at.y + 0.012 + p.y, z + float(ring[2]) - p.y * 0.1))
			face.append(tri)
		ModelKit.faces(root, face, Vector3(at.x, at.y + 0.05, at.z), ring[1])


## A painted wooden hive: `boxes` boxes one on another, each flared over the one below it, on splayed legs, a
## landing board at a slot, a pitched shingle roof with a lip.
static func _painted(root: Node3D, at: Vector3, w: float, boxes: int, col: Color) -> float:
	var half := w / 2.0
	var box := w * 0.46
	var trim := ModelKit.paint(Color("#f6efe0"))
	var wall := ModelKit.paint(col)
	var shade := ModelKit.paint(col.darkened(0.16))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var c := at + Vector3(x * (half - 0.03), 0, z * (half - 0.03))
			ModelKit.box(root, c - Vector3(0.018, 0, 0.018), c + Vector3(0.018, LIFT, 0.018), ModelKit.paint(WOOD))
	var y := at.y + LIFT
	ModelKit.box(root, Vector3(at.x - half - 0.012, y - 0.024, at.z - half - 0.012), Vector3(at.x + half + 0.012, y,
		at.z + half + 0.012), trim)
	for k in boxes:
		var a := half + (FLARE if k > 0 else 0.0)
		var b := half - 0.004
		var y1 := y + box
		var ring := func(e: float, h: float) -> Array:
			return [Vector3(at.x - e, h, at.z - e), Vector3(at.x + e, h, at.z - e), Vector3(at.x + e, h, at.z + e),
				Vector3(at.x - e, h, at.z + e)]
		var lo: Array = ring.call(a, y)
		var hi: Array = ring.call(b, y1)
		var sides: Array = []
		for s in 4:
			sides.append([lo[s], lo[(s + 1) % 4], hi[(s + 1) % 4], hi[s]])
		sides.append(lo)
		ModelKit.faces(root, sides, Vector3(at.x, (y + y1) / 2.0, at.z), wall)
		if k > 0:   # (a handhold in each upper box, on the two sides seen)
			ModelKit.box(root, Vector3(at.x - w * 0.14, y + box * 0.5, at.z + half + 0.002), Vector3(at.x + w * 0.14,
				y + box * 0.68, at.z + half + 0.016), shade, false)
			ModelKit.box(root, Vector3(at.x + half + 0.002, y + box * 0.5, at.z - w * 0.14), Vector3(at.x + half + 0.016,
				y + box * 0.68, at.z + w * 0.14), shade, false)
		y = y1
	# The way in: a slot over a landing board, under a small porch.
	var foot := at.y + LIFT
	ModelKit.box(root, Vector3(at.x - w * 0.3, foot + 0.008, at.z + half - 0.01), Vector3(at.x + w * 0.3, foot + 0.04,
		at.z + half + 0.004), ModelKit.paint(DARK), false)
	ModelKit.box(root, Vector3(at.x - w * 0.38, foot - 0.012, at.z + half), Vector3(at.x + w * 0.38, foot + 0.006,
		at.z + half + 0.075), ModelKit.paint(WOOD_LIGHT))
	ModelKit.box(root, Vector3(at.x - w * 0.36, foot + 0.046, at.z + half), Vector3(at.x + w * 0.36, foot + 0.062,
		at.z + half + 0.03), trim)
	ModelKit.box(root, Vector3(at.x - half - 0.02, y - 0.006, at.z - half - 0.02), Vector3(at.x + half + 0.02, y + 0.018,
		at.z + half + 0.02), trim)
	return _lid(root, Vector3(at.x, y + 0.018, at.z), half, w * 0.5, ROOF, wall)


## A painted hive's pitched lid on `foot`, `half` each way, its ridge `rise` over it: two slopes of three broad boards
## with a lip, its gables the hive's own paint.
static func _lid(root: Node3D, foot: Vector3, half: float, rise: float, col: Color, gable: Material) -> float:
	var out := half + LID_OVER
	var ends: Array = []
	for x: float in [-1.0, 1.0]:
		ends.append([foot + Vector3(x * half, 0, -half), foot + Vector3(x * half, 0, half), foot + Vector3(x * half,
			rise, 0)])
	ModelKit.faces(root, ends, foot + Vector3(0, rise * 0.3, 0), gable)
	var fall := rise / half
	for z: float in [-1.0, 1.0]:
		for k in 3:
			var a := out * (1.0 - k / 3.0)
			var b := out * (1.0 - (k + 1) / 3.0)
			var up := Vector3(0, LID_THICK, 0)
			var lap := Vector3(0, 0.006, 0)
			var lo := foot + Vector3(0, rise - fall * a, z * a) + lap
			var hi := foot + Vector3(0, rise - fall * b, z * b)
			var wide := Vector3(half + LID_OVER, 0, 0)
			ModelKit.faces(root, [[lo - wide + up, lo + wide + up, hi + wide + up, hi - wide + up], [lo - wide, lo + wide,
				lo + wide + up, lo - wide + up], [lo + wide, hi + wide, hi + wide + up, lo + wide + up], [lo - wide, hi - wide,
				hi - wide + up, lo - wide + up]], (lo + hi) / 2.0, ModelKit.paint(col if k % 2 == 0 else col.lightened(0.08)))
	ModelKit.box(root, foot + Vector3(-out - 0.004, rise + LID_THICK - 0.012, -0.018), foot + Vector3(out + 0.004,
		rise + LID_THICK + 0.014, 0.018), ModelKit.paint(col.darkened(0.15)))
	return foot.y + rise + LID_THICK


## The round gold collar of a finished Beehive's lead hive, `r` out, standing on `at`.
static func _collar(root: Node3D, at: Vector3, r: float) -> void:
	var ring := ModelKit.lathe(root, [Vector2(r, 0.0), Vector2(r + 0.02, 0.012), Vector2(r + 0.02, 0.034),
		Vector2(r, 0.046)],
		ModelKit.gold(), SKEP_SIDES)
	ring.position = at
