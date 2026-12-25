extends Node
## A home, or animals side by side, on a bare farm, drawn as a phone draws them (the Mobile renderer): what the owner is
## shown before a new look is picked, and after it is built (docs/PIPELINE.md). `tools/dev.sh show` runs it:
##   tools/dev.sh show --animals=cow,tiger,penguin        by their file names; put one the owner knows first, for size
##   tools/dev.sh show --home=zoo --level=3               one home, its animals in it
##   tools/dev.sh show --home=polar_lodge --shows=slide,talk --frames=540   a film of it
## More: --close=1.5 (nearer), --shift=x,y (of the screen), --turn=35 (which way the animals face),
## --gap=1.6 (tiles between them), --hour=11, --weather=clear, --quality=high, --seed=5, --only=0,200
## (these frames alone), --out=ci_shots/show.
## An animal here is drawn at its file's own size (data/scale_guide.json has the farm's). One picture takes
## about two minutes on a computer without a graphics card, a film about a second a frame.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const STEP := 1.0 / 30.0
const SETTLE_FRAMES := 40        # drawn before the first picture, so lawn, shades and light have come to rest
const ZOOM_HOME := 2.2
const ZOOM_ANIMALS := 4.0
const LOOK_UP := Vector2(0, -80)  # a home is taller than its plot: the camera looks this far above it
const PER_KIND := 3              # animals of each kind put in a home
const NOT_ALIVE := ["RareSights", "AmbientLife"]   # passers-by, which would fly through the picture
const SHADE_OF_BODY := Vector3(0.8, 1.0, 1.0)      # a standing animal's shade against its box

var _said := {
	"home": "", "level": "1", "animals": "", "shows": "", "frames": "1", "only": "", "close": "1", "shift": "0,0.06",
	"turn": "35", "gap": "1.6", "hour": "11", "weather": "clear", "quality": "high", "seed": "5", "out": "ci_shots/show",
}
var _main: Node


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var part := a.trim_prefix("--").split("=", true, 1)
		if part.size() == 2 and _said.has(part[0]):
			_said[part[0]] = part[1]
		else:
			printerr("SHOW does not know ", a)
	var out := ProjectSettings.globalize_path("res://" + str(_said["out"]))
	DirAccess.make_dir_recursive_absolute(out)
	var level_was := Quality.level()
	Quality.choose(str(_said["quality"]))
	await _open_farm()
	if str(_said["home"]) != "":
		await _show_home(out)
	else:
		await _show_animals(out)
	Quality.choose(level_was)
	printerr("SHOW done")
	get_tree().quit()


## A bare farm: grass, no farmer, no passers-by, the hour and the weather asked for.
func _open_farm() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.first_sitting = false
	Season.set_region("monsoon", false)   # (no winter: the plain look, whatever the month)
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	await get_tree().process_frame
	var local := int(Time.get_unix_time_from_system()) + DayCycle.device_bias_minutes() * 60
	Game.debug_time_offset = posmod(int(float(_said["hour"]) * 3600) - local, 86400)
	Game.weather_override = str(_said["weather"])
	(_main.get("hud") as CanvasLayer).visible = false
	for i in Game.plots.size():
		Game.plots[i] = {"state": "grass"}
		Game.plot_changed.emit(i)
	Game.set_objects([])


func _show_home(out: String) -> void:
	var id := str(_said["home"])
	var mid := int(Game.farm_size / 2.0)
	var inside := {}
	for kind: String in (Game.catalog.get_def(id) as BuildingDef).holds():
		if not Game.catalog.get_def(kind).data.get("limited", false):
			inside[kind] = PER_KIND
	Game.set_objects([{"uid": 900, "id": id, "row": mid - 2, "col": mid - 2, "level": int(_said["level"]),
		"inside": inside, "t": Game.now()}])
	Game.objects_updated()
	await _settle(mid, ZOOM_HOME, LOOK_UP)
	var life: ZooLife = null
	for n in get_tree().root.find_children("*", "BuildingFill", true, false):   # not-ui
		var fill := n as BuildingFill
		life = fill.zoo()
		fill.set_process(false)   # (stepped here instead, a thirtieth of a second a picture)
	if life != null:
		life.step(STEP, false, null)
		life._rng.seed = int(_said["seed"])
		for name: String in str(_said["shows"]).split(",", false):
			life.start(name)
	var only := str(_said["only"]).split(",", false)
	for k in int(_said["frames"]):
		if life != null:
			life.step(STEP, true, null)
		for tw in get_tree().get_processed_tweens():
			tw.custom_step(STEP)
		if only.is_empty() or only.has(str(k)):
			await _picture("%s/%s_%s_%04d.png" % [out, id, _said["level"], k])


func _show_animals(out: String) -> void:
	var names := str(_said["animals"]).split(",", false)
	var mid := Game.farm_size / 2.0
	var gap := float(_said["gap"])
	await _settle(int(mid), ZOOM_ANIMALS, Vector2.ZERO)
	var farm: Node3D = null
	for n in get_tree().root.find_children("*", "Objects3D", true, false):   # not-ui
		farm = n
	for i in names.size():
		var file := "res://art/models/animals/%s.glb" % names[i]
		if farm == null or not ResourceLoader.exists(file):
			printerr("SHOW has no ", file)
			continue
		var model := _as_the_game_does(names[i], file)
		var box := AABB()
		for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			box = mi.get_aabb() if box.size == Vector3.ZERO else box.merge(mi.get_aabb())
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # (the soft shade below, as on most phones)
		var along := (i - (names.size() - 1) / 2.0) * gap / sqrt(2.0)
		var hold := Node3D.new()   # (across the screen is one step up a row and one along a column)
		hold.position = Vector3(mid + along, 0.02, mid - along)
		hold.rotation.y = -PI / 4 + deg_to_rad(float(_said["turn"]))
		hold.add_child(model)
		farm.add_child(hold)
		hold.add_child(GroundShade.under(AABB(box.position * SHADE_OF_BODY, box.size * SHADE_OF_BODY), true))
		printerr("SHOW %s is %.2f long, %.2f tall" % [names[i], box.size.x, box.size.y])
	await _picture("%s/animals.png" % out)


## The file through the game's own registry, so it wears the coat, the eyes and the light it would on the farm: one not
## in the game yet is entered for this picture only.
func _as_the_game_does(name: String, file: String) -> Node3D:
	if AssetRegistry.entry(name).is_empty():
		AssetRegistry.add(name, {"model": file, "budget": "animal"})
	return AssetRegistry.instance(name)


## The camera put over the middle of the farm, everything built and at rest.
func _settle(mid: int, zoom: float, above: Vector2) -> void:
	await Objects3D.until_settled(get_tree())
	var grid: FarmGrid = _main.get("grid")
	(_main.get("camera") as FarmCamera).snap(grid.to_global(grid.center_of(Game.index_of(mid, mid)) + above), zoom)
	for kind: String in NOT_ALIVE:
		for n: Node3D in get_tree().root.find_children("*", kind, true, false):
			n.visible = false
	for n in get_tree().root.find_children("*", "Farmer3D", true, false):   # not-ui
		(n as Node3D).visible = false
	for k in SETTLE_FRAMES:
		if str(_said["weather"]) != "snow":   # (in winter the real calendar's snow would lie on a picture of a clear day)
			for sw: Node in get_tree().root.find_children("*", "SurfaceWeather", true, false):   # not-ui
				(sw as SurfaceWeather).snow = 0.0
			ShaderGlobals.set_value(&"snow_cover", 0.0)
		await RenderingServer.frame_post_draw
	var cam := get_viewport().get_camera_3d()
	var wide := cam.size
	var shift := str(_said["shift"]).split_floats(",")
	RenderingServer.frame_pre_draw.connect(func() -> void:   # (the farm camera sets its size every frame)
		cam.size = wide / float(_said["close"])
		cam.h_offset = shift[0] * wide
		cam.v_offset = shift[1] * wide)


func _picture(path: String) -> void:
	for k in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
