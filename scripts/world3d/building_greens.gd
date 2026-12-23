class_name BuildingGreens
extends RefCounted
## What grows about a building (owner, 23 Dec: "most of the buildings don't have any plants in their design"): beds
## of low shrubs along its walls, clipped bushes in pots by its door, a climber up its corner, a small tree beside
## it. One feature of a building's record ({"type": "greens", "with": ["beds", ...], "leaf", "bloom"}), planted by
## the building's own shape: along whatever wall it has at that size, clear of its door and of what stands on its
## plot (BuildingSpec.taken). All its leaves are one mesh of the farm's own leaf clumps (LeafClumps: the trees'
## leaves, light and wind), so they are one draw.

const CLUMP := 0.125          # a clump of leaves, tiles across
const SHRUB := Vector2(0.09, 0.125)   # a bed's shrubs: how big, from the least to the most (a half width)
const SHRUB_STEP := 0.19      # ..one every this far along the wall..
const PORCH_OUT := 0.36       # a porch's depth and its eave
const CLIMB_ROUND := 1.15     # how high it goes up a round building, tiles: under its first roof
const SHRUB_OUT := 0.115      # ..this far out from it
const DOOR_ROOM := 0.12       # kept clear each side of the door
const CORE := 0.8             # the plain dark ball inside a clump of leaves, of its size
const CORE_DARK := 0.3
const POT := Vector3(0.075, 0.13, 0.095)   # a pot: its foot's half width, its height, its rim's half width
const POT_OUT := 0.2          # out from the front wall
const POT_BUSH := 0.125
const POT_CLAY := Color("#c9744a")
const SOIL := Color("#5b4030")
const BED_DEEP := 0.21
const ROSES_OUT := 0.075      # a door's roses: how far out from its frame, and how thick
const ROSES_THICK := 0.055
const CLIMB_STEP := 0.085     # a climber's clumps are this far apart
const CLIMB_WIDE := 0.2       # how far it spreads each side of the corner at its foot (less higher up)..
const CLIMB_BLOOM := 0.24     # ..how many of its clumps have a flower..
const CLIMB_ALONG := 0.62     # ..and how far along under the eave, of the wall
const BLOOM := 0.03           # a flower's half width
const ROUND_FROM := -0.35     # about a round building the bed runs from here (radians from its right side)..
const ROUND_TO := 2.6         # ..to here, past its door in front
const TREE := Vector3(0.028, 0.42, 0.26)   # the small tree: its trunk's half width and height, its crown's half width
const TREE_SPOTS: Array[Vector2] = [Vector2(0.88, 0.14), Vector2(0.12, 0.88), Vector2(0.88, 0.5), Vector2(0.88, 0.86)]
const ARBOUR := Vector2(0.5, 0.98)   # how far out from the wall it stands, and how high
const LEAF := Color("#5f9c3a")


static func plant(ctx: Dictionary, f: Dictionary) -> void:
	if not ctx.has("lo"):
		return
	var kit := {"rng": RandomNumberGenerator.new(), "leaves": LeafClumps.begin(), "root": ctx["root"],
		"leaf": Color.html(str(f.get("leaf", LEAF.to_html(false)))), "blooms": [], "taken": _taken(ctx),
		"core": ModelKit.paint(Color.html(str(f.get("leaf", LEAF.to_html(false)))).darkened(CORE_DARK))}
	(kit["rng"] as RandomNumberGenerator).seed = hash(str((ctx["it"] as Dictionary).get("id", "")))
	for tone: String in f.get("bloom", ["#ff8fb0"]):
		(kit["blooms"] as Array).append(ModelKit.paint(Color.html(tone)))
	for what: String in f.get("with", ["beds"]):
		match what:
			"beds":
				_beds(ctx, kit)
			"pots":
				_pots(ctx, kit)
			"climber":
				_climber(ctx, kit)
			"door_roses":
				_door_roses(ctx, kit)
			"arbour":
				_arbour(ctx, kit)
			"sunflowers":
				_sunflowers(ctx, kit, f.get("suns", []))
			"tree":
				_tree(ctx, kit, str(f.get("tree", "round")))
	LeafClumps.end(kit["root"], kit["leaves"])


## What stands on the plot but the building's body itself.
static func _taken(ctx: Dictionary) -> Array[Rect2]:
	var all := BuildingSpec.taken(ctx["spec"], Vector2i(int(ctx["fw"]), int(ctx["fd"])))
	return all.slice(1) if not all.is_empty() else all


static func _free(ctx: Dictionary, kit: Dictionary, at: Vector2, r: float) -> bool:
	var room := Rect2(Vector2.ZERO, Vector2(ctx["fw"], ctx["fd"])).grow(-r - 0.02)
	return room.has_point(at) and not (kit["taken"] as Array).any(func(t: Rect2) -> bool: return t.grow(r).has_point(at))


static func _door(ctx: Dictionary) -> Vector2:
	var door: Dictionary = (ctx["spec"] as Dictionary).get("door", {})
	var half := float(door.get("w", 0.28)) * float(ctx["bw"]) / 0.7 / 2.0 + DOOR_ROOM
	var mid := (ctx["centre"] as Vector3).x + float(door.get("shift", 0.0)) * float(ctx["bw"])
	return Vector2(mid - half, mid + half) if str(door.get("style", "barn")) != "none" else Vector2(mid, mid)


## A round bush standing at `at`, `r` its half width: a dark core in a coat of leaves, a few flowers on it.
static func _bush(kit: Dictionary, at: Vector3, r: float, flowers: int, squash := 0.9) -> void:
	var rng: RandomNumberGenerator = kit["rng"]
	var radii := Vector3(r, r * squash, r)
	ModelKit.ball(kit["root"], at, r * CORE, kit["core"], Vector3(1, squash, 1))
	LeafClumps.over_ball(kit["leaves"], at, radii * 0.92, CLUMP, ModelKit.scaled(15, 8), kit["leaf"], rng)
	_flower(kit, at, radii, flowers)


static func _flower(kit: Dictionary, at: Vector3, radii: Vector3, count: int) -> void:
	var rng: RandomNumberGenerator = kit["rng"]
	var blooms: Array = kit["blooms"]
	for k in (count if not blooms.is_empty() else 0):
		var a := rng.randf_range(-0.6, 1.9)   # (on the sides seen: +x and +z)
		var up := rng.randf_range(0.15, 0.95)
		var d := Vector3(cos(a) * sqrt(1.0 - up * up), up, sin(a) * sqrt(1.0 - up * up))
		BuildingDress.bead(kit["root"], at + d * (radii + Vector3.ONE * CLUMP * 0.32), BLOOM, blooms[k % blooms.size()])


## Low shrubs in a strip of dug soil along the front wall, each side of the door, and along the right one.
static func _beds(ctx: Dictionary, kit: Dictionary) -> void:
	var lo: Vector3 = ctx["lo"]
	var hi: Vector3 = ctx["hi"]
	var door := _door(ctx)
	var spots: Array[Vector2] = []
	if _round(ctx):
		var mid := Vector2(lo.x + hi.x, lo.z + hi.z) / 2.0
		var r := _radius(ctx) + SHRUB_OUT
		var a := ROUND_FROM
		while a < ROUND_TO:
			var p := mid + Vector2(cos(a), sin(a)) * r
			if sin(a) < 0.0 or p.x < door.x or p.x > door.y:
				spots.append(p)
			a += SHRUB_STEP / r
		_shrubs(ctx, kit, spots)
		return
	var front := hi.z + SHRUB_OUT
	for f: Dictionary in (ctx["spec"] as Dictionary).get("features", []):
		if f.get("type") == "porch":
			front += PORCH_OUT   # (before its porch, not under it)
	var x := lo.x + SHRUB_STEP * 0.5
	while x < hi.x + SHRUB_STEP * 0.3:
		if x < door.x or x > door.y:
			spots.append(Vector2(x, front))
		x += SHRUB_STEP
	var z := hi.z - SHRUB_STEP * 0.4
	while z > lo.z + SHRUB_STEP * 0.4:
		spots.append(Vector2(hi.x + SHRUB_OUT, z))
		z -= SHRUB_STEP
	_shrubs(ctx, kit, spots)


static func _round(ctx: Dictionary) -> bool:
	return str(((ctx["spec"] as Dictionary)["body"] as Dictionary).get("shape", "block")) == "tower"


static func _radius(ctx: Dictionary) -> float:
	return minf(ctx["hi"].x - ctx["lo"].x, ctx["hi"].z - ctx["lo"].z) / 2.0


## A shrub on each of `spots` that is free.
static func _shrubs(ctx: Dictionary, kit: Dictionary, spots: Array[Vector2]) -> void:
	var rng: RandomNumberGenerator = kit["rng"]
	var soil := ModelKit.paint(SOIL)
	for k in spots.size():
		var at := spots[k]
		if not _free(ctx, kit, at, SHRUB.x):
			continue
		var r := rng.randf_range(SHRUB.x, SHRUB.y)
		ModelKit.box(kit["root"], Vector3(at.x - BED_DEEP / 2.0, 0.0, at.y - BED_DEEP / 2.0),
			Vector3(at.x + BED_DEEP / 2.0, 0.02, at.y + BED_DEEP / 2.0), soil, false)
		_bush(kit, Vector3(at.x, r * 0.75, at.y), r, 3 if k % 2 == 0 else 1)


## A clipped bush in a clay pot each side of the door.
static func _pots(ctx: Dictionary, kit: Dictionary) -> void:
	var door := _door(ctx)
	var hi: Vector3 = ctx["hi"]
	var clay := ModelKit.paint(POT_CLAY)
	for px: float in [door.x + 0.02, door.y - 0.02]:
		var at := Vector3(px, 0.0, hi.z + POT_OUT)
		if not _free(ctx, kit, Vector2(at.x, at.z), POT.z):
			continue
		ModelKit.cylinder(kit["root"], at, POT.x, POT.y, clay, POT.z, 12)
		ModelKit.cylinder(kit["root"], at + Vector3(0, POT.y - 0.02, 0), POT.z * 1.12, 0.03, clay, -1.0, 12)
		_bush(kit, at + Vector3(0, POT.y + POT_BUSH * 0.85, 0), POT_BUSH, 2, 1.0)


## A climber up the front right corner of the walls, on both their faces, and along under the eave of each.
static func _climber(ctx: Dictionary, kit: Dictionary) -> void:
	var hi: Vector3 = ctx["hi"]
	var lo: Vector3 = ctx["lo"]
	var rng: RandomNumberGenerator = kit["rng"]
	var base := lo.y
	var tall := hi.y - base
	var blooms: Array[Vector3] = []
	if _round(ctx):   # (round its front right side, widest at the foot and under the eave)
		var mid := Vector3(lo.x + hi.x, 0, lo.z + hi.z) / 2.0
		var r := _radius(ctx)
		var h := 0.05
		var most := minf(base + tall, CLIMB_ROUND)
		var past_door := _door(ctx).y + 0.06   # (clear of its porch)
		while h < most * 0.94:
			var up := h / most
			var reach := CLIMB_WIDE * (0.8 - 0.5 * absf(up - 0.35)) / r if up < 0.8 else 0.85 * smoothstep(0.76, 0.95, up)
			var a := -reach
			while a <= reach:
				var way := Vector3(cos(PI / 4.0 + a), 0, sin(PI / 4.0 + a))
				var p := mid + way * (r + 0.03) + Vector3(0, h, 0)
				if p.x > past_door:
					_leaf_at(kit, p, way, up, blooms)
				a += CLIMB_STEP / r
			h += CLIMB_STEP
		_bloom_at(kit, blooms)
		return
	var stem := ModelKit.paint(BuildingSpec.WOOD.darkened(0.2))
	ModelKit.box(kit["root"], Vector3(hi.x + 0.004, 0, hi.z + 0.004), Vector3(hi.x + 0.03, base + tall * 0.9,
		hi.z + 0.03), stem)
	var s: Dictionary = ctx["spec"]
	var roof: Dictionary = s["roof"]
	# (under the eave, which hangs down past the wall's top; a porch has the front to itself)
	var eave := tall - 0.05 - (float(roof.get("overhang", 0.1)) * minf(float(roof.get("pitch", 0.7)), 1.2)
		if s.has("upper") or str(roof.get("type", "gable")) == "gable" else 0.0)
	var porch: bool = (s.get("features", []) as Array).any(func(f: Dictionary) -> bool: return f.get("type") == "porch")
	for face in range(1 if porch else 0, 2):   # (0 the front wall, going left; 1 the right wall, going back)
		var out := Vector3(0, 0, 1) if face == 0 else Vector3(1, 0, 0)
		var along := Vector3(-1, 0, 0) if face == 0 else Vector3(0, 0, -1)
		var long := (hi.x - lo.x) if face == 0 else (hi.z - lo.z)
		var corner := Vector3(hi.x, 0, hi.z)
		var y := 0.05
		while y < base + eave * 0.98:
			var up := y / (base + eave)
			var reach := CLIMB_WIDE * (0.9 - 0.5 * absf(up - 0.35))
			if up > 0.8:   # (under the eave it runs along)
				reach = long * CLIMB_ALONG * smoothstep(0.76, 0.95, up)
			var a := 0.0
			while a < reach:
				if a < 0.05 or rng.randf() < 0.86:
					_leaf_at(kit, corner + along * a + out * 0.035 + Vector3(0, y, 0), out, up, blooms)
				a += CLIMB_STEP
			y += CLIMB_STEP
	_bloom_at(kit, blooms)


## Roses trained up beside the door and over its head: thick at the foot, a garland over the top, hanging a little at
## its far end.
static func _door_roses(ctx: Dictionary, kit: Dictionary) -> void:
	var hi: Vector3 = ctx["hi"]
	var door := _door(ctx) + Vector2(DOOR_ROOM, -DOOR_ROOM)
	var d: Dictionary = (ctx["spec"] as Dictionary).get("door", {})
	var half := (door.y - door.x) / 2.0
	var mid := (door.x + door.y) / 2.0
	var spring := BuildingModel.PLINTH + float(d.get("tall", d.get("h", 0.5)))   # (where its arch springs from)
	var out := Vector3(0, 0, 1)
	var blooms: Array[Vector3] = []
	var path: Array[Vector2] = []
	var y := 0.04
	while y < spring:
		path.append(Vector2(mid - half - ROSES_OUT, y))
		y += CLIMB_STEP * 0.8
	for k in 9:
		var a := PI - PI * 1.12 * k / 8.0
		path.append(Vector2(mid + cos(a) * (half + ROSES_OUT), spring + sin(a) * (half + ROSES_OUT * 0.9)))
	var rng: RandomNumberGenerator = kit["rng"]
	for k in path.size():
		var u := float(k) / path.size()
		for n in (3 if u < 0.25 else 2):
			var p := Vector3(path[k].x + rng.randf_range(-1.0, 1.0) * ROSES_THICK * (1.25 - u * 0.5), path[k].y
				+ rng.randf_range(-0.5, 0.5) * ROSES_THICK, hi.z + 0.035 + 0.012 * n)
			_leaf_at(kit, p, out, 0.35 + 0.6 * u, blooms)
	_bloom_at(kit, blooms)


## One of a climber's clumps at `p` on a wall facing `out`, now and then with a flower on it (`blooms`).
static func _leaf_at(kit: Dictionary, p: Vector3, out: Vector3, up: float, blooms: Array[Vector3]) -> void:
	var rng: RandomNumberGenerator = kit["rng"]
	p += Vector3(0, rng.randf_range(-0.025, 0.025), 0) + out.cross(Vector3.UP) * rng.randf_range(-0.02, 0.02)
	LeafClumps.add(kit["leaves"], p, (out + Vector3(0, 0.35, 0)).normalized(), CLUMP * 0.95, up, kit["leaf"], rng)
	if rng.randf() < CLIMB_BLOOM:
		blooms.append(p + out * 0.055)


static func _bloom_at(kit: Dictionary, blooms: Array[Vector3]) -> void:
	var paints: Array = kit["blooms"]
	for k in (blooms.size() if not paints.is_empty() else 0):
		BuildingDress.bead(kit["root"], blooms[k], BLOOM, paints[k % paints.size()])


## A vine grown over an oak arbour along the right wall, bunches of grapes hanging under it.
static func _arbour(ctx: Dictionary, kit: Dictionary) -> void:
	var root: Node3D = kit["root"]
	var rng: RandomNumberGenerator = kit["rng"]
	var lo: Vector3 = ctx["lo"]
	var hi: Vector3 = ctx["hi"]
	var out := minf(hi.x + ARBOUR.x, float(ctx["fw"]) - 0.08)
	var y := minf(ARBOUR.y, hi.y - 0.06)
	var z0 := lerpf(lo.z, hi.z, 0.12)
	var z1 := hi.z - 0.04
	var oak := ModelKit.paint(BuildingSpec.WOOD.darkened(0.12))
	for k in 3:
		var z := lerpf(z0, z1, k / 2.0)
		ModelKit.box(root, Vector3(out - 0.028, 0, z - 0.028), Vector3(out + 0.028, y, z + 0.028), oak)
	ModelKit.box(root, Vector3(out - 0.025, y, z0 - 0.08), Vector3(out + 0.025, y + 0.045, z1 + 0.08), oak)
	for k in 5:
		var z := lerpf(z0, z1, k / 4.0)
		ModelKit.box(root, Vector3(hi.x, y + 0.045, z - 0.016), Vector3(out + 0.08, y + 0.08, z + 0.016), oak)
	var none: Array[Vector3] = []
	var x := hi.x + 0.06
	while x < out + 0.09:
		var z := z0 - 0.04
		while z < z1 + 0.08:
			if rng.randf() < 0.88:
				_leaf_at(kit, Vector3(x, y + 0.1 + rng.randf_range(0.0, 0.05), z), Vector3(0.25, 0.9, 0.25), 0.8, none)
			z += CLUMP * 0.85
		x += CLUMP * 0.85
	for k in 3:   # (its stem and leaves up each post)
		var foot := Vector3(out + 0.035, 0.08, lerpf(z0, z1, k / 2.0) + 0.03)
		while foot.y < y:
			if foot.y > y * 0.45 or rng.randf() < 0.6:
				_leaf_at(kit, foot, Vector3(0.7, 0, 0.7), foot.y / y * 0.7, none)
			foot.y += CLIMB_STEP * 1.1
	for k in 7:
		var at := Vector3(out + 0.03 - 0.12 * (k % 2), y - 0.06, lerpf(z0 + 0.05, z1 + 0.02, k / 6.0))
		var bunch := ModelKit.lathe(root, [Vector2(0.0, -0.13), Vector2(0.035, -0.08), Vector2(0.055, -0.015), Vector2(0.03, 0.03),
			Vector2(0.0, 0.04)], (kit["blooms"] as Array)[k % (kit["blooms"] as Array).size()], 7, false)
		bunch.position = at


## Sunflowers at `spots` (shares of the plot), as tall as a child, their faces to the light and to you.
static func _sunflowers(ctx: Dictionary, kit: Dictionary, spots: Array) -> void:
	var root: Node3D = kit["root"]
	var rng: RandomNumberGenerator = kit["rng"]
	var stem := ModelKit.paint(Color("#5d8a34"))
	for spot: Array in spots:
		var foot := Vector3(float(spot[0]) * float(ctx["fw"]), 0, float(spot[1]) * float(ctx["fd"]))
		var tall := rng.randf_range(0.46, 0.64)
		ModelKit.cylinder(root, foot, 0.013, tall, stem, 0.01, 5)
		for k in 2:
			LeafClumps.add(kit["leaves"], foot + Vector3(0.045 * (1 - 2 * k), tall * (0.22 + 0.24 * k), 0.045 * (2 * k - 1)),
				Vector3(0.5, 0.5, 0.5), CLUMP * 0.75, 0.5, kit["leaf"], rng)
		var face := Node3D.new()
		root.add_child(face)
		face.transform = Transform3D(Basis(Quaternion(Vector3.UP, Vector3(0.62, 0.5, 0.62).normalized())), foot + Vector3(0.01, tall, 0.01))
		ModelKit.lathe(face, [Vector2(0.03, 0.0), Vector2(0.105, 0.012), Vector2(0.06, 0.026), Vector2(0.0, 0.026)], ModelKit.paint(
			Color("#ffc21f").lightened(rng.randf_range(0.0, 0.12))), 9, false)
		ModelKit.lathe(face, [Vector2(0.055, 0.02), Vector2(0.045, 0.042), Vector2(0.0, 0.048)], ModelKit.paint(Color("#6b3d1c")), 8, false)


## A small tree where the plot has room for one: `kind` "round" (a fruit tree's crown) or "cypress".
static func _tree(ctx: Dictionary, kit: Dictionary, kind: String) -> void:
	var rng: RandomNumberGenerator = kit["rng"]
	var slim := kind == "cypress"
	var r := TREE.z * (0.5 if slim else 1.0)
	var fp := Vector2(ctx["fw"], ctx["fd"])
	var spots: Array = TREE_SPOTS.map(func(s: Vector2) -> Vector2: return (s * fp).clamp(Vector2.ONE * (r + 0.05),
		fp - Vector2.ONE * (r + 0.05)))
	for spot: Vector2 in spots:
		var body := Rect2(ctx["lo"].x, ctx["lo"].z, ctx["hi"].x - ctx["lo"].x, ctx["hi"].z - ctx["lo"].z)
		if not _free(ctx, kit, spot, r * 0.8) or body.grow(r * 0.7).has_point(spot):
			continue
		var at := Vector3(spot.x, 0, spot.y)
		var bark := ModelKit.paint(BuildingSpec.WOOD.darkened(0.1))
		if slim:
			ModelKit.cylinder(kit["root"], at, TREE.x, 0.16, bark, TREE.x, 8)
			for k in 4:
				_bush(kit, at + Vector3(0, 0.26 + k * 0.17, 0), r * (1.0 - k * 0.2), 0, 1.25)
			return
		ModelKit.cylinder(kit["root"], at, TREE.x * 1.3, TREE.y + 0.1, bark, TREE.x * 0.8, 8)
		for ball: Array in [[Vector3(0, TREE.y + r * 0.95, 0), 0.82], [Vector3(-0.14, TREE.y + r * 0.55, 0.08), 0.66],
				[Vector3(0.14, TREE.y + r * 0.6, 0.06), 0.68], [Vector3(0.02, TREE.y + r * 0.5, -0.12), 0.6]]:
			var br: float = r * float(ball[1])
			ModelKit.ball(kit["root"], at + (ball[0] as Vector3), br * CORE, kit["core"])
			LeafClumps.over_ball(kit["leaves"], at + (ball[0] as Vector3), Vector3.ONE * br * 0.94, CLUMP * 1.15,
				ModelKit.scaled(24, 12), kit["leaf"], rng)
			_flower(kit, at + (ball[0] as Vector3), Vector3.ONE * br * 1.05, 4)
		return
