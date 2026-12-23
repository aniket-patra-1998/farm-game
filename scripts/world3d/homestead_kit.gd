class_name HomesteadKit
extends RefCounted
## The shapes that make a house, a cabin, a mill, a bathhouse, a garage and a potting shed each its own (owner, 23 Dec,
## of the plainer ones: "only winery looks good"): a veranda, a gabled porch, an ell, a stone chimney, crossed logs, a
## mill's gallery and frame, a colonnade, a glasshouse, a lean-to workshop. Each is one feature of a building's record
## (data/building_models.json) and stands on the building itself, as ShopKit's do.

const FEATURES: Array[String] = ["veranda", "gable_porch", "ell", "stone_chimney", "log_ends", "gallery", "mill_frame",
	"colonnade", "dome_ribs", "glasshouse", "workshop", "stone_base", "gable_sign", "attic",
	"grain_pipe", "flower_pots"]
const WHITE := Color("#fbf5e8")
const STONE := Color("#b3a894")
const DECK := Color("#b98352")
const LOG := Color("#a8703f")
const LOG_END := Color("#e0b27a")
const TYRE := Color("#2f3236")
const GLASSY := Color("#cfe9ea")
const DECK_TALL := 0.09
const VERANDA := {"deep": 0.42, "tall": 0.84, "fall": 0.17, "post": 0.026, "rail": 0.2}
const ELL := {"out": 0.6, "tall": 0.82, "pitch": 1.2}
const LOG_R := 0.047
const PIPE_R := 0.05
const ROOM_WALL := 0.04        # a hollow building's walls: how thick
const ROOM_INNER := Color("#a87d56")   # ..its boards inside, and its floor..
const ROOM_FLOOR := Color("#b9ae9c")
const ROOM_DARK: Array[float] = [0.08, 0.34, 0.58]   # ..each darker the further in, in three steps to the back
const GABLE_SIGN := 0.66       # a signboard on a gable, of one at a gate
const RAMP := 0.46             # the ramp up to its door, how long


static func feature(ctx: Dictionary, f: Dictionary) -> bool:
	if not str(f.get("type", "")) in FEATURES:
		return false
	match str(f["type"]):
		"veranda":
			_veranda(ctx, f)
		"gable_porch":
			_gable_porch(ctx, f)
		"ell":
			_ell(ctx, f)
		"stone_chimney":
			_stone_chimney(ctx, f)
		"log_ends":
			_log_ends(ctx)
		"gallery":
			_gallery(ctx, f)
		"mill_frame":
			_mill_frame(ctx, f)
		"colonnade":
			_colonnade(ctx, f)
		"dome_ribs":
			_dome_ribs(ctx)
		"glasshouse":
			_glasshouse(ctx, f)
		"workshop":
			_workshop(ctx, f)
		"stone_base":
			_stone_base(ctx, f)
		"gable_sign":
			_gable_sign(ctx, f)
		"attic":
			_attic(ctx, f)
		"flower_pots":
			# (each [across, down, family, how high it stands], the first two shares of the plot)
			for pot: Array in f.get("spots", []):
				(ctx["yard"] as Array).append(FarmParts.pot_part(str(pot[2]), Vector3(float(pot[0]) * float(ctx["fw"]),
					float(pot[3]) if pot.size() > 3 else 0.0, float(pot[1]) * float(ctx["fd"]))))
		"grain_pipe":
			_grain_pipe(ctx, f)
	return true


static func _tiles(ctx: Dictionary) -> Material:
	var roof: Dictionary = (ctx["spec"] as Dictionary)["roof"]
	return ModelKit.surface(Color.html(str(roof.get("color", "#8e3b2c"))), str(roof.get("style", "shingles")), 0.0)


static func _trim(ctx: Dictionary) -> Color:
	return Color.html(str((ctx["spec"] as Dictionary).get("trim", WHITE.to_html(false))))


## A roof board from `a` (its high edge, level along x or z) falling to `b`, `thick` deep, tiled.
static func _slope(root: Node3D, high: Vector3, low: Vector3, along: Vector3, half: float, mat: Material,
		thick := 0.03) -> void:
	var fall := low - high
	var node := Node3D.new()
	root.add_child(node)
	var z := fall.normalized()
	var x := along.normalized()
	node.transform = Transform3D(Basis(x, z.cross(x), z), high)
	if node.transform.basis.y.y < 0.0:
		node.transform = Transform3D(Basis(-x, z.cross(-x), z), high)
	ModelKit.box(node, Vector3(-half, 0, 0), Vector3(half, thick, fall.length()), mat)


## A deck across the front with posts, a rail, a step before the door and a tiled roof falling from the wall.
static func _veranda(ctx: Dictionary, f: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var lo: Vector3 = ctx["lo"]
	var hi: Vector3 = ctx["hi"]
	var deep := float(f.get("deep", VERANDA["deep"]))
	var tall := float(f.get("tall", VERANDA["tall"]))
	var fall := float(VERANDA["fall"])
	var p := float(VERANDA["post"])
	var x0 := lo.x - 0.02
	var x1 := hi.x + 0.02
	var edge := hi.z + deep
	var paint := ModelKit.paint(_trim(ctx))
	ModelKit.box(root, Vector3(x0, 0, hi.z), Vector3(x1, DECK_TALL, edge), ModelKit.surface(DECK, "boards", 0.2))
	var door := ShopKit._door_span(ctx, 0.06)
	for k in 2:
		ModelKit.box(root, Vector3(door.x - 0.03, 0, edge), Vector3(door.y + 0.03, DECK_TALL * (0.68 - 0.34 * k),
			edge + 0.07 * (k + 1)),
			ModelKit.surface(STONE, "stone", 0.2))
	var posts: Array[float] = [x0 + 0.05, door.x - 0.02, door.y + 0.02, x1 - 0.05]
	var under := tall - fall
	for x in posts:
		ModelKit.box(root, Vector3(x - p, DECK_TALL, edge - 0.05 - p), Vector3(x + p, under, edge - 0.05 + p), paint)
		ModelKit.box(root, Vector3(x - p * 1.6, DECK_TALL, edge - 0.05 - p * 1.6), Vector3(x + p * 1.6,
			DECK_TALL + 0.04, edge - 0.05
			+ p * 1.6), paint, false)
		for way: float in [-1.0, 1.0]:   # (a brace each side, up to the beam)
			var foot := Vector3(x + way * p, under - 0.13, edge - 0.05)
			if foot.x + way * 0.1 > x0 and foot.x + way * 0.1 < x1:
				TimberKit.beam(root, foot, foot + Vector3(way * 0.1, 0.11, 0), 0.02, paint)
	ModelKit.box(root, Vector3(x0, under - 0.02, edge - 0.08), Vector3(x1, under + 0.03, edge - 0.02), paint)
	var rail := DECK_TALL + float(VERANDA["rail"])
	for bay: Array in [[posts[0], posts[1]], [posts[2], posts[3]]]:
		var from: float = bay[0]
		var to: float = bay[1]
		if to - from < 0.12:
			continue
		ModelKit.box(root, Vector3(from, rail - 0.025, edge - 0.068), Vector3(to, rail, edge - 0.032), paint)
		ModelKit.plain_box(root, Vector3(from, DECK_TALL + 0.045, edge - 0.06), Vector3(to, DECK_TALL + 0.065,
			edge - 0.04), paint, false)
		var many := maxi(2, int((to - from) / 0.075))
		for k in range(1, many):
			var x := lerpf(from, to, float(k) / many)
			ModelKit.plain_box(root, Vector3(x - 0.009, DECK_TALL + 0.05, edge - 0.059), Vector3(x + 0.009,
				rail - 0.02, edge - 0.041), paint,
				false)
	_slope(root, Vector3((x0 + x1) / 2.0, tall + 0.035, hi.z - 0.01), Vector3((x0 + x1) / 2.0, under + 0.025, edge + 0.07),
		Vector3(1, 0, 0), (x1 - x0) / 2.0 + 0.06, _tiles(ctx))
	if bool(f.get("bench", true)) and posts[3] - posts[2] > 0.2:
		_bench(root, Vector3((posts[2] + posts[3]) / 2.0, DECK_TALL, hi.z + 0.1),
			ModelKit.paint(BuildingSpec.WOOD.lightened(0.1)))


static func _bench(root: Node3D, at: Vector3, mat: Material) -> void:
	ModelKit.box(root, at + Vector3(-0.13, 0.09, -0.05), at + Vector3(0.13, 0.11, 0.05), mat, false)
	ModelKit.box(root, at + Vector3(-0.13, 0.13, -0.055), at + Vector3(0.13, 0.22, -0.04), mat, false)
	for x: float in [-0.11, 0.11]:
		ModelKit.plain_box(root, at + Vector3(x - 0.012, 0, -0.045), at + Vector3(x + 0.012, 0.09, 0.045), mat, false)


## A small gabled porch over the door on two log (or painted) posts, a step under it.
static func _gable_porch(ctx: Dictionary, f: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var hi: Vector3 = ctx["hi"]
	var door := ShopKit._door_span(ctx, 0.12)
	var deep := float(f.get("deep", 0.4))
	var y := float(f.get("tall", 0.74))
	var log := ModelKit.paint(Color.html(str(f.get("color", LOG.to_html(false)))))
	var mid := (door.x + door.y) / 2.0
	var half := (door.y - door.x) / 2.0
	ModelKit.box(root, Vector3(door.x - 0.04, 0, hi.z), Vector3(door.y + 0.04, DECK_TALL, hi.z + deep),
		ModelKit.surface(DECK, "boards",
		0.2))
	ModelKit.box(root, Vector3(mid - half * 0.7, 0, hi.z + deep), Vector3(mid + half * 0.7, DECK_TALL * 0.5,
		hi.z + deep + 0.1),
		ModelKit.surface(STONE, "stone", 0.2))
	for x: float in [door.x, door.y]:
		ModelKit.cylinder(root, Vector3(x, DECK_TALL, hi.z + deep - 0.05), 0.034, y - DECK_TALL, log, 0.03, 8)
		TimberKit.beam(root, Vector3(x, y - 0.02, hi.z), Vector3(x, y - 0.02, hi.z + deep + 0.03), 0.05, log)
		var way := signf(mid - x)
		TimberKit.beam(root, Vector3(x, y - 0.16, hi.z + deep - 0.05), Vector3(x + way * 0.12, y - 0.02,
			hi.z + deep - 0.05), 0.026, log)
	TimberKit.beam(root, Vector3(door.x - 0.03, y, hi.z + deep - 0.04), Vector3(door.y + 0.03, y,
		hi.z + deep - 0.04), 0.05, log)
	var rise := half * 1.0 + 0.04
	var front := hi.z + deep - 0.04
	ModelKit.box(root, Vector3(mid - 0.018, y, front - 0.02), Vector3(mid + 0.018, y + rise - 0.04, front + 0.02),
		log, false)
	for way: float in [-1.0, 1.0]:
		var node := Node3D.new()
		root.add_child(node)
		node.position = Vector3(mid, y + rise + 0.02, hi.z - 0.02)
		node.rotation.z = way * -atan2(rise, half + 0.02)
		var long := Vector2(half + 0.02, rise).length() + 0.1
		ModelKit.box(node, Vector3(0.0 if way > 0.0 else -long, -0.015, 0), Vector3(long if way > 0.0 else 0.0,
			0.018, deep + 0.09),
			_tiles(ctx))
	ModelKit.box(root, Vector3(mid - 0.03, y + rise + 0.015, hi.z - 0.02), Vector3(mid + 0.03, y + rise + 0.05,
		hi.z + deep + 0.08),
		ModelKit.paint(_trim(ctx)), false)


## A lower room built out from the right wall, its own gable facing right, a window with shutters and a flower box
## in it.
static func _ell(ctx: Dictionary, f: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var lo: Vector3 = ctx["lo"]
	var hi: Vector3 = ctx["hi"]
	var out := minf(float(f.get("out", ELL["out"])), float(ctx["fw"]) - hi.x - 0.16)
	var tall := float(f.get("tall", ELL["tall"]))
	var z0 := lerpf(lo.z, hi.z, float(f.get("from", 0.06)))
	var z1 := lerpf(lo.z, hi.z, float(f.get("to", 0.66)))
	var walls := str(((ctx["spec"] as Dictionary)["body"] as Dictionary).get("walls", "boards"))
	var wall := ModelKit.surface(ctx["wall"], walls)
	var a := Vector3(hi.x - 0.02, 0, z0)
	var b := Vector3(hi.x + out, tall, z1)
	ModelKit.box(root, a, b, wall)
	ModelKit.box(root, Vector3(a.x, 0, z0 - 0.02), Vector3(b.x + 0.025, 0.07, z1 + 0.025), ModelKit.surface(STONE,
		"stone", 0.2))
	var trim := ModelKit.paint(_trim(ctx))
	for z: float in [z0, z1]:
		ModelKit.box(root, Vector3(b.x - 0.03, 0.07, z - 0.02), Vector3(b.x + 0.012, tall,
			z + 0.02 - 0.008 * float(z == z0)), trim, false)
	var rise := (z1 - z0) / 2.0 * float(ELL["pitch"])
	ModelKit.roof(root, "gable", Vector3(b.x - (z1 - z0) - 0.04, tall, z0), Vector3(b.x, tall, z1), rise, 0.09,
		_tiles(ctx), wall)
	_shuttered(root, Vector3(b.x, 0.3, (z0 + z1) / 2.0), Vector2(0.26, 0.3), ctx)
	_flower_box(root, Vector3(b.x, 0.2, (z0 + z1) / 2.0), 0.36)


## A box of flowers on the right wall, `wide` along it.
static func _flower_box(root: Node3D, at: Vector3, wide: float) -> void:
	var half := wide / 2.0
	ModelKit.box(root, at + Vector3(0, 0, -half), at + Vector3(0.08, 0.06, half), ModelKit.paint(Color("#a8653a")), false)
	var many := maxi(3, int(wide / 0.06))
	for k in many:
		var z := lerpf(-half + 0.03, half - 0.03, float(k) / (many - 1))
		BuildingDress.bead(root, at + Vector3(0.045, 0.075, z), 0.036, ModelKit.paint(Color("#5f9c3a")))
		BuildingDress.bead(root, at + Vector3(0.06, 0.105, z + 0.012), 0.025, ModelKit.paint([Color("#ff6f9f"),
			Color("#fff3d6"),
			Color("#ffc52e")][k % 3]))


## A paned window in the right wall, its sill at `at`, `size` wide and tall, a shutter each side in the door's colour.
static func _shuttered(root: Node3D, at: Vector3, size: Vector2, ctx: Dictionary) -> void:
	var trim := ModelKit.paint(_trim(ctx))
	var half := size.x / 2.0
	ModelKit.box(root, at + Vector3(0, -0.025, -half - 0.025), at + Vector3(0.03, size.y + 0.025, half + 0.025),
		trim, false)
	ModelKit.plain_box(root, at + Vector3(0.03, 0, -half), at + Vector3(0.034, size.y, half), ModelKit.glass(), false)
	ModelKit.plain_box(root, at + Vector3(0.03, 0, -0.009), at + Vector3(0.044, size.y, 0.009), trim, false)
	ModelKit.plain_box(root, at + Vector3(0.03, size.y * 0.52, -half), at + Vector3(0.044, size.y * 0.52 + 0.018,
		half), trim, false)
	var door: Dictionary = (ctx["spec"] as Dictionary).get("door", {})
	var shut := ModelKit.surface(Color.html(str(door.get("color", "#3a6f9c"))), "boards", 0.1)
	for way: float in [-1.0, 1.0]:
		var z := way * (half + 0.09)
		ModelKit.box(root, at + Vector3(0, -0.01, z - 0.055), at + Vector3(0.022, size.y + 0.01, z + 0.055), shut, false)


## A chimney of field stones up the outside of the right wall, drawn in at the shoulder, a pot and smoke at its top.
static func _stone_chimney(ctx: Dictionary, f: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var lo: Vector3 = ctx["lo"]
	var hi: Vector3 = ctx["hi"]
	var stone := ModelKit.surface(Color.html(str(f.get("color", STONE.to_html(false)))), "stone", 0.15)
	var z := lerpf(lo.z, hi.z, float(f.get("z", 0.3)))
	var top: float = float(ctx.get("top", hi.y)) + 0.14
	var x := hi.x + (float(f["x"]) if f.has("x") else 0.0)
	var shoulder := hi.y * 0.72
	ModelKit.box(root, Vector3(x - 0.02, 0, z - 0.2), Vector3(x + 0.2, shoulder, z + 0.2), stone)
	ModelKit.box(root, Vector3(x - 0.02, shoulder, z - 0.155), Vector3(x + 0.17, shoulder + 0.09, z + 0.155), stone)
	ModelKit.box(root, Vector3(x - 0.02, shoulder + 0.09, z - 0.11), Vector3(x + 0.15, top, z + 0.11), stone)
	ModelKit.box(root, Vector3(x - 0.05, top, z - 0.14), Vector3(x + 0.18, top + 0.05, z + 0.14),
		ModelKit.paint(STONE.darkened(0.2)))
	ModelKit.cylinder(root, Vector3(x + 0.065, top + 0.05, z), 0.05, 0.09, ModelKit.paint(Color("#b5603c")), 0.042, 8)
	DecorMotion.effect(BuildingDress.when(ctx, "working", true), "smoke", Vector3(x + 0.065, top + 0.2, z))


## Logs crossed at the corners you see, each course turned across the one under it, their sawn ends pale.
static func _log_ends(ctx: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var lo: Vector3 = ctx["lo"]
	var hi: Vector3 = ctx["hi"]
	var bark := ModelKit.paint(LOG)
	var sawn := ModelKit.paint(LOG_END)
	var y := BuildingModel.PLINTH + LOG_R
	var k := 0
	while y < hi.y - 0.15:
		for corner: Array in [[Vector3(hi.x, y, hi.z), 1.0], [Vector3(lo.x, y, hi.z), -1.0], [Vector3(hi.x, y, lo.z), 1.0]]:
			var at: Vector3 = corner[0]
			var way := Vector3(0, 0, 1 if at.z == hi.z else -1) if k % 2 == 0 else Vector3(float(corner[1]), 0, 0)
			var side := Vector3(-float(corner[1]) * LOG_R * 0.4, 0, 0) if k % 2 == 0 else Vector3(0, 0,
				-LOG_R * 0.4 * (1.0 if at.z == hi.z
				else -1.0))
			if way.z < 0.0:
				continue
			_log(root, at + side - way * 0.02, at + side + way * 0.105, LOG_R, bark, sawn)
		y += LOG_R * 1.75
		k += 1


static func _log(root: Node3D, a: Vector3, b: Vector3, r: float, bark: Material, sawn: Material) -> void:
	var way := (b - a).normalized()
	var stick := Node3D.new()
	root.add_child(stick)
	stick.transform = Transform3D(Basis(Quaternion(Vector3.UP, way)), a)
	var long := a.distance_to(b)
	ModelKit.lathe(stick, [Vector2(r, 0.0), Vector2(r, long)], bark, 8, false)
	ModelKit.lathe(stick, [Vector2(r, long), Vector2(r * 0.86, long + 0.004), Vector2(0.0, long + 0.005)], sawn, 8, false)


static func _tower_r(ctx: Dictionary, y: float) -> float:
	var body: Dictionary = (ctx["spec"] as Dictionary)["body"]
	var r0 := minf(ctx["bw"], ctx["bd"]) / 2.0
	var lower := float(body.get("lower", 0.0))
	if lower > 0.0 and y <= lower:
		return r0 * lerpf(1.0, float(body.get("lower_taper", BuildingDress.LOWER_TAPER)), y / lower)
	return r0 * lerpf(1.0, float(body.get("taper", BuildingDress.TOWER_TAPER)), clampf(y / float(ctx["bh"]), 0.0, 1.0))


## A mill's gallery: a round walk of boards on struts about the tower, a rail about it.
static func _gallery(ctx: Dictionary, f: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var c: Vector3 = ctx["centre"]
	var y := float(f.get("y", 0.9))
	var r := _tower_r(ctx, y)
	var out := r + float(f.get("out", 0.26))
	var wood := ModelKit.surface(DECK, "boards", 0.15)
	var oak := ModelKit.paint(Color.html(str(f.get("color", "#6b4429"))))
	ModelKit.lathe(root, [Vector2(r - 0.02, y - 0.03), Vector2(out, y - 0.03), Vector2(out, y + 0.012),
		Vector2(r - 0.02, y + 0.012)], wood,
		20).position = Vector3(c.x, 0, c.z)
	var many := 16
	for k in many:
		var a := TAU * (k + 0.5) / many
		var way := Vector3(cos(a), 0, sin(a))
		var foot := c + way * (out - 0.025) + Vector3(0, y, 0)
		ModelKit.box(root, foot + Vector3(-0.013, 0, -0.013), foot + Vector3(0.013, 0.17, 0.013), oak, false)
		var next := TAU * (k + 1.5) / many
		var to := c + Vector3(cos(next), 0, sin(next)) * (out - 0.025) + Vector3(0, y, 0)
		for h: float in [0.09, 0.17]:
			TimberKit.beam(root, foot + Vector3(0, h, 0), to + Vector3(0, h, 0), 0.02, oak)
		if k % 2 == 0:
			TimberKit.beam(root, c + way * _tower_r(ctx, y - 0.24) + Vector3(0, y - 0.24, 0),
				c + way * (out - 0.04) + Vector3(0, y - 0.02, 0),
				0.03, oak)


## A smock mill's oak frame: uprights up its taper, a band at each end of them, its foot walled in stone.
static func _mill_frame(ctx: Dictionary, f: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var c: Vector3 = ctx["centre"]
	var oak := ModelKit.paint(Color.html(str(f.get("color", "#6b4429"))))
	var from := float(f.get("from", 0.5))
	var to: float = float(ctx["bh"]) - 0.09
	var r := _tower_r(ctx, from)
	ModelKit.cylinder(root, c, _tower_r(ctx, 0.0) + 0.045, from, ModelKit.surface(STONE, "stone", 0.2), r + 0.035, 14)
	ModelKit.cylinder(root, c + Vector3(0, from, 0), r + 0.055, 0.045, oak, r + 0.05, 14)
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		var way := Vector3(cos(a), 0, sin(a))
		TimberKit.beam(root, c + way * (r + 0.004) + Vector3(0, from, 0), c + way * (_tower_r(ctx,
			to) + 0.004) + Vector3(0, to, 0), 0.034,
			oak)
	# (a floor more: a band about the tower and a window under it for each height in `floors`)
	for y: float in f.get("floors", []):
		var wide := _tower_r(ctx, y)
		ModelKit.cylinder(root, c + Vector3(0, y, 0), wide + 0.014, 0.045, oak, wide + 0.01, 14)
	for w: Array in f.get("windows", []):
		var high := float(w[0])
		var face := Node3D.new()
		root.add_child(face)
		face.transform = Transform3D(Basis(Vector3.UP, -deg_to_rad(float(w[1]))), c + Vector3(0, high, 0))
		var at := _tower_r(ctx, high)
		ModelKit.box(face, Vector3(at - 0.07, -0.125, -0.115), Vector3(at + 0.03, 0.125, 0.115), oak)
		ModelKit.plain_box(face, Vector3(at + 0.03, -0.095, -0.085), Vector3(at + 0.034, 0.095, 0.085),
			ModelKit.glass(), false)
		ModelKit.plain_box(face, Vector3(at + 0.034, -0.095, -0.008), Vector3(at + 0.044, 0.095, 0.008), oak, false)
		ModelKit.plain_box(face, Vector3(at + 0.034, -0.008, -0.085), Vector3(at + 0.044, 0.008, 0.085), oak, false)


## The pipe the grain takes: from the first silo's top across into the mill, and from each silo after it to the one
## before (the record's own "silo" features, so a silo built later is joined on).
static func _grain_pipe(ctx: Dictionary, f: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var c: Vector3 = ctx["centre"]
	var tin := ModelKit.paint(Color(str(f.get("color", "#c9b07a"))), 0.4)
	var band := ModelKit.paint(Color("#6b4429"))
	var before := Vector3.ZERO
	var before_r := 0.0
	for s: Dictionary in (ctx["spec"] as Dictionary).get("features", []):
		if s.get("type") != "silo":
			continue
		var at: Array = s["at"]
		var r := float(s.get("r", 0.22))
		var top := Vector3(float(at[0]) * float(ctx["fw"]), float(s["h"]) * 0.9, float(at[1]) * float(ctx["fd"]))
		var into: Vector3
		if before_r == 0.0:
			var way := Vector3(top.x - c.x, 0, top.z - c.z).normalized()
			var y := top.y - 0.08
			into = c + way * (_tower_r(ctx, y) - 0.02) + Vector3(0, y, 0)
		else:
			into = before + (top - before) * Vector3(1, 0, 1) * (before_r / (Vector2(top.x - before.x,
				top.z - before.z).length()))
			into.y = top.y
		var out := (into - top) * Vector3(1, 0, 1)
		var from := top + out.normalized() * (r - 0.02)
		var pipe := Node3D.new()
		root.add_child(pipe)
		pipe.transform = Transform3D(Basis(Quaternion(Vector3.UP, (into - from).normalized())), from)
		var long := from.distance_to(into)
		ModelKit.lathe(pipe, [Vector2(PIPE_R, 0.0), Vector2(PIPE_R, long)], tin, 10)
		for y: float in [0.0, long - 0.05]:   # (a collar where it leaves the one and enters the other)
			ModelKit.lathe(pipe, [Vector2(PIPE_R, y), Vector2(PIPE_R + 0.022, y), Vector2(PIPE_R + 0.022, y + 0.05),
				Vector2(PIPE_R, y + 0.05)],
				band, 10, false)
		before = top
		before_r = r


## The walls of a building that is a room behind its door (`"room"`: how deep, tiles): the front stands as a wall with
## an opening in it, and through it you see a floor, a side wall and a back wall, each darker the further in they are
## (no shelves or tools on them: the farm's camera never sees that high) (owner, 24 Dec, of the Garage: "the
## feeling of depth and immersion is not
## present": it had been a dark panel on a solid block).
static func room(ctx: Dictionary, lo: Vector3, hi: Vector3, wall: Material) -> void:
	var root: Node3D = ctx["root"]
	var door: Dictionary = (ctx["spec"] as Dictionary)["door"]
	var body: Dictionary = (ctx["spec"] as Dictionary)["body"]
	var half := float(door.get("w", 0.5)) * float(ctx["bw"]) / 0.7 / 2.0
	var mid := (lo.x + hi.x) / 2.0 + float(door.get("shift", 0.0)) * float(ctx["bw"])
	var y0 := BuildingModel.PLINTH
	var head := y0 + float(door.get("h", 0.6))
	var back := maxf(hi.z - float(body["room"]), lo.z + 0.06)
	var low := y0 * 0.5
	var t := ROOM_WALL
	for part: Array in [[Vector3(lo.x, low, lo.z), Vector3(hi.x, hi.y, back)],
			[Vector3(lo.x, low, back), Vector3(lo.x + t, hi.y, hi.z)], [Vector3(hi.x - t, low, back), hi],
			[Vector3(lo.x, low, hi.z - t), Vector3(mid - half, hi.y, hi.z)],
			[Vector3(mid + half, low, hi.z - t), hi], [Vector3(mid - half, head, hi.z - t), Vector3(mid + half, hi.y, hi.z)]]:
		ModelKit.box(root, part[0], part[1], wall)
	var left := lo.x + t
	var right := hi.x - t
	var steps := ROOM_DARK.size()
	for k in steps:
		var z1 := lerpf(hi.z - t, back, float(k) / steps)
		var z0 := lerpf(hi.z - t, back, float(k + 1) / steps)
		ModelKit.plain_box(root, Vector3(left, y0 - 0.01, z0), Vector3(right, y0 + 0.004, z1),
			ModelKit.paint(ROOM_FLOOR.darkened(
			ROOM_DARK[k])), false)
		ModelKit.plain_box(root, Vector3(left, y0, z0), Vector3(left + 0.006, hi.y, z1), ModelKit.surface(ROOM_INNER.darkened(
			ROOM_DARK[k]), "boards", 0.0), false)
	var deep := ROOM_DARK[steps - 1]
	ModelKit.plain_box(root, Vector3(left, y0, back), Vector3(right, hi.y, back + 0.006),
		ModelKit.surface(ROOM_INNER.darkened(deep),
		"boards", 0.0), false)
	# (under the threshold, then the ramp the wheels go up, a kerb at each side)
	ModelKit.plain_box(root, Vector3(mid - half, 0.0, hi.z - t), Vector3(mid + half, y0 + 0.004, hi.z + 0.05),
		ModelKit.paint(ROOM_FLOOR),
		false)
	_slope(root, Vector3(mid, y0 - 0.02, hi.z + 0.05), Vector3(mid, -0.012, hi.z + RAMP), Vector3(1, 0, 0), half + 0.02,
		ModelKit.paint(ROOM_FLOOR.darkened(0.05)), 0.022)
	# Its white frame.
	var trim := ModelKit.paint(_trim(ctx))
	for x: float in [mid - half, mid + half]:
		ModelKit.box(root, Vector3(x - 0.03, y0, hi.z - t), Vector3(x + 0.03, head + 0.04, hi.z + 0.03), trim)
	ModelKit.box(root, Vector3(mid - half - 0.05, head, hi.z - t), Vector3(mid + half + 0.05, head + 0.06,
		hi.z + 0.04), trim)


## Where a home's signboard hangs on the front gable, under a small bracket (GateSign hangs its picture there).
static func gable_mark(ctx: Dictionary, animal: String) -> void:
	var root: Node3D = ctx["root"]
	var lo: Vector3 = ctx["lo"]
	var hi: Vector3 = ctx["hi"]
	# (small, and to the left of the ridge: the roof runs out over the right of the gable, as you see it)
	var at := Vector3(lerpf(lo.x, hi.x, 0.4), hi.y + GateSign.SIZE.y * GABLE_SIGN + 0.09, hi.z + 0.05)
	var iron := ModelKit.paint(Color("#3a3d42"), 0.3)
	for x: float in [-0.11, 0.11]:
		TimberKit.beam(root, at + Vector3(x, 0, -0.05), at + Vector3(x, 0, 0.02), 0.02, iron)
	TimberKit.beam(root, at + Vector3(-0.17, 0, 0), at + Vector3(0.17, 0, 0), 0.02, iron)
	var mark := Node3D.new()
	mark.name = GateSign.mark_name(animal)
	mark.position = at
	mark.scale = Vector3.ONE * GABLE_SIGN
	mark.set_meta(ModelKit.KEEP, true)
	root.add_child(mark)


## White columns round a round bathhouse carrying a tiled walk, open before the door.
static func _colonnade(ctx: Dictionary, f: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var c: Vector3 = ctx["centre"]
	var y := float(f.get("y", 0.82))
	var wall := _tower_r(ctx, y)
	var out := _tower_r(ctx, 0.0) + float(f.get("out", 0.2))
	var white := ModelKit.paint(WHITE, 0.15)
	var gold := ModelKit.gold(Color("#e2b23a"))
	ModelKit.lathe(root, [Vector2(out + 0.07, 0.0), Vector2(out + 0.07, 0.035), Vector2(out - 0.2, 0.035)],
		ModelKit.surface(
		Color("#d8cdb6"), "stone", 0.1), 20, false).position = Vector3(c.x, 0, c.z)
	var many := int(f.get("columns", 14))
	for k in many:
		var a := PI / 2.0 + TAU * (k + 0.5) / many
		if absf(wrapf(a - PI / 2.0, -PI, PI)) < 0.32:
			continue
		var at := c + Vector3(cos(a), 0, sin(a)) * out
		ModelKit.lathe(root, [Vector2(0.05, 0.035), Vector2(0.05, 0.06), Vector2(0.04, 0.08), Vector2(0.034,
			y - 0.08), Vector2(0.05, y - 0.045),
			Vector2(0.05, y)], white, 8).position = Vector3(at.x, 0, at.z)
	var ring := ModelKit.lathe(root, [Vector2(out - 0.045, y), Vector2(out + 0.045, y), Vector2(out + 0.05,
		y + 0.06), Vector2(out - 0.045,
		y + 0.06)], white, 24)
	ring.position = Vector3(c.x, 0, c.z)
	ModelKit.lathe(root, [Vector2(out + 0.052, y + 0.02), Vector2(out + 0.058, y + 0.035), Vector2(out + 0.052,
		y + 0.05)], gold, 24,
		false).position = Vector3(c.x, 0, c.z)
	ModelKit.lathe(root, [Vector2(out + 0.1, y + 0.05), Vector2(out + 0.105, y + 0.075), Vector2(wall - 0.03,
		y + 0.24)], ModelKit.paint(
		Color.html(str(((ctx["spec"] as Dictionary)["roof"] as Dictionary).get("color",
			"#3f9c97"))).lightened(0.06)), 24).position = \
		Vector3(c.x, 0, c.z)


## Gold ribs over a dome and a gold ball on it.
static func _dome_ribs(ctx: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var c: Vector3 = ctx["centre"]
	var roof: Dictionary = (ctx["spec"] as Dictionary)["roof"]
	var r := float(ctx["tower_top"]) + float(roof.get("overhang", 0.14))
	var rise := float(roof.get("pitch", 1.5)) * float(ctx["tower_top"])
	var foot := c + Vector3(0, float(ctx["bh"]) + BuildingDress.CAP_EAVE, 0)
	var gold := ModelKit.gold(Color("#e2b23a"))
	for k in 8:
		var way := Vector3(cos(TAU * (k + 0.5) / 8.0), 0, sin(TAU * (k + 0.5) / 8.0))
		for n in 5:
			var a := PI / 2.0 * n / 5.0
			var b := PI / 2.0 * (n + 1) / 5.0
			TimberKit.beam(root, foot + way * cos(a) * r + Vector3(0, sin(a) * rise, 0),
				foot + way * cos(b) * r + Vector3(0, sin(b) * rise, 0),
				0.026, gold)
	ModelKit.ball(root, foot + Vector3(0, rise + 0.05, 0), 0.07, gold)
	ModelKit.cylinder(root, foot + Vector3(0, rise + 0.1, 0), 0.016, 0.12, gold, 0.002, 6)


## A glasshouse against the right wall: a brick foot, a white frame, a sloping glass roof, rows of green inside it.
static func _glasshouse(ctx: Dictionary, f: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var lo: Vector3 = ctx["lo"]
	var hi: Vector3 = ctx["hi"]
	var out := minf(hi.x + float(f.get("out", 0.5)), float(ctx["fw"]) - 0.08)
	var z0 := lerpf(lo.z, hi.z, float(f.get("from", 0.05)))
	var z1 := lerpf(lo.z, hi.z, float(f.get("to", 0.95)))
	var foot := 0.13
	var low := float(f.get("tall", 0.46))
	var high := low + 0.2
	var white := ModelKit.paint(WHITE)
	ModelKit.box(root, Vector3(hi.x, 0, z0), Vector3(out, foot, z1), ModelKit.surface(Color("#b8674a"), "stone", 0.1))
	ModelKit.box(root, Vector3(hi.x, foot, z0 + 0.02), Vector3(out - 0.03, foot + 0.01, z1 - 0.03),
		ModelKit.paint(Color("#5b4030")), false)
	var bays := 4
	for k in bays + 1:
		var z := lerpf(z0 + 0.012, z1 - 0.012, float(k) / bays)
		ModelKit.box(root, Vector3(out - 0.024, foot, z - 0.012), Vector3(out, low, z + 0.012), white, false)
		TimberKit.beam(root, Vector3(hi.x, high, z), Vector3(out, low, z), 0.022, white)
	for y: float in [foot, low]:
		ModelKit.box(root, Vector3(out - 0.028, y - 0.012, z0), Vector3(out + 0.004, y + 0.014, z1), white, false)
	for x: float in [lerpf(hi.x, out, 0.5)]:
		var y := lerpf(high, low, 0.5)
		ModelKit.box(root, Vector3(x - 0.012, foot, z1 - 0.024), Vector3(x + 0.012, y, z1), white, false)
	ModelKit.box(root, Vector3(hi.x, lerpf(foot, low, 0.62), z1 - 0.022), Vector3(out, lerpf(foot, low,
		0.62) + 0.018, z1), white, false)
	# (the glass is only its roof's upper half and a few panes: the green within is what tells it)
	var glass := ModelKit.paint(GLASSY, 0.7)
	for k in bays:
		var a := lerpf(z0, z1, float(k) / bays) + 0.018
		var b := lerpf(z0, z1, float(k + 1) / bays) - 0.018
		_slope(root, Vector3(hi.x, high - 0.004, (a + b) / 2.0), Vector3(lerpf(hi.x, out, 0.55), lerpf(high, low,
			0.55) - 0.004, (a + b) / 2.0),
			Vector3(0, 0, 1), (b - a) / 2.0, glass, 0.006)
	var greens: Array[Color] = [Color("#6fb13f"), Color("#4f9440"), Color("#8cc152")]
	var fruit: Array[Color] = [Color("#e2413a"), Color("#ffb52e"), Color("#ff7aa8")]
	for row in 2:
		for k in 5:
			var at := Vector3(lerpf(hi.x, out, 0.36 + 0.36 * row), foot, lerpf(z0 + 0.07, z1 - 0.07, k / 4.0))
			var tall := 0.2 - 0.07 * row
			BuildingDress.bead(root, at + Vector3(0, tall * 0.55, 0), 0.06, ModelKit.paint(greens[(k + row) % 3]),
				Vector3(0.95, tall / 0.1, 0.95))
			BuildingDress.bead(root, at + Vector3(0.045, tall * 0.7, 0.03), 0.02, ModelKit.paint(fruit[(k + row) % 3]))


## A lean-to workshop along the right wall: a tin roof on posts, a bench with its tools, tyres and an oil drum under it.
static func _workshop(ctx: Dictionary, f: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var lo: Vector3 = ctx["lo"]
	var hi: Vector3 = ctx["hi"]
	var out := minf(hi.x + float(f.get("out", 0.56)), float(ctx["fw"]) - 0.1)
	var z0 := lo.z + 0.04
	var z1 := hi.z - 0.04
	var high := hi.y - 0.2
	var low := high - 0.13
	var oak := ModelKit.paint(BuildingSpec.WOOD.darkened(0.05))
	for k in 3:
		var z := lerpf(z0 + 0.03, z1 - 0.03, k / 2.0)
		ModelKit.box(root, Vector3(out - 0.05, 0, z - 0.024), Vector3(out - 0.002, low, z + 0.024), oak)
		TimberKit.beam(root, Vector3(out - 0.026, low - 0.15, z), Vector3(out - 0.17, low + 0.02, z), 0.026, oak)
	ModelKit.box(root, Vector3(out - 0.055, low - 0.02, z0), Vector3(out + 0.005, low + 0.03, z1), oak)
	_slope(root, Vector3(hi.x - 0.01, high + 0.02, (z0 + z1) / 2.0), Vector3(out + 0.09, low + 0.015,
		(z0 + z1) / 2.0), Vector3(0, 0, 1),
		(z1 - z0) / 2.0 + 0.05, ModelKit.surface(Color.html(str(f.get("color", "#d9a441"))), "boards", 0.0), 0.022)
	ModelKit.box(root, Vector3(hi.x, 0, z0), Vector3(out, 0.02, z1), ModelKit.surface(Color("#a79c8a"), "stone",
		0.1), false)
	# The bench: a top on legs, a red tool chest and a vice on it; tools hung on the wall over it.
	var bench := lerpf(z0, z1, 0.36)
	ModelKit.box(root, Vector3(hi.x + 0.01, 0.22, bench - 0.24), Vector3(hi.x + 0.17, 0.25, bench + 0.24),
		ModelKit.paint(DECK))
	for z: float in [bench - 0.21, bench + 0.21]:
		ModelKit.plain_box(root, Vector3(hi.x + 0.03, 0, z - 0.015), Vector3(hi.x + 0.15, 0.22, z + 0.015), oak, false)
	ModelKit.box(root, Vector3(hi.x + 0.03, 0.25, bench - 0.2), Vector3(hi.x + 0.13, 0.35, bench - 0.02),
		ModelKit.paint(Color("#d0402f"), 0.3))
	ModelKit.box(root, Vector3(hi.x + 0.06, 0.25, bench + 0.08), Vector3(hi.x + 0.12, 0.31, bench + 0.18),
		ModelKit.paint(Color("#7f8b94"), 0.5))
	for k in 4:
		ModelKit.plain_box(root, Vector3(hi.x, 0.42 + 0.03 * (k % 2), bench - 0.17 + k * 0.11),
			Vector3(hi.x + 0.016, 0.6, bench - 0.145
			+ k * 0.11), ModelKit.paint([Color("#8f9aa3"), Color("#c98a45")][k % 2], 0.4), false)
	# Tyres in a stack, one leaning on it, and an oil drum.
	var rubber := ModelKit.paint(TYRE, 0.15)
	var pile := Vector3(out - 0.2, 0.02, z1 - 0.18)
	for k in 3:
		ModelKit.lathe(root, [Vector2(0.06, 0.0), Vector2(0.12, 0.0), Vector2(0.135, 0.035), Vector2(0.12, 0.07),
			Vector2(0.06, 0.07), Vector2(0.06,
			0.0)], rubber, 12).position = pile + Vector3(0.012 * (k % 2), k * 0.072, 0)
	ModelKit.cylinder(root, Vector3(out - 0.16, 0.02, z0 + 0.14), 0.085, 0.22, ModelKit.paint(Color("#3b7fb0"),
		0.4), -1.0, 12)
	for y: float in [0.08, 0.17]:
		ModelKit.cylinder(root, Vector3(out - 0.16, y, z0 + 0.14), 0.09, 0.014, ModelKit.paint(Color("#2f6690"),
			0.4), -1.0, 12)


## The foot of the walls faced in stone or brick, `tall` high.
static func _stone_base(ctx: Dictionary, f: Dictionary) -> void:
	var lo: Vector3 = ctx["lo"]
	var hi: Vector3 = ctx["hi"]
	var tall := float(f.get("tall", 0.26))
	var mat := ModelKit.surface(Color.html(str(f.get("color", STONE.to_html(false)))), "stone", 0.15)
	var door := ShopKit._door_span(ctx, 0.03)
	var root: Node3D = ctx["root"]
	ModelKit.box(root, Vector3(lo.x - 0.015, 0, hi.z), Vector3(door.x, tall, hi.z + 0.03), mat)
	ModelKit.box(root, Vector3(door.y, 0, hi.z), Vector3(hi.x + 0.03, tall, hi.z + 0.03), mat)
	ModelKit.box(root, Vector3(hi.x, 0, lo.z), Vector3(hi.x + 0.03, tall, hi.z), mat)
	var cap := ModelKit.paint(STONE.lightened(0.12))
	ModelKit.box(root, Vector3(hi.x, tall, lo.z), Vector3(hi.x + 0.04, tall + 0.022, hi.z + 0.04), cap, false)
	ModelKit.box(root, Vector3(door.y, tall, hi.z), Vector3(hi.x + 0.04, tall + 0.022, hi.z + 0.04), cap, false)
	ModelKit.box(root, Vector3(lo.x - 0.02, tall, hi.z), Vector3(door.x, tall + 0.022, hi.z + 0.04), cap, false)


## A window up in the front gable, a shutter each side and flowers under it.
static func _attic(ctx: Dictionary, f: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var lo: Vector3 = ctx["lo"]
	var hi: Vector3 = ctx["hi"]
	var turned := Node3D.new()   # (built as a right wall's window, then turned to face the front)
	root.add_child(turned)
	turned.transform = Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3((lo.x + hi.x) / 2.0,
		hi.y + float(f.get("up", 0.0)), hi.z))
	var size := Vector2(float(f.get("w", 0.2)), float(f.get("h", 0.25)))
	_shuttered(turned, Vector3.ZERO, size, ctx)
	_flower_box(turned, Vector3(0, -0.08, 0), size.x + 0.08)


## A round sign on the front gable: a spoked wheel, or a flower.
static func _gable_sign(ctx: Dictionary, f: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var lo: Vector3 = ctx["lo"]
	var hi: Vector3 = ctx["hi"]
	var r := float(f.get("r", 0.15))
	var at := Vector3((lo.x + hi.x) / 2.0, hi.y + float(f.get("up", 0.12)), hi.z)
	var face := Node3D.new()
	root.add_child(face)
	face.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at)
	ModelKit.lathe(face, [Vector2(r, 0.0), Vector2(r, 0.035), Vector2(r * 0.84, 0.045), Vector2(r * 0.84, 0.03),
		Vector2(0.0, 0.03)],
		ModelKit.paint(Color.html(str(f.get("color", "#2f3236")))), 18, false)
	ModelKit.lathe(face, [Vector2(r * 0.82, 0.03), Vector2(r * 0.82, 0.034), Vector2(0.0, 0.034)],
		ModelKit.paint(WHITE), 18, false)
	ModelKit.lathe(face, [Vector2(r * 0.52, 0.034), Vector2(r * 0.52, 0.048), Vector2(r * 0.3, 0.048),
		Vector2(r * 0.3, 0.034)],
		ModelKit.paint(Color.html(str(f.get("mark", "#d0402f")))), 16, false)
	for k in 3:
		var bar := ModelKit.plain_box(face, Vector3(-r * 0.5, 0.034, -r * 0.05), Vector3(r * 0.5, 0.046, r * 0.05),
			ModelKit.paint(Color.html(str(
			f.get("mark", "#d0402f")))), false)
		bar.rotation.y = PI * k / 3.0
