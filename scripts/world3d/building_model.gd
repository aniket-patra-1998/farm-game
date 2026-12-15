class_name BuildingModel
extends RefCounted
## Builds a building in 3D from its description in data/building_models.json: a stone footing, walls with
## their pattern, a roof, a door and windows, white trim at the corners, and the features that make each
## kind of building its own (a coop on stilts with a ramp, a dairy's silo and loft door, a stable's row of
## half-doors, yards, troughs, hay, hives, a pond...). The node's origin is the footprint's back corner;
## x runs along its columns and z along its rows, one unit a tile.

const PATH := BuildingSpec.PATH
const SKIRT_PITCH := 0.3      # the pent roof round a ground floor under an upper storey: rise over half-span
const SKIRT_OVER := 0.1        # and how far it overhangs
const SPILL_REACH := 0.8      # how far a lit building's light reaches over the ground, in tiles
const SILO_CHECKS := 14   # dark panels in the chequered band of a silo
const PLINTH := 0.13         # a building's stone footing stands this high..
const FOOT_OUT := BuildingSpec.FOOT_OUT
const FRIEZE := 0.075        # the board that runs round the top of the walls, under the eaves
const PALE_WALL := Vector2(0.25, 0.8)   # a wall under this saturation and over this brightness is pale
const TRIM_DARKER := 0.08      # a pale building's trim is its roof's colour, this much darker
const GATE_BARS := [0.3, 0.72]    # a yard gate's two bars, as shares of the fence's height
const EARTH := Color("#8f6c44")   # the soil banked against a building's footing (the ground's `soil`)
const BANK_OUT := 2.4         # ..reaching this many times as far out as the footing
const BANK_HIGH := 0.028      # ..and this high
const AWNING_REACH := 0.09   # an awning's outer edge stands this far past its middle, and hangs..
const AWNING_DROP := 0.034    # ..this much lower than it
const AWNING_POST := 0.016    # half the thickness of the posts it stands on
const FRAME_OUT := 0.04      # a window's frame stands this proud of its wall
const WINDOWS := BuildingSpec.WINDOWS
const DOOR := BuildingSpec.DOOR
const DOOR_WALL := 0.85       # the wall height a door's own height is given for
const DOOR_HEAD := 0.3        # the wall left above a barn door, so the eave never hangs over it (owner, 2 Dec)
## The features that are one building's own (`_signature`).
const SLIDE := BuildingSpec.SLIDE
const STORING := "storing"   # not-ui (a building type: Game.building_type)
const PLAN := BuildingSpec.PLAN
const PLAN_LEAST := 0.04      # a shape thinner than this (a board, a batten, a rafter) is left out of the plan
const PLAN_SNAP := 0.005     # two shapes within this of each other, in tiles, are the same shape
const HARVESTING := "harvesting"   # not-ui (a building type: Game.building_type)
const ROUGH_TUFTS := 8            # wisps of straw lying on a rough yard's grass
const PATH_STEP := 0.12           # the trodden path from a yard's gate to the door: a worn patch this far apart..
const PATH_WIDTH := Vector2(0.1, 0.15)   # ..each this wide (a radius, in tiles, at random between)
const STALL_TALL := 0.56       # a stall door's frame, when its record does not say; its lower leaf's share of
const STALL_LEAF := 0.54       # that, and the open top's
const STALL_OPEN := 0.93
const WALLOW := Color("#94704a")   # a wallow's wet mud: brown, lighter than the yard's (dark read as black clumps)
const LOFT_OPENING := 0.3      # the span of an upper floor's front a hayloft door keeps clear of battens
const STILT_IN := 0.04          # a leg stands this far in from the floor's corner..
const STILT_POST := 0.032       # ..half this thick
const STILT_BRACED := 0.14      # legs this tall or more are cross-braced..
const STILT_BRACE := 0.03       # ..with a brace this thick
const STILT_RIM := 0.045        # the floor's edge board: how deep, and how far it stands out
const STILT_RIM_OUT := 0.02
const DECK_DEPTH := 0.2         # a front deck's depth when its record does not say
const DECK_GAP := 0.16          # the gap in its front railing where the ramp comes up
const DECK_RAIL := 0.16         # its railing's height (a second rail at under half that)
const DECK_POST := 0.022        # half a deck post's width
const DECK_UNDER := 0.03        # its pent roof starts this far under the eave..
const DECK_PITCH := 0.45        # ..and falls this much for each tile out
const DECK_OVER := 0.03
const DUCK_HOUSE :=Vector3(0.2, 0.24, 0.16)   # a duck house: half its width, its walls' height, half its depth
const HUT_OVER := 0.06          # how far a yard's little house's roof overhangs its walls
const HUT_DOOR := 0.45         # its way in, as a share of its front's width
const TIN := Color("#cfd6da")   # a tin vent's metal
const VENT_STALK := 0.012      # a whirligig's stalk: half its width..
const VENT_TALL := 0.12        # ..and its height over the roof
const VENT_BLADES := 4
const VENT_REACH := 0.1        # how far a blade reaches from the stalk
const VENT_TILT := 0.5         # a blade's pitch, in radians
const VENT_SPEED := 3.0        # radians a second
const SIGN_OUT := 0.3          # a gate sign's post stands this far past the block's right side..
const SIGN_IN := 0.16          # ..and this far in from the footprint's front and right edges
const SIGN_POST := 0.044       # the post's thickness
const SIGN_TALL := 0.62        # ..and its height (the board hangs from its arm)
const SIGN_TURN := PI / 4.0    # the arm and the board face the camera's corner
const LANTERN := 0.042         # half the width of the lantern on the post
const BIRD_OVER := 0.2         # how far over a roof's top its bird circles
# A home's crown tower (its biggest size; "crown_tower"), in tiles and shares of the tower's own size:
const TOWER_WIDE := 0.46       # its side, and how tall its walls stand, when its record does not say
const TOWER_TALL := 2.0
const TOWER_FOOT := 0.22       # the stone foot's share of its height, and how far the foot stands out
const TOWER_FOOT_OUT := 0.04
const TOWER_BAND := 0.045      # the white band over the foot: how thick, and how far out
const TOWER_BAND_OUT := 0.05
const TOWER_CORNICE := 0.07    # the white cornice under the roof, the gold band under that
const TOWER_GOLD := 0.03
const TOWER_CORNER := 0.028    # half a corner board's width
const TOWER_PITCH := 2.3       # its roof's rise for each tile of half its width (a steep cap)
const TOWER_EAVES := 0.1
const TOWER_WINDOW := 0.6      # how far up its walls the windows sit, and their size against its half width
const TOWER_PANE := 0.48
const TOWER_DOOR := 0.42       # its door at the foot: half its width against the tower's, its height the foot's
const TOWER_DOOR_TALL := 0.92
const BELL_ALONG := 0.78       # a home's bell hangs this far along its front, clear of its door and loft door
const GOLD_VANE_ALONG := 0.24  # a home's gold vane stands this far along its ridge from the left end
const VANE_ROD := 0.3          # the vane's iron rod over the roof's point, its ball and its arrows
const VANE_BALL := 0.07
const VANE_ARROWS := 0.2
const VANE_ARROWS_AT := 0.2
const VANE_TALL := 0.6         # how tall the gold animal stands when its record does not say
const PLINTH_FOOT := 0.3       # a pond's plinth: its foot's share of its height and how far it stands out,
const PLINTH_FOOT_OUT := 1.25
const PLINTH_SHAFT := 0.8      # its shaft against its half width, its gold cap's thickness as a share
const PLINTH_CAP := 0.08
const PLINTH_ROD := 0.1
const PLINTH_SIDES := 14
const PALE_STONE := Color("#d6cfbf")
const BELL_OUT := 0.07         # a tower's bell hangs this far out from its front, this far under the cornice
const BELL_UNDER := 0.12
const LAMP_SPOTS := BuildingSpec.LAMP_SPOTS
const COURT_EDGE := 0.34       # a top size's own ground leaves this much lawn inside the fence
const OWN_EDGE_BITES := 14       # the soft edge of a yard's own ground: this many rounds along its sides
const OWN_SPECKS := 22           # and this many specks of what lies on it (straw, pebbles, wet in the mud)
const BUTTERFLIES := [[0.3, 0.3, 0.82, "#f2a03a"], [0.62, 0.42, 0.88, "#efe6ff"]]   # x, height, z (shares), colour
const MOBILE_TURN := 0.7       # how fast a nursery's mobile goes round at its biggest size (radians a second)
const FEATHERS_AT := 0.85      # how far up to its top a coop's feathers drift from
const SKEP_R := BuildingSpec.SKEP_R
const SKEP_RINGS := 4          # coils of straw in a hive that does not say (a small one)
const SKEP_COIL := 0.062       # a coil's height, in tiles
const SKEP_TAPER := 0.97       # each coil is this much narrower than the one under it..
const SKEP_CROWN := 0.74       # ..and the top two draw in to the crown by this
const SKEP_BAND := 0.12        # every other coil is this much darker (the straw's twist)
const SKEP_SIDES := 12
const SKEP_LEGS := 0.1         # its stand's legs, in tiles
const SKEP_BOARD := 0.035      # the stand's board
const SKEP_DECK := 1.15        # the stand's half-width against the hive's radius
const SKEP_HAT := 0.13         # the lead hive's shingled hat, in tiles high
const SIGNATURES: Array[String] = ["rock", "pool", "wallow", "carrots", "fuel_pump", "mobile", "burrow", "patch"]
## The Gopher Garden's vegetable patch: what grows in its rows, in turn (a round head, its colour, the leaves over it
## as a height), and how often a plant is missing (a gopher had it).
const PATCH_CROPS: Array = [[Color("#7fb84a"), 0.05, 0.0, Color("#a8d66a")], [Color("#e8822a"), 0.024, 0.09,
	Color("#4f9a34")], [Color("#e9dfe6"), 0.034, 0.07, Color("#5aa33c")]]
const BARE_RIM := 0.07         # the lawn left along the fence's foot in a yard of bare earth, in tiles
const PATCH_ROWS := 4          # rows in a patch
const PATCH_ACROSS := 5        # plants in a row
const PATCH_DEEP := BuildingSpec.PATCH_DEEP
const PATCH_EATEN := 0.2       # the share of its plants a gopher has had
## Yard features' size (their radius in tiles, unless the data gives `r`).
const FEATURE_R := BuildingSpec.FEATURE_R
const HILL := Color("#6fae45")   # a burrow's grassy hill
const STILL_WATER := Color("#2999d6")   # painted water that does not move, in the water's own blue
## A goat's climbing rock: (x, z offset as shares of its radius, radius share, height share).
const ROCK_BOULDERS: Array[Vector4] = [Vector4(0, 0, 0.75, 1.3), Vector4(0.55, 0.3, 0.5, 0.9),
	Vector4(-0.5, 0.35, 0.45, 0.8), Vector4(0.1, -0.5, 0.5, 0.95), Vector4(0.15, 0.1, 0.45, 2.1)]
const PASTELS: Array[Color] = [Color("#f4b6c9"), Color("#a9d4ef"), Color("#f6e3a1")]
# A broken building (the starter Barn, before it is repaired) stands half mended: see _broken.
const CANVAS := Color("#d9c8a0")   # the tarp roped over the hole in the roof
const FADED := Color("#b9a08c")    # what a broken building's paint weathers toward,
const FADE := 0.45                 # and how far
const ROPE := Color("#8a6f45")
const FRESH_WOOD := Color("#dcbf8f")   # new boards, not yet weathered
const PAINT_CAN := Color("#9aa3aa")
const TARP_LIFT := 0.02       # how far the tarp lies proud of the roof
const TARP_FROM := 0.3        # and the share of the roof's length it covers, from here
const TARP_TO := 0.72
const TARP_HANG := 0.07       # how far past the eave it hangs, as a share of the slope
const ROPES_AT: Array[float] = [0.28, 0.74]   # where the two ropes cross it, down the slope
const ROPE_WIDE := 0.014
const ROPE_PAST := 0.12       # how far past the tarp's sides a rope runs, as a share of its width
const BOARD_GAP := 0.055      # a missing board's height
## Boards along the two walls the camera sees: (along the wall, up the wall, length), as shares; even ones on the
## front, odd on the side. The first MENDED of them are new boards already nailed on, the rest still missing.
const BROKEN_GAPS: Array[Vector3] = [Vector3(0.2, 0.62, 0.16), Vector3(0.7, 0.55, 0.2), Vector3(0.8, 0.3, 0.12),
	Vector3(0.4, 0.78, 0.18), Vector3(0.66, 0.72, 0.1)]
const MENDED := 3
const LADDER_AT := 0.64       # along the side wall, as a share
const LADDER_OUT := 0.24      # how far from the wall its feet stand
const LADDER_WIDE := 0.15
const LADDER_RAIL := 0.016
const RUNG_EVERY := 0.14
const PLANK := Vector3(0.38, 0.018, 0.046)   # a board of the stack by the front: long, thick, wide
const STACK_AT := 0.14        # along the front wall, as a share
const STACK_OUT := 0.2        # and out from it
const DOOR_AJAR := 0.2        # radians a door waiting for its repair stands open
# A building site's stages, as shares of the materials put in (see build_site).
const SITE_FOOTING := 0.08
const SITE_FLOOR := 0.25
const SITE_BEAMS := 0.38
const SITE_WALLS := 0.45
const SITE_RAFTERS := 0.75
const SITE_BOARDS := 0.92
const SCAFFOLD_LIFT := 0.3      # a scaffold's deck every this far up (tiles)
const SCAFFOLD_BAY := 0.42      # ..a pair of poles every this far along, at most
const SCAFFOLD_IN := 0.05       # its inner row stands this far off the wall
const SCAFFOLD_DEEP := 0.15     # ..and its outer row this far out again (the deck between)
const SCAFFOLD_TUBE := 0.02     # a pole's thickness
const SCAFFOLD_RAIL := 0.16     # the guard rail over the top deck
const STONE := Color("#9b958a")
const WOOD := BuildingSpec.WOOD
const DARK := Color("#3b2a20")
const GOLD := Color("#e2b23a")   # a crown tower's bands, ball and bell
const IRON := Color("#2e2e2e")   # ..and its rod, a lantern's post
const HAY := BuildingSpec.HAY
const FENCE := Color("#f1ece0")
const RAIL := Color("#a07446")
const GROUNDS := {"dirt": Color("#9a7a52"), "straw": Color("#d9bf6a"), "grass": Color("#79a845"),
	"mud": Color("#6e5236")}


## (the description and the ground a building takes: BuildingSpec, which the farm uses without the builders)
static var _yards := {}   # "id|footprint|level" -> the yard's parts (yard_parts)


static func spec(id: String, level := 1) -> Dictionary:
	return BuildingSpec.spec(id, level)


static func sizes_of(id: String) -> Array:
	return BuildingSpec.sizes_of(id)


## `fill` is how full a crafting building is of finished things, 0 to BuildingDress.FULL: its storage parts
## (features marked `"part": "storage"`) show it. Its animated parts (`"part": "animated"`) move only while
## it is `active`. Every state is in the one model (parts named as AssetRegistry's states are); `active` and
## `fill` only say which it shows first, and `show_state` changes that without building anything.
static func build(it: Dictionary, fp: Vector2i, level := 1, active := true, broken := false,
		fill := 0) -> Node3D:
	var ctx := _assemble(it, fp, level, active, broken, fill)
	var root: Node3D = ctx["root"]
	if not broken:
		_plan(ctx, it, fp, level)
	# What shows in one state only (BuildingDress.when) is merged, part by part, and kept apart from the rest so
	# it can be switched; the building comes out showing the state asked for.
	for part: String in (ctx.get("states", {}) as Dictionary):
		var loose: Node3D = ctx["states"][part]
		root.remove_child(loose)
		if part.begins_with(AssetRegistry.STATE + "fill"):
			ModelKit.no_shadows(loose)   # (a storage look is small things: one draw, no shadow pass of its own)
		var merged := ModelKit.bake(loose)
		merged.name = part
		merged.set_meta(ModelKit.KEEP, true)
		root.add_child(merged)
	show_state(root, active, fill)
	return SpaceFit.fit_model(root, fp)


## The size after `level` that changes how building `id` looks, or -1 when `level` is its last look.
static func next_size(id: String, level: int) -> int:
	var next := -1
	for size: int in sizes_of(id):
		if size > level and (next < 0 or size < next):
			next = size
	return next


## What the building does not have yet (a rule for every building that grows; our own touch): each shape its
## next size has and this one lacks, gathered into one part that is drawn as a timber frame
## (`when_plan_true`, ModelKit.frame_material), so a building that can still grow shows what it will become.
## Shapes are told apart by where they are and how big: a wall repainted is the same shape, a taller one is
## not. What shows in one state only, and what moves by an effect, is left out. A building whose description
## says `"plan": false` shows none.
static func _plan(ctx: Dictionary, it: Dictionary, fp: Vector2i, level: int) -> void:
	var next := next_size(str(it.get("id", "")), level)
	if next < 0 or not bool((ctx["spec"] as Dictionary).get("plan", true)):
		return
	var have := {}
	for shape: Array in _shapes(ctx["root"], Transform3D.IDENTITY):
		have[_shape_key(shape)] = true
	var ahead: Node3D = _assemble(it, fp, next, false, false, 0)["root"]
	for shape: Array in _shapes(ahead, Transform3D.IDENTITY):
		if have.has(_shape_key(shape)):
			continue
		var from := shape[0] as MeshInstance3D
		var size: Vector3 = ((shape[1] as Transform3D) * from.mesh.get_aabb()).size
		if minf(size.x, minf(size.y, size.z)) < PLAN_LEAST:
			continue   # (the next size's structure, not its every board and batten: owner, 16 Dec, "optimize")
		var mesh := ArrayMesh.new()
		for s in from.mesh.get_surface_count():   # (one vertex layout for all of them: they merge into one draw)
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,
				ModelKit.tint_arrays(from.mesh.surface_get_arrays(s), Color.WHITE))
		var copy := MeshInstance3D.new()
		copy.mesh = mesh
		copy.transform = shape[1]
		copy.material_override = ModelKit.frame_material()
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		BuildingDress.when(ctx, PLAN, true).add_child(copy)
	ahead.free()


## Every solid shape under `node` as [its mesh instance, where it is in the model]: not what shows in one state
## only, nor an effect.
static func _shapes(node: Node, xf: Transform3D) -> Array:
	var out := []
	for child in node.get_children():
		var kind := String(child.name).split("_")[0]
		if not child is Node3D or String(child.name).begins_with(AssetRegistry.STATE) or DecorMotion.EFFECTS.has(kind):
			continue
		var c := child as Node3D
		var cxf := xf * c.transform
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
			out.append([c, cxf])
		out.append_array(_shapes(c, cxf))
	return out


## What tells one shape from another: the box it fills in the model, to PLAN_SNAP.
static func _shape_key(shape: Array) -> String:
	var box: AABB = (shape[1] as Transform3D) * (shape[0] as MeshInstance3D).mesh.get_aabb()
	var grain := Vector3.ONE * PLAN_SNAP
	return "%s|%s" % [box.position.snapped(grain), box.size.snapped(grain)]


## Everything a building is made of at a size, loose under a new node (`root` in what it returns, the build's
## own notes with it): `build` merges it and fits it to its plot.
static func _assemble(it: Dictionary, fp: Vector2i, level: int, active: bool, broken: bool, fill: int) -> Dictionary:
	var root := Node3D.new()
	var s := spec(str(it.get("id", "")), level)
	var fw := float(fp.x)
	var fd := float(fp.y)
	var body: Dictionary = s["body"]
	var bw := float(body.get("w", 0.7)) * fw
	var bd := float(body.get("d", 0.66)) * fd
	var bh := float(body.get("h", 0.85))
	var at: Array = body.get("at", [0.5, 0.42])
	var centre := Vector3(float(at[0]) * fw, 0.0, float(at[1]) * fd)
	var lift := 0.0
	for f: Dictionary in s.get("features", []):
		if f.get("type") == "stilts":
			lift = float(f.get("h", 0.2))
	# (a level's spec can repaint the walls; the Barn is red from its first level, owner, 2 Dec: its look
	# "completely changed" at the top)
	var wall_col := Color.html(str(s.get("color", it.get("color", "#c0392b"))))
	if broken:   # (the same barn, its paint gone pale: it is the red Barn again once mended)
		wall_col = wall_col.lerp(FADED, FADE)
	if not s.has("trim") and wall_col.s < PALE_WALL.x and wall_col.v > PALE_WALL.y:
		# Pale walls with pale trim read as a blank box: their frame (corner boards, frieze, window frames) takes
		# the roof's colour, so it is seen holding the building up.
		var roof_given := str((s.get("roof", {}) as Dictionary).get("color", ""))
		if roof_given != "":
			s["trim"] = "#" + Color.html(roof_given).darkened(TRIM_DARKER).to_html(false)
	var ctx := {"root": root, "fw": fw, "fd": fd, "centre": centre, "bw": bw, "bd": bd, "bh": bh, "lift": lift,
		"wall": wall_col, "spec": s, "it": it, "active": active, "fill": fill,
		"harvesting": str(it.get("type", "")) == HARVESTING, "level": level, "yard": []}
	# Yards go down first (they're on the ground, under everything).
	for f: Dictionary in s.get("features", []):
		if f.get("type") == "yard":
			_yard(ctx, f)
	# A maxed building (it wears a crown) has its roofs edged in gold.
	for f: Dictionary in s.get("features", []):
		if f.get("type") == "crown":
			ModelKit.roof_trim = BuildingDress.GOLD
	if bw > 0.0 and bh > 0.0:
		if str(body.get("shape", "block")) == "tower":
			_tower(ctx)
		else:
			_body(ctx)
	for f: Dictionary in s.get("features", []):
		if f.get("type") != "yard":
			_feature(ctx, f)
	ModelKit.roof_trim = ModelKit.RAKE_COLOUR
	if broken and ctx.has("lo"):
		_broken(ctx)
	FarmParts.stand(root, ctx["yard"])
	if str(it.get("kind", "")) == "crafting" or str(it.get("type", "")) == STORING:
		# Nobody goes in and out of a crafting building or a store: its door is part of the walls, not a thing
		# on hinges (a Garage's shutter does roll up: it stays a part).
		for c in root.get_children():
			if c.has_meta(DOOR) and not c.has_meta(SLIDE):
				c.remove_meta(DOOR)
				c.remove_meta(ModelKit.KEEP)
	return ctx


## The parts of the farm's own that stand in this building's yard at `level` (its fence's spans, its hay bale, its
## lamp posts: FarmParts), each with its place in the model: what the farm draws in batches in place of the
## model's own node of them (FarmParts.YARD). Worked out once for each building and size.
static func yard_parts(it: Dictionary, fp: Vector2i, level: int) -> Array:
	var key := "%s|%d|%d|%d" % [it.get("id", ""), fp.x, fp.y, level]
	if not _yards.has(key):
		var ctx := _assemble(it, fp, level, false, false, 0)
		_yards[key] = ctx["yard"]
		(ctx["root"] as Node3D).free()
	return _yards[key]


## Shows a built building (or a copy of one) at work or not and as full as `fill` (0 to BuildingDress.FULL): its
## animated parts move or stand still, its storage parts show that look. Nothing is built again.
static func show_state(model: Node3D, working: bool, fill := 0) -> void:
	AssetRegistry.apply_state(model, {"working": working, "fill": fill})


## A broken building, half mended (the starter Barn before its repair; owner, 2 Dec: "I really hate how the
## broken barn looks", and picked mid-repair of three): a canvas tarp roped over the hole in the roof, new
## pale boards nailed over some gaps and others still open, a ladder against the side wall, a stack of new
## boards and a can of paint by the front, the doors a little open. It asks to be finished, and is the same
## barn once it is (the bright blue tarp and the hanging board before it read as a fault in the drawing).
static func _broken(ctx: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var lo: Vector3 = ctx["lo"]
	var hi: Vector3 = ctx["hi"]
	var r: Dictionary = (ctx["spec"] as Dictionary)["roof"]
	var kind := str(r.get("type", "gable"))
	var canvas := ModelKit.paint(CANVAS)
	var rope := ModelKit.paint(ROPE)
	var mid := (lo + hi) / 2.0
	if kind in ["gable", "gambrel"] and (ctx["spec"] as Dictionary).get("upper", {}).is_empty():
		var rise := float(r.get("pitch", 0.7)) * minf(hi.x - lo.x, hi.z - lo.z) / 2.0
		for q: Array in ModelKit.roof_slopes(kind, lo, hi, rise, float(r.get("overhang", 0.08))):
			var centre: Vector3 = (q[0] + q[1] + q[2] + q[3]) / 4.0
			if centre.x + centre.z <= mid.x + mid.z:
				continue   # (the far slopes: unseen)
			var out: Vector3 = (q[1] - q[0]).cross(q[3] - q[0]).normalized()
			if out.dot(centre - Vector3(mid.x, hi.y, mid.z)) < 0.0:
				out = -out
			var lift := out * TARP_LIFT
			var a: Vector3 = q[0].lerp(q[1], TARP_FROM) + lift
			var b: Vector3 = q[0].lerp(q[1], TARP_TO) + lift
			var c: Vector3 = q[3].lerp(q[2], TARP_TO) + lift
			var d: Vector3 = q[3].lerp(q[2], TARP_FROM) + lift
			# It hangs a little past the lower of its two ends, as a sheet thrown over a roof does.
			if c.y < b.y:
				c += (c - b) * TARP_HANG
				d += (d - a) * TARP_HANG
			else:
				b += (b - c) * TARP_HANG
				a += (a - d) * TARP_HANG
			ModelKit.faces(root, [[a, b, c, d]], centre - out, canvas)
			for at: float in ROPES_AT:
				var from := a.lerp(d, at)
				var to := b.lerp(c, at)
				var past := (to - from) * ROPE_PAST
				var wide := (d - a).normalized() * ROPE_WIDE
				var proud := out * TARP_LIFT * 0.5
				ModelKit.faces(root, [[from - past - wide + proud, to + past - wide + proud,
					to + past + wide + proud, from - past + wide + proud]], centre - out, rope)
	else:
		var top := float(ctx.get("top", hi.y))
		ModelKit.box(root, Vector3(mid.x - 0.2, top, mid.z - 0.15), Vector3(mid.x + 0.15, top + 0.02, mid.z + 0.2),
			canvas)
	# Boards on the two walls the camera sees (+z front, +x side): new ones nailed on, and gaps still to mend.
	var gap := ModelKit.paint(DARK)
	var fresh := ModelKit.surface(FRESH_WOOD, "boards")
	var h := hi.y - lo.y
	for k in BROKEN_GAPS.size():
		var g: Vector3 = BROKEN_GAPS[k]   # (along the wall, up the wall, length) as shares
		var mat: Material = fresh if k < MENDED else gap
		var proud := 0.012 if k < MENDED else 0.006
		if k % 2 == 0:
			var x := lerpf(lo.x, hi.x, g.x)
			var y := lo.y + h * g.y
			ModelKit.box(root, Vector3(x - g.z * 0.5, y, hi.z), Vector3(x + g.z * 0.5, y + BOARD_GAP, hi.z + proud),
				mat)
		else:
			var z := lerpf(lo.z, hi.z, g.x)
			var y2 := lo.y + h * g.y
			ModelKit.box(root, Vector3(hi.x, y2, z - g.z * 0.5), Vector3(hi.x + proud, y2 + BOARD_GAP, z + g.z * 0.5),
				mat)
	# A ladder against the side wall, up to the eave.
	var ladder := Node3D.new()
	root.add_child(ladder)
	var reach := Vector2(LADDER_OUT, h).length()
	for side: float in [-0.5, 0.5]:
		ModelKit.box(ladder, Vector3(-LADDER_RAIL * 0.5, 0.0, side * LADDER_WIDE - LADDER_RAIL * 0.5),
			Vector3(LADDER_RAIL * 0.5, reach, side * LADDER_WIDE + LADDER_RAIL * 0.5), fresh)
	var up := RUNG_EVERY
	while up < reach - RUNG_EVERY * 0.5:
		ModelKit.box(ladder, Vector3(-LADDER_RAIL * 0.4, up, -LADDER_WIDE * 0.5),
			Vector3(LADDER_RAIL * 0.4, up + LADDER_RAIL, LADDER_WIDE * 0.5), fresh)
		up += RUNG_EVERY
	ladder.position = Vector3(hi.x + LADDER_OUT, lo.y, lerpf(lo.z, hi.z, LADDER_AT))
	ladder.rotation.z = atan2(LADDER_OUT, h)
	# New boards stacked by the front, three and then two, and a can of paint beside them.
	var stack := Vector3(lerpf(lo.x, hi.x, STACK_AT), 0.0, hi.z + STACK_OUT)
	for k in 5:
		var layer := 0 if k < 3 else 1
		var across := (float(k) - 1.0 if layer == 0 else float(k) - 3.5) * (PLANK.z + 0.008)
		var at := stack + Vector3(0.0, layer * (PLANK.y + 0.002), across)
		ModelKit.box(root, at - Vector3(PLANK.x * 0.5, 0.0, PLANK.z * 0.5),
			at + Vector3(PLANK.x * 0.5, PLANK.y, PLANK.z * 0.5), fresh)
	ModelKit.cylinder(root, stack + Vector3(PLANK.x * 0.5 + 0.07, 0.0, 0.0), 0.035, 0.07, ModelKit.paint(PAINT_CAN))
	# The doors stand a little open.
	for hinge in root.get_children():
		if hinge is Node3D and hinge.has_meta(DOOR):
			(hinge as Node3D).rotation.y = float(hinge.get_meta(DOOR)) * DOOR_AJAR


## A building going up (FarmVille's frame), at `progress` 0..1, the share of its materials put in. It
## builds up as they arrive, in the order a real one would: stakes and string over bare earth, the stone
## footing laid side by side, a plank floor and the timber posts, beams across the top, walls (its own
## kind) rising inside scaffolding, the roof's rafters, then its boards. The pile of materials beside it
## shrinks as they're used. Its size is the finished building's, so it ends where the building begins.
static func build_site(it: Dictionary, fp: Vector2i, progress: float, level := 1) -> Node3D:
	var root := Node3D.new()
	var s := spec(str(it.get("id", "")), level)
	var body: Dictionary = s["body"]
	var fw := float(fp.x)
	var fd := float(fp.y)
	var bw := maxf(float(body.get("w", 0.7)), 0.5) * fw
	var bd := maxf(float(body.get("d", 0.66)), 0.5) * fd
	var bh := maxf(float(body.get("h", 0.85)), 0.6)
	var at: Array = body.get("at", [0.5, 0.42])
	var c := Vector3(float(at[0]) * fw, 0, float(at[1]) * fd)
	var lo := Vector3(c.x - bw / 2.0, 0, c.z - bd / 2.0)
	var hi := Vector3(c.x + bw / 2.0, bh, c.z + bd / 2.0)
	var p := clampf(progress, 0.0, 1.0)
	var timber := ModelKit.surface(Color("#c79a62"), "boards", 0.3)
	# Bare, trodden earth over the site.
	ModelKit.box(root, Vector3(lo.x - 0.18, 0, lo.z - 0.18), Vector3(hi.x + 0.18, 0.01, hi.z + 0.18),
		ModelKit.surface(GROUNDS["dirt"], "plaster", 0.0), false)
	if p < SITE_FOOTING:
		_stakes(root, lo, hi)
	# The footing, a side at a time.
	var footing := _stage(p, SITE_FOOTING, SITE_FLOOR)
	if footing > 0.0:
		var sides := [[Vector3(lo.x, 0, lo.z), Vector3(hi.x, 0, lo.z)], [Vector3(hi.x, 0, lo.z), Vector3(hi.x, 0,
			hi.z)],
			[Vector3(hi.x, 0, hi.z), Vector3(lo.x, 0, hi.z)], [Vector3(lo.x, 0, hi.z), Vector3(lo.x, 0, lo.z)]]
		for k in 4:
			var share := clampf(footing * 4.0 - k, 0.0, 1.0)
			if share <= 0.0:
				break
			var a: Vector3 = sides[k][0]
			var b: Vector3 = a.lerp(sides[k][1], share)
			ModelKit.box(root, Vector3(minf(a.x, b.x), 0, minf(a.z, b.z)) - Vector3(0.05, 0, 0.05),
				Vector3(maxf(a.x, b.x), PLINTH, maxf(a.z, b.z)) + Vector3(0.05, 0, 0.05), ModelKit.surface(STONE,
					"stone", 0.3))
	if p >= SITE_FLOOR:
		ModelKit.box(root, Vector3(lo.x, PLINTH * 0.5, lo.z), Vector3(hi.x, PLINTH + 0.01, hi.z), timber)
		_posts(root, lo, hi, timber)
	if p >= SITE_BEAMS:
		for y: float in [bh * 0.5, bh]:
			_rail(root, Vector3(lo.x, 0, lo.z), Vector3(hi.x, 0, lo.z), y, timber)
			_rail(root, Vector3(lo.x, 0, hi.z), Vector3(hi.x, 0, hi.z), y, timber)
			_rail(root, Vector3(lo.x, 0, lo.z), Vector3(lo.x, 0, hi.z), y, timber)
			_rail(root, Vector3(hi.x, 0, lo.z), Vector3(hi.x, 0, hi.z), y, timber)
	# The walls, rising inside the frame: thin panels of the building's own walls, open at the top.
	var rising := _stage(p, SITE_WALLS, SITE_RAFTERS)
	var wall_top := PLINTH
	if rising > 0.0:
		wall_top = lerpf(PLINTH + 0.1, bh, rising)
		var wall := ModelKit.surface(Color.html(str(it.get("color", "#c0392b"))), str(body.get("walls", "boards")))
		var t := 0.03 * BuildingSpec.look_of("trim")
		ModelKit.box(root, Vector3(lo.x, PLINTH, lo.z), Vector3(hi.x, wall_top, lo.z + t), wall)
		ModelKit.box(root, Vector3(lo.x, PLINTH, hi.z - t), Vector3(hi.x, wall_top, hi.z), wall)
		ModelKit.box(root, Vector3(lo.x, PLINTH, lo.z), Vector3(lo.x + t, wall_top, hi.z), wall)
		ModelKit.box(root, Vector3(hi.x - t, PLINTH, lo.z), Vector3(hi.x, wall_top, hi.z), wall)
	if p >= SITE_FLOOR:
		_scaffold(root, lo, hi, minf(wall_top + 0.12, bh + 0.05), timber)
	# The roof: rafters across the ridge, then boards over them.
	var r: Dictionary = s["roof"]
	var span := minf(bw, bd)
	var rise := float(r.get("pitch", 0.7)) * span / 2.0
	var rafters := _stage(p, SITE_RAFTERS, SITE_BOARDS)
	if rafters > 0.0 and str(r.get("type", "gable")) != "none":
		_rafters(root, lo, hi, rise, rafters, timber)
	if p >= SITE_BOARDS and str(r.get("type", "gable")) != "none":
		ModelKit.roof(root, "gable", lo, hi, rise, 0.06, ModelKit.surface(Color("#d8b483"), "boards", 0.0), timber)
	_materials_pile(root, Vector3(minf(hi.x + 0.3, fw - 0.2), 0, minf(c.z + 0.1, fd - 0.3)), 1.0 - p, timber)
	return SpaceFit.fit_model(root, fp)   # (a site keeps the tile border too: neighbours never touch)



## How far into a stage the site is, 0..1, for a stage running from `start` to `end` of the progress.
static func _stage(p: float, start: float, end: float) -> float:
	return clampf((p - start) / (end - start), 0.0, 1.0)


## Stakes at the corners and string between them: where it will stand.
static func _stakes(root: Node3D, lo: Vector3, hi: Vector3) -> void:
	var wood := ModelKit.paint(Color("#b98a55"))
	var string := ModelKit.paint(Color("#f1ece0"))
	var corners := [Vector3(lo.x, 0, lo.z), Vector3(hi.x, 0, lo.z), Vector3(hi.x, 0, hi.z), Vector3(lo.x, 0, hi.z)]
	for k in 4:
		var a: Vector3 = corners[k]
		ModelKit.box(root, a - Vector3(0.015, 0, 0.015), a + Vector3(0.015, 0.16, 0.015), wood)
		var b: Vector3 = corners[(k + 1) % 4]
		ModelKit.box(root, Vector3(minf(a.x, b.x), 0.12, minf(a.z, b.z)) - Vector3(0.004, 0, 0.004),
			Vector3(maxf(a.x, b.x), 0.128, maxf(a.z, b.z)) + Vector3(0.004, 0, 0.004), string)


## The frame's posts: at the corners and along the walls, full height.
static func _posts(root: Node3D, lo: Vector3, hi: Vector3, timber: Material) -> void:
	var nx := maxi(2, int(ceil((hi.x - lo.x) / 0.45)) + 1)
	var nz := maxi(2, int(ceil((hi.z - lo.z) / 0.45)) + 1)
	for i in nx:
		for j in nz:
			if i != 0 and i != nx - 1 and j != 0 and j != nz - 1:
				continue
			var p := Vector3(lerpf(lo.x, hi.x, i / (nx - 1.0)), PLINTH, lerpf(lo.z, hi.z, j / (nz - 1.0)))
			ModelKit.box(root, p - Vector3(0.03, 0, 0.03), Vector3(p.x + 0.03, hi.y, p.z + 0.03), timber)


## Scaffolding on the two sides the camera sees, as builders put it up (owner, 9 Dec: "more realistic"): two rows
## of steel poles on base plates, a tube along each row at every lift, a plank deck between the rows, cross
## braces bay by bay, a guard rail over the top deck, and a ladder leant against it.
static func _scaffold(root: Node3D, lo: Vector3, hi: Vector3, up_to: float, timber: Material) -> void:
	var steel := ModelKit.paint(Color("#8d949a"), 0.5)
	var deck := ModelKit.surface(Color("#b98f5c"), "boards", 0.0)
	var top := maxf(SCAFFOLD_LIFT, floorf(up_to / SCAFFOLD_LIFT + 0.001) * SCAFFOLD_LIFT)   # (the top deck)
	var near := SCAFFOLD_IN
	var far := SCAFFOLD_IN + SCAFFOLD_DEEP
	# (each side: where it starts, the way along it, the way out from the wall, its length)
	var sides := [[Vector3(hi.x, 0, lo.z), Vector3(0, 0, 1), Vector3(1, 0, 0), hi.z - lo.z + far],
		[Vector3(lo.x, 0, hi.z), Vector3(1, 0, 0), Vector3(0, 0, 1), hi.x - lo.x + far]]
	for side: Array in sides:
		var from: Vector3 = side[0]
		var along: Vector3 = side[1]
		var out: Vector3 = side[2]
		var length: float = side[3]
		var bays := maxi(2, int(ceil(length / SCAFFOLD_BAY)))
		for k in bays + 1:
			var foot := from + along * (length * k / bays)
			for d: float in [near, far]:
				var at := foot + out * d
				ModelKit.box(root, at - Vector3(0.03, 0, 0.03), at + Vector3(0.03, 0.012, 0.03), steel)
				_beam(root, at, at + Vector3(0, top + SCAFFOLD_RAIL + 0.04, 0), SCAFFOLD_TUBE, steel)
			if k == bays:
				break
			var next := from + along * (length * (k + 1) / bays)
			var lifts := int(round(top / SCAFFOLD_LIFT))
			for n in lifts:   # (a brace a bay a lift on the outer row, leaning one way then the other)
				var lean := (k + n) % 2 == 0
				var low := (foot if lean else next) + out * far + Vector3(0, n * SCAFFOLD_LIFT + 0.03, 0)
				var high := (next if lean else foot) + out * far + Vector3(0, (n + 1) * SCAFFOLD_LIFT - 0.03, 0)
				_beam(root, low, high, SCAFFOLD_TUBE * 0.8, steel)
		var end := from + along * length
		var y := SCAFFOLD_LIFT
		while y <= top + 0.001:
			for d: float in [near, far]:
				_beam(root, from + out * d + Vector3(0, y - 0.02, 0), end + out * d + Vector3(0, y - 0.02, 0),
					SCAFFOLD_TUBE, steel)
			var a := from + out * (near + 0.01) + Vector3(0, y, 0)
			var b := end + out * (far - 0.01) + Vector3(0, y + 0.02, 0)
			ModelKit.box(root, Vector3(minf(a.x, b.x), a.y, minf(a.z, b.z)), Vector3(maxf(a.x, b.x), b.y,
				maxf(a.z, b.z)), deck)
			y += SCAFFOLD_LIFT
		for rail: float in [SCAFFOLD_RAIL * 0.5, SCAFFOLD_RAIL]:   # (the guard rail over the top deck, outside)
			_beam(root, from + out * far + Vector3(0, top + rail, 0), end + out * far + Vector3(0, top + rail, 0),
				SCAFFOLD_TUBE, steel)
	# A ladder leant against the front scaffold, up to its top deck.
	var lx := lo.x + 0.18
	var z := hi.z + far
	var foot_out := top * 0.3
	for side: float in [-0.06, 0.06]:
		_beam(root, Vector3(lx + side, 0, z + foot_out), Vector3(lx + side, top + 0.1, z + 0.02), 0.018, timber)
	var rungs := maxi(2, int(top / 0.09))
	for k in range(1, rungs + 1):
		var t := float(k) / (rungs + 1)
		var at := Vector3(lx, 0, z + foot_out).lerp(Vector3(lx, top + 0.1, z + 0.02), t)
		_beam(root, at - Vector3(0.06, 0, 0), at + Vector3(0.06, 0, 0), 0.014, timber)


## Rafters: A-frames across the ridge, put up one after another along it (`share` of them so far), and the
## ridge beam once the first two stand.
static func _rafters(root: Node3D, lo: Vector3, hi: Vector3, rise: float, share: float, timber: Material) -> void:
	var along_x := (hi.x - lo.x) >= (hi.z - lo.z)
	var u0 := lo.x if along_x else lo.z
	var u1 := hi.x if along_x else hi.z
	var v0 := lo.z if along_x else lo.x
	var v1 := hi.z if along_x else hi.x
	var vm := (v0 + v1) / 2.0
	var y := hi.y
	var count := maxi(3, int(ceil((u1 - u0) / 0.22)) + 1)
	var up := int(ceil(count * share))
	for k in up:
		var u := lerpf(u0, u1, k / (count - 1.0))
		for v: float in [v0, v1]:
			var a := Vector3(u, y, v) if along_x else Vector3(v, y, u)
			var b := Vector3(u, y + rise, vm) if along_x else Vector3(vm, y + rise, u)
			_beam(root, a, b, 0.03, timber)
	if up >= 2:
		var a := Vector3(u0, y + rise, vm) if along_x else Vector3(vm, y + rise, u0)
		var u_end := lerpf(u0, u1, (up - 1) / (count - 1.0))
		var b := Vector3(u_end, y + rise, vm) if along_x else Vector3(vm, y + rise, u_end)
		_beam(root, a, b, 0.035, timber)


## A square timber from `a` to `b`.
static func _beam(root: Node3D, a: Vector3, b: Vector3, t: float, mat: Material) -> void:
	var length := a.distance_to(b)
	if length < 0.001:
		return
	var mi := ModelKit.box(root, Vector3(-t / 2.0, -t / 2.0, -length / 2.0), Vector3(t / 2.0, t / 2.0, length / 2.0),
		mat)
	var dir := (b - a) / length
	var up := Vector3.UP if absf(dir.y) < 0.99 else Vector3.FORWARD
	mi.transform = Transform3D(Basis.looking_at(dir, up), (a + b) / 2.0)


## The materials still to go in: stacked boards, a pallet of bricks, a keg of nails; less as `left` falls.
static func _materials_pile(root: Node3D, at: Vector3, left: float, timber: Material) -> void:
	if left <= 0.02:
		return
	var boards := maxi(1, int(ceil(left * 6.0)))
	for k in boards:
		var y := k * 0.03
		ModelKit.box(root, at + Vector3(-0.12, y, -0.22), at + Vector3(0.12, y + 0.026, 0.22), timber)
	var bricks := maxi(1, int(ceil(left * 3.0)))
	var b := at + Vector3(0.0, 0, 0.42)
	ModelKit.box(root, b + Vector3(-0.12, 0, -0.1), b + Vector3(0.12, 0.03, 0.1), ModelKit.paint(WOOD))
	ModelKit.box(root, b + Vector3(-0.1, 0.03, -0.08), b + Vector3(0.1, 0.03 + bricks * 0.04, 0.08),
		ModelKit.surface(Color("#b4553c"), "stone", 0.0))
	if left > 0.4:
		ModelKit.cylinder(root, at + Vector3(0.0, 0, -0.38), 0.06, 0.12, ModelKit.surface(Color("#7c4a2a"), "boards",
			0.2))


# ---------------------------------------------------------------- the main block


static func _body(ctx: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var s: Dictionary = ctx["spec"]
	var c: Vector3 = ctx["centre"]
	var bw: float = ctx["bw"]
	var bd: float = ctx["bd"]
	var bh: float = ctx["bh"]
	var lift: float = ctx["lift"]
	var lo := Vector3(c.x - bw / 2.0, lift, c.z - bd / 2.0)
	var hi := Vector3(c.x + bw / 2.0, lift + bh, c.z + bd / 2.0)
	var walls := str((s["body"] as Dictionary).get("walls", "boards"))
	var trim := Color.html(str(s.get("trim", "#f3eee2")))
	if lift <= 0.0:
		# A stone footing, battered: a broad low course, and the footing proper on it, wider than the walls. The
		# building stands on something.
		ModelKit.box(root, lo - Vector3(FOOT_OUT, 0, FOOT_OUT), Vector3(hi.x + FOOT_OUT, PLINTH * 0.42,
			hi.z + FOOT_OUT),
			ModelKit.surface(STONE.darkened(0.12), "stone", 0.35))
		# (and under both, the earth dug out for it and banked back against the stone: it is built into the
		# farm's soil, not set down on the grass)
		var bank := FOOT_OUT * BANK_OUT
		ModelKit.box(root, Vector3(maxf(lo.x - bank, 0.01), 0, maxf(lo.z - bank, 0.01)), Vector3(minf(hi.x + bank,
			float(ctx["fw"]) - 0.01), BANK_HIGH, minf(hi.z + bank, float(ctx["fd"]) - 0.01)), ModelKit.paint(EARTH),
			false)
		ModelKit.box(root, lo - Vector3(0.045, 0, 0.045), Vector3(hi.x + 0.045, PLINTH, hi.z + 0.045),
			ModelKit.surface(STONE, "stone", 0.3))
	var wall_mat := ModelKit.surface(ctx["wall"], walls)
	if TimberKit.covers(s):
		ModelKit.plain_box(root, Vector3(lo.x, maxf(lo.y, PLINTH * 0.5), lo.z), hi, wall_mat)
	else:
		ModelKit.box(root, Vector3(lo.x, maxf(lo.y, PLINTH * 0.5), lo.z), hi, wall_mat)
	# White corner boards.
	var t := 0.035 * BuildingSpec.look_of("trim")
	for corner: Vector2 in [Vector2(lo.x, lo.z), Vector2(hi.x, lo.z), Vector2(hi.x, hi.z), Vector2(lo.x, hi.z)]:
		ModelKit.box(root, Vector3(corner.x - t, lo.y, corner.y - t), Vector3(corner.x + t, hi.y, corner.y + t),
			ModelKit.paint(trim))
	# A frieze board round the top of the walls, and the shadow the eaves throw under it.
	ModelKit.box(root, Vector3(lo.x - 0.014, hi.y - FRIEZE, lo.z - 0.014), Vector3(hi.x + 0.014, hi.y, hi.z + 0.014),
		ModelKit.paint(trim))
	ModelKit.box(root, Vector3(lo.x - 0.006, hi.y - FRIEZE - 0.03, lo.z - 0.006), Vector3(hi.x + 0.006, hi.y - FRIEZE,
		hi.z + 0.006), ModelKit.paint((ctx["wall"] as Color).darkened(0.42)), false)
	if TimberKit.on(s):
		TimberKit.walls(root, s, lo, hi, hi.y - FRIEZE, ctx["wall"], trim, bw)
	# Roof.
	var r: Dictionary = s["roof"]
	var kind := str(r.get("type", "gable"))
	var top := hi.y
	var upper: Dictionary = s.get("upper", {})
	if not upper.is_empty():
		top = _upper_storey(ctx, lo, hi, wall_mat, trim, upper)
	elif kind != "none":
		var span := minf(bw, bd)
		var rise := float(r.get("pitch", 0.7)) * span / 2.0
		var roof_mat := ModelKit.surface(Color.html(str(r.get("color", "#8e3b2c"))), str(r.get("style", "shingles")),
			0.0)
		top = ModelKit.roof(root, kind, lo, hi, rise, float(r.get("overhang", 0.1)), roof_mat, wall_mat)
		if TimberKit.on(s):
			TimberKit.rafters(root, kind, lo, hi, rise, float(r.get("overhang", 0.1)))
			if str(r.get("style", "")) == "planks":
				TimberKit.roof_boards(root, kind, lo, hi, rise, float(r.get("overhang", 0.1)),
					Color.html(str(r.get("color", "#8e3b2c"))))
	ctx["top"] = top
	ctx["lo"] = lo
	ctx["hi"] = hi
	_door(ctx, trim)
	_windows(ctx, int(s.get("windows", 2)), trim, int(s.get("window_rows", 1)))
	_settle(ctx)


## A round tower instead of a block (a windmill): BuildingDress builds it, and its door hangs in the flat case
## at its foot.
static func _tower(ctx: Dictionary) -> void:
	var case := BuildingDress.tower(ctx)
	var at_door := ctx.duplicate()
	at_door["lo"] = case[0]
	at_door["hi"] = case[1]
	_door(at_door, Color.html(str((ctx["spec"] as Dictionary).get("trim", "#f3eee2"))))
	_settle(ctx)


## What every body ends with: where its windows are, the light it spills at night, and the ground it stands on.
static func _settle(ctx: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var marker := Node3D.new()   # (read by BuildingFill, which puts animals' heads in them when the home is full)
	marker.set_meta(ModelKit.KEEP, true)
	marker.set_meta(WINDOWS, ctx.get("window_at", []))
	root.add_child(marker)
	_light_spill(ctx)
	BuildingDress.ground(ctx)


## A second storey (the top size of a big building): the ground floor under a low pent roof that runs all
## round it, and a smaller upper floor set back on top of it, with its own walls, windows and roof. The
## `upper` description (data/building_models.json) gives w and d as shares of the ground floor, h, windows,
## and optionally its own roof, walls and colour, and an `upper` of its own (a third storey, the same
## way). Returns the top of the whole building; the upper floor's
## corners go in ctx as upper_lo and upper_hi (balconies and hoists hang on them).
static func _upper_storey(ctx: Dictionary, lo: Vector3, hi: Vector3, wall_mat: Material, trim: Color,
		upper: Dictionary) -> float:
	var root: Node3D = ctx["root"]
	var s: Dictionary = ctx["spec"]
	var r: Dictionary = s["roof"]
	var roof_col := Color.html(str(r.get("color", "#8e3b2c")))
	var roof_mat := ModelKit.surface(roof_col, str(r.get("style", "shingles")), 0.0)
	var bw: float = ctx["bw"]
	var bd: float = ctx["bd"]
	# The ground floor's own roof: low, all round, as a skirt under the upper floor (none under a barn's loft,
	# whose walls simply go on up: `"skirt": false`).
	if bool(upper.get("skirt", true)):
		ModelKit.roof(root, "hip", lo, hi, SKIRT_PITCH * minf(bw, bd) / 2.0, SKIRT_OVER, roof_mat, wall_mat)
	var c: Vector3 = ctx["centre"]
	var uw := bw * float(upper.get("w", 0.8))
	var ud := bd * float(upper.get("d", 0.86))
	var uh := float(upper.get("h", 0.7))
	var shift := float(upper.get("back", 0.0))
	var ulo := Vector3(c.x - uw / 2.0, hi.y, c.z - ud / 2.0 - shift)
	var uhi := Vector3(c.x + uw / 2.0, hi.y + uh, c.z + ud / 2.0 - shift)
	var own_wall := wall_mat
	if upper.has("walls") or upper.has("color"):
		own_wall = ModelKit.surface(Color.html(str(upper.get("color", "#" + (ctx["wall"] as Color).to_html(false)))),
			str(upper.get("walls", (s["body"] as Dictionary).get("walls", "boards"))))
	if TimberKit.on(s) and str(upper.get("walls", (s["body"] as Dictionary).get("walls", "boards"))) in TimberKit.WOODEN:
		ModelKit.plain_box(root, ulo, uhi, own_wall)
	else:
		ModelKit.box(root, ulo, uhi, own_wall)
	# A trim band where the storeys meet, and white corner boards up the upper floor.
	ModelKit.box(root, ulo - Vector3(0.02, 0, 0.02), Vector3(uhi.x + 0.02, ulo.y + 0.04, uhi.z + 0.02),
		ModelKit.paint(trim))
	var t := 0.03
	for corner: Vector2 in [Vector2(ulo.x, ulo.z), Vector2(uhi.x, ulo.z), Vector2(uhi.x, uhi.z), Vector2(ulo.x,
		uhi.z)]:
		ModelKit.box(root, Vector3(corner.x - t, ulo.y, corner.y - t), Vector3(corner.x + t, uhi.y, corner.y + t),
			ModelKit.paint(trim))
	var up_roof: Dictionary = upper.get("roof", {})
	var kind := str(up_roof.get("type", r.get("type", "gable")))
	var top := uhi.y
	if upper.has("upper"):
		# A third storey stands on the second as the second does on the first (a goat tower, a barn's high
		# monitor roof): the grandest size of a home goes up, its plot being what it is.
		var above := ctx.duplicate()
		above["bw"] = uw
		above["bd"] = ud
		above["centre"] = Vector3(c.x, 0, c.z - shift)
		top = _upper_storey(above, ulo, uhi, own_wall, trim, upper["upper"])
	elif kind != "none":
		var pitch := float(up_roof.get("pitch", r.get("pitch", 0.7)))
		var mat := roof_mat
		if up_roof.has("color"):
			mat = ModelKit.surface(Color.html(str(up_roof["color"])), str(r.get("style", "shingles")), 0.0)
		top = ModelKit.roof(root, kind, ulo, uhi, pitch * minf(uw, ud) / 2.0, float(r.get("overhang", 0.08)), mat,
			own_wall)
		if TimberKit.on(s):
			TimberKit.rafters(root, kind, ulo, uhi, pitch * minf(uw, ud) / 2.0, float(r.get("overhang", 0.08)))
			if str(r.get("style", "")) == "planks":
				TimberKit.roof_boards(root, kind, ulo, uhi, pitch * minf(uw, ud) / 2.0, float(r.get("overhang", 0.08)),
					Color.html(str(up_roof.get("color", r.get("color", "#8e3b2c")))))
	if TimberKit.on(s):
		var loft := (s.get("features", []) as Array).any(func(f: Dictionary) -> bool: return f.get("type") == "loft_door")
		TimberKit.walls(root, {"windows": int(upper.get("windows", 2)), "door": {"style": "barn" if loft else "none",
			"w": LOFT_OPENING * 0.7 / uw}}, ulo, uhi, uhi.y, (ctx["wall"] as Color), trim, uw)
	ctx["upper_lo"] = ulo
	ctx["upper_hi"] = uhi
	var sub := ctx.duplicate()
	sub["lo"] = ulo
	sub["hi"] = uhi
	_windows(sub, int(upper.get("windows", 2)), trim, 1)
	return top


## At night a building's windows and door throw warm light on the ground in front of them and beside them.
static func _light_spill(ctx: Dictionary) -> void:
	var lo: Vector3 = ctx["lo"]
	var hi: Vector3 = ctx["hi"]
	var root: Node3D = ctx["root"]
	var door: Dictionary = (ctx["spec"] as Dictionary).get("door", {})
	var reach_z := minf(SPILL_REACH, float(ctx["fd"]) - hi.z + 0.05)   # never off the footprint
	var reach_x := minf(SPILL_REACH, float(ctx["fw"]) - hi.x + 0.05)
	var pools: Array = []   # (one at the door, one under the windows: drawn together)
	if str(door.get("style", "barn")) != "none" and reach_z > 0.1:
		pools.append([Vector3((lo.x + hi.x) / 2.0, 0, hi.z - 0.05 + reach_z / 2.0), Vector2((hi.x - lo.x) * 0.9, reach_z)])
	if int((ctx["spec"] as Dictionary).get("windows", 2)) > 0 and reach_x > 0.1:
		pools.append([Vector3(hi.x - 0.05 + reach_x / 2.0, 0, (lo.z + hi.z) / 2.0), Vector2(reach_x,
			(hi.z - lo.z) * 0.9)])
	if not pools.is_empty():
		ModelKit.glow_pools(root, pools)


## The door, on the front (the +z face, toward the camera's left).
static func _door(ctx: Dictionary, trim: Color) -> void:
	var d: Dictionary = (ctx["spec"] as Dictionary)["door"]
	var style := str(d.get("style", "barn"))
	if style == "none":
		return
	var root: Node3D = ctx["root"]
	var lo: Vector3 = ctx["lo"]
	var hi: Vector3 = ctx["hi"]
	var bw: float = ctx["bw"]
	var w := float(d.get("w", 0.28)) * bw / 0.7
	# A barn's big doors grow with its walls (up to half again); a house door stays a house door.
	var h := float(d["tall"]) if d.has("tall") else float(d.get("h", 0.55)) * (clampf((hi.y - lo.y) / DOOR_WALL, 1.0,
		1.5) if style == "barn" else 1.0)
	if style == "barn":
		h = minf(h, hi.y - lo.y - DOOR_HEAD)
	var x := (lo.x + hi.x) / 2.0
	var z := hi.z
	var y0 := lo.y + (PLINTH if lo.y <= 0.0 else 0.0)
	# A dark doorway behind the door itself, which hangs on hinges (kept whole when the building is baked)
	# so it can swing open when you collect.
	if style != "mesh":
		ModelKit.box(root, Vector3(x - w / 2, y0, z), Vector3(x + w / 2, y0 + h, z + 0.004), ModelKit.paint(DARK))
	match style:
		"barn":
			for side: float in [-1.0, 1.0]:
				# Each half hinges at its outer edge and swings out toward you.
				var leaf := _hinge(root, Vector3(x + side * w / 2.0, y0, z), side)
				var cx := x + side * w / 4.0
				ModelKit.box(leaf, Vector3(cx - w / 4.0, y0, z + 0.004), Vector3(cx + w / 4.0, y0 + h, z + 0.029),
					# (painted like its braces: a leaf is one draw)
					ModelKit.paint((ctx["wall"] as Color).darkened(0.25)))
				# The white X-braces of a barn door.
				var brace := ModelKit.paint(trim)
				ModelKit.box(leaf, Vector3(cx - w / 4.0, y0, z + 0.029), Vector3(cx + w / 4.0, y0 + 0.04, z + 0.044),
					brace)
				ModelKit.box(leaf, Vector3(cx - w / 4.0, y0 + h - 0.04, z + 0.029),
					Vector3(cx + w / 4.0, y0 + h, z + 0.044), brace)
				var diag := ModelKit.box(leaf, Vector3(cx - 0.02, y0, z + 0.029), Vector3(cx + 0.02, y0 + h * 1.05,
					z + 0.044),
					brace)
				if diag != null:
					diag.rotation.z = side * atan2(w / 2.0, h)
			# Its frame: a post each side and a heavy lintel.
			ModelKit.box(root, Vector3(x - w / 2 - 0.06, y0 + h, z), Vector3(x + w / 2 + 0.06, y0 + h + 0.06,
				z + 0.06),
				ModelKit.paint(trim))
			for side: float in [-1.0, 1.0]:
				ModelKit.box(root, Vector3(x + side * (w / 2 + 0.03) - 0.03, y0, z),
					Vector3(x + side * (w / 2 + 0.03) + 0.03,
					y0 + h, z + 0.05), ModelKit.paint(trim))
		"roller":
			var shutter := _hinge(root, Vector3(x, y0, z), 0.0)
			shutter.get_parent().set_meta(SLIDE, h * 0.85)
			ModelKit.box(shutter, Vector3(x - w / 2, y0, z + 0.004), Vector3(x + w / 2, y0 + h, z + 0.024),
				ModelKit.surface(Color("#c9ced2"), "metal"))
		"mesh", "hatch":
			var flap := _hinge(root, Vector3(x - w / 2, y0, z), -1.0)
			ModelKit.box(flap, Vector3(x - w / 2, y0, z + 0.004), Vector3(x + w / 2, y0 + h, z + 0.024),
				ModelKit.paint(DARK)
				if style == "mesh" else ModelKit.surface(WOOD, "boards"))
			ModelKit.box(root, Vector3(x - w / 2 - 0.02, y0 + h, z), Vector3(x + w / 2 + 0.02, y0 + h + 0.03,
				z + 0.04),
				ModelKit.paint(trim))
		_:
			# A painted door in a frame (and, for an arch, a rounded top instead of a lintel).
			if style != "arch":
				ModelKit.box(root, Vector3(x - w / 2 - 0.03, y0 + h, z), Vector3(x + w / 2 + 0.03, y0 + h + 0.03,
					z + 0.02),
					ModelKit.paint(trim))
			for side: float in [-1.0, 1.0]:
				ModelKit.box(root, Vector3(x + side * (w / 2 + 0.015) - 0.015, y0, z),
					Vector3(x + side * (w / 2 + 0.015) + 0.015, y0 + h, z + 0.02), ModelKit.paint(trim))
			var door_col := Color.html(str(d.get("color", "#6b3f26")))
			var door := _hinge(root, Vector3(x - w / 2, y0, z), -1.0)
			ModelKit.box(door, Vector3(x - w / 2, y0, z + 0.006), Vector3(x + w / 2, y0 + h, z + 0.026),
				ModelKit.paint(door_col))
			ModelKit.ball(door, Vector3(x + w / 2 - 0.04, y0 + h * 0.5, z + 0.03), 0.012,
				ModelKit.paint(Color("#d4b04a"), 0.7))
			if style == "arch":
				# Discs centred on the door's top, set back so their lower halves hide behind the door and its
				# posts: what shows is a rounded top in the door's colour inside a ring of trim.
				for disc: Array in [[w / 2.0 + 0.03, z + 0.001, trim], [w / 2.0, z + 0.003, door_col]]:
					var arch := ModelKit.cylinder(root, Vector3.ZERO, disc[0], 0.008, ModelKit.paint(disc[2]))
					arch.rotation.x = PI / 2.0
					arch.position = Vector3(x, y0 + h, disc[1] + 0.004)
	# Two broad steps up to the door.
	if lo.y <= 0.0:
		ModelKit.box(root, Vector3(x - w / 2 - 0.1, 0, z), Vector3(x + w / 2 + 0.1, PLINTH * 0.45, z + 0.2),
			ModelKit.surface(STONE.lightened(0.06), "stone", 0.2))
		ModelKit.box(root, Vector3(x - w / 2 - 0.06, 0, z), Vector3(x + w / 2 + 0.06, PLINTH * 0.9, z + 0.11),
			ModelKit.surface(STONE, "stone", 0.2))



## A hinge for a door at `at` (on its outer edge, at the foot): returns the node to build the door under,
## in the building's own coordinates. `swing` is which way it opens (+1 or -1 turns, 0 for none).
static func _hinge(root: Node3D, at: Vector3, swing: float) -> Node3D:
	var hinge := Node3D.new()
	hinge.position = at
	hinge.set_meta(ModelKit.KEEP, true)
	hinge.set_meta(DOOR, swing)
	root.add_child(hinge)
	var inner := Node3D.new()
	inner.position = -at
	hinge.add_child(inner)
	return inner


## Windows on the side the camera sees (+x): `count` to a row, a row to a floor.
static func _windows(ctx: Dictionary, count: int, trim: Color, rows := 1) -> void:
	if count <= 0:
		return
	var wall_h: float = (ctx["hi"] as Vector3).y - (ctx["lo"] as Vector3).y
	var size := minf(0.2, wall_h * (0.3 if rows == 1 else 0.42 / rows)) * BuildingSpec.look_of("window")
	var cls := str((ctx["spec"] as Dictionary).get("class", ""))
	if cls != "":   # (a building of a class has its class's windows, from the scale bible)
		size = ScaleGuide.bible(cls + "_window")
	size = minf(size, wall_h * 0.5 / rows)   # (big, but inside its wall)
	for row in rows:
		var share := 0.58 if rows == 1 else lerpf(0.32, 0.74, row / (rows - 1.0))
		_window_row(ctx, count, trim, share, size)


static func _window_row(ctx: Dictionary, count: int, trim: Color, share: float, size: float) -> void:
	var root: Node3D = ctx["root"]
	var lo: Vector3 = ctx["lo"]
	var hi: Vector3 = ctx["hi"]
	var y := lo.y + (hi.y - lo.y) * share
	var spots: Array = ctx.get("window_at", [])
	ctx["window_at"] = spots
	for k in count:
		var z := lerpf(lo.z, hi.z, (k + 1.0) / (count + 1.0))
		spots.append({"at": Vector3(hi.x, y, z), "size": size})
		var frame := 0.03 * BuildingSpec.look_of("trim")
		# A thick frame standing proud of the wall, the glass set back in it behind a cross of bars.
		ModelKit.box(root, Vector3(hi.x, y - size / 2 - frame, z - size / 2 - frame),
			Vector3(hi.x + FRAME_OUT, y + size / 2 + frame, z + size / 2 + frame), ModelKit.paint(trim))
		ModelKit.box(root, Vector3(hi.x + FRAME_OUT, y - size / 2, z - size / 2), Vector3(hi.x + FRAME_OUT + 0.004,
			y + size / 2, z + size / 2), ModelKit.glass())
		ModelKit.box(root, Vector3(hi.x + FRAME_OUT, y - 0.011, z - size / 2), Vector3(hi.x + FRAME_OUT + 0.014,
			y + 0.011,
			z + size / 2), ModelKit.paint(trim), false)
		ModelKit.box(root, Vector3(hi.x + FRAME_OUT, y - size / 2, z - 0.011), Vector3(hi.x + FRAME_OUT + 0.014,
			y + size / 2, z + 0.011), ModelKit.paint(trim), false)
		# A header over it and a deep sill under it.
		ModelKit.box(root, Vector3(hi.x, y + size / 2 + frame, z - size / 2 - frame - 0.025),
			Vector3(hi.x + FRAME_OUT + 0.025, y + size / 2 + frame + 0.035,
				z + size / 2 + frame + 0.025), ModelKit.paint(trim))
		ModelKit.box(root, Vector3(hi.x, y - size / 2 - frame - 0.035, z - size / 2 - frame - 0.035),
			Vector3(hi.x + 0.095, y - size / 2 - frame, z + size / 2 + frame + 0.035), ModelKit.paint(trim))
		_dress_window(ctx, Vector3(hi.x, y, z), size, k)


## What a window wears (the building's "dress" in data/building_models.json): shutters at its sides, a box of
## flowers under it, or both; nothing on a plain shed.
static func _dress_window(ctx: Dictionary, at: Vector3, size: float, index: int) -> void:
	var root: Node3D = ctx["root"]
	var spec: Dictionary = ctx["spec"]
	var dress := str(spec.get("dress", "shutters"))
	if dress == "none":
		return
	if dress in ["shutters", "both"]:
		var roof_col := Color.html(str((spec["roof"] as Dictionary).get("color", "#8e3b2c")))
		var shutter := ModelKit.surface(Color.html(str(spec.get("shutter",
			"#" + roof_col.darkened(0.05).to_html(false)))),
			"boards", 0.0)
		for side: float in [-1.0, 1.0]:
			var z0 := at.z + side * (size / 2.0 + 0.03)
			var z1 := z0 + side * size * 0.38
			ModelKit.box(root, Vector3(at.x, at.y - size / 2.0, minf(z0, z1)),
				Vector3(at.x + 0.03, at.y + size / 2.0, maxf(z0, z1)), shutter)
	if dress in ["flower_boxes", "both"]:
		var wood := ModelKit.surface(WOOD, "boards")
		var y := at.y - size / 2.0 - 0.1
		ModelKit.box(root, Vector3(at.x, y, at.z - size / 2.0 - 0.03),
			Vector3(at.x + 0.08, y + 0.05, at.z + size / 2.0 + 0.03), wood)
		var blooms: Array[Color] = [Color("#e8506e"), Color("#f5c518"), Color("#f7f2e8"), Color("#9b7be0")]
		for b in 4:
			var bz := lerpf(at.z - size / 2.0, at.z + size / 2.0, (b + 0.5) / 4.0)
			ModelKit.ball(root, Vector3(at.x + 0.04, y + 0.07, bz), 0.024,
				ModelKit.paint(blooms[(index + b) % blooms.size()]))
			ModelKit.ball(root, Vector3(at.x + 0.04, y + 0.05, bz), 0.02, ModelKit.paint(Color("#4a8f36")))


# ---------------------------------------------------------------- features


static func _feature(ctx: Dictionary, f: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var fw: float = ctx["fw"]
	var fd: float = ctx["fd"]
	var c: Vector3 = ctx["centre"]
	var lo: Vector3 = ctx.get("lo", c)
	var hi: Vector3 = ctx.get("hi", c)
	if BuildingDress.feature(ctx, f):
		return
	match str(f.get("type", "")):
		"stilts":
			_stilts(ctx, Vector2(lo.x, lo.z), Vector2(hi.x, hi.z), float(ctx["lift"]))
		"deck":
			_deck(ctx, f)
		"ramp":
			var ramp := ModelKit.box(
				root,
				Vector3(-0.07, -0.01, 0),
				Vector3(0.07, 0.01, 0.42),
				ModelKit.surface(WOOD, "boards")
			)
			if ramp != null:
				ramp.position = Vector3((lo.x + hi.x) / 2.0, float(ctx["lift"]) / 2.0, hi.z + 0.17 + _deck_depth(ctx))
				ramp.rotation.x = atan2(float(ctx["lift"]), 0.4)
		"nest_boxes":
			for k in 3:
				var z := lerpf(lo.z + 0.08, hi.z - 0.08, k / 2.0)
				ModelKit.box(root, Vector3(hi.x, lo.y + 0.05, z - 0.06), Vector3(hi.x + 0.1, lo.y + 0.17, z + 0.06),
					ModelKit.surface(WOOD, "boards"))
				ModelKit.ball(root, Vector3(hi.x + 0.07, lo.y + 0.19, z), 0.035, ModelKit.paint(Color("#f6ecd2")),
					Vector3(1, 1.25, 1))
		"egg_chutes":
			# Chutes down the side wall to a basket of eggs, one more with every size: the coop's own sign of how
			# big it is (FarmVille's Big Coop had two, its Huge Coop three).
			var chutes := int(f.get("count", 1))
			var from := lo.y + 0.08
			for k in chutes:
				var z := lerpf(lo.z + 0.08, hi.z - 0.08, (k + 0.5) / chutes)
				var chute := ModelKit.box(root, Vector3(-0.04, -0.012, 0.0), Vector3(0.04, 0.012, Vector2(0.26,
					from).length()),
					ModelKit.surface(WOOD, "boards"))
				if chute != null:
					chute.position = Vector3(hi.x, from, z)
					chute.rotation = Vector3(atan2(from, 0.26), PI / 2.0, 0.0)
				ModelKit.box(root, Vector3(hi.x + 0.22, 0.0, z - 0.06), Vector3(hi.x + 0.34, 0.06, z + 0.06),
					ModelKit.paint(HAY))
				for egg in 2:
					ModelKit.ball(root, Vector3(hi.x + 0.26 + 0.05 * egg, 0.08, z - 0.02 + 0.04 * egg), 0.03,
						ModelKit.paint(Color("#f6ecd2")), Vector3(1, 1.25, 1))
		"silo":
			var at: Array = f.get("at", [0.85, 0.2])
			var base := Vector3(float(at[0]) * fw, 0, float(at[1]) * fd)
			var r := float(f.get("r", 0.22))
			var h := float(f.get("h", 1.6))
			# a second or third silo: fewer sides and no chequered band (cheaper)
			var plain := bool(f.get("plain", false))
			var sides := 12 if plain else 20
			ModelKit.cylinder(root, base, r + 0.03, 0.08, ModelKit.surface(STONE, "stone", 0.2), -1.0, sides)
			ModelKit.cylinder(root, base, r, h, ModelKit.surface(Color("#d9dcde"), "metal", 0.35), -1.0, sides)
			for k in 3:
				ModelKit.cylinder(root, base + Vector3(0, h * (0.3 + 0.25 * k), 0), r + 0.008, 0.025,
					ModelKit.paint(Color("#9aa2a8"), 0.5), -1.0, sides)
			# The chequered band near the top: two rows of dark panels round the silo, offset like a chessboard.
			for row in (0 if plain else 2):
				for k in SILO_CHECKS:
					if (k + row) % 2 == 1:
						continue
					var a := TAU * (k + 0.5 * row) / SILO_CHECKS
					var check := ModelKit.box(root, Vector3(-0.05, -0.035, 0.0), Vector3(0.05, 0.035, 0.014),
						ModelKit.paint(Color("#4f565d")))
					check.position = base + Vector3(sin(a) * (r - 0.002), h * 0.78 + row * 0.07 + 0.035,
						cos(a) * (r - 0.002))
					check.rotation.y = a
			if str(f.get("part", "")) != BuildingDress.STORAGE:
				_silo_top(root, f, base, r, h, sides)
				return
			# A storage part: a glass up its side shows the grain in it, and a full one runs over. A look for each.
			var out := Vector3(1, 0, 1).normalized()
			for held in BuildingDress.FILLS:
				var part := BuildingDress.when(ctx, "fill", held)
				BuildingDress.gauge(part, base + out * (r - 0.004) + Vector3(0, h * 0.14, 0), out, h * 0.7, held,
					BuildingDress.GRAIN)
				if held >= BuildingDress.FULL:
					BuildingDress.overflow(part, base, r, h)
				else:
					_silo_top(part, f, base, r, h, sides)
		"loft_door":
			var y := float(ctx.get("hi", c).y) + 0.12
			var x := (lo.x + hi.x) / 2.0
			ModelKit.box(root, Vector3(x - 0.12, y - 0.02, hi.z - 0.05), Vector3(x + 0.12, y + 0.22, hi.z + 0.03),
				ModelKit.paint(Color("#f3eee2")))
			ModelKit.box(
				root,
				Vector3(x - 0.09, y, hi.z + 0.03),
				Vector3(x + 0.09, y + 0.19, hi.z + 0.04),
				ModelKit.paint(DARK)
			)
			ModelKit.box(
				root,
				Vector3(x - 0.02, y + 0.08, hi.z + 0.04),
				Vector3(x + 0.02, y + 0.18, hi.z + 0.08),
				ModelKit.paint(HAY)
			)
			# Straw spilling over the sill.
			ModelKit.ball(root, Vector3(x - 0.04, y - 0.01, hi.z + 0.06), 0.045, ModelKit.paint(HAY), Vector3(1.6,
				0.7, 1))
			ModelKit.ball(root, Vector3(x + 0.05, y - 0.03, hi.z + 0.07), 0.035, ModelKit.paint(HAY.darkened(0.1)),
				Vector3(1.4, 0.8, 1))
		"balcony":
			# A railed deck out from the upper floor's front, on brackets.
			var ulo: Vector3 = ctx.get("upper_lo", lo)
			var uhi: Vector3 = ctx.get("upper_hi", hi)
			var span := (uhi.x - ulo.x) * float(f.get("span", 0.7))
			var x := (ulo.x + uhi.x) / 2.0 + float(f.get("shift", 0.0))
			var y := ulo.y + 0.1
			var out := float(f.get("depth", 0.16))
			var wood := ModelKit.surface(WOOD, "boards")
			var rail := ModelKit.paint(Color("#f3eee2"))
			ModelKit.box(root, Vector3(x - span / 2.0, y, uhi.z), Vector3(x + span / 2.0, y + 0.025, uhi.z + out),
				wood)
			for k in 2:
				var bx := x + (k - 0.5) * span * 0.8
				ModelKit.box(root, Vector3(bx - 0.012, y - 0.09, uhi.z), Vector3(bx + 0.012, y, uhi.z + out * 0.8),
					wood)
			ModelKit.box(root, Vector3(x - span / 2.0, y + 0.12, uhi.z + out - 0.015),
				Vector3(x + span / 2.0, y + 0.135, uhi.z + out), rail)
			ModelKit.box(root, Vector3(x - span / 2.0, y + 0.12, uhi.z), Vector3(x - span / 2.0 + 0.015, y + 0.135,
				uhi.z + out), rail)
			ModelKit.box(root, Vector3(x + span / 2.0 - 0.015, y + 0.12, uhi.z), Vector3(x + span / 2.0, y + 0.135,
				uhi.z + out), rail)
			var posts := 5
			for k in posts:
				var px := lerpf(x - span / 2.0, x + span / 2.0, k / (posts - 1.0))
				ModelKit.box(root, Vector3(px - 0.007, y + 0.025, uhi.z + out - 0.014),
					Vector3(px + 0.007, y + 0.12, uhi.z + out), rail)
		"hoist":
			# A barn's hay hoist: a beam out from under the gable peak, a pulley wheel and a hanging rope.
			var ulo: Vector3 = ctx.get("upper_lo", lo)
			var uhi: Vector3 = ctx.get("upper_hi", hi)
			var x := (ulo.x + uhi.x) / 2.0
			var y := uhi.y + float(f.get("up", 0.12))
			var out := float(f.get("depth", 0.24))
			var wood := ModelKit.paint(WOOD)
			ModelKit.box(root, Vector3(x - 0.015, y, uhi.z - 0.02), Vector3(x + 0.015, y + 0.03, uhi.z + out), wood)
			ModelKit.box(root, Vector3(x - 0.012, y - 0.1, uhi.z + out * 0.15), Vector3(x + 0.012, y,
				uhi.z + out * 0.15 + 0.02),
				wood)
			ModelKit.cylinder(root, Vector3(x - 0.02, y - 0.03, uhi.z + out), 0.03, 0.04,
				ModelKit.paint(Color("#3a3a3a")),
				-1.0, 10).rotation.z = PI / 2.0
			ModelKit.box(root, Vector3(x - 0.004, y - 0.2, uhi.z + out - 0.004), Vector3(x + 0.004, y,
				uhi.z + out + 0.004),
				ModelKit.paint(Color("#c8a96a")))
		"dormers":
			# Small gabled windows poking out of the roof's front slope.
			var ulo: Vector3 = ctx.get("upper_lo", lo)
			var uhi: Vector3 = ctx.get("upper_hi", hi)
			var n := int(f.get("count", 2))
			var trim := Color.html(str((ctx["spec"] as Dictionary).get("trim", "#f3eee2")))
			var rmat := ModelKit.surface(Color.html(str(((ctx["spec"] as Dictionary)["roof"] as Dictionary).get("color",
				"#8e3b2c"))), "shingles", 0.0)
			for k in n:
				var x := lerpf(ulo.x, uhi.x, (k + 1.0) / (n + 1.0))
				var y := uhi.y + float(f.get("up", 0.05))
				var dlo := Vector3(x - 0.075, y, uhi.z - 0.1)
				var dhi := Vector3(x + 0.075, y + 0.15, uhi.z + 0.05)
				ModelKit.box(root, dlo, dhi, ModelKit.paint(trim))
				ModelKit.box(root, Vector3(x - 0.05, y + 0.03, dhi.z), Vector3(x + 0.05, y + 0.12, dhi.z + 0.01),
					ModelKit.glass())
				ModelKit.roof(root, "gable", Vector3(dlo.x, dlo.y, dlo.z), Vector3(dhi.x, dhi.y, dhi.z), 0.07, 0.025,
					rmat,
					ModelKit.paint(trim))
		"awning":
			# A striped canopy over the front door, sloping down and out.
			var w := float(f.get("w", 0.36))
			var x := (lo.x + hi.x) / 2.0 + float(f.get("shift", 0.0))
			var y := float(f.get("h", 0.62))
			var a := Color.html(str(f.get("a", "#c0392b")))
			var b := Color.html(str(f.get("b", "#f3eee2")))
			var stripes := 6
			for k in stripes:
				var sx := x - w / 2.0 + w * k / stripes
				var half := Vector3(w / stripes / 2.0, 0.01, 0.1)
				var strip := ModelKit.box(root, -half, half, ModelKit.paint(a if k % 2 == 0 else b))
				if strip != null:
					strip.position = Vector3(sx + half.x, y, hi.z + 0.1)
					strip.rotation.x = 0.35
			# It is hung, not stuck on: a rail along its outer edge on two posts down to the ground, and a ledger
			# board where it meets the wall.
			var wood := ModelKit.paint(WOOD)
			var out_z := hi.z + 0.1 + AWNING_REACH
			var edge_y := y - AWNING_DROP
			ModelKit.box(root, Vector3(x - w / 2.0 - 0.015, y + 0.02, hi.z), Vector3(x + w / 2.0 + 0.015, y + 0.055,
				hi.z + 0.025), wood)
			ModelKit.box(root, Vector3(x - w / 2.0 - 0.015, edge_y - 0.03, out_z - 0.015), Vector3(x + w / 2.0 + 0.015,
				edge_y, out_z + 0.015), wood)
			for side: float in [-1.0, 1.0]:
				var px := x + side * (w / 2.0)
				ModelKit.box(root, Vector3(px - AWNING_POST, 0, out_z - AWNING_POST), Vector3(px + AWNING_POST, edge_y,
					out_z + AWNING_POST), wood)
		"flag":
			# A pennant on a pole at the roof's peak.
			var x := (lo.x + hi.x) / 2.0 + float(f.get("shift", 0.0))
			var z := (lo.z + hi.z) / 2.0
			var top: float = ctx.get("top", hi.y)
			var h := float(f.get("h", 0.34))
			ModelKit.box(root, Vector3(x - 0.006, top, z - 0.006), Vector3(x + 0.006, top + h, z + 0.006),
				ModelKit.paint(Color("#3a3a3a")))
			var pennant := Node3D.new()
			ModelKit.box(pennant, Vector3(-0.005, -0.1, -0.2), Vector3(0.005, 0.0, 0.0),
				ModelKit.paint(Color.html(str(f.get("color", "#c0392b")))))
			DecorMotion.orbit(root, Vector3(x, top + h, z), pennant, DecorMotion.FLUTTER)
		"cupola":
			var top: float = ctx.get("top", hi.y)
			var x := (lo.x + hi.x) / 2.0
			var z := (lo.z + hi.z) / 2.0
			# (`scale`: a bigger one is a home's own little tower at its grandest)
			var k := float(f.get("scale", 1.0))
			ModelKit.box(root, Vector3(x - 0.1 * k, top - 0.08, z - 0.1 * k), Vector3(x + 0.1 * k, top + 0.14 * k,
				z + 0.1 * k), ModelKit.paint(Color("#f3eee2")))
			ModelKit.cylinder(root, Vector3(x, top + 0.14 * k, z), 0.15 * k, 0.14 * k, ModelKit.paint(Color("#4a5d6e")),
				0.0, 4)
			ModelKit.box(root, Vector3(x - 0.005, top + 0.28 * k, z - 0.005), Vector3(x + 0.005, top + 0.28 * k + 0.14,
				z + 0.005), ModelKit.paint(Color("#3a3a3a")))
			ModelKit.box(root, Vector3(x - 0.05, top + 0.28 * k + 0.1, z - 0.004), Vector3(x + 0.06,
				top + 0.28 * k + 0.12, z + 0.004), ModelKit.paint(Color("#3a3a3a")))
			ctx["top"] = top + 0.28 * k
		"stall_doors":
			var n := int(f.get("count", 4))
			var tall := float(f.get("h", STALL_TALL))   # (a stall's frame; its lower leaf and its open top in step)
			for k in n:
				var x := lerpf(lo.x, hi.x, (k + 0.5) / n)
				var w := (hi.x - lo.x) / n * 0.62
				var y0 := PLINTH
				ModelKit.box(root, Vector3(x - w / 2 - 0.02, y0, hi.z), Vector3(
					x + w / 2 + 0.02,
					y0 + tall,
					hi.z + 0.02
				),
					ModelKit.paint(Color("#f3eee2")))
				ModelKit.box(root, Vector3(x - w / 2, y0, hi.z + 0.02), Vector3(x + w / 2, y0 + tall * STALL_LEAF,
					hi.z + 0.035),
					ModelKit.surface(Color("#7a4a2a"), "boards"))
				if TimberKit.on(ctx["spec"]):
					TimberKit.stall_x(root, x - w / 2 + 0.02, x + w / 2 - 0.02, y0 + 0.02, y0 + tall * STALL_LEAF - 0.02,
						hi.z + 0.042)
				# The open top half: dark inside the stall.
				ModelKit.box(root, Vector3(x - w / 2, y0 + tall * STALL_LEAF, hi.z + 0.005), Vector3(x + w / 2,
					y0 + tall * STALL_OPEN,
					hi.z + 0.02),
					ModelKit.paint(Color("#1f1612")))
		"porch":
			var x0 := lo.x + 0.05
			var x1 := hi.x - 0.05
			var depth := 0.28
			ModelKit.box(
				root,
				Vector3(x0, 0, hi.z),
				Vector3(x1, PLINTH, hi.z + depth),
				ModelKit.surface(WOOD, "boards", 0.2)
			)
			for x: float in [x0 + 0.03, x1 - 0.03]:
				ModelKit.box(root, Vector3(x - 0.025, PLINTH, hi.z + depth - 0.06), Vector3(x + 0.025, PLINTH + 0.52,
					hi.z + depth - 0.01), ModelKit.paint(Color("#f3eee2")))
			var porch_roof := ModelKit.box(root, Vector3(x0 - 0.03, -0.02, 0), Vector3(x1 + 0.03, 0.02, depth + 0.06),
				ModelKit.paint(
					Color.html(str(((ctx["spec"] as Dictionary)["roof"] as Dictionary).get("color", "#8e3b2c")))
				))
			if porch_roof != null:
				porch_roof.position = Vector3((x0 + x1) / 2.0, PLINTH + 0.56, hi.z + depth / 2.0)
				porch_roof.rotation.x = 0.25
		"terrace":
			# A raised deck along the side with a railing.
			var z0 := lo.z + 0.05
			var z1 := hi.z - 0.05
			var x1 := minf(hi.x + 0.32, fw - 0.05)
			ModelKit.box(
				root,
				Vector3(hi.x, 0, z0),
				Vector3(x1, 0.16, z1),
				ModelKit.surface(Color("#b07a4c"), "boards", 0.2)
			)
			_rail(
				root,
				Vector3(x1 - 0.02, 0.16, z0),
				Vector3(x1 - 0.02, 0.16, z1),
				0.22,
				ModelKit.paint(Color("#f3eee2"))
			)
		"chimney":
			# Through the roof near the back corner, or at `x`, `z` (shares of the walls) and `w` wide, with a cap.
			var top: float = ctx.get("top", hi.y)
			var half := float(f.get("w", 0.14)) / 2.0
			var mid := Vector3(lerpf(lo.x, hi.x, float(f["x"])) if f.has("x") else hi.x - 0.15, 0,
				lerpf(lo.z, hi.z, float(f["z"])) if f.has("z") else lo.z + 0.19)
			ModelKit.box(root, Vector3(mid.x - half, hi.y, mid.z - half), Vector3(mid.x + half, top + 0.15, mid.z + half),
				ModelKit.surface(Color("#a6533c"), "stone", 0.0))
			if f.has("w"):
				ModelKit.box(root, Vector3(mid.x - half - 0.03, top + 0.15, mid.z - half - 0.03), Vector3(
					mid.x + half + 0.03, top + 0.2, mid.z + half + 0.03), ModelKit.paint(STONE.lightened(0.1)))
			# Smoke curling up from it (GPU-animated, one draw), while the building works.
			DecorMotion.effect(BuildingDress.when(ctx, "working", true), "smoke", Vector3(mid.x, top + 0.22, mid.z))
		"water_trough":
			var spot := BuildingSpec.trough_at(f, fw, fd)
			var size := BuildingSpec.trough_size(f)
			var x := spot.x
			var z := spot.y
			# (a harvesting building's trough holds painted water in the water's own blue, which does not move: the
			# real water would be a draw more than a building's budget has)
			ModelKit.tub(root, Vector3(x - size.z / 2.0, 0, z - size.x / 2.0), Vector3(x + size.z / 2.0, size.y,
				z + size.x / 2.0), 0.025,
				ModelKit.surface(WOOD, "boards", 0.2), ModelKit.paint(STILL_WATER, 0.9)
				if ctx.get("harvesting", false) else ModelKit.water())
		"hay_bales" when f.has("at"):
			# A couple of bales in the yard: one lying square, one turned and leaning on it, each tied with two
			# bands of twine.
			var spot := BuildingSpec.yard_spot(f, fw, fd)
			# (the hay bale you can place, itself: one, it being the size it is)
			var room := FarmParts.BALE_ROOM
			(ctx["yard"] as Array).append(FarmParts.decor_part("hay_bale", Vector3(clampf(spot.x, room, fw - room), 0,
				clampf(spot.y, room, fd - room))))
		"skep":
			_skep(ctx, f)
		"hut":
			_hut(ctx, f)
		"hay_bales":
			# (the hay bale you can place, itself)
			var room := FarmParts.BALE_ROOM
			(ctx["yard"] as Array).append(FarmParts.decor_part("hay_bale", Vector3(clampf(hi.x + room, room, fw - room),
				0, clampf(lo.z + room, room, fd - room))))
		"barrels":
			# Beside the building; a yard with no building (an Orchard) has them by its back fence, out of
			# the way of what grows there.
			var bare := hi.x - lo.x < 0.01
			var x := fw - 0.3 if bare else minf(hi.x + 0.25, fw - 0.15)
			for k in 3:
				var z := lerpf(0.3, 0.9, k / 2.0) if bare else lerpf(lo.z + 0.15, hi.z - 0.15, k / 2.0)
				ModelKit.cylinder(root, Vector3(x, 0, z), 0.1, 0.24, ModelKit.surface(Color("#7c4a2a"), "boards",
					0.25))
				ModelKit.cylinder(root, Vector3(x, 0.05, z), 0.105, 0.025, ModelKit.paint(Color("#3a3a3a"), 0.5))
				ModelKit.cylinder(root, Vector3(x, 0.18, z), 0.105, 0.025, ModelKit.paint(Color("#3a3a3a"), 0.5))
		"flowers":
			var rng := RandomNumberGenerator.new()
			rng.seed = hash(str((ctx["it"] as Dictionary).get("id", "")))
			for k in 14:
				var p := Vector3(rng.randf_range(0.1, fw - 0.1), 0, fd - rng.randf_range(0.05, 0.3))
				if p.x > lo.x - 0.05 and p.x < hi.x + 0.05 and p.z < hi.z + 0.05:
					continue
				ModelKit.box(root, p + Vector3(-0.006, 0, -0.006), p + Vector3(0.006, 0.08, 0.006),
					ModelKit.paint(Color("#4f8a2f")), false)
				var petal: Color = [Color("#ff7aa8"), Color("#ffd23f"), Color("#ffffff"), Color("#b388ff")][k % 4]
				BuildingDress.bead(root, p + Vector3(0, 0.09, 0), 0.032, ModelKit.paint(petal))
		"beehives":
			var n := int(f.get("count", 3))
			for k in n:
				var p := Vector3(lerpf(0.4, fw - 0.4, k / maxf(n - 1.0, 1.0)), 0, fd * (0.4 + 0.2 * (k % 2)))
				ModelKit.box(root, p + Vector3(-0.16, 0, -0.14), p + Vector3(0.16, 0.08, 0.14), ModelKit.paint(WOOD))
				for level in 3:
					var y := 0.08 + level * 0.13
					ModelKit.box(root, p + Vector3(-0.14, y, -0.12), p + Vector3(0.14, y + 0.12, 0.12),
						ModelKit.surface(Color("#f2e3b3"), "boards", 0.2))
				ModelKit.box(
					root,
					p + Vector3(-0.17, 0.47, -0.15),
					p + Vector3(0.17, 0.52, 0.15),
					ModelKit.gold(Color("#c9a24a"))
				)
				ModelKit.box(root, p + Vector3(-0.05, 0.09, 0.12), p + Vector3(0.05, 0.11, 0.13),
					ModelKit.paint(DARK))
		"pond":
			var rx := fw * 0.4 * float(f.get("size", 1.0))   # (a pond grows with its home's size)
			var rz := fd * 0.36 * float(f.get("size", 1.0))
			var centre := Vector3(fw / 2.0, 0, fd / 2.0)
			# No ducks of its own: a Duck Pond's ducks are the ones living in it (BuildingFill), so an empty
			# pond looks empty.
			# (`still`: its reeds do not sway; a building's file moves only by its named parts)
			PondModel.build(root, centre, rx, rz, 7, int(f.get("lilies", 5)), true)
		"duck_house":
			_duck_house(ctx, f)
		"trees":
			# Rows of three, spread over the yard; more trees, more rows, a little smaller.
			var n := int(f.get("count", 6))
			var rows := ceili(n / 3.0)
			var size := 0.55 if rows <= 2 else 0.55 * 2.0 / rows + 0.1
			for k in n:
				var row := k / 3
				var z := fd * (0.3 + 0.4 * row / maxf(rows - 1.0, 1.0)) if rows > 1 else fd * 0.5
				var p := Vector3(fw * (0.25 + 0.25 * (k % 3)), 0, z)
				TreeModel.build_at(root, p, {"color": "#d63c2f", "id": "orchard", "family": "apple"}, size, true, k)
		"wing":
			_wing(ctx, f)
		"lean_to":
			_lean_to(ctx, f)
		"arch":
			# A white trellis arch over the front fence (the edge facing the camera), climbing roses on it.
			var x := fw - 0.05
			var z := fd / 2.0
			var white := ModelKit.paint(Color("#f4f1ea"))
			for side: float in [-1.0, 1.0]:
				ModelKit.box(root, Vector3(x - 0.025, 0, z + side * 0.4 - 0.025), Vector3(x + 0.025, 0.7,
					z + side * 0.4 + 0.025),
					white)
			for k in 13:
				var a := PI * k / 12.0
				var p := Vector3(x, 0.7 + sin(a) * 0.22, z - cos(a) * 0.4)
				ModelKit.ball(root, p, 0.04, white)
				if k % 2 == 1:
					ModelKit.ball(root, p + Vector3(0.035, 0.03, 0), 0.04,
						ModelKit.paint(Color("#d6304a") if k % 4 == 1 else Color("#4f8a34")))
		"rock", "pool", "wallow", "carrots", "fuel_pump", "mobile", "burrow", "patch":
			_signature(ctx, f)
		"crown_tower":
			_crown_tower(ctx, f)
		"lanterns":
			# Lamp posts at the yard's front: the lamp post you can place, itself.
			for at: Array in f.get("spots", LAMP_SPOTS):
				(ctx["yard"] as Array).append(FarmParts.decor_part("lamp_post", Vector3(float(at[0]) * fw, 0,
					float(at[1]) * fd)))
		"court":
			# A top size's yard floor: the animal's own ground (mud, straw, earth, grass) with a soft edge and what
			# lies on it, a strip of lawn left round it inside the fence (owner's pick B, 5 Dec: not a stone court).
			_own_ground(root, fw, fd, float(f.get("edge", COURT_EDGE)), _yard_ground(ctx))
		"feathers":
			# A coop's feathers drifting down from under its roof now and then.
			var up: float = ctx.get("top", hi.y)
			DecorMotion.effect(root, "feathers", Vector3((lo.x + hi.x) / 2.0, up * FEATHERS_AT, hi.z))
		"butterflies":
			for one: Array in BUTTERFLIES:
				DecorMotion.orbit(root, Vector3(fw * float(one[0]), float(one[1]), fd * float(one[2])),
					DecorMotion.butterfly(Color.html(str(one[3]))), DecorMotion.FLUTTERING)
		"bell":
			# The home's gold bell on an iron bracket out from its gable, under the eave, beside the hayloft door.
			var at: Vector3 = ctx.get("upper_hi", hi)
			var hang := Vector3(lerpf(lo.x, hi.x, BELL_ALONG), at.y - BELL_UNDER, hi.z + BELL_OUT)
			var iron := ModelKit.paint(Color("#2e2e2e"), 0.3)
			ModelKit.box(root, Vector3(hang.x - 0.01, hang.y, hi.z), Vector3(hang.x + 0.01, hang.y + 0.02, hang.z + 0.02),
				iron)
			_bell(root, hang, ModelKit.gold(GOLD), iron)
		"gold_vane":
			# A home at its biggest: its own animal in gold on a rod at its roof's top (owner, 15 Dec: the tower that
			# carried it is gone; the cosmetics stay). The vane itself is the game's GoldVane, hung on the mark.
			# (along the ridge toward its left end: the farm's star floats over the middle)
			var tip := Vector3(lerpf(lo.x, hi.x, GOLD_VANE_ALONG), float(ctx.get("top", hi.y)), (lo.z + hi.z) / 2.0)
			ModelKit.box(root, tip + Vector3(-0.01, 0, -0.01), tip + Vector3(0.01, VANE_ROD, 0.01),
				ModelKit.paint(Color("#2e2e2e"), 0.3))
			ModelKit.ball(root, tip + Vector3(0, 0.02, 0), VANE_BALL, ModelKit.gold(GOLD))
			_vane_mark(root, str(f.get("animal", "")), tip + Vector3(0, VANE_ROD, 0), float(f.get("h", VANE_TALL)))
		"weathervane":
			var top: float = ctx.get("top", hi.y)
			var x := (lo.x + hi.x) / 2.0 + float(f.get("shift", 0.0))
			var z := (lo.z + hi.z) / 2.0
			var iron := ModelKit.paint(Color("#2e2e2e"), 0.3)
			ModelKit.box(root, Vector3(x - 0.008, top, z - 0.008), Vector3(x + 0.008, top + 0.34, z + 0.008), iron)
			ModelKit.box(root, Vector3(x - 0.12, top + 0.22, z - 0.004), Vector3(x + 0.12, top + 0.235, z + 0.004),
				iron)
			ModelKit.box(root, Vector3(x - 0.004, top + 0.22, z - 0.09), Vector3(x + 0.004, top + 0.235, z + 0.09),
				iron)
			# The cockerel and its arrow, swinging round with the wind.
			var vane := Node3D.new()
			var gold := ModelKit.gold(Color("#c9a24a"))
			ModelKit.box(vane, Vector3(-0.004, 0.025, -0.13), Vector3(0.004, 0.035, 0.13), iron)
			ModelKit.ball(vane, Vector3(0, 0.07, 0), 0.045, gold, Vector3(0.35, 1.0, 1.6))
			ModelKit.ball(vane, Vector3(0, 0.11, -0.06), 0.025, gold, Vector3(0.4, 1, 1))
			DecorMotion.orbit(root, Vector3(x, top + 0.26, z), vane, DecorMotion.VANE)
		"whirligig":
			# A tin vent on the roof's top, its four blades spinning (a pig ark's).
			var vent_top: float = ctx.get("top", hi.y)
			var vent := Vector3((lo.x + hi.x) / 2.0, vent_top, (lo.z + hi.z) / 2.0)
			var tin := ModelKit.paint(TIN, 0.6)
			ModelKit.box(root, vent + Vector3(-VENT_STALK, -0.02, -VENT_STALK), vent + Vector3(VENT_STALK, VENT_TALL,
				VENT_STALK), tin)
			var fan := Node3D.new()
			for blade in VENT_BLADES:
				var one := Node3D.new()
				ModelKit.box(one, Vector3(0.01, -0.035, -0.004), Vector3(VENT_REACH, 0.035, 0.004), tin)
				one.rotation = Vector3(VENT_TILT, blade * TAU / VENT_BLADES, 0)
				fan.add_child(one)
			DecorMotion.spin(root, vent + Vector3(0, VENT_TALL + 0.01, 0), Vector3.ZERO, fan, VENT_SPEED)
			ctx["top"] = vent_top + VENT_TALL
		"birds":
			# A small bird circling the roof's top (a goat tower's).
			var perch: float = ctx.get("top", hi.y)
			DecorMotion.orbit(root, Vector3((lo.x + hi.x) / 2.0, perch + BIRD_OVER, (lo.z + hi.z) / 2.0),
				DecorMotion.bird(Color.html(str(f.get("color", "#f3eee2")))), DecorMotion.CIRCLING)
		"gate_sign":
			# The post at the gate that the home's signboard hangs from (GateSign: the board itself, with the
			# animal's Market picture, is hung in the game), turned to the camera, a lantern on its top.
			var post := Vector3(minf(hi.x + SIGN_OUT, fw - SIGN_IN), 0, fd - SIGN_IN)
			var wood := ModelKit.paint(WOOD)
			var t := SIGN_POST / 2.0
			ModelKit.box(root, post + Vector3(-t, 0, -t), post + Vector3(t, SIGN_TALL, t), wood)
			# (The arm, turned to the camera's corner: drawn with the post, as one thing.)
			var along := Vector3(GateSign.SIZE.x + 0.06, 0, 0).rotated(Vector3.UP, SIGN_TURN)
			var side := Vector3(0, 0, t).rotated(Vector3.UP, SIGN_TURN)
			var from := post + Vector3(0, SIGN_TALL - SIGN_POST, 0)
			var up := Vector3(0, SIGN_POST, 0)
			var a := [from - side, from + side, from + side + along, from - side + along]
			ModelKit.faces(root, [[a[0], a[1], a[2], a[3]], [a[0] + up, a[1] + up, a[2] + up, a[3] + up],
				[a[0], a[3], a[3] + up, a[0] + up], [a[1], a[2], a[2] + up, a[1] + up], [a[3], a[2], a[2] + up, a[3] + up]],
				from + along / 2.0 + up / 2.0, wood)
			var mark := Node3D.new()
			mark.name = GateSign.mark_name(str(f["animal"]))
			mark.position = post + Vector3(0, SIGN_TALL - SIGN_POST, 0) + Vector3(GateSign.SIZE.x / 2.0 + 0.04, 0,
				0).rotated(Vector3.UP, SIGN_TURN)
			mark.rotation.y = SIGN_TURN
			mark.set_meta(ModelKit.KEEP, true)
			root.add_child(mark)
			# The lantern: an iron cap over a pane that glows at night, as the windows do.
			var lamp := post + Vector3(0, SIGN_TALL, 0)
			ModelKit.box(root, lamp + Vector3(-LANTERN, 0, -LANTERN), lamp + Vector3(LANTERN, LANTERN * 2.4, LANTERN),
				ModelKit.glass())
			ModelKit.cylinder(root, lamp + Vector3(0, LANTERN * 2.4, 0), LANTERN * 1.9, LANTERN * 1.3,
				ModelKit.paint(DARK), 0.0, 4)
		"sign":
			var p := Vector3(
				minf(hi.x + 0.15, fw - 0.1),
				0,
				minf(hi.z + 0.2, fd - 0.05)
			) if hi != c else Vector3(fw - 0.2, 0, fd - 0.1)
			ModelKit.box(root, p + Vector3(-0.015, 0, -0.015), p + Vector3(0.015, 0.4, 0.015), ModelKit.paint(WOOD))
			ModelKit.box(
				root,
				p + Vector3(-0.14, 0.26, 0.0),
				p + Vector3(0.14, 0.42, 0.025),
				ModelKit.surface(Color("#c8a26a"), "boards", 0.0)
			)


## A silo's top: a cone roof in its `cap` colour, or a metal dome.
## A home's crown piece at its biggest size: a tower beside the house, of the house's own walls, window and roof,
## with a stone foot and white corner boards; on its roof's point an iron rod and, as its weathervane, the home's
## own animal in gold (GoldVane hangs it in the game on the mark left here, as a home's signboard is hung).
## `bell`: a gold bell hangs at its front and tolls. A pond's (`plinth`) is a round pale plinth in the water with
## the vane on it and a jet of water at its foot.
static func _crown_tower(ctx: Dictionary, f: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var s: Dictionary = ctx["spec"]
	var spot := BuildingSpec.yard_spot(f, float(ctx["fw"]), float(ctx["fd"]))
	var hw := float(f.get("w", TOWER_WIDE)) / 2.0
	var th := float(f.get("h", TOWER_TALL))
	var gold := ModelKit.gold(GOLD)
	var iron := ModelKit.paint(IRON, 0.3)
	var animal := str(f.get("animal", ""))
	var tall := float(f.get("animal_h", VANE_TALL))
	if bool(f.get("plinth", false)):
		var pale := ModelKit.paint(PALE_STONE)
		var base := Vector3(spot.x, 0, spot.y)
		ModelKit.cylinder(root, base, hw * PLINTH_FOOT_OUT, th * PLINTH_FOOT, pale, hw * PLINTH_FOOT_OUT * 0.92,
			PLINTH_SIDES)
		ModelKit.cylinder(root, base + Vector3(0, th * PLINTH_FOOT, 0), hw * PLINTH_SHAFT, th * (1.0 - PLINTH_FOOT
			- PLINTH_CAP), pale, hw * PLINTH_SHAFT * 0.88, PLINTH_SIDES)
		ModelKit.cylinder(root, base + Vector3(0, th * (1.0 - PLINTH_CAP), 0), hw * 0.95, th * PLINTH_CAP, gold,
			hw * 0.95, PLINTH_SIDES)
		ModelKit.box(root, base + Vector3(-0.008, th, -0.008), base + Vector3(0.008, th + PLINTH_ROD, 0.008), iron)
		_vane_mark(root, animal, base + Vector3(0, th + PLINTH_ROD, 0), tall)
		if bool(f.get("jet", true)):   # (the pond's golden duck stands in the water without one: owner, 3 Dec)
			DecorMotion.effect(root, "jet", base + Vector3(0, th * PLINTH_FOOT, hw * PLINTH_FOOT_OUT))
		return
	var foot := th * TOWER_FOOT
	var trim_col := Color.html(str(s.get("trim", "#f3eee2")))
	var trim := ModelKit.paint(trim_col)
	var wall_mat := ModelKit.surface(ctx["wall"], str((s["body"] as Dictionary).get("walls", "boards")))
	var tlo := Vector3(spot.x - hw, 0, spot.y - hw)
	var thi := Vector3(spot.x + hw, th, spot.y + hw)
	var out := Vector3(TOWER_FOOT_OUT, 0, TOWER_FOOT_OUT)
	ModelKit.box(root, tlo - out, Vector3(thi.x, foot, thi.z) + out, ModelKit.surface(STONE, "stone"))
	ModelKit.box(root, Vector3(tlo.x, foot, tlo.z), thi, wall_mat)
	out = Vector3(TOWER_BAND_OUT, 0, TOWER_BAND_OUT)
	ModelKit.box(root, Vector3(tlo.x, foot, tlo.z) - out, Vector3(thi.x, foot + TOWER_BAND, thi.z) + out, trim)
	out = Vector3(TOWER_BAND_OUT * 0.7, 0, TOWER_BAND_OUT * 0.7)
	ModelKit.box(root, Vector3(tlo.x, th - TOWER_CORNICE, tlo.z) - out, thi + out, trim)
	out = Vector3(TOWER_BAND_OUT * 0.9, 0, TOWER_BAND_OUT * 0.9)
	ModelKit.box(root, Vector3(tlo.x, th - TOWER_CORNICE - TOWER_GOLD, tlo.z) - out, Vector3(thi.x,
		th - TOWER_CORNICE, thi.z) + out, gold)
	for corner: Vector2 in [Vector2(tlo.x, tlo.z), Vector2(thi.x, tlo.z), Vector2(thi.x, thi.z),
			Vector2(tlo.x, thi.z)]:
		ModelKit.box(root, Vector3(corner.x - TOWER_CORNER, foot, corner.y - TOWER_CORNER), Vector3(corner.x
			+ TOWER_CORNER, th, corner.y + TOWER_CORNER), trim)
	# Its window to the side is the kit's own (so it glows at night with the house's); one like it to the front.
	var shaft := ctx.duplicate()
	shaft["lo"] = Vector3(tlo.x, foot, tlo.z)
	shaft["hi"] = thi
	shaft["window_at"] = []
	_window_row(shaft, 1, trim_col, TOWER_WINDOW, hw * 0.95)
	var pane := hw * TOWER_PANE
	var py := lerpf(foot, th, TOWER_WINDOW)
	ModelKit.box(root, Vector3(spot.x - pane - 0.03, py - pane - 0.03, thi.z), Vector3(spot.x + pane + 0.03,
		py + pane + 0.03, thi.z + FRAME_OUT), trim)
	ModelKit.box(root, Vector3(spot.x - pane, py - pane, thi.z + FRAME_OUT), Vector3(spot.x + pane, py + pane,
		thi.z + FRAME_OUT + 0.004), ModelKit.glass())
	ModelKit.box(root, Vector3(spot.x - hw * TOWER_DOOR, 0.0, thi.z + TOWER_FOOT_OUT), Vector3(spot.x
		+ hw * TOWER_DOOR, foot * TOWER_DOOR_TALL, thi.z + TOWER_FOOT_OUT + 0.006), ModelKit.paint(DARK), false)
	var r: Dictionary = s["roof"]
	var roof_mat := ModelKit.surface(Color.html(str(r.get("color", "#8e3b2c"))), str(r.get("style", "shingles")), 0.0)
	var top := ModelKit.roof(root, "hip", tlo, thi, hw * float(f.get("pitch", TOWER_PITCH)), TOWER_EAVES, roof_mat,
		wall_mat)
	var tip := Vector3(spot.x, top, spot.y)
	ModelKit.ball(root, tip + Vector3(0, 0.02, 0), VANE_BALL, gold)
	ModelKit.box(root, tip + Vector3(-0.012, 0, -0.012), tip + Vector3(0.012, VANE_ROD, 0.012), iron)
	ModelKit.box(root, tip + Vector3(-VANE_ARROWS, VANE_ARROWS_AT, -0.006), tip + Vector3(VANE_ARROWS,
		VANE_ARROWS_AT + 0.015, 0.006), iron)
	ModelKit.box(root, tip + Vector3(-0.006, VANE_ARROWS_AT, -VANE_ARROWS), tip + Vector3(0.006,
		VANE_ARROWS_AT + 0.015, VANE_ARROWS), iron)
	_vane_mark(root, animal, tip + Vector3(0, VANE_ROD, 0), tall)
	if bool(f.get("bell", false)):
		# A gold bell on a bracket at the tower's front, under the cornice: it tolls (hung from its own top).
		var hang := Vector3(spot.x, th - TOWER_CORNICE - BELL_UNDER, thi.z + BELL_OUT)
		ModelKit.box(root, Vector3(hang.x - 0.01, hang.y, thi.z), Vector3(hang.x + 0.01, hang.y + 0.02,
			hang.z + 0.02), iron)
		_bell(root, hang, gold, iron)


## A gold bell hung from its own top at `hang`: it tolls (a Dairy Farm's, at its biggest).
static func _bell(root: Node3D, hang: Vector3, gold: Material, iron: Material) -> void:
	var bell := Node3D.new()
	ModelKit.cylinder(bell, Vector3(0, -0.13, 0), 0.075, 0.1, gold, 0.035, 10)
	ModelKit.ball(bell, Vector3(0, -0.03, 0), 0.036, gold)
	ModelKit.ball(bell, Vector3(0, -0.14, 0), 0.02, iron)
	DecorMotion.orbit(root, hang, bell, DecorMotion.TOLLING)


## The mark a home's gold weathervane is hung on in the game (GoldVane), `tall` high, standing at `at` and
## turned broadside to the camera's corner. (Its shine and its glints are the vane's own: no draw more.)
static func _vane_mark(root: Node3D, animal: String, at: Vector3, tall: float) -> void:
	if animal == "":
		return
	var mark := Node3D.new()
	mark.name = GoldVane.mark_name(animal)
	mark.position = at
	mark.rotation.y = SIGN_TURN
	mark.scale = Vector3.ONE * tall
	mark.set_meta(ModelKit.KEEP, true)
	root.add_child(mark)


static func _silo_top(root: Node3D, f: Dictionary, base: Vector3, r: float, h: float, sides: int) -> void:
	if f.has("cap"):
		ModelKit.cylinder(root, base + Vector3(0, h, 0), r + 0.05, r * 0.95, ModelKit.paint(Color.html(str(f["cap"]))),
			0.03, sides)
	else:
		ModelKit.ball(root, base + Vector3(0, h, 0), r, ModelKit.paint(Color("#b9c0c4"), 0.6), Vector3(1, 0.6, 1))


## The one thing a building has that no other does (data/building_models.json `features`): a Goat Pen's
## climbing rock, a Spa's steaming pool, a Pig Pen's mud wallow, a Rabbit Hutch's carrot patch, a Garage's fuel
## pump, a Nursery's mobile in the loft. Each stands at `yard_spot` (the loft mobile hangs in the loft door).
static func _signature(ctx: Dictionary, f: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var kind := str(f["type"])
	var spot := BuildingSpec.yard_spot(f, ctx["fw"], ctx["fd"])
	var at := Vector3(spot.x, 0, spot.y)
	var r := float(f.get("r", FEATURE_R.get(kind, 0.3)))
	match kind:
		"burrow":
			# The gophers' own home (the Gopher Garden): a round grassy hill with a round wooden door in its
			# front, a little lit window in its side, a tin pipe for a chimney and flowers growing on it.
			ModelKit.ball(root, at, r, ModelKit.paint(HILL), Vector3(1.0, 0.82, 1.0), true)
			var wood := ModelKit.surface(WOOD, "boards", 0.0)
			var frame := ModelKit.cylinder(root, Vector3.ZERO, r * 0.46, 0.04, ModelKit.paint(DARK), -1.0, 14)
			frame.rotation.x = PI / 2.0
			frame.position = at + Vector3(0, r * 0.36, r * 0.86)
			var door := ModelKit.cylinder(root, Vector3.ZERO, r * 0.38, 0.05, wood, -1.0, 14)
			door.rotation.x = PI / 2.0
			door.position = at + Vector3(0, r * 0.36, r * 0.88)
			BuildingDress.bead(root, at + Vector3(r * 0.2, r * 0.36, r * 0.97), r * 0.05, ModelKit.gold(BuildingDress.GOLD))
			var pane := ModelKit.cylinder(root, Vector3.ZERO, r * 0.2, 0.04, ModelKit.glass(), -1.0, 12)
			pane.rotation.z = PI / 2.0
			pane.position = at + Vector3(r * 0.88, r * 0.42, 0)
			var pipe := ModelKit.cylinder(root, at + Vector3(-r * 0.3, r * 0.6, -r * 0.2), r * 0.09, r * 0.5,
				ModelKit.paint(BuildingDress.IRON), -1.0, 8)
			pipe.rotation.z = 0.2
			for k in 5:
				var round := 0.4 + k * 1.1
				BuildingDress.bead(root, at + Vector3(cos(round) * r * 0.55, r * 0.72, sin(round) * r * 0.5), r * 0.07,
					ModelKit.paint(PASTELS[k % PASTELS.size()]))
		"rock":
			# Boulders piled into a little mountain, a ledge on top for the goats to stand on.
			var stone := ModelKit.surface(PALE_STONE, "stone", 0.0)   # (pale, no ground shade: dark ones read as clumps)
			for b: Vector4 in ROCK_BOULDERS:   # (x, z offset as shares of r, radius share, height share)
				ModelKit.ball(root, at + Vector3(b.x * r, 0, b.y * r), b.z * r, stone, Vector3(1, b.w, 1))
			ModelKit.box(root, at + Vector3(-r * 0.3, r * 0.95, -r * 0.25), at + Vector3(r * 0.3, r * 1.02, r * 0.25),
				ModelKit.surface(WOOD, "boards"))
		"pool":
			ModelKit.cylinder(root, at, r + 0.05, 0.1, ModelKit.surface(STONE, "stone", 0.2), -1.0, 24)
			# (`still`: painted water that does not ripple, for a crafting building, where only animated parts move;
			# it steams while the building works: the "boiler" feature)
			var water := ModelKit.cylinder(root, at + Vector3(0, 0.101, 0), r, 0.004, ModelKit.paint(STILL_WATER,
				0.9) if bool(f.get("still", false)) else ModelKit.water(), -1.0, 24)
			if water != null:
				water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		"wallow":
			# (wet brown mud with no shine: owner, 15 Dec, a glossy dark disc read as "black shiny clumps")
			# (a flat patch, lit evenly: a squashed ball shaded its rim black)
			var mud := ModelKit.cylinder(root, at + Vector3(0, 0.012, 0), r, 0.008, ModelKit.paint(WALLOW), r, 14)
			mud.scale.z = 0.8
			mud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for k in 3:
				var a := TAU * k / 3.0 + 0.4
				ModelKit.ball(root, at + Vector3(cos(a) * r * 0.55, 0.02, sin(a) * r * 0.45), 0.035,
					ModelKit.paint(GROUNDS["mud"].lightened(0.15)), Vector3(1, 0.5, 1))
		"carrots":
			var soil := ModelKit.paint(GROUNDS["dirt"].darkened(0.2))
			ModelKit.box(root, at - Vector3(r, 0, r * 0.7), at + Vector3(r, 0.03, r * 0.7), soil)
			for row in 3:
				for k in 4:
					var p := at + Vector3(lerpf(-r * 0.75, r * 0.75, k / 3.0), 0.03, lerpf(-r * 0.45, r * 0.45,
						row / 2.0))
					ModelKit.ball(root, p, 0.022, ModelKit.paint(Color("#e8822a")), Vector3(1, 0.8, 1))
					ModelKit.cylinder(root, p, 0.02, 0.09, ModelKit.paint(Color("#4f9a34")), 0.0, 5)
		"patch":
			# The gophers' vegetable patch (FarmVille's Gopher Garden was a garden, not a house): a bed of dark
			# soil in ridges, rows of cabbages, carrots and turnips, and gaps where a gopher has been.
			var bed := ModelKit.paint(GROUNDS["dirt"].darkened(0.28))
			var ridge := ModelKit.paint(GROUNDS["dirt"].darkened(0.14))
			ModelKit.box(root, at - Vector3(r, 0, r * PATCH_DEEP), at + Vector3(r, 0.025, r * PATCH_DEEP), bed)
			var dice := RandomNumberGenerator.new()
			dice.seed = hash("%s|%s" % [str((ctx["it"] as Dictionary).get("id", "")), spot])
			for row in PATCH_ROWS:
				var z := lerpf(-r * PATCH_DEEP * 0.76, r * PATCH_DEEP * 0.76, row / float(PATCH_ROWS - 1))
				ModelKit.box(root, at + Vector3(-r * 0.94, 0.025, z - 0.035), at + Vector3(r * 0.94, 0.045, z + 0.035), ridge)
				var crop: Array = PATCH_CROPS[row % PATCH_CROPS.size()]
				for k in PATCH_ACROSS:
					var p := at + Vector3(lerpf(-r * 0.8, r * 0.8, k / float(PATCH_ACROSS - 1)), 0.045, z)
					if dice.randf() < PATCH_EATEN:
						ModelKit.ball(root, p, 0.028, ModelKit.paint(DARK), Vector3(1.0, 0.3, 1.0))   # (a hole where one grew)
						continue
					ModelKit.ball(root, p, float(crop[1]), ModelKit.paint(crop[0]), Vector3(1.0, 0.8, 1.0))
					if float(crop[2]) > 0.0:
						ModelKit.cylinder(root, p, 0.02, float(crop[2]), ModelKit.paint(crop[3]), 0.0, 5)
					else:
						ModelKit.ball(root, p + Vector3(0, float(crop[1]) * 0.5, 0), float(crop[1]) * 0.6, ModelKit.paint(crop[3]))
		"fuel_pump":
			var cream := ModelKit.paint(Color("#f1ece0"))
			ModelKit.box(root, at + Vector3(-0.09, 0, -0.07), at + Vector3(0.09, 0.42, 0.07),
				ModelKit.paint(Color("#c8352b"), 0.4))
			ModelKit.box(root, at + Vector3(-0.07, 0.28, 0.07), at + Vector3(0.07, 0.37, 0.075), cream)
			ModelKit.box(root, at + Vector3(-0.1, 0.42, -0.08), at + Vector3(0.1, 0.47, 0.08), cream)
			ModelKit.box(root, at + Vector3(0.09, 0.12, -0.012), at + Vector3(0.15, 0.3, 0.012), ModelKit.paint(DARK))
			ModelKit.box(root, at + Vector3(-0.16, 0, -0.12), at + Vector3(0.16, 0.03, 0.12),
				ModelKit.surface(STONE, "stone", 0.2))
		"mobile":
			# A baby's mobile hanging in the loft: pastel stars and moons on a little cross.
			var lo: Vector3 = ctx["lo"]
			var hi: Vector3 = ctx["hi"]
			var top := Vector3((lo.x + hi.x) / 2.0, hi.y + 0.3, hi.z + 0.06)
			var string := ModelKit.paint(Color("#f6f1e6"))
			ModelKit.box(root, top - Vector3(0.004, 0.12, 0.004), top + Vector3(0.004, 0.0, 0.004), string)
			# (`turns`: the cross and what hangs from it go slowly round, at a Nursery Barn's biggest size)
			var hung: Node3D = Node3D.new() if bool(f.get("turns", false)) else root
			var from := Vector3.ZERO if hung != root else top
			ModelKit.box(hung, from + Vector3(-0.1, -0.125, -0.004), from + Vector3(0.1, -0.115, 0.004), string)
			for k in 3:
				var p := from + Vector3(-0.09 + 0.09 * k, -0.17 - 0.02 * (k % 2), 0)
				ModelKit.ball(hung, p, 0.03, ModelKit.paint(PASTELS[k % PASTELS.size()]))
			if hung != root:
				DecorMotion.spin(root, top, Vector3.ZERO, hung, MOBILE_TURN)


## An annex built onto the main block (a milking parlour, a tack room, a bigger kitchen): lower walls of
## the same kind against the side the camera sees (+x, or the front +z with "side": "front"), its own
## gabled roof, footing and window. "depth" is how far it stands out, "span" how much of the wall it
## covers, "h" its wall height.
static func _wing(ctx: Dictionary, f: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var lo: Vector3 = ctx["lo"]
	var hi: Vector3 = ctx["hi"]
	var s: Dictionary = ctx["spec"]
	var front := str(f.get("side", "right")) == "front"
	var depth := float(f.get("depth", 0.32))
	var span := float(f.get("span", 0.7))
	var h := float(f.get("h", (hi.y - lo.y) * 0.62))
	var wlo: Vector3
	var whi: Vector3
	if front:
		var xc := (lo.x + hi.x) / 2.0 + float(f.get("shift", 0.0))
		var half := (hi.x - lo.x) * span / 2.0
		wlo = Vector3(xc - half, lo.y, hi.z - 0.02)
		whi = Vector3(xc + half, lo.y + h, minf(hi.z + depth, float(ctx["fd"]) - 0.08))
	else:
		var zc := (lo.z + hi.z) / 2.0 + float(f.get("shift", 0.0))
		var half := (hi.z - lo.z) * span / 2.0
		wlo = Vector3(hi.x - 0.02, lo.y, zc - half)
		whi = Vector3(minf(hi.x + depth, float(ctx["fw"]) - 0.08), lo.y + h, zc + half)
	if whi.x - wlo.x < 0.1 or whi.z - wlo.z < 0.1:
		return  # no room on this footprint
	var wall_mat := ModelKit.surface(ctx["wall"], str((s["body"] as Dictionary).get("walls", "boards")))
	if lo.y <= 0.0:
		ModelKit.box(root, wlo - Vector3(0.03, 0, 0.03), Vector3(whi.x + 0.03, PLINTH, whi.z + 0.03),
			ModelKit.surface(STONE, "stone", 0.3))
	ModelKit.box(root, Vector3(wlo.x, maxf(wlo.y, PLINTH * 0.5), wlo.z), whi, wall_mat)
	var r: Dictionary = s["roof"]
	var roof_mat := ModelKit.surface(Color.html(str(f.get("roof", r.get("color", "#8e3b2c")))),
		str(r.get("style", "shingles")), 0.0)
	var rise := minf(whi.x - wlo.x, whi.z - wlo.z) * 0.35
	ModelKit.roof(root, "gable", wlo, whi, rise, 0.05, roof_mat, wall_mat)
	var trim := Color.html(str(s.get("trim", "#f3eee2")))
	# Built like the body it joins: corner boards up its outer corners and a frieze under its eaves.
	var board := 0.028 * BuildingSpec.look_of("trim")
	var other := Vector2(wlo.x, whi.z) if front else Vector2(whi.x, wlo.z)
	for corner: Vector2 in [other, Vector2(whi.x, whi.z)]:
		ModelKit.box(root, Vector3(corner.x - board, wlo.y, corner.y - board), Vector3(corner.x + board, whi.y,
			corner.y + board), ModelKit.paint(trim))
	ModelKit.box(root, Vector3(wlo.x - 0.012, whi.y - FRIEZE * 0.7, wlo.z - 0.012), Vector3(whi.x + 0.012, whi.y,
		whi.z + 0.012), ModelKit.paint(trim))
	# A window in its outer wall.
	var y := wlo.y + h * 0.55
	var w := minf(0.16, h * 0.35)
	if front:
		var x := (wlo.x + whi.x) / 2.0
		ModelKit.box(root, Vector3(x - w / 2 - 0.02, y - w / 2 - 0.02, whi.z), Vector3(x + w / 2 + 0.02,
			y + w / 2 + 0.02,
			whi.z + 0.02), ModelKit.paint(trim))
		ModelKit.box(root, Vector3(x - w / 2, y - w / 2, whi.z + 0.02), Vector3(x + w / 2, y + w / 2, whi.z + 0.03),
			ModelKit.glass())
	else:
		var z := (wlo.z + whi.z) / 2.0
		ModelKit.box(root, Vector3(whi.x, y - w / 2 - 0.02, z - w / 2 - 0.02), Vector3(whi.x + 0.02, y + w / 2 + 0.02,
			z + w / 2 + 0.02), ModelKit.paint(trim))
		ModelKit.box(root, Vector3(whi.x + 0.02, y - w / 2, z - w / 2), Vector3(whi.x + 0.03, y + w / 2, z + w / 2),
			ModelKit.glass())


## An open-sided shelter against the side wall: two posts and a sloping plank roof, hay stacked under it.
static func _lean_to(ctx: Dictionary, f: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var lo: Vector3 = ctx["lo"]
	var hi: Vector3 = ctx["hi"]
	var depth := minf(float(f.get("depth", 0.34)), float(ctx["fw"]) - 0.08 - hi.x)
	if depth < 0.12:
		return
	var z0 := lo.z + 0.04
	var z1 := hi.z - 0.04
	var high := lo.y + (hi.y - lo.y) * 0.8
	var low := high - depth * 0.55
	var x1 := hi.x + depth
	var wood := ModelKit.paint(WOOD)
	for z: float in [z0 + 0.02, z1 - 0.02]:
		ModelKit.box(root, Vector3(x1 - 0.05, 0, z - 0.02), Vector3(x1 - 0.01, low, z + 0.02), wood)
	var plank := ModelKit.box(root, Vector3(-depth / 2.0 - 0.04, -0.015, -(z1 - z0) / 2.0 - 0.03),
		Vector3(depth / 2.0 + 0.04, 0.015, (z1 - z0) / 2.0 + 0.03), ModelKit.surface(Color("#9a6b45"), "boards", 0.0))
	if plank != null:
		plank.position = Vector3(hi.x + depth / 2.0, (high + low) / 2.0, (z0 + z1) / 2.0)
		plank.rotation.z = -atan2(high - low, depth)
	for k in 2:
		var at := Vector3(hi.x + depth * 0.45, 0.0, lerpf(z0 + 0.12, z1 - 0.12, k))
		ModelKit.box(root, at + Vector3(-0.1, 0, -0.08), at + Vector3(0.1, 0.13, 0.08), ModelKit.paint(HAY))


## A yard on the footprint around the building: the farm's lawn carried inside the fence (ModelKit.yard_material,
## the owner's pick), a trodden earth path from the gate to the door, straw lying about on a rough one, and a fence.
static func _yard(ctx: Dictionary, f: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var fw: float = ctx["fw"]
	var fd: float = ctx["fd"]
	var inset := 0.06
	var ground := str(f.get("ground", "dirt"))
	ModelKit.box(root, Vector3(inset, 0, inset), Vector3(fw - inset, 0.012, fd - inset), ModelKit.yard_material(),
		false)
	if f.get("bare", false):
		# Bare earth inside the fence (a garden that is dug, the Gopher Garden: the owner's pick, 3 Dec), a rim of
		# the lawn left along the fence's foot.
		ModelKit.box(root, Vector3(inset + BARE_RIM, 0.012, inset + BARE_RIM), Vector3(fw - inset - BARE_RIM, 0.017,
			fd - inset - BARE_RIM), ModelKit.surface(GROUNDS[ground], "plaster", 0.0), false)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str((ctx["it"] as Dictionary).get("id", ""))) + 3
	if float(ctx["bw"]) > 0.0:
		# The path the animals and the farmer wear from the gate (the middle of the front fence) to the door (the
		# middle of the building's front), in the yard's own earth: ragged, a row of worn patches.
		var earth: Color = GROUNDS["dirt" if ground == "grass" else ground]
		var centre: Vector3 = ctx["centre"]
		var door := Vector3(centre.x, 0.0, centre.z + float(ctx["bd"]) / 2.0)
		var gate := Vector3(fw / 2.0, 0.0, fd - inset)
		var steps := maxi(int(ceil(door.distance_to(gate) / PATH_STEP)), 1)
		for k in steps + 1:
			var p := door.lerp(gate, float(k) / steps) + Vector3(rng.randf_range(-0.03, 0.03), 0.012, 0.0)
			var r := rng.randf_range(PATH_WIDTH.x, PATH_WIDTH.y)
			var worn := ModelKit.cylinder(root, p, r, 0.003, ModelKit.surface(earth, "plaster", 0.0), r * 0.9, 8)
			worn.scale.x = 1.0 + rng.randf() * 0.3
			worn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if f.get("rough", false):
		for k in ROUGH_TUFTS:
			var p := Vector3(rng.randf_range(inset + 0.15, fw - inset - 0.15), 0.012, rng.randf_range(inset + 0.15,
				fd - inset - 0.15))
			var wisp := ModelKit.box(root, Vector3(-0.07, 0, -0.006), Vector3(0.07, 0.008, 0.006),
				ModelKit.paint(HAY.lightened(0.1)), false)
			wisp.position = p
			wisp.rotation.y = rng.randf() * PI
	var fence := str(f.get("fence", "rail"))
	var col := FENCE if fence == "picket" else RAIL
	var mat := ModelKit.paint(FarmParts.paint_of(col))   # (the gate as its fence: FarmParts paints both)
	var corners := [Vector3(inset, 0, inset), Vector3(fw - inset, 0, inset), Vector3(fw - inset, 0, fd - inset),
		Vector3(inset, 0, fd - inset)]
	for k in 4:
		var a: Vector3 = corners[k]
		var b: Vector3 = corners[(k + 1) % 4]
		if k == 2:
			# A gate in the front fence.
			var mid := (a + b) / 2.0
			var gap := (b - a).normalized() * 0.22
			(ctx["yard"] as Array).append_array(FarmParts.run_parts(a, mid - gap, fence, col))
			(ctx["yard"] as Array).append_array(FarmParts.run_parts(mid + gap, b, fence, col))
			# Its gate posts stand taller, with caps; the gate hangs ajar on the nearer one.
			for post: Vector3 in [mid - gap, mid + gap]:
				FarmParts.fence_post(root, post, FarmParts.POST_HALF, FarmParts.GATE_POST_TALL, mat, mat)
			var gate := Node3D.new()
			gate.position = mid + gap
			gate.rotation.y = -0.6
			root.add_child(gate)
			var wide := gap.length() * 1.85
			for bar: float in GATE_BARS:
				var y := FarmParts.POST_TALL * bar
				ModelKit.box(gate, Vector3(-wide, y, -0.012), Vector3(0, y + 0.03, 0.012), mat)
			for end: float in [0.0, 1.0]:
				ModelKit.box(gate, Vector3(-wide * end - 0.014, 0.04, -0.014), Vector3(-wide * end + 0.014,
					FarmParts.POST_TALL, 0.014), mat)
		else:
			(ctx["yard"] as Array).append_array(FarmParts.run_parts(a, b, fence, col))


## A duck house on the bank of a Duck Pond (which has no walls of its own): a boarded house on legs under a red
## roof, a ramp down to the water; with `tiers` 2 it stands on tall stilts with a second, smaller house on top
## of the first, over a little pent roof.
static func _duck_house(ctx: Dictionary, f: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var spot := BuildingSpec.yard_spot(f, ctx["fw"], ctx["fd"]) if f.has("at") else Vector2(0.82 * float(ctx["fw"]),
		0.2 * float(ctx["fd"]))
	var p := Vector3(spot.x, 0, spot.y)
	var tiers := int(f.get("tiers", 1))
	var legs := 0.15 if tiers == 1 else 0.3
	var boards := ModelKit.surface(Color("#e9d7a8"), "boards")
	var roof_mat := ModelKit.surface(Color("#b5492f"), "shingles", 0.0)
	var half := Vector3(DUCK_HOUSE.x, 0, DUCK_HOUSE.z)
	for k in 4:
		var leg := p + Vector3((k % 2 * 2 - 1) * (half.x - 0.03), 0, (k / 2 * 2 - 1) * (half.z - 0.03))
		ModelKit.box(root, leg + Vector3(-0.018, 0, -0.018), leg + Vector3(0.018, legs, 0.018), ModelKit.paint(WOOD))
	ModelKit.box(root, p + Vector3(-half.x - 0.03, legs - 0.02, -half.z - 0.03), p + Vector3(half.x + 0.03, legs,
		half.z + 0.03), ModelKit.surface(WOOD, "boards"))
	var ramp := ModelKit.box(root, Vector3(-0.06, -0.008, 0), Vector3(0.06, 0.008, legs * 1.7),
		ModelKit.surface(WOOD, "boards"))
	ramp.position = p + Vector3(0, legs - 0.01, half.z + 0.02)
	ramp.rotation.x = atan2(legs, legs * 1.4)
	var y := legs
	for tier in tiers:
		var narrow := 1.0 if tier == 0 else 0.76
		var lo := p + Vector3(-half.x * narrow, y, -half.z * narrow)
		var hi := p + Vector3(half.x * narrow, y + DUCK_HOUSE.y, half.z * narrow)
		ModelKit.box(root, lo, hi, boards)
		# (the way in: a dark round-topped hole on the front)
		ModelKit.box(root, Vector3(p.x - 0.05, y + 0.02, hi.z), Vector3(p.x + 0.05, y + DUCK_HOUSE.y * 0.6, hi.z + 0.004),
			ModelKit.paint(DARK), false)
		if tier < tiers - 1:
			ModelKit.roof(root, "hip", lo, hi, SKIRT_PITCH * half.z, 0.05, roof_mat, boards)
			y = hi.y + 0.03
		else:
			ctx["top"] = ModelKit.roof(root, "gable", lo, hi, half.z * narrow * 0.85, 0.05, roof_mat, boards)
			ctx["upper_lo"] = lo
			ctx["upper_hi"] = hi


## A little house of the building's own kind standing in its yard (a second coop, a small hutch): walls in the
## building's colours on stub legs (`stilts`) under its own kind of roof, a dark way in at the front. A building
## grows by its body growing and one of these joining it (docs/WORLD.md), so it is always smaller than the body.
static func _hut(ctx: Dictionary, f: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var s: Dictionary = ctx["spec"]
	var spot := BuildingSpec.yard_spot(f, ctx["fw"], ctx["fd"])
	var half := Vector2(float(f.get("w", BuildingSpec.HUT.x)), float(f.get("d", BuildingSpec.HUT.y))) / 2.0
	var legs := float(f.get("stilts", 0.0))
	var lo := Vector3(spot.x - half.x, legs, spot.y - half.y)
	var hi := Vector3(spot.x + half.x, legs + float(f.get("h", BuildingSpec.HUT.z)), spot.y + half.y)
	var wall_mat := ModelKit.surface(ctx["wall"], str((s["body"] as Dictionary).get("walls", "boards")))
	for corner: Vector2 in [Vector2(lo.x, lo.z), Vector2(hi.x, lo.z), Vector2(hi.x, hi.z), Vector2(lo.x, hi.z)]:
		var inward := Vector2(spot.x - corner.x, spot.y - corner.y).sign() * 0.04
		ModelKit.box(root, Vector3(corner.x + inward.x - 0.022, 0, corner.y + inward.y - 0.022),
			Vector3(corner.x + inward.x + 0.022, legs, corner.y + inward.y + 0.022), ModelKit.paint(WOOD))
	ModelKit.box(root, lo, hi, wall_mat)
	var r: Dictionary = s["roof"]
	var roof_mat := ModelKit.surface(Color.html(str(r.get("color", "#8e3b2c"))), str(r.get("style", "shingles")), 0.0)
	var top := ModelKit.roof(root, str(r.get("type", "gable")), lo, hi,
		float(r.get("pitch", 0.7)) * minf(half.x, half.y), HUT_OVER, roof_mat, wall_mat)
	ModelKit.box(root, Vector3(spot.x - half.x * HUT_DOOR, lo.y + 0.02, hi.z), Vector3(spot.x + half.x * HUT_DOOR,
		lerpf(lo.y, hi.y, 0.85), hi.z + 0.006), ModelKit.paint(DARK), false)
	ctx["top"] = maxf(float(ctx.get("top", 0.0)), top)
	BuildingDress.shade_pool(root, Vector3(spot.x, 0, spot.y), half * 2.0 + Vector2(0.3, 0.3))


## A straw hive (a skep) on its little stand, `scale` times its size: `rings` coils of straw tapering to a knob,
## its way in over a landing board at the front. The yard's lead hive (`cap`) wears a small shingled hat and has
## a second way in higher up. A beehive grows by its lead hive growing and smaller ones joining it (the owner,
## 25 Nov: never one big clunky building), so each hive here is the same few shapes at another size.
static func _skep(ctx: Dictionary, f: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var spot := BuildingSpec.yard_spot(f, ctx["fw"], ctx["fd"])
	var it: Dictionary = ctx["it"]
	var s := float(f.get("scale", 1.0))
	var rings := int(f.get("rings", SKEP_RINGS))
	var straw: Color = ctx["wall"]
	var wood := ModelKit.surface(WOOD, "boards", 0.2)
	var at := Vector3(spot.x, 0, spot.y)
	var legs := float(f.get("legs", SKEP_LEGS)) * s
	var half := SKEP_R * SKEP_DECK * s
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var leg := at + Vector3(corner.x * (half - 0.03 * s), 0, corner.y * (half - 0.03 * s))
		ModelKit.box(root, leg + Vector3(-0.02, 0, -0.02) * s, leg + Vector3(0.02 * s, legs, 0.02 * s), wood)
	ModelKit.box(root, at + Vector3(-half, legs, -half), at + Vector3(half, legs + SKEP_BOARD * s, half + 0.05 * s),
		wood)
	var y := legs + SKEP_BOARD * s
	var foot := y
	var r := SKEP_R * s
	for k in rings:
		var next := r * (SKEP_TAPER if k < rings - 2 else SKEP_CROWN)
		ModelKit.cylinder(root, at + Vector3(0, y, 0), r, SKEP_COIL * s,
			ModelKit.paint(straw if k % 2 == 0 else straw.darkened(SKEP_BAND)), next, SKEP_SIDES)
		y += SKEP_COIL * s
		r = next
	if bool(f.get("cap", false)):
		# (What a maxed building wears goes on the lead hive: the gold band as a collar under its hat, the star
		# over it: BuildingDress "crown" reads these corners.)
		ctx["upper_lo"] = at + Vector3(-r, y - 0.08, -r)
		ctx["upper_hi"] = at + Vector3(r, y + FRIEZE + 0.09, r)
		ModelKit.cylinder(root, at + Vector3(0, y + 0.07, 0), SKEP_R * s, SKEP_HAT * s,
			ModelKit.surface(Color.html(str(it.get("roof", "#c98a1a"))), "shingles"), 0.0, 8)
		y += 0.07 + SKEP_HAT * s
		_skep_door(root, at, foot + SKEP_COIL * 3.0 * s, SKEP_R * s * pow(SKEP_TAPER, 3.0), s, wood, false)
	else:
		ModelKit.ball(root, at + Vector3(0, y, 0), r * 0.9, ModelKit.paint(straw), Vector3(1.0, 0.7, 1.0))
		y += r * 0.6
	_skep_door(root, at, foot, SKEP_R * s, s, wood, true)
	ctx["top"] = maxf(float(ctx.get("top", 0.0)), y)
	BuildingDress.shade_pool(root, at, Vector2.ONE * (SKEP_R * 2.0 * s + 0.3))


## A skep's way in at height `y`, where it is `r` round: a dark arch at the front, over a landing board (`board`).
static func _skep_door(root: Node3D, at: Vector3, y: float, r: float, s: float, wood: Material,
		board: bool) -> void:
	ModelKit.box(root, at + Vector3(-0.035 * s, y + 0.012 * s, r * 0.82), at + Vector3(0.035 * s, y + 0.07 * s,
		r * 0.97 + 0.004), ModelKit.paint(DARK), false)
	if board:
		ModelKit.box(root, at + Vector3(-0.05 * s, y - 0.004, r * 0.9), at + Vector3(0.05 * s, y + 0.008, r + 0.075 * s),
			wood)


## Legs under a raised floor (blueprints E to H): a square post at each corner, a cross brace on the two sides
## the camera sees, and the floor's edge board round the top.
static func _stilts(ctx: Dictionary, lo: Vector2, hi: Vector2, lift: float) -> void:
	var root: Node3D = ctx["root"]
	var wood := ModelKit.paint(WOOD)
	var a := Vector2(lo.x + STILT_IN, lo.y + STILT_IN)
	var b := Vector2(hi.x - STILT_IN, hi.y - STILT_IN)
	for corner: Vector2 in [a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]:
		ModelKit.box(root, Vector3(corner.x - STILT_POST, 0, corner.y - STILT_POST),
			Vector3(corner.x + STILT_POST, lift, corner.y + STILT_POST), wood)
	if lift >= STILT_BRACED:
		var top := lift - STILT_RIM
		_beam(root, Vector3(a.x, 0.02, b.y), Vector3(b.x, top, b.y), STILT_BRACE, wood)   # (the front)
		_beam(root, Vector3(b.x, 0.02, a.y), Vector3(b.x, top, b.y), STILT_BRACE, wood)   # (the right side)
	ModelKit.box(root, Vector3(lo.x - STILT_RIM_OUT, lift - STILT_RIM, lo.y - STILT_RIM_OUT),
		Vector3(hi.x + STILT_RIM_OUT, lift, hi.y + STILT_RIM_OUT), ModelKit.surface(WOOD.lightened(0.12), "boards", 0.2))


## A covered deck across a raised building's front (blueprints E to H): boards at the floor's height on legs of its
## own, a railing round its open sides with a gap where the ramp comes up, two posts and a pent roof under the eave.
static func _deck(ctx: Dictionary, f: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var lo: Vector3 = ctx["lo"]
	var hi: Vector3 = ctx["hi"]
	var depth := _deck_depth(ctx)
	var y := float(ctx["lift"])
	var z1 := hi.z + depth
	_stilts(ctx, Vector2(lo.x, hi.z), Vector2(hi.x, z1), y)
	var rail := ModelKit.paint(Color("#f3eee2"))
	var gap := DECK_GAP / 2.0
	var mid := (lo.x + hi.x) / 2.0
	for run: Array in [[Vector3(lo.x, y, z1), Vector3(mid - gap, y, z1)],
			[Vector3(mid + gap, y, z1), Vector3(hi.x, y, z1)],
			[Vector3(lo.x, y, hi.z), Vector3(lo.x, y, z1)], [Vector3(hi.x, y, hi.z), Vector3(hi.x, y, z1)]]:
		_rail(root, run[0], run[1], DECK_RAIL, rail)
		_rail(root, run[0], run[1], DECK_RAIL * 0.45, rail)
	if not bool(f.get("roof", true)):
		return
	var eave := hi.y - DECK_UNDER
	var post_top := eave - depth * DECK_PITCH
	for x: float in [lo.x + DECK_POST, hi.x - DECK_POST]:
		ModelKit.box(root, Vector3(x - DECK_POST, y, z1 - DECK_POST * 2.0), Vector3(x + DECK_POST, post_top, z1), rail)
	var roof := ModelKit.box(root, Vector3(-(hi.x - lo.x) / 2.0 - DECK_OVER, -0.015, -depth / 2.0 - DECK_OVER),
		Vector3((hi.x - lo.x) / 2.0 + DECK_OVER, 0.015, depth / 2.0 + DECK_OVER),
		ModelKit.surface(Color.html(str(((ctx["spec"] as Dictionary)["roof"] as Dictionary).get("color", "#8e3b2c"))),
		str(((ctx["spec"] as Dictionary)["roof"] as Dictionary).get("style", "shingles")), 0.0))
	if roof != null:
		roof.position = Vector3(mid, (eave + post_top) / 2.0 + 0.015, hi.z + depth / 2.0)
		roof.rotation.x = atan(DECK_PITCH)


## How deep this size's front deck is (0 without one): the ramp starts past it.
static func _deck_depth(ctx: Dictionary) -> float:
	for f: Dictionary in (ctx["spec"] as Dictionary).get("features", []):
		if f.get("type") == "deck":
			return float(f.get("depth", DECK_DEPTH))
	return 0.0


static func _rail(root: Node3D, a: Vector3, b: Vector3, y: float, mat: Material) -> void:
	var lo := Vector3(minf(a.x, b.x) - 0.012, a.y + y, minf(a.z, b.z) - 0.012)
	var hi := Vector3(maxf(a.x, b.x) + 0.012, a.y + y + 0.03, maxf(a.z, b.z) + 0.012)
	ModelKit.box(root, lo, hi, mat)


## The ground the yard of this size is laid in (its yard feature's `ground`: dirt, straw, grass or mud).
static func _yard_ground(ctx: Dictionary) -> String:
	for f: Dictionary in (ctx["spec"] as Dictionary).get("features", []):
		if str(f.get("type", "")) == "yard":
			return str(f.get("ground", "dirt"))
	return "dirt"


## A yard's own ground inside the fence, `edge` in from it: a soft-edged patch of the animal's ground (none for
## grass: the lawn is its ground), with what lies on it: straw, pebbles in earth, wet hollows in mud.
static func _own_ground(root: Node3D, fw: float, fd: float, edge: float, ground: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(ground) + int(fw * 100.0)
	if ground != "grass":
		var earth := ModelKit.surface(GROUNDS[ground], "plaster", 0.0)
		ModelKit.box(root, Vector3(edge, 0.012, edge), Vector3(fw - edge, 0.018, fd - edge), earth, false)
		for k in OWN_EDGE_BITES:   # rounds along the sides break the straight edge
			var t := rng.randf()
			var side := k % 4
			var x := lerpf(edge, fw - edge, t) if side < 2 else (edge if side == 2 else fw - edge)
			var z := (edge if side == 0 else fd - edge) if side < 2 else lerpf(edge, fd - edge, t)
			ModelKit.cylinder(root, Vector3(x, 0.012, z), rng.randf_range(0.08, 0.16), 0.006, earth, -1.0, 10)
	for k in OWN_SPECKS:
		var at := Vector3(rng.randf_range(edge, fw - edge), 0.018, rng.randf_range(edge, fd - edge))
		match ground:
			"straw":
				var wisp := ModelKit.box(root, Vector3(-0.05, 0, -0.008), Vector3(0.05, 0.008, 0.008),
					ModelKit.paint(GROUNDS["straw"].lightened(0.25)), false)
				wisp.position = at
				wisp.rotation.y = rng.randf() * PI
			"mud":
				if k % 4 == 0:
					ModelKit.cylinder(root, at, rng.randf_range(0.07, 0.14), 0.004,
						ModelKit.paint(GROUNDS["mud"].darkened(0.3), 0.6), -1.0, 10)
			"dirt":
				if k % 2 == 0:
					ModelKit.ball(root, at, rng.randf_range(0.012, 0.022), ModelKit.paint(Color("#a59c8c")),
						Vector3(1.0, 0.6, 1.0))
			_:
				if k % 3 == 0:   # worn patches in the grass
					ModelKit.cylinder(root, at - Vector3(0, 0.004, 0), rng.randf_range(0.06, 0.12), 0.004,
						ModelKit.surface(GROUNDS["dirt"], "plaster", 0.0), -1.0, 10)
