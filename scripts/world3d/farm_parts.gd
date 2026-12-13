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
const YARD := &"yard_parts"                  # the node of a building's model that holds its yard's parts
const SPAN := "span"                        # a part: a fence post and its arm to the next
const DECOR := "decor"                      # a part: a placed decoration, itself
const DECOR_TILE := Vector3(0.5, 0, 0.5)    # a decoration is built about the middle of its tile
const BALE_ROOM := 0.56                     # a hay bale and the straw round it need this much room each way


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


## The decoration `id` itself (a hay bale, a lamp post) as a part standing on `at`: the very thing the Market
## sells, so the one in a building's yard is the one you can place.
static func decor_part(id: String, at: Vector3) -> Dictionary:
	return {"kind": DECOR, "id": id, "xf": Transform3D(Basis.IDENTITY, at - DECOR_TILE)}


## What every part alike is drawn from, by name: a placed decoration's own (so a yard's hay bales are drawn in
## the same batch as the ones you placed).
static func key_of(part: Dictionary) -> String:
	if part["kind"] == DECOR:
		return Objects3D.decor_key(str(part["id"]), 0, "")
	return Instancer.key_of(["yard", part["kind"], part["style"], (part["col"] as Color).to_html(false)])


## A part's model, where the part itself stands (its `xf` is laid over it).
static func model_of(part: Dictionary) -> Node3D:
	if part["kind"] == DECOR:
		return Objects3D.decor_built(str(part["id"]))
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


## A fence post standing on `at`: `half` its half width, `h` tall, under a cap that sheds the rain.
static func fence_post(root: Node3D, at: Vector3, half: float, h: float, body: Material, cap: Material) -> void:
	ModelKit.box(root, at + Vector3(-half, 0, -half), at + Vector3(half, h, half), body)
	ModelKit.cylinder(root, at + Vector3(0, h, 0), half * 1.45, 0.035, cap, 0.012, 4)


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
		var z := gap * 0.75
		while z < len - 0.02:
			var ph := 0.3 + rng.randf_range(-0.012, 0.012)
			var board := ModelKit.paint(col.darkened(rng.randf() * 0.07))
			ModelKit.box(a, Vector3(0.012, 0.015, -z - wide), Vector3(0.032, ph, -z + wide), board)
			ModelKit.faces(a, [[Vector3(0.012, ph, -z - wide), Vector3(0.012, ph, -z + wide),
				Vector3(0.012, ph + 0.05, -z)], [Vector3(0.032, ph, -z - wide), Vector3(0.032, ph, -z + wide),
				Vector3(0.032, ph + 0.05, -z)], [Vector3(0.012, ph, -z - wide), Vector3(0.032, ph, -z - wide),
				Vector3(0.032, ph + 0.05, -z), Vector3(0.012, ph + 0.05, -z)], [Vector3(0.012, ph, -z + wide),
				Vector3(0.032, ph, -z + wide), Vector3(0.032, ph + 0.05, -z), Vector3(0.012, ph + 0.05, -z)]],
				Vector3(0.022, ph, -z), board)
			z += gap
	else:
		for y: float in [0.08, 0.19, 0.3]:
			var yy := y + rng.randf_range(-0.004, 0.004)
			ModelKit.box(a, Vector3(-0.03, yy, -len), Vector3(0.03, yy + 0.06, -half),
				ModelKit.surface(col.darkened(rng.randf() * 0.14), "boards", 0.0))   # (each rail its own shade)
