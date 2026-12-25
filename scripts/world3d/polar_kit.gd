class_name PolarKit
extends RefCounted
## The Polar Lodge (owner, 25 Dec; claude/polar-home-design-2026-12-25): a blue timber lodge in the snow among pines,
## before it a frozen lake with a wooden bridge over it. Its house is the homes' own (BuildingModel, the timber kit),
## its rooms are the Zoo's (ZooKit.room), its ice and snow IceKit's. What is its own is here, each a feature of its
## record in data/building_models.json:
##   polar_front  the entrance under its own gable, an open room each side under a plank roof hung with icicles, and
##                (`lofts`) a gabled room over each
##   ice_lake     the lake (`at`, `rx`, `rz`), `plates` of ice along its shore, floes adrift (`floes`: [x and z from its
##                middle, half sizes, turn]; the first `loose` of them give under who stands on them, IceLife) and the
##                bridge (`lamps`: a lantern on its end posts)
##   snow_yard    the lasting snow, with its heaps, and rocks
##   polar_wood   pines: [x, z, size], stood by the yard as a Zoo's trees are (ZooKit.growing)
## Places are in tiles from the plot's back left corner.

const FEATURES := ["polar_front", "ice_lake", "snow_yard", "polar_wood"]   # not-ui (record keys)
const LINING := Color("#a37c54")     # a room's sides and back
const STONE := Color("#8ea3b3")
const DEEP := 0.52           # how far the rooms stand out from the house's front wall
const EDGE := 0.05           # ..and in from its ends
const HALF := 0.46           # the entrance's half width; how far out it stands before the rooms; its walls' height
const ENTRY_OUT := 0.18
const ENTRY_TALL := 1.2
const LEAF := 0.25           # a room's half door, and its opening from floor to beam
const TALL := 0.96
const LOFT_LEAF := 0.1       # a loft's rail; its opening; its half width; how far out; from the middle to it; how high
const LOFT_TALL := 0.46
const LOFT_HALF := 0.38
const LOFT_DEEP := 0.36
const LOFT_ALONG := 0.95
const LOFT_UP := 0.06
const PENT_RISE := 0.15      # the rooms' roof: how much it falls, over how far, in how many boards
const PENT_RUN := 0.6
const PENT_LONG := 0.64
const PENT_BOARDS := 9
const STEPS := [[0.44, 0.09, 0.14], [0.52, 0.045, 0.27]]   # half width, height, how far out
const RING_BEADS := 12       # the lifebuoy over the door
const RING_WIDE := 0.125
const RING_RED := Color("#d8402f")
const RING_WHITE := Color("#fbf6ec")
const BRIDGE_FROM := 0.3     # the bridge begins this far before the entrance..
const BRIDGE_TO := 4.72      # ..and ends here; its half width; its deck's height
const BRIDGE_HALF := 0.31
const BRIDGE_HIGH := 0.16
const BRIDGE_BOARD := 0.105
const BRIDGE_POSTS := 5
const BRIDGE_CLEAR := 0.42   # no plate of the shore this near the bridge's line
const POST_TALL := 0.44
const ROPE_SAG := 0.07
const ROPE_PIECES := 6
const BOARDS := ["#a5744a", "#97683f", "#b08052"]   # not-ui
const BEAM := Color("#6d4527")
const POST := Color("#8a5f3a")
const ROPE := Color("#d9c08c")
const CAP := Color("#eef5fb")         # the snow on a post's head
const IRON := Color("#2b3a44")
const ROCK := Color("#8396a6")
const SNOW_EDGE := 0.26      # the snow keeps this far in from the plot's edge
const LAKE_SEED := 12


static func feature(ctx: Dictionary, f: Dictionary) -> bool:
	match str(f.get("type", "")):
		"polar_front":
			_front(ctx, f)
		"ice_lake":
			_lake(ctx, f)
		"snow_yard":
			_snow(ctx, f)
		"polar_wood":
			pass   # (stood by the yard: `growing`)
		_:
			return false
	return true


static func _measures(s: Dictionary, fp: Vector2i) -> Dictionary:
	var body: Dictionary = s["body"]
	var at: Array = body["at"]
	var mid := float(at[0]) * fp.x
	var half_w := float(body["w"]) * fp.x / 2.0
	return {"mid": mid, "left": mid - half_w + EDGE, "right": mid + half_w - EDGE, "eave": float(body["h"]),
		"front": (float(at[1]) + float(body["d"]) / 2.0) * fp.y}


## Its rooms, in ZooKit.rooms' own terms ([] for another building).
static func rooms(s: Dictionary, fp: Vector2i) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var f := ZooKit.of(s, "polar_front")
	if f.is_empty():
		return out
	var m := _measures(s, fp)
	for side: float in [-1.0, 1.0]:
		var end: float = m["left"] if side < 0.0 else m["right"]
		var post: float = float(m["mid"]) + side * HALF
		out.append({"at": Vector3((end + post) / 2.0, BuildingSpec.PLINTH + ZooKit.FLOOR, float(m["front"]) + DEEP),
			"leaf": LEAF, "loft": false, "wide": absf(end - post)})
	if f.get("lofts", false):
		for side: float in [-1.0, 1.0]:
			out.append({"at": Vector3(float(m["mid"]) + side * LOFT_ALONG, float(m["eave"]) + LOFT_UP + ZooKit.FLOOR,
				float(m["front"]) + LOFT_DEEP), "leaf": LOFT_LEAF, "loft": true, "wide": LOFT_HALF * 2.0})
	return out


## Before the entrance's steps: where the home's "z z z" rises at night.
static func doorstep(s: Dictionary, fp: Vector2i) -> Vector3:
	var m := _measures(s, fp)
	return Vector3(m["mid"], 0.0, float(m["front"]) + DEEP + ENTRY_OUT + float(STEPS[1][2]))


## The bridge's deck: its line's x, where it begins and ends (z), its height.
static func bridge(s: Dictionary, fp: Vector2i) -> Dictionary:
	var m := _measures(s, fp)
	return {"x": m["mid"], "from": float(m["front"]) + DEEP + ENTRY_OUT + BRIDGE_FROM, "to": BRIDGE_TO,
		"high": BRIDGE_HIGH + 0.018}


## What the yard stands: its pines, one batch (ZooKit.growing).
static func growing(s: Dictionary) -> Array[Dictionary]:
	var at: Array[Transform3D] = []
	for row: Array in ZooKit.of(s, "polar_wood").get("trees", []):
		# (none turned: its leaves nobody can see are left out, for the farm's one view: LeafCull)
		at.append(Transform3D(Basis.from_scale(Vector3.ONE * float(row[2])), Vector3(float(row[0]), 0.03, float(row[1]))))
	var out: Array[Dictionary] = []
	if not at.is_empty():
		out.append({"at": at, "key": "snowy_pine", "build": IceKit.pine})
	return out


# ---------------------------------------------------------------- the house's front


static func _front(ctx: Dictionary, f: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var s: Dictionary = ctx["spec"]
	var m := _measures(s, Vector2i(roundi(float(ctx["fw"])), roundi(float(ctx["fd"]))))
	var trim := ModelKit.paint(Color.html(str(s["trim"])))
	var roof := Color.html(str((s["roof"] as Dictionary)["color"]))
	var wall := ModelKit.surface(ctx["wall"], "planks")
	var stone := ModelKit.surface(STONE, "stone")
	var mid: float = m["mid"]
	var y0 := BuildingSpec.PLINTH
	var z0: float = m["front"]
	var z1 := z0 + DEEP
	ModelKit.box(root, Vector3(float(m["left"]) - 0.06, 0, z0), Vector3(float(m["right"]) + 0.06, y0, z1 + 0.06), stone)
	for x: Array in [[m["left"], mid - HALF], [mid + HALF, m["right"]]]:
		ZooKit.room(root, Vector3(x[0], y0, z0), Vector3(x[1], y0 + TALL, z1), LEAF, trim, wall, LINING)
		_pent(root, float(x[0]) - 0.1, float(x[1]) + 0.02, y0 + TALL + 0.26, z0, roof, trim)
		IceKit.icicles(root, Vector3(float(x[0]) - 0.08, y0 + TALL + 0.095, z1 + 0.13),
			Vector3(x[1], y0 + TALL + 0.095, z1 + 0.13), int(float(x[0]) * 10))
	if f.get("lofts", false):
		for side: float in [-1.0, 1.0]:
			_loft(root, Vector3(mid + side * LOFT_ALONG, float(m["eave"]) + LOFT_UP, z0), trim, wall, roof)
	_entrance(root, Vector3(mid, y0, z1), z0, trim, wall, roof)


## The plank roof over a room, from the house's wall at height `y` down past the room's beam.
static func _pent(root: Node3D, a: float, b: float, y: float, z: float, col: Color, edge: Material) -> void:
	var slope := Node3D.new()
	root.add_child(slope)
	slope.position = Vector3(0, y, z)
	slope.rotation.x = atan2(PENT_RISE, PENT_RUN)
	for k in PENT_BOARDS:
		ModelKit.box(slope, Vector3(lerpf(a, b, float(k) / PENT_BOARDS), -0.012, -0.02),
			Vector3(lerpf(a, b, float(k + 1) / PENT_BOARDS) + 0.004, 0.018 + 0.01 * (k % 2), PENT_LONG),
			ModelKit.paint(col.lightened(0.05 * (k % 3))))
	ModelKit.box(slope, Vector3(a - 0.01, -0.03, PENT_LONG - 0.01), Vector3(b + 0.01, 0.034, PENT_LONG + 0.02), edge)


## A little gabled room over a room, `at` the middle of its floor at the house's wall.
static func _loft(root: Node3D, at: Vector3, trim: Material, wall: Material, roof: Color) -> void:
	var z := at.z + LOFT_DEEP
	var top := at.y + LOFT_TALL + 0.08
	ModelKit.box(root, Vector3(at.x - LOFT_HALF - 0.03, at.y - 0.16, at.z), Vector3(at.x + LOFT_HALF + 0.03, at.y,
		z + 0.03), wall)
	ZooKit.room(root, Vector3(at.x - LOFT_HALF, at.y, at.z), Vector3(at.x + LOFT_HALF, at.y + LOFT_TALL, z), LOFT_LEAF,
		trim, wall, LINING)
	ZooKit.gabled(root, Vector3(at.x - LOFT_HALF, top, at.z - 0.5), Vector3(at.x + LOFT_HALF, top, z), 0.32, 0.09, roof)
	IceKit.icicles(root, Vector3(at.x - LOFT_HALF, at.y - 0.16, z + 0.03), Vector3(at.x + LOFT_HALF, at.y - 0.16,
		z + 0.03), int(at.x * 10))


## The way in, standing forward under its own gable, a lifebuoy on it.
static func _entrance(root: Node3D, at: Vector3, back: float, trim: Material, wall: Material, roof: Color) -> void:
	var y0 := at.y
	var z := at.z + ENTRY_OUT
	var top := y0 + ENTRY_TALL
	var stone := ModelKit.surface(STONE, "stone")
	ModelKit.box(root, Vector3(at.x - HALF - 0.05, 0, at.z), Vector3(at.x + HALF + 0.05, y0, z + 0.06), stone)
	ModelKit.box(root, Vector3(at.x - HALF, y0 * 0.5, back), Vector3(at.x + HALF, top, z), wall)
	for side: float in [-1.0, 1.0]:
		var x := at.x + side * HALF
		ModelKit.box(root, Vector3(x - 0.055, 0.06, z - 0.05), Vector3(x + 0.055, top, z + 0.04), trim)
	ModelKit.box(root, Vector3(at.x - HALF - 0.035, top - 0.1, z - 0.05), Vector3(at.x + HALF + 0.035, top, z + 0.045),
		trim)
	ZooKit.doors(root, Vector3(at.x, y0, z))
	ZooKit.gabled(root, Vector3(at.x - HALF, top, back - 0.45), Vector3(at.x + HALF, top, z), 0.52, 0.1, roof)
	for step: Array in STEPS:
		ModelKit.box(root, Vector3(at.x - float(step[0]), 0, z), Vector3(at.x + float(step[0]), step[1], z + float(step[2])),
			stone)
	for k in RING_BEADS:
		var round_it := TAU * k / RING_BEADS
		var bead := ModelKit.soft_box(root, Vector3(-0.04, -0.029, -0.022), Vector3(0.04, 0.029, 0.022),
			ModelKit.paint(RING_RED if int(k / 1.5) % 2 == 0 else RING_WHITE), 0.016)
		bead.position = Vector3(at.x + cos(round_it) * RING_WIDE, top + 0.17 + sin(round_it) * RING_WIDE, z + 0.11)
		bead.rotation.z = round_it + PI / 2.0


# ---------------------------------------------------------------- before the house


static func _snow(ctx: Dictionary, f: Dictionary) -> void:
	var lake := ZooKit.of(ctx["spec"], "ice_lake")
	IceKit.ground(ctx["root"], Vector2(SNOW_EDGE, SNOW_EDGE), Vector2(float(ctx["fw"]), float(ctx["fd"]))
		- Vector2(SNOW_EDGE, SNOW_EDGE), Vector4(lake["at"][0], lake["at"][1], lake["rx"], lake["rz"]), f["heaps"])
	for row: Array in f.get("rocks", []):
		var at := Vector3(float(row[0]), 0.06, float(row[1]))
		var rock := ModelKit.facet_ball(ctx["root"], at, float(row[2]), ModelKit.paint(ROCK))
		rock.scale *= Vector3(1, 0.8, 1)
		rock.rotation.y = float(row[0]) * 9.0


static func _lake(ctx: Dictionary, f: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var c := Vector3(float(f["at"][0]), 0.0, float(f["at"][1]))
	var half := Vector2(float(f["rx"]), float(f["rz"]))
	var water := PondModel.still(c, half)
	water.set_meta(ModelKit.KEEP, true)   # (its own: the ground beside it joins the building)
	root.add_child(water)
	var rng := RandomNumberGenerator.new()
	rng.seed = LAKE_SEED
	var n := int(f["plates"])
	for k in n:
		var a := TAU * (k + rng.randf_range(-0.16, 0.16)) / n
		if absf(cos(a)) * half.x < BRIDGE_CLEAR:
			continue
		var far := rng.randf_range(0.95, 1.04)
		var wide := rng.randf_range(0.2, 0.33)
		var r := Vector2(wide, wide * rng.randf_range(0.55, 0.75))
		var tall := rng.randf_range(0.055, 0.12)
		var turn := atan2(cos(a) * half.y, -sin(a) * half.x)
		var at := c + Vector3(cos(a) * half.x * far, 0.0, sin(a) * half.y * far)
		IceKit.plate(root, at, r, tall, turn, 100 + k)
		IceKit.foot(root, at, r, turn, 100 + k)
	var floes: Array = f["floes"]
	for k in floes.size():
		var row: Array = floes[k]
		IceKit.floe(root, c + Vector3(float(row[0]), 0, float(row[1])), Vector2(row[2], row[3]), float(row[4]),
			int(float(row[0]) * 50) + 300, k if k < int(f["loose"]) else -1)
	var over := bridge(ctx["spec"], Vector2i(roundi(float(ctx["fw"])), roundi(float(ctx["fd"]))))
	_bridge(root, over, f.get("lamps", false))


## The wooden bridge from the entrance out over the lake: a plank deck, posts with a rope between, snow on their heads.
## Its boards are walked on: little snow lies there.
static func _bridge(root: Node3D, over: Dictionary, lamps: bool) -> void:
	var made := Node3D.new()
	root.add_child(made)
	var x0: float = over["x"]
	var a: float = over["from"]
	var b: float = over["to"]
	for side: float in [-1.0, 1.0]:
		var x := x0 + side * (BRIDGE_HALF - 0.05)
		TimberKit.beam(made, Vector3(x, BRIDGE_HIGH - 0.035, a), Vector3(x, BRIDGE_HIGH - 0.035, b), 0.05,
			ModelKit.paint(BEAM))
	var n := roundi((b - a) / BRIDGE_BOARD)
	for k in n:
		ModelKit.box(made, Vector3(x0 - BRIDGE_HALF - 0.012 * (k % 2), BRIDGE_HIGH - 0.012, lerpf(a, b, float(k) / n)
			+ 0.004), Vector3(x0 + BRIDGE_HALF + 0.012 * ((k + 1) % 2), BRIDGE_HIGH + 0.018, lerpf(a, b, float(k + 1) / n)
			- 0.004), ModelKit.surface(Color.html(BOARDS[k % BOARDS.size()]), "boards"))
	for side: float in [-1.0, 1.0]:
		var x := x0 + side * (BRIDGE_HALF + 0.01)
		var last := Vector3.INF
		for k in BRIDGE_POSTS:
			var z := lerpf(a + 0.05, b - 0.05, float(k) / (BRIDGE_POSTS - 1))
			ModelKit.cylinder(made, Vector3(x, -0.02, z), 0.036, POST_TALL, ModelKit.surface(POST, "logs"), 0.033, 9)
			if not lamps or k in [1, 2, 3]:
				ModelKit.ball(made, Vector3(x, POST_TALL - 0.015, z), 0.05, ModelKit.paint(CAP), Vector3(1, 0.62, 1))
			else:
				_lantern(made, Vector3(x, POST_TALL - 0.02, z))
			var tip := Vector3(x, POST_TALL - 0.09, z)
			if last != Vector3.INF:
				for q in ROPE_PIECES:
					TimberKit.beam(made, _hung(last, tip, float(q) / ROPE_PIECES), _hung(last, tip, float(q + 1) / ROPE_PIECES),
						0.02, ModelKit.paint(ROPE))
			last = tip
	IceKit.wear_snow(made, IceKit.SWEPT)


static func _hung(a: Vector3, b: Vector3, along: float) -> Vector3:
	return a.lerp(b, along) - Vector3(0, ROPE_SAG * sin(PI * along), 0)


static func _lantern(root: Node3D, at: Vector3) -> void:
	var iron := ModelKit.paint(IRON)
	ModelKit.box(root, at + Vector3(-0.05, 0, -0.05), at + Vector3(0.05, 0.025, 0.05), iron)
	ModelKit.box(root, at + Vector3(-0.038, 0.025, -0.038), at + Vector3(0.038, 0.125, 0.038), ModelKit.glass())
	ModelKit.cylinder(root, at + Vector3(0, 0.125, 0), 0.062, 0.06, iron, 0.012, 8)
