class_name LinkModels
extends RefCounted
## The pieces of fences, hedges, walls and paths that join up, as meshes shared by every piece of their kind:
## one mesh per (item, shape, variant), built once and cached, drawn by LinkLayer. A piece is built from a
## post at its tile's centre and an arm towards each side it joins (a short stub on a free side): the arm
## reaches the tile's edge, where the neighbour's arm begins, so rails, rows of pickets and courses of stones run
## on unbroken, and the post at a corner, an end or a junction is a different post. Paths have no arms: the
## slab runs to the edge on joined sides and keeps a worn edge on free ones.
## Built in the tile's own frame, origin at its centre, an arm pointing north (-z) before it's turned.

const VARIANTS := 3          # different hand-built looks of every shape, picked by where the piece stands
const HEIGHT := 0.36         # a fence's posts
const POST := 0.045          # half the width of a post
const WALL_TOP := 0.38
const TALL_HEIGHT := 0.54    # a privacy fence's posts
const GATE_POST := 0.4
const GATE_AJAR := 0.35      # radians a gate's leaf stands open
const PICKET_GAP := 0.15     # from one picket to the next along a picket fence, in tiles..
const PICKET_HALF := 0.035   # ..and half a picket's width (the rest is the gap you see through)
const HEDGE_HALF := 0.17     # half a clipped hedge's thickness
const HEDGE_TOP := 0.5       # and its height
const HEDGE_FOOT := 0.1      # its leaves start this far up its faces
const HEDGE_CLUMP := 0.2     # a clump of its leaves, across..
const HEDGE_CLUMP_STEP := 0.085   # ..and how far apart they are
const HEDGE_LEAF := Color("#5fae4a")   # their middle tone (crown3d makes the sunlit and shaded ones)
const WALL_STONE := Color("#aaa598")   # the warm grey a stone wall leans toward (its own colour is a cold blue-grey)
const MORTAR := Color("#cdbfa8")       # between a brick path's bricks
const BRICK_ROWS := 8        # rows of bricks across a path tile, four bricks long, each row half a brick along

static var _cache := {}      # "item|kind|variant" -> Array of {"mesh": ArrayMesh, "shadow": bool}


## Which of the hand-built looks a piece on tile (row, col) has, so a piece and its preview agree.
static func variant_at(row: int, col: int) -> int:
	return (row * 7 + col * 13 + row * col) % VARIANTS


## The parts (one mesh and whether it casts a shadow each) of a piece, built on first use.
static func parts(it: Dictionary, kind: int, variant: int) -> Array:
	var id := str(it.get("id", ""))
	var key := "%s|%d|%d" % [id, kind, variant % VARIANTS]
	if _cache.has(key):
		return _cache[key]
	var root := Node3D.new()
	var group := Linking.group_of_shape(str(it.get("shape", "")))
	build(root, it, group, LinkShape.canon(kind), kind, variant % VARIANTS)
	var out := []
	var baked := ModelKit.bake(root)
	for c in baked.get_children():
		var mi := c as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var mesh := mi.mesh as ArrayMesh
		for s in mesh.get_surface_count():
			mesh.surface_set_material(s, mi.get_surface_override_material(s))
		out.append({"mesh": mesh, "shadow": mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF})
	baked.free()
	_cache[key] = out
	return out


## A piece as a node (for what's being placed): the shared meshes, not turned.
static func node(it: Dictionary, kind: int, variant: int) -> Node3D:
	var holder := Node3D.new()
	for p: Dictionary in parts(it, kind, variant):
		var mi := MeshInstance3D.new()
		mi.mesh = p["mesh"]
		if not p["shadow"]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(mi)
	return holder


## Builds one piece's parts into `root`, for the sides in `mask`.
static func build(root: Node3D, it: Dictionary, group: String, mask: int, kind: int, variant: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = variant * 7919 + hash(str(it.get("id", ""))) + kind * 31
	var col := Color.html(str(it.get("color", "#a8743f")))
	var arm := Linking.setting(group, "arm", 0.5)
	var stub := Linking.setting(group, "stub", 0.3)
	if group == "path":
		_path(root, str(it.get("id", "")), col, mask, rng)
		return
	# A lone piece and a run's end stand on stubs, so they read as a short fence, not a bare post.
	var reach: Array[float] = [0.0, 0.0, 0.0, 0.0]
	for d in 4:
		if (mask >> d) & 1 == 1:
			reach[d] = arm
	if mask == 0:
		reach[0] = stub
		reach[2] = stub
	elif kind == LinkShape.Kind.END:
		reach[2] = stub   # the free side, opposite the arm (an end is built pointing north)
	match group:
		"fence":
			_fence(root, col, str(it.get("style", "rail")), kind, reach, rng)
		"hedge":
			_hedge(root, kind, reach, rng)
		"wall":
			_wall(root, col, kind, reach, rng)


## An arm node pointing at side `d`, to build along its -z.
static func _arm(root: Node3D, d: int) -> Node3D:
	var a := Node3D.new()
	a.rotation.y = LinkShape.yaw(d)
	root.add_child(a)
	return a


## `style`: "rail" (two rails), "picket" (white pickets), "tall" (close boards, shoulder high) or "gate" (a swing
## gate between two posts where the fence runs straight; anywhere else it is a plain rail fence).
static func _fence(root: Node3D, col: Color, style: String, kind: int, reach: Array[float],
		rng: RandomNumberGenerator) -> void:
	if style == "gate" and (kind == LinkShape.Kind.STRAIGHT or (reach[0] > 0.0 and reach[2] > 0.0)):
		_gate(root, col, reach, rng)
		return
	var picket := style == "picket"
	var tall := style == "tall"
	var mat := ModelKit.paint(col)
	var worn := ModelKit.paint(col.darkened(0.12))
	# The post: stouter where arms meet, with a cap that sheds the rain.
	var half := POST * (1.25 if kind >= LinkShape.Kind.TEE else 1.0)
	var h := (TALL_HEIGHT if tall else HEIGHT) + rng.randf_range(-0.01, 0.02) \
		+ (0.025 if kind >= LinkShape.Kind.TEE else 0.0)
	ModelKit.box(root, Vector3(-half, 0, -half), Vector3(half, h, half), worn if not picket else mat)
	ModelKit.cylinder(root, Vector3(0, h, 0), half * 1.45, 0.035, mat, 0.012, 4)
	for d in 4:
		var len := reach[d]
		if len <= 0.0:
			continue
		var a := _arm(root, d)
		if tall:
			# Close-set boards of slightly different heights between two rails: a privacy fence.
			for y: float in [0.1, 0.34]:
				ModelKit.box(a, Vector3(-0.04, y, -len), Vector3(0.04, y + 0.05, -half), worn)
			var zb := 0.05
			while zb < len - 0.01:
				var bh := TALL_HEIGHT - 0.04 + rng.randf_range(-0.015, 0.015)
				ModelKit.box(a, Vector3(-0.016, 0, -zb - 0.035), Vector3(0.016, bh, -zb + 0.035), mat)
				zb += 0.07
		elif picket:
			# Pickets with gaps you can see through, each with a pointed top, on two rails a shade darker (so
			# the pickets stand out from them and the fence never reads as one white band).
			var rail := ModelKit.paint(col.darkened(0.2))
			for y: float in [0.08, 0.21]:
				ModelKit.box(a, Vector3(-0.012, y, -len), Vector3(0.012, y + 0.035, -half), rail)
			var z := PICKET_GAP * 0.75
			while z < len - 0.02:
				var ph := 0.3 + rng.randf_range(-0.012, 0.012)
				var board := ModelKit.paint(col.darkened(rng.randf() * 0.07))
				ModelKit.box(a, Vector3(0.012, 0.015, -z - PICKET_HALF), Vector3(0.032, ph, -z + PICKET_HALF), board)
				ModelKit.faces(a, [[Vector3(0.012, ph, -z - PICKET_HALF), Vector3(0.012, ph, -z + PICKET_HALF),
					Vector3(0.012, ph + 0.05, -z)], [Vector3(0.032, ph, -z - PICKET_HALF), Vector3(0.032, ph, -z + PICKET_HALF),
					Vector3(0.032, ph + 0.05, -z)], [Vector3(0.012, ph, -z - PICKET_HALF), Vector3(0.032, ph, -z - PICKET_HALF),
					Vector3(0.032, ph + 0.05, -z), Vector3(0.012, ph + 0.05, -z)], [Vector3(0.012, ph, -z + PICKET_HALF),
					Vector3(0.032, ph, -z + PICKET_HALF), Vector3(0.032, ph + 0.05, -z), Vector3(0.012, ph + 0.05, -z)]],
					Vector3(0.022, ph, -z), board)
				z += PICKET_GAP
		else:
			for y: float in [0.08, 0.19, 0.3]:
				var yy := y + rng.randf_range(-0.004, 0.004)
				ModelKit.box(a, Vector3(-0.03, yy, -len), Vector3(0.03, yy + 0.06, -half),
					ModelKit.surface(col.darkened(rng.randf() * 0.14), "boards", 0.0))   # (each rail its own shade)


static func _hedge(root: Node3D, kind: int, reach: Array[float], rng: RandomNumberGenerator) -> void:
	# A clipped hedge: a squared wall of leaf with a lighter, slightly domed top, small tufts breaking its faces
	# and edges so it is never a plain box, darker at the foot, with the odd flower.
	var leaf := DecorPaint.LEAF
	var body := ModelKit.paint(leaf.darkened(0.28))
	var top := ModelKit.paint(leaf.darkened(0.08))
	var half := HEDGE_HALF * (1.12 if kind >= LinkShape.Kind.TEE else 1.0)
	ModelKit.box(root, Vector3(-half, 0, -half), Vector3(half, HEDGE_TOP, half), body)
	ModelKit.box(root, Vector3(-half + 0.015, HEDGE_TOP, -half + 0.015), Vector3(half - 0.015, HEDGE_TOP + 0.03,
		half - 0.015), top)
	var middle := LeafClumps.begin()
	LeafClumps.over_box(middle, Vector3(-half, HEDGE_FOOT, -half), Vector3(half, HEDGE_TOP, half), HEDGE_CLUMP,
		HEDGE_CLUMP_STEP, HEDGE_LEAF, rng)
	LeafClumps.end(root, middle)
	for d in 4:
		var len := reach[d]
		if len <= 0.0:
			continue
		var a := _arm(root, d)
		ModelKit.box(a, Vector3(-HEDGE_HALF, 0, -len), Vector3(HEDGE_HALF, HEDGE_TOP, -half + 0.01), body)
		ModelKit.box(a, Vector3(-HEDGE_HALF - 0.01, 0, -len), Vector3(HEDGE_HALF + 0.01, 0.07, -half + 0.01),
			ModelKit.paint(leaf.darkened(0.3)), false)
		ModelKit.box(a, Vector3(-HEDGE_HALF + 0.015, HEDGE_TOP, -len), Vector3(HEDGE_HALF - 0.015, HEDGE_TOP + 0.03,
			-half + 0.01), top)
		# soft clumps of leaves over its faces and top (LeafClumps), so it is never a plain box
		var clumps := LeafClumps.begin()
		LeafClumps.over_box(clumps, Vector3(-HEDGE_HALF, HEDGE_FOOT, -len), Vector3(HEDGE_HALF, HEDGE_TOP, -half),
			HEDGE_CLUMP, HEDGE_CLUMP_STEP, HEDGE_LEAF, rng, [true, true, false, false])
		LeafClumps.end(a, clumps)
		for k in 2:
			var side := -1.0 if rng.randf() < 0.5 else 1.0
			ModelKit.ball(a, Vector3(side * (HEDGE_HALF + 0.015), rng.randf_range(0.18, 0.42),
				-half - 0.05 - k * 0.14 - rng.randf_range(0.0, 0.06)), 0.024,
				ModelKit.paint(Color("#f0e08a") if k % 2 else Color("#e8708a")))


## A gate where a fence runs straight: a post each side, the leaf hinged on one and standing a little open, a
## rail of the fence reaching out of each post to meet the neighbours.
static func _gate(root: Node3D, col: Color, reach: Array[float], rng: RandomNumberGenerator) -> void:
	var mat := ModelKit.paint(col)
	var worn := ModelKit.paint(col.darkened(0.12))
	var edge := 0.38   # the posts stand this far from the middle, along the run (which is built along z)
	for side in [-1.0, 1.0]:
		ModelKit.box(root, Vector3(-0.05, 0, side * edge - 0.05), Vector3(0.05, GATE_POST, side * edge + 0.05), worn)
		ModelKit.cylinder(root, Vector3(0, GATE_POST, side * edge), 0.07, 0.035, mat, 0.012, 4)
		var outer: float = reach[0] if side < 0.0 else reach[2]
		if outer > edge:
			for y: float in [0.1, 0.24]:
				var z0: float = side * (edge + 0.05)
				var z1: float = side * outer
				ModelKit.box(root, Vector3(-0.02, y, minf(z0, z1)), Vector3(0.02, y + 0.045, maxf(z0, z1)), mat)
	# The leaf: hinged at the north post and swung ajar, so it reads as a gate you can walk through.
	var hinge := Node3D.new()
	hinge.position = Vector3(0, 0, -edge + 0.05)
	hinge.rotation.y = GATE_AJAR + rng.randf_range(-0.05, 0.05)
	root.add_child(hinge)
	var length := 2.0 * edge - 0.1
	for y: float in [0.07, 0.17, 0.27]:
		ModelKit.box(hinge, Vector3(-0.02, y, 0.0), Vector3(0.02, y + 0.04, length), mat)
	for z: float in [0.015, length - 0.015]:
		ModelKit.box(hinge, Vector3(-0.025, 0.04, z - 0.025), Vector3(0.025, 0.31, z + 0.025), mat)
	var brace := ModelKit.box(hinge, Vector3(-0.012, -0.12, -0.012), Vector3(0.012, 0.12, 0.012), worn)
	brace.position = Vector3(0, 0.17, length / 2.0)
	brace.rotation.x = -atan2(0.2, length)
	brace.scale = Vector3(1, 1, 1)
	ModelKit.box(hinge, Vector3(-0.012, 0.15, length - 0.09), Vector3(0.012, 0.22, length - 0.03), worn)   # the latch


static func _wall(root: Node3D, col: Color, kind: int, reach: Array[float], rng: RandomNumberGenerator) -> void:
	var stone := col.lerp(WALL_STONE, 0.7)   # (warm grey: the catalog's blue-grey reads as painted blocks)
	# The centre: a pillar of heavier stones where the walls meet.
	ModelKit.box(root, Vector3(-0.11, 0, -0.11), Vector3(0.11, WALL_TOP, 0.11), ModelKit.paint(stone.darkened(0.15)))
	ModelKit.box(root, Vector3(-0.13, WALL_TOP, -0.13), Vector3(0.13, WALL_TOP + 0.035, 0.13),
		ModelKit.paint(stone.lightened(0.1)))
	for d in 4:
		var len := reach[d]
		if len <= 0.0:
			continue
		var a := _arm(root, d)
		ModelKit.box(a, Vector3(-0.12, 0, -len), Vector3(0.12, 0.04, -0.1), ModelKit.paint(stone.darkened(0.4)), false)
		for row in 3:
			var n := maxi(1, roundi((len - 0.1) / 0.1 * (0.9 if row % 2 else 1.0)))
			for k in n:
				var z := 0.1 + (len - 0.1) * (k + 0.5) / n
				var size := rng.randf_range(0.085, 0.115) * (1.0 - row * 0.06)
				var st := ModelKit.facet_ball(a, Vector3(rng.randf_range(-0.012, 0.012), 0.07 + row * 0.11, -z), size * 1.12,
					ModelKit.paint(stone.darkened(rng.randf() * 0.24).lerp(Color("#b59a7a"), rng.randf() * 0.25)),
					Vector3(1.05, 0.72, 1.35))
				st.rotation.y = rng.randf_range(-0.2, 0.2)
		ModelKit.box(a, Vector3(-0.09, 0.35, -len), Vector3(0.09, 0.385, -0.12),
			ModelKit.paint(stone.lightened(0.08).darkened(rng.randf() * 0.12)))


## A path tile: the slab runs to the tile's edge on the sides it joins (no seam of grass between tiles) and
## keeps a worn edge on the free ones; the surface (earth, bricks, stones) is the same across the whole tile.
static func _path(root: Node3D, id: String, col: Color, mask: int, rng: RandomNumberGenerator) -> void:
	var tile := Node3D.new()
	tile.position = Vector3(-0.5, 0, -0.5)
	root.add_child(tile)
	var lo := Vector3(0.0 if mask & LinkShape.W else 0.02, 0, 0.0 if mask & LinkShape.N else 0.02)
	var hi := Vector3(1.0 if mask & LinkShape.E else 0.98, 0, 1.0 if mask & LinkShape.S else 0.98)
	match id:
		"dirt_path":
			ModelKit.box(tile, lo, hi + Vector3(0, 0.012, 0), ModelKit.surface(col.darkened(0.12), "plaster", 0.0), false)
			for i in 2:
				var worn := ModelKit.cylinder(tile, Vector3(rng.randf_range(0.3, 0.7), 0.012, rng.randf_range(0.3, 0.7)),
					rng.randf_range(0.22, 0.34), 0.006, ModelKit.paint(col.lerp(Color("#e2bd86"), rng.randf_range(0.2, 0.4))),
					-1.0, 9)
				worn.scale = Vector3(rng.randf_range(1.1, 1.5), 1.0, 1.0)
				worn.rotation.y = rng.randf() * PI
			for i in rng.randi_range(3, 6):
				ModelKit.facet_ball(tile, Vector3(rng.randf_range(0.08, 0.92), 0.012, rng.randf_range(0.08, 0.92)),
					rng.randf_range(0.015, 0.035), ModelKit.paint(Color("#9a948a").darkened(rng.randf() * 0.2)),
					Vector3(1.2, 0.6, 1.0))
		"brick_path":
			# Bricks laid in a running bond (each row half a brick along from the last, so the pattern carries
			# across tiles), every brick its own shade of the clay, in pale mortar.
			ModelKit.box(tile, lo, hi + Vector3(0, 0.008, 0), ModelKit.paint(MORTAR.darkened(0.08)), false)
			var deep := 1.0 / BRICK_ROWS
			for j in BRICK_ROWS:
				var x := -0.125 if j % 2 == 1 else 0.0
				while x < 1.0:
					var x0 := maxf(x + 0.008, lo.x)
					var x1 := minf(x + 0.242, hi.x)
					var z0 := maxf(j * deep + 0.008, lo.z)
					var z1 := minf((j + 1) * deep - 0.008, hi.z)
					if x1 - x0 > 0.02 and z1 - z0 > 0.02:
						var clay := col.lightened(rng.randf() * 0.14).darkened(rng.randf() * 0.16) \
							.lerp(Color("#c98a5a"), rng.randf() * 0.25)
						ModelKit.box(tile, Vector3(x0, 0.0, z0), Vector3(x1, 0.018, z1), ModelKit.paint(clay), false)
					x += 0.25
		_:
			for i in 3:
				for j in 3:
					var p := Vector3(0.18 + 0.32 * i + rng.randf_range(-0.05, 0.05), 0.008,
						0.18 + 0.32 * j + rng.randf_range(-0.05, 0.05))
					var r := rng.randf_range(0.11, 0.16)
					var stone := ModelKit.cylinder(tile, p - Vector3(0, 0.008, 0), r, 0.03,
						ModelKit.paint(col.lerp(WALL_STONE, 0.6).lightened(0.1).darkened(rng.randf() * 0.25)), r * 0.82, 7)
					stone.scale = Vector3(1.0, 1.0, rng.randf_range(0.8, 1.2))
					stone.rotation.y = rng.randf() * PI


## Lets go of the looks kept in statics (Game, on quit), so none is still held when the engine shuts down.
static func release_statics() -> void:
	_cache.clear()
