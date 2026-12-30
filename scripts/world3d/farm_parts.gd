class_name FarmParts
## The farm's shared parts: the pieces that turn up both on their own (a fence you lay, a hay bale you place) and
## as part of a building (its yard's fence, the bales in its yard). Each is made here, once, at one size, so a
## fence is the same fence wherever it stands. A building that builds from these says so in its description
## (`kit` in data/building_models.json); the sizes are the laid fence's own (LinkModels).

const NET := Color("#a08c68")   # a net's cord, its diamonds' width along its edge, half its thickness
const NET_MESH := 0.125
const NET_CORD := 0.0019
const TROUGH_WALL := 0.035   # a trough's planks, thick enough to read at the playing zoom..
const TROUGH_FOOT := 0.18    # ..standing on feet this share of its height..
const TROUGH_LIP := 0.012    # ..its end boards this much proud of its sides and rim..
const TROUGH_FILL := 0.82    # ..filled this far up..
const TROUGH_OPEN_FILL := 0.025   # ..an open-ended one's fill a low slab this high (walked through)..
const TROUGH_MUD := Color("#6e4b2c")   # ..its mud: wet, darker than the yard's dirt, no shine..
const FEED_TONES := {"hay": Color("#cdb04a"), "grain": Color("#dcb548"), "roots": Color("#c79a4e")}
const FEED_ROOTS: Array[Color] = [Color("#e07a2c"), Color("#efe3ee"), Color("#b8527a")]   # carrot, turnip, beet
const FEED_LEVEL := 0.86     # ..feed fills it this far up under its heap
const STALK := 0.0045        # ..a hay stalk's half thickness
const TROUGH_LUMPS := 2      # ..a mud one with this many lumps in it
const POST_TALL := LinkModels.HEIGHT        # a fence post, as the fence you lay
const POST_HALF := LinkModels.POST
const GATE_POST_TALL := LinkModels.GATE_POST
const POST_EVERY := 1.0                     # at most this far from one post to the next (owner, 16 Dec: fewer parts)
const POST_WORN := 0.12                     # a post and a privacy fence's rails are this much darker than the boards
const CAP_THICK := 0.014                    # a fence post's flat cap: this thick, this much wider than the post
const CAP_OVER := 1.35
const RAIL_THICK := 0.009                   # half a fence rail's thickness, a rail board this deep (real: 1.5 x 3.5 in)
const RAIL_DEEP := 0.05
const BOARD_THICK := 0.018                  # a privacy fence's board's thickness, a picket's (real: 5/8 in), its point
const PICKET_THICK := 0.013
const PICKET_POINT := 0.045
const YARD := &"yard_parts"                  # the node of a building's model that holds its yard's parts
const SPAN := "span"                        # a part: a fence post and its arm to the next
const DECOR := "decor"                      # a part: a placed decoration, itself
const POT := "pot"                          # a part: a clay pot with one of the farm's own painted flowers in it
const POT_CLAY := Color("#c8693f")
const POT_TALL := 0.13
const POT_BLOOM := 0.6                      # its flowers, of the size they grow to on their plot..
const POT_CUT := 0.83                       # ..and the share of their picture shown: not the soil they are painted in
const DECOR_TILE := Vector3(0.5, 0, 0.5)    # a decoration is built about the middle of its tile
const FENCE_CLEAR := 0.04                   # a loose part keeps this far from its yard's fence (test 843)
const RAMP_THICK := 0.006                    # half a ramp's plank's thickness..
const RAMP_CLEAT := 0.07                     # ..with a cleat across it every this far, this thick
const CLEAT_THICK := 0.012
const BALE_ROOM := 0.56                     # a hay bale and the straw round it need this much room each way
static var _rooms := {}   # the decorations' footprints (room_of), measured once


## A run of fence from `a` to `b` as parts to stand (`stand`, or the farm's batches): the laid fence's own post
## and arm, one of each from every post to the next, in `col`; `style` is "rail", "picket" or "tall". (No post at
## `b`: a yard's next run, or its gate, starts there.)
static func run_parts(a: Vector3, b: Vector3, style: String, col: Color) -> Array:
	var parts := []
	var length := a.distance_to(b)
	if length < 0.01:
		return parts
	var dir := (b - a) / length
	var spans := maxi(1, int(ceil(length / POST_EVERY)))
	var stretch := Basis.from_scale(Vector3(1, 1, length / spans / POST_EVERY))   # (a span runs along its own -z)
	for k in spans:
		parts.append({"kind": SPAN, "style": style, "col": col,
			"xf": Transform3D(Basis.looking_at(dir) * stretch, a + dir * (length * k / spans))})
	return parts


## Where a loose part (the decoration `id`) may stand near `at` in a yard `fw` by `fd` fenced `inset` in from its
## plot's edge: moved in just enough that its own footprint stays clear of the fence (owner, 16 Dec: nothing stands
## on anything; tests/suites/buildings_test.gd 843).
static func clear_of_fence(id: String, at: Vector3, fw: float, fd: float, inset: float) -> Vector3:
	var half := room_of(id) + FENCE_CLEAR
	return Vector3(clampf(at.x, inset + half, fw - inset - half), at.y, clampf(at.z, inset + half, fd - inset - half))


## Half the widest side of the decoration `id`'s footprint, measured once from its model.
static func room_of(id: String) -> float:
	if not _rooms.has(id):
		var model := Objects3D.decor_built(id)
		var box := AABB()
		var first := true
		for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):   # not-ui (a node class)
			var b: AABB = m.transform * m.mesh.get_aabb()
			var p := m.get_parent()
			while p != null and p != model and p is Node3D:
				b = (p as Node3D).transform * b
				p = p.get_parent()
			box = b if first else box.merge(b)
			first = false
		model.free()
		_rooms[id] = maxf(maxf(absf(box.position.x - 0.5), absf(box.end.x - 0.5)), maxf(absf(box.position.z - 0.5),
			absf(box.end.z - 0.5)))   # (a decoration is built round the middle of its one tile)
	return _rooms[id]


## The decoration `id` itself (a hay bale, a lamp post) as a part standing on `at`: the very thing the Market
## sells, so the one in a building's yard is the one you can place.
static func decor_part(id: String, at: Vector3) -> Dictionary:
	return {"kind": DECOR, "id": id, "xf": Transform3D(Basis.IDENTITY, at - DECOR_TILE)}


## A clay pot of flowers standing on `at`: `family` is one of the farm's painted flowers (sunflower, tulip,
## rose...). Every pot of a family on the farm is one batch: a pot more costs no draw more.
static func pot_part(family: String, at: Vector3) -> Dictionary:
	return {"kind": POT, "style": family, "col": POT_CLAY, "xf": Transform3D(Basis.IDENTITY, at)}


static func _pot(family: String) -> Node3D:
	var root := Node3D.new()
	ModelKit.lathe(root, [Vector2(0.055, 0.0), Vector2(0.08, POT_TALL * 0.78), Vector2(0.094, POT_TALL * 0.78),
		Vector2(0.094, POT_TALL),
		Vector2(0.075, POT_TALL)], ModelKit.paint(POT_CLAY), 9)
	ModelKit.lathe(root, [Vector2(0.08, POT_TALL - 0.012), Vector2(0.0, POT_TALL - 0.006)],
		ModelKit.paint(Color("#5b4030")), 9)
	var flowers := PaintedBloom.begin()
	PaintedBloom.add_part(flowers, Vector3(0, POT_TALL - 0.015, 0), family, POT_BLOOM, POT_CUT)
	PaintedBloom.end(root, flowers)
	return ModelKit.bake(root)


## What every part alike is drawn from, by name: a placed decoration's own (so a yard's hay bales are drawn in
## the same batch as the ones you placed).
static func key_of(part: Dictionary) -> String:
	if part["kind"] == DECOR:
		return Objects3D.decor_key(str(part["id"]), 0, "")
	return Instancer.key_of(["yard", part["kind"], part["style"], (part["col"] as Color).to_html(false)]
		+ (["snowy"] if part.get("snowy", false) else []))


## A part's model, where the part itself stands (its `xf` is laid over it).
static func model_of(part: Dictionary) -> Node3D:
	if part["kind"] == DECOR:
		return Objects3D.decor_built(str(part["id"]))
	if part["kind"] == POT:
		return _pot(str(part["style"]))
	var root := Node3D.new()
	var col := paint_of(part["col"])
	var style := str(part["style"])
	var mat := ModelKit.paint(col)
	fence_post(root, Vector3.ZERO, POST_HALF, POST_TALL, mat if style == "picket" else ModelKit.paint(
		col.darkened(POST_WORN)), mat)
	var arm := Node3D.new()
	root.add_child(arm)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(style)
	fence_arm(arm, POST_EVERY, POST_HALF, style, col, rng)
	if part.get("snowy", false):   # (a home of the ice's: IceKit)
		IceKit.wear_snow(root, IceKit.SNOWY)
	return ModelKit.bake(root)


## Stands `parts` in a building's model `root`, under one node (YARD) kept whole when the model is baked: a
## picture of the building shows them, and the farm takes the node out and draws the parts in its batches, each
## with every other alike on the farm (Objects3D).
static func stand(root: Node3D, parts: Array) -> void:
	if parts.is_empty():
		return
	var yard := Node3D.new()
	yard.name = YARD
	yard.set_meta(ModelKit.KEEP, true)
	root.add_child(yard)
	var all := Node3D.new()
	yard.add_child(all)
	for part: Dictionary in parts:
		var model := model_of(part)
		model.transform = (part["xf"] as Transform3D) * model.transform
		all.add_child(model)


## The colour a fence of `col` is painted, whoever builds it (a placed fence, a yard's, a gate): held off white as
## every decoration is (DecorPaint.held), so the same fence is one colour everywhere.
static func paint_of(col: Color) -> Color:
	return DecorPaint.held(col)


## A ramp for an animal's feet: a plank from `top` down to `foot` with cleats nailed across it, `wide` as the animal
## that climbs it needs (a duck's, unless told).
static func ramp(root: Node3D, top: Vector3, foot: Vector3, deck: Material, cleat: Material,
		wide := BuildingSpec.LODGE_RAMP) -> void:
	var length := top.distance_to(foot)
	var dir := (foot - top) / length
	var across := Vector3.UP.cross(dir).normalized()
	# (a box is built round its own middle: the plank's middle goes halfway down the ramp, under its face)
	var basis := Basis(across, dir.cross(across), dir)
	var half := Vector3(wide, RAMP_THICK * 2.0, length) / 2.0
	var mi := ModelKit.box(root, -half, half, deck)
	if mi != null:
		mi.transform = Transform3D(basis, top + dir * half.z - basis.y * RAMP_THICK)
	var up := Vector3(0, CLEAT_THICK, 0)
	for k in range(1, roundi(length / RAMP_CLEAT)):
		var at := top + dir * (k * RAMP_CLEAT) + up
		TimberKit.beam(root, at - across * wide * 0.45, at + across * wide * 0.45, CLEAT_THICK, cleat)


## A trough (owner, 17 Dec: the troughs were "very small and lean"; a mud one for the pigs): a chunky plank box on
## two low feet, its end boards standing a little proud, filled near its brim with `fill` (water, or mud with a few
## lumps in it when `mud`). `c` the middle of its foot, `size` its length, height and width (tiles); it runs along z
## unless `along_x`. `open_ends`: no end boards and no feet, its two sides standing on the ground with its fill a low
## slab between them, so an animal walks straight in at one end and out at the other (the mud trough's gateways:
## claude/home-moments-staged-design-2026-12-17).
static func trough(root: Node3D, c: Vector3, size: Vector3, wood: Material, fill: Material, along_x := false,
		mud := false, open_ends := false) -> void:
	var half := Vector3(size.z, 0.0, size.x) / 2.0 if not along_x else Vector3(size.x, 0.0, size.z) / 2.0
	var foot := TROUGH_FOOT * size.y if not open_ends else 0.0
	var lo := c + Vector3(-half.x, foot, -half.z)
	var hi := c + Vector3(half.x, size.y, half.z)
	var run := Vector3(0, 0, 1) if not along_x else Vector3(1, 0, 0)
	var side := Vector3(1, 0, 0) if not along_x else Vector3(0, 0, 1)
	var len := maxf(half.x, half.z)
	var wide := minf(half.x, half.z)
	var top := lerpf(lo.y + TROUGH_WALL, hi.y, TROUGH_FILL)
	if open_ends:
		for k: float in [-1.0, 1.0]:   # (its two long sides)
			var a := c - run * len + side * k * (wide - TROUGH_WALL)
			var b := c + run * len + side * k * wide + Vector3(0, size.y, 0)
			ModelKit.box(root, a.min(b), a.max(b), wood)
		top = TROUGH_OPEN_FILL
		var f0 := c - run * len - side * (wide - TROUGH_WALL)
		var f1 := c + run * len + side * (wide - TROUGH_WALL) + Vector3(0, top, 0)
		ModelKit.box(root, f0.min(f1), f0.max(f1), fill, false)
	else:
		ModelKit.tub(root, lo, hi, TROUGH_WALL, wood, fill, TROUGH_FILL)
	for k: float in ([] if open_ends else [-1.0, 1.0]):
		# (a foot block under each end, and the end board standing proud of the sides)
		var at := c + run * k * (len - TROUGH_WALL * 2.0)
		ModelKit.box(root, at - side * (wide + TROUGH_WALL * 0.5) - run * TROUGH_WALL, at + side * (wide +
			TROUGH_WALL * 0.5) + run * TROUGH_WALL + Vector3(0, foot, 0), wood)
		var end := c + run * k * (len - TROUGH_WALL / 2.0)
		ModelKit.box(root, end - side * (wide + TROUGH_LIP) - run * TROUGH_WALL / 2.0 + Vector3(0, foot, 0),
			end + side * (wide + TROUGH_LIP) + run * TROUGH_WALL / 2.0 + Vector3(0, size.y + TROUGH_LIP, 0), wood)
	if mud:
		var lump := TROUGH_MUD.lightened(0.14)
		for k in TROUGH_LUMPS:   # (a few flat, lighter patches in it, drying: it reads as mud and not a board)
			var t := (k + 0.5) / float(TROUGH_LUMPS) - 0.5
			var blot := ModelKit.cylinder(root, c + run * t * len * 1.1 + side * wide * (0.25 if k % 2 == 0 else -0.2)
				+ Vector3(0, top, 0), wide * 0.45, 0.003, ModelKit.paint(lump), -1.0, 10)
			blot.scale = Vector3(1.4, 1.0, 1.0) if along_x else Vector3(1.0, 1.0, 1.4)


## The feed heaped in a trough standing at `c`, `size` its length, height and width (`trough`, along z): `kind` "hay"
## (a long tousled heap with stalks sticking out over the rim), "grain" (a low golden heap) or "roots" (grain with
## turnips and carrots on it, for the pigs). A few drawn-together pieces, one material each.
static func feed_heap(c: Vector3, size: Vector3, kind: String) -> Node3D:
	var root := Node3D.new()
	var tone: Color = FEED_TONES.get(kind, FEED_TONES["hay"])
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var half := Vector2(size.z / 2.0 - TROUGH_WALL, size.x / 2.0 - TROUGH_WALL * 1.5)
	var top := size.y * FEED_LEVEL
	ModelKit.box(root, c + Vector3(-half.x, size.y * 0.5, -half.y), c + Vector3(half.x, top, half.y), ModelKit.paint(tone),
		false)
	var humps := 4 if kind == "hay" else 3
	for k in humps:
		var z := ((k + 0.5) / humps * 2.0 - 1.0) * half.y
		var high := size.y * (0.42 if kind == "hay" else 0.24) * rng.randf_range(0.8, 1.15)
		var hump := ModelKit.ball(root, c + Vector3(rng.randf_range(-0.1, 0.1) * half.x, top, z), 1.0,
			ModelKit.paint(tone.lightened(0.05 * (k % 2))), Vector3(half.x * 0.92, high, half.y / humps * 1.35))
		hump.rotation.y = rng.randf_range(-0.2, 0.2)
	if kind == "hay":
		var straw := ModelKit.paint(tone.lightened(0.18))
		for k in 14:   # (stalks lying this way and that over the heap, some out over the rim)
			var at := c + Vector3(rng.randf_range(-0.8, 0.8) * half.x, top + size.y * rng.randf_range(0.18, 0.36),
				rng.randf_range(-0.9, 0.9) * half.y)
			var long := size.z * rng.randf_range(0.2, 0.42)
			var stalk := ModelKit.bar(root, Vector3(-long, -STALK, -STALK), Vector3(long, STALK, STALK), straw, 0.0, false)
			var way := Basis.from_euler(Vector3(0, rng.randf() * TAU, rng.randf_range(-0.25, 0.25)))
			stalk.transform = Transform3D(way, at) * stalk.transform
	elif kind == "roots":
		for k in 5:
			var at := c + Vector3(rng.randf_range(-0.6, 0.6) * half.x, top + size.y * 0.2, ((k + 0.5) / 2.5 - 1.0) * half.y)
			ModelKit.ball(root, at, size.y * 0.24, ModelKit.paint(FEED_ROOTS[k % FEED_ROOTS.size()]))
	return root


## A fence post standing on `at`: `half` its half width, `h` tall, under a cap that sheds the rain.
static func fence_post(root: Node3D, at: Vector3, half: float, h: float, body: Material, cap: Material) -> void:
	# A slender post with its edges taken off and a thin flat cap a little wider (owner, 16 Dec: the same height,
	# built leaner, nothing it does not need).
	ModelKit.bar(root, at + Vector3(-half, 0, -half), at + Vector3(half, h - CAP_THICK, half), body, ModelKit.BAR_BEVEL,
		false)   # (its ends: under the cap and in the ground)
	ModelKit.bar(root, at + Vector3(-half * CAP_OVER, h - CAP_THICK, -half * CAP_OVER), at + Vector3(half * CAP_OVER,
		h, half * CAP_OVER), cap, 0.003)


## What runs from a fence post to the next, `len` along `a`'s own -z from a post `half` wide: a privacy fence's
## close boards ("tall"), pickets on two rails ("picket"), or three rails.
static func fence_arm(a: Node3D, len: float, half: float, style: String, col: Color,
		rng: RandomNumberGenerator) -> void:
	col = paint_of(col)
	var tall := style == "tall"
	var picket := style == "picket"
	var mat := ModelKit.paint(col)
	var worn := ModelKit.paint(col.darkened(POST_WORN))
	var wide := LinkModels.PICKET_HALF
	var gap := LinkModels.PICKET_GAP
	if tall:
		# Close-set boards of slightly different heights between two rails: a privacy fence.
		for y: float in [0.1, 0.34]:
			ModelKit.bar(a, Vector3(-RAIL_THICK, y, -len), Vector3(RAIL_THICK, y + 0.045, -half), worn)
		var zb := 0.05
		while zb < len - 0.01:
			var bh := LinkModels.TALL_HEIGHT - 0.04 + rng.randf_range(-0.015, 0.015)
			ModelKit.bar(a, Vector3(RAIL_THICK, 0, -zb - 0.032), Vector3(RAIL_THICK + BOARD_THICK, bh, -zb + 0.032),
				mat, 0.004)
			zb += 0.07
	elif picket:
		# Pickets with gaps you can see through, each with a pointed top, on two slim rails a shade darker (so
		# the pickets stand out from them and the fence never reads as one white band).
		var rail := ModelKit.paint(col.darkened(0.2))
		for y: float in [0.08, 0.21]:
			ModelKit.bar(a, Vector3(-RAIL_THICK * 0.8, y, -len), Vector3(RAIL_THICK * 0.8, y + 0.03, -half), rail, 0.004)
		var z := gap * 0.75
		var x0 := RAIL_THICK * 0.8
		var x1 := x0 + PICKET_THICK
		while z < len - 0.02:
			var ph := 0.3 + rng.randf_range(-0.012, 0.012)
			var board := ModelKit.paint(col.darkened(rng.randf() * 0.07))
			ModelKit.bar(a, Vector3(x0, 0.015, -z - wide), Vector3(x1, ph, -z + wide), board, 0.004, false)
			ModelKit.faces(a, [[Vector3(x0, ph, -z - wide), Vector3(x0, ph, -z + wide),
				Vector3(x0, ph + PICKET_POINT, -z)], [Vector3(x1, ph, -z - wide), Vector3(x1, ph, -z + wide),
				Vector3(x1, ph + PICKET_POINT, -z)], [Vector3(x0, ph, -z - wide), Vector3(x1, ph, -z - wide),
				Vector3(x1, ph + PICKET_POINT, -z), Vector3(x0, ph + PICKET_POINT, -z)], [Vector3(x0, ph, -z + wide),
				Vector3(x1, ph, -z + wide), Vector3(x1, ph + PICKET_POINT, -z), Vector3(x0, ph + PICKET_POINT, -z)]],
				Vector3((x0 + x1) / 2.0, ph, -z), board)
			z += gap
	else:
		# Three flat boards, each its own shade of the wood (owner, 16 Dec: thin boards, not square bars).
		for y: float in [0.08, 0.19, 0.3]:
			var yy := y + rng.randf_range(-0.004, 0.004)
			ModelKit.bar(a, Vector3(-RAIL_THICK, yy, -len), Vector3(RAIL_THICK, yy + RAIL_DEEP, -half),
				ModelKit.surface(col.darkened(rng.randf() * 0.14), "boards", 0.0))   # (each rail its own shade)


## A net stretched upright over an opening from `lo` to `hi` (its lowest and highest corner, facing the farm's front):
## slim cords crossing in diamonds. For a home with birds (owner, 30 Dec: the duck house's rooms).
static func net(root: Node3D, lo: Vector3, hi: Vector3) -> void:
	var cord := ModelKit.paint(NET)
	var wide := hi.x - lo.x
	var tall := hi.y - lo.y
	for lean: float in [-1.0, 1.0]:
		var k := NET_MESH / 2.0
		while k < wide + tall:   # (each cord runs at 45 degrees, cut where it meets the opening's edge)
			var from := Vector2(minf(k, wide), maxf(k - wide, 0.0))
			var to := Vector2(maxf(k - tall, 0.0), minf(k, tall))
			k += NET_MESH
			var long := from.distance_to(to)
			if long < NET_MESH / 2.0:
				continue
			var mid := (from + to) / 2.0
			var x := mid.x if lean < 0.0 else wide - mid.x
			var half := Vector3(long / 2.0, NET_CORD, NET_CORD)
			var bar := ModelKit.plain_box(root, -half, half, cord, false)
			bar.position = Vector3(lo.x + x, lo.y + mid.y, lo.z)
			bar.rotation.z = lean * PI / 4.0

