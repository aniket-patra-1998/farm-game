class_name ZooKit
extends RefCounted
## The Zoo (owner, 24 Dec; claude/wild-habitats-design-2026-12-24): a home for wild animals, a zoo house in a wood with
## a lake before it. Its house is the homes' own (BuildingModel, the timber kit); what is its own is here, each a
## feature of its record in data/building_models.json:
##   zoo_front   an entrance in the middle under its own gable and the name, an open stall each side of it under a plank
##               roof, and (`lofts`) a gabled loft over each stall. Stalls and lofts are real rooms one sees into, and
##               whoever is in stands inside whole (ZooLife), as the Stable's horses do; nothing is a painted hole.
##   zoo_lake    the game's own natural pond (PondModel) and, with `bridge`, the Duck Pond's arched bridge from the gate
##               to the door; without it a path of flat stones
##   zoo_plants  round bushes of the hedge's leaves (`bushes`: [x, z, half width, bloom]) and drifts of flowers
##               (`drifts`: [x, z, bloom, how many])
##   zoo_wood    the trees on both sides (`trees`: [x, z, which look of the record's `wood`], a look one batch) and the
##               ways its animals take (ZooLife)
## The trees, the flowers and the longer grass are stood by the yard (`growing`), not by the building: trees are drawn
## and cheapened as the farm's are, and a flower's or a tuft's card is a point until it is drawn, which no model file
## keeps.
## Places are in tiles from the plot's back left corner.

const FEATURES := ["zoo_front", "zoo_lake", "zoo_plants", "zoo_wood"]   # not-ui (record keys)
const WALL := Color("#f3e6c9")
const BOARD := Color("#8a5a34")      # half doors and the entrance's leaves
const INSIDE := Color("#6f4a2e")     # a room's sides and back
const STRAW := Color("#d8b765")
const PALE := Color("#f3eee2")
const NAME_BOARD := Color("#f8efd8")
const NAME_INK := Color("#6b3a1c")
const CLIMBER := Color("#4c9440")
const CREAM_BLOOM := Color("#fff6ea")
const DEEP := 0.5            # how far the stalls stand out from the house's front wall
const EDGE := 0.05           # ..and in from its ends
const STALL_LEAF := 0.25     # a stall's half door, and its opening from floor to beam
const STALL_TALL := 0.94
const LOFT_LEAF := 0.1       # a loft's rail; its opening; its half width; how far out it stands; from the middle to it
const LOFT_TALL := 0.44
const LOFT_HALF := 0.36
const LOFT_DEEP := 0.36
const LOFT_ALONG := 0.98
const LOFT_UP := 0.04
const FLOOR := 0.012
const ENTRY_OUT := 0.16      # the entrance stands this far out before the stalls; its walls' height
const ENTRY_TALL := 1.12
const DOOR_HALF := 0.26
const DOOR_TALL := 0.68
const STEPS := [[0.4, 0.09, 0.14], [0.46, 0.045, 0.26]]   # half width, height, how far out
const PENT_RISE := 0.13      # the stalls' roof
const PENT_OVER := 0.06
const PENT_BOARDS := 18
const POST := 0.045
const POST_TRIM := 0.052     # (a little more than the wall behind it, so no two faces lie in one plane)
const STRAWS := 12
const GABLE_BOARDS := 6
const BRIDGE_WIDE := 0.52
const BRIDGE_ARCH := 0.2
const BRIDGE_OFF := 0.1      # its ends stand this far off the water
const BUSH_CLUMPS := 34
const LEAF_CARD := 0.16       # a bush's or climber's usual leaf card
const GOLDEN := 2.39996      # radians: each clump this far round from the last, so they spread evenly
const FRUIT := {"fruit_shape": "round", "fruit_size": 1.15, "fruit_alts": []}   # (big enough to see from the farm)
const WOOD_DETAIL := 0.8
const FOOT_TUFTS := 3


static func feature(ctx: Dictionary, f: Dictionary) -> bool:
	match str(f.get("type", "")):
		"zoo_front":
			_front(ctx, f)
		"zoo_lake":
			_lake(ctx, f)
		"zoo_plants":
			_plants(ctx["root"], f, false)
		"zoo_wood":
			pass   # (stood by the yard: `growing`)
		_:
			return false
	return true


## Record `s`'s feature `type`, {} when it has none.
static func of(s: Dictionary, type: String) -> Dictionary:
	for f: Dictionary in s.get("features", []):
		if f.get("type") == type:
			return f
	return {}


## The rooms of the Zoo of record `s` on a plot of `fp`: {"at": the middle of its open front, on its floor, "leaf": its
## half door's height, "loft": bool, "wide": from side to side}: the left stall, the right one, then the lofts. None for
## another building.
static func rooms(s: Dictionary, fp: Vector2i) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var f := of(s, "zoo_front")
	if f.is_empty():
		# (the Polar Lodge and the Savanna Habitat have the same rooms)
		return PolarKit.rooms(s, fp) if of(s, "savanna_front").is_empty() else SavannaKit.rooms(s, fp)
	var m := _measures(s, fp, f)
	var floor_y := BuildingSpec.PLINTH + FLOOR
	for side: float in [-1.0, 1.0]:
		var end: float = m["left"] if side < 0.0 else m["right"]
		var post: float = float(m["mid"]) + side * float(m["half"])
		out.append({"at": Vector3((end + post) / 2.0, floor_y, float(m["front"]) + DEEP), "leaf": STALL_LEAF, "loft": false,
			"wide": absf(end - post)})
	if f.get("lofts", false):
		for side: float in [-1.0, 1.0]:
			out.append({"at": Vector3(float(m["mid"]) + side * LOFT_ALONG, float(m["eave"]) + LOFT_UP + FLOOR,
				float(m["front"]) + LOFT_DEEP), "leaf": LOFT_LEAF, "loft": true, "wide": LOFT_HALF * 2.0})
	return out


## How the animals of a home `s` with a life of its own go about (null: as a Zoo's do).
static func life_of(s: Dictionary) -> ZooLife:
	if not of(s, "watering_hole").is_empty():
		return SavannaLife.new()
	return null if of(s, "ice_lake").is_empty() else IceLife.new()


## Before the entrance's steps: where the home's "z z z" rises at night.
static func doorstep(s: Dictionary, fp: Vector2i) -> Vector3:
	if of(s, "zoo_front").is_empty():
		return PolarKit.doorstep(s, fp) if of(s, "savanna_front").is_empty() else SavannaKit.doorstep(s, fp)
	var m := _measures(s, fp, of(s, "zoo_front"))
	return Vector3(m["mid"], 0.0, float(m["front"]) + DEEP + ENTRY_OUT + float(STEPS[1][2]))


static func _measures(s: Dictionary, fp: Vector2i, f: Dictionary) -> Dictionary:
	var body: Dictionary = s["body"]
	var at: Array = body["at"]
	var mid := float(at[0]) * fp.x
	var half_w := float(body["w"]) * fp.x / 2.0
	return {"mid": mid, "left": mid - half_w + EDGE, "right": mid + half_w - EDGE, "eave": float(body["h"]),
		"front": (float(at[1]) + float(body["d"]) / 2.0) * fp.y, "half": float(f.get("half", 0.4))}


## What the yard stands: the wood's trees, one batch for each look, then every flower and tuft as one: {"at" (where each
## tree of the look stands), "key", "build" (its model, for Instancer) and "whole" (stood as it is, not in a batch: its
## cards have their material over them)}. None for another building.
static func growing(s: Dictionary, fp: Vector2i) -> Array[Dictionary]:
	if of(s, "zoo_wood").is_empty():
		return PolarKit.growing(s)
	var out := trees_of(s)
	if not of(s, "zoo_front").is_empty():   # (a savanna has its trees alone)
		out.append({"key": Instancer.key_of(["zoo_flowers", s["features"]]), "build": _flowers.bind(s, fp), "whole": true})
	return out


## A wood's trees, a batch a look (the record's `wood`).
static func trees_of(s: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var places := {}   # look -> where its trees stand
	for row: Array in of(s, "zoo_wood")["trees"]:
		if not places.has(row[2]):
			places[row[2]] = [] as Array[Transform3D]
		(places[row[2]] as Array[Transform3D]).append(Transform3D(Basis.IDENTITY, Vector3(float(row[0]), 0.0, float(row[1]))))
	for look: String in places:
		var how: Dictionary = s["wood"][look]
		out.append({"at": places[look], "key": Instancer.key_of(["zoo_tree", how]), "build": _tree.bind(how)})
	return out


static func _flowers(s: Dictionary, fp: Vector2i) -> Node3D:
	var made := Node3D.new()
	var m := _measures(s, fp, of(s, "zoo_front"))
	_climbers(made, m, true)
	_plants(made, of(s, "zoo_plants"), true)
	_undergrowth(made, of(s, "zoo_wood"))
	return ModelKit.bake(made)


## A tree of the look `how` (the record's `wood`): one of the farm's kinds, its leaf and its fruit this wood's own.
static func _tree(how: Dictionary) -> Node3D:
	var made := Node3D.new()
	var it := Game.item_data(str(how["kind"])).duplicate()
	var fruit := how.has("fruit")   # (a savanna's bear none)
	if fruit:
		it["color"] = str(how["fruit"])
		it["bears"] = FRUIT
	var was := ModelKit.detail
	ModelKit.detail = WOOD_DETAIL
	TreeSpec.builder().build_at(made, Vector3.ZERO, it, float(how["size"]), fruit, int(how["turn"]), fruit,
		Color.html(str(how["leaf"])), 0, true)
	ModelKit.detail = was
	return ModelKit.bake(made)


## Longer grass round each tree's foot.
static func _undergrowth(root: Node3D, f: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var feet := []
	for row: Array in f.get("trees", []):
		for k in FOOT_TUFTS:
			feet.append(Vector3(float(row[0]) + rng.randf_range(-0.14, 0.14), 0.012,
				float(row[1]) + rng.randf_range(-0.14, 0.14)))
	Tufts.grass(root, feet, 0.45)


# ---------------------------------------------------------------- the house's front


static func _front(ctx: Dictionary, f: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var s: Dictionary = ctx["spec"]
	var fp := Vector2i(roundi(float(ctx["fw"])), roundi(float(ctx["fd"])))
	var m := _measures(s, fp, f)
	var trim := ModelKit.paint(Color.html(str(s["trim"])))
	var roof := Color.html(str((s["roof"] as Dictionary)["color"]))
	var gold := ModelKit.paint(BuildingDress.GOLD) if f.get("lofts", false) else trim
	var y0 := BuildingSpec.PLINTH
	var z0: float = m["front"]
	var z1 := z0 + DEEP
	var left: float = m["left"]
	var right: float = m["right"]
	var mid: float = m["mid"]
	var half: float = m["half"]
	ModelKit.box(root, Vector3(left - EDGE, 0, z0), Vector3(right + EDGE, y0, z1 + 0.05), _stone())
	room(root, Vector3(left, y0, z0), Vector3(mid - half, y0 + STALL_TALL, z1), STALL_LEAF, trim)
	room(root, Vector3(mid + half, y0, z0), Vector3(right, y0 + STALL_TALL, z1), STALL_LEAF, trim)
	_pent(root, left, right, y0 + STALL_TALL + 0.1, z0, roof, gold)
	_entrance(root, Vector3(mid, y0, z1), z0, half, trim, roof)
	if f.get("lofts", false):
		for side: float in [-1.0, 1.0]:
			_loft(root, Vector3(mid + side * LOFT_ALONG, float(m["eave"]) + LOFT_UP, z0), trim, roof)
	_climbers(root, m, false)


static func _stone() -> Material:
	return ModelKit.surface(BuildingModel.STONE, "stone", 0.3)


static func _wall() -> Material:
	return ModelKit.surface(WALL, "planks")


## An open room from `lo` to `hi` (its front is `hi`'s z): a straw floor, boarded sides and back, a half door `leaf`
## high with the kit's cross before it, posts and a beam in the trim.
static func room(root: Node3D, lo: Vector3, hi: Vector3, leaf: float, trim: Material,
		wall := _wall(), lining := INSIDE) -> void:
	var inside := ModelKit.surface(lining, "boards")
	ModelKit.plain_box(root, lo, Vector3(hi.x, lo.y + FLOOR, hi.z), ModelKit.paint(STRAW), false)
	# (square: every edge of these is covered by a post, the floor or the beam)
	ModelKit.plain_box(root, lo, Vector3(hi.x, hi.y, lo.z + 0.02), inside)
	for x: float in [lo.x, hi.x - POST]:
		ModelKit.plain_box(root, Vector3(x, lo.y - 0.06, lo.z), Vector3(x + POST, hi.y, hi.z), wall)
	for x: float in [lo.x + POST, hi.x - 0.05]:
		ModelKit.plain_box(root, Vector3(x, lo.y, lo.z), Vector3(x + 0.005, hi.y, hi.z - 0.05), inside)
	var a := lo.x + 0.05
	var b := hi.x - 0.05
	ModelKit.box(root, Vector3(a, lo.y, hi.z - 0.035), Vector3(b, lo.y + leaf, hi.z), ModelKit.surface(BOARD, "boards"))
	ModelKit.box(root, Vector3(a, lo.y + leaf - 0.02, hi.z - 0.045), Vector3(b, lo.y + leaf + 0.015, hi.z + 0.012), trim)
	if leaf > LOFT_LEAF:
		TimberKit.stall_x(root, lo.x + 0.08, hi.x - 0.08, lo.y + 0.02, lo.y + leaf - 0.03, hi.z + 0.008)
	for x: float in [lo.x, hi.x]:
		ModelKit.box(root, Vector3(x - POST_TRIM, lo.y - 0.05, hi.z - POST), Vector3(x + POST_TRIM, hi.y, hi.z + 0.03), trim)
	ModelKit.box(root, Vector3(lo.x - POST, hi.y, hi.z - 0.05), Vector3(hi.x + POST, hi.y + 0.08, hi.z + 0.035), trim)
	for q in STRAWS:
		var straw := ModelKit.plain_box(root, Vector3(-0.06, 0, -0.005), Vector3(0.06, 0.006, 0.005),
			ModelKit.paint(STRAW.lightened(0.2)), false)
		straw.position = Vector3(lerpf(lo.x + 0.1, hi.x - 0.1, fposmod(q * 0.37, 1.0)), lo.y + FLOOR + 0.002,
			lerpf(lo.z + 0.08, hi.z - 0.1, fposmod(q * 0.61, 1.0)))
		straw.rotation.y = q * 1.9


## The plank roof over the stalls, from the house's wall down past their beams.
static func _pent(root: Node3D, left: float, right: float, y: float, z: float, col: Color, edge: Material) -> void:
	var slope := Node3D.new()
	root.add_child(slope)
	var run := DEEP + PENT_OVER
	slope.position = Vector3(0, y + PENT_RISE, z)
	slope.rotation.x = atan2(PENT_RISE, run)
	var long := Vector2(run, PENT_RISE).length()
	for k in PENT_BOARDS:
		ModelKit.box(slope, Vector3(lerpf(left - 0.1, right + 0.1, float(k) / PENT_BOARDS), -0.012, -0.02),
			Vector3(lerpf(left - 0.1, right + 0.1, float(k + 1) / PENT_BOARDS) + 0.004, 0.018 + 0.01 * (k % 2), long),
			ModelKit.paint(col.lightened(0.05 * (k % 3))))
	ModelKit.box(slope, Vector3(left - 0.11, -0.03, long - 0.01), Vector3(right + 0.11, 0.032, long + 0.018), edge)


## The entrance, standing forward of the stalls (whose front is at `at`): double doors up two steps, its own gable, the
## name on it.
static func _entrance(root: Node3D, at: Vector3, back: float, half: float, trim: Material, roof: Color) -> void:
	var y0 := at.y
	var z := at.z + ENTRY_OUT
	var top := y0 + ENTRY_TALL
	ModelKit.box(root, Vector3(at.x - half - 0.04, 0, at.z), Vector3(at.x + half + 0.04, y0, z + 0.05), _stone())
	ModelKit.box(root, Vector3(at.x - half, y0 * 0.5, back), Vector3(at.x + half, top, z), _wall())
	for side: float in [-1.0, 1.0]:
		var x := at.x + side * half
		ModelKit.box(root, Vector3(x - 0.05, y0 * 0.6, z - 0.05), Vector3(x + 0.05, top, z + 0.035), trim)
	ModelKit.box(root, Vector3(at.x - half - 0.03, top - 0.09, z - 0.05), Vector3(at.x + half + 0.03, top, z + 0.04), trim)
	doors(root, Vector3(at.x, y0, z))
	for step: Array in STEPS:
		ModelKit.box(root, Vector3(at.x - float(step[0]), 0, z), Vector3(at.x + float(step[0]), step[1], z + float(step[2])),
			_stone())
	gabled(root, Vector3(at.x - half, top, back - 0.45), Vector3(at.x + half, top, z), 0.42, 0.09, roof)
	_name_board(root, Vector3(at.x, top + 0.1, z + 0.12), trim)


static func doors(root: Node3D, at: Vector3) -> void:
	var pale := ModelKit.paint(PALE)
	var y := at.y
	var z := at.z
	ModelKit.box(root, Vector3(at.x - DOOR_HALF - 0.045, y, z), Vector3(at.x + DOOR_HALF + 0.045, y + DOOR_TALL + 0.045,
		z + 0.025), pale)
	for side: float in [-1.0, 1.0]:
		var a := at.x + (0.006 if side > 0.0 else -DOOR_HALF)
		var b := at.x + (DOOR_HALF if side > 0.0 else -0.006)
		var mid := (a + b) / 2.0
		ModelKit.box(root, Vector3(a, y, z + 0.02), Vector3(b, y + DOOR_TALL, z + 0.04), ModelKit.surface(BOARD, "boards"))
		TimberKit.stall_x(root, a + 0.02, b - 0.02, y + 0.03, y + DOOR_TALL * 0.5, z + 0.048)
		ModelKit.box(root, Vector3(a + 0.045, y + DOOR_TALL * 0.6, z + 0.04), Vector3(b - 0.045, y + DOOR_TALL * 0.9,
			z + 0.046), ModelKit.glass())
		ModelKit.box(root, Vector3(mid - 0.009, y + DOOR_TALL * 0.6, z + 0.042), Vector3(mid + 0.009, y + DOOR_TALL * 0.9,
			z + 0.052), pale)
		ModelKit.box(root, Vector3(a + 0.02, y + DOOR_TALL * 0.53, z + 0.04), Vector3(b - 0.02, y + DOOR_TALL * 0.57,
			z + 0.054), pale)
		ModelKit.ball(root, Vector3(at.x + side * 0.03, y + DOOR_TALL * 0.46, z + 0.06), 0.014, ModelKit.gold())


## A little gabled room over a stall, `at` the middle of its floor at the house's wall.
static func _loft(root: Node3D, at: Vector3, trim: Material, roof: Color) -> void:
	var z := at.z + LOFT_DEEP
	var top := at.y + LOFT_TALL + 0.08
	ModelKit.box(root, Vector3(at.x - LOFT_HALF - 0.03, at.y - 0.14, at.z),
		Vector3(at.x + LOFT_HALF + 0.03, at.y, z + 0.03), _wall())
	room(root, Vector3(at.x - LOFT_HALF, at.y, at.z), Vector3(at.x + LOFT_HALF, at.y + LOFT_TALL, z), LOFT_LEAF, trim)
	gabled(root, Vector3(at.x - LOFT_HALF, top, at.z - 0.5), Vector3(at.x + LOFT_HALF, top, z), 0.26, 0.08, roof)


## A gabled plank roof whose ridge runs from the house to the front (the kit's runs along the longer side, so it is made
## lying the other way and turned), its front boarded.
static func gabled(root: Node3D, lo: Vector3, hi: Vector3, rise: float, over: float, col: Color) -> void:
	var turned := Node3D.new()
	root.add_child(turned)
	turned.rotation.y = PI / 2.0
	var a := Vector3(-hi.z, lo.y, lo.x)
	var b := Vector3(-lo.z, hi.y, hi.x)
	ModelKit.roof(turned, "gable", a, b, rise, over, ModelKit.surface(col, "planks", 0.0), _wall())
	TimberKit.roof_boards(turned, "gable", a, b, rise, over, col)
	var mid := (lo.x + hi.x) / 2.0
	var half := (hi.x - lo.x) / 2.0
	for k in GABLE_BOARDS:
		var x0 := lerpf(lo.x, hi.x, float(k) / GABLE_BOARDS)
		var x1 := lerpf(lo.x, hi.x, float(k + 1) / GABLE_BOARDS)
		var h0 := rise * (1.0 - absf(x0 - mid) / half)
		var h1 := rise * (1.0 - absf(x1 - mid) / half)
		ModelKit.faces(root, [[Vector3(x0 + 0.004, hi.y, hi.z), Vector3(x1 - 0.004, hi.y, hi.z),
			Vector3(x1 - 0.004, hi.y + h1, hi.z), Vector3(x0 + 0.004, hi.y + h0, hi.z)]], Vector3(mid, hi.y, hi.z - 0.3),
			ModelKit.paint(WALL.darkened(0.05 * (k % 2))))


## ZOO, in round wooden letters on a cream board: a name as short in every language, so drawn and never translated.
static func _name_board(root: Node3D, at: Vector3, trim: Material) -> void:
	var w := 0.42
	var h := 0.15
	ModelKit.box(root, at + Vector3(-w - 0.035, -h - 0.035, 0), at + Vector3(w + 0.035, h + 0.035, 0.03), trim)
	ModelKit.box(root, at + Vector3(-w, -h, 0.03), at + Vector3(w, h, 0.042), ModelKit.paint(NAME_BOARD))
	var ink := ModelKit.paint(NAME_INK)
	var face := at + Vector3(0, 0, 0.042)
	for bar: Array in [[-0.09, 0.065, 0.09, 0.1, 0.0], [-0.09, -0.1, 0.09, -0.065, 0.0],
			[-0.019, -0.11, 0.019, 0.11, -0.75]]:
		var stroke := ModelKit.box(root, Vector3(bar[0], bar[1], 0), Vector3(bar[2], bar[3], 0.014), ink)
		stroke.position += face + Vector3(-0.27, 0, 0)
		stroke.rotation.z = bar[4]
	for x: float in [0.0, 0.265]:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.062
		ring.outer_radius = 0.105
		ring.rings = 20
		ring.ring_segments = 8
		var letter := MeshInstance3D.new()
		letter.mesh = ring
		letter.material_override = ink
		letter.position = face + Vector3(x, 0, 0)
		letter.rotation.x = PI / 2.0
		letter.scale = Vector3(0.95, 0.6, 1.0)
		root.add_child(letter)


## Leaves with white flowers up the entrance's two posts: the leaves, or (`flowers`) the flowers among them.
static func _climbers(root: Node3D, m: Dictionary, flowers: bool) -> void:
	var mid: float = m["mid"]
	var half: float = m["half"]
	var z := float(m["front"]) + DEEP + ENTRY_OUT + 0.05
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var leaves := LeafClumps.begin()
	var blooms := PaintedBloom.begin()
	for post: Array in [[mid - half + 0.01, 1.06], [mid + half - 0.01, 0.96]]:
		for k in 44:
			var up := pow(rng.randf(), 1.2)
			var p := Vector3(float(post[0]) + rng.randf_range(-1.0, 1.0) * (0.035 + 0.05 * (1.0 - up)),
				0.08 + up * float(post[1]), z)
			LeafClumps.add(leaves, p, Vector3(rng.randf_range(-0.4, 0.5), 0.3, 1.0).normalized(), 0.14 * (1.0 - 0.3 * up),
				0.2 + 0.5 * rng.randf(), CLIMBER, rng)
			if k % 9 == 3:
				PaintedBloom.add_head(blooms, p + Vector3(0, 0.02, 0.05), CREAM_BLOOM, 0.19)
	if flowers:
		PaintedBloom.end(root, blooms)
	else:
		LeafCull.seen(leaves, PaintedCrops.facing().z, LEAF_CARD)   # (not those behind others: owner, 24 Dec)
		LeafClumps.end(root, leaves)


# ---------------------------------------------------------------- before the house


static func _lake(ctx: Dictionary, f: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var c := Vector3(float(f["at"][0]), 0.0, float(f["at"][1]))
	var rz := float(f["rz"])
	# (its reeds keep off the bridge's two ends)
	var clear: Array[float] = [PI / 2.0, -PI / 2.0]
	PondModel.build(root, c, float(f["rx"]), rz, 7, int(f.get("lilies", 5)), true, false, false, [] as Array[float],
		0.0, LinkModels.WALL_STONE, clear, 0.0)
	for k in (f.get("stones", []) as Array).size():
		var row: Array = f["stones"][k]
		var stone := ModelKit.cylinder(root, Vector3(float(row[0]), 0.011, float(row[1])), float(row[2]), 0.014,
			ModelKit.paint(LinkModels.WALL_STONE.lightened(0.05 * (k % 2))), float(row[2]) * 0.92, 7)
		stone.scale = Vector3(1.15, 1.0, 0.8)
		stone.rotation.y = k * 1.3
	if not f.get("bridge", false):
		return
	var ends := [c.z - rz - BRIDGE_OFF, c.z + rz + BRIDGE_OFF]
	for z: float in ends:
		ModelKit.box(root, Vector3(c.x - 0.32, 0, z - 0.09), Vector3(c.x + 0.32, 0.07, z + 0.09),
			ModelKit.paint(LinkModels.WALL_STONE.darkened(0.06)))
	BridgeKit.arched(root, Vector3(c.x, 0.07, ends[0]), Vector3(c.x, 0.07, ends[1]), BRIDGE_WIDE, BRIDGE_ARCH,
		BuildingModel.BRIDGE_WOOD, BuildingModel.BRIDGE_DECK)


## The bushes, or (`flowers`) the flowers on and between them.
static func _plants(root: Node3D, f: Dictionary, flowers: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var leaves := LeafClumps.begin()
	var blooms := PaintedBloom.begin()
	var leaf := Color.html(str(f["leaf"])) if f.has("leaf") else LinkModels.HEDGE_LEAF
	for row: Array in f.get("bushes", []):
		var at := Vector3(float(row[0]), 0.0, float(row[1]))
		var r := float(row[2])
		for k in BUSH_CLUMPS:   # (the hedge's own leaves over a ball)
			var y := 1.0 - 1.15 * (k + 0.5) / BUSH_CLUMPS
			var ring := sqrt(maxf(0.0, 1.0 - y * y))
			var n := Vector3(cos(k * GOLDEN) * ring, y, sin(k * GOLDEN) * ring)
			LeafClumps.add(leaves, at + Vector3(0, r * 0.75, 0) + n * r * 0.8, (n + Vector3(0, 0.25, 0)).normalized(),
				0.08 + r * 0.4, clampf(0.35 + 0.5 * y, 0.1, 0.9), leaf, rng)
			if str(row[3]) != "" and k % 5 == 1 and y > 0.0:
				PaintedBloom.add_head(blooms, at + Vector3(0, r * 0.8, 0) + n * r * 1.05, Color.html(str(row[3])), 0.16)
	for row: Array in f.get("drifts", []):
		for k in int(row[3]):
			PaintedBloom.add(blooms, Vector3(float(row[0]) + rng.randf_range(-0.15, 0.15), 0.0,
				float(row[1]) + rng.randf_range(-0.08, 0.08)), Color.html(str(row[2])), rng.randf_range(0.26, 0.34))
	if flowers:
		PaintedBloom.end(root, blooms)
	else:
		LeafCull.seen(leaves, PaintedCrops.facing().z, LEAF_CARD)   # (not those behind others: owner, 24 Dec)
		LeafClumps.end(root, leaves)
