class_name Ground3D
extends Node3D
## The land: your farm as a raised slab of turf with earthy sides (so it has weight and an edge, as in
## FarmVille), the meadow around it a step lower, tufts of grass growing in clumps over both (thick in some
## places, thin in others) and wild flowers here and there, all swaying in the wind.
##
## The grass knows what stands on it, through a shade map (one texel per eighth of a tile): it darkens
## round the foot of buildings, under trees and vehicles, where they block the sky (ambient occlusion),
## and wears thin and straw-coloured where feet go (round buildings' doors, where animals graze). Nothing
## grows through buildings, paths or plots. Rebuilt when the farm grows, plots change or things move.

const SLAB := 0.22                 # how far the farm stands above the meadow
const MEADOW := 40.0               # tiles of countryside around the farm
const MEADOW_TUFTS_PER_TILE := 2
const TUFT_REACH := 6.0            # meadow tufts only this far out (further, they're too small to see)
const EARTH := Color("#7a5232")
## Round a thing's own foot (Feet): how dark the ground is right against it and how far out that fades (tiles), and the
## grass that grows hard against it: how many tufts a tile of its edge, how far out, and their size of the lawn's.
const FOOT_SHADE := 0.66
const FOOT_FADES := 0.3
const FOOT_TUFTS := 15.0
const FOOT_TUFT_OUT := 0.05
const FOOT_TUFT_SIZE := 0.75
const SHADE_RES := 6               # shade-map texels per tile
const SHADE_PAD := 2               # tiles of margin round the farm in the shade map
## What stands on a tile, by kind: [how much it shades the grass, how much it wears it].
const SHADE_BY_KIND := {
	"building": [0.75, 0.9], "vehicle": [0.55, 0.4], "tree": [0.5, 0.15], "decor": [0.45, 0.0],
	"animal": [0.0, 0.3]}
const FOREST_RECT := Rect2(-16.0, -16.0, 66.0, 66.0)  # tiles the forest floor map covers
const FOREST_RES := 3              # its texels per tile
const FOREST_REACH := 2.6          # how far the woods' floor spreads from a tree (tiles)
const SHADE_BLUR := 0.4            # shade fades out over this much past what casts it (tiles)
const WEAR_REACH := 0.9            # and wear over this much

## Kinds that nothing grows through (trees and animals stand among the grass).
const COVERS_GRASS := ["building", "vehicle", "decor"]
const BAKE_SHADER := "res://shaders/ground_bake.gdshader"   # (unshaded, seen straight down)
const BAKE_FARM_RES := 24          # baked ground texels per tile on the farm (it's seen close up)
const BAKE_MEADOW_RES := 8         # and on the meadow round it (always further away)
## The ground shader's uniforms the bake paints from (the still look: ground_common.gdshaderinc).
const BAKE_PARAMS: Array[String] = ["grass_light", "grass_dark", "dry", "checker", "dryness", "farm_n", "verge",
	"mow", "patchy", "bare_amount", "bare", "cool", "forest_amount", "forest_map", "forest_rect", "forest_dark",
	"forest_moss", "litter", "edge_n", "hollows", "mow_width", "hue_drift", "blades"]
## The farm's lawn (the owner's pick, 17 Nov): a bright kept green mown in wide diagonal stripes, no tile checker,
## patches leaning warm or cool, and blade tips that catch the light. The seasons recolour it (data/seasons.json).
const LAWN := {"grass_light": Color(0.304, 0.488, 0.174), "grass_dark": Color(0.22, 0.398, 0.146), "hollows": 0.1,
	"dryness": 0.05, "checker": 0.0, "mow": 0.14, "mow_width": 2.0, "hue_drift": 0.4, "blades": 0.45}
## Whether the grass tufts are drawn (off from 17 Nov, when they were spiky clumps; back on 11 Dec as soft tufts
## the colour of the lawn, few on the open lawn and thick along edges: the owner's pick both times).
const SHOW_TUFTS := true
const OPEN_TUFTS := 0.12          # how many of a tile's tufts grow on the open lawn (it is mown)
# Where a mower misses, tufts grow thick: EDGE_TUFTS along a tile's edge onto a plot, a path or a building, standing
# from EDGE_TUFT_OVER over a plot's edge to EDGE_TUFT_IN in from it (tiles), and TREE_TUFTS round a tree's foot.
const EDGE_TUFTS := 10
const EDGE_TUFT_OVER := 0.05
const EDGE_TUFT_IN := 0.16
const EDGE_TUFT_GAPS := 0.25     # of the edge's tufts left out at random, so it is a ragged fringe, not a row
const TREE_TUFTS := 8
# A tuft's size (owner, 12 Dec: "much smaller and finer, with randomness"): most small, now and then a bigger one.
const TUFT_LEAST := 0.6
const TUFT_MOST := 1.3
const TUFT_SKEW := 1.8           # how strongly sizes lean to the small end
const TUFT_FLOATS := 16           # a tuft in the MultiMesh buffer: transform (12) and colour (4)
const PLOT := "plot"   # not-ui (`_ground_key` of a dug tile)
const SIDES: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]   # (column, row)
const CLUMP_MAX := 9               # tufts in the thickest clump on a tile
const LAWN_FLOWER_CHANCE := 0.14   # of a tile of the farm's lawn having a small patch of flowers
const LAWN_FLOWER_WEAR := 0.35     # none where the grass is worn more than this (a path's edge, a yard)
const FLOWER_CHANCE := 0.22        # of a meadow tile having a patch of wild flowers

const FLOWERS := [Color("#f5f1e6"), Color("#ffd84a"), Color("#c99be8"), Color("#ff8fa3"), Color("#8fc6ff")]

const PIXEL_SHADER := "res://shaders/ground3d.gdshader"
const VERTEX_SHADER := "res://shaders/ground3d_vertex.gdshader"

var wind := 0.6: set = _set_wind


var _slab: MeshInstance3D
var _meadow: MeshInstance3D
var _tufts: MultiMeshInstance3D
var _flowers: MultiMeshInstance3D
var _soft_tufts: ShaderMaterial   # the tufts' own: they take the painted lawn's colour under them
var _tuft_card: ArrayMesh   # a tuft's card, made once (`_tuft_mesh`)
var _flower_material: ShaderMaterial
var _ground_keys := {}   # farm tile -> what its grass meets, as last laid (`_ground_key`): its tufts change with it
var _grass: Array[ShaderMaterial] = []
var _shade: Image                  # R: shade, G: wear (see the class notes)
var _meadow_tufts := PackedFloat32Array()   # the meadow's tufts (MultiMesh buffer), kept: they never change
var _shade_texture: ImageTexture
var _baked_size := -1              # the farm size the ground's still look was painted for
var _shade_later: Array = []       # shade passes to paint once their still look is ready ([grass, rect, res])
var _bakes_waiting: Array = []     # [material, its viewport (weak), rect]: painted this frame, read from the next
var _farm_flowers := {}            # farm tile index -> its flowers ([transform, colour] pairs), kept per tile
var _meadow_flowers: Array = []    # the meadow's flowers, the same way (only the farm's size moves them)
var _farm_tufts := {}              # farm tile index -> its tufts (MultiMesh buffer data), kept per tile
var _kinds_painted: Array[String] = []   # what stood on each tile when the shade was last painted (_kinds)
var _standing: Array[String] = []   # what stands on each tile, as `_kinds` says it, kept between changes..
var _moved := {}                 # ..the things a change named since..
var _moved_all := true           # ..or everything
var _rects := {}                 # uid -> the tiles it holds in `_standing`
var _shade_task := -1              # the worker painting the shade of a change (_paint_shade_later), -1: none
var _shade_job := {}               # its farm size, kinds and, once painted, its image
var _shade_started := 0           # the frame the painting under way began
var _shade_next := {}              # the painting asked for while one was under way (only the latest is kept)
var _lush := _make_lush()          # how thick the grass grows, a slow noise over the land
var _tiles_seen := -1              # Game.tiles_revision when the shade was last checked
var _shade_signature := 0
var _forest_map: ImageTexture      # where the woods are: R, 1 under the trees fading out

var _size := -1


## Gives a grass material the farm's lawn: LAWN, coloured by the season (Season: lush in the monsoon, strawy in
## summer, pale in winter); without `mown`, no mowing stripes (a building's yard).
static func lawn_on(grass: ShaderMaterial, mown := true) -> void:
	for key: String in LAWN:
		grass.set_shader_parameter(key, LAWN[key])
	if not mown:
		grass.set_shader_parameter("mow", 0.0)
	var seasonal := Season.lawn(Game.season())
	for key: String in seasonal:
		grass.set_shader_parameter(key, seasonal[key])


func _ready() -> void:
	var grass := ShaderMaterial.new()
	grass.shader = ground_shader()
	var meadow_grass := grass.duplicate() as ShaderMaterial
	# The farm's lawn is kept: an even, bright green (FarmVille's), with only a little of the countryside's
	# patchiness (the meadow keeps the shader's own, wilder numbers).
	lawn_on(grass)
	lawn_on(ModelKit.yard_material(), false)   # (the yards inside the fences are the same lawn, ungrazed by stripes)
	var seasonal := Season.lawn(Game.season())
	meadow_grass.set_shader_parameter("checker", 0.0)
	meadow_grass.set_shader_parameter("dryness", clampf(0.32 + float(seasonal.get("dryness", LAWN["dryness"]))
		- float(LAWN["dryness"]), 0.0, 1.0))   # (the countryside dries and greens with the farm)
	meadow_grass.set_shader_parameter("patchy", 0.5)
	meadow_grass.set_shader_parameter("bare_amount", 0.6)
	meadow_grass.set_shader_parameter("grass_light", Color(0.38, 0.56, 0.25))
	meadow_grass.set_shader_parameter("grass_dark", Color(0.19, 0.35, 0.15))
	meadow_grass.set_shader_parameter("forest_amount", 0.9)
	meadow_grass.set_shader_parameter("forest_map", forest_map())
	meadow_grass.set_shader_parameter("forest_rect", Vector4(FOREST_RECT.position.x, FOREST_RECT.position.y,
		FOREST_RECT.size.x, FOREST_RECT.size.y))
	_meadow = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	_meadow.mesh = plane
	_meadow.material_override = meadow_grass
	_meadow.name = "Meadow"   # not-ui (named: the phone benchmark's GPU sweep times each part of the ground)
	_meadow.layers = ModelKit.GROUND_LAYER
	add_child(_meadow)
	Quality.notifier.emitted.connect(_apply_light)
	_slab = MeshInstance3D.new()
	_slab.name = "Lawn"   # not-ui
	_slab.layers = ModelKit.GROUND_LAYER
	_slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # (its side lies along the sun: it would stripe)
	add_child(_slab)
	_slab.set_meta("grass", grass)
	_tufts = MultiMeshInstance3D.new()
	_tufts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_soft_tufts = ShaderMaterial.new()   # (soft tufts, 11 Dec; the flowers keep the old shader)
	_soft_tufts.shader = load("res://shaders/grass_tuft3d.gdshader")
	_soft_tufts.set_shader_parameter("tuft", load("res://art/textures/grass_tuft.png"))
	_tufts.material_override = _soft_tufts
	_tufts.visible = SHOW_TUFTS
	_tufts.name = "Tufts"   # not-ui
	add_child(_tufts)
	_flowers = MultiMeshInstance3D.new()
	_flowers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flower_material = ShaderMaterial.new()   # (the tufts' old shader, with heads: the flowers keep it)
	_flower_material.shader = load("res://shaders/tuft3d.gdshader")
	_flower_material.set_shader_parameter("flower_heads", true)
	_flowers.material_override = _flower_material
	_flowers.name = "Flowers"   # not-ui
	add_child(_flowers)
	_grass = [grass, meadow_grass]
	for g: ShaderMaterial in _grass:
		g.set_shader_parameter("grain", load("res://art/textures/grass_grain.png"))
	rebuild()


## Paints `grass`'s still look over `rect` (in tiles) into a texture once, at `res` texels a tile, and has the
## ground read it from then on (a phone does one lookup a pixel instead of some forty noise samples). Painted in an
## off-screen viewport the frame after; until then (and with no screen at all) the ground works its look out live.
## `shade_pass`: the farm lawn's (the still look is kept and a shade pass painted over it, now and after each
## change: `with_shade` for that pass).
## The grass shader for the quality level in use: lit per corner on a low phone (data/quality.json
## `ground_vertex_light`: the ground is flat, so it looks the same at about 27 ms less a frame), else per pixel.
static func ground_shader() -> Shader:
	return load(VERTEX_SHADER if bool(Quality.value("ground_vertex_light")) else PIXEL_SHADER)


func _apply_light() -> void:
	var shader := ground_shader()
	for m: Variant in [_slab.get_meta("grass"), _meadow.material_override]:
		(m as ShaderMaterial).shader = shader


func bake(grass: ShaderMaterial, rect: Rect2, res: int, shade_pass := false, with_shade := false) -> void:
	if DisplayServer.get_name() == "headless":
		return
	# (A painting already shown stays until the new one is ready: _baked lets it go. Read live meanwhile, the
	# ground cost the A05s 240 ms more a frame.)
	var shown := grass.has_meta(&"bake") and (grass.get_meta(&"bake") as WeakRef).get_ref() != null \
		and bool(grass.get_shader_parameter("use_bake"))
	var vp := SubViewport.new()
	vp.size = Vector2i(ceili(rect.size.x * res), ceili(rect.size.y * res))
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var m := ShaderMaterial.new()
	m.shader = load(BAKE_SHADER)
	for name in BAKE_PARAMS:
		var v: Variant = grass.get_shader_parameter(name)
		if v != null:
			m.set_shader_parameter(name, v)   # (the same values: both shaders treat them alike)
	var still: SubViewport = (grass.get_meta(&"still") as WeakRef).get_ref() if grass.has_meta(&"still") else null
	with_shade = with_shade and _shade_texture != null and still != null
	m.set_shader_parameter("with_shade", with_shade)
	if with_shade:   # (the still look painted once is read back; only the shade is worked out)
		m.set_shader_parameter("shade_map", _shade_texture)
		m.set_shader_parameter("shade_rect", grass.get_shader_parameter("shade_rect"))
		m.set_shader_parameter("use_base", true)
		m.set_shader_parameter("base", still.get_texture())
		m.set_shader_parameter("base_rect", Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y))
	var plane := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = rect.size
	plane.mesh = mesh
	plane.material_override = m
	plane.position = Vector3(rect.get_center().x, 0.0, rect.get_center().y)
	vp.add_child(plane)
	# Straight down, north (-z) at the top of the picture, so its rows run along z and its columns along x.
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.size = rect.size.y
	cam.near = 0.1
	cam.far = 10.0
	vp.add_child(cam)
	cam.look_at_from_position(plane.position + Vector3.UP * 5.0, plane.position, Vector3.FORWARD)
	var r4 := Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y)
	add_child(vp)
	var ref: WeakRef = weakref(vp)
	var before: Variant = grass.get_meta(&"bake") if grass.has_meta(&"bake") else null
	grass.set_meta(&"bake", ref)
	if not shown:
		grass.set_shader_parameter("use_bake", false)
	var old_still: Variant = null
	if not with_shade and shade_pass:
		old_still = grass.get_meta(&"still") if grass.has_meta(&"still") else null
		grass.set_meta(&"still", ref)   # (the still look, kept: each shade pass reads it)
	_bakes_waiting.append([grass, ref, r4, with_shade, before, shade_pass and not with_shade, rect, res,
		old_still])
	if not RenderingServer.frame_post_draw.is_connected(_baked):
		RenderingServer.frame_post_draw.connect(_baked, CONNECT_ONE_SHOT)


## The bakes have been painted: the ground reads them from now on (each unless a newer one has taken its place).
func _baked() -> void:
	for w: Array in _bakes_waiting:
		var grass: ShaderMaterial = w[0]
		var vp := (w[1] as WeakRef).get_ref() as SubViewport
		if vp == null or grass.get_meta(&"bake") != w[1]:
			continue
		grass.set_shader_parameter("baked", _meadow_mipmapped(vp) if grass == _meadow.material_override
			else vp.get_texture())
		grass.set_shader_parameter("bake_rect", w[2])
		grass.set_shader_parameter("use_bake", true)
		# (the tufts stand in the same painting: each is the colour of the grass under it, its shade and wear too)
		var which := "meadow" if grass == _meadow.material_override else "lawn"
		_soft_tufts.set_shader_parameter(which, grass.get_shader_parameter("baked"))
		_soft_tufts.set_shader_parameter(which + "_rect", w[2])
		grass.set_shader_parameter("shade_baked", w[3])
		var old: Object = (w[4] as WeakRef).get_ref() if w[4] is WeakRef else null
		var still: Object = (grass.get_meta(&"still") as WeakRef).get_ref() if grass.has_meta(&"still") else null
		if old != null and old != vp and old != still:
			(old as Node).queue_free()   # (the painting it replaces, kept on screen until now)
		var old_still: Object = (w[8] as WeakRef).get_ref() if w[8] is WeakRef else null
		if old_still != null and old_still != vp:
			(old_still as Node).queue_free()   # (the still look of a farm of another size)
		if w[5]:
			_shade_later.append([grass, w[6], w[7]])   # (a still look painted: its shade goes over it next)
	_bakes_waiting.clear()
	for s: Array in _shade_later:
		bake(s[0], s[1], s[2], true, true)
	_shade_later.clear()


## The meadow's painting with its smaller sizes made (mipmaps): the meadow is always seen from afar, so read
## from the full picture each pixel jumps across it and a cheap phone's memory can't keep up (the meadow took
## 33 of the A05s's 75 ms on a hot run). Read back once: it is painted again only when the farm grows.
static func _meadow_mipmapped(vp: SubViewport) -> Texture2D:
	var img := vp.get_texture().get_image()
	if img == null or img.is_empty():
		return vp.get_texture()
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _make_lush() -> FastNoiseLite:
	var lush := FastNoiseLite.new()
	lush.seed = 7
	lush.frequency = 0.21
	return lush


## Where the woods are, painted once from the scenery trees (FarmGrid.scenery(): they never move): 1 under
## each tree, fading out over FOREST_REACH tiles. The meadow's shader makes the forest floor of it.
func forest_map() -> ImageTexture:
	if _forest_map == null:
		_forest_map = ImageTexture.create_from_image(paint_forest(FarmGrid.scenery()))
	return _forest_map


static func paint_forest(trees: Array) -> Image:
	var side := int(FOREST_RECT.size.x * FOREST_RES)
	var img := Image.create_empty(side, side, false, Image.FORMAT_L8)
	var reach := FOREST_REACH * FOREST_RES
	for t in trees:
		# A scenery tree is [row, col, id]; the map is x = col, y = row.
		var cx := (float(t[1]) + 0.5 - FOREST_RECT.position.x) * FOREST_RES
		var cy := (float(t[0]) + 0.5 - FOREST_RECT.position.y) * FOREST_RES
		for y in range(maxi(int(cy - reach), 0), mini(int(cy + reach) + 1, side)):
			for x in range(maxi(int(cx - reach), 0), mini(int(cx + reach) + 1, side)):
				var v := 1.0 - Vector2(x - cx, y - cy).length() / reach
				if v > img.get_pixel(x, y).r:
					img.set_pixel(x, y, Color(v, v, v))
	return img


func _set_wind(v: float) -> void:
	wind = v
	# Every swaying shader (grass, flowers, crops, trees, scarecrows) reads the one global wind.
	ShaderGlobals.set_value(&"wind", v)


func rebuild() -> void:
	var pt := PerfReadout.start()
	rebuild_timed()
	PerfReadout.stop("ground_rebuild", pt)


func rebuild_timed() -> void:
	var n := Game.farm_size
	if n != _size:
		_size = n
		_build_slab(n)
		var plane := _meadow.mesh as PlaneMesh
		plane.size = Vector2(n + MEADOW * 2.0, n + MEADOW * 2.0)
		_meadow.position = Vector3(n / 2.0, -SLAB, n / 2.0)
		_meadow_tufts = PackedFloat32Array()
		_scatter_flowers(n)  # flowers grow only off the farm, so only its size moves them
	_grass[0].set_shader_parameter("farm_n", float(n))
	ShaderGlobals.set_value(&"farm_span", float(n))   # (snow thins past the farm's edge: shaders/snow.gdshaderinc)
	_grass[1].set_shader_parameter("edge_n", float(n))
	if n != _baked_size:
		_baked_size = n
		bake(_grass[0], Rect2(0, 0, n, n), BAKE_FARM_RES, true)   # (the lawn: its shade painted over it too)
		bake(_grass[1], Rect2(-MEADOW, -MEADOW, n + MEADOW * 2.0, n + MEADOW * 2.0), BAKE_MEADOW_RES)
	_paint_shade(n)
	if _farm_tufts.size() != n * n:
		_scatter_tufts(n)




## Things on the farm moved, came or went: the shade and wear under them, and where grass grows, follow
## (coalesced to once a frame).
## (A method, not a lambda, is deferred: a deferred lambda whose node is freed first runs on whatever object takes
## its place in the engine's table; a method's call is dropped with its object.)
func queue_rebuild() -> void:
	_moved_all = _moved_all or Game.changed_uids.is_empty()
	for uid: int in Game.changed_uids:
		_moved[uid] = true
	if not has_meta("queued"):
		set_meta("queued", true)
		_rebuild_if_moved.call_deferred()


func _rebuild_if_moved() -> void:
	remove_meta("queued")
	# Nothing has come, gone or moved since the last look: even asking what stands where is skipped.
	if Game.tiles_revision == _tiles_seen and Game.farm_size == _size:
		return
	_tiles_seen = Game.tiles_revision
	# Collecting or upgrading changes nothing on the ground: only a change in what stands where does.
	if not is_inside_tree():
		return
	var n := Game.farm_size
	var kinds := _kinds_moved(n)
	var signature := hash([n, kinds])
	if signature == _shade_signature:
		return
	if n != _size or _shade == null or _farm_tufts.size() != n * n:
		rebuild()   # (a new size: everything at once)
		return
	_shade_signature = signature
	_paint_shade_later(n, kinds)


## The shade map: what stands on each tile, painted as blocks and blurred out (by shrinking the image
## and growing it back, which the engine does natively) so shade and wear fall off softly round it.
## Repainted only when what stands where has changed.
func _paint_shade(n: int) -> void:
	_finish_shade(true)   # (a painting under way goes on first: what it painted is then what stands)
	_shade_next = {}
	var kinds := _kinds(n)
	var signature := hash([n, kinds])
	if signature == _shade_signature and _shade != null and kinds == _kinds_painted:
		return
	_shade_signature = signature
	_apply_shade(n, kinds, shade_image(n, kinds))


## Paints the shade and wear of `kinds` (what stands on each tile) on a worker thread (on a full farm it cost a
## stall on every placing); it is put on the ground at the start of the next frame (`_process`), so a change shows
## a frame later at most.
func _paint_shade_later(n: int, kinds: Array[String]) -> void:
	if _shade_task >= 0:
		_shade_next = {"n": n, "kinds": kinds}   # (one painting at a time: the latest waits for it, the rest drop)
		return
	var job := {"n": n, "kinds": kinds}
	_shade_job = job
	_shade_started = Engine.get_process_frames()
	_shade_task = WorkerThreadPool.add_task(func() -> void: job["image"] = shade_image(n, kinds), false,
		"ground shade")   # not-ui
	set_process(true)


## Puts the worker's painting on the ground (waiting for it only once a frame has gone by), then starts the one
## that waited.
func _process(_delta: float) -> void:
	# (done or not, a painting started last frame goes on now: a change shows a frame later at most)
	_finish_shade(Engine.get_process_frames() > _shade_started)
	if _shade_task < 0 and not _shade_next.is_empty():
		var next := _shade_next
		_shade_next = {}
		_paint_shade_later(int(next["n"]), next["kinds"])
	if _shade_task < 0 and _shade_next.is_empty():
		set_process(false)


## The worker's painting, put on the ground once it is done (`wait`: waiting for it, else only if it is done).
func _finish_shade(wait: bool) -> void:
	if _shade_task < 0 or not (wait or WorkerThreadPool.is_task_completed(_shade_task)):
		return
	WorkerThreadPool.wait_for_task_completion(_shade_task)
	_shade_task = -1
	var job := _shade_job
	_shade_job = {}
	if int(job["n"]) == Game.farm_size and is_inside_tree():
		var pt := PerfReadout.start()
		_apply_shade(int(job["n"]), job["kinds"], job["image"])
		PerfReadout.stop("ground_shade_put", pt)


## The worker never outlives the ground.
func _exit_tree() -> void:
	if Quality.notifier.emitted.is_connected(_apply_light):
		Quality.notifier.emitted.disconnect(_apply_light)
	if _shade_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_shade_task)   # (never left running on a freed ground)
		_shade_task = -1


## The shade (R) and wear (G) that what stands on each tile (`kinds`) casts, as an image (safe off the main
## thread: it reads nothing but its arguments).
static func shade_image(n: int, kinds: Array[String]) -> Image:
	var side := (n + SHADE_PAD * 2) * SHADE_RES
	var shade := Image.create_empty(side, side, false, Image.FORMAT_L8)
	var wear := Image.create_empty(side, side, false, Image.FORMAT_L8)
	var feet := {}
	for r in n:
		for c in n:
			var kind: String = kinds[r * n + c]
			if "@" in kind:   # (it says where its foot is: the ground is shaded and trodden round that, not its whole tile)
				feet[kind.get_slice("@", 1)] = true
				continue
			if not SHADE_BY_KIND.has(kind):
				continue
			var spec: Array = SHADE_BY_KIND[kind]
			var cell := Rect2i((c + SHADE_PAD) * SHADE_RES, (r + SHADE_PAD) * SHADE_RES, SHADE_RES, SHADE_RES)
			_raise(shade, cell, float(spec[0]))
			# An animal wanders round its spot, so it wears the tiles round it too.
			_raise(wear, cell.grow(SHADE_RES if kind == "animal" else 0), float(spec[1]))
	blur(shade, SHADE_BLUR)
	blur(wear, WEAR_REACH)
	for foot: String in feet:
		_shade_foot(shade, foot.split_floats(","))
	var s_data := shade.get_data()
	var w_data := wear.get_data()
	var data := PackedByteArray()
	data.resize(side * side * 2)
	for i in side * side:
		data[i * 2] = s_data[i]
		data[i * 2 + 1] = w_data[i]
	return Image.create_from_data(side, side, false, Image.FORMAT_RG8, data)


## Darkens the shade map round a foot ([left, back, right, front], tiles), most hard against it.
static func _shade_foot(shade: Image, foot: PackedFloat64Array) -> void:
	var from := Vector2(foot[0], foot[1])
	var to := Vector2(foot[2], foot[3])
	var a := ((from + Vector2.ONE * (SHADE_PAD - FOOT_FADES)) * SHADE_RES).floor()
	var b := ((to + Vector2.ONE * (SHADE_PAD + FOOT_FADES)) * SHADE_RES).ceil()
	for y in range(maxi(int(a.y), 0), mini(int(b.y), shade.get_height())):
		for x in range(maxi(int(a.x), 0), mini(int(b.x), shade.get_width())):
			var p := (Vector2(x, y) + Vector2(0.5, 0.5)) / SHADE_RES - Vector2.ONE * SHADE_PAD
			var off := p.distance_to(p.clamp(from, to))
			var v := FOOT_SHADE * (1.0 - smoothstep(0.0, FOOT_FADES, off))
			if v > shade.get_pixel(x, y).r:
				shade.set_pixel(x, y, Color(v, v, v))


## Puts a painted shade on the ground; the grass the change wore or freed is laid again (only near what changed).
func _apply_shade(n: int, kinds: Array[String], image: Image) -> void:
	var before := _kinds_painted
	_kinds_painted = kinds
	_shade = image
	var side := image.get_width()
	if _shade_texture == null or Vector2i(_shade_texture.get_size()) != Vector2i(side, side):
		_shade_texture = ImageTexture.create_from_image(_shade)
	else:
		_shade_texture.update(_shade)
	var rect := Vector4(-SHADE_PAD, -SHADE_PAD, n + SHADE_PAD * 2, n + SHADE_PAD * 2)
	for m in _grass:
		m.set_shader_parameter("shade_map", _shade_texture)
		m.set_shader_parameter("shade_rect", rect)
	if _baked_size == n and _grass[0].has_meta(&"still"):
		bake(_grass[0], Rect2(0, 0, n, n), BAKE_FARM_RES, true, true)   # (the shade again, over the still look)
	if _farm_tufts.size() != n * n or before.size() != n * n:
		return   # (the whole farm's tufts are laid by the rebuild that follows)
	# Only the grass that the change wore or freed is laid again: the tiles whose kind changed, and those their
	# wear reaches (scattering the whole farm's tufts again cost a stall on every placing).
	var reach := ceili(WEAR_REACH) + 1
	var near := {}
	for i in n * n:
		if before[i] != kinds[i]:
			var r := i / n
			var c := i % n
			for rr in range(maxi(r - reach, 0), mini(r + reach + 1, n)):
				for cc in range(maxi(c - reach, 0), mini(c + reach + 1, n)):
					near[Game.index_of(rr, cc)] = true
	if not near.is_empty():
		update_tiles(near.keys(), true)   # (their wear moved too)


## What stands on every tile of the farm, row by row ("" for nothing).
static func _kinds(n: int) -> Array[String]:
	var out: Array[String] = []
	out.resize(n * n)
	out.fill("")
	for o in Game.objects:
		_stand(out, n, o)
	return out


## `_kinds` after a change: only the things it named are looked at (all of a full farm took 5 ms a placing).
func _kinds_moved(n: int) -> Array[String]:
	if _moved_all or _standing.size() != n * n:
		_standing = _kinds(n)
		_rects.clear()
		for o in Game.objects:
			_rects[int(o["uid"])] = _tiles_of(o)
	else:
		_standing = _standing.duplicate()   # (a worker may still be painting the last one)
		for uid: int in _moved:
			var was: Rect2i = _rects.get(uid, Rect2i())
			for r in range(was.position.y, mini(was.end.y, n)):
				for c in range(was.position.x, mini(was.end.x, n)):
					_standing[r * n + c] = ""
			_rects.erase(uid)
		for uid: int in _moved:
			var o := Game.object_by_uid(uid)
			if not o.is_empty():
				_stand(_standing, n, o)
				_rects[uid] = _tiles_of(o)
	_moved.clear()
	_moved_all = false
	return _standing


static func _tiles_of(o: Dictionary) -> Rect2i:
	if not o.has("row"):
		return Rect2i()
	return Rect2i(Vector2i(int(o["col"]), int(o["row"])), Game.footprint(str(o["id"])))


## Writes what `o` is on the tiles it holds.
static func _stand(out: Array[String], n: int, o: Dictionary) -> void:
	var tiles := _tiles_of(o)
	if not tiles.has_area():
		return
	var kind := "animal" if o.get("stray", false) else Game.kind_of(o)
	var foot := Feet.under(o)
	if foot.has_area():   # (where its foot is, for `shade_image`: a worker cannot ask the game)
		kind += "@%.2f,%.2f,%.2f,%.2f" % [foot.position.x, foot.position.y, foot.end.x, foot.end.y]
	for r in range(tiles.position.y, mini(tiles.end.y, n)):
		for c in range(tiles.position.x, mini(tiles.end.x, n)):
			if Game.holder_at(Game.index_of(r, c)) == int(o["uid"]):
				out[r * n + c] = kind


## Raises a block of the image to at least `v` (where things overlap, the stronger wins).
static func _raise(img: Image, cell: Rect2i, v: float) -> void:
	if v <= 0.0:
		return
	var inside := cell.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	for y in range(inside.position.y, inside.end.y, SHADE_RES):
		for x in range(inside.position.x, inside.end.x, SHADE_RES):
			var block := Rect2i(x, y, SHADE_RES, SHADE_RES).intersection(inside)
			if img.get_pixel(x, y).r < v:
				img.fill_rect(block, Color(v, v, v))


## Softens an image by about `tiles` tiles: shrunk so a texel covers that much, then grown back smoothly.
static func blur(img: Image, tiles: float) -> void:
	var size := img.get_size()
	var small := maxi(2, int(size.x / maxf(tiles * SHADE_RES, 1.0)))
	img.resize(small, small, Image.INTERPOLATE_LANCZOS)  # averages, so nothing is skipped
	img.resize(size.x, size.y, Image.INTERPOLATE_CUBIC)


## How shaded (x) and worn (y) the grass is at a point on the farm, 0..1 each.
func shade_at(world_xz: Vector2) -> Vector2:
	if _shade == null:
		return Vector2.ZERO
	var px := ((world_xz + Vector2(SHADE_PAD, SHADE_PAD)) * SHADE_RES).floor()
	if px.x < 0 or px.y < 0 or px.x >= _shade.get_width() or px.y >= _shade.get_height():
		return Vector2.ZERO
	var c := _shade.get_pixel(int(px.x), int(px.y))
	return Vector2(c.r, c.g)


## The kind of thing standing on a tile ("" for none); a stray counts as an animal.
static func _kind_at(r: int, c: int) -> String:
	var o := Game.object_at(Game.index_of(r, c))
	if o.is_empty():
		return ""
	return "animal" if o.get("stray", false) else Game.kind_of(o)


## The farm: a box whose top is turf and whose sides are earth, with a darker lip under the turf.
func _build_slab(n: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := 0.0
	var bottom := -SLAB - 0.02
	# Top (turf) in surface 0.
	_quad(st, Vector3(0, top, 0), Vector3(n, top, 0), Vector3(n, top, n), Vector3(0, top, n), Vector3.UP)
	var turf := st.commit()
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# The two sides the camera sees (+x and +z), and the hidden two for shadows.
	var sides := [
		[Vector3(n, top, 0), Vector3(n, top, n), Vector3.RIGHT], [Vector3(n, top, n), Vector3(0, top, n), Vector3.BACK],
		[
			Vector3(0, top, n),
			Vector3(0, top, 0),
			Vector3.LEFT
		], [Vector3(0, top, 0), Vector3(n, top, 0), Vector3.FORWARD]]
	for side in sides:
		var a: Vector3 = side[0]
		var b: Vector3 = side[1]
		_quad(st, a, b, Vector3(b.x, bottom, b.z), Vector3(a.x, bottom, a.z), side[2], EARTH, EARTH.darkened(0.35))
	st.commit(turf)
	_slab.mesh = turf
	_slab.set_surface_override_material(0, _slab.get_meta("grass"))
	var earth := ShaderMaterial.new()
	earth.shader = load("res://shaders/plain3d.gdshader")
	earth.set_shader_parameter("by_corner", true)
	_slab.set_surface_override_material(1, earth)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3,
		top_col := Color.WHITE, bottom_col := Color.WHITE) -> void:
	st.set_normal(normal)
	for v: Vector3 in [a, b, c, a, c, d]:
		st.set_color(top_col if v.y >= 0.0 else bottom_col)
		st.add_vertex(v)


## Tufts in clumps over the grass: how thick they grow follows a slow noise over the land (so there are
## lush patches and thin ones), thinning where the grass is worn, and none through anything that covers
## the ground. Seeded by position, so they don't move when rebuilt. Each farm tile's tufts are kept, so a
## plot plowed or cleared changes only its own (`update_tiles`).
func _scatter_tufts(n: int) -> void:
	# The meadow's tufts never change (only the farm's size moves them): worked out once and kept.
	if _meadow_tufts.is_empty():
		_meadow_tufts = PackedFloat32Array()
		for r in range(-int(TUFT_REACH), n + int(TUFT_REACH)):
			for c in range(-int(TUFT_REACH), n + int(TUFT_REACH)):
				if r < 0 or c < 0 or r >= n or c >= n:
					_meadow_tufts.append_array(_tile_tufts(r, c, false))
	_farm_tufts.clear()
	_farm_flowers.clear()
	_ground_keys.clear()
	for r in n:
		for c in n:
			_ground_keys[Game.index_of(r, c)] = _ground_key(Game.index_of(r, c))
			_farm_tufts[Game.index_of(r, c)] = _tile_tufts(r, c, true)
			_farm_flowers[Game.index_of(r, c)] = _tile_flowers(r, c)
	_lay_tufts()
	_lay_flowers()


## The tufts of farm plots `indices` follow their ground (grass, or a bed with none), and only theirs. A tile's tufts
## hang on its neighbours too (thick along a plot's or a building's edge), so when what a tile's grass meets changes
## (`_ground_key`: dug, a building placed or taken away) its neighbours are worked out again with it; a change that
## leaves that alone (a crop sown, growing, watered or harvested: every frame of a harvest or a rain) works out
## nothing. `worn`: their wear changed too (Ground3D's shade, painted again), so each is worked out whatever it meets.
## No indices: any of them may have changed (an hour gone, rain starting), and the same look finds the few that did
## (all worked out again, it was 25 ms on a PC for an hour that touched no ground, 22 Dec). A farm of another size
## is laid anew.
func update_tiles(indices: Array, worn := false) -> void:
	if _farm_tufts.size() != Game.farm_size * Game.farm_size:
		_scatter_tufts(Game.farm_size)
		return
	if indices.is_empty():
		indices = _farm_tufts.keys()
	var pt := PerfReadout.start()
	var flowers_moved := false
	var near := {}
	for i: int in indices:
		if not _farm_tufts.has(i):
			continue   # (off the farm as it is now)
		var key := _ground_key(i)
		if not worn and _ground_keys.get(i, key) == key:
			continue
		_ground_keys[i] = key
		near[i] = true
		var sides := _sides(GameState.row_of(i), GameState.col_of(i))
		for side: Vector2i in sides:
			near[sides[side]] = true
	var tufts_moved := false
	for i: int in near:
		if not _farm_tufts.has(i):
			continue
		var tufts := _tile_tufts(GameState.row_of(i), GameState.col_of(i), true)
		if tufts != _farm_tufts[i]:
			_farm_tufts[i] = tufts
			tufts_moved = true
	for i: int in near:   # (a tile's flowers hang on what its tufts do: its ground, what stands on it, its wear)
		if not _farm_tufts.has(i):
			continue
		var flowers := _tile_flowers(GameState.row_of(i), GameState.col_of(i))
		flowers_moved = flowers_moved or flowers.size() != (_farm_flowers.get(i, []) as Array).size()
		_farm_flowers[i] = flowers
	if tufts_moved:
		_lay_tufts()
	if flowers_moved:   # (most plots have no flowers to lose: the batch is laid again only when one does)
		_lay_flowers()
	PerfReadout.stop("ground_tiles", pt)


## The tiles beside farm tile (r, c), by the side each lies on (SIDES -> index); one past the farm's edge is left out
## (an index past a row's end would be the next row's first tile).
static func _sides(r: int, c: int) -> Dictionary:
	var out := {}
	for side: Vector2i in SIDES:
		var nr := r + side.y
		var nc := c + side.x
		if nr >= 0 and nc >= 0 and nr < Game.farm_size and nc < Game.farm_size:
			out[side] = Game.index_of(nr, nc)
	return out


## What farm tile `i`'s grass meets, as far as its tufts care: PLOT (dug: no grass), the kind standing on it
## (building, decor, tree...) or "" (open lawn).
static func _ground_key(i: int) -> String:
	if str(Game.plots[i].get("state", "grass")) != "grass":
		return PLOT
	return _kind_at(GameState.row_of(i), GameState.col_of(i))


## How many tufts farm tile (r, c) carries as laid now.
func tile_tuft_count(r: int, c: int) -> int:
	return (_farm_tufts.get(Game.index_of(r, c), PackedFloat32Array()) as PackedFloat32Array).size() / TUFT_FLOATS


## How many tufts the farm's own tiles carry (the meadow's left out).
func farm_tuft_count() -> int:
	var n := 0
	for i: int in _farm_tufts:
		n += (_farm_tufts[i] as PackedFloat32Array).size() / TUFT_FLOATS
	return n


func _lay_tufts() -> void:
	var buffer := PackedFloat32Array()
	for i: int in _farm_tufts:
		buffer.append_array(_farm_tufts[i])
	buffer.append_array(_meadow_tufts)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true  # each clump's shade, multiplied into its blades' colours
	if _tuft_card == null:
		_tuft_card = _tuft_mesh()
	mm.mesh = _tuft_card   # (one card for every laying)
	mm.instance_count = buffer.size() / TUFT_FLOATS
	mm.buffer = buffer  # one copy into the engine, not two calls per tuft
	_tufts.multimesh = mm


## The tufts on tile (r, c), on the farm (`on_farm`) or in the meadow round it, as MultiMesh buffer data: for
## each, its transform as 3 rows of 4 floats, then its colour.
func _tile_tufts(r: int, c: int, on_farm: bool) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var here := Game.object_at(Game.index_of(r, c)) if on_farm else {}
	var foot := Feet.under(here)
	if on_farm and (Game.plots[Game.index_of(r, c)].get("state", "grass") != "grass"
			or (not foot.has_area() and COVERS_GRASS.has(_kind_at(r, c)))):
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(r, c))
	var thick := clampf(_lush.get_noise_2d(c, r) * 0.5 + 0.5, 0.0, 1.0)
	var worn := shade_at(Vector2(c + 0.5, r + 0.5)).y
	var most := CLUMP_MAX if on_farm else MEADOW_TUFTS_PER_TILE * 2
	var count := int(round(lerpf(0.0, most, pow(thick, 1.6)) * (1.0 - worn * 0.85) * OPEN_TUFTS))
	var y := 0.0 if on_farm else -SLAB
	var hue := rng.randf_range(-1.0, 1.0)
	var spots: Array[Vector2] = []
	for k in count:   # a few, anywhere on the tile
		spots.append(Vector2(c + rng.randf(), r + rng.randf()))
	if on_farm:
		# Thick where a mower misses: along the edge of a plot, a path, a fence or a building next door, and round
		# a tree's foot, so things stand in the grass and not on it.
		var sides := _sides(r, c)
		for side: Vector2i in sides:
			var next: String = _ground_key(sides[side])
			var plot := next == PLOT
			if not plot and not COVERS_GRASS.has(next):
				continue
			if not plot:
				if Feet.under(Game.object_at(Game.index_of(r + side.y, c + side.x))).has_area():
					continue   # (the grass grows on, up to its foot)
			for k in EDGE_TUFTS:
				var along := rng.randf()
				if rng.randf() < EDGE_TUFT_GAPS:
					continue
				# (over a plot's edge the grass hangs a little way in: a ragged lip, not a ruled line; against a
				# building or a fence it stops short)
				var into := rng.randf_range(-EDGE_TUFT_OVER, EDGE_TUFT_IN) if plot else rng.randf_range(0.02, EDGE_TUFT_IN)
				var from := Vector2(c + 0.5, r + 0.5) + Vector2(side) * (0.5 - into)
				spots.append(from + Vector2(side.y, side.x) * (along - 0.5))
		if _kind_at(r, c) == "tree":
			for k in TREE_TUFTS:
				var a := TAU * k / TREE_TUFTS + rng.randf()
				spots.append(Vector2(c + 0.5, r + 0.5) + Vector2(cos(a), sin(a)) * rng.randf_range(0.1, 0.28))
	var by_foot := spots.size()
	if foot.has_area():   # (hard against its foot, so it stands in the grass)
		spots = spots.filter(func(p: Vector2) -> bool: return not foot.has_point(p))
		by_foot = spots.size()
		var round_it := (foot.size.x + foot.size.y) * 2.0
		for k in ceili(round_it * FOOT_TUFTS):
			var p := Feet.on_edge(foot, rng.randf() * round_it, rng.randf_range(0.0, FOOT_TUFT_OUT))
			if int(p.x) == c and int(p.y) == r:
				spots.append(p)
	for k in spots.size():
		var p := spots[k]
		var sc := lerpf(TUFT_LEAST, TUFT_MOST, pow(rng.randf(), TUFT_SKEW)) * lerpf(0.9, 1.1, thick)
		if k >= by_foot:
			sc *= FOOT_TUFT_SIZE
		var b := rng.randf_range(0.94, 1.05)
		out.append_array([sc, 0.0, 0.0, p.x, 0.0, sc, 0.0, y, 0.0, 0.0, sc, p.y,
			b * (1.0 + 0.05 * hue + worn * 0.15), b * (1.0 - worn * 0.05),
			b * (0.94 + 0.06 * thick - worn * 0.2), 1.0])
	return out




## Patches of wild flowers in the meadow and along the farm's edge, a few colours to a patch.
func _scatter_flowers(n: int) -> void:
	_meadow_flowers.clear()
	var rng := RandomNumberGenerator.new()
	var reach := int(TUFT_REACH)
	for r in range(-reach, n + reach):
		for c in range(-reach, n + reach):
			var on_farm := r >= 0 and c >= 0 and r < n and c < n
			if on_farm:
				continue   # (the lawn's own flowers follow each tile: _tile_flowers)
			rng.seed = hash(Vector3i(r, c, 31))
			if rng.randf() > FLOWER_CHANCE:
				continue
			_flower_patch(_meadow_flowers, rng, Vector2(c + rng.randf(), r + rng.randf()), rng.randi_range(3, 7),
				0.14, -SLAB)


## One patch of flowers of a colour round `centre`, added to `into` as [transform, colour] pairs.
static func _flower_patch(into: Array, rng: RandomNumberGenerator, centre: Vector2, count: int, spread: float,
		y: float) -> void:
	var col: Color = FLOWERS[rng.randi() % FLOWERS.size()]
	for k in count:
		var p := centre + Vector2(rng.randfn(0.0, spread), rng.randfn(0.0, spread))
		var s := rng.randf_range(0.8, 1.2)
		into.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), Vector3(p.x, y, p.y)),
			col.lightened(rng.randf_range(0.0, 0.15))])


## The flowers on farm tile (r, c): now and then a small patch of one colour in the lawn (none on a bed, under
## a building, or where the grass is worn thin), kept inside its tile.
func _tile_flowers(r: int, c: int) -> Array:
	var out: Array = []
	if Game.plots[Game.index_of(r, c)].get("state", "grass") != "grass" or COVERS_GRASS.has(_kind_at(r, c)):
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(r, c, 57))
	if rng.randf() > LAWN_FLOWER_CHANCE or shade_at(Vector2(c + 0.5, r + 0.5)).y > LAWN_FLOWER_WEAR:
		return out
	var patch: Array = []
	_flower_patch(patch, rng, Vector2(c + rng.randf_range(0.3, 0.7), r + rng.randf_range(0.3, 0.7)),
		rng.randi_range(3, 6), 0.1, 0.0)
	for pair: Array in patch:
		var at: Vector3 = (pair[0] as Transform3D).origin
		if at.x > c + 0.04 and at.x < c + 0.96 and at.z > r + 0.04 and at.z < r + 0.96:
			out.append(pair)
	return out


## Every flower into the one batch: the meadow's (kept) and the lawn's (tile by tile).
func _lay_flowers() -> void:
	var all: Array = _meadow_flowers.duplicate()
	for i: int in _farm_flowers:
		all.append_array(_farm_flowers[i])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _flower_mesh()
	mm.instance_count = all.size()
	for i in all.size():
		mm.set_instance_transform(i, all[i][0])
		mm.set_instance_custom_data(i, all[i][1])
	_flowers.multimesh = mm


## A wild flower: a stalk with two leaves, and a head of four petals round a centre (the head's vertices
## have alpha 0: the shader colours them with the flower's own colour).
static func _flower_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stalk := Color("#4c7d2a")
	var h := 0.16
	st.set_normal(Vector3.UP)
	for v: Vector3 in [Vector3(-0.008, 0, 0), Vector3(0.008, 0, 0), Vector3(0, h, 0)]:
		st.set_color(stalk)
		st.add_vertex(v)
	for side: float in [-1.0, 1.0]:
		for v: Vector3 in [Vector3(0, 0.03, 0), Vector3(0.045 * side, 0.07, 0.01), Vector3(0, 0.07, 0)]:
			st.set_color(stalk.lightened(0.15))
			st.add_vertex(v)
	for k in 4:
		var a := TAU * k / 4.0
		var out := Vector3(cos(a), 0, sin(a)) * 0.035
		var side := Vector3(-sin(a), 0, cos(a)) * 0.016
		st.set_color(Color(1, 1, 1, 0))
		for v: Vector3 in [Vector3(0, h, 0) - side, Vector3(0, h, 0) + side, Vector3(0, h + 0.012, 0) + out]:
			st.add_vertex(v)
	return st.commit()


## One tuft: five blades fanning out, dark green at the root, light at the tip.
static func _tuft_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# (a card: the shader stands it on its foot, facing the eye)
	for uv: Vector2 in [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(0, 0)]:
		st.set_normal(Vector3.UP)
		st.set_color(Color.WHITE)
		st.set_uv(uv)
		st.add_vertex(Vector3((uv.x - 0.5) * 0.22, (1.0 - uv.y) * 0.2, 0))
	st.index()
	return st.commit()
