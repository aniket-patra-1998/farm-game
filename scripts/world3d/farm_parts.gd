class_name FarmParts
## The farm's shared parts: the pieces that turn up both on their own (a fence you lay, a hay bale you place) and
## as part of a building (its yard's fence, the bales in its yard). Each is made here, once, at one size, so a
## fence is the same fence wherever it stands. A building that builds from these says so in its description
## (`kit` in data/building_models.json); the sizes are the laid fence's own (LinkModels).

const POST_TALL := LinkModels.HEIGHT        # a fence post, as the fence you lay
const POST_HALF := LinkModels.POST
const GATE_POST_TALL := LinkModels.GATE_POST
const POST_EVERY := 0.5                     # at most this far from one post to the next
const POST_WORN := 0.12                     # a post and a privacy fence's rails are this much darker than the boards
const DECOR_TILE := Vector3(0.5, 0, 0.5)    # a decoration is built about the middle of its tile
const BALE_ROOM := 0.56                     # a hay bale and the straw round it need this much room each way


## A run of fence from `a` to `b`: the fence you lay, itself (its posts and, from each to the next, its arm),
## in `col`; `style` is "rail", "picket" or "tall".
static func fence_run(root: Node3D, a: Vector3, b: Vector3, style: String, col: Color) -> void:
	var length := a.distance_to(b)
	if length < 0.01:
		return
	var dir := (b - a) / length
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([a, b])
	var mat := ModelKit.paint(col)
	var body := mat if style == "picket" else ModelKit.paint(col.darkened(POST_WORN))
	var spans := maxi(1, int(ceil(length / POST_EVERY)))
	for k in spans + 1:
		var at := a + dir * (length * k / spans)
		fence_post(root, at, POST_HALF, POST_TALL, body, mat)
		if k < spans:
			var arm := Node3D.new()
			arm.position = at
			arm.basis = Basis.looking_at(dir)   # (an arm runs along its own -z)
			root.add_child(arm)
			fence_arm(arm, length / spans, POST_HALF, style, col, rng)


## A fence post standing on `at`: `half` its half width, `h` tall, under a cap that sheds the rain.
static func fence_post(root: Node3D, at: Vector3, half: float, h: float, body: Material, cap: Material) -> void:
	ModelKit.box(root, at + Vector3(-half, 0, -half), at + Vector3(half, h, half), body)
	ModelKit.cylinder(root, at + Vector3(0, h, 0), half * 1.45, 0.035, cap, 0.012, 4)


## What runs from a fence post to the next, `len` along `a`'s own -z from a post `half` wide: a privacy fence's
## close boards ("tall"), pickets on two rails ("picket"), or three rails.
static func fence_arm(a: Node3D, len: float, half: float, style: String, col: Color,
		rng: RandomNumberGenerator) -> void:
	var tall := style == "tall"
	var picket := style == "picket"
	var mat := ModelKit.paint(col)
	var worn := ModelKit.paint(col.darkened(POST_WORN))
	if tall:
		# Close-set boards of slightly different heights between two rails: a privacy fence.
		for y: float in [0.1, 0.34]:
			ModelKit.box(a, Vector3(-0.04, y, -len), Vector3(0.04, y + 0.05, -half), worn)
		var zb := 0.05
		while zb < len - 0.01:
			var bh := LinkModels.TALL_HEIGHT - 0.04 + rng.randf_range(-0.015, 0.015)
			ModelKit.box(a, Vector3(-0.016, 0, -zb - 0.035), Vector3(0.016, bh, -zb + 0.035), mat)
			zb += 0.07
	elif picket:
		# Pickets with gaps you can see through, each with a pointed top, on two rails a shade darker (so
		# the pickets stand out from them and the fence never reads as one white band).
		var rail := ModelKit.paint(col.darkened(0.2))
		for y: float in [0.08, 0.21]:
			ModelKit.box(a, Vector3(-0.012, y, -len), Vector3(0.012, y + 0.035, -half), rail)
		var z := LinkModels.PICKET_GAP * 0.75
		while z < len - 0.02:
			var ph := 0.3 + rng.randf_range(-0.012, 0.012)
			var board := ModelKit.paint(col.darkened(rng.randf() * 0.07))
			ModelKit.box(a, Vector3(0.012, 0.015, -z - LinkModels.PICKET_HALF), Vector3(0.032, ph, -z + LinkModels.PICKET_HALF), board)
			ModelKit.faces(a, [[Vector3(0.012, ph, -z - LinkModels.PICKET_HALF), Vector3(0.012, ph, -z + LinkModels.PICKET_HALF),
				Vector3(0.012, ph + 0.05, -z)], [Vector3(0.032, ph, -z - LinkModels.PICKET_HALF), Vector3(0.032, ph, -z + LinkModels.PICKET_HALF),
				Vector3(0.032, ph + 0.05, -z)], [Vector3(0.012, ph, -z - LinkModels.PICKET_HALF), Vector3(0.032, ph, -z - LinkModels.PICKET_HALF),
				Vector3(0.032, ph + 0.05, -z), Vector3(0.012, ph + 0.05, -z)], [Vector3(0.012, ph, -z + LinkModels.PICKET_HALF),
				Vector3(0.032, ph, -z + LinkModels.PICKET_HALF), Vector3(0.032, ph + 0.05, -z), Vector3(0.012, ph + 0.05, -z)]],
				Vector3(0.022, ph, -z), board)
			z += LinkModels.PICKET_GAP
	else:
		for y: float in [0.08, 0.19, 0.3]:
			var yy := y + rng.randf_range(-0.004, 0.004)
			ModelKit.box(a, Vector3(-0.03, yy, -len), Vector3(0.03, yy + 0.06, -half),
				ModelKit.surface(col.darkened(rng.randf() * 0.14), "boards", 0.0))   # (each rail its own shade)


## The decoration `id` itself (a hay bale, a lamp post), standing on `at` and turned by `turn`: the very thing the
## Market sells, so the one in a building's yard is the one you can place.
static func decor(root: Node3D, id: String, at: Vector3, turn := 0.0) -> Node3D:
	var holder := Node3D.new()
	holder.position = at
	holder.rotation.y = turn
	root.add_child(holder)
	var made := DecorModel.build(Game.item_data(id), Vector2i.ONE, {})
	if made != null:
		made.position = -DECOR_TILE * made.scale.x   # (it is drawn at its own scale about its tile's corner)
		holder.add_child(made)
	return holder
