extends Node
## Borders and entrances as players build them: the check every piece that joins a run goes through before it
## ships (docs/ASSETS.md, "Standing together"). For every thing a run reaches up to (data/linking.json `meets`:
## an arch) and every run that meets it (a fence, a hedge, a wall), one picture of a real farm at noon: a ring of
## the run with the thing standing in two of its sides, turned in one and not in the other, and the thing alone
## beside it. Read from the catalog and the linking data: a new arch, or a new kind of run, is in the pictures
## without a word here.
## Writes <thing>_in_<run>.png into --out=<dir> (default ci_shots/borders). --ids=<a,b> takes only those things;
## --zoom=<z> (default 1.8).
##   xvfb-run godot --rendering-method gl_compatibility --path . res://tools/border_shot.tscn -- --out=/tmp/b
## Look for: the run and the thing reading as one piece cut in two (the same thickness, paints and height where
## they meet, no gap and no step), both turns lit alike, and the thing standing well alone at the picture's side.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const NOON := 12.5
const RING := 2          # a ring's sides stand this far from its middle (a ring is five tiles a side)
const ALONE := 5         # tiles right of the ring's middle where the thing stands by itself
const FRAMES := 50       # drawn before the picture is taken


func _ready() -> void:
	var out := "res://ci_shots/borders"
	var only := PackedStringArray()
	var zoom := 1.8
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		if a.begins_with("--ids="):
			only = a.substr(6).split(",", false)
		if a.begins_with("--zoom="):
			zoom = float(a.substr(7))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var main: Node = MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var local_now := int(Time.get_unix_time_from_system()) + DayCycle.device_bias_minutes() * 60
	Game.debug_time_offset = posmod(int(NOON * 3600) - local_now, 86400)
	Game.weather_override = "clear"   # not-ui (a weather's name)
	(main.get("hud") as CanvasLayer).visible = false
	for id: String in Game.item_order:
		var shape := str(Game.item_data(id).get("shape", ""))
		if not Linking.is_met(shape) or not (only.is_empty() or only.has(id)):
			continue
		for run in _runs_meeting(shape):
			_lay_out(id, run)
			await get_tree().process_frame
			await Objects3D.until_settled(get_tree())
			var grid: FarmGrid = main.get("grid")
			var mid := int(Game.farm_size / 2)
			(main.get("camera") as FarmCamera).snap(grid.to_global(grid.center_of(Game.index_of(mid, mid + 1))), zoom)
			for k in FRAMES:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_in_%s.png" % [out, id, run])
			print("border_shot: %s in %s" % [id, run])
	get_tree().quit()


## The first piece in the catalog of every run that reaches up to `shape`.
func _runs_meeting(shape: String) -> Array[String]:
	var found := {}
	for id: String in Game.item_order:
		var group := Game.links.group_of(id)
		if group != "" and Linking.meets(group, shape) and not found.has(group):
			found[group] = id
	var out: Array[String] = []
	out.assign(found.values())
	return out


## An empty farm with a ring of `run` round its middle, `thing` in the ring's near side (turned) and right side
## (not turned), and one `thing` standing alone beside it.
func _lay_out(thing: String, run: String) -> void:
	Game.set_objects([])
	for i in Game.plots.size():
		Game.plots[i] = {"state": "grass"}
	var mid := int(Game.farm_size / 2)
	for k in range(-RING, RING + 1):
		_put(thing if k == 0 else run, mid + RING, mid + k, k == 0)
		_put(run, mid - RING, mid + k)
	for k in range(-RING + 1, RING):
		_put(run, mid + k, mid - RING)
		_put(thing if k == 0 else run, mid + k, mid + RING)
	_put(thing, mid, mid + ALONE)
	Game.objects_updated()


func _put(id: String, row: int, col: int, turned := false) -> void:
	if not Game.in_farm(row, col):
		return
	Game.add_object({"uid": 9500 + Game.objects.size(), "id": id, "row": row, "col": col, "t": Game.now(),
		"turn": 1 if turned else 0})
