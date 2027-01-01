class_name ModelKit
extends RefCounted
## The building blocks of the farm's 3D models: boxes, prisms, cylinders, cones, spheres and roofs, each a
## mesh with its normals facing out, placed under a parent node; and the shared materials they're made of
## (made once and reused, so a farm of buildings needs a handful of materials, not hundreds).

const BAR_BEVEL := 0.006       # how much a bar's long edges are taken off (ModelKit.bar), at most this share
const BAR_MOST := 0.3          # of its thinner side
const PAINT_SHADER := "res://shaders/paint3d.gdshader"
const FROND_SHADER := "res://shaders/frond3d.gdshader"   # a palm's fronds, a banana tree's leaves (FrondMesh)
const FROND_LEAVES := "res://art/textures/frond_leaves.png"   # tools/make_frond_leaves.py
const STAR_SHADER := "res://shaders/star3d.gdshader"     # a Galaxy tree's stars
const LEAF_SHADERS: Array[String] = [CROWN_SHADER, FROND_SHADER]   # what a tree's leaves are drawn by
const LEAF_TOUCHES := {"rainbow": 2, "sunset": 3, "glint": 4}   # a tree's touch -> leaf_touch.gdshaderinc's number
const CROWN_SHADER := "res://shaders/crown3d.gdshader"   # a crown painted in leaf sprays (TreeModel)
# What is never made simpler when seen from far (ModelKit.bake).
const WHOLE_SHADERS: Array[String] = [FRUIT_SHADER, FROND_SHADER, STAR_SHADER, CROWN_SHADER]
const LEAF_CLUMP := "res://art/textures/leaf_clump.png"   # the clump of leaves a crown is covered in
const SPRAY_CURVE := 2.2   # a crown's painted tones are screen colours: its shader brings them to the light's scale..
const SPRAY_DEPTH := 0.56  # ..and shows this much of that as the leaf in full sun
const SPRIG_SIZE := 64         # the leaf-cluster texture, in pixels a side
# The names a model's file gives its materials (a glTF file carries plain materials; these say which they are).
# PAINT and WALL become instances of the master shader (AssetRegistry.master_for); the LIVE ones are the kit's
# own shared materials, put back when the file is drawn (`adopt`).
const FILE_PAINT := "paint"
const FILE_WALL := "wall"
const LIVE_GLASS := "kit_glass"
const LIVE_GLOW := "kit_glow"
const LIVE_SHADE := "kit_shade"
const LIVE_WATER := "kit_water"
const LIVE_POND := "kit_pond"
const LIVE_SHINE := "kit_shine"
const LIVE_FIRE_GLOW := "kit_fire_glow"
const LIVE_FRAME := "kit_frame"
const LIVE_YARD := "kit_yard"
const LIVE_LEAVES := "kit_leaves"   # a building's beds and bushes (BuildingGreens): the trees' own leaves
const LEAF_REACH := 0.2             # how far such a leaf may reach past its mesh's box, tiles
const LIVE_ICE := "kit_ice"         # (IceKit: ice, its foot in the water, and snow that lies whatever the weather)
const LIVE_ICE_FOOT := "kit_ice_foot"
const LIVE_POWDER := "kit_powder"
const LIVE_CROWN := "kit_crown"     # (trees built into a building: their leaves rustle, as every tree's)
const LIVE_FALLS := "kit_falls"     # (falling water: its sheets, its rings and its white water in one mesh)
const LIVE_TUFTS := "kit_tufts"     # (Tufts: a thing's grass)
const LIVE_BLOOM := "kit_bloom:"    # ..and a painted flower's card, by its picture (PaintedBloom.card_material)
const FILED_BLOOM := "kit_bloom_"   # (..as a glTF file can spell it)
const LIVE_LAMP := "kit_lamp_"      # ..and a lamp's glass, by its colour (DecorModel.lamp_glass)
const SHADE_STRENGTH := 0.5   # how dark the soft shade round a building's foot is at its middle
const SHADE := "shade_only"     # not-ui: the part of a file that casts the shadow and is not seen (is_shade)..
const BODY := "body"            # not-ui: the parts it casts it for..
const SHADE_ALL := "_leaves"     # not-ui: ..its leaves' too (from the plain shapes under them)..
const SHADE_KEPT := 8.0         # a shape this light already keeps its faces this many times further out (lod_bias)
# ..and a file's leaves all stay, however far: a card's corners are one point until it is drawn (crown3d), so a far
# shape of them has none left (on a low phone the Poultry Farm's trees stood bare).
const LEAVES_KEPT := 1000.0
const LEAVES := "leaves"         # not-ui: (the name of a file's leaves)
const SHADED := &"shaded"      # not-ui: ..and on the parts it casts it for
const SKYWARD := 100.0        # a point this far under a roof is under every slope of it
const RAKE_COLOUR := Color("#f3eee2")   # barge boards up a roof's sloped ends
const RAKE_WIDTH := 0.032
const EDGE_DARKEN := 0.22     # a roof's thick edges and ridge caps: its own colour this much darker..
const EDGE_INK := Color("#6b4a36")   # ..and drawn this far toward a warm dark brown, never toward black: a navy
const EDGE_WARMTH := 0.3             # or dark brown roof kept a near-black band (the storybook family's warm ink)
const FLARE := 0.06           # a roof's eaves kick out this much further, at a shallower slope (a storybook roof)..
const FLARE_DROP := 0.3       # ..falling this share of what the slope above would over that run
const EAVE_THICK := 0.045      # a roof's edge is this thick at the eaves..
const FASCIA := 0.02          # ..over a board this high in the trim's colour
const DOME_FILL := 0.9   # a dome's width, as a share of the roof it stands on
const BARREL_STEPS := 8        # the flat strips a round roof is bent from
const CORNICE := 0.07    # the slab under it
const DOME_DRUM := 0.14  # and the drum it stands on
const RIDGE_CAP := 0.03      # the cap along a ridge: half its width, and its height
const SPRIG_LEAF_WIDE := 1.7   # how broad each is, of the slim leaf they were (thin pointed leaves read as sharp)..
const SPRIG_LEAF_ROUND := 0.45  # ..and how round its ends are (1: pointed like a blade; less: blunter)
# A tree's fruit is never made simpler with distance (bake keeps it whole: simplified, it turned into gems), so every
# ripe tree in view draws all of its fruit, always: round enough to stay a fruit from the farm's distance, no more.
const STAR_SIDES := 6           # a star on a Galaxy tree: a few pixels, so its inner ring has half as many
const HALF_MIDDLE := 0.85       # radians from a half ball's middle to its inner ring..
const HALF_EDGE := 1.7          # ..and to its edge (a quarter turn is 1.57: the edge lies just behind)
const HALF_STEP := 0.05         # half balls facing this near alike are one mesh
const FRUIT_SHADER := "res://shaders/fruit3d.gdshader"
# Meta: where the middle a part grows about is, in the part's own space (else its origin).
const FRUIT_AT := &"fruit_middle"
const FRUIT := &"fruit_turn"   # meta on a fruit: its turn to grow, 0..1 (bake writes it into the fruit's vertices)
const KEEP := &"keep_unbaked"  # meta on a part that moves on its own: bake leaves it whole

## Tessellation: enough to read round at farm zoom on a phone, no more (each ball is ~170 triangles,
## each cylinder ~48, before the shadow pass draws them again).
const GLASS_DAY := Color("#9cc7da")
const GLASS_LIT := Color("#8a6a3a")           # a window at night: its glass..
const LAMPLIGHT := Color(1.0, 0.62, 0.22)     # ..and the light in it (owner's pick B, 25 Dec: golden, not lemon-white)
const POOL_GAIN := 1.5                        # how bright the middle of a pool of light is..
const SPILL_GAIN := 0.6                       # ..and of the wide light a home or a lamp spills round it,
const SPILL_FALLOFF := 1.7                    # which fades this fast
const HALO_SHADER := "res://shaders/halo3d.gdshader"
const GLASS_GLOW := 1.7      # how bright lit windows are at night (emission energy at full dark)
const GOLD_CALM := 0.98    # ..and a hair under it calm gold: no gleam sweeps over it (a carved or turning thing)
const GOLD_SHINE := 1.0   # paint's shine at its very top is gold (no other paint shines past 0.9: finish_gold)
const GLOW_SHADER := "res://shaders/glow3d.gdshader"   # the pools of light on the ground (windows, lamps, fire)
const GOLD := Color("#e2b23a")        # gold, when a part names no shade of its own
const FIRE_POOL := Color(1.0, 0.56, 0.22)
const FIRE_FALLOFF := 1.15  # a fire's light fades slower than a window's (its middle is under its own stones)..
const FIRE_GAIN := 1.35     # ..and burns brighter   # the light a fire throws on the ground (a window's is yellower)
const GROUND_LAYER := 1 << 12  # the flat ground (meadow, lawn, beds): the water's mirror leaves it out (WaterMirror)
const NIGHT_LAYER := 1 << 10   # the render layer of the light pools windows and lamps throw: looked at only at night
const POOLS_FROM := 0.01       # how dark it is before a pool of light is worth drawing
const GLOW_LIFT := 0.02      # a pool of light lies this far above the ground
const FACET_SEGMENTS := 8     # a faceted ball: around
const FACET_RINGS := 4        # and up
const MIN_DETAIL := 0.35
const SOFT_SHOWN := 0.01       # while `soften` is on, a box has its edges cut `soften` of its thinnest side when that
                               # cut is this wide or more (about a pixel at the farm's zoom: a smaller one is triangles
const SOFT_MOST := 0.02        # for nothing), at most this
const BALL_SEGMENTS := 8
const BALL_RINGS := 5
const SMOOTH_SEGMENTS := 12   # the balls that make up an animal's body and head: round, not faceted
const SMOOTH_RINGS := 7

const CYLINDER_SIDES := 12


## Shaders that tint by vertex colour, and the colour parameter each one's materials set.
const TINT_PARAMS := {"res://shaders/paint3d.gdshader": "albedo", "res://shaders/wall3d.gdshader": "base_color",
	CROWN_SHADER: "albedo", FRUIT_SHADER: "albedo",
	"res://shaders/frond3d.gdshader": "albedo", "res://shaders/star3d.gdshader": "albedo"}

const WHITE_TWIN := &"white_twin"  # meta on a white twin
const LOD_LEVELS := &"lod_levels"   # meta on a baked mesh: how many simpler levels it carries
# A baked mesh this big or bigger gets simpler versions for when it is drawn small. (600 until 23 Dec: pickets, a
# thing's flowers and a bale's straw, 200 or so each and drawn by the hundred, were a fifth of a full farm's
# triangles.)
const LOD_MIN_TRIANGLES := 180
const LOD_NORMAL_MERGE := 25.0     # degrees: faces this close in angle may merge when a level is made simpler
const LOD_NORMAL_SPLIT := 60.0     # and faces this far apart keep a hard edge
const WALL_SHADER := "res://shaders/wall3d.gdshader"
const WALL_STYLES := 8             # boards, logs, stone, plaster, shingles, metal, planks, fine stone
const WALL_AO_STEP := 0.02         # the ground shade packed for a wall is a whole number of these



## Materials of the builders' own that draw a mesh by its vertex colours alone: a file carries them as paint.
const MACHINE_RIM := 0.15      # a machine's paint: how much of the edge light it takes..
const MACHINE_PATCHES := 0.2   # ..and of the brushy patches
const VEHICLE_SNOW := 0.15     # of winter's snow a vehicle's paint keeps (vehicle_paint)
static var paint_like: Array[Material] = []
static var roof_trim := RAKE_COLOUR   # the colour of roofs' edge boards being built (gold on a maxed building)
static var _facet_mesh: ArrayMesh
static var _facet_low: ArrayMesh   # the same ball with fewer facets, for crowds
## How much detail the parts built now get, 1 full .. MIN_DETAIL: orchards and gardens build dozens of the
## same model, so BuildingFill lowers it while it builds them (fewer sides, rings, clumps and petals).
static var detail := 1.0
## While a decoration is built (DecorModel.build, LinkModels.node: `styled`), its colours are held off white
## (DecorPaint.held: the sun lifts a light colour to white on screen) and its boxes have their edges cut `soften` of
## their thinnest side, so a decoration reads as made and painted, not pale and modelled (owner, 12 Dec).
static var held := false
static var soften := 0.0
## How thick the roofs being built have their edges, barge boards and ridge caps, against a building's (a small
## house sets it lower round its own roof, owner 16 Dec: thick trim on a little roof hid the house under it).
static var trim_scale := 1.0
## Set while an animal is built: its balls are round (SMOOTH_*), not the coarse ones trees and rocks use.
static var round_balls := false
static var _half_balls := {}      # which way it faces and its sides -> the half ball (front_ball)
static var _materials := {}  # key -> Material

static var _meshes := {}     # key -> Mesh (shared unit shapes)


static var _white := {}   # material id -> [white twin, colour]
## Whether `bake` gives big meshes simpler levels of detail (off for one-off close-ups such as item pictures).
static var lods := true


## What `build` makes (a Callable returning a Node3D) built with colours held or not and boxes softened by `cut`,
## the switches put back as they were after (so a build inside another keeps the outer one's).
static func styled(hold: bool, cut: float, build: Callable) -> Node3D:
	var was := [held, soften]
	held = hold
	soften = cut
	var made: Node3D = build.call()
	held = was[0]
	soften = was[1]
	return made



## Where `part` stands in `top`'s space: the transforms from it up to `top` (a model's piece inside its whole).
static func relative(top: Node3D, part: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n := part
	while n != null and n != top:
		t = n.transform * t
		n = n.get_parent() as Node3D
	return t

# ---------------------------------------------------------------- materials


## A plain coloured material (matte unless `shine`), darkening where it meets the ground (paint3d).
static func paint(col: Color, shine := 0.0, sway := 0.0) -> ShaderMaterial:
	if held:
		col = DecorPaint.held(col)
	var key := "paint:%s:%.2f:%.3f" % [col.to_html(), shine, sway]
	if not _materials.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/paint3d.gdshader")
		m.set_shader_parameter("albedo", col)
		m.set_shader_parameter("roughness", 1.0 - shine * 0.6)
		m.set_shader_parameter("specular", 0.1 + shine * 0.4)
		if sway > 0.0:
			m.set_shader_parameter("sway", sway)
		_materials[key] = m
	return _materials[key]


## A vehicle's paint: a machine's, keeping only VEHICLE_SNOW of winter's powder (owner, 14 Dec: the snow sheet's
## tractor came out spotted like a cow; a vehicle is driven, its snow shaken off).
static func vehicle_paint(col: Color) -> ShaderMaterial:
	var key := "vehicle:%s:%s" % [col.to_html(), held]
	if not _materials.has(key):
		var m := machine(col).duplicate() as ShaderMaterial
		m.set_shader_parameter("snow_keep", VEHICLE_SNOW)
		_materials[key] = m
	return _materials[key]


## A tree's fruit in `col`: it grows and colours on the tree (shaders/fruit3d.gdshader). Mark each fruit made
## with it (`mark_fruit`) so the merged model knows where each one's middle is and when its turn comes.
## A machine's paint (vehicles): even and matte, with little of the sun-side edge light and the brushy patches
## that suit a painted wall or a coat, which on a curved panel read as a white glaze (owner, 12 Dec).
static func machine(col: Color) -> ShaderMaterial:
	if held:
		col = DecorPaint.held(col)
	var key := "machine:%s" % col.to_html()
	if not _materials.has(key):
		var m := (paint(col) as ShaderMaterial).duplicate() as ShaderMaterial
		m.set_shader_parameter("edge_rim", MACHINE_RIM)
		m.set_shader_parameter("patches", MACHINE_PATCHES)
		m.set_shader_parameter("specular", 0.0)
		_materials[key] = m
	return _materials[key]


## The material of every tree's fruit (FruitClumps: its colours are in its vertices); `sway`: how far its tree bends
## in the wind (`sway_all` gives it the tree's own, so it rides its branch).
static func fruits(sway := 0.0) -> ShaderMaterial:
	var key := "fruits:%.3f" % sway
	if not _materials.has(key):
		var m := ShaderMaterial.new()
		m.shader = load(FRUIT_SHADER)
		m.set_shader_parameter("albedo", Color.WHITE)
		m.set_shader_parameter("clump", load(FruitClumps.PICTURE))
		m.set_shader_parameter("sway", sway)
		_materials[key] = m
	return _materials[key]


## A small round thing that is one of many on a tree and never turned (a star), `radii` big, with `sides` to its
## outline and marked with its turn: only the half of it that faces the farm's camera (the camera never turns, nor
## does a tree), round and lit as the whole ball. A tree's fruit was two fifths of its triangles (24 Dec), a whole
## ball of 80 for each apple where 30 show the same. `tiny`: too small to tell round from cornered, so plainer still.
static func front_ball(parent: Node3D, centre: Vector3, radii: Vector3, mat: Material, sides: int,
		turn: float, tiny := false) -> MeshInstance3D:
	var turned := parent.basis
	var above := parent.get_parent()
	while above is Node3D:
		turned = (above as Node3D).basis * turned
		above = above.get_parent()
	# (a ball drawn out or squashed shows the half whose own middle lies this way)
	var eye := ((turned.orthonormalized().inverse() * PaintedCrops.facing().z) / radii).normalized()
	var mi := MeshInstance3D.new()
	mi.mesh = _half_ball(eye.snapped(Vector3.ONE * HALF_STEP).normalized(), sides, tiny)
	mi.position = centre
	mi.scale = radii
	mi.material_override = mat
	parent.add_child(mi)
	mark_fruit(mi, turn)
	return mi


## Half a ball of radius 1 about `eye`, a hair more than half so its edge is never seen: a point at its middle, a ring
## half way out and one of `sides` round its edge. The ring half way out has as many sides, for a fruit half sunk in a
## leaf shows that ring as its outline (with half as many an apple was a diamond); a `tiny` one has half as many.
## Made once and shared.
static func _half_ball(eye: Vector3, sides: int, tiny: bool) -> ArrayMesh:
	var key := "%s|%d|%s" % [eye, sides, tiny]
	if _half_balls.has(key):
		return _half_balls[key]
	var inside := sides / 2 if tiny else sides
	var edge_sides := inside * 2 if tiny else sides
	var across := eye.cross(Vector3.UP if absf(eye.y) < 0.9 else Vector3.RIGHT).normalized()
	var up := across.cross(eye)
	var at := PackedVector3Array([eye])
	for ring: Vector2 in [Vector2(inside, HALF_MIDDLE), Vector2(edge_sides, HALF_EDGE)]:
		for k in int(ring.x):
			var round_it := TAU * k / ring.x
			at.append((eye * cos(ring.y) + (across * cos(round_it) + up * sin(round_it)) * sin(ring.y)).normalized())
	var faces := PackedInt32Array()
	var step := edge_sides / inside   # (sides of the edge to one of the ring's)
	for k in inside:
		var inner := 1 + k
		var beside := 1 + (k + 1) % inside
		faces.append_array([0, inner, beside])
		for s in step:
			faces.append_array([inner, 1 + inside + k * step + s, 1 + inside + (k * step + s + 1) % edge_sides])
		faces.append_array([inner, 1 + inside + (k + 1) * step % edge_sides, beside])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = at
	arrays[Mesh.ARRAY_NORMAL] = at
	arrays[Mesh.ARRAY_INDEX] = faces
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_half_balls[key] = mesh
	return mesh


## Marks a part as one fruit whose turn to grow is `turn` (0 first, 1 last).
static func mark_fruit(part: MeshInstance3D, turn: float) -> void:
	part.set_meta(FRUIT, clampf(turn, 0.0, 1.0))


## A fruit's arrays with its middle (`middle`, in the merged model's space) and its turn in every vertex: UV is
## the middle's x and y, UV2 its z and the turn (fruit3d reads them to grow the fruit about its own middle).
static func fruit_arrays(arrays: Array, middle: Vector3, turn: float) -> Array:
	var out := arrays.duplicate()
	var count := (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	uv.resize(count)
	uv2.resize(count)
	uv.fill(Vector2(middle.x, middle.y))
	uv2.fill(Vector2(middle.z, turn))
	out[Mesh.ARRAY_TEX_UV] = uv
	out[Mesh.ARRAY_TEX_UV2] = uv2
	return out


## One white painted material that reads each part's shine from its vertex alpha (see `shine_arrays`), so parts of
## every finish can share a surface: a skinned animal is one draw instead of one per finish.
static func coat() -> ShaderMaterial:
	if not _materials.has("coat"):
		var m := ShaderMaterial.new()
		m.shader = load(PAINT_SHADER)
		m.set_shader_parameter("albedo", Color.WHITE)
		m.set_shader_parameter("shine_in_alpha", true)
		m.set_meta(WHITE_TWIN, true)
		_materials["coat"] = m
	return _materials["coat"]


## The one white wall material that reads each part's pattern and ground shade from its vertex alpha (`wall_pack`).
static func wall_coat() -> ShaderMaterial:
	if not _materials.has("wall_coat"):
		var m := ShaderMaterial.new()
		m.shader = load(WALL_SHADER)
		m.set_shader_parameter("base_color", Color.WHITE)
		m.set_shader_parameter("packed_in_alpha", true)
		m.set_meta(WHITE_TWIN, true)
		_materials["wall_coat"] = m
	return _materials["wall_coat"]


## A wall's pattern (0..WALL_STYLES-1) and ground shade packed into one vertex alpha: 32 steps of each
## WALL_AO_STEP of shade per pattern (shaders/wall3d.gdshader unpacks it the same way).
static func wall_pack(style: int, ao: float) -> float:
	var shade := clampi(roundi(ao / WALL_AO_STEP), 0, 31)
	return float(clampi(style, 0, WALL_STYLES - 1) * 32 + shade) / 255.0


## The shine (0..1) a painted material was made with (the inverse of `paint`'s roughness curve).
static func shine_of(mat: Material) -> float:
	return clampf((1.0 - float((mat as ShaderMaterial).get_shader_parameter("roughness"))) / 0.6, 0.0, 1.0)


## Whether a material is a plain painted one that can join the shared `coat` (not swaying in the wind).
static func is_coatable(mat: Material) -> bool:
	var sm := mat as ShaderMaterial
	return sm != null and sm.shader != null and sm.shader.resource_path == PAINT_SHADER \
		and float(sm.get_shader_parameter("sway") if sm.get_shader_parameter("sway") != null else 0.0) <= 0.0 \
		and float(sm.get_shader_parameter("edge_rim") if sm.get_shader_parameter("edge_rim") != null else 1.0) >= 1.0


## Arrays whose vertex colours (made by `tint_arrays`) carry `shine` in their alpha, for the `coat` material.
static func shine_arrays(arrays: Array, shine: float) -> Array:
	var out := arrays.duplicate()
	var colours: PackedColorArray = (arrays[Mesh.ARRAY_COLOR] as PackedColorArray).duplicate()
	for i in colours.size():
		colours[i].a = shine
	out[Mesh.ARRAY_COLOR] = colours
	return out


## A star on a Galaxy tree (shaders/star3d.gdshader) in `col`: each a small ball marked with `mark_fruit` (its
## own number in place of a turn to grow); `sway` bends it with its tree.
static func star_paint(col: Color, sway := 0.0) -> ShaderMaterial:
	var key := "star:%s:%.3f" % [col.to_html(), sway]
	if not _materials.has(key):
		var m := ShaderMaterial.new()
		m.shader = load(STAR_SHADER)
		m.set_shader_parameter("albedo", col)
		m.set_shader_parameter("sway", sway)
		_materials[key] = m
	return _materials[key]


## Gives every leaf under `root` a limited tree's `touch` (LEAF_TOUCHES; others have nothing on the leaves): the
## same materials, with the touch on, shared by every tree that has it.
static func touch_all(root: Node, touch: String) -> void:
	var which := int(LEAF_TOUCHES.get(touch, 0))
	if which == 0:
		return
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):   # not-ui (a class)
		var m := mi.material_override as ShaderMaterial
		if m == null or m.shader == null or not LEAF_SHADERS.has(m.shader.resource_path):
			continue
		var key := "touch:%d:%d" % [m.get_instance_id(), which]
		if not _materials.has(key):
			var own := m.duplicate() as ShaderMaterial
			own.set_shader_parameter("touch", which)
			_materials[key] = own
		mi.material_override = _materials[key]


## The material of a palm's fronds and a banana tree's leaves (white: the colour is in the vertices; FrondMesh
## makes them); `sway` bends them with their tree and sets each frond bobbing.
static func fronds(sway := 0.0) -> ShaderMaterial:
	var key := "fronds:%.3f" % sway
	if not _materials.has(key):
		var m := ShaderMaterial.new()
		m.shader = load(FROND_SHADER)
		m.set_shader_parameter("leaves", load(FROND_LEAVES))
		m.set_shader_parameter("sway", sway)
		_materials[key] = m
	return _materials[key]


## The material of a crown painted in leaf sprays (white: the tones are in the vertices); `sway` bends it in the wind.
static func sprays(shine := 0.0, sway := 0.0) -> ShaderMaterial:
	var key := "sprays:%.2f:%.3f" % [shine, sway]
	if not _materials.has(key):
		var m := ShaderMaterial.new()
		m.shader = load(CROWN_SHADER)
		m.set_shader_parameter("albedo", Color.WHITE)
		m.set_shader_parameter("roughness", 1.0 - shine * 0.6)
		m.set_shader_parameter("specular", 0.1 + shine * 0.4)
		m.set_shader_parameter("curve", SPRAY_CURVE)
		m.set_shader_parameter("clump", load(LEAF_CLUMP))
		m.set_shader_parameter("depth", SPRAY_DEPTH)
		if sway > 0.0:
			m.set_shader_parameter("sway", sway)
		elif shine == 0.0:
			m.resource_name = LIVE_LEAVES
		_materials[key] = m
	return _materials[key]


## The leaves of trees built into a building: as `sprays`, rustling as every tree's do, and its blossom keeps its pink
## in the sun and the shade.
static func built_crown() -> ShaderMaterial:
	if not _materials.has(LIVE_CROWN):
		var m := sprays(0.0, TreeSpec.SWAY).duplicate() as ShaderMaterial
		m.set_shader_parameter("rosy_leaves", 1.0)
		m.resource_name = LIVE_CROWN
		_materials[LIVE_CROWN] = m
	return _materials[LIVE_CROWN]


## Whether `mat` is a crown's or a bush's leaves, of any plant (or their white twin, which a merged part wears).
static func is_leaves(mat: Material) -> bool:
	return mat != null and (mat == sprays(0.0, TreeSpec.SWAY) or mat.resource_name in [LIVE_LEAVES, LIVE_CROWN])


## Makes every painted part under `root` bend in the wind by `amount` (paint3d's sway, by height above
## the model's foot), keeping each part's colour and shine. Applied before baking, the parts still merge
## into one draw (they share the swaying white twin).
## `solid` false leaves the painted solid parts still (a tree: its leaves and fruit move, its trunk stands).
static func sway_all(root: Node, amount: float, solid := true) -> void:
	if root is MeshInstance3D:
		var mi := root as MeshInstance3D
		var m := mi.material_override as ShaderMaterial
		if m != null and m.shader != null and m.shader.resource_path == CROWN_SHADER:
			var sr := float(m.get_shader_parameter("roughness"))
			mi.material_override = sprays((1.0 - sr) / 0.6, amount)
		elif m != null and m.shader != null and m.shader.resource_path == FROND_SHADER:
			mi.material_override = fronds(amount)
		elif m != null and m.shader != null and m.shader.resource_path == STAR_SHADER:
			var star = m.get_shader_parameter("albedo")
			mi.material_override = star_paint(star if star is Color else Color(star.x, star.y, star.z), amount)
		elif m != null and m.shader != null and m.shader.resource_path == FRUIT_SHADER:
			mi.material_override = fruits(amount)
		elif solid and m != null and m.shader != null and m.shader.resource_path == PAINT_SHADER:
			var rough := float(m.get_shader_parameter("roughness"))
			var col = m.get_shader_parameter("albedo")
			mi.material_override = paint(col if col is Color else Color(col.x, col.y, col.z), (1.0 - rough) / 0.6, amount)
	for c in root.get_children():
		sway_all(c, amount, solid)


## A wall or roof surface with a pattern (see shaders/wall3d.gdshader): boards, logs, stone, plaster,
## shingles, metal or planks (a barn's upright boards). `scale` is the pattern's size (1 a building's; under 1
## finer courses, for something so big that a building's stones would make a toy of it).
static func surface(col: Color, style: String, ao := 0.45, scale := 1.0) -> ShaderMaterial:
	if held:
		col = DecorPaint.held(col)
	var key := "surface:%s:%s:%.2f:%.2f" % [col.to_html(), style, ao, scale]
	if not _materials.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/wall3d.gdshader")
		m.set_shader_parameter("base_color", col)
		m.set_shader_parameter("style", ["boards", "logs", "stone", "plaster", "shingles", "metal",
			"planks", "fine_stone"].find(style))
		m.set_shader_parameter("ground_ao", ao)
		m.set_shader_parameter("scale", scale)
		_materials[key] = m
	return _materials[key]


## Glass that catches the sky, and glows warm at night (`glow` 0..1, shared by every window).
static func glass() -> ShaderMaterial:
	if not _materials.has("glass"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/plain3d.gdshader")
		m.set_shader_parameter("albedo", GLASS_DAY)
		m.set_shader_parameter("roughness", 0.15)
		m.set_shader_parameter("specular", 0.9)
		m.set_shader_parameter("glow", LAMPLIGHT)
		m.set_shader_parameter("strength", 0.0)
		m.resource_name = LIVE_GLASS
		_materials["glass"] = m
	return _materials["glass"]


## Whether the pools of light are worth drawing at `glow` (by day each was a draw of nothing at all: one a
## building, one a lamp). The farm's camera looks at their layer only then (Farm3D.set_night).
static func pools_show(glow: float) -> bool:
	return glow > POOLS_FROM


static func set_window_glow(glow: float) -> void:
	glass().set_shader_parameter("strength", glow * GLASS_GLOW)
	glass().set_shader_parameter("albedo", GLASS_DAY.lerp(GLASS_LIT, glow))
	spill_material().set_shader_parameter("strength", glow)
	halo_material().set_shader_parameter("strength", glow)
	glow_material().set_shader_parameter("strength", glow)
	fire_glow_material().set_shader_parameter("strength", glow)
	ShaderGlobals.set_value(&"dark", glow)  # butterflies and fireflies read it too


## The shared material of the soft shade a building stands in (shaders/contact3d).
static func shade_material() -> ShaderMaterial:
	if not _materials.has("shade"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/contact3d.gdshader")
		m.set_shader_parameter("strength", SHADE_STRENGTH)
		_materials["shade"] = m
	return _materials["shade"]


## The name a model's file gives `mat` (FILE_PAINT, FILE_WALL or a LIVE name), or "" when a file cannot carry it.
static func file_name_of(mat: Material) -> String:
	if mat == coat():
		return FILE_PAINT
	if mat == wall_coat():
		return FILE_WALL
	if mat == glass():
		return LIVE_GLASS
	if mat == glow_material():
		return LIVE_GLOW
	if mat == shade_material():
		return LIVE_SHADE
	if mat == water():
		return LIVE_WATER
	if mat == pond_water():
		return LIVE_POND
	if mat == shine_material():
		return LIVE_SHINE
	if mat == fire_glow_material():
		return LIVE_FIRE_GLOW
	if mat == frame_material():
		return LIVE_FRAME
	if mat == yard_material():
		return LIVE_YARD
	if mat != null and (mat.resource_name.begins_with(LIVE_BLOOM) or mat.resource_name.begins_with(LIVE_LAMP)):
		return mat.resource_name
	if mat != null and mat.resource_name in [LIVE_ICE, LIVE_ICE_FOOT, LIVE_POWDER]:
		return mat.resource_name
	if mat != null and IceKit.SOLID.has(mat.resource_name):
		return mat.resource_name
	if mat != null and mat.resource_name == LIVE_LEAVES:   # (or its white twin, which a merged part wears)
		return LIVE_LEAVES
	if mat != null and mat.resource_name in [LIVE_CROWN, LIVE_FALLS]:
		return mat.resource_name
	if mat in paint_like:
		return FILE_PAINT
	return ""


## Gives a model loaded from a file the kit's own shared materials in place of the plain ones the file names
## for them: window glass and pools of light (their glow changes with the hour), the shade at its foot, water.
## Those are drawn blended on the ground or lit from inside: they cast no shadow.
static func adopt(node: Node) -> void:
	if is_shade(node):
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		if String(node.name).contains(SHADE_ALL):
			(node as GeometryInstance3D).lod_bias = SHADE_KEPT
			node.set_meta(SpaceFit.OVERHANGS, true)
		for c in node.get_parent().get_children():
			if c is MeshInstance3D and (String(c.name).begins_with(BODY)   # (its leaves mostly cast their own)
					or (c.name == LEAVES and String(node.name).contains(SHADE_ALL))):
				c.set_meta(SHADED, true)
				(c as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var live := false
		for k in (mi.mesh.get_surface_count() if mi.mesh != null else 0):
			var own := _live(mi.mesh.surface_get_material(k))
			if own != mi.mesh.surface_get_material(k):
				mi.mesh.surface_set_material(k, own)   # (the mesh is shared: once for every copy)
			var over := _live(mi.get_surface_override_material(k))
			if over != mi.get_surface_override_material(k):
				mi.set_surface_override_material(k, over)
			live = live or mi.get_active_material(k) in [glow_material(), shade_material(), water(), pond_water(),
				frame_material(), DecorMotion.ice_foot(), SnowDrifts.lasting(), DecorMotion.falling()] \
				or (mi.get_active_material(k) != null and mi.get_active_material(k).resource_name.begins_with(LIVE_BLOOM))
		if live:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mi.mesh != null and mi.mesh.get_surface_count() > 0 and is_leaves(mi.get_active_material(0)):
			mi.extra_cull_margin = LEAF_REACH
			mi.lod_bias = LEAVES_KEPT
			if mi.get_active_material(0) == built_crown():
				mi.set_meta(SpaceFit.OVERHANGS, true)
		if mi.mesh != null and mi.mesh.get_surface_count() > 0 and mi.get_active_material(0) in [glow_material(),
				fire_glow_material()]:
			mi.layers = NIGHT_LAYER
	for c in node.get_children():
		adopt(c)


## Whether `node` is the plain shape a building's shadow is cast from (tools/export_buildings `_seen_only`): the model
## beside it has only the faces the camera sees, and casts none of its own.
static func is_shade(node: Node) -> bool:
	return node is MeshInstance3D and String(node.name).begins_with(SHADE)


## The shared material of polished metal that glimmers (shaders/shine3d: the Barn's VIP badge while VIP is
## active). It takes each part's colour from its vertex colour, as merged paint does.
static func shine_material() -> ShaderMaterial:
	if not _materials.has("shine"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/shine3d.gdshader")
		m.resource_name = LIVE_SHINE
		_materials["shine"] = m
	return _materials["shine"]


## The shared material of every building's yard floor (shaders/yard3d: the farm's lawn carried inside the fence;
## Ground3D gives it the lawn's colours, season by season).
static func yard_material() -> ShaderMaterial:
	if not _materials.has("yard"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/yard3d.gdshader")
		m.resource_name = LIVE_YARD
		Ground3D.lawn_on(m, false)
		_materials["yard"] = m
	return _materials["yard"]


## The shared material of what a building does not have yet (shaders/frame3d: a timber frame in place of the
## solid shape; BuildingModel's plan).
static func frame_material() -> ShaderMaterial:
	if not _materials.has("frame"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/frame3d.gdshader")
		m.resource_name = LIVE_FRAME
		_materials["frame"] = m
	return _materials["frame"]


## Makes the merged paint of `node` (a baked part) glimmer: its painted surface is drawn with the shine
## material in place of the paint's, colours kept.
static func to_shine(node: Node3D) -> void:
	for c in node.get_children():
		var mi := c as MeshInstance3D
		for k in (mi.mesh.get_surface_count() if mi != null and mi.mesh != null else 0):
			if mi.get_surface_override_material(k) == coat():
				mi.set_surface_override_material(k, shine_material())


## The shared material of every pool of light a lit window or door throws on the ground (shaders/glow3d).
static func glow_material() -> ShaderMaterial:
	if not _materials.has("glow"):
		var m := ShaderMaterial.new()
		m.shader = load(GLOW_SHADER)
		m.set_shader_parameter("gain", POOL_GAIN)
		m.resource_name = LIVE_GLOW
		_materials["glow"] = m
	return _materials["glow"]


## The wide soft light a home's door and windows, or a lamp, spill on the ground round them (LightPools).
static func spill_material() -> ShaderMaterial:
	if not _materials.has("spill"):
		var m := ShaderMaterial.new()
		m.shader = load(GLOW_SHADER)
		m.set_shader_parameter("falloff", SPILL_FALLOFF)
		m.set_shader_parameter("tint", Color(1.0, 0.65, 0.28))
		m.set_shader_parameter("gain", SPILL_GAIN)
		_materials["spill"] = m
	return _materials["spill"]


## The glow in the air round a lamp and before a lit door (LightPools; shaders/halo3d).
static func halo_material() -> ShaderMaterial:
	if not _materials.has("halo"):
		var m := ShaderMaterial.new()
		m.shader = load(HALO_SHADER)
		_materials["halo"] = m
	return _materials["halo"]


## The pools of light a fire throws (a bonfire, a torch): the windows' pools, warmer and wavering as flames do
## (shaders/glow3d `flicker`). Shared; its strength follows the night with theirs (set_window_glow).
static func fire_glow_material() -> ShaderMaterial:
	if not _materials.has("fire_glow"):
		var m := ShaderMaterial.new()
		m.shader = load(GLOW_SHADER)
		m.set_shader_parameter("tint", FIRE_POOL)
		m.set_shader_parameter("flicker", 1.0)
		m.set_shader_parameter("falloff", FIRE_FALLOFF)
		m.set_shader_parameter("gain", FIRE_GAIN)
		m.resource_name = LIVE_FIRE_GLOW
		_materials["fire_glow"] = m
	return _materials["fire_glow"]


## Polished gold: a trim, a band, a ball or a crest (owner, 3 Dec: gold went dull at night like paint). Paint at
## the top of the shine scale (GOLD_SHINE), which the painted shaders draw as metal: a bright edge where it turns
## from the eye, a sweeping gleam, and a warm lustre of its own at night that reads from across the farm
## (finish.gdshaderinc `finish_gold`). As paint, it merges with the rest of a model: no draw of its own.
static func gold(col := GOLD, calm := false) -> ShaderMaterial:
	return paint(col, GOLD_CALM if calm else GOLD_SHINE)


## Pools of warm light on the ground, each [where its middle is (x, z), how big across], as one mesh. Left out
## of the bake (it is drawn blended and shares nothing), casts no shadow. `fire`: a fire's wavering pool.
static func glow_pools(parent: Node3D, pools: Array, fire := false) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for pool: Array in pools:
		var at: Vector3 = pool[0]
		var half: Vector2 = (pool[1] as Vector2) / 2.0
		var corners: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.set_uv((corners[k] + Vector2.ONE) / 2.0)
			st.add_vertex(Vector3(at.x + corners[k].x * half.x, 0, at.z + corners[k].y * half.y))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = fire_glow_material() if fire else glow_material()
	mi.layers = NIGHT_LAYER
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0, GLOW_LIFT, 0)
	mi.set_meta(KEEP, true)
	parent.add_child(mi)
	return mi


## Stops everything under `node` casting a shadow.
static func no_shadows(node: Node) -> void:
	shadows(node, false)


## Makes everything under `node` cast a shadow, or none.
static func shadows(node: Node, cast: bool) -> void:
	if is_shade(node):   # (drawn in the shadow alone: with none cast it is not drawn at all)
		(node as Node3D).visible = cast
	elif node is GeometryInstance3D and not (cast and node.has_meta(SHADED)):
		(node as GeometryInstance3D).cast_shadow = (GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	for c in node.get_children():
		shadows(c, cast)


## Still water: shared and rippling (DecorMotion.water: shaders/water3d), one material for all of it.
static func water() -> ShaderMaterial:
	return DecorMotion.water()


## A pond's water, clear over the shallows (PondModel).
static func pond_water() -> ShaderMaterial:
	return DecorMotion.pond_water()


# ---------------------------------------------------------------- shapes


## A box from `lo` to `hi` (axis aligned in the parent's space).
static func box(parent: Node3D, lo: Vector3, hi: Vector3, mat: Material, shadow := true) -> MeshInstance3D:
	var size := (hi - lo).abs()
	if size.x <= 0.0001 or size.y <= 0.0001 or size.z <= 0.0001:
		return null
	var cut := minf(size.x, minf(size.y, size.z)) * soften
	if cut >= SOFT_SHOWN:
		return soft_box(parent, lo, hi, mat, minf(cut, SOFT_MOST), shadow)
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = (lo + hi) / 2.0
	mi.material_override = mat
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi




## A box with square edges whatever `soften` says: for a block whose faces are covered by something else (a wall
## under its boards), where cut edges would cost triangles nobody sees.
static func plain_box(parent: Node3D, lo: Vector3, hi: Vector3, mat: Material, shadow := true) -> MeshInstance3D:
	var keep := soften
	soften = 0.0
	var mi := box(parent, lo, hi, mat, shadow)
	soften = keep
	return mi


## A box with only the faces that can be seen: `hidden` holds the outward normals (in the box's own axes) of the
## faces left out: a board on a wall needs no back or underside, a roof board no underside. It throws no shadow
## unless asked (a board's shadow is too small to see, and it would be drawn a second time for it).
static func faced_box(parent: Node3D, lo: Vector3, hi: Vector3, mat: Material, hidden: Array[Vector3],
		shadow := false) -> MeshInstance3D:
	var half := (hi - lo).abs() / 2.0
	if half.x <= 0.00005 or half.y <= 0.00005 or half.z <= 0.00005:
		return null
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for n: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
		if hidden.has(n):
			continue
		var u := Vector3.UP if absf(n.y) < 0.5 else Vector3.RIGHT
		var v := n.cross(u)
		var c := n * half
		var du := u * half
		var dv := v * half
		var quad := [c - du - dv, c - du + dv, c + du + dv, c + du - dv]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(n)
			st.set_uv(Vector2(0.5, 0.5) + Vector2([0.0, 0.0, 1.0, 1.0][k] - 0.5, [0.0, 1.0, 1.0, 0.0][k] - 0.5))
			st.add_vertex(quad[k])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.position = (lo + hi) / 2.0
	mi.material_override = mat
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## A box from `lo` to `hi` with its edges and corners cut off `bevel` wide (owner, 12 Dec: sharp-edged boxes read
## as smooth plastic): each cut catches the light, so a part reads as made, not modelled. The same size as `box`.
static func soft_box(parent: Node3D, lo: Vector3, hi: Vector3, mat: Material, bevel := 0.012,
		shadow := true) -> MeshInstance3D:
	var half := (hi - lo).abs() / 2.0
	var b := minf(bevel, minf(half.x, minf(half.y, half.z)) * 0.9)
	if b <= 0.0:
		return box(parent, lo, hi, mat, shadow)
	var key := "soft_box:%.4f:%.4f:%.4f:%.4f" % [half.x, half.y, half.z, b]
	if not _meshes.has(key):
		_meshes[key] = _soft_box_mesh(half, b)
	var mi := MeshInstance3D.new()
	mi.mesh = _meshes[key]
	mi.position = (lo + hi) / 2.0
	mi.material_override = mat
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## A bevelled box's mesh, centred: six faces each inset `b`, a slanted strip along each of the twelve edges and a
## small triangle at each corner, every facet flat-shaded and turned outward.
static func _soft_box_mesh(half: Vector3, b: float) -> ArrayMesh:
	# The corner (sx, sy, sz)'s point on the face across axis `axis` (that axis at full size, the others inset).
	var pt := func(axis: int, sx: float, sy: float, sz: float) -> Vector3:
		var v := Vector3(sx * (half.x - b), sy * (half.y - b), sz * (half.z - b))
		v[axis] = [sx, sy, sz][axis] * half[axis]
		return v
	var quads: Array = []
	for axis in 3:   # the faces
		for side: float in [-1.0, 1.0]:
			var q: Array = []
			for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var c := [0.0, 0.0, 0.0]
				c[axis] = side
				c[(axis + 1) % 3] = k.x
				c[(axis + 2) % 3] = k.y
				q.append(pt.call(axis, c[0], c[1], c[2]))
			quads.append(q)
	for along in 3:   # the edges: along axis `along`, between the faces across the other two
		var a := (along + 1) % 3
		var c2 := (along + 2) % 3
		for sa: float in [-1.0, 1.0]:
			for sc: float in [-1.0, 1.0]:
				var q: Array = []
				for end: float in [-1.0, 1.0]:
					var c := [0.0, 0.0, 0.0]
					c[along] = end
					c[a] = sa
					c[c2] = sc
					q.append([pt.call(a, c[0], c[1], c[2]), pt.call(c2, c[0], c[1], c[2])])
				quads.append([q[0][0], q[1][0], q[1][1], q[0][1]])
	var tris: Array = []
	for q: Array in quads:
		tris.append([q[0], q[1], q[2]])
		tris.append([q[0], q[2], q[3]])
	for sx: float in [-1.0, 1.0]:   # the corners
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				tris.append([pt.call(0, sx, sy, sz), pt.call(1, sx, sy, sz), pt.call(2, sx, sy, sz)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t: Array in tris:
		var p0: Vector3 = t[0]
		var p1: Vector3 = t[1]
		var p2: Vector3 = t[2]
		var n := (p1 - p0).cross(p2 - p0).normalized()
		if n.dot(p0 + p1 + p2) < 0.0:   # (convex round its middle: every facet faces away from it)
			var swap := p1
			p1 = p2
			p2 = swap
			n = -n
		for p: Vector3 in [p0, p2, p1]:   # (Godot's front faces wind clockwise)
			st.set_normal(n)
			st.set_uv(Vector2(p.x + p.z, p.y))
			st.add_vertex(p)
	return st.commit()


## A solid drawn as its side outline (`outline`: x forward, y up, any shape, curves as many points) pushed out
## `half` to each side, its edges rounded off `bevel` wide, narrowing to `taper` of its width toward +x (a
## bonnet to its nose). How a machine's body is drawn: its silhouette first, not stacked boxes (owner, 12 Dec).
static func extrude(parent: Node3D, outline: Array, half: float, mat: Material, bevel := 0.02, taper := 1.0,
		shadow := true) -> MeshInstance3D:
	var key := "extrude:%d:%.4f:%.4f:%.3f" % [hash(outline), half, bevel, taper]
	if not _meshes.has(key):
		_meshes[key] = _extrude_mesh(outline, half, bevel, taper)
	var mi := MeshInstance3D.new()
	mi.mesh = _meshes[key]
	mi.material_override = mat
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## A shape turned round the up axis from its profile (`profile`: radius, height pairs from bottom to top): a
## tyre (turned on its side), a tank, a hopper, a lamp. Shaded smooth round.
static func lathe(parent: Node3D, profile: Array, mat: Material, sides := 16, shadow := true) -> MeshInstance3D:
	var key := "lathe:%d:%d" % [hash(profile), sides]
	if not _meshes.has(key):
		_meshes[key] = _lathe_mesh(profile, scaled(sides, 8))
	var mi := MeshInstance3D.new()
	mi.mesh = _meshes[key]
	mi.material_override = mat
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## Adds triangle (a, b, c) to `st` facing `want` (its winding is turned to face it), with the normals given.
static func _face_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3,
		want: Vector3) -> void:
	if (b - a).cross(c - a).dot(want) < 0.0:
		var t := b
		b = c
		c = t
		var tn := nb
		nb = nc
		nc = tn
	for v: Array in [[a, na], [c, nc], [b, nb]]:   # (Godot's front faces wind clockwise)
		var p: Vector3 = v[0]
		st.set_normal(v[1])
		st.set_uv(Vector2(p.x + p.z, p.y))
		st.add_vertex(p)


static func _extrude_mesh(outline: Array, half: float, bevel: float, taper: float) -> ArrayMesh:
	var pts := PackedVector2Array()
	for p: Vector2 in outline:
		if pts.is_empty() or pts[pts.size() - 1].distance_to(p) > 0.0001:
			pts.append(p)
	if pts.size() > 2 and pts[0].distance_to(pts[pts.size() - 1]) < 0.0001:
		pts.remove_at(pts.size() - 1)
	if Geometry2D.is_polygon_clockwise(pts):
		pts.reverse()
	var n := pts.size()
	var lo_x := INF
	var hi_x := -INF
	for p in pts:
		lo_x = minf(lo_x, p.x)
		hi_x = maxf(hi_x, p.x)
	var wide := func(x: float) -> float:
		return lerpf(1.0, taper, clampf((x - lo_x) / maxf(hi_x - lo_x, 0.0001), 0.0, 1.0))
	var edge_n: Array[Vector2] = []
	for i in n:
		var d := (pts[(i + 1) % n] - pts[i]).normalized()
		edge_n.append(Vector2(d.y, -d.x))
	var vert_n: Array[Vector2] = []
	var inset := PackedVector2Array()
	for i in n:
		var vn := (edge_n[(i - 1 + n) % n] + edge_n[i]).normalized()
		vert_n.append(vn)
		var miter := 1.0 / maxf(0.5, vn.dot(edge_n[i]))
		inset.append(pts[i] - vn * bevel * miter)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var smooth := func(i: int, e: int) -> Vector3:   # vertex i's normal on edge e: rounded where the turn is gentle
		var v2: Vector2 = vert_n[i] if vert_n[i].dot(edge_n[e]) > 0.8 else edge_n[e]
		return Vector3(v2.x, v2.y, 0.0)
	for side: float in [-1.0, 1.0]:
		var zf := func(x: float, inner: bool) -> float:
			return side * ((half - bevel) if inner else half) * float(wide.call(x))
		# The cap: the outline drawn in by the bevel.
		var tris := Geometry2D.triangulate_polygon(inset)
		var cap := inset
		if tris.is_empty():
			tris = Geometry2D.triangulate_polygon(pts)
			cap = pts
		var cn := Vector3(0, 0, side)
		for t in range(0, tris.size(), 3):
			var a := Vector3(cap[tris[t]].x, cap[tris[t]].y, zf.call(cap[tris[t]].x, false))
			var b := Vector3(cap[tris[t + 1]].x, cap[tris[t + 1]].y, zf.call(cap[tris[t + 1]].x, false))
			var c := Vector3(cap[tris[t + 2]].x, cap[tris[t + 2]].y, zf.call(cap[tris[t + 2]].x, false))
			_face_tri(st, a, b, c, cn, cn, cn, cn)
		# The rounded edge between the cap and the sides.
		for i in n:
			var j := (i + 1) % n
			var o0 := Vector3(pts[i].x, pts[i].y, zf.call(pts[i].x, true))
			var o1 := Vector3(pts[j].x, pts[j].y, zf.call(pts[j].x, true))
			var i0 := Vector3(inset[i].x, inset[i].y, zf.call(inset[i].x, false))
			var i1 := Vector3(inset[j].x, inset[j].y, zf.call(inset[j].x, false))
			var m0 := (Vector3(vert_n[i].x, vert_n[i].y, 0.0) + cn).normalized()
			var m1 := (Vector3(vert_n[j].x, vert_n[j].y, 0.0) + cn).normalized()
			var want := (Vector3(edge_n[i].x, edge_n[i].y, 0.0) + cn).normalized()
			_face_tri(st, o0, o1, i1, m0, m1, m1, want)
			_face_tri(st, o0, i1, i0, m0, m1, m0, want)
	for i in n:   # the sides
		var j := (i + 1) % n
		var a0 := Vector3(pts[i].x, pts[i].y, -(half - bevel) * float(wide.call(pts[i].x)))
		var a1 := Vector3(pts[j].x, pts[j].y, -(half - bevel) * float(wide.call(pts[j].x)))
		var b0 := Vector3(pts[i].x, pts[i].y, (half - bevel) * float(wide.call(pts[i].x)))
		var b1 := Vector3(pts[j].x, pts[j].y, (half - bevel) * float(wide.call(pts[j].x)))
		var ni: Vector3 = smooth.call(i, i)
		var nj: Vector3 = smooth.call(j, i)
		var want := Vector3(edge_n[i].x, edge_n[i].y, 0.0)
		_face_tri(st, a0, a1, b1, ni, nj, nj, want)
		_face_tri(st, a0, b1, b0, ni, nj, ni, want)
	return st.commit()


static func _lathe_mesh(profile: Array, sides: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var m := profile.size()
	var pn: Array[Vector2] = []   # each profile point's outward normal (radius, height), averaged over its segments
	for j in m:
		var prev: Vector2 = profile[maxi(j - 1, 0)]
		var next: Vector2 = profile[mini(j + 1, m - 1)]
		var d := (next - prev).normalized()
		pn.append(Vector2(d.y, -d.x))
	for k in sides:
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		for j in m - 1:
			var p: Vector2 = profile[j]
			var q: Vector2 = profile[j + 1]
			var v := func(r: float, y: float, a: float) -> Vector3:
				return Vector3(cos(a) * r, y, sin(a) * r)
			var nv := func(nrm: Vector2, a: float) -> Vector3:
				return Vector3(cos(a) * nrm.x, nrm.y, sin(a) * nrm.x).normalized()
			var seg := (q - p).normalized()
			var want: Vector3 = nv.call(Vector2(seg.y, -seg.x), (a0 + a1) / 2.0)
			_face_tri(st, v.call(p.x, p.y, a0), v.call(q.x, q.y, a0), v.call(q.x, q.y, a1),
				nv.call(pn[j], a0), nv.call(pn[j + 1], a0), nv.call(pn[j + 1], a1), want)
			_face_tri(st, v.call(p.x, p.y, a0), v.call(q.x, q.y, a1), v.call(p.x, p.y, a1),
				nv.call(pn[j], a0), nv.call(pn[j + 1], a1), nv.call(pn[j], a1), want)
	return st.commit()


## Points along a cubic curve from `a` to `d` (handles `b`, `c`), for outlines: `steps` segments, `a` left out
## (so curves join end to end without doubling a point).
static func curve(a: Vector2, b: Vector2, c: Vector2, d: Vector2, steps := 10) -> Array:
	var out: Array = []
	for i in range(1, steps + 1):
		var t := float(i) / steps
		var u := 1.0 - t
		out.append(a * u * u * u + b * 3.0 * u * u * t + c * 3.0 * u * t * t + d * t * t * t)
	return out


## Points round an arc about `centre`, radius `r`, from angle `from` to `to` (radians, counter-clockwise for
## to > from), `steps` segments, both ends included.
static func arc(centre: Vector2, r: float, from: float, to: float, steps := 10) -> Array:
	var out: Array = []
	for i in steps + 1:
		var a := lerpf(from, to, float(i) / steps)
		out.append(centre + Vector2(cos(a), sin(a)) * r)
	return out


## An open tub (a trough, a planter) from `lo` to `hi`: a floor and four walls `wall` thick, filled with
## `fill` (water) to `fill_to` of its height. Hollow, so what's in it shows: a solid box with water inside it
## hides the water.
static func tub(parent: Node3D, lo: Vector3, hi: Vector3, wall: float, mat: Material, fill: Material = null,
		fill_to := 0.8) -> void:
	box(parent, lo, Vector3(hi.x, lo.y + wall, hi.z), mat)
	box(parent, Vector3(lo.x, lo.y, lo.z), Vector3(lo.x + wall, hi.y, hi.z), mat)
	box(parent, Vector3(hi.x - wall, lo.y, lo.z), Vector3(hi.x, hi.y, hi.z), mat)
	box(parent, Vector3(lo.x + wall, lo.y, lo.z), Vector3(hi.x - wall, hi.y, lo.z + wall), mat)
	box(parent, Vector3(lo.x + wall, lo.y, hi.z - wall), Vector3(hi.x - wall, hi.y, hi.z), mat)
	if fill != null:
		var top := lerpf(lo.y + wall, hi.y, fill_to)
		box(parent, Vector3(lo.x + wall, lo.y + wall, lo.z + wall), Vector3(hi.x - wall, top, hi.z - wall), fill,
			false)


## An upright cylinder (or a cone, with `top_r` 0) standing on `base`.
static func cylinder(parent: Node3D, base: Vector3, r: float, h: float, mat: Material, top_r := -1.0,
		sides := CYLINDER_SIDES) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = r
	mesh.top_radius = r if top_r < 0.0 else top_r
	mesh.height = h
	mesh.radial_segments = scaled(sides, 5)
	mesh.rings = 1
	mi.mesh = mesh
	mi.position = base + Vector3(0, h / 2.0, 0)
	mi.material_override = mat
	parent.add_child(mi)
	return mi


## A count cut down by the current detail, never below `least`.
static func scaled(count: int, least: int) -> int:
	return maxi(roundi(count * detail), mini(least, count))


## A sphere (or a squashed one, with `scale`).
static func ball(parent: Node3D, centre: Vector3, r: float, mat: Material, scale := Vector3.ONE,
		smooth := false) -> MeshInstance3D:
	smooth = smooth or round_balls
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = r * 2.0
	mesh.radial_segments = scaled(SMOOTH_SEGMENTS if smooth else BALL_SEGMENTS, 6)
	mesh.rings = scaled(SMOOTH_RINGS if smooth else BALL_RINGS, 3)
	mi.mesh = mesh
	mi.position = centre
	mi.scale = scale
	mi.material_override = mat
	parent.add_child(mi)
	return mi


## A faceted ball: a low-poly sphere with each face lit flat, so its facets catch the light separately (leafy
## clumps, rocks, bushes read as many planes, not one smooth blob). The mesh is made once and shared.
static func facet_ball(parent: Node3D, centre: Vector3, r: float, mat: Material,
		scale := Vector3.ONE) -> MeshInstance3D:
	var low := detail < 0.7
	if _facet_mesh == null or (low and _facet_low == null):
		var sphere := SphereMesh.new()
		sphere.radius = 1.0
		sphere.height = 2.0
		sphere.radial_segments = FACET_SEGMENTS - (2 if low else 0)
		sphere.rings = FACET_RINGS - (1 if low else 0)
		var st := SurfaceTool.new()
		st.create_from(sphere, 0)
		st.deindex()
		st.generate_normals()
		if low:
			_facet_low = st.commit()
		else:
			_facet_mesh = st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = _facet_low if low else _facet_mesh
	mi.position = centre
	mi.scale = scale * r
	mi.material_override = mat
	parent.add_child(mi)
	return mi


## A box from `lo` to `hi` with its four long edges (those along its longest side) chamfered by `bevel`: a timber
## with its corners taken off, so its edges catch the light and it reads made, not cut from a block (owner, 16 Dec:
## pieces looked like Lego up close). Its ends are flat. 28 triangles; 16 with `ends` false, for a piece whose ends
## are never seen (a picket under its point and over the grass, a post under its cap and in the ground).
static func bar(parent: Node3D, lo: Vector3, hi: Vector3, mat: Material, bevel := BAR_BEVEL,
		ends := true) -> MeshInstance3D:
	var size := hi - lo
	var axis := 0 if size.x >= size.y and size.x >= size.z else (1 if size.y >= size.z else 2)
	var u := (axis + 1) % 3
	var v := (axis + 2) % 3
	var b := minf(bevel, minf(size[u], size[v]) * BAR_MOST)
	var ring: Array[Vector2] = [Vector2(lo[u] + b, lo[v]), Vector2(hi[u] - b, lo[v]), Vector2(hi[u], lo[v] + b),
		Vector2(hi[u], hi[v] - b), Vector2(hi[u] - b, hi[v]), Vector2(lo[u] + b, hi[v]), Vector2(lo[u], hi[v] - b),
		Vector2(lo[u], lo[v] + b)]
	var at := func(along: float, p: Vector2) -> Vector3:
		var out := Vector3.ZERO
		out[axis] = along
		out[u] = p.x
		out[v] = p.y
		return out
	var list := []
	for k in ring.size():
		var p0: Vector2 = ring[k]
		var p1: Vector2 = ring[(k + 1) % ring.size()]
		list.append([at.call(lo[axis], p0), at.call(lo[axis], p1), at.call(hi[axis], p1), at.call(hi[axis], p0)])
	for end: float in ([lo[axis], hi[axis]] if ends else []):
		for k in range(1, ring.size() - 1):
			list.append([at.call(end, ring[0]), at.call(end, ring[k]), at.call(end, ring[k + 1])])
	return faces(parent, list, (lo + hi) / 2.0, mat)


## A mesh from flat faces (each a list of 3 or 4 points), with each face's normal facing away from
## `inside`, so lighting is right whichever way round the points were listed.
static func faces(parent: Node3D, list: Array, inside: Vector3, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f: Array in list:
		var a: Vector3 = f[0]
		var b: Vector3 = f[1]
		var c: Vector3 = f[2]
		var n := (b - a).cross(c - a).normalized()
		var centre := Vector3.ZERO
		for v: Vector3 in f:
			centre += v
		centre /= f.size()
		if n.dot(centre - inside) < 0.0:
			n = -n
		# Godot draws a triangle's front when its corners run clockwise seen from outside, i.e. when
		# (b - a) x (c - a) points into the surface; list the corners the other way round if not.
		var order := [0, 1, 2] if f.size() == 3 else [0, 1, 2, 0, 2, 3]
		if (b - a).cross(c - a).dot(n) > 0.0:
			order = [0, 2, 1] if f.size() == 3 else [0, 2, 1, 0, 3, 2]
		for i: int in order:
			st.set_normal(n)
			st.add_vertex(f[i])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	parent.add_child(mi)
	return mi


## A roof over the block from `lo` to `hi` (its walls' top corners), overhanging by `over`. Kinds:
## gable (ridge along the longer side), gambrel (a barn's two-pitch roof), hip, shed (one slope down to
## the front), flat, barrel (half a pipe along the longer side), dome. `rise` is how high the ridge stands over
## the walls. Returns the ridge's top.
static func roof(parent: Node3D, kind: String, lo: Vector3, hi: Vector3, rise: float, over: float,
		mat: Material, gable_mat: Material) -> float:
	var y := hi.y
	var x0 := lo.x - over
	var x1 := hi.x + over
	var z0 := lo.z - over
	var z1 := hi.z + over
	var top := y + rise
	var inside := Vector3((lo.x + hi.x) / 2.0, y + rise * 0.3, (lo.z + hi.z) / 2.0)
	var along_x := (hi.x - lo.x) >= (hi.z - lo.z)
	match kind:
		"gable", "gambrel":
			var both := _ridge_roof(kind, lo, hi, rise, over)
			var slopes: Array = both[0]
			var ends: Array = both[1]
			# (a slope faces the sky, whatever its pitch: the shallow strip at the eave was turned by a point under the
			# ridge, which lies above it, and left a hole between the roof and its edge board; owner, 30 Dec)
			faces(parent, slopes, inside - Vector3(0, SKYWARD, 0), mat)
			faces(parent, ends, inside, gable_mat)
			_roof_edges(parent, slopes, mat)
			_rake_boards(parent, slopes)
			var crest: Array = slopes[slopes.size() - 1]
			_ridge_cap(parent, crest[3], crest[2], mat)
		"hip":
			var sky := inside - Vector3(0, SKYWARD, 0)   # (as the gable's: a low one lies wholly under `inside`)
			var cx := (x0 + x1) / 2.0
			var cz := (z0 + z1) / 2.0
			var half := minf(x1 - x0, z1 - z0) / 2.0
			var r0 := Vector3(x0 + half, top, cz) if along_x else Vector3(cx, top, z0 + half)
			var r1 := Vector3(x1 - half, top, cz) if along_x else Vector3(cx, top, z1 - half)
			var e := y - over * 0.5
			var c00 := Vector3(x0, e, z0)
			var c10 := Vector3(x1, e, z0)
			var c11 := Vector3(x1, e, z1)
			var c01 := Vector3(x0, e, z1)
			if along_x:
				faces(parent, [[c00, c10, r1, r0], [c01, c11, r1, r0], [c00, c01, r0], [c10, c11, r1]], sky, mat)
			else:
				faces(parent, [[c00, c01, r1, r0], [c10, c11, r1, r0], [c00, c10, r0], [c01, c11, r1]], sky, mat)
			# The eaves kick out all round, with a thick edge under them; a cap along the ridge and down each hip.
			var k := e - FLARE * FLARE_DROP * rise / maxf(half, 0.01)
			var k00 := Vector3(x0 - FLARE, k, z0 - FLARE)
			var k10 := Vector3(x1 + FLARE, k, z0 - FLARE)
			var k11 := Vector3(x1 + FLARE, k, z1 + FLARE)
			var k01 := Vector3(x0 - FLARE, k, z1 + FLARE)
			faces(parent, [[k00, k10, c10, c00], [k10, k11, c11, c10], [k11, k01, c01, c11], [k01, k00, c00, c01]], sky, mat)
			var dark := _darker(mat)
			for side: Array in [[k00, k10], [k10, k11], [k11, k01], [k01, k00]]:
				_edge_board(parent, side[0], side[1], dark)
			_ridge_cap(parent, r0, r1, mat)
			for hip: Array in ([[c00, r0], [c01, r0], [c10, r1], [c11, r1]] if along_x
					else [[c00, r0], [c10, r0], [c01, r1], [c11, r1]]):
				_ridge_cap(parent, hip[0], hip[1], mat)
		"shed":
			# One slope, high at the back (low z and x) and low over the front the camera sees.
			var back_h := top
			var front_h := y
			var pts := [Vector3(x0, back_h, z0), Vector3(x1, lerpf(back_h, front_h, 0.5), z0),
				Vector3(x1, front_h, z1), Vector3(x0, lerpf(back_h, front_h, 0.5), z1)]
			faces(parent, [pts], inside - Vector3(0, 1, 0), mat)
			box(parent, Vector3(x0, front_h - 0.03, z1 - 0.02), Vector3(x1, front_h, z1 + 0.01), mat)
			# Side walls up to the slope.
			faces(parent, [[Vector3(lo.x, y, hi.z), Vector3(lo.x, y, lo.z), Vector3(lo.x, back_h, lo.z)],
				[Vector3(hi.x, y, lo.z), Vector3(hi.x, y, hi.z), Vector3(hi.x, lerpf(back_h, front_h, 0.5), lo.z)]],
				inside, gable_mat)
		"flat":
			box(parent, Vector3(x0, y, z0), Vector3(x1, y + 0.06, z1), mat)
			top = y + 0.06
		"barrel":
			# A round tin roof (a pig ark's): half a pipe along the longer side, its two ends closed in the walls'
			# own material.
			var arcs := []
			var ends := []
			var mid := (z0 + z1) / 2.0 if along_x else (x0 + x1) / 2.0
			var half := ((z1 - z0) if along_x else (x1 - x0)) / 2.0
			for i in BARREL_STEPS:
				var a := Vector2(mid - cos(PI * i / BARREL_STEPS) * half, y + sin(PI * i / BARREL_STEPS) * rise)
				var b := Vector2(mid - cos(PI * (i + 1) / BARREL_STEPS) * half, y + sin(PI * (i + 1) / BARREL_STEPS) * rise)
				if along_x:
					arcs.append([Vector3(x0, a.y, a.x), Vector3(x1, a.y, a.x), Vector3(x1, b.y, b.x), Vector3(x0, b.y, b.x)])
					for x: float in [lo.x, hi.x]:
						ends.append([Vector3(x, y, mid), Vector3(x, a.y, a.x), Vector3(x, b.y, b.x)])
				else:
					arcs.append([Vector3(a.x, a.y, z0), Vector3(a.x, a.y, z1), Vector3(b.x, b.y, z1), Vector3(b.x, b.y, z0)])
					for z: float in [lo.z, hi.z]:
						ends.append([Vector3(mid, y, z), Vector3(a.x, a.y, z), Vector3(b.x, b.y, z)])
			faces(parent, arcs, inside, mat)
			faces(parent, ends, inside - Vector3(0, rise, 0), gable_mat)
		"dome":
			# A bathhouse roof: a flat roof with a cornice, and on it a dome on a low drum, a ball on its crown.
			var r := minf(hi.x - lo.x, hi.z - lo.z) / 2.0 * DOME_FILL
			box(parent, Vector3(x0, y, z0), Vector3(x1, y + CORNICE, z1), gable_mat)
			cylinder(parent, Vector3(inside.x, y + CORNICE, inside.z), r * 1.04, DOME_DRUM, _darker(mat), -1.0, 14)
			ball(parent, Vector3(inside.x, y + CORNICE + DOME_DRUM, inside.z), r, mat, Vector3(1, rise / maxf(r,
				0.01), 1), true)
			top = y + CORNICE + DOME_DRUM + rise
			ball(parent, Vector3(inside.x, top + 0.03, inside.z), 0.05, gable_mat)
	return top


## A gable or gambrel roof's faces: [slopes, ends], each a list of polygons (slopes as quads, ridge across the
## longer side; on the gambrel the lower and upper slope of each side). `roof` draws them; a tarp over a broken
## roof follows them.
static func _ridge_roof(kind: String, lo: Vector3, hi: Vector3, rise: float, over: float) -> Array:
	var y := hi.y
	var x0 := lo.x - over
	var x1 := hi.x + over
	var z0 := lo.z - over
	var z1 := hi.z + over
	var top := y + rise
	var along_x := (hi.x - lo.x) >= (hi.z - lo.z)
	# Work in "ridge" coordinates: u along the ridge, v across it; then map back.
	var map := func(u: float, v: float, h: float) -> Vector3:
		return Vector3(u, h, v) if along_x else Vector3(v, h, u)
	var u0 := x0 if along_x else z0
	var u1 := x1 if along_x else z1
	var v0 := z0 if along_x else x0
	var v1 := z1 if along_x else x1
	var vm := (v0 + v1) / 2.0
	var wall_v0 := (lo.z if along_x else lo.x)
	var wall_v1 := (hi.z if along_x else hi.x)
	var eave := y - over * rise / maxf(vm - v0, 0.01)
	# The eaves kick out: a last strip of roof, shallower than the slope above it, on each side.
	var kick := eave - FLARE * FLARE_DROP * rise / maxf(vm - v0, 0.01)
	var slopes: Array = []
	var ends: Array = []
	if kind == "gable":
		slopes = [
			[map.call(u0, v0 - FLARE, kick), map.call(u1, v0 - FLARE, kick), map.call(u1, v0, eave), map.call(u0, v0,
				eave)],
			[map.call(u0, v0, eave), map.call(u1, v0, eave), map.call(u1, vm, top), map.call(u0, vm, top)],
			[map.call(u0, v1 + FLARE, kick), map.call(u1, v1 + FLARE, kick), map.call(u1, v1, eave), map.call(u0, v1,
				eave)],
			[map.call(u0, v1, eave), map.call(u1, v1, eave), map.call(u1, vm, top), map.call(u0, vm, top)]]
		for u: float in [lo.x if along_x else lo.z, hi.x if along_x else hi.z]:
			ends.append([map.call(u, wall_v0, y), map.call(u, wall_v1, y), map.call(u, vm, top)])
	else:
		var knee := y + rise * 0.62
		var kv0 := v0 + (vm - v0) * 0.32
		var kv1 := v1 - (v1 - vm) * 0.32
		slopes = [
			[map.call(u0, v0 - FLARE, kick), map.call(u1, v0 - FLARE, kick), map.call(u1, v0, eave), map.call(u0, v0,
				eave)],
			[map.call(u0, v0, eave), map.call(u1, v0, eave), map.call(u1, kv0, knee), map.call(u0, kv0, knee)],
			[map.call(u0, kv0, knee), map.call(u1, kv0, knee), map.call(u1, vm, top), map.call(u0, vm, top)],
			[map.call(u0, v1 + FLARE, kick), map.call(u1, v1 + FLARE, kick), map.call(u1, v1, eave), map.call(u0, v1,
				eave)],
			[map.call(u0, v1, eave), map.call(u1, v1, eave), map.call(u1, kv1, knee), map.call(u0, kv1, knee)],
			[map.call(u0, kv1, knee), map.call(u1, kv1, knee), map.call(u1, vm, top), map.call(u0, vm, top)]]
		var wk0 := wall_v0 + (vm - wall_v0) * 0.3
		var wk1 := wall_v1 - (wall_v1 - vm) * 0.3
		for u: float in [lo.x if along_x else lo.z, hi.x if along_x else hi.z]:
			ends.append([map.call(u, wall_v0, y), map.call(u, wall_v1, y), map.call(u, wk1, knee),
				map.call(u, wk0, knee)])
			ends.append([map.call(u, wk0, knee), map.call(u, wk1, knee), map.call(u, vm, top)])
	return [slopes, ends]


## The slopes of a gable or gambrel roof (as `roof` draws it), each a quad [eave a, eave b, top b, top a].
static func roof_slopes(kind: String, lo: Vector3, hi: Vector3, rise: float, over: float) -> Array:
	return _ridge_roof(kind, lo, hi, rise, over)[0]


## A darker strip along a roof's lower edge (the eave), so the roof reads as having thickness.
## The white boards that run up the sloped ends of a gable or gambrel roof (a farm building's barge boards):
## one along each slope's two end edges, a little proud of the roof.
static func _rake_boards(parent: Node3D, slopes: Array) -> void:
	var white := paint(roof_trim)
	for s: Array in slopes:
		for pair: Array in [[s[0], s[3]], [s[1], s[2]]]:
			var a: Vector3 = pair[0]
			var b: Vector3 = pair[1]
			var length := a.distance_to(b)
			if length < 0.01:
				continue
			var w := RAKE_WIDTH * trim_scale
			var mi := box(parent, Vector3(-w / 2.0, -w / 2.0, -length / 2.0), Vector3(w / 2.0, w / 2.0, length / 2.0),
				white)
			var dir := (b - a) / length
			mi.transform = Transform3D(Basis.looking_at(dir, Vector3.UP), (a + b) / 2.0 + Vector3(0, w * 0.4,
				0))


static func _roof_edges(parent: Node3D, slopes: Array, mat: Material) -> void:
	var edge := _darker(mat)
	for s: Array in [slopes[0], slopes[slopes.size() / 2]]:
		_edge_board(parent, s[0], s[1], edge)


## `mat`'s colour, darker, as a plain paint (a roof's edge, its ridge cap).
static func _darker(mat: Material) -> Material:
	if not (mat is ShaderMaterial):
		return mat
	# A patterned surface keeps its colour in base_color, a painted one in albedo.
	var sm := mat as ShaderMaterial
	var v: Variant = sm.get_shader_parameter("base_color")
	var col: Color = v if v != null else sm.get_shader_parameter("albedo")
	return paint(col.darkened(EDGE_DARKEN).lerp(EDGE_INK, EDGE_WARMTH))


## The thick edge of a roof along its eave from `a` to `b` (level, along x or z): the roof's own dark edge, over a
## fascia board in the trim's colour.
static func _edge_board(parent: Node3D, a: Vector3, b: Vector3, edge: Material) -> void:
	var lo := Vector3(minf(a.x, b.x), a.y - EAVE_THICK * trim_scale, minf(a.z, b.z)) - Vector3(0.012, 0, 0.012)
	var hi := Vector3(maxf(a.x, b.x), a.y + 0.006, maxf(a.z, b.z)) + Vector3(0.012, 0, 0.012)
	box(parent, lo, hi, edge)
	box(parent, Vector3(lo.x + 0.02, lo.y - FASCIA * trim_scale, lo.z + 0.02), Vector3(hi.x - 0.02, lo.y, hi.z - 0.02),
		paint(roof_trim), false)


## A cap along a ridge (or down a hip) from `a` to `b`: a rounded board in the roof's colour, darker, that the
## two slopes meet under.
static func _ridge_cap(parent: Node3D, a: Vector3, b: Vector3, mat: Material) -> void:
	var length := a.distance_to(b)
	if length < 0.01:
		return
	var cap := cylinder(parent, Vector3.ZERO, RIDGE_CAP * trim_scale, length + 0.04, _darker(mat), -1.0, 5)
	cap.transform = Transform3D(Basis.looking_at((b - a) / length, Vector3.UP) * Basis(Vector3.RIGHT, PI / 2.0),
		(a + b) / 2.0 + Vector3(0, RIDGE_CAP * trim_scale * 0.3, 0))
	cap.scale = Vector3(1.0, 1.0, 0.75)
	# (it lies on the roof, whose shadow covers its own)
	cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---------------------------------------------------------------- merging


## The kit's own shared material that `m` (read from a file or a kept model) stands for, by the name it was saved
## under; `m` itself when it stands for none.
static func live(m: Material) -> Material:
	return _live(m)


static func _live(m: Material) -> Material:
	if m == null:
		return m
	match m.resource_name:
		LIVE_GLASS:
			return glass()
		LIVE_GLOW:
			return glow_material()
		LIVE_SHADE:
			return shade_material()
		LIVE_WATER:
			return water()
		LIVE_POND:
			return pond_water()
		LIVE_SHINE:
			return shine_material()
		LIVE_FIRE_GLOW:
			return fire_glow_material()
		LIVE_FRAME:
			return frame_material()
		LIVE_YARD:
			return yard_material()
		LIVE_LEAVES:
			return sprays()
		LIVE_CROWN:
			return built_crown()
		LIVE_FALLS:
			return DecorMotion.falling()
		LIVE_TUFTS:
			return Tufts.grass_material()
		LIVE_ICE:
			return DecorMotion.ice()
		LIVE_ICE_FOOT:
			return DecorMotion.ice_foot()
		LIVE_POWDER:
			return SnowDrifts.lasting()
	if m.resource_name.begins_with(LIVE_BLOOM) or m.resource_name.begins_with(FILED_BLOOM):
		return PaintedBloom.material_named(m.resource_name.replace(FILED_BLOOM, LIVE_BLOOM))
	if m.resource_name.begins_with(LIVE_LAMP):
		return DecorModel.glow_named(m.resource_name)
	return m


## What `m` is saved as in a kept model (ModelStore): a painted flower's card by its name alone (its picture is
## painted when shown, not carried in the file), anything else as it is.
static func saved_as(m: Material) -> Material:
	if m == null or not m.resource_name.begins_with(LIVE_BLOOM):
		return m
	var stub := ShaderMaterial.new()
	stub.resource_name = m.resource_name
	return stub


## Merges every mesh under `root` into as few as possible: one MeshInstance3D for the parts that cast
## shadows and one for those that don't, each with one surface per material. A building authored from a
## hundred boxes is then drawn in a handful of draws. The parts' own transforms are kept; `root` is freed.
## A part marked to move on its own (meta KEEP: a door on its hinge) is left whole and carried over, with
## its place, so it can still swing.
static func bake(root: Node3D) -> Node3D:
	var groups := {}   # "shadow|material id|format" -> {"st": SurfaceTool, "mat": Material, "shadow": bool}
	var kept: Array = []  # [node, its transform in root's space]
	# (a part drawn past its own box, leaf clumps turned to the eye in the shader, keeps its cull margin baked: the
	# widest of the parts that cast shadows on the mesh of those, of the rest on the other)
	var margins := {true: 0.0, false: 0.0}
	_collect(root, Transform3D.IDENTITY, groups, kept, margins)
	var out := Node3D.new()
	out.transform = root.transform
	for k: Array in kept:
		var n: Node3D = k[0]
		n.get_parent().remove_child(n)
		n.transform = k[1]
		out.add_child(n)
		# What hangs on it is baked too: a door is one or two draws, not a dozen boxes. A child that's already
		# a finished mesh (no parts under it: a moving effect, a part baked before) is left as it is;
		# re-baking it would bake nothing and lose it.
		# A part kept in its own right (a named part: an effect, something that turns) stays whole, name and all.
		for part in n.get_children():
			if part is Node3D and part.get_child_count() > 0 and not part.has_meta(KEEP):
				n.remove_child(part)
				n.add_child(bake(part))
	for shadow: bool in [true, false]:
		var mesh := ArrayMesh.new()
		var mats: Array[Material] = []
		for key in groups:
			var g: Dictionary = groups[key]
			if g["shadow"] != shadow:
				continue
			(g["st"] as SurfaceTool).commit(mesh)
			mats.append(g["mat"])
		if mesh.get_surface_count() == 0:
			continue
		if lods:
			# (a tree's fruit: simplified, a ball of a few faces is a gem; a frond's leaflets: thin, they would go;
			# a crown's leaf sprays: each its own small piece, they would go too and leave the plain shape under them)
			var whole: Array[int] = []
			for k in mats.size():
				var sm := mats[k] as ShaderMaterial
				if sm != null and sm.shader != null and sm.shader.resource_path in WHOLE_SHADERS:
					whole.append(k)
			mesh = with_lods(mesh, whole)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.extra_cull_margin = float(margins[shadow])
		for k in mats.size():
			# On the mesh too, not only the node: Godot compiles a mesh's pipelines when the mesh is made, from the
			# materials on its surfaces; one only on the node is compiled the first time it is drawn, a freeze (the
			# A05s, 13 Dec: a new kind of thing on a full farm froze it for up to 1.3 s). The node's still wins.
			mesh.surface_set_material(k, mats[k])
			mi.set_surface_override_material(k, mats[k])
		if not shadow:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.add_child(mi)
	root.free()
	return out


static func _collect(node: Node, xf: Transform3D, groups: Dictionary, kept: Array, margins: Dictionary) -> void:
	for child in node.get_children():
		if not child is Node3D:
			continue
		var c := child as Node3D
		var cxf := xf * c.transform
		if c.has_meta(KEEP):
			kept.append([c, cxf])
			continue
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
			var mi := c as MeshInstance3D
			var shadow := mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var grown := cxf.basis.get_scale()
			margins[shadow] = maxf(float(margins[shadow]), mi.extra_cull_margin * maxf(grown.x, maxf(grown.y, grown.z)))
			for s in mi.mesh.get_surface_count():
				var mat := mi.material_override if mi.material_override != null else mi.get_active_material(s)
				var arrays := mi.mesh.surface_get_arrays(s)
				# A painted or patterned part's colour moves into its vertices and the part takes its shader's
				# one white material, so every part painted with that shader merges into one draw, whatever
				# its colour (the shaders tint by vertex colour).
				var tint := tinted(mat)
				if not tint.is_empty():
					mat = tint[0]
					arrays = tint_arrays(arrays, tint[1], arrays[Mesh.ARRAY_TEX_UV2] != null)
				if mi.has_meta(FRUIT):
					arrays = fruit_arrays(arrays, cxf * (mi.get_meta(FRUIT_AT, Vector3.ZERO) as Vector3),
						float(mi.get_meta(FRUIT)))
				# Surfaces only merge with the same vertex layout (a box has UVs, a hand-made face doesn't).
				var fmt := 0
				for k: int in [Mesh.ARRAY_TEX_UV, Mesh.ARRAY_COLOR, Mesh.ARRAY_TANGENT]:
					if arrays[k] != null:
						fmt |= 1 << k
				var key := "%s|%d|%d" % [shadow, mat.get_instance_id() if mat != null else 0, fmt]
				if not groups.has(key):
					var st := SurfaceTool.new()
					st.begin(Mesh.PRIMITIVE_TRIANGLES)
					groups[key] = {"st": st, "mat": mat, "shadow": shadow}
				if tint.is_empty():
					(groups[key]["st"] as SurfaceTool).append_from(mi.mesh, s, cxf)
				else:
					var one := ArrayMesh.new()
					one.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
					(groups[key]["st"] as SurfaceTool).append_from(one, 0, cxf)
		_collect(c, cxf, groups, kept, margins)




## Merges a node's own plain parts (MeshInstance3D children with nothing under them, not in `skip`) into
## one mesh, a draw per shader instead of one per part: for models whose other parts move (animals).
static func merge_leaves(parent: Node3D, skip: Array) -> void:
	var tmp := Node3D.new()
	for c in parent.get_children():
		if c is MeshInstance3D and c.get_child_count() == 0 and not skip.has(c) and not c.has_meta(KEEP):
			parent.remove_child(c)
			tmp.add_child(c)
	if tmp.get_child_count() < 2:
		for c in tmp.get_children():
			tmp.remove_child(c)
			parent.add_child(c)
		tmp.free()
		return
	parent.add_child(bake(tmp))




## For a material whose shader tints by vertex colour: [its white twin, its colour]; otherwise [].
static func tinted(mat: Material) -> Array:
	if not mat is ShaderMaterial or (mat as ShaderMaterial).shader == null:
		return []
	var id := mat.get_instance_id()
	if _white.has(id):
		return _white[id]
	var sm := mat as ShaderMaterial
	var param: String = TINT_PARAMS.get(sm.shader.resource_path, "")
	# A white twin's surfaces already carry their colours in their vertices (merged once, then skinned).
	if param == "" or sm.has_meta(WHITE_TWIN):
		_white[id] = []
		return []
	var col = sm.get_shader_parameter(param)
	var colour: Color = col if col is Color else Color(col.x, col.y, col.z) if col is Vector3 else Color.WHITE
	# Painted parts of every finish, and walls of every pattern, share one material each: what set them apart
	# rides in the vertex alpha (shine; pattern and ground shade), so a building is a few draws, not one a finish.
	if is_coatable(sm):
		_white[id] = [_coat_of(sm, coat()), Color(colour.r, colour.g, colour.b, shine_of(sm))]
		return _white[id]
	if sm.shader.resource_path == WALL_SHADER:
		_white[id] = [_coat_of(sm, wall_coat()), Color(colour.r, colour.g, colour.b,
			wall_pack(int(sm.get_shader_parameter("style")), float(sm.get_shader_parameter("ground_ao"))))]
		return _white[id]
	# Twins are shared by everything with the same shader and other settings.
	var sig := sm.shader.resource_path
	for u in sm.shader.get_shader_uniform_list():
		if u["name"] != param:
			sig += "|%s=%s" % [u["name"], sm.get_shader_parameter(u["name"])]
	var key := "white:" + sig
	if not _materials.has(key):
		var w := sm.duplicate() as ShaderMaterial
		w.set_shader_parameter(param, Color.WHITE)
		w.set_meta(WHITE_TWIN, true)
		_materials[key] = w
	_white[id] = [_materials[key], colour]
	return _white[id]




## The shared material a part of `sm` merges into: `usual`, or its snowy like for a thing that always wears snow
## (IceKit).
static func _coat_of(sm: ShaderMaterial, usual: ShaderMaterial) -> ShaderMaterial:
	return IceKit.coat_named(str(sm.get_meta(IceKit.COAT))) if sm.has_meta(IceKit.COAT) else usual


## A surface's arrays with every vertex coloured `col` and indexed (no UVs or tangents: the tinting shaders
## use neither, and dropping them lets every shape share one vertex layout). `cut_outs`: it keeps its UVs (a
## tree's crown: its clumps of leaves are cut out of a picture, and say which they are in their second UVs).
static func tint_arrays(arrays: Array, col: Color, cut_outs := false) -> Array:
	var out := arrays.duplicate()
	var n := (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var colours := PackedColorArray()
	colours.resize(n)
	colours.fill(col)
	if arrays[Mesh.ARRAY_COLOR] != null:  # a mesh with its own vertex colours (a canopy): the paint tints them
		var own: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for i in n:
			colours[i] = own[i] * col
	out[Mesh.ARRAY_COLOR] = colours
	# Everything merged into one surface must be indexed alike: a SurfaceTool mixing indexed shapes with
	# unindexed hand-made faces drops the faces.
	if arrays[Mesh.ARRAY_INDEX] == null:
		var idx := PackedInt32Array()
		idx.resize(n)
		for k in n:
			idx[k] = k
		out[Mesh.ARRAY_INDEX] = idx
	if not cut_outs:
		out[Mesh.ARRAY_TEX_UV] = null
	out[Mesh.ARRAY_TANGENT] = null
	return out



## The mesh with simpler versions of itself (levels of detail) that the renderer switches to on its own when the
## mesh is drawn small on screen (zoomed out): each about half the triangles of the one before (meshoptimizer,
## through ImporterMesh). Small meshes are returned as they are: they would gain nothing. The surfaces in `whole`
## keep their one full shape at every distance.
static func with_lods(mesh: ArrayMesh, whole: Array[int] = []) -> ArrayMesh:
	var triangles := 0
	for k in mesh.get_surface_count():
		var indices := mesh.surface_get_array_index_len(k)
		triangles += (indices if indices > 0 else mesh.surface_get_array_len(k)) / 3
	if triangles < LOD_MIN_TRIANGLES:
		return mesh
	var im := ImporterMesh.new()
	for k in mesh.get_surface_count():
		im.add_surface(mesh.surface_get_primitive_type(k), mesh.surface_get_arrays(k), [], {},
			mesh.surface_get_material(k))
	im.generate_lods(LOD_NORMAL_MERGE, LOD_NORMAL_SPLIT, [])
	var levels := 0
	for k in im.get_surface_count():
		levels = maxi(levels, im.get_surface_lod_count(k))
	var out := im.get_mesh()
	if not whole.is_empty():
		out = ArrayMesh.new()
		for k in im.get_surface_count():
			var simpler := {}
			if not whole.has(k):
				for l in im.get_surface_lod_count(k):
					simpler[im.get_surface_lod_size(k, l)] = im.get_surface_lod_indices(k, l)
			out.add_surface_from_arrays(im.get_surface_primitive_type(k), im.get_surface_arrays(k), [], simpler)
			out.surface_set_material(k, im.get_surface_material(k))
	out.set_meta(LOD_LEVELS, levels)
	return out
