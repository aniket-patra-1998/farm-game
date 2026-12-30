class_name DecorModel
extends RefCounted
## Every decoration in 3D, by id: paths, fences, hedges and walls that join up with their neighbours'
## lines, hay, a scarecrow, a well, a fountain, a gazebo, gnomes, flamingos... The farmhouse and log cabin
## are buildings (BuildingModel); the countryside trees share TreeModel and the pine. The farm loads this by
## path (Objects3D.decor_model()) only when a look must be built, which a look kept by ModelStore never needs.
## The node's origin is the footprint's back corner; `o` is the placed object (a mastery sign's crop, a bunch's flower).

const SONGBIRD := 0.13          # a wild bird on a decoration, beak to tail (tiles; owner, 17 Dec: a bit smaller)
const WOOD := DecorPaint.WOOD
const DARK_WOOD := DecorPaint.DARK_WOOD
const TROUGH_DECOR := Vector3(0.66, 0.24, 0.3)   # a placed water trough: length, height, width (tiles)
const STONE := DecorPaint.STONE
const LAMP_SHADER := "res://shaders/lamp3d.gdshader"
const WHITE := DecorPaint.WHITE
const HAY := DecorPaint.HAY
const LEAF := DecorPaint.LEAF
## Every decoration with a model here (tests check the catalog's decorations against it).
const IDS := ["farmhouse", "log_cabin", "dirt_path", "brick_path", "stone_path", "wooden_fence", "white_picket_fence",
	"tall_wooden_fence", "wooden_gate", "hedge", "stone_wall", "hay_bale", "haystack", "scarecrow", "water_trough",
	"bonfire", "wheelbarrow",
	"water_well", "flower_bed", "pink_flamingo", "bench", "birdhouse", "birdbath", "picnic_table", "garden_gnome",
	"lamp_post", "sundial", "small_pond", "fountain", "arbor", "wooden_bridge", "gazebo", "pine_tree", "oak_tree",
	"maple_tree", "willow_tree", "mastery_sign", "mailbox", "farm_stand", "perfect_bunch",
	"farm_arch", "hedge_arch", "stone_arch", "stone_urn", "stone_pillar", "ball_topiary",
	"spiral_topiary", "rain_barrel", "produce_crates", "chicken_statue", "sheep_statue", "pig_statue", "cow_statue",
	"horse_statue",
	"lion_statue", "royal_banner_post", "royal_lamp_post", "royal_topiary", "castle_wall", "castle_wall_tower",
	"royal_throne", "royal_carriage", "golden_fountain", "royal_arch",
	"hot_air_balloon", "clock_tower", "stone_castle"]   # (the last three: PrestigeModel)
const STATUE_SHADER := "res://shaders/statue3d.gdshader"
const LICENSED := "res://art/licensed/%s.obj"   # not-ui (a bought model's file: never in git, tools/make_statue.py)
const LANDMARK_STAR := 0.4   # a finished landmark's star: bigger than any building's (BuildingDress.STAR_R)
const CARVED := {"lion_statue": Vector3(0.62, 0.74, 0.4)}   # not-ui (a carved statue: long, tall, wide, in tiles)
const STATUE_STONE := [Color("#46494c"), Color("#7c7f82")]   # a stone statue from its shade to its light
const STATUE_LONG := 0.8     # the animal's length as it stands, in tiles (a tall one: its height by STATUE_TALL)
const STATUE_TALL := 1.15     # ..so a horse is not a giant beside a pig
const PLINTH_ROOM := 0.045     # the plinth reaches this far past the animal, each way
const PLINTH_GOLD := Color("#e2ac2c")   # the gold bands round a statue's plinth
const PLINTH_BAND := 0.035    # ..each this tall
const PLINTH_UNDER := 0.82    # ..under this much of its length and width (its feet stand inside its outline)
const PLINTH_TOP := 0.46      # a statue's plinth, its top
const BLOOMS := [Color("#f06a9a"), Color("#f6cf3a"), Color("#fbf3e3"), Color("#9a6ad6"), Color("#e8503c")]
const POT := Color("#b5613c")   # terracotta
const ARCH_SPAN := 0.4      # an arch's posts stand this far each side of its middle (the way through is along x)
const ARCH_SEGMENTS := 10   # pieces round a rounded arch
const HEDGE_ARCH_IN := 0.3       # a hedge arch's way through reaches this far each side of its middle
const ARCH_SPRING := 0.85        # a hedge or stone arch's posts stand this tall, where the arch starts to turn
const STONE_ARCH_IN := 0.3       # a stone arch's way through, as the hedge arch's
const STONE_ARCH_PIECES := 11    # ..and the cut stones turned over it (odd: the middle one is the keystone)
const HEDGE_ARCH_CLUMPS := 14    # clumps of leaves round each face of its ring, and over its top
const SMALL_CLUMP := 0.16        # a clump of a potted plant's leaves, across..
const IVY_CLUMP := 0.1           # ..and of ivy's
const TOPIARY_CLUMP := 0.15      # a clump of a clipped bush's leaves, across
const TOPIARY_CLUMPS := 190.0    # ..and how many over one of its balls, for each unit of the ball's radius
const IVY_UP := Vector2(0.03, 0.3)   # how high up a planter its ivy's clumps sit (the top: fully lit)
const POT_LEAF_RING := Vector2(0.03, 0.12)   # how far out a potted plant's clumps sit (the rim: least lit)
const HEDGE_ARCH_TUFTS := 9      # ..with this many tufts round each face of its ring
const HEDGE_ARCH_CLIP := 0.045   # ..whose outer edges are clipped off this far
const ARCH_SWEEP := 24           # steps round a smooth arch's half circle
const RANCH_SPAN := 0.46    # a ranch arch's posts stand at its tile's edges, where a fence's rails end



const HOUSE_AT := 0.5       # how high a birdhouse's landing board stands on its post, in tiles
const HOMES := ["farmhouse", "log_cabin"]
const SHARP := ["stone_arch"]   # built of many stones: cut edges would cost more triangles than they show
const SOFTEN := DecorPaint.SOFTEN   # a decoration's boxes have this much of their thinnest side cut from each edge
const BROWN_DUCK := Color("#80593a")   # the small pond's other duck, over the white one's colours
const BATH_STONE := Color("#bdb6a6")   # the warm stone a birdbath is turned from (mixed with its own colour)
const SANDSTONE := Color("#8f8167")   # a sundial's warm carved stone (mixed with its own colour)
const BRONZE := Color("#8a6a34")      # aged bronze: a sundial's plate and gnomon, a finial, a mailbox's handle
const PATINA := Color("#5e8a72")      # the green on old bronze's edge
const FLAG_RED := Color("#c8352b")
const CHALKBOARD := Color("#34453a")
## A fountain's sheet of water, from its upper bowl's lip down to the basin's water (radius, height pairs).
const FOUNTAIN_FALL := [Vector2(0.27, 0.666), Vector2(0.305, 0.66), Vector2(0.325, 0.63), Vector2(0.335, 0.55),
	Vector2(0.345, 0.42), Vector2(0.355, 0.3), Vector2(0.365, 0.19)]
const BED_BLOOM := 0.5    # a painted flower in a flower bed, of one on its own tile (PaintedBloom.add)..
const BED_ROW_LOWER := 0.05   # ..that much smaller each row nearer the front
const POT_BLOOM := 0.38   # ..in a pot or urn..
const BUNCH_BLOOM := 0.42 # ..in a bunch..
const ARBOR_BLOOM := 0.26 # ..and climbing an arbor
const URN_BLOOMS := 0.5   # how high an urn's flower heads sit: on top of its leaves, not down in them
const ARBOR_CLUMP := 0.13 # a clump of an arbor's climbing leaves, across
const BED_TUFT := 0.6     # the lawn's grass (Tufts) between a bed's flowers, of a lawn tuft..
const FOOT_TUFT := 0.85   # ..round a decoration's foot..
const SPROUT_TUFT := 0.4  # ..and coming up in a barrow's soil
const BANK_TUFTS := 16    # tufts round a pond's or fountain's bank
const GAZEBO_ROOF := Color("#3f6a6c")   # a deep teal: the old sky-blue read pale in the sun
## A gazebo's turned baluster: radius, height pairs from its foot.
const BALUSTER := [Vector2(0.0, 0.0), Vector2(0.016, 0.0), Vector2(0.016, 0.02), Vector2(0.01, 0.05),
	Vector2(0.018, 0.13), Vector2(0.01, 0.22), Vector2(0.015, 0.25), Vector2(0.015, 0.28), Vector2(0.0, 0.28)]
const BATH_SIDES := 20      # sides of a birdbath's turned stone
const WATER_LIFT := 0.012   # water stands this far above the rim it fills, never level with it (flicker)
## Decorations that bend in the wind, and how much (paint3d sway, by height above their foot): only soft, loose
## things (flowers, a scarecrow's rags); anything solid or clipped (an arbor, a haystack, a hedge) stands still.
const SWAY_BY_ID := {"scarecrow": 0.08, "flower_bed": 0.6, "perfect_bunch": 0.5}
static var _glows := {}   # colour -> glowing material




## The decoration whose model `it` is drawn with: its own, or the one it is a colour or a finish of (the
## catalog's `like`: a pink hay bale is a hay bale in pink, with no code of its own).
static func model_id(it: Dictionary) -> String:   # (a pack look's own file aside: the original it stands in as)
	return str(it.get("like", it.get("fallback", it.get("id", ""))))


static func build(it: Dictionary, fp: Vector2i, o: Dictionary) -> Node3D:
	if it.has("pack"):
		# A look from the LowPoly_Farm_02 pack (docs/ASSETS.md, "Licensed models"): its file, made in our colours
		# and scale by tools/pack_import.gd, is never in git. Where it is missing (a build without the licensed
		# files) the decoration it is a variant of is drawn in its place, whole.
		var path := DecorationDef.LICENSED % str(it["id"])
		if ResourceLoader.exists(path):
			var model := (load(path) as PackedScene).instantiate() as Node3D
			ModelKit.adopt(model)   # (its lantern glass and paint: the kit's own, live with the hour)
			model.position = Vector3(fp.x / 2.0, 0, fp.y / 2.0)
			var holder := Node3D.new()
			holder.add_child(model)
			return holder
		it = Game.item_data(str(it["fallback"]))
		fp = Game.footprint(str(it["id"]))
	if model_id(it) in HOMES:
		return _build(it, fp, o)   # (a home is a building, painted as the buildings are)
	return ModelKit.styled(true, 0.0 if model_id(it) in SHARP else SOFTEN, func() -> Node3D: return _build(it, fp, o))


static func _build(it: Dictionary, fp: Vector2i, o: Dictionary) -> Node3D:
	var id := model_id(it)
	var own_colour := it.has("like")   # (a colour of another: painted in its catalog colour where the first is not)
	if id in HOMES:
		# The farmhouse grows with the farmer (its stage is in its look: Objects3D.shows_of); a picture of it, and
		# the cabin, are the first.
		var shows := str(o.get("crop", ""))
		var stage := int(shows.trim_prefix(Objects3D.STAGE)) if shows.begins_with(Objects3D.STAGE) else 1
		return ModelKit.bake(BuildingSpec.model().build(it, fp, maxi(stage, 1)))
	if Game.links.group_of(id) != "":
		# Fences, hedges, walls and paths are drawn joined up by the LinkLayer; alone (a sheet, a size guide)
		# one is a straight piece.
		var piece := Node3D.new()
		piece.position = Vector3(0.5, 0, 0.5)
		piece.add_child(LinkModels.node(it, LinkShape.Kind.STRAIGHT, 0))
		var alone := Node3D.new()
		alone.add_child(piece)
		return ModelKit.bake(alone)
	var root := Node3D.new()
	var c := Vector3(fp.x / 2.0, 0, fp.y / 2.0)
	var col := Color.html(str(it.get("color", "#a8743f")))
	match id:
		"hay_bale":
			# A round bale lying on its side: its rolled-up layers showing as rings on the ends, two twine
			# bands, and loose straw sticking out and lying round its foot.
			var hay := col if own_colour else HAY
			var bale := ModelKit.cylinder(root, Vector3.ZERO, 0.2, 0.36, ModelKit.paint(hay), -1.0, 16)
			bale.rotation.x = PI / 2.0
			bale.position = c + Vector3(0, 0.2, 0)
			for z: float in [-0.181, 0.181]:
				for k in 3:
					var ring := ModelKit.cylinder(root, Vector3.ZERO, 0.17 - 0.05 * k, 0.004,
						ModelKit.paint(hay.darkened(0.08 + 0.05 * k)), -1.0, 14)
					ring.rotation.x = PI / 2.0
					ring.position = c + Vector3(0, 0.2, z + signf(z) * 0.002 * (k + 1))
			for z: float in [-0.08, 0.08]:
				var band := ModelKit.cylinder(root, Vector3.ZERO, 0.205, 0.02, ModelKit.paint(Color("#a8743f")), -1.0, 16)
				band.rotation.x = PI / 2.0
				band.position = c + Vector3(0, 0.2, z)
			_straw(root, c, 0.24, 0.32, 18, id)
		"haystack":
			# A stack built up round a pole in rounded layers, each a little narrower, thatched with strands that
			# hang down its sides, straw scattered at its foot and a pitchfork leaning on it.
			for k in 4:
				var r := 0.38 - 0.06 * k
				ModelKit.ball(root, c + Vector3(0, 0.1 + 0.13 * k, 0), r, ModelKit.paint(HAY.darkened(0.08 - 0.025 * k)),
					Vector3(1, 0.55, 1))
			ModelKit.ball(root, c + Vector3(0, 0.5, 0), 0.17, ModelKit.paint(HAY.lightened(0.05)), Vector3(1, 0.9, 1))
			var rng := _rng(id)
			for k in 40:   # strands hanging down the sides
				var ang := TAU * k / 40.0 + rng.randf_range(-0.05, 0.05)
				var lay := rng.randi_range(0, 3)
				var r := (0.38 - 0.06 * lay) * 0.97
				var strand := ModelKit.box(root, Vector3(-0.006, -0.09, -0.002), Vector3(0.006, 0.0, 0.002),
					ModelKit.paint(HAY.darkened(rng.randf_range(0.0, 0.2))), false)
				strand.position = c + Vector3(cos(ang) * r, 0.1 + 0.13 * lay, sin(ang) * r)
				strand.rotation = Vector3(sin(ang) * 0.5, -ang, -cos(ang) * 0.5)
			ModelKit.cylinder(root, c + Vector3(0, 0.56, 0), 0.015, 0.14, ModelKit.paint(DARK_WOOD))
			_straw(root, c, 0.42, 0.5, 22, id)
			# The pitchfork: a handle leaning on the stack, three tines at its top.
			var fork := Node3D.new()
			fork.position = c + Vector3(0.36, 0, 0.2)
			fork.rotation = Vector3(0, 0.6, 0.38)
			root.add_child(fork)
			ModelKit.cylinder(fork, Vector3.ZERO, 0.012, 0.62, ModelKit.paint(WOOD), -1.0, 6)
			for t in 3:
				ModelKit.cylinder(fork, Vector3(-0.035 + 0.035 * t, 0.62, 0), 0.005, 0.12, ModelKit.paint(Color("#9aa3aa"), 0.5),
					-1.0, 4)
			ModelKit.box(fork, Vector3(-0.045, 0.6, -0.006), Vector3(0.045, 0.63, 0.006), ModelKit.paint(Color("#9aa3aa"), 0.5))
		"scarecrow":
			_scarecrow(root, c, col, id)
		"water_trough":
			# The farm's one trough (FarmParts.trough: owner, 17 Dec, the yards' bigger ones, option B), brimming.
			FarmParts.trough(root, c, TROUGH_DECOR, ModelKit.surface(col, "boards", 0.2), ModelKit.water(), true)
			for x: float in [-0.29, 0.29]:
				ModelKit.box(root, c + Vector3(x - 0.012, 0.06, -0.145), c + Vector3(x + 0.012, 0.245, 0.145),
					ModelKit.paint(Color("#5a6066"), 0.4))
			_straw(root, c, 0.3, 0.36, 8, id)
		"bonfire":
			# A ring of stones of different sizes and greys round a bed of ash.
			ModelKit.cylinder(root, c, 0.2, 0.012, ModelKit.paint(Color("#3a3532")), -1.0, 12)
			var ring := _rng(id)
			for k in 10:
				var a := TAU * k / 10.0 + ring.randf_range(-0.08, 0.08)
				ModelKit.facet_ball(root, c + Vector3(cos(a) * 0.23, 0.035, sin(a) * 0.23), ring.randf_range(0.05, 0.075),
					ModelKit.paint(STONE.lerp(Color("#a59a8a"), ring.randf() * 0.7).darkened(ring.randf() * 0.2)),
					Vector3(1.1, 0.75, 1.0))
			for k in 4:
				var log_piece := ModelKit.cylinder(root, Vector3.ZERO, 0.03, 0.34, ModelKit.paint(DARK_WOOD), -1.0, 6)
				log_piece.position = c + Vector3(0, 0.08, 0)
				log_piece.rotation = Vector3(0, TAU * k / 4.0, PI / 2.0 - 0.5)
			# Tongues of flame licking up from the logs, embers floating off them.
			ModelKit.ball(root, c + Vector3(0, 0.08, 0), 0.08, _glow(Color("#ff6a1f"), true), Vector3(1, 0.5, 1))
			DecorMotion.flame(root, c + Vector3(0, 0.06, 0), 0.08, 0.26, Color("#ff6a1f"), Color("#ffd35a"))
			for k in 3:
				var a := TAU * k / 3.0 + 0.4
				DecorMotion.flame(root, c + Vector3(cos(a) * 0.06, 0.05, sin(a) * 0.06), 0.045, 0.15,
					Color("#ff7a26"), Color("#ffe07a"))
			DecorMotion.spray(root, c + Vector3(0, 0.18, 0), DecorMotion.EMBERS)
			# (Open to the sky: rain beats the flames down to the coals, and steam hisses off them while it does.)
			DecorMotion.spray(root, c + Vector3(0, 0.1, 0), DecorMotion.QUENCH)
		"wheelbarrow":
			_wheelbarrow(root, c, col)
		"water_well":
			_well(root, c, col, id)
		"flower_bed":
			# A raised bed edged with boards, its soil mounded, and painted flowers of several kinds in rows (the
			# plots' own) with the lawn's grass between them.
			ModelKit.box(root, c + Vector3(-0.4, 0, -0.4), c + Vector3(0.4, 0.07, 0.4),
				ModelKit.surface(DARK_WOOD, "boards", 0.2))
			ModelKit.ball(root, c + Vector3(0, 0.065, 0), 1.0, ModelKit.paint(Color("#5e4128")), Vector3(0.37, 0.035, 0.37))
			var rng := _rng(id)
			var petals := [col, Color("#ffd23f"), Color("#ffffff"), Color("#b388ff"), Color("#ff7a59")]
			if own_colour:   # (a bed of one colour: its shades, with white among them)
				petals = [col, col.lightened(0.3), Color("#ffffff"), col.darkened(0.12), col.lightened(0.15)]
			var feet := []
			var flowers := PaintedBloom.begin()
			for k in 9:   # the plots' own painted flowers (PaintedBloom) in rows, the back row's a little taller
				var row := k / 3
				var p := c + Vector3(-0.24 + 0.24 * (k % 3) + rng.randf_range(-0.03, 0.03), 0.085,
					-0.24 + 0.24 * row + rng.randf_range(-0.03, 0.03))
				PaintedBloom.add(flowers, p, petals[(k * 2 + row) % petals.size()], BED_BLOOM - BED_ROW_LOWER * row,
					row == 0)
				feet.append(p + Vector3(rng.randf_range(-0.1, 0.1), 0, rng.randf_range(-0.1, 0.1)))
			PaintedBloom.end(root, flowers)
			Tufts.grass(root, feet, BED_TUFT)
		"pink_flamingo":
			_flamingo(root, c, col)
		"bench":
			_bench(root, c, col, id)
		"birdhouse":
			_birdhouse(root, c, col, Color.html(str(it.get("accent", "#f4e3c3"))), id)
		"birdbath":
			_birdbath(root, c, col, id)
		"picnic_table":
			_picnic_table(root, c, col, Color.html(str(it.get("accent", "#e2453c"))), id)
		"garden_gnome":
			_gnome(root, c, col, Color.html(str(it.get("accent", "#3f6fb5"))))
		"lamp_post":
			_lamp_post(root, c, col, Color.html(str(it.get("accent", "#ffe066"))))
		"sundial":
			_sundial(root, c, col)
		"small_pond", "fountain":
			_pond(root, fp, id == "fountain", col)
		"arbor":
			_arbor(root, col, Color.html(str(it.get("accent", "#ff6b8a"))), id)
		"wooden_bridge":
			_bridge(root, c, col, int(o.get("uid", 0)))
		"gazebo":
			_gazebo(root, c, col, GAZEBO_ROOF)
		"farm_arch", "hedge_arch", "stone_arch":
			_arch(root, c, id, col, Color.html(str(it.get("accent", "#c0392b"))))
		"chicken_statue", "sheep_statue", "pig_statue", "cow_statue", "horse_statue":
			_animal_statue(root, c, str(it.get("animal", "")))
		"lion_statue":
			_carved_statue(root, c, id, "lion")
		"royal_banner_post", "royal_lamp_post", "royal_topiary", "castle_wall", "castle_wall_tower", "royal_throne", \
		"royal_carriage", "golden_fountain", "royal_arch":
			RoyalDecor.build(id, root, fp)
		"stone_urn":
			_urn(root, c, col, Color.html(str(it.get("accent", "#ff6b8a"))), id)
		"stone_pillar":
			_pillar(root, c, col, id)
		"ball_topiary", "spiral_topiary":
			_topiary(root, c, col, id == "spiral_topiary", id)
		"rain_barrel":
			_barrel(root, c, col)
		"produce_crates":
			_crates(root, c, col, id)
		"hot_air_balloon", "clock_tower", "stone_castle":
			# (a landmark is drawn at its stage, its picture with no object finished; anything else finished, never at
			# the stage the last castle drawn was left at)
			PrestigeModel.stage = Game.landmarks.stage(o if not o.is_empty() else {"id": id}) \
				if Game.landmarks.has(id) else PrestigeModel.STAGE_NOW
			PrestigeModel.build(id, root, c, col, Color.html(str(it.get("accent", "#f4efe4"))))
			if not o.is_empty() and Game.landmarks.is_landmark(o) and Game.landmarks.finished(o):
				_crown_star(root)   # (a finished landmark: the star of a building at its biggest, over its top)
		"pine_tree":
			Objects3D.pine(root, c, 1.1)
		"oak_tree", "maple_tree", "willow_tree":
			TreeModel.build_at(root, c, {"id": id}, 1.25, false, int(o.get("uid", 0)), false)
		"mastery_sign", "mailbox", "farm_stand", "perfect_bunch":
			_small_sign(root, id, c, col, o)
		_:
			# A decoration added to the catalog without a model: make it visible (and the test fails).
			push_warning("no 3D model for decoration %s" % id)
			ModelKit.box(root, c + Vector3(-0.2, 0, -0.2), c + Vector3(0.2, 0.4, 0.2), ModelKit.surface(col, "boards"))
	if SWAY_BY_ID.has(id):
		ModelKit.sway_all(root, SWAY_BY_ID[id])
	# Chunkier than modelled, about the middle of its footprint (the ground stays where it is).
	var chunk := ScaleGuide.decor_scale(id)
	root.scale = Vector3.ONE * chunk
	root.position = c * (1.0 - chunk)
	return ModelKit.bake(root)


## An arch to walk under, its way through along x and its posts each side on z (ARCH_SPAN): a ranch gate arch
## of timber with a hanging sign and two lanterns, a clipped hedge arch that lines up with a hedge row, or a
## stone arch of cut blocks with a keystone.
static func _arch(root: Node3D, c: Vector3, id: String, col: Color, accent: Color) -> void:
	var rng := _rng(id)
	match id:
		"farm_arch":
			var wood := ModelKit.surface(col, "boards", 0.2)
			var dark := ModelKit.paint(DARK_WOOD)
			for z: float in [-RANCH_SPAN, RANCH_SPAN]:
				ModelKit.box(root, c + Vector3(-0.07, 0, z - 0.07), c + Vector3(0.07, 0.06, z + 0.07), ModelKit.surface(STONE,
						"stone", 0.3))
				ModelKit.box(root, c + Vector3(-0.04, 0.06, z - 0.04), c + Vector3(0.04, 1.1, z + 0.04), wood)
				rod(root, c + Vector3(0, 0.82, z), c + Vector3(0, 1.02, z - signf(z) * 0.2), 0.02, dark, -1.0, 4)
				_lantern(root, c + Vector3(0.0, 0.8, z - signf(z) * 0.1), 1.5)
			ModelKit.box(root, c + Vector3(-0.045, 1.02, -0.5), c + Vector3(0.045, 1.1, 0.5), wood)
			ModelKit.box(root, c + Vector3(-0.055, 1.1, -0.53), c + Vector3(0.055, 1.13, 0.53), dark)
			for z: float in [-0.15, 0.15]:
				rod(root, c + Vector3(0, 1.02, z), c + Vector3(0, 0.93, z), 0.006, ModelKit.paint(Color("#2f2f33"), 0.4), -1.0, 4)
			ModelKit.box(root, c + Vector3(-0.018, 0.74, -0.24), c + Vector3(0.018, 0.93, 0.24),
					ModelKit.surface(col.lightened(0.18), "boards", 0.0))
			for x: float in [-0.022, 0.022]:   # the farm's mark on both faces of the sign
				_disc(root, c + Vector3(x, 0.835, 0), 0.062, 0.004, ModelKit.paint(accent))
				_disc(root, c + Vector3(x * 1.2, 0.835, 0), 0.03, 0.004, ModelKit.paint(Color("#f2c230")))
		"hedge_arch":
			# A piece cut from a hedge row: its posts are the hedge itself (its thickness, its two paints, its dark
			# foot, its tufts and flowers) out to the tile's edges, where the row runs into them, and the same
			# clipped hedge rises and turns over the way through, its lighter top on the outside all the way round.
			var body := ModelKit.paint(LEAF.darkened(0.28))
			var top := ModelKit.paint(LEAF.darkened(0.08))
			var thick := LinkModels.HEDGE_HALF
			var mid := (HEDGE_ARCH_IN + 0.5) / 2.0            # the middle of the clipped ring, from the arch's middle
			for side: float in [-1.0, 1.0]:
				ModelKit.box(root, c + Vector3(-thick, 0, side * HEDGE_ARCH_IN), c + Vector3(thick, ARCH_SPRING,
						side * 0.5), body)
				ModelKit.box(root, c + Vector3(-thick - 0.01, 0, side * (HEDGE_ARCH_IN - 0.01)), c + Vector3(thick + 0.01,
						0.07, side * 0.5), ModelKit.paint(LEAF.darkened(0.3)), false)
			var arch := LeafClumps.begin()
			for side: float in [-1.0, 1.0]:
				LeafClumps.over_box(arch, c + Vector3(-thick, LinkModels.HEDGE_FOOT, minf(side * HEDGE_ARCH_IN, side * 0.5)),
					c + Vector3(thick, ARCH_SPRING, maxf(side * HEDGE_ARCH_IN, side * 0.5)), LinkModels.HEDGE_CLUMP,
					LinkModels.HEDGE_CLUMP_STEP, LinkModels.HEDGE_LEAF, rng, [true, true, false, false])
			for k in HEDGE_ARCH_CLUMPS:
				var turn_at := PI * (k + 0.5) / HEDGE_ARCH_CLUMPS
				var along_it := Vector3(0, sin(turn_at), cos(turn_at))
				for face: float in [-1.0, 0.0, 1.0]:
					LeafClumps.add(arch, c + Vector3(face * thick, ARCH_SPRING, 0) + along_it * (0.5 if face == 0.0 else mid),
						(Vector3(face, 0.25, 0) if face != 0.0 else along_it).normalized(), LinkModels.HEDGE_CLUMP,
						0.6 + 0.4 * sin(turn_at), LinkModels.HEDGE_LEAF, rng)
			LeafClumps.end(root, arch)
			# The ring: one smooth sweep (no steps), its edges clipped off, the lighter top all the way over it.
			var foot := c + Vector3(0, ARCH_SPRING, 0)
			_swept(root, foot, PackedVector2Array([Vector2(-thick, 0.5 - HEDGE_ARCH_CLIP), Vector2(-thick, HEDGE_ARCH_IN),
				Vector2(thick, HEDGE_ARCH_IN), Vector2(thick, 0.5 - HEDGE_ARCH_CLIP)]), body)
			_swept(root, foot, PackedVector2Array([Vector2(thick, 0.5 - HEDGE_ARCH_CLIP), Vector2(thick - HEDGE_ARCH_CLIP,
				0.5), Vector2(-thick + HEDGE_ARCH_CLIP, 0.5), Vector2(-thick, 0.5 - HEDGE_ARCH_CLIP)]), top)
			for k in HEDGE_ARCH_TUFTS:
				var a := PI * (k + 0.5) / HEDGE_ARCH_TUFTS
				var out := Vector3(0, sin(a), cos(a))
				for face: float in [-1.0, 1.0]:
					var at := foot + Vector3(face * thick, 0, 0) + out * (mid + rng.randf_range(-0.05, 0.05))
					ModelKit.facet_ball(root, at, rng.randf_range(0.035, 0.05),
							ModelKit.paint(LEAF.darkened(0.12 + rng.randf() * 0.14)), Vector3(0.45, 1.1, 1.1))
					if k % 3 == 1:
						ModelKit.ball(root, at + Vector3(face * 0.015, 0.03, 0.03), 0.024,
								ModelKit.paint(Color("#f0e08a") if face > 0.0 else Color("#e8708a")))
		_:
			# A piece cut from a stone wall: the wall's own stone and pale capping, its posts the wall's heavier
			# pillars out to the tile's edges (the wall runs into them), an arch of cut stones turned over the way
			# through with the keystone standing proud, and ivy up one post.
			var stone := col.lerp(LinkModels.WALL_STONE, 0.7)
			var tan := Color("#b59a7a")
			var cap := ModelKit.paint(stone.lightened(0.1))
			var mid := (STONE_ARCH_IN + 0.5) / 2.0
			var deep := 0.5 - STONE_ARCH_IN
			var rubble := func(at: Vector3, size: float, turn: float) -> void:   # one of the wall's own rounded stones
				var st := ModelKit.facet_ball(root, at, size, ModelKit.paint(stone.darkened(rng.randf() * 0.24).lerp(tan,
						rng.randf() * 0.25)), Vector3(1.05, 0.72, 1.35))
				st.rotation.x = turn
			for side: float in [-1.0, 1.0]:
				ModelKit.box(root, c + Vector3(-0.13, 0, side * (STONE_ARCH_IN - 0.01)), c + Vector3(0.13, 0.04, side * 0.5),
						ModelKit.paint(stone.darkened(0.4)), false)
				ModelKit.box(root, c + Vector3(-0.085, 0, side * (STONE_ARCH_IN + 0.02)), c + Vector3(0.085, ARCH_SPRING,
						side * 0.5), ModelKit.paint(stone.darkened(0.15)))
				var y := 0.07
				while y < ARCH_SPRING - 0.04:   # laid in rows, two stones to a row, as the wall's are
					for along: float in [0.345, 0.455]:
						rubble.call(c + Vector3(rng.randf_range(-0.012, 0.012), y, side * (along + rng.randf_range(-0.01,
								0.01))), rng.randf_range(0.095, 0.115), 0.0)
					y += 0.105
				ModelKit.box(root, c + Vector3(-0.13, ARCH_SPRING, side * (STONE_ARCH_IN - 0.02)), c + Vector3(0.13,
						ARCH_SPRING + 0.035, side * 0.52), cap)
			for k in STONE_ARCH_PIECES:
				var a := PI * (k + 0.5) / STONE_ARCH_PIECES
				var out := Vector3(0, sin(a), cos(a))
				var at := c + Vector3(0, ARCH_SPRING + 0.035, 0) + out * mid
				if k == STONE_ARCH_PIECES / 2:   # the keystone: a cut block in the capping's pale stone, standing proud
					var key := ModelKit.box(root, Vector3(-0.125, -deep * 0.62, -0.06), Vector3(0.125, deep * 0.62, 0.06), cap)
					key.position = at
				else:
					rubble.call(at, 0.13, a - PI / 2.0)
			for k in 10:   # ivy up one post
				ModelKit.ball(root, c + Vector3(rng.randf_range(-0.13, 0.13), rng.randf_range(0.05, ARCH_SPRING), 0.5 -
						rng.randf_range(0.0, 0.2)), rng.randf_range(0.03, 0.045),
						ModelKit.paint(accent.darkened(rng.randf() * 0.2)), Vector3(1.2, 0.8, 1.0))


## A smooth half ring over `foot` (the middle of the line its two ends stand on), turned through the plane of y
## and z: `profile` is its cut, as points (x across, how far out from the middle), swept round without a step.
## It is smooth the way it turns and flat between two points of the cut, so a clipped edge stays an edge.
static func _swept(root: Node3D, foot: Vector3, profile: PackedVector2Array, mat: Material) -> MeshInstance3D:
	var middle := Vector2.ZERO
	for p in profile:
		middle += p / profile.size()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in profile.size() - 1:
		var edge := profile[i + 1] - profile[i]
		var n := Vector2(edge.y, -edge.x).normalized()   # the edge's own normal, pointing away from the cut's middle
		if n.dot((profile[i] + profile[i + 1]) / 2.0 - middle) < 0.0:
			n = -n
		for k in ARCH_SWEEP:
			var corners: Array[Vector3] = []
			var normals: Array[Vector3] = []
			for q: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k + 1]]:
				var a := PI * int(q[1]) / ARCH_SWEEP
				var p := profile[int(q[0])]
				corners.append(foot + Vector3(p.x, p.y * sin(a), p.y * cos(a)))
				normals.append(Vector3(n.x, n.y * sin(a), n.y * cos(a)))
			# (Godot's front faces wind clockwise: the corners' own turn must point against the normal.)
			var order := [0, 1, 2, 0, 2, 3]
			if (corners[1] - corners[0]).cross(corners[2] - corners[0]).dot(normals[0] + normals[2]) > 0.0:
				order = [0, 2, 1, 0, 3, 2]
			for v: int in order:
				st.set_normal(normals[v])
				st.set_uv(Vector2.ZERO)
				st.add_vertex(corners[v])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	root.add_child(mi)
	return mi


## A statue of one of the farm's own animals: its model, standing still, carved in one stone, on a stone plinth
## as long and as wide as the animal stands (its feet well inside the edge). The model is the animal's own file,
## so the statue is as good as the animal and a new animal's statue needs no modelling.
static func _animal_statue(root: Node3D, c: Vector3, animal: String) -> void:
	var figure := AssetRegistry.instance(animal)
	var parts := figure.find_children("*", "MeshInstance3D", true, false) if figure != null else []   # not-ui (a class)
	var mi := (parts.front() if not parts.is_empty() else null) as MeshInstance3D
	var half := Vector2(0.3, 0.2)   # (the plinth of a statue whose file is not on this device yet: it waits for it)
	if mi != null:
		mi.material_override = statue_material()
		# The animal as it stands (its file's own word: a boned mesh's box is of its points before they stand up).
		var stands := _relative(figure, mi) * AnimalBones.box_of(mi)
		var fit := STATUE_LONG / maxf(stands.size.x, stands.size.y * STATUE_TALL)
		half = Vector2(stands.size.x, stands.size.z) * fit / 2.0 * PLINTH_UNDER + Vector2(PLINTH_ROOM, PLINTH_ROOM)
		for n: Node in figure.find_children("*", "", true, false):
			n.set_meta(ModelKit.KEEP, true)   # (the animal's own parts, kept whole: not melted into the plinth's mesh)
		figure.set_meta(ModelKit.KEEP, true)
		figure.name = "statue_" + animal
		figure.scale = Vector3.ONE * fit
		figure.position = c + Vector3(0, PLINTH_TOP, 0) \
			- Vector3(stands.get_center().x, stands.position.y, stands.get_center().z) * fit
		root.add_child(figure)
	elif figure != null:
		figure.free()
	_plinth(root, c, half)


## Marks where the farm's gold star floats over finished landmark `root` (CrownStars.mark_of): over its highest
## point, at a landmark's size.
static func _crown_star(root: Node3D) -> void:
	var top := Vector3.ZERO
	for n in root.find_children("*", "MeshInstance3D", true, false):   # not-ui (a class)
		var mi := n as MeshInstance3D
		var at := mi.transform
		var up := mi.get_parent()
		while up != null and up != root and up is Node3D:
			at = (up as Node3D).transform * at
			up = up.get_parent()
		var box := at * mi.get_aabb()
		if box.end.y > top.y:
			top = Vector3(box.get_center().x, box.end.y, box.get_center().z)
	var mark := Node3D.new()
	mark.name = "%s_%d" % [CrownStars.MARK, roundi(LANDMARK_STAR * 100.0)]
	mark.position = top
	mark.set_meta(ModelKit.KEEP, true)
	root.add_child(mark)


## A statue carved by another hand (a bought model: docs/ASSETS.md, "Licensed models"), on the animal statues'
## plinth in their stone. Its file is not in the repository: where it is missing (a build without the licensed
## copy), the farm's own `animal` stands there in the same stone (owner, 26 Dec: the plinth stood empty).
static func _carved_statue(root: Node3D, c: Vector3, id: String, animal: String) -> void:
	var path := LICENSED % id
	if not ResourceLoader.exists(path):
		_animal_statue(root, c, animal)
		return
	var size: Vector3 = CARVED[id]
	_plinth(root, c, Vector2(size.x, size.z) / 2.0 + Vector2(PLINTH_ROOM, PLINTH_ROOM))
	var figure := MeshInstance3D.new()
	figure.mesh = load(path)
	figure.material_override = statue_material()
	figure.name = "statue_" + id
	figure.scale = Vector3.ONE * size.y   # (its file stands one unit tall)
	figure.position = c + Vector3(0, PLINTH_TOP, 0)
	figure.set_meta(ModelKit.KEEP, true)   # (kept whole: its own material, not melted into the plinth's mesh)
	root.add_child(figure)


## A statue's tall plinth, `half` long and wide (owner, 3 Dec: a low one dwarfed the animal): a footing, a shaft of
## coursed stone, a cap, and a gold band round the shaft's foot and under its cap.
static func _plinth(root: Node3D, c: Vector3, half: Vector2) -> void:
	var tone := BATH_STONE.darkened(0.1)
	var gold := ModelKit.gold(PLINTH_GOLD)
	var shaft := half - Vector2(0.03, 0.03)
	ModelKit.box(root, c + Vector3(-half.x - 0.03, 0, -half.y - 0.03), c + Vector3(half.x + 0.03, 0.06, half.y + 0.03),
		ModelKit.surface(tone.darkened(0.12), "stone", 0.3))
	ModelKit.box(root, c + Vector3(-shaft.x, 0.06, -shaft.y), c + Vector3(shaft.x, PLINTH_TOP - 0.05, shaft.y),
		ModelKit.surface(tone, "stone", 0.3))
	for y: float in [0.06, PLINTH_TOP - 0.05 - PLINTH_BAND]:
		ModelKit.box(root, c + Vector3(-shaft.x - 0.012, y, -shaft.y - 0.012),
			c + Vector3(shaft.x + 0.012, y + PLINTH_BAND, shaft.y + 0.012), gold)
	ModelKit.box(root, c + Vector3(-half.x, PLINTH_TOP - 0.05, -half.y), c + Vector3(half.x, PLINTH_TOP, half.y),
		ModelKit.paint(tone.darkened(0.28)))


## The one material of every stone statue.
static func statue_material() -> ShaderMaterial:
	var key := "statue_stone"   # not-ui
	if not _glows.has(key):
		var m := ShaderMaterial.new()
		m.shader = load(STATUE_SHADER)
		m.set_shader_parameter("deep", STATUE_STONE[0])
		m.set_shader_parameter("pale", STATUE_STONE[1])
		_glows[key] = m
	return _glows[key]


## `part`'s place in `top` (one of its ancestors).
static func _relative(top: Node3D, part: Node3D) -> Transform3D:
	return ModelKit.relative(top, part)


## A stone urn on a foot, brimming with flowers, a few trailing over its rim.
static func _urn(root: Node3D, c: Vector3, col: Color, bloom: Color, id: String) -> void:
	var rng := _rng(id)
	var tone := col.lerp(BATH_STONE, 0.5).darkened(0.3)
	ModelKit.box(root, c + Vector3(-0.12, 0, -0.12), c + Vector3(0.12, 0.04, 0.12), ModelKit.surface(tone.darkened(0.1),
			"stone", 0.3))
	lathe(root, c, [Vector2(0.0, 0.04), Vector2(0.09, 0.04), Vector2(0.09, 0.06), Vector2(0.04, 0.09), Vector2(0.04, 0.13),
		Vector2(0.1, 0.17), Vector2(0.17, 0.27), Vector2(0.18, 0.36), Vector2(0.15, 0.4), Vector2(0.19, 0.43), Vector2(0.19,
				0.45),
		Vector2(0.15, 0.45), Vector2(0.0, 0.42)], 14, ModelKit.paint(tone))
	ModelKit.cylinder(root, c + Vector3(0, 0.3, 0), 0.182, 0.02, ModelKit.paint(tone.darkened(0.1)), -1.0, 14)
	var leaves := LeafClumps.begin()   # (its plant: soft clumps of leaves, as a tree's)
	for k in 9:
		var a := TAU * k / 9.0 + rng.randf() * 0.4
		var r := lerpf(POT_LEAF_RING.x, POT_LEAF_RING.y, (k % 3) / 2.0)
		LeafClumps.add(leaves, c + Vector3(cos(a) * r, 0.46, sin(a) * r), Vector3(cos(a) * 0.5, 0.85, sin(a) * 0.5),
			SMALL_CLUMP, 0.5 + 0.5 * (1.0 - r / POT_LEAF_RING.y), LinkModels.HEDGE_LEAF, rng)
	LeafClumps.end(root, leaves)
	var flowers := PaintedBloom.begin()
	for k in 3:   # painted flowers over the leaves (the plots' own: PaintedBloom)
		var a := TAU * k / 3.0 + rng.randf() * 0.5
		PaintedBloom.add_head(flowers, c + Vector3(cos(a) * 0.06, URN_BLOOMS, sin(a) * 0.06), bloom if k else BLOOMS[0],
			POT_BLOOM)
	PaintedBloom.end(root, flowers)
	for k in 3:   # trailing over the rim
		var a := TAU * k / 3.0 + 0.6
		rod(root, c + Vector3(cos(a) * 0.17, 0.45, sin(a) * 0.17), c + Vector3(cos(a) * 0.22, 0.3, sin(a) * 0.22), 0.012,
				ModelKit.paint(LEAF), 0.005, 4)


## A stone gate pillar: a footing, a shaft of coursed stone, a cap and a ball on top, ivy at its foot.
static func _pillar(root: Node3D, c: Vector3, col: Color, id: String) -> void:
	var rng := _rng(id)
	# (A stone wall's own stone and pale capping: it is the pillar the wall's pieces meet at, grown tall.)
	var tone := col.lerp(LinkModels.WALL_STONE, 0.7)
	ModelKit.box(root, c + Vector3(-0.15, 0, -0.15), c + Vector3(0.15, 0.06, 0.15), ModelKit.paint(tone.darkened(0.3)))
	ModelKit.box(root, c + Vector3(-0.115, 0.06, -0.115), c + Vector3(0.115, 0.52, 0.115),
			ModelKit.paint(tone.darkened(0.15)))
	ModelKit.box(root, c + Vector3(-0.145, 0.52, -0.145), c + Vector3(0.145, 0.57, 0.145),
			ModelKit.paint(tone.lightened(0.1)))
	ModelKit.cylinder(root, c + Vector3(0, 0.57, 0), 0.05, 0.03, ModelKit.paint(tone.darkened(0.06)), 0.035, 8)
	ModelKit.ball(root, c + Vector3(0, 0.66, 0), 0.075, ModelKit.paint(tone.lightened(0.04)), Vector3.ONE, true)
	var creeper := LeafClumps.begin()
	for k in 8:
		var a := rng.randf() * TAU
		var up := rng.randf_range(IVY_UP.x, IVY_UP.y)
		LeafClumps.add(creeper, c + Vector3(cos(a) * 0.14, up, sin(a) * 0.14), Vector3(cos(a), 0.3, sin(a)).normalized(),
			IVY_CLUMP, up / IVY_UP.y, LinkModels.HEDGE_LEAF, rng)
	LeafClumps.end(root, creeper)


## A clipped bush in a terracotta pot: two balls on a stem, or a cone with a ribbon of lighter leaf winding up it.
static func _topiary(root: Node3D, c: Vector3, col: Color, spiral: bool, id: String) -> void:
	var rng := _rng(id)
	ModelKit.cylinder(root, c, 0.1, 0.15, ModelKit.paint(POT), 0.13, 10)
	ModelKit.cylinder(root, c + Vector3(0, 0.15, 0), 0.142, 0.03, ModelKit.paint(POT.lightened(0.08)), -1.0, 10)
	ModelKit.cylinder(root, c + Vector3(0, 0.17, 0), 0.12, 0.012, ModelKit.paint(Color("#5e4128")), -1.0, 10)
	col = LEAF.darkened(0.2)   # (clipped as the hedges are, in their leaf)
	var leaf := ModelKit.paint(col)
	if spiral:
		ModelKit.cylinder(root, c + Vector3(0, 0.18, 0), 0.02, 0.1, ModelKit.paint(DARK_WOOD), -1.0, 5)
		ModelKit.cylinder(root, c + Vector3(0, 0.26, 0), 0.19, 0.62, leaf, 0.02, 12)
		var cone := LeafClumps.begin()
		LeafClumps.over_cone(cone, c + Vector3(0, 0.26, 0), 0.19, 0.62, TOPIARY_CLUMP, ModelKit.scaled(46, 20),
			LinkModels.HEDGE_LEAF, rng)
		LeafClumps.end(root, cone)
		for k in 22:
			var up := k / 21.0
			var a := up * TAU * 2.6
			var r := lerpf(0.19, 0.03, up)
			ModelKit.ball(root, c + Vector3(cos(a) * r, 0.28 + up * 0.58, sin(a) * r), lerpf(0.05, 0.022, up),
				ModelKit.paint(col.darkened(0.2)), Vector3(1.0, 0.8, 1.0))
		return
	ModelKit.cylinder(root, c + Vector3(0, 0.18, 0), 0.02, 0.5, ModelKit.paint(DARK_WOOD), -1.0, 5)
	var clumps := LeafClumps.begin()
	for ball: Array in [[0.38, 0.17], [0.68, 0.115]]:
		ModelKit.ball(root, c + Vector3(0, float(ball[0]), 0), float(ball[1]), leaf, Vector3.ONE, true)
		LeafClumps.over_ball(clumps, c + Vector3(0, float(ball[0]), 0), Vector3.ONE * float(ball[1]), TOPIARY_CLUMP,
			ModelKit.scaled(int(float(ball[1]) * TOPIARY_CLUMPS), 12), LinkModels.HEDGE_LEAF, rng)
		for k in 8:
			var a := rng.randf() * TAU
			var up := rng.randf_range(-0.6, 0.8)
			var r := float(ball[1]) * sqrt(1.0 - up * up)
			ModelKit.ball(root, c + Vector3(cos(a) * r, float(ball[0]) + up * float(ball[1]), sin(a) * r),
					rng.randf_range(0.03, 0.045),
				ModelKit.paint(col.darkened(rng.randf_range(0.08, 0.24)) if k % 4 else col.lightened(0.08)), Vector3(1.0, 0.7, 1.0))
	LeafClumps.end(root, clumps)


## A rain barrel of staves bound with iron hoops, standing full, a wooden dipper hooked on its rim.
static func _barrel(root: Node3D, c: Vector3, col: Color) -> void:
	lathe(root, c, [Vector2(0.0, 0.0), Vector2(0.15, 0.0), Vector2(0.185, 0.12), Vector2(0.195, 0.24), Vector2(0.185,
			0.36),
		Vector2(0.155, 0.48), Vector2(0.135, 0.48), Vector2(0.135, 0.44), Vector2(0.0,
				0.44)], 14, ModelKit.surface(col, "boards", 0.2))
	var iron := ModelKit.paint(Color("#4a4f55"), 0.4)
	for hoop: Array in [[0.07, 0.176], [0.24, 0.199], [0.41, 0.176]]:
		ModelKit.cylinder(root, c + Vector3(0, float(hoop[0]), 0), float(hoop[1]), 0.022, iron, -1.0, 14)
	ModelKit.cylinder(root, c + Vector3(0, 0.44, 0), 0.135, 0.012 + WATER_LIFT, ModelKit.water(), -1.0, 14)
	rod(root, c + Vector3(0.1, 0.47, 0.05), c + Vector3(0.24, 0.56, 0.12), 0.01, ModelKit.paint(WOOD), -1.0, 5)
	ModelKit.cylinder(root, c + Vector3(0.08, 0.44, 0.04), 0.035, 0.04, ModelKit.paint(WOOD.darkened(0.1)), 0.03, 8)


## Crates of the day's picking: two on the ground and one across them, slatted, each heaped with its own crop.
static func _crates(root: Node3D, c: Vector3, col: Color, id: String) -> void:
	var rng := _rng(id)
	var loads := [Color("#d9443a"), Color("#f2a23a"), Color("#6fae4a")]
	var places := [[Vector3(-0.02, 0, -0.14), 0.0], [Vector3(0.0, 0, 0.15), 0.12], [Vector3(-0.01, 0.17, 0.0), 0.5]]
	for k in places.size():
		var crate := Node3D.new()
		crate.position = c + (places[k][0] as Vector3)
		crate.rotation.y = float(places[k][1])
		root.add_child(crate)
		ModelKit.box(crate, Vector3(-0.15, 0.0, -0.12), Vector3(0.15, 0.03, 0.12), ModelKit.surface(col.darkened(0.1),
				"boards", 0.0))
		for y: float in [0.05, 0.11]:
			for z: float in [-0.12, 0.12]:
				ModelKit.box(crate, Vector3(-0.15, y, z - 0.008), Vector3(0.15, y + 0.04, z + 0.008),
						ModelKit.surface(col.darkened(rng.randf() * 0.1), "boards", 0.0))
			for x: float in [-0.15, 0.15]:
				ModelKit.box(crate, Vector3(x - 0.008, y, -0.12), Vector3(x + 0.008, y + 0.04, 0.12),
						ModelKit.surface(col.darkened(rng.randf() * 0.1), "boards", 0.0))
		for sx: float in [-0.14, 0.14]:
			for sz: float in [-0.11, 0.11]:
				ModelKit.box(crate, Vector3(sx - 0.012, 0, sz - 0.012), Vector3(sx + 0.012, 0.16, sz + 0.012),
						ModelKit.paint(DARK_WOOD))
		for n in 7:   # heaped with one crop
			ModelKit.ball(crate, Vector3(rng.randf_range(-0.1, 0.1), 0.13 + rng.randf() * 0.04, rng.randf_range(-0.075,
					0.075)), 0.045,
				ModelKit.paint((loads[k] as Color).darkened(rng.randf() * 0.12)), Vector3.ONE, k == 2)


## A small lantern hanging by its ring from `at`: an iron cap and foot, a warm light between them.
static func _lantern(root: Node3D, at: Vector3, k := 1.0) -> void:
	var iron := ModelKit.paint(Color("#2f2f33"), 0.4)
	rod(root, at, at + Vector3(0, -0.04, 0) * k, 0.004, iron, -1.0, 4)
	ModelKit.cylinder(root, at + Vector3(0, -0.07, 0) * k, 0.04 * k, 0.03 * k, iron, 0.012 * k, 6)
	ModelKit.ball(root, at + Vector3(0, -0.105, 0) * k, 0.032 * k, _glow(Color("#ffd36a")), Vector3(1.0, 1.2, 1.0))
	ModelKit.cylinder(root, at + Vector3(0, -0.152, 0) * k, 0.036 * k, 0.014 * k, iron, -1.0, 6)


## A straight round bar from `a` to `b` (a leg, a neck, a brace): `r` thick at `a`, `top_r` at `b`.
static func rod(root: Node3D, a: Vector3, b: Vector3, r: float, mat: Material, top_r := -1.0,
		sides := 6) -> MeshInstance3D:
	var mi := ModelKit.cylinder(root, Vector3.ZERO, r, a.distance_to(b), mat, top_r, sides)
	var up := (b - a).normalized()
	var across := (up.cross(Vector3.RIGHT) if absf(up.dot(Vector3.RIGHT)) < 0.9 else up.cross(Vector3.BACK)).normalized()
	mi.transform = Transform3D(Basis(across, up, across.cross(up)), (a + b) / 2.0)
	return mi


## A lawn flamingo: a round body with a darker wing and tail, a neck in an S, a head with an eye and a
## two-tone bill bent down, on thin pink legs, one of them tucked up.
static func _flamingo(root: Node3D, c: Vector3, col: Color) -> void:
	var pink := ModelKit.paint(col)
	var deep := ModelKit.paint(col.darkened(0.18))
	var leg := ModelKit.paint(col.lerp(Color("#f0b0a0"), 0.5))
	rod(root, c + Vector3(-0.02, 0, 0.02), c + Vector3(-0.02, 0.3, 0.02), 0.008, leg)
	ModelKit.ball(root, c + Vector3(-0.02, 0.15, 0.02), 0.013, leg)
	rod(root, c + Vector3(-0.02, 0.3, -0.02), c + Vector3(0.04, 0.2, -0.02), 0.008, leg)   # the other, tucked up
	rod(root, c + Vector3(0.04, 0.2, -0.02), c + Vector3(-0.03, 0.17, -0.02), 0.007, leg)
	for z: float in [0.02]:
		ModelKit.ball(root, c + Vector3(0.0, 0.006, z), 0.022, leg, Vector3(1.6, 0.3, 1.2))
	ModelKit.ball(root, c + Vector3(-0.03, 0.36, 0), 0.085, pink, Vector3(1.35, 0.95, 0.85), true)
	for side: float in [-1.0, 1.0]:
		ModelKit.ball(root, c + Vector3(-0.05, 0.37, side * 0.05), 0.06, deep, Vector3(1.4, 0.75, 0.4), true)
	for k in 3:   # tail feathers
		ModelKit.ball(root, c + Vector3(-0.15, 0.36 + (k - 1) * 0.022, (k - 1) * 0.018), 0.03, deep,
			Vector3(1.6, 0.4, 0.5), true)
	rod(root, c + Vector3(0.05, 0.4, 0), c + Vector3(0.12, 0.5, 0), 0.02, pink, 0.016, 8)
	rod(root, c + Vector3(0.12, 0.5, 0), c + Vector3(0.09, 0.6, 0), 0.016, pink, 0.014, 8)
	ModelKit.ball(root, c + Vector3(0.12, 0.5, 0), 0.018, pink, Vector3.ONE, true)
	ModelKit.ball(root, c + Vector3(0.1, 0.625, 0), 0.036, pink, Vector3(1.1, 1.0, 0.9), true)
	var pale := ModelKit.paint(Color("#f6efe6"))
	var tip := ModelKit.paint(Color("#231c1a"))
	rod(root, c + Vector3(0.125, 0.625, 0), c + Vector3(0.165, 0.6, 0), 0.016, pale, 0.013, 8)
	rod(root, c + Vector3(0.165, 0.6, 0), c + Vector3(0.175, 0.565, 0), 0.013, tip, 0.004, 8)
	for side: float in [-1.0, 1.0]:
		ModelKit.ball(root, c + Vector3(0.115, 0.635, side * 0.028), 0.006, ModelKit.paint(Color("#16130f")))


## A picnic table: a top and two benches of separate planks on A-frame legs with a brace, a checked cloth
## across the middle, a pie and a jug.
static func _picnic_table(root: Node3D, c: Vector3, col: Color, cloth: Color, id: String) -> void:
	var rng := _rng(id)
	var frame := ModelKit.paint(col.darkened(0.25))
	for k in 5:   # the top's planks
		var z := -0.17 + k * 0.085
		ModelKit.box(root, c + Vector3(-0.32, 0.3, z - 0.039), c + Vector3(0.32, 0.325, z + 0.039),
			ModelKit.surface(col.darkened(rng.randf() * 0.12), "boards", 0.0))
	for side: float in [-1.0, 1.0]:
		for k in 2:   # a bench's two planks
			var z := side * (0.275 + k * 0.065)
			ModelKit.box(root, c + Vector3(-0.32, 0.17, z - 0.03), c + Vector3(0.32, 0.19, z + 0.03),
				ModelKit.surface(col.darkened(rng.randf() * 0.12), "boards", 0.0))
	for x: float in [-0.24, 0.24]:
		for side: float in [-1.0, 1.0]:   # the A-frame: a leg leaning out each way
			rod(root, c + Vector3(x, 0.3, side * 0.09), c + Vector3(x, 0.0, side * 0.3), 0.022, frame, -1.0, 4)
		ModelKit.box(root, c + Vector3(x - 0.02, 0.145, -0.34), c + Vector3(x + 0.02, 0.17, 0.34), frame)
		ModelKit.box(root, c + Vector3(x - 0.02, 0.275, -0.19), c + Vector3(x + 0.02, 0.3, 0.19), frame)
	rod(root, c + Vector3(-0.24, 0.16, 0), c + Vector3(0.0, 0.29, 0), 0.016, frame, -1.0, 4)
	rod(root, c + Vector3(0.24, 0.16, 0), c + Vector3(0.0, 0.29, 0), 0.016, frame, -1.0, 4)
	# The cloth: checks of the cloth's colour and white, hanging a little over each side.
	for i in 4:
		for j in 7:
			var at := c + Vector3(-0.13 + i * 0.065, 0.326, -0.2275 + j * 0.065)
			ModelKit.box(root, at, at + Vector3(0.065, 0.005, 0.065),
				ModelKit.paint(cloth if (i + j) % 2 == 0 else WHITE), false)
	ModelKit.cylinder(root, c + Vector3(-0.03, 0.331, -0.05), 0.07, 0.022, ModelKit.paint(Color("#d9a35a")), 0.085, 12)
	ModelKit.cylinder(root, c + Vector3(-0.03, 0.353, -0.05), 0.07, 0.012, ModelKit.paint(Color("#b5442f")), 0.055, 12)
	ModelKit.cylinder(root, c + Vector3(0.07, 0.331, 0.09), 0.03, 0.075, ModelKit.paint(Color("#6fa8d6"), 0.5), 0.022, 10)
	ModelKit.cylinder(root, c + Vector3(0.07, 0.406, 0.09), 0.024, 0.008, ModelKit.paint(WHITE), -1.0, 10)


## A garden gnome facing +x: boots, a belted coat, arms and hands, a face with a round nose, cheeks and eyes
## over a long white beard, and a tall pointed hat that flops at its tip.
static func _gnome(root: Node3D, c: Vector3, hat: Color, coat: Color) -> void:
	var skin := Color("#f2c9a0")
	var white := ModelKit.paint(WHITE)
	for side: float in [-1.0, 1.0]:
		ModelKit.ball(root, c + Vector3(0.03, 0.022, side * 0.04), 0.036, ModelKit.paint(Color("#4a3322")),
			Vector3(1.5, 0.65, 1.0), true)
		ModelKit.ball(root, c + Vector3(0.02, 0.16, side * 0.085), 0.034, ModelKit.paint(coat.darkened(0.1)),
			Vector3(0.9, 1.5, 0.9), true)
		ModelKit.ball(root, c + Vector3(0.035, 0.115, side * 0.09), 0.022, ModelKit.paint(skin), Vector3.ONE, true)
		ModelKit.ball(root, c + Vector3(0.062, 0.262, side * 0.028), 0.0075, ModelKit.paint(Color("#16130f")))
		ModelKit.ball(root, c + Vector3(0.05, 0.238, side * 0.045), 0.016,
			ModelKit.paint(skin.lerp(Color("#f08a8a"), 0.5)), Vector3(0.5, 0.8, 1.0), true)
	ModelKit.ball(root, c + Vector3(0, 0.12, 0), 0.085, ModelKit.paint(coat), Vector3(1.0, 1.15, 1.05), true)
	ModelKit.cylinder(root, c + Vector3(0, 0.088, 0), 0.088, 0.022, ModelKit.paint(Color("#3a2a1c")), -1.0, 14)
	ModelKit.box(root, c + Vector3(0.078, 0.086, -0.016), c + Vector3(0.094, 0.112, 0.016),
		ModelKit.gold(Color("#e8c14a")))
	ModelKit.ball(root, c + Vector3(0, 0.245, 0), 0.066, ModelKit.paint(skin), Vector3.ONE, true)
	ModelKit.ball(root, c + Vector3(0.045, 0.19, 0), 0.058, white, Vector3(0.75, 1.0, 1.05), true)   # the beard..
	ModelKit.cylinder(root, c + Vector3(0.06, 0.07, 0), 0.006, 0.1, white, 0.045, 8)               # ..to a point
	for side: float in [-1.0, 1.0]:
		ModelKit.ball(root, c + Vector3(0.062, 0.225, side * 0.022), 0.02, white, Vector3(0.7, 0.6, 1.3), true)
	ModelKit.ball(root, c + Vector3(0.07, 0.24, 0), 0.02, ModelKit.paint(skin.darkened(0.08)), Vector3.ONE, true)
	ModelKit.cylinder(root, c + Vector3(0, 0.275, 0), 0.075, 0.15, ModelKit.paint(hat), 0.022, 12)
	ModelKit.cylinder(root, c + Vector3(0, 0.27, 0), 0.079, 0.018, ModelKit.paint(hat.darkened(0.2)), -1.0, 12)
	rod(root, c + Vector3(0, 0.42, 0), c + Vector3(-0.035, 0.465, 0), 0.022, ModelKit.paint(hat), 0.008, 8)
	ModelKit.ball(root, c + Vector3(-0.04, 0.47, 0), 0.014, white)


## A street lamp: a stone foot, an iron post with a turned base and rings, a ladder bar, and a four-sided
## lantern with a warm light inside, under a pointed cap with a finial.
static func _lamp_post(root: Node3D, c: Vector3, col: Color, light: Color) -> void:
	var iron := ModelKit.paint(col, 0.5)
	ModelKit.box(root, c + Vector3(-0.08, 0, -0.08), c + Vector3(0.08, 0.045, 0.08), ModelKit.surface(STONE, "stone", 0.3))
	lathe(root, c, [Vector2(0.0, 0.045), Vector2(0.06, 0.045), Vector2(0.06, 0.07), Vector2(0.04, 0.1),
		Vector2(0.045, 0.13), Vector2(0.026, 0.17), Vector2(0.02, 0.4), Vector2(0.018, 0.66), Vector2(0.0, 0.66)], 10, iron)
	for y: float in [0.2, 0.42, 0.63]:
		ModelKit.cylinder(root, c + Vector3(0, y, 0), 0.031, 0.018, iron, -1.0, 10)
	ModelKit.box(root, c + Vector3(-0.085, 0.585, -0.006), c + Vector3(0.085, 0.597, 0.006), iron)
	for x: float in [-0.085, 0.085]:
		ModelKit.ball(root, c + Vector3(x, 0.591, 0), 0.011, iron)
	ModelKit.cylinder(root, c + Vector3(0, 0.66, 0), 0.03, 0.03, iron, 0.062, 4).rotation.y = PI / 4.0
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			ModelKit.box(root, c + Vector3(sx * 0.043 - 0.005, 0.69, sz * 0.043 - 0.005),
				c + Vector3(sx * 0.043 + 0.005, 0.83, sz * 0.043 + 0.005), iron)
	ModelKit.box(root, c + Vector3(-0.04, 0.692, -0.04), c + Vector3(0.04, 0.828, 0.04), ModelKit.glass())
	ModelKit.ball(root, c + Vector3(0, 0.75, 0), 0.028, _glow(light), Vector3(1.0, 1.3, 1.0))
	ModelKit.cylinder(root, c + Vector3(0, 0.83, 0), 0.085, 0.065, iron, 0.012, 4).rotation.y = PI / 4.0
	ModelKit.ball(root, c + Vector3(0, 0.905, 0), 0.014, iron)


## A garden sundial in warm sandstone: two stepped slabs, a turned pedestal, a dial with a lip, an aged bronze
## plate with a patina ring, dark hour marks and a curved gnomon, the lawn's grass round its foot.
static func _sundial(root: Node3D, c: Vector3, col: Color) -> void:
	var tone := col.lerp(SANDSTONE, 0.9)
	var carved := ModelKit.machine(tone)
	var bronze := ModelKit.machine(BRONZE)
	ModelKit.soft_box(root, c + Vector3(-0.2, 0, -0.2), c + Vector3(0.2, 0.05, 0.2),
		ModelKit.surface(tone.darkened(0.2), "stone", 0.3, 0.6), 0.016)
	ModelKit.soft_box(root, c + Vector3(-0.145, 0.05, -0.145), c + Vector3(0.145, 0.09, 0.145),
		ModelKit.surface(tone.darkened(0.08), "stone", 0.0, 0.6), 0.014)
	var stem := lathe(root, Vector3.ZERO, [Vector2(0.0, 0.09), Vector2(0.1, 0.09), Vector2(0.1, 0.115),
		Vector2(0.078, 0.14), Vector2(0.06, 0.2), Vector2(0.056, 0.27), Vector2(0.072, 0.32), Vector2(0.078, 0.345),
		Vector2(0.17, 0.39), Vector2(0.185, 0.405), Vector2(0.185, 0.43), Vector2(0.0, 0.43)], 12, carved)
	stem.position = c
	ModelKit.cylinder(root, c + Vector3(0, 0.43, 0), 0.15, 0.004, ModelKit.machine(PATINA), -1.0, 20)
	ModelKit.cylinder(root, c + Vector3(0, 0.434, 0), 0.135, 0.005, bronze, -1.0, 20)
	for k in 12:   # the hours
		var ang := TAU * k / 12.0
		var mark := ModelKit.box(root, Vector3(-0.005, 0, -0.018), Vector3(0.005, 0.003, 0.018),
			ModelKit.machine(Color("#3d3226")), false)
		mark.position = c + Vector3(cos(ang) * 0.11, 0.439, sin(ang) * 0.11)
		mark.rotation.y = -ang + PI / 2.0
	# The gnomon: a bronze blade, low at one end and rising in a curve to the other.
	var blade := [Vector2(-0.1, 0), Vector2(0.1, 0)]
	blade.append_array(ModelKit.curve(Vector2(0.1, 0), Vector2(0.02, 0.02), Vector2(-0.07, 0.06), Vector2(-0.1, 0.12), 8))
	var gnomon := ModelKit.extrude(root, blade, 0.007, bronze, 0.004)
	gnomon.position = c + Vector3(0, 0.439, 0)
	var rng := _rng("sundial")
	Tufts.grass(root, Tufts.ring(c, 0.17, 0.26, 12, rng), FOOT_TUFT)   # the lawn's grass grown up round the steps


## A country mailbox, bigger than life so it reads on the farm: a boarded post on a brace, a rounded box with ribs,
## a door with a handle and a letter in it, the red flag up on its arm, stones, grass and flowers at its foot.
static func _mailbox(root: Node3D, c: Vector3, col: Color, id: String) -> void:
	var wood := ModelKit.surface(WOOD.darkened(0.1), "boards", 0.35, 0.5)
	var dark := ModelKit.surface(DARK_WOOD, "boards", 0.0, 0.5)
	var paint := DecorPaint.held(col)
	ModelKit.soft_box(root, c + Vector3(-0.032, 0, -0.032), c + Vector3(0.032, 0.52, 0.032), wood, 0.01)
	ModelKit.soft_box(root, c + Vector3(-0.15, 0.5, -0.05), c + Vector3(0.15, 0.53, 0.05), dark, 0.008)
	rod(root, c + Vector3(0.025, 0.36, 0), c + Vector3(0.11, 0.505, 0), 0.012, dark, -1.0, 4)
	# The box, its ribs and its two ends: one rounded outline, long along x (the door is at +x).
	var parts := [[_mail_outline(0.075), 0.16, ModelKit.machine(paint), 0.0],
		[_mail_outline(0.081), 0.006, ModelKit.machine(paint.darkened(0.14)), 0.09],
		[_mail_outline(0.081), 0.006, ModelKit.machine(paint.darkened(0.14)), -0.09],
		[_mail_outline(0.082), 0.008, ModelKit.machine(paint.darkened(0.24)), 0.166],
		[_mail_outline(0.08), 0.006, ModelKit.machine(paint.darkened(0.2)), -0.162]]
	for p: Array in parts:
		var piece := ModelKit.extrude(root, p[0], p[1], p[2], 0.01)
		piece.rotation.y = PI / 2.0
		piece.position = c + Vector3(p[3], 0.53, 0)
	ModelKit.soft_box(root, c + Vector3(0.172, 0.6, -0.016), c + Vector3(0.188, 0.614, 0.016), ModelKit.machine(BRONZE),
		0.004)
	var letter := ModelKit.box(root, Vector3(-0.03, -0.003, -0.036), Vector3(0.03, 0.003, 0.036),
		ModelKit.machine(DecorPaint.CREAM))
	letter.position = c + Vector3(0.19, 0.585, -0.02)
	letter.rotation.z = -0.35
	var flag := ModelKit.extrude(root, [Vector2(-0.012, 0), Vector2(0.012, 0), Vector2(0.012, 0.11),
		Vector2(0.075, 0.11), Vector2(0.075, 0.17), Vector2(-0.012, 0.17)], 0.006, ModelKit.machine(FLAG_RED), 0.004)
	flag.position = c + Vector3(-0.07, 0.57, 0.086)
	ModelKit.ball(root, c + Vector3(-0.07, 0.58, 0.094), 0.012, ModelKit.machine(Color("#3a3a3a")))
	var rng := _rng(id)
	for k in 3:   # stones at the foot
		var ang := k * 2.1 + 0.5
		ModelKit.facet_ball(root, c + Vector3(cos(ang) * 0.08, 0.012, sin(ang) * 0.08), rng.randf_range(0.025, 0.035),
			ModelKit.surface(STONE.darkened(0.15 + 0.08 * k), "stone", 0.0))
	Tufts.grass(root, Tufts.ring(c, 0.05, 0.13, 8, rng), FOOT_TUFT)   # grass between them


## A mailbox's end, as an outline across it: a flat floor and walls, and a half-round top of radius `r`.
static func _mail_outline(r: float) -> Array:
	var out := [Vector2(-r, -0.004), Vector2(r, -0.004), Vector2(r, 0.07)]
	out.append_array(ModelKit.arc(Vector2(0, 0.07), r, 0.0, PI, 10))
	return out


## A scarecrow facing +x on its post and crossbar: a stuffed burlap head with button eyes, a patch nose and a
## stitched smile under a straw hat, a patched shirt with straw at the cuffs, neck and waist, and a crow on
## its arm that it is not scaring.
static func _scarecrow(root: Node3D, c: Vector3, hat_col: Color, id: String) -> void:
	var rng := _rng(id)
	var wood := ModelKit.paint(DARK_WOOD)
	var shirt := Color("#4a6fa5")
	ModelKit.box(root, c + Vector3(-0.02, 0, -0.02), c + Vector3(0.02, 0.7, 0.02), wood)
	ModelKit.box(root, c + Vector3(-0.018, 0.455, -0.3), c + Vector3(0.018, 0.49, 0.3), wood)
	ModelKit.ball(root, c + Vector3(0, 0.4, 0), 0.1, ModelKit.paint(shirt), Vector3(0.72, 1.25, 1.1), true)
	for side: float in [-1.0, 1.0]:
		rod(root, c + Vector3(0, 0.475, side * 0.07), c + Vector3(0, 0.468, side * 0.25), 0.046, ModelKit.paint(shirt), 0.038,
			8)
		for k in 6:   # straw at the cuff
			var out := Vector3(rng.randf_range(-0.04, 0.04), rng.randf_range(-0.05, 0.03), side * rng.randf_range(0.05, 0.09))
			rod(root, c + Vector3(0, 0.468, side * 0.245), c + Vector3(0, 0.468, side * 0.245) + out, 0.006,
				ModelKit.paint(HAY.darkened(rng.randf() * 0.15)), 0.002, 4)
	for patch: Array in [[Vector3(0.068, 0.42, 0.03), Color("#c9483b")], [Vector3(0.066, 0.36, -0.04), Color("#e3c46a")]]:
		var at: Vector3 = c + (patch[0] as Vector3)
		ModelKit.box(root, at - Vector3(0.004, 0.022, 0.022), at + Vector3(0.004, 0.022, 0.022), ModelKit.paint(patch[1]))
	ModelKit.cylinder(root, c + Vector3(0, 0.3, 0), 0.078, 0.016, ModelKit.paint(Color("#b89a6a")), -1.0, 12)
	for k in 12:   # a skirt of straw below the rope belt, and a ruff of it at the neck
		var ang := TAU * k / 12.0
		var foot := c + Vector3(cos(ang) * 0.085, 0.2 + rng.randf_range(-0.02, 0.02), sin(ang) * 0.1)
		rod(root, c + Vector3(cos(ang) * 0.06, 0.3, sin(ang) * 0.07), foot, 0.008,
			ModelKit.paint(HAY.darkened(rng.randf() * 0.15)), 0.003, 4)
		rod(root, c + Vector3(0, 0.52, 0), c + Vector3(cos(ang) * 0.07, 0.5, sin(ang) * 0.07), 0.007, ModelKit.paint(HAY),
			0.002, 4)
	ModelKit.ball(root, c + Vector3(0, 0.6, 0), 0.085, ModelKit.paint(Color("#dcc08a")), Vector3(1.0, 1.02, 1.0), true)
	for side: float in [-1.0, 1.0]:
		ModelKit.ball(root, c + Vector3(0.074, 0.618, side * 0.032), 0.013, ModelKit.paint(Color("#1c1815")))
	ModelKit.ball(root, c + Vector3(0.084, 0.598, 0), 0.013, ModelKit.paint(Color("#c9483b")))
	for k in 5:   # the stitched smile
		var z := lerpf(-0.036, 0.036, k / 4.0)
		ModelKit.ball(root, c + Vector3(0.076, 0.566 + 0.014 * pow(z / 0.036, 2.0), z), 0.006,
			ModelKit.paint(Color("#3a2a1c")))
	var hat := Node3D.new()
	hat.position = c + Vector3(-0.01, 0.665, 0)
	hat.rotation.z = 0.12
	root.add_child(hat)
	ModelKit.cylinder(hat, Vector3.ZERO, 0.16, 0.012, ModelKit.paint(hat_col), 0.15, 16)
	ModelKit.cylinder(hat, Vector3.ZERO, 0.085, 0.085, ModelKit.paint(hat_col), 0.07, 12)
	ModelKit.cylinder(hat, Vector3(0, 0.012, 0), 0.087, 0.02, ModelKit.paint(Color("#a8402f")), -1.0, 12)
	var crow := bird("blackbird", Color("#2b2b33"), Color("#3c3c46"))   # not-ui (a kind's id)
	crow.position = c + Vector3(0, 0.49, -0.2)
	crow.rotation.y = -PI / 2.0 - 0.4
	crow.scale = Vector3.ONE * 1.15
	root.add_child(crow)


## A wheelbarrow, its wheel toward +x: a tray with a sloped nose full of soil and seedlings, a wheel with a
## tyre, rim and hub in a fork, two legs, and long handles with grips.
static func _wheelbarrow(root: Node3D, c: Vector3, col: Color) -> void:
	var paint := ModelKit.paint(col, 0.5)
	var metal := ModelKit.paint(Color("#5a6066"), 0.5)
	var wood := ModelKit.paint(WOOD)
	ModelKit.tub(root, c + Vector3(-0.17, 0.13, -0.12), c + Vector3(0.13, 0.25, 0.12), 0.014, paint,
		ModelKit.paint(Color("#5e3d24")), 0.85)
	var nose := [c + Vector3(0.13, 0.13, -0.12), c + Vector3(0.13, 0.13, 0.12), c + Vector3(0.13, 0.25, 0.12),
		c + Vector3(0.13, 0.25, -0.12), c + Vector3(0.22, 0.25, -0.1), c + Vector3(0.22, 0.25, 0.1)]
	ModelKit.faces(root, [[nose[0], nose[1], nose[5], nose[4]], [nose[0], nose[4], nose[3]], [nose[1], nose[2], nose[5]],
		[nose[3], nose[4], nose[5], nose[2]]], c + Vector3(0.16, 0.2, 0), paint)
	ModelKit.ball(root, c + Vector3(-0.02, 0.235, 0), 0.11, ModelKit.paint(Color("#6b4a2b")), Vector3(1.25, 0.32, 0.95))
	var sprouts := []   # greens coming up in the soil (the lawn's tufts, small)
	for k in 4:
		sprouts.append(c + Vector3(-0.11 + k * 0.07, 0.25, (k % 2) * 0.06 - 0.03))
	Tufts.grass(root, sprouts, SPROUT_TUFT)
	for part: Array in [[0.075, 0.036, Color("#26262a")], [0.05, 0.04, Color("#b9bec4")], [0.016, 0.06, col]]:
		var wheel := ModelKit.cylinder(root, Vector3.ZERO, float(part[0]), float(part[1]), ModelKit.paint(part[2], 0.3),
			-1.0, 14)
		wheel.rotation.x = PI / 2.0
		wheel.position = c + Vector3(0.23, 0.075, 0)
	for side: float in [-1.0, 1.0]:
		rod(root, c + Vector3(0.1, 0.14, side * 0.06), c + Vector3(0.23, 0.075, side * 0.035), 0.008, metal, -1.0, 4)
		rod(root, c + Vector3(-0.12, 0.14, side * 0.1), c + Vector3(-0.15, 0.0, side * 0.11), 0.009, metal, -1.0, 4)
		rod(root, c + Vector3(0.1, 0.15, side * 0.09), c + Vector3(-0.4, 0.27, side * 0.11), 0.011, wood, -1.0, 6)
		rod(root, c + Vector3(-0.34, 0.255, side * 0.107), c + Vector3(-0.42, 0.275, side * 0.111), 0.016,
			ModelKit.paint(Color("#2a2a2a")), -1.0, 6)
	ModelKit.box(root, c + Vector3(-0.157, 0.02, -0.11), c + Vector3(-0.143, 0.034, 0.11), metal)


## A park bench with its back toward -x: slats for the seat and the back, each its own shade, on iron sides
## with curved legs and armrests.
static func _bench(root: Node3D, c: Vector3, col: Color, id: String) -> void:
	var rng := _rng(id)
	var iron := ModelKit.paint(Color("#2f2f33"), 0.4)
	for k in 4:
		var x := -0.085 + k * 0.05
		ModelKit.box(root, c + Vector3(x, 0.17, -0.31), c + Vector3(x + 0.042, 0.187, 0.31),
			ModelKit.surface(col.darkened(rng.randf() * 0.12), "boards", 0.0))
	for k in 3:
		var y := 0.235 + k * 0.058
		var x := -0.105 - k * 0.012
		ModelKit.box(root, c + Vector3(x - 0.012, y, -0.31), c + Vector3(x, y + 0.046, 0.31),
			ModelKit.surface(col.darkened(rng.randf() * 0.12), "boards", 0.0))
	for z: float in [-0.27, 0.27]:
		rod(root, c + Vector3(0.11, 0, z), c + Vector3(0.09, 0.17, z), 0.012, iron, -1.0, 6)
		rod(root, c + Vector3(-0.07, 0, z), c + Vector3(-0.1, 0.17, z), 0.012, iron, -1.0, 6)
		rod(root, c + Vector3(-0.1, 0.17, z), c + Vector3(-0.145, 0.41, z), 0.011, iron, -1.0, 6)
		rod(root, c + Vector3(-0.1, 0.17, z), c + Vector3(0.09, 0.17, z), 0.011, iron, -1.0, 6)
		rod(root, c + Vector3(0.09, 0.17, z), c + Vector3(0.105, 0.275, z), 0.009, iron, -1.0, 6)
		rod(root, c + Vector3(0.115, 0.28, z), c + Vector3(-0.125, 0.3, z), 0.012, iron, -1.0, 6)
		ModelKit.ball(root, c + Vector3(0.118, 0.28, z), 0.016, iron)
		for x: float in [0.11, -0.07]:
			ModelKit.ball(root, c + Vector3(x, 0.008, z), 0.018, iron, Vector3(1.2, 0.5, 1.0))


## A stone well: a ring of stones round the water with capstones on its rim, on a step; two posts carrying a
## shingled roof; a windlass with its rope and a crank; the bucket hanging over the water; ivy at the foot.
static func _well(root: Node3D, c: Vector3, col: Color, id: String) -> void:
	var rng := _rng(id)
	var tone := col.lerp(BATH_STONE, 0.6)
	ModelKit.cylinder(root, c, 0.34, 0.03, ModelKit.surface(tone.darkened(0.12), "stone", 0.3), -1.0, 16)
	lathe(root, c, [Vector2(0.0, 0.03), Vector2(0.29, 0.03), Vector2(0.3, 0.06), Vector2(0.285, 0.28), Vector2(0.3, 0.3),
		Vector2(0.3, 0.32), Vector2(0.215, 0.32), Vector2(0.21, 0.2), Vector2(0.0, 0.2)], 18,
		ModelKit.surface(tone, "stone", 0.3))
	for k in 12:   # the rim's capstones, each its own shade
		var ang := TAU * k / 12.0
		var cap := ModelKit.box(root, Vector3(-0.045, 0, -0.062), Vector3(0.045, 0.028, 0.062),
			ModelKit.paint(tone.lightened(0.06).darkened(rng.randf() * 0.16)))
		cap.position = c + Vector3(cos(ang) * 0.258, 0.334, sin(ang) * 0.258)
		cap.rotation.y = -ang
	ModelKit.cylinder(root, c + Vector3(0, 0.2, 0), 0.21, 0.02 + WATER_LIFT, ModelKit.water(), -1.0, 16)
	var bucket := Node3D.new()
	ModelKit.cylinder(bucket, Vector3.ZERO, 0.06, 0.08, ModelKit.paint(WOOD), 0.07, 10)
	ModelKit.cylinder(bucket, Vector3(0, 0.06, 0), 0.072, 0.012, ModelKit.paint(Color("#5a6066"), 0.4), -1.0, 10)
	ModelKit.box(bucket, Vector3(-0.003, 0.08, -0.003), Vector3(0.003, 0.26, 0.003), ModelKit.paint(Color("#c9b38a")))
	DecorMotion.orbit(root, c + Vector3(0, 0.34, 0), bucket, DecorMotion.BOBBING)
	for z: float in [-0.265, 0.265]:
		ModelKit.box(root, c + Vector3(-0.025, 0.3, z - 0.025), c + Vector3(0.025, 0.78, z + 0.025), ModelKit.paint(WOOD))
		rod(root, c + Vector3(0, 0.66, z), c + Vector3(0.1, 0.78, z), 0.012, ModelKit.paint(DARK_WOOD), -1.0, 4)
		rod(root, c + Vector3(0, 0.66, z), c + Vector3(-0.1, 0.78, z), 0.012, ModelKit.paint(DARK_WOOD), -1.0, 4)
	var top := ModelKit.roof(root, "gable", c + Vector3(-0.2, 0.78, -0.33), c + Vector3(0.2, 0.78, 0.33), 0.17, 0.04,
		ModelKit.surface(Color("#8e3b2c"), "shingles", 0.0), ModelKit.paint(WOOD))
	ModelKit.box(root, Vector3(c.x - 0.014, top - 0.01, c.z - 0.38), Vector3(c.x + 0.014, top + 0.014, c.z + 0.38),
		ModelKit.paint(Color("#6e2c20")))
	rod(root, c + Vector3(0, 0.6, -0.29), c + Vector3(0, 0.6, 0.36), 0.018, ModelKit.paint(DARK_WOOD), -1.0, 6)
	rod(root, c + Vector3(0, 0.6, -0.07), c + Vector3(0, 0.6, 0.07), 0.04, ModelKit.paint(Color("#c9b38a")), -1.0, 10)
	rod(root, c + Vector3(0, 0.6, 0.36), c + Vector3(0, 0.52, 0.36), 0.01, ModelKit.paint(Color("#5a6066"), 0.4), -1.0, 4)
	rod(root, c + Vector3(0, 0.52, 0.36), c + Vector3(0, 0.52, 0.43), 0.012, ModelKit.paint(DARK_WOOD), -1.0, 6)
	var ivy := LeafClumps.begin()
	for k in 9:   # ivy creeping up the stones
		var ang := rng.randf() * TAU
		var y := rng.randf_range(0.04, 0.22)
		LeafClumps.add(ivy, c + Vector3(cos(ang) * 0.3, y, sin(ang) * 0.3), Vector3(cos(ang), 0.3, sin(ang)).normalized(),
			IVY_CLUMP, y / 0.22, LinkModels.HEDGE_LEAF, rng)
	LeafClumps.end(root, ivy)


## A garden arbor: four posts on blocks with caps, beams and rafters overhanging above, a ladder of slats up
## each side, and a climbing rose winding up the posts and over the top.
static func _arbor(root: Node3D, col: Color, bloom: Color, id: String) -> void:
	var rng := _rng(id)
	var paint := ModelKit.paint(col)
	var shade := ModelKit.paint(col.darkened(0.12))
	for x: float in [0.2, 0.8]:
		for z: float in [0.3, 0.7]:
			ModelKit.box(root, Vector3(x - 0.04, 0, z - 0.04), Vector3(x + 0.04, 0.05, z + 0.04), shade)
			ModelKit.box(root, Vector3(x - 0.026, 0.05, z - 0.026), Vector3(x + 0.026, 0.76, z + 0.026), paint)
		for k in 5:   # the side's slats
			var y := 0.14 + k * 0.125
			ModelKit.box(root, Vector3(x - 0.008, y, 0.3), Vector3(x + 0.008, y + 0.024, 0.7), shade)
	for z: float in [0.3, 0.7]:
		ModelKit.box(root, Vector3(0.08, 0.76, z - 0.02), Vector3(0.92, 0.81, z + 0.02), paint)
	for k in 7:
		var x := 0.14 + 0.12 * k
		ModelKit.box(root, Vector3(x - 0.012, 0.81, 0.2), Vector3(x + 0.012, 0.845, 0.8), shade)
	var leaf_at: Array[Vector3] = []
	for x: float in [0.2, 0.8]:
		for z: float in [0.3, 0.7]:
			for k in 7:   # up a post, winding round it
				var ang := k * 1.7 + x * 3.0 + z
				leaf_at.append(Vector3(x + cos(ang) * 0.04, 0.1 + k * 0.1, z + sin(ang) * 0.04))
	for k in 22:   # over the top
		leaf_at.append(Vector3(rng.randf_range(0.12, 0.88), rng.randf_range(0.83, 0.9), rng.randf_range(0.22, 0.78)))
	var leaves := LeafClumps.begin()   # (soft clumps of leaves, as a tree's and a hedge's)
	var flowers := PaintedBloom.begin()
	for k in leaf_at.size():
		var p: Vector3 = leaf_at[k]
		LeafClumps.add(leaves, p, Vector3(p.x - 0.5, 0.7, p.z - 0.5).normalized(), ARBOR_CLUMP, clampf(p.y, 0.0, 1.0),
			LinkModels.HEDGE_LEAF, rng)
		if k % 4 == 0:   # climbing flowers: the plots' own painted ones (PaintedBloom)
			PaintedBloom.add_head(flowers, p + Vector3(0, 0.02, 0), bloom.lightened(rng.randf() * 0.15), ARBOR_BLOOM)
	LeafClumps.end(root, leaves)
	PaintedBloom.end(root, flowers)


## A garden gazebo in cream and deep teal: a boarded deck on a stone base with a step and two pots, eight posts
## with curved brackets, a rail and turned balusters between them (one side open), a lantern hung in the middle,
## and a bell-shaped shingled roof over a trimmed eave, with a cupola and a bronze finial.
static func _gazebo(root: Node3D, c: Vector3, col: Color, roof_col: Color) -> void:
	var cream := DecorPaint.held(col)
	var paint := ModelKit.machine(cream)
	var trim := ModelKit.machine(cream.darkened(0.14))
	var turn := PI / 8.0   # (an eight-sided piece turned so its corners meet the posts)
	ModelKit.cylinder(root, c, 0.9, 0.07, ModelKit.surface(Color("#8e877a"), "stone", 0.3), -1.0, 8).rotation.y = turn
	ModelKit.cylinder(root, c + Vector3(0, 0.07, 0), 0.83, 0.04, ModelKit.surface(Color("#b08a5a"), "boards", 0.0),
		-1.0, 8).rotation.y = turn
	var floor_y := 0.11
	var posts: Array[Vector3] = []
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		posts.append(c + Vector3(cos(a) * 0.74, floor_y, sin(a) * 0.74))
		ModelKit.soft_box(root, posts[k] - Vector3(0.034, 0, 0.034), posts[k] + Vector3(0.034, 0.78, 0.034), paint, 0.01)
		ModelKit.soft_box(root, posts[k] - Vector3(0.05, 0, 0.05), posts[k] + Vector3(0.05, 0.07, 0.05), trim, 0.012)
		ModelKit.soft_box(root, posts[k] + Vector3(-0.048, 0.7, -0.048), posts[k] + Vector3(0.048, 0.74, 0.048), trim,
			0.01)
	var beam := lathe(root, Vector3.ZERO, [Vector2(0.7, 0.84), Vector2(0.8, 0.84), Vector2(0.8, 0.91), Vector2(0.7, 0.91),
		Vector2(0.7, 0.84)], 8, paint)
	beam.position = c
	beam.rotation.y = turn
	var bracket := [Vector2(0, 0), Vector2(0.17, 0)]
	bracket.append_array(ModelKit.curve(Vector2(0.17, 0), Vector2(0.07, -0.01), Vector2(0.01, -0.07),
		Vector2(0, -0.17), 8))
	for k in 8:
		var a := posts[k]
		for b: Vector3 in [posts[(k + 1) % 8], posts[(k + 7) % 8]]:   # a curved bracket each way under the beam
			var dir := (b - a).normalized()
			var piece := ModelKit.extrude(root, bracket, 0.012, paint, 0.006)
			piece.position = a + Vector3(0, 0.73, 0) + dir * 0.034
			piece.rotation.y = atan2(-dir.z, dir.x)
		if k == 0:
			continue   # the way in
		var b := posts[(k + 1) % 8]
		rod(root, a + Vector3(0, 0.36, 0), b + Vector3(0, 0.36, 0), 0.024, paint, -1.0, 4)
		rod(root, a + Vector3(0, 0.08, 0), b + Vector3(0, 0.08, 0), 0.018, trim, -1.0, 4)
		for j in range(1, 6):   # turned balusters
			lathe(root, a.lerp(b, j / 6.0) + Vector3(0, 0.08, 0), BALUSTER, 6, paint)
	# The roof: a bell of shingles over a trimmed eave, a little cupola and a bronze finial.
	var eave := lathe(root, Vector3.ZERO, [Vector2(0.97, 0.89), Vector2(1.02, 0.89), Vector2(1.02, 0.94),
		Vector2(0.97, 0.94)], 8, trim)
	var bell := lathe(root, Vector3.ZERO, [Vector2(0.0, 0.92), Vector2(1.05, 0.94), Vector2(0.88, 1.0),
		Vector2(0.7, 1.09), Vector2(0.54, 1.2), Vector2(0.4, 1.32), Vector2(0.29, 1.44), Vector2(0.22, 1.52),
		Vector2(0.0, 1.53)], 8, ModelKit.surface(roof_col, "shingles", 0.0))
	var drum := lathe(root, Vector3.ZERO, [Vector2(0.17, 1.5), Vector2(0.17, 1.6), Vector2(0.2, 1.6), Vector2(0.2, 1.63),
		Vector2(0.0, 1.63)], 8, paint)
	var cap := lathe(root, Vector3.ZERO, [Vector2(0.0, 1.62), Vector2(0.26, 1.62), Vector2(0.16, 1.7), Vector2(0.06, 1.78),
		Vector2(0.0, 1.8)], 8, ModelKit.surface(roof_col.darkened(0.08), "shingles", 0.0))
	for part: MeshInstance3D in [eave, bell, drum, cap]:
		part.position = c
		part.rotation.y = turn
	var bronze := ModelKit.machine(BRONZE)
	ModelKit.cylinder(root, c + Vector3(0, 1.78, 0), 0.014, 0.08, bronze, 0.008, 6)
	ModelKit.ball(root, c + Vector3(0, 1.88, 0), 0.032, bronze)
	_lantern(root, c + Vector3(0, 0.92, 0), 1.6)   # hung from the middle, lit at night
	var way := (posts[0] + posts[1]) / 2.0
	var out := (way - c).normalized()
	out.y = 0.0
	var step := ModelKit.soft_box(root, Vector3(-0.22, 0, -0.08), Vector3(0.22, 0.06, 0.08),
		ModelKit.surface(Color("#8e877a"), "stone", 0.3), 0.012)
	step.position = Vector3(way.x, 0.03, way.z) + out * 0.22
	step.rotation.y = atan2(out.x, out.z)
	var flowers := PaintedBloom.begin()
	for side: float in [-1.0, 1.0]:   # a pot of flowers each side of the step
		var at := Vector3(way.x, 0, way.z) + out * 0.26 + out.cross(Vector3.UP) * side * 0.3
		ModelKit.cylinder(root, at, 0.05, 0.07, ModelKit.machine(Color("#a65a3a")), 0.062, 8)
		PaintedBloom.add(flowers, at + Vector3(0, 0.07, 0), Color("#d0607e") if side < 0 else Color("#e8b84a"),
			POT_BLOOM, true)
	PaintedBloom.end(root, flowers)


## A farm stand: a boarded counter on a dark kick board under a thick top plank, crates of produce tilted to the
## front, a chalkboard on its face, pumpkins and a basket of apples beside it, and a striped awning on four posts
## with a scalloped valance.
static func _farm_stand(root: Node3D, c: Vector3, col: Color, id: String) -> void:
	var rng := _rng(id)
	var stand_wood := WOOD.darkened(0.12)
	var boards := ModelKit.surface(stand_wood, "boards", 0.25, 0.6)
	var posts := ModelKit.surface(stand_wood.darkened(0.12), "boards", 0.3, 0.6)
	ModelKit.soft_box(root, c + Vector3(-0.35, 0, -0.09), c + Vector3(0.35, 0.05, 0.21),
		ModelKit.surface(DARK_WOOD, "boards", 0.0, 0.6), 0.01)
	ModelKit.soft_box(root, c + Vector3(-0.34, 0.05, -0.08), c + Vector3(0.34, 0.26, 0.2), boards, 0.008)
	ModelKit.soft_box(root, c + Vector3(-0.37, 0.26, -0.11), c + Vector3(0.37, 0.295, 0.23),
		ModelKit.surface(WOOD, "planks", 0.0, 0.6), 0.012)
	var produce := [[Color("#c8352b"), Color("#d8553a")], [Color("#e8952e"), Color("#efb43e")],
		[Color("#5f9e34"), Color("#7cb240")]]
	for k in 3:
		var crate := Node3D.new()
		crate.position = c + Vector3(-0.22 + k * 0.22, 0.295, 0.06)
		crate.rotation.x = 0.3
		root.add_child(crate)
		ModelKit.tub(crate, Vector3(-0.09, 0, -0.075), Vector3(0.09, 0.07, 0.075), 0.014,
			ModelKit.surface(WOOD.lightened(0.08), "boards", 0.0, 0.5))
		for j in 6:
			ModelKit.ball(crate, Vector3(-0.05 + (j % 3) * 0.05 + rng.randf_range(-0.008, 0.008), 0.06 + (j / 3) * 0.012,
				-0.03 + (j / 3) * 0.06), 0.033, ModelKit.machine(produce[k][j % 2]), Vector3.ONE, true)
	# A chalkboard in a light frame on the counter's face, with the day's produce drawn on it.
	ModelKit.soft_box(root, c + Vector3(-0.16, 0.08, 0.2), c + Vector3(0.16, 0.23, 0.216), ModelKit.machine(WOOD), 0.005)
	ModelKit.box(root, c + Vector3(-0.14, 0.095, 0.214), c + Vector3(0.14, 0.215, 0.222), ModelKit.machine(CHALKBOARD))
	for k in 3:
		ModelKit.ball(root, c + Vector3(-0.08 + k * 0.08, 0.165, 0.224), 0.026, ModelKit.machine(produce[k][0]),
			Vector3(1.0, 1.0, 0.2))
	ModelKit.box(root, c + Vector3(-0.1, 0.115, 0.222), c + Vector3(0.1, 0.121, 0.225), ModelKit.machine(DecorPaint.CREAM))
	for k in 2:   # pumpkins on the ground beside the counter
		var at := c + Vector3(0.42, 0.05 + k * 0.01, 0.12 - k * 0.15)
		ModelKit.ball(root, at, 0.065 - k * 0.012, ModelKit.machine(Color("#e07f26").darkened(k * 0.1)),
			Vector3(1.0, 0.78, 1.0), true)
		ModelKit.cylinder(root, at + Vector3(0, 0.045, 0), 0.01, 0.03, ModelKit.machine(Color("#5d7a2c")), -1.0, 5)
	var basket := c + Vector3(-0.43, 0, 0.12)   # a basket of apples on the other side
	ModelKit.cylinder(root, basket, 0.06, 0.07, ModelKit.surface(Color("#b08850"), "logs", 0.0, 0.4), 0.075, 10)
	for j in 5:
		var ang := j * 1.25
		ModelKit.ball(root, basket + Vector3(cos(ang) * 0.035, 0.075, sin(ang) * 0.035), 0.028,
			ModelKit.machine(produce[0][j % 2]), Vector3.ONE, true)
	for x: float in [-0.37, 0.37]:
		ModelKit.soft_box(root, c + Vector3(x - 0.025, 0, -0.265), c + Vector3(x + 0.025, 0.8, -0.215), posts, 0.008)
		ModelKit.soft_box(root, c + Vector3(x - 0.025, 0, 0.255), c + Vector3(x + 0.025, 0.67, 0.305), posts, 0.008)
	ModelKit.soft_box(root, c + Vector3(-0.42, 0.77, -0.27), c + Vector3(0.42, 0.81, -0.22), posts, 0.008)
	var stripes := 8
	var w := 0.84 / stripes
	var slope := atan2(0.14, 0.66)
	var scallop := [Vector2(-w / 2.0, 0.0), Vector2(w / 2.0, 0.0), Vector2(w / 2.0, -0.035)]
	scallop.append_array(ModelKit.arc(Vector2(0, -0.035), w / 2.0, 0.0, -PI, 8))
	var awning := DecorPaint.held(col)
	for k in stripes:   # the awning, sloping down to the front, and its scalloped valance
		var x := -0.42 + w * (k + 0.5)
		var cloth := ModelKit.machine(awning if k % 2 == 0 else DecorPaint.CREAM)
		var stripe := ModelKit.soft_box(root, Vector3(-w / 2.0, -0.01, -0.34), Vector3(w / 2.0, 0.01, 0.34), cloth, 0.004)
		stripe.position = c + Vector3(x, 0.745, 0.01)
		stripe.rotation.x = slope
		var hang := ModelKit.extrude(root, scallop, 0.006, cloth, 0.003)
		hang.position = c + Vector3(x, 0.675, 0.343)


## A mastery sign facing +x: a framed board on a post, with the mastered thing's rosette on it (a gold ring
## round its colour, a gold middle, two ribbon tails) and a gold cap on top.
static func _mastery_sign(root: Node3D, c: Vector3, accent: Color) -> void:
	var gold := ModelKit.gold(Color("#e8c14a"))
	ModelKit.box(root, c + Vector3(-0.018, 0, -0.018), c + Vector3(0.018, 0.34, 0.018), ModelKit.paint(WOOD))
	ModelKit.box(root, c + Vector3(-0.022, 0.3, -0.24), c + Vector3(0.022, 0.64, 0.24), ModelKit.paint(DARK_WOOD))
	ModelKit.box(root, c + Vector3(-0.026, 0.325, -0.215), c + Vector3(0.026, 0.615, 0.215),
		ModelKit.paint(Color("#f6ecd2")))
	for side: float in [-1.0, 1.0]:
		var tail := ModelKit.box(root, Vector3(-0.003, -0.11, -0.022), Vector3(0.003, 0.0, 0.022),
			ModelKit.paint(accent.darkened(0.2)))
		tail.position = c + Vector3(0.03, 0.45, side * 0.03)
		tail.rotation.x = side * 0.35
		for k in 3:   # laurel leaves each side
			ModelKit.ball(root, c + Vector3(0.03, 0.4 + k * 0.05, side * (0.15 - k * 0.012)), 0.022,
				ModelKit.paint(Color("#5f9a3a").darkened(0.08 * k)), Vector3(0.25, 1.3, 0.7))
	_disc(root, c + Vector3(0.03, 0.49, 0), 0.085, 0.008, gold)
	_disc(root, c + Vector3(0.034, 0.49, 0), 0.068, 0.008, ModelKit.paint(accent))
	_disc(root, c + Vector3(0.038, 0.49, 0), 0.03, 0.008, gold)
	ModelKit.cylinder(root, c + Vector3(0, 0.64, 0), 0.03, 0.03, gold, 0.006, 4).rotation.y = PI / 4.0


## A perfect bunch: a glazed pot with a ribbon, leafy stems of different heights leaning out of it, each with
## a flower of five petals round a golden middle.
static func _bunch(root: Node3D, c: Vector3, accent: Color, id: String) -> void:
	var rng := _rng(id)
	var pot := Color("#f29ab8")
	lathe(root, c, [Vector2(0.0, 0.0), Vector2(0.055, 0.0), Vector2(0.085, 0.07), Vector2(0.07, 0.12),
		Vector2(0.078, 0.135), Vector2(0.06, 0.135), Vector2(0.0, 0.12)], 12, ModelKit.paint(pot, 0.5))
	ModelKit.cylinder(root, c + Vector3(0, 0.085, 0), 0.08, 0.016, ModelKit.paint(accent.darkened(0.25)), 0.076, 12)
	for side: float in [-1.0, 1.0]:
		ModelKit.ball(root, c + Vector3(0.082, 0.093, side * 0.022), 0.02, ModelKit.paint(accent.darkened(0.25)),
			Vector3(0.5, 0.8, 1.2))
	var flowers := PaintedBloom.begin()
	for k in 3:   # painted full blooms (the plots' own: PaintedBloom) standing up out of the pot
		var ang := TAU * k / 3.0 + rng.randf()
		PaintedBloom.add(flowers, c + Vector3(cos(ang) * 0.03, 0.12, sin(ang) * 0.03),
			accent.lightened(rng.randf() * 0.15), BUNCH_BLOOM, true)
	PaintedBloom.end(root, flowers)


## A birdhouse on its post: a stone footing, a braced landing board, a boarded house under an overhanging roof
## with a ridge cap, a round door with its ring and a perch below it, a bird on the perch, a vine up the post
## and another bird circling above.
static func _birdhouse(root: Node3D, c: Vector3, col: Color, wall: Color, id: String) -> void:
	var wood := ModelKit.paint(WOOD)
	var dark := ModelKit.paint(DARK_WOOD)
	var rng := _rng(id)
	ModelKit.cylinder(root, c, 0.07, 0.03, ModelKit.surface(STONE, "stone", 0.3), 0.05, 8)
	ModelKit.box(root, c + Vector3(-0.02, 0.02, -0.02), c + Vector3(0.02, HOUSE_AT, 0.02), wood)
	ModelKit.box(root, c + Vector3(-0.028, HOUSE_AT - 0.05, -0.028), c + Vector3(0.028, HOUSE_AT - 0.03, 0.028), dark)
	for side: float in [-1.0, 1.0]:   # a brace each way under the landing board
		var brace := ModelKit.box(root, c + Vector3(side * 0.05 - 0.01, HOUSE_AT - 0.12, -0.01),
			c + Vector3(side * 0.05 + 0.01, HOUSE_AT, 0.01), dark)
		brace.rotation.z = side * 0.75
	ModelKit.box(root, c + Vector3(-0.17, HOUSE_AT, -0.13), c + Vector3(0.17, HOUSE_AT + 0.02, 0.13), wood)
	var lo := c + Vector3(-0.115, HOUSE_AT + 0.02, -0.095)
	var hi := c + Vector3(0.115, HOUSE_AT + 0.2, 0.095)
	ModelKit.box(root, lo, hi, ModelKit.surface(wall, "boards", 0.0))
	for sx: float in [-1.0, 1.0]:   # corner boards
		for sz: float in [-1.0, 1.0]:
			var at := Vector3(sx * 0.115, 0, sz * 0.095)
			ModelKit.box(root, c + at + Vector3(-0.012, HOUSE_AT + 0.02, -0.012),
				c + at + Vector3(0.012, HOUSE_AT + 0.2, 0.012), ModelKit.paint(wall.darkened(0.18)))
	var top := ModelKit.roof(root, "gable", lo, hi, 0.1, 0.04, ModelKit.paint(col),
		ModelKit.surface(wall, "boards", 0.0))
	ModelKit.box(root, Vector3(lo.x - 0.05, top - 0.012, c.z - 0.014), Vector3(hi.x + 0.05, top + 0.012, c.z + 0.014),
		ModelKit.paint(col.darkened(0.25)))
	# The door: a dark round hole in a ring, on the gable end, and the perch below it.
	var door := c + Vector3(0.116, HOUSE_AT + 0.13, 0)
	_disc(root, door, 0.05, 0.008, ModelKit.paint(col))
	_disc(root, door + Vector3(0.004, 0, 0), 0.034, 0.008, ModelKit.paint(Color("#1d1712")))
	_disc(root, door + Vector3(0.03, -0.075, 0), 0.008, 0.07, dark)
	var sitter := bird("robin", Color("#d8553a"), Color("#f1dfc4"))   # not-ui (a kind's id)
	sitter.position = door + Vector3(0.05, -0.066, 0)
	sitter.rotation.y = -PI / 2.0 + 0.5
	root.add_child(sitter)
	for k in 7:   # a vine winding up the post
		var ang := k * 1.9 + rng.randf() * 0.4
		var leaf_at := c + Vector3(cos(ang) * 0.03, 0.06 + k * 0.055, sin(ang) * 0.03)
		ModelKit.ball(root, leaf_at, 0.022, ModelKit.paint(LEAF.lightened(rng.randf() * 0.25), 0.0, 0.15),
			Vector3(1.3, 0.6, 1.0))
	ModelKit.ball(root, c + Vector3(0.035, 0.2, 0.01), 0.014, ModelKit.paint(Color("#f2d24a")))
	DecorMotion.flier(root, c + Vector3(0, HOUSE_AT + 0.42, 0), "bluebird")   # not-ui (a kind's id)


## A stone birdbath: a square plinth, a turned baluster, a wide basin with a rolled rim standing above the
## water it holds, moss and pebbles at the foot, a bird drinking on the rim and another bathing.
static func _birdbath(root: Node3D, c: Vector3, col: Color, id: String) -> void:
	var tone := col.lerp(BATH_STONE, 0.55)   # (warm stone: a blue-grey bowl reads as more water)
	var stone := ModelKit.surface(tone, "stone", 0.3)
	var smooth := ModelKit.paint(tone.lightened(0.04))
	ModelKit.box(root, c + Vector3(-0.15, 0, -0.15), c + Vector3(0.15, 0.04, 0.15), stone)
	ModelKit.box(root, c + Vector3(-0.115, 0.04, -0.115), c + Vector3(0.115, 0.075, 0.115), stone)
	lathe(root, c, [Vector2(0.0, 0.075), Vector2(0.09, 0.075), Vector2(0.095, 0.095), Vector2(0.06, 0.12),
		Vector2(0.048, 0.16), Vector2(0.074, 0.215), Vector2(0.066, 0.26), Vector2(0.044, 0.3), Vector2(0.07, 0.325),
		Vector2(0.07, 0.345), Vector2(0.05, 0.36), Vector2(0.14, 0.385), Vector2(0.225, 0.43), Vector2(0.245, 0.452),
		Vector2(0.24, 0.47), Vector2(0.21, 0.47), Vector2(0.196, 0.44), Vector2(0.0, 0.425)], BATH_SIDES, smooth)
	for y: float in [0.1, 0.33]:   # the baluster's collars, a shade darker
		ModelKit.cylinder(root, c + Vector3(0, y, 0), 0.078, 0.014, ModelKit.paint(tone.darkened(0.1)), -1.0, 14)
	ModelKit.cylinder(root, c + Vector3(0, 0.432, 0), 0.2, 0.014 + WATER_LIFT, ModelKit.water(), -1.0, BATH_SIDES)
	var rng := _rng(id)
	Tufts.grass(root, Tufts.ring(c, 0.12, 0.2, 9, rng), FOOT_TUFT)   # grass grown up round the plinth
	for k in 4:   # pebbles round the foot
		var ang := rng.randf() * TAU
		ModelKit.ball(root, c + Vector3(cos(ang) * 0.21, 0.012, sin(ang) * 0.21), rng.randf_range(0.015, 0.026),
			ModelKit.paint(STONE.darkened(rng.randf() * 0.25)), Vector3(1.2, 0.6, 1.0))
	ModelKit.ball(root, c + Vector3(-0.07, 0.447 + WATER_LIFT, 0.06), 0.03, ModelKit.paint(Color("#4f9a3c")),
		Vector3(1.0, 0.12, 1.0))   # a leaf afloat
	var drinker := bird("sparrow", Color("#7a5a3a"), Color("#e9d9bd"))   # not-ui (a kind's id)
	drinker.position = c + Vector3(0.2, 0.47, 0.06)
	drinker.rotation.y = 1.9
	drinker.rotation.x = 0.35   # (head down, drinking)
	root.add_child(drinker)
	var bather := bird("bluebird", Color("#3f7fc4"), Color("#f2ead8"))   # not-ui (a kind's id)
	bather.position = c + Vector3(-0.02, 0.447, -0.07)
	bather.rotation.y = -0.6
	root.add_child(bather)


## A wild bird of `kind` at rest (WildBird: a plain mesh), facing -z, its feet at the origin; without its file,
## the small bird drawn here in `col` and `belly`.
static func bird(kind: String, col: Color, belly: Color) -> Node3D:
	var wild := WildBird.make(kind, SONGBIRD)
	if wild == null:
		return songbird(col, belly)
	var b := Node3D.new()
	wild.rotation.y = PI / 2.0   # (WildBird faces +x)
	b.add_child(wild)
	return b


## A small bird at rest, facing -z, its feet at the origin: a round body with a pale belly, a head with a beak
## and eyes, folded wings a shade darker and a tail cocked up.
static func songbird(col: Color, belly: Color) -> Node3D:
	var b := Node3D.new()
	var paint := ModelKit.paint(col)
	var wing := ModelKit.paint(col.darkened(0.22))
	ModelKit.ball(b, Vector3(0, 0.04, 0), 0.036, paint, Vector3(0.85, 0.9, 1.25), true)
	ModelKit.ball(b, Vector3(0, 0.03, -0.012), 0.03, ModelKit.paint(belly), Vector3(0.8, 0.8, 1.0), true)
	ModelKit.ball(b, Vector3(0, 0.074, -0.03), 0.025, paint, Vector3.ONE, true)
	ModelKit.cylinder(b, Vector3(0, 0.068, -0.062), 0.009, 0.026, ModelKit.paint(Color("#e8a23a")), 0.0, 6) \
		.rotation.x = -PI / 2.0
	for side: float in [-1.0, 1.0]:
		ModelKit.ball(b, Vector3(side * 0.027, 0.045, 0.008), 0.026, wing, Vector3(0.35, 0.7, 1.3), true)
		ModelKit.ball(b, Vector3(side * 0.018, 0.08, -0.044), 0.0045, ModelKit.paint(Color("#16130f")))
		ModelKit.box(b, Vector3(side * 0.012 - 0.003, 0, -0.003), Vector3(side * 0.012 + 0.003, 0.014, 0.003),
			ModelKit.paint(Color("#c98a3a")))
	var tail := ModelKit.box(b, Vector3(-0.014, 0.036, 0.03), Vector3(0.014, 0.046, 0.085), wing)
	tail.rotation.x = 0.45
	return b


## A flat round piece standing on edge, facing +x (a door hole, a ring, a dowel when `depth` is long).
static func _disc(root: Node3D, at: Vector3, r: float, depth: float, mat: Material) -> MeshInstance3D:
	var mi := ModelKit.cylinder(root, at, r, depth, mat, -1.0, 12)
	mi.position = at
	mi.rotation.z = -PI / 2.0
	return mi


## A shape turned on a lathe round the upright axis through `c`: `profile` is its outline from the axis at
## the bottom, out and up, and back to the axis at the top, as (radius, height) points. A stretch that turns
## back toward the axis and down is a hollow (a basin's inside). Lit flat along the outline, smooth round it.
static func lathe(root: Node3D, c: Vector3, profile: Array, sides: int, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := ModelKit.scaled(sides, 8)
	for k in profile.size() - 1:
		var a: Vector2 = profile[k]
		var b: Vector2 = profile[k + 1]
		var out := Vector2(b.y - a.y, a.x - b.x).normalized()   # the outline's outward side, as (radial, up)
		for i in n:
			var corners: Array[Vector3] = []
			var normals: Array[Vector3] = []
			for pair: Array in [[a, i], [b, i], [b, i + 1], [a, i + 1]]:
				var ang := TAU * float(pair[1]) / n
				var point: Vector2 = pair[0]
				corners.append(c + Vector3(cos(ang) * point.x, point.y, sin(ang) * point.x))
				normals.append(Vector3(cos(ang) * out.x, out.y, sin(ang) * out.x))
			var facing := (normals[0] + normals[2]).normalized()
			for tri: Array in [[0, 1, 2], [0, 2, 3]]:
				var order: Array = tri
				var across := (corners[tri[1]] - corners[tri[0]]).cross(corners[tri[2]] - corners[tri[0]])
				if across.length_squared() < 1e-12:
					continue   # (at the axis a quad is a triangle: its empty half is left out)
				if across.dot(facing) > 0.0:   # (front faces run clockwise seen from outside: ModelKit.faces)
					order = [tri[0], tri[2], tri[1]]
				for v: int in order:
					st.set_normal(normals[v])
					st.add_vertex(corners[v])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	root.add_child(mi)
	return mi


static func _rng(id: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	return rng




## A lamp's glass in `col`: dim by day, alight after dark (shaders/lamp3d). Shared per colour.
static func lamp_glass(col: Color) -> ShaderMaterial:
	return _glow(col)


## Something that gives light of its own (shaders/lamp3d.gdshader; docs/WORLD.md): a lamp, lit as night falls,
## or a fire's bed of coals (`fire`), which the rain dulls.
## A flame's own glow (a fire's: it flickers and dims to coals, lamp3d `fire`), for other builders' fires.
static func fire_glow(col: Color) -> ShaderMaterial:
	return _glow(col, true)


## The glass a model's file names: ModelKit.LIVE_LAMP, then what _glow calls it (its colour and kind).
static func glow_named(named: String) -> ShaderMaterial:
	var key := named.trim_prefix(ModelKit.LIVE_LAMP).split("_")
	if key.size() != 2 or not Color.html_is_valid(key[0]):
		push_warning("%s names no lamp's glass" % named)   # not-ui (a log line)
		return _glow(Color.WHITE)
	return _glow(Color.html(key[0]), key[1] == str(true))


static func _glow(col: Color, fire := false) -> ShaderMaterial:
	# Shared per colour and kind, so the bake merges every glowing part alike into one draw.
	var key := "%s_%s" % [col.to_html(), fire]   # (as its file keeps the name: a glTF one has no colons)
	if not _glows.has(key):
		var m := ShaderMaterial.new()
		m.shader = load(LAMP_SHADER)
		m.resource_name = ModelKit.LIVE_LAMP + key
		m.set_shader_parameter("colour", col)
		m.set_shader_parameter("fire", 1.0 if fire else 0.0)
		_glows[key] = m
	return _glows[key]




## Path tiles: packed dirt, laid bricks, or flagstones, flush with the grass.
## A plank footbridge: separate planks with gaps, beams underneath, posts with caps and two rails.
static func _bridge(root: Node3D, c: Vector3, col: Color, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 31 + 17
	ModelKit.box(root, c + Vector3(-0.3, 0, -0.32), c + Vector3(0.3, 0.012, 0.32), ModelKit.water(), false)
	var boards := ModelKit.surface(col, "boards", 0.0)
	var dark := ModelKit.paint(col.darkened(0.25))
	for x: float in [-0.3, 0.3]:  # the beams the planks rest on
		ModelKit.box(root, c + Vector3(x - 0.03, 0.08, -0.34), c + Vector3(x + 0.03, 0.13, 0.34), dark)
	var planks := 9
	for k in planks:
		var z := -0.3 + 0.6 * (k + 0.5) / planks
		var lift := rng.randf_range(-0.004, 0.006)
		ModelKit.box(root, c + Vector3(-0.42 + rng.randf_range(0, 0.02), 0.13 + lift, z - 0.026),
			c + Vector3(0.42 - rng.randf_range(0, 0.02), 0.16 + lift, z + 0.026), boards)
	for side: float in [-1.0, 1.0]:
		var x := 0.4 * side
		for z: float in [-0.3, 0.0, 0.3]:
			ModelKit.box(root, c + Vector3(x - 0.02, 0.1, z - 0.02), c + Vector3(x + 0.02, 0.4, z + 0.02), dark)
			ModelKit.cylinder(root, c + Vector3(x, 0.4, z), 0.032, 0.03, dark, 0.014, 4)
		for y: float in [0.22, 0.34]:
			ModelKit.box(root, c + Vector3(x - 0.012, y, -0.31), c + Vector3(x + 0.012, y + 0.028, 0.31), ModelKit.paint(col))


static func _pond(root: Node3D, fp: Vector2i, fountain: bool, col: Color) -> void:
	var c := Vector3(fp.x / 2.0, 0, fp.y / 2.0)
	var r := minf(fp.x, fp.y) * 0.42
	if fountain:
		ModelKit.cylinder(root, c, r, 0.18, ModelKit.surface(col, "stone", 0.2), -1.0, 24)
		ModelKit.cylinder(root, c + Vector3(0, 0.17, 0), r * 0.9, WATER_LIFT + 0.01, ModelKit.water(), -1.0, 24)
		ModelKit.cylinder(root, c, 0.08, 0.6, ModelKit.paint(col), 0.06, 10)
		ModelKit.cylinder(root, c + Vector3(0, 0.6, 0), 0.3, 0.06, ModelKit.paint(col), 0.25, 16)
		ModelKit.cylinder(root, c + Vector3(0, 0.65, 0), 0.26, WATER_LIFT + 0.01, ModelKit.water(), -1.0, 16)
		# The spout, its jet falling back into the upper bowl, and the bowl spilling over into the basin.
		ModelKit.cylinder(root, c + Vector3(0, 0.64, 0), 0.025, 0.07, ModelKit.paint(col), 0.018, 8)
		DecorMotion.spray(root, c + Vector3(0, 0.71, 0), DecorMotion.JET)
		DecorMotion.spill(root, c, [[FOUNTAIN_FALL, r * 0.86]])
		_pond_bank(root, c, r + 0.12, r + 0.12, 3)
	else:
		PondModel.build(root, c, r, r * 0.85, 5, 3)
		_ducks(root, c + Vector3(0, PondModel.WATER_LEVEL + 0.01, 0), r * 0.55)


## What grows and lies at a water's edge: a ring of stones (with a gap or two), and reeds in clumps, so the
## water sits in the ground. `rx` and `rz` are the bank's half sizes; `seed_value` makes each water its own.
static func _pond_bank(root: Node3D, c: Vector3, rx: float, rz: float, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 131
	var stones := 16
	for i in stones:
		if i % 7 == 3:
			continue  # a gap in the stones: a place to drink
		var a := TAU * i / stones + rng.randf_range(-0.1, 0.1)
		var size := rng.randf_range(0.04, 0.085)
		var stone := ModelKit.facet_ball(root, c + Vector3(cos(a) * rx, 0.015, sin(a) * rz), size,
			ModelKit.paint(Color("#9a9588").darkened(rng.randf() * 0.25)), Vector3(1.2, 0.7, 1.0))
		stone.rotation.y = rng.randf() * TAU
	for k in 3:
		var a := rng.randf() * TAU
		var at := c + Vector3(cos(a) * (rx + 0.05), 0.0, sin(a) * (rz + 0.05))
		for j in 4:
			var reed_h := rng.randf_range(0.14, 0.26)
			var reed := ModelKit.cylinder(root,
				at + Vector3(rng.randf_range(-0.04, 0.04), 0.0, rng.randf_range(-0.04, 0.04)),
				0.006, reed_h, ModelKit.paint(Color("#6f9a3c")), 0.002, 4)
			reed.rotation = Vector3(rng.randf_range(-0.2, 0.2), 0.0, rng.randf_range(-0.2, 0.2))
			ModelKit.cylinder(root, at + Vector3(0.0, reed_h * 0.85, 0.0), 0.012, 0.04,
				ModelKit.paint(Color("#7a5a30")), 0.01, 5)
	var feet := []   # the lawn's grass grown long between the stones
	for k in BANK_TUFTS:
		var a := TAU * (k + rng.randf()) / BANK_TUFTS
		var out := rng.randf_range(0.9, 1.2)
		feet.append(c + Vector3(cos(a) * rx * out, 0.0, sin(a) * rz * out))
	Tufts.grass(root, feet, FOOT_TUFT)


## Two ducks paddling round a pond, apart from each other.
static func _ducks(root: Node3D, centre: Vector3, reach: float) -> void:
	for k in 2:
		var paddle: Dictionary = DecorMotion.PADDLING.duplicate()
		paddle["radius"] = reach * (1.0 - 0.3 * k)
		paddle["phase"] = PI * k * 3.1
		DecorMotion.paddler(root, centre, Color.WHITE if k == 0 else BROWN_DUCK, paddle)


## Loose straw round a thing's foot: `n` short strands lying on the ground in a ring between `inner` and `outer`
## from its centre.
static func _straw(root: Node3D, c: Vector3, inner: float, outer: float, n: int, id: String) -> void:
	var rng := _rng(id + ":straw")
	for k in n:
		var ang := rng.randf() * TAU
		var d := rng.randf_range(inner, outer)
		var strand := ModelKit.box(root, Vector3(-0.04, 0, -0.003), Vector3(0.04, 0.004, 0.003),
			ModelKit.paint(HAY.darkened(rng.randf_range(0.0, 0.25))), false)
		strand.position = c + Vector3(cos(ang) * d, 0.002, sin(ang) * d)
		strand.rotation.y = rng.randf() * TAU


static func _small_sign(root: Node3D, id: String, c: Vector3, col: Color, o: Dictionary) -> void:
	match id:
		"mailbox":
			_mailbox(root, c, col, id)
		"farm_stand":
			_farm_stand(root, c, col, id)
		"mastery_sign", "perfect_bunch":
			# The mastered item's colour (a crop, tree or animal), or a bunch's flower's.
			var shown := Game.mastery.colour_of(str(o.get("crop", o.get("flower", ""))))
			var accent := Color.html(shown) if shown != "" else col
			if id == "perfect_bunch":
				_bunch(root, c, accent, id)
			else:
				_mastery_sign(root, c, accent)


## A mystery young on the farm (YoungModel.build, kept here for the tools).
static func build_young(it: Dictionary, o: Dictionary, growth: float) -> Node3D:
	return YoungModel.build(it, o, growth)
