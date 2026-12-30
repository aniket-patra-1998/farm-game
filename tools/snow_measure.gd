extends Node
## Holds the snow to what the owner approved, with a real renderer (CI's Screenshots job; `tools/dev.sh shot
## tools/snow_measure.tscn`). On a starter farm brought back whole, by night and by day, with no flakes falling:
##  - how much white the lying snow adds to the ground on the farm and on the land around it (each held to
##    tests/snow_refs.json within TOLERANCE, the land around never above the farm): the owner, 15 Dec, no snow on
##    the ground, only on the trees and buildings (14 Dec: about 30%); and before that the picked look drifted unseen;
##  - static: the camera moved a third of a pixel, zoomed out, changes the snowy ground no more than STATIC_MOST
##    times what it changes the same ground bare (the powder flickered as grey static on phones, 14 Dec).
## The farm stands still while it is pictured: a gust, a cloud's shadow or the woods swaying between the bare picture
## and the snowy one read as snow (main failed twice on 23 Dec with the snow as it was), and so did the last hour's
## light.
## `-- --update` writes the refs from what it sees: only after the owner approves a new look.
## Prints "SNOW OK" or "SNOW FAIL <why>" and quits 0 or 1.

const REFS := "res://tests/snow_refs.json"
const COVER := 0.2           # the snow lying, as mid-winter
const TOLERANCE := 0.25      # the white added may differ from its ref by this share
const STATIC_MOST := 1.6     # snowy ground's change under a third-of-a-pixel move, against bare ground's
const NUDGE_PX := 0.33
const STEP_PX := 6           # pixels between the points measured
const HOURS := {"night": 22.0, "day": 13.0}
const ZOOM := 0.8
const FAR_ZOOM := 0.42
const SETTLES := 3.0         # seconds the light takes to come round to a new hour, and more

var _cam: FarmCamera
var _grid: FarmGrid


func _ready() -> void:
	Game.saving_enabled = false
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	Game.reset_game()
	# (Snow lies on trees and buildings, and a run-down new farm has few: measured with everything brought back.)
	Game.starter.step_done(str(StarterFarm.data()["chain"]), StarterFarm.mends().size() - 1)
	Game.clear_until = 0
	Game.weather_override = "clear"   # (no flakes: only the snow that lies is measured)
	Game.farm_opened.emit()
	await Objects3D.until_settled(get_tree())
	(main.get("hud") as FarmHud).visible = false
	_cam = main.get("camera")
	_grid = main.get("grid")
	var seen := {}
	var fails: Array[String] = []
	for hour: String in HOURS:
		var local_now := int(Time.get_unix_time_from_system()) + DayCycle.device_bias_minutes() * 60
		Game.debug_time_offset = posmod(int(float(HOURS[hour]) * 3600) - local_now, 86400)
		_aim(ZOOM)
		Engine.time_scale = 1.0
		await get_tree().create_timer(SETTLES).timeout
		Engine.time_scale = 0.0   # (the shaders' clock too)
		var bare := await _shot(0.0)
		var snowy := await _shot(COVER)
		var added := _added(bare, snowy)
		seen[hour + "_farm"] = added[0]
		seen[hour + "_around"] = added[1]
		if added[1] > added[0] + 0.5:
			fails.append("%s: the land around (%.1f) has more snow than the farm (%.1f)" % [hour, added[1], added[0]])
	_aim(FAR_ZOOM)
	var still := []
	for cover: float in [0.0, COVER]:
		var a := await _shot(cover)
		_cam.position.x += NUDGE_PX / _cam.zoom.x   # (the farm's camera is in its grid's pixels)
		var b := await _shot(cover)
		_cam.position.x -= NUDGE_PX / _cam.zoom.x
		still.append(_moved(a, b))
	var static_ratio: float = still[1] / maxf(still[0], 0.001)
	seen["static_ratio"] = static_ratio
	if static_ratio > STATIC_MOST:
		fails.append("static: snowy ground changes %.2f times as much as bare ground under a small move" % static_ratio)
	if OS.get_cmdline_user_args().has("--update"):
		var f := FileAccess.open(REFS, FileAccess.WRITE)
		f.store_string(JSON.stringify(seen, "  ", true) + "\n")
		print("SNOW refs written: ", seen)
	else:
		var refs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(REFS)) if FileAccess.file_exists(REFS) else {}
		for k: String in seen:
			if k == "static_ratio" or not refs.has(k):
				continue
			var want := float(refs[k])
			if absf(float(seen[k]) - want) > want * TOLERANCE + 0.5:
				fails.append("%s: %.1f, approved %.1f" % [k, seen[k], want])
	print("SNOW seen ", seen)
	print("SNOW OK" if fails.is_empty() else "SNOW FAIL " + "; ".join(fails))
	Engine.time_scale = 1.0
	get_tree().quit(0 if fails.is_empty() else 1)


func _aim(zoom: float) -> void:
	_cam.snap(_grid.to_global(_grid.center_of(Game.index_of(Game.farm_size / 2, Game.farm_size / 2))), zoom)


## A picture with `cover` of snow lying (held still: nothing eases it).
func _shot(cover: float) -> Image:
	for sw: Node in get_tree().root.find_children("*", "SurfaceWeather", true, false):
		(sw as SurfaceWeather).advance(Game.weather(), 1.0)
		(sw as SurfaceWeather).snow = cover
		(sw as SurfaceWeather).set_process(false)
	ShaderGlobals.set_value(&"snow_cover", cover)
	for k in 6:
		await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


## Where the ground point under screen point `px` is: 1 on the farm, 0 around it, -1 not ground (sky, off the map).
func _where(px: Vector2) -> int:
	var eye := get_viewport().get_camera_3d()
	var from := eye.project_ray_origin(px)
	var dir := eye.project_ray_normal(px)
	if absf(dir.y) < 0.001:
		return -1
	var hit := from + dir * (-from.y / dir.y)
	var n := float(Game.farm_size)
	var on := hit.x >= 0.0 and hit.z >= 0.0 and hit.x <= n and hit.z <= n
	var far := hit.x < -3.0 or hit.z < -3.0 or hit.x > n + 3.0 or hit.z > n + 3.0   # (past the edge's fade)
	return 1 if on else (0 if far else -1)


## The mean brightness the snow adds (0..255) to the ground on the farm and around it: [farm, around].
func _added(bare: Image, snowy: Image) -> Array[float]:
	var sum := [0.0, 0.0]
	var n := [0, 0]
	for y in range(0, bare.get_height(), STEP_PX):
		for x in range(0, bare.get_width(), STEP_PX):
			var w := _where(Vector2(x, y))
			if w < 0:
				continue
			var d := snowy.get_pixel(x, y).get_luminance() - bare.get_pixel(x, y).get_luminance()
			sum[1 - w] += maxf(d, 0.0) * 255.0
			n[1 - w] += 1
	return [sum[0] / maxf(n[0], 1), sum[1] / maxf(n[1], 1)] as Array[float]


## How much the farm's ground changed between two pictures (mean brightness difference, 0..255).
func _moved(a: Image, b: Image) -> float:
	var sum := 0.0
	var n := 0
	for y in range(0, a.get_height(), STEP_PX):
		for x in range(0, a.get_width(), STEP_PX):
			if _where(Vector2(x, y)) != 1:
				continue
			sum += absf(a.get_pixel(x, y).get_luminance() - b.get_pixel(x, y).get_luminance()) * 255.0
			n += 1
	return sum / maxf(n, 1)
