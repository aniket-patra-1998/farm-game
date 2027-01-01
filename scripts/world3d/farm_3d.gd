class_name Farm3D
extends Node3D
## The farm as a real 3D scene: real sunlight and shadows, so buildings, animals and crops stand on the
## ground with weight instead of being pictures laid on pictures. Everything else (the rules, taps, the
## HUD, floating coins, highlights) is unchanged: the 3D camera follows the 2D camera exactly through
## IsoProjection, so the two line up pixel for pixel.
##
## Owns the camera, the sun and moon, the sky light and fog (from the time of day and the weather), the
## ground, the plots, and the things standing on the farm. Turned on by the project setting
## farm/world/use_3d.

# Night is a bright moonlit evening, not dark: the farm stays playable (on a phone outdoors too) while the windows,
# lamps and stars still say it is night.
const FLASH_BRIGHT := 0.55   # a lightning flash brightens the frame this much at full..
const FLASH_AMBIENT := 1.2   # ..and lifts the ambient light this much
const MOON_ENERGY := 0.3      # a deep night (owner's pick B, 19 Nov: night must read as night)
const NIGHT_AMBIENT := 0.25   # (owner's pick B, 19 Nov)
const LEAST_LEAF_CARDS := 0.1   # the smallest share of leaf clumps a quality level may draw (crown3d's LEAST_CARDS)
const NIGHT_BLUE := 0.7       # how far the shade turns moonlit blue at full night
const MOONLIT := Color(0.55, 0.64, 0.92)
## Frames the fog is on (at no density) under the first loading cover: turning fog on makes the GPU build every
## material's fog variant at once, and the A05s froze 2.4 s when the first rain's haze came; built here, unseen.
const FOG_WARM_FRAMES := 4
const SETTING := "farm/world/use_3d"
const SHADOW_DISTANCE := 90.0
const SUN_MAX_ELEVATION := deg_to_rad(58.0)
const SUN_MIN_ELEVATION := deg_to_rad(9.0)
const MOON_ELEVATION := deg_to_rad(40.0)
const FILL_ELEVATION := deg_to_rad(35.0)
const SHOW_LAYER := 20           # the catcher of taps while two homes merge, over the interface (_merging)
const ALL_FILLS := 0.85         # all of them fill this much of the screen, as they go..
const NEW_FILLS := 0.72         # ..and the new home this much, as it comes
const ALL_HEADROOM := 3.0       # tiles of room over them..
const NEW_HEADROOM := 1.6       # ..and over the new home
const LIFT_STEP := 0.003         # ..or the shadows' lift this much (Leaf Fall's gold and rain's blue breathe)
const GRADE_STEP := 0.04         # the colour grade is rebuilt only when its warmth moves this much
const SUN_CAST_MOST := 2.0      # an animal's sun shade is at most this many times its height long (a low sun)
const TONEMAP_WHITE := 6.0   # the brightest light the screen still shows as white (light colours keep their colour)
const SUN_FULL := 1.15          # the sun's energy on a clear day (set_daylight): its shadows at full strength
const FILL_ENERGY := 0.32        # of the sun's: the sky's light into the shade

## Whether its parts are made as it enters the tree; else whoever made it takes the steps itself (FarmMain).
var opens := true
var grid: FarmGrid
var camera_2d: Camera2D

var camera: Camera3D
var taps: TapReactions   # how each kind of thing answers a finger
var lightning: Lightning3D   # a storm's bolts and their flash (WeatherEvents.struck)
var rain_fall: RainFall      # the rain falling in 3D
var sun: DirectionalLight3D
var clock: CropClock
var fill: DirectionalLight3D     # soft sky light from the side away from the sun, so shade keeps its form
var environment: Environment
var ground: Ground3D
var plots: Plots3D
var crops: PaintedCrops
var glints: Glints3D
var objects: Objects3D
var water_mirror: WaterMirror   # the farm above as its still waters show it (WaterMirror)
var outline: Outline3D   # the line of light round the homes that can take what is carried
var trees: TreeLife
var farmer: Farmer3D
var _grade_warmth := -1.0
var _hazed := false               # the easy shaders were last told of a haze (EasyLight.tell_haze)
var _fog_warm := FOG_WARM_FRAMES   # frames of fog still to draw under the cover
var _grade_lift := Vector3.ZERO   # main's night lift for the shadows (folded into the colour grade's dark end)
var _grade_sat := 1.0             # and its saturation and contrast, folded into the environment's
var _grade_contrast := 1.0
var _changed := {}            # plots changed since the last update (index -> true)
var _changed_all := false     # or the whole field
var _whole_step := 0         # which part of the whole field comes next (_update_whole_field)
var _plots_queued := false
var _ambient := 0.0          # the ambient light's own energy this moment (a flash adds to it)
var _told_flash := 0.0   # the flash the easy light was last told of


static func enabled() -> bool:
	return bool(ProjectSettings.get_setting(SETTING, false))


func _ready() -> void:
	if opens:
		for step in steps():
			step.call()


## The world's parts in the order they are made, each a piece of work of its own (FarmMain.steps), once this is in the
## tree.
func steps() -> Array[Callable]:
	return [_add_light, _add_field, _add_objects, _build_objects, _add_farmer, _add_life, _add_weather, _wire]


func _add_light() -> void:
	ShaderGlobals.reset()   # a new farm starts from a calm day; its weather and clock set their own
	camera = Camera3D.new()
	camera.near = 1.0
	camera.far = 400.0
	add_child(camera)
	camera.make_current()
	lightning = Lightning3D.new()
	add_child(lightning)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = SHADOW_DISTANCE
	sun.shadow_blur = 1.0
	# (more of these, and a short thing's shadow was gone and a tall one's began a tile from its foot)
	sun.shadow_bias = 0.022
	sun.shadow_normal_bias = 0.15
	add_child(sun)
	fill = DirectionalLight3D.new()
	fill.shadow_enabled = false
	fill.light_specular = 0.0
	fill.visible = false   # (each shader adds it itself, told by EasyLight.tell: shaders/soft_light.gdshaderinc)
	add_child(fill)
	environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	# No sky reflections: a painted farm, not chrome. (They tinted every white wall blue.)
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_white = TONEMAP_WHITE
	environment.glow_enabled = true
	environment.glow_intensity = 0.25
	environment.glow_bloom = 0.04
	environment.adjustment_enabled = true
	environment.adjustment_contrast = Grade.value("frame_contrast")
	var world_env := WorldEnvironment.new()
	world_env.environment = environment
	add_child(world_env)
	StartMarks.mark("w_env")   # not-ui (the start, finer: the 3D world's light and air)


func _add_field() -> void:
	_apply_quality()
	Quality.notifier.emitted.connect(_apply_quality)
	ground = Ground3D.new()
	add_child(ground)
	StartMarks.mark("w_ground")   # not-ui
	plots = Plots3D.new()
	add_child(plots)
	clock = CropClock.new()   # (the clock everything that grows goes by)
	add_child(clock)
	crops = PaintedCrops.new()
	add_child(crops)
	StartMarks.mark("w_crops")   # not-ui


func _add_objects() -> void:
	glints = Glints3D.new()   # (over ripe plots that hold a find)
	add_child(glints)
	objects = Objects3D.new()
	objects.opens = false   # (its own step: _build_objects)
	objects.life = grid.life if grid != null else null
	if grid != null:
		grid.life.drawn = true   # (each animal thinks as it is posed)
	objects.grid = grid
	if AssetPacks.shared != null:
		# Files that were not in the app are drawn from their own files as they arrive (docs/PACKS.md): once the
		# frame's own building is done (a pack can arrive in the middle of drawing what asked for it), and heard
		# from before the first thing is drawn.
		AssetPacks.shared.arrived.connect(objects.remake, CONNECT_DEFERRED)
	add_child(objects)


func _build_objects() -> void:
	objects.open()
	add_child(LightPools.new())   # (the light fires and lamps throw on the ground at night)
	water_mirror = WaterMirror.new()
	water_mirror.source = camera
	water_mirror.objects = objects
	add_child(water_mirror)
	outline = Outline3D.new()
	add_child(outline)
	StartMarks.mark("w_objects")   # not-ui


func _add_farmer() -> void:
	farmer = Farmer3D.new()
	add_child(farmer)
	add_child(AmbientLife.new())
	trees = TreeLife.new()
	trees.objects = objects
	add_child(trees)
	StartMarks.mark("w_life")   # not-ui


func _add_life() -> void:
	add_child(SleepMarks.new())   # (a "z z z" at every sleeping animal's nose)
	add_child(GopherPops.new())   # (a gopher popped up on a plot, waiting to be caught)
	add_child(RareSights.new())   # (now and then a light over a pond at night, a wild gopher in the grass)
	var perches := Perches.new()  # (birds that come down to sit on fences, scarecrows, statues)
	perches.farm = self
	add_child(perches)
	add_child(Overgrowth.new())   # (a new farm's long grass, until it is brought back)
	var fallen := FallenLeaves.new()   # (autumn's leaves on the grass and the water)
	fallen.life = trees
	add_child(fallen)
	Game.objects_changed.connect(fallen.queue_rebuild)
	Game.plot_changed.connect(fallen.plot_changed)


func _add_weather() -> void:
	var surface := SurfaceWeather.new()
	add_child(surface)
	var fall := SnowFall.new()   # (falling powder snow in 3D, over the camera's view: owner, 14 Dec)
	fall.camera = camera
	add_child(fall)
	rain_fall = RainFall.new()   # (rain falling in 3D, over the camera's view: owner, 15 Dec, the rain sheet's C)
	rain_fall.camera = camera
	add_child(rain_fall)
	var drifts := SnowDrifts.new()   # (winter's powder heaped along the feet of things: owner, 14 Dec)
	drifts.surface = surface
	add_child(drifts)
	Game.objects_changed.connect(drifts.queue_rebuild)
	Game.plot_changed.connect(drifts.plot_changed)
	Game.farm_expanded.connect(drifts.queue_rebuild.unbind(1))   # (bound to the drifts: let go with them)


func _wire() -> void:
	var trails := Trails.new()
	add_child(trails)
	var runs := VehicleRuns.new()
	runs.trails = trails
	add_child(runs)
	trees.passers = func() -> Array[Vector2]:
		var going := runs.places()
		if Game.player.is_walking():
			going.append(Game.player.pos)
		return going
	Game.plot_changed.connect(_plots_changed)
	Game.farm_expanded.connect(func(_n: int) -> void:
		ground.rebuild()
		plots.rebuild())
	Game.objects_changed.connect(objects.queue_sync)
	Game.object_changed.connect(objects.queue_one)   # (one thing changed in place: only it; the ground stays)
	Game.leveled_up.connect(func(_level: int) -> void: objects.queue_sync())   # (the farmhouse may have grown)
	Game.objects_changed.connect(ground.queue_rebuild)  # shade, wear and grass follow what's on the farm
	if grid != null:
		# Taps go to what's drawn under the finger; tapped things react; harvests pop; landings puff.
		grid.picker = func(screen_pos: Vector2) -> int: return objects.pick(camera, screen_pos)
		grid.rust_picker = func(screen_pos: Vector2) -> String: return objects.pick_rust(camera, screen_pos)
		grid.fireworks = objects.fireworks_over
		grid.unveils_in = objects.unveils_in
		grid.ready_things = func() -> int: return objects.ready_shown
		grid.hatcher = func(young: int, grown: int, then: Callable) -> void: objects.hatch(young, grown, then)
		grid.outliner = func(uid: int) -> PackedVector2Array: return objects.outline_of(uid)
		grid.silhouettes = true   # (the homes that fit are lit here: _show_fitting_homes)
		grid.object_poked.connect(_poked)
		taps = TapReactions.new()
		taps.objects = objects
		taps.trees = trees
		taps.sparkle = func(at: Vector3) -> void: grid.world_fx.burst("sparkle", IsoProjection.grid_of(at))
		add_child(taps)
		grid.plot_poked.connect(func(i: int) -> void: taps.rustle(IsoProjection.ground_of(grid.center_of(i))))
		grid.object_fed.connect(_fed)
		grid.plants_popped.connect(crops.pop)
		grid.collected.connect(objects.celebrate)
		grid.collected.connect(trees.harvested)
		objects.landed.connect(_landed)
		Game.starter.brought_back.connect(_brought_back)
		objects.snapped.connect(_snapped)
		objects.transformed.connect(_transformed)
		objects.knocked.connect(_knocked)
		objects.unveiled.connect(_unveiled)
		Game.merging.connect(_merging)


## Something dropped onto the farm: a puff of dust where it touched down, a thud, a jolt in the hand.
func _landed(at: Vector3) -> void:
	grid.world_fx.burst("dust", IsoProjection.grid_of(at))
	Feedback.moment("place")


## Fence, hedge, wall or path pieces joined up: a click, and a tick in the hand.
func _snapped(_at: Vector3, _fresh: bool) -> void:
	Feedback.moment("snap")


## A building was finished or upgraded: dust and sparkles at its feet and a chime (the fanfare comes with its card).
func _transformed(at: Vector3, _grand: bool) -> void:
	for look: String in ["dust", "sparkle"]:
		grid.world_fx.burst(look, IsoProjection.grid_of(at))
	Feedback.moment("building_grew")


## The builders at work on a building (BuildingWorks): a blow of the hammer, and a little dust at its foot.
func _knocked(at: Vector3) -> void:
	grid.world_fx.burst("dust", IsoProjection.grid_of(at))
	Feedback.moment("snap")


## They are done: a cloud over it, that it changes behind, and the chime.
func _unveiled(at: Vector3) -> void:
	grid.world_fx.burst("cloud", IsoProjection.grid_of(at))
	Feedback.moment("building_grew")


## Two full homes become one (HatchShow): the view takes them all in, then goes to the egg with their lights. Nothing
## else on the farm takes a tap while it plays; a tap ends it.
func _merging(into: int, from: Array[int]) -> void:
	var show := objects.merge_show(into, from)
	if show == null:
		return
	var over := CanvasLayer.new()
	over.layer = SHOW_LAYER
	var catcher := Control.new()
	catcher.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	over.add_child(catcher)
	add_child(over)
	Game.cover(catcher, true)
	catcher.gui_input.connect(func(e: InputEvent) -> void:
		if (e is InputEventScreenTouch or e is InputEventMouseButton) and e.is_pressed() and is_instance_valid(show):
			show.skip())
	show.ended.connect(func() -> void:
		Game.cover(catcher, false)
		over.queue_free())
	var view := camera_2d as FarmCamera
	if view == null:
		return
	var near := _box_of(into, NEW_HEADROOM)
	var all := near
	for uid in from:
		all = all.merge(_box_of(uid, ALL_HEADROOM))
	_show_box(view, all, ALL_FILLS, HatchShow.SHRINK.x)
	show.comes_in.connect(func(seconds: float) -> void: _show_box(view, near, NEW_FILLS, seconds))


## The ground of thing `uid` in the 2D farm, with `over` tiles of room over it for what stands there.
func _box_of(uid: int, over: float) -> Rect2:
	var o := Game.object_by_uid(uid)
	if o.is_empty():   # (a home put by in the Barn: its light comes from there)
		o = Game.storage.barn()
	var fp := Game.footprint(str(o["id"]))
	var at := grid.corners_of(int(o["row"]), int(o["col"]), fp.x, fp.y)
	var box := Rect2(at[0] - Vector2(0, FarmGrid.TILE_H * over), Vector2.ZERO)
	for corner in at:
		box = box.expand(corner)
	return Rect2(grid.to_global(box.position), box.size * grid.global_scale)


## Brings the view to `box` (the 2D farm's) in `seconds`, so that it fills this share of the screen.
func _show_box(view: FarmCamera, box: Rect2, fills: float, seconds: float) -> void:
	var room := view.get_viewport_rect().size * fills
	view.glide(box.get_center(), minf(room.x / maxf(box.size.x, 1.0), room.y / maxf(box.size.y, 1.0)), seconds)


## A part of a run-down new farm is back (StarterMends): what came drops in by itself; sparkles over each, one chime.
func _brought_back(_step: int, uids: Array, tiles: Array) -> void:
	for uid: int in uids:
		var o := Game.object_by_uid(uid)
		var fp := Game.footprint(str(o["id"]))
		var middle := Vector3(int(o["col"]) + fp.x / 2.0, 0, int(o["row"]) + fp.y / 2.0)
		grid.world_fx.burst("sparkle", IsoProjection.grid_of(middle))
	for i: int in tiles:
		var middle := Vector3(GameState.col_of(i) + 0.5, 0, GameState.row_of(i) + 0.5)
		grid.world_fx.burst("sparkle", IsoProjection.grid_of(middle))
	if not uids.is_empty() or not tiles.is_empty():
		Feedback.moment("farm_mended")


## Something was tapped: it answers in its own way (TapReactions), and an animal looks round at you. One being
## `gathered`
## from only hops: the rest is its harvest's.
func _poked(uid: int, gathered := false) -> void:
	var o := Game.object_by_uid(uid)
	if gathered or TapReactions.kind_of(o) == "":
		objects.bounce(uid)
	else:
		taps.react(o, IsoProjection.ground_of(grid.last_tap_at))
	objects.splash(uid, IsoProjection.ground_of(grid.last_tap_at))   # (its water, if it has any, splashes)
	var mind := grid.life.mind(uid)
	if mind != null:
		mind.poke()
		grid.life.glance_from(uid)   # (its neighbours glance round at it)


## An animal or a home was fed: the animal, or the home's animals in its yard, eat (owner, 5 Dec).
func _fed(uid: int) -> void:
	var fill := objects.fill_of(uid)
	if fill != null:
		fill.fed()
		return
	var mind := grid.life.mind(uid)
	if mind != null:
		mind.eat()


## Plots changed: only those plots' beds, plants and grass are brought up to date (a farmer's queue or a vehicle
## run changes them one at a time), coalesced to once a frame; `i` -1 means the whole field.
func _plots_changed(i: int) -> void:
	if i < 0:
		_changed_all = true
	elif not _changed_all:
		_changed[i] = true
	if _plots_queued or is_queued_for_deletion():
		return
	_plots_queued = true
	_update_changed_plots.call_deferred()   # (a method, not a lambda: dropped if the farm is freed first)


func _update_changed_plots() -> void:
	_plots_queued = false
	var whole := _changed_all
	var indices: Array = [] if whole else _changed.keys()
	_changed.clear()
	_changed_all = false
	var pt := PerfReadout.start()   # (each timed apart: a harvest or an hour gone redraws much of the field at once)
	plots.update(indices)
	PerfReadout.stop("plots_update", pt)
	if whole and is_inside_tree():   # (the whole field told: beds, crops, lawn a frame each, not one long frame)
		_whole_step = 0
		if not get_tree().process_frame.is_connected(_update_whole_field):
			get_tree().process_frame.connect(_update_whole_field, CONNECT_ONE_SHOT)
		return
	_update_crops(indices)
	ground.update_tiles(indices)


## The rest of a whole field told, a part a frame (1 its crops, 2 its lawn); told again meanwhile, from the first.
func _update_whole_field() -> void:
	_whole_step += 1
	if _whole_step > 1:
		ground.update_tiles([])
		return
	_update_crops([])
	if is_inside_tree():
		get_tree().process_frame.connect(_update_whole_field, CONNECT_ONE_SHOT)


func _update_crops(indices: Array) -> void:
	var pt := PerfReadout.start()
	crops.update(indices)
	PerfReadout.stop("crops_update", pt)
	pt = PerfReadout.start()
	glints.update(indices)
	PerfReadout.stop("glints_update", pt)


## How dark it is (0 day, 1 night): the camera looks at the pools of light windows and lamps throw only when
## they are lit, so by day they are not drawn at all (ModelKit.NIGHT_LAYER).
func set_night(dark: float) -> void:
	var lit := ModelKit.pools_show(dark)
	if camera.cull_mask & ModelKit.NIGHT_LAYER != (ModelKit.NIGHT_LAYER if lit else 0):
		camera.cull_mask = (camera.cull_mask | ModelKit.NIGHT_LAYER) if lit else (camera.cull_mask & ~ModelKit.NIGHT_LAYER)


## The graphics quality in use, on this farm's sun, glow, resolution, detail and animals (Quality).
func _apply_quality() -> void:
	Quality.apply(sun, environment, get_viewport())
	Animal3D.min_stride = int(Quality.value("pose_every"))
	HairSwing.on = bool(Quality.value("hair_swing"))
	EasyLight.use(bool(Quality.value("easy_light")))
	Animal3D.in_water = bool(Quality.value("water_mirror"))
	apply_quality_finish()


## Tells every shader whether the shared finish has its brushy patches (Quality `finish_grain`), whether snow lies
## in patches (Quality `snow_patches`), what share of leaf clumps and grass tufts is drawn (Quality `leaf_cards`,
## `grass_tufts`) and whether the lawn has its grain (Quality `ground_grain`).
static func apply_quality_finish() -> void:
	ShaderGlobals.set_value(&"finish_grain", 1.0 if bool(Quality.value("finish_grain")) else 0.0)
	ShaderGlobals.set_value(&"snow_patches", 1.0 if bool(Quality.value("snow_patches")) else 0.0)
	ShaderGlobals.set_value(&"leaf_cards", clampf(float(Quality.value("leaf_cards")), LEAST_LEAF_CARDS, 1.0))
	ShaderGlobals.set_value(&"grass_tufts", clampf(float(Quality.value("grass_tufts")), 0.0, 1.0))
	ShaderGlobals.set_value(&"ground_grain", 1.0 if bool(Quality.value("ground_grain")) else 0.0)


func _process(_delta: float) -> void:
	var pt := PerfReadout.start()
	_process_timed(_delta)
	PerfReadout.stop("world_3d", pt)


func _process_timed(_delta: float) -> void:
	EasyLight.tick(_delta)
	if grid == null or camera_2d == null:
		return
	var centre := grid.to_local(camera_2d.get_screen_center_position())
	IsoProjection.aim(camera, centre, camera_2d.zoom.x, get_viewport().get_visible_rect().size.y)
	_show_fitting_homes()
	if _hazed and not EasyLight.on:   # (another level: the engine's fog is back)
		_hazed = false
		EasyLight.clear_haze()
	if EasyLight.on:   # (it draws the haze itself: the engine's fog never comes on, nor is it readied)
		_show_haze()
	elif _fog_warm > 0 and LoadingCover.covering > 0:
		environment.fog_enabled = true   # (drawn with fog these frames, whatever the weather says)
		_fog_warm -= 1
		if _fog_warm == 0:
			environment.fog_enabled = environment.fog_density > 0.0
	elif _fog_warm > 0 and LoadingCover.covering == 0 and Engine.get_process_frames() > FOG_WARM_FRAMES * 4:
		_fog_warm = 0   # (no cover came: nothing to warm under)
	if environment.fog_enabled:
		_fit_fog()
	# A lightning flash lights the whole frame for a moment (Lightning3D.flash).
	environment.adjustment_brightness = 1.0 + lightning.flash * FLASH_BRIGHT
	if _ambient > 0.0:   # (once the day's light is set)
		environment.ambient_light_energy = _ambient + lightning.flash * FLASH_AMBIENT
		if lightning.flash != _told_flash:
			_told_flash = lightning.flash
			EasyLight.tell_sky(environment.ambient_light_color, environment.ambient_light_energy)


## The homes that can take what is carried (FarmGrid.fitting_homes: HousingSystem's verdicts) get a line of light
## round their own shapes (Outline3D), the one under the finger a little more; none when nothing is carried.
func _show_fitting_homes() -> void:
	var models := {}
	for uid in grid.fitting_homes():
		var model := objects.model_of(uid)
		if model != null:
			models[uid] = model
	var hot := Rect2()
	var under := int(grid.placing.get("home", -1)) if not models.is_empty() else -1
	if models.has(under):
		var to_view := grid.get_global_transform_with_canvas()
		var full := get_viewport().get_visible_rect().size
		for at in objects.outline_of(under):
			var seen := (to_view * at) / full
			hot = Rect2(seen, Vector2.ZERO) if hot == Rect2() else hot.expand(seen)
	outline.show_round(models, objects.yarded, camera, hot)


## The fog begins past the farm's far corner as the camera sees it, and thickens over the land beyond.
func fog_reach() -> Vector2:
	var rules := WeatherEvents.data("fog")
	var n := float(Game.farm_size)
	var ahead := -camera.global_transform.basis.z
	var middle := (Vector3(n / 2.0, 0.0, n / 2.0) - camera.global_position).dot(ahead)
	var begin := middle + n * 0.7071 * float(rules.get("begin", 1.0))
	return Vector2(begin, begin + n * float(rules.get("span", 1.6)))


func _fit_fog() -> void:
	var reach := fog_reach()
	environment.fog_depth_begin = reach.x
	environment.fog_depth_end = reach.y


## The haze of the low level: the easy shaders are told of it, and the engine's fog is off.
func _show_haze() -> void:
	_fog_warm = 0
	environment.fog_enabled = false
	if environment.fog_density <= 0.0 and not _hazed:
		return
	_hazed = environment.fog_density > 0.0   # (told once more as it clears)
	_fit_fog()
	EasyLight.tell_haze(environment)


## Main's screen grade (saturation, contrast, a cool lift in the shadows at night) done here, in the 3D frame's own
## adjustments, instead of in a second full-screen pass that copies the screen (one pass, not two).
func set_screen_grade(saturation: float, contrast: float, lift: Vector3) -> void:
	_grade_sat = saturation
	_grade_contrast = contrast
	if lift.distance_to(_grade_lift) > LIFT_STEP or (lift == Vector3.ZERO and _grade_lift != Vector3.ZERO):
		_grade_lift = lift
		_grade_warmth = -1.0   # (the grade's lookup is rebuilt with the new lift)


## The colour grade: shadows a touch cool and highlights warm, the way a late-afternoon photograph looks.
## `warmth` 0..1. It is a small lookup texture, rebuilt only when the warmth has moved enough to be seen.
func _set_grade(warmth: float) -> void:
	if absf(warmth - _grade_warmth) < GRADE_STEP:
		return
	_grade_warmth = warmth
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([
		Color(_grade_lift.x, _grade_lift.y, 0.02 + _grade_lift.z + Grade.value("shadow_cool") * warmth),
		Color(0.5 + Grade.value("warm_mids") * warmth, 0.5, 0.5 - 1.5 * Grade.value("warm_mids") * warmth),
		Color(1.0, 1.0 - 0.02 * warmth, 1.0 - Grade.value("warm_highlights") * warmth)])
	var tex := GradientTexture1D.new()
	tex.gradient = g
	tex.width = 32
	environment.adjustment_color_correction = tex


## The light that falls on level ground now, as the renderer adds it up (linear): the sun, the fill and the sky.
func _on_level_ground() -> Vector3:
	var out := Vector3.ZERO
	for lit: DirectionalLight3D in [sun, fill]:
		var c := lit.light_color.srgb_to_linear() * lit.light_energy * maxf(lit.global_transform.basis.z.y, 0.0)
		out += Vector3(c.r, c.g, c.b)
	var air := environment.ambient_light_color.srgb_to_linear() * environment.ambient_light_energy
	return out + Vector3(air.r, air.g, air.b)


## The light for this moment: called by main every frame with the hour and the weather.
func set_daylight(hour: float, weather: Dictionary) -> void:
	var look := DayCycle.sample(hour)
	var dark: float = look["dark"]
	var dim := float(weather.get("dim", 0.0))
	var cover := float(weather.get("cover", 0.0))
	var s := DayCycle.sun_progress(hour)
	var light_col: Color = look["light"]
	if s >= 0.0:
		var elevation := lerpf(SUN_MIN_ELEVATION, SUN_MAX_ELEVATION, sin(s * PI))
		_aim_light(s * PI, elevation)
		sun.light_color = light_col.lerp(Color(1.0, 0.82, 0.62), pow(1.0 - sin(s * PI), 3.0) * 0.6)
		sun.light_energy = (SUN_FULL - 0.85 * cover) * (1.0 - dim) * (1.0 - dark)
		sun.shadow_opacity = clampf(1.0 - cover * 0.9, 0.15, 1.0)
		ContactShades.sun_light = sun.shadow_opacity * clampf(sun.light_energy / SUN_FULL, 0.0, 1.0)
	else:
		# Moonlight: faint and blue, from high behind the farm.
		var m := maxf(DayCycle.moon_progress(hour), 0.0)
		_aim_light(m * PI, MOON_ELEVATION)
		sun.light_color = Color(0.62, 0.72, 1.0)
		sun.light_energy = MOON_ENERGY * (1.0 - cover * 0.7)
		sun.shadow_opacity = 0.5
		ContactShades.sun_light = 0.0   # (the moon's shadows are faint: the contact patch holds animals down)
	var top: Color = look["top"]
	var horizon: Color = look["horizon"]
	# The fill comes from opposite the sun, sky-coloured, so the shaded side of a building or a cow is
	# lit softly from the other way (form, not flat grey), as the open sky lights it.
	var arc := (s if s >= 0.0 else maxf(DayCycle.moon_progress(hour), 0.0)) * PI
	_aim(fill, arc + PI, FILL_ELEVATION)
	fill.light_color = Color(0.78, 0.86, 1.0).lerp(top, 0.3)
	fill.light_energy = sun.light_energy * FILL_ENERGY + 0.05 * (1.0 - dark)
	environment.background_color = horizon
	# Shade is lit by the sky, but mostly warm-neutral bounce light off the grass and earth.
	environment.ambient_light_color = Color(0.86, 0.88, 0.84).lerp(top, 0.25).lerp(Color(0.75, 0.78, 0.82), cover * 0.5)
	environment.ambient_light_color = environment.ambient_light_color.lerp(MOONLIT, dark * NIGHT_BLUE)
	environment.ambient_light_energy = lerpf(0.4, NIGHT_AMBIENT, dark) * (1.0 - dim * 0.4)
	water_mirror.set_sky(top, horizon, cover, sun.global_transform.basis.z, _on_level_ground())
	var frame_sat := lerpf(Grade.value("frame_day_saturation"), Grade.value("frame_night_saturation"), dark)
	environment.adjustment_saturation = frame_sat * (1.0 - float(weather.get("desat", 0.0))) * _grade_sat
	environment.adjustment_contrast = Grade.value("frame_contrast") * _grade_contrast
	var low_sun := pow(1.0 - sin(maxf(s, 0.0) * PI), 3.0) if s >= 0.0 else 0.0
	var warmth := clampf(Grade.value("base_warmth") + low_sun * Grade.value("low_sun_warmth"), 0.0, 1.0)
	_set_grade(warmth * (1.0 - cover * 0.6) * (1.0 - dark))
	# Fog that begins past the farm (data/weather.json fog; `_fit_fog` each frame): the farm stays clear, the
	# meadow and woods fade into haze, and a thin mist lies on the ground.
	var fog := float(weather.get("fog", 0.0))
	var rules := WeatherEvents.data("fog")
	environment.fog_enabled = (fog > 0.01 or _fog_warm > 0) and not EasyLight.on   # (on under the first cover)
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_light_color = horizon.lerp(Color(0.85, 0.88, 0.9), 0.6)
	environment.fog_density = fog * float(rules.get("most", 0.85))
	environment.fog_height = float(rules.get("height", 0.6))
	environment.fog_height_density = fog * float(rules.get("height_density", 0.0))
	_ambient = environment.ambient_light_energy
	EasyLight.tell(sun, fill, environment.ambient_light_color, _ambient)
	trees.winds = [ground, crops]
	trees.leaf_fall = float(weather.get("leaves", 0.0))
	trees.calm = float(weather.get("wind", 0.6))   # (it hands the wind on, with its gusts on top)


## Points the light from a spot on the sky: `arc` 0 is to the right of the screen, PI/2 behind the farm,
## PI to the left; so the morning sun throws shadows left, noon toward you, evening right.
func _aim_light(arc: float, elevation: float) -> void:
	_aim(sun, arc, elevation)
	# (the way its shadows fall, for the animals' sun shades where they cast no real one: ContactShades)
	var flat := Vector3(1, 0, -1).normalized() * cos(arc) + Vector3(-1, 0, -1).normalized() * sin(arc)
	ContactShades.sun_cast = -flat * minf(1.0 / tan(maxf(elevation, SUN_MIN_ELEVATION)), SUN_CAST_MOST)


func _aim(light: DirectionalLight3D, arc: float, elevation: float) -> void:
	var right := Vector3(1, 0, -1).normalized()
	var back := Vector3(-1, 0, -1).normalized()
	var flat := right * cos(arc) + back * sin(arc)
	var from := flat * cos(elevation) + Vector3.UP * sin(elevation)
	var centre := Vector3(Game.farm_size / 2.0, 0.0, Game.farm_size / 2.0)
	light.look_at_from_position(centre + from * 50.0, centre, Vector3.UP if absf(from.y) < 0.99 else Vector3.BACK)
