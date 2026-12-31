extends Node
## Renders screenshots of every building, at small and full size, for checking the art.
## CI runs it with a real renderer: xvfb-run godot --rendering-method gl_compatibility res://tests/shots.tscn
## Images land in ci_shots/ next to the project. Your real save is never touched.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const DECOR_CLOSE := 1.8   # the close-up of the decorations by the fountain: the camera's zoom

var _main: Node


func _ready() -> void:
	Season.active = false   # (the same in any month)
	Game.saving_enabled = false
	Game.reset_game()
	# A clean field, so every piece can be seen.
	Game.objects.clear()
	for i in Game.plots.size():
		Game.plots[i] = {"state": "grass"}
	# Midday, so the colours show without night tint.
	var t := Game.now()
	Game.debug_time_offset = (12 * 3600 - t % 86400 + 86400) % 86400
	Game.farm_size = 24
	Game.xp = Game.xp_for_level(20)
	var old := Game.now() - 3 * 86400
	_put("chicken_coop", 13, 0, 1, {"chicken": 8})
	_put("cow_shed", 13, 4, 1, {"cow": 5})
	_put("horse_stable", 13, 9, 1, {"horse": 4})
	_put("nursery_barn", 13, 14, 1, {"calf": 2})
	_put("beehive", 13, 19, 1, {"bee": 10}, {"queen": true})
	_put("pig_pen", 13, 21, 1, {"pig": 4})
	_put("chicken_coop", 18, 0, 3, {"chicken": 60})
	_put("cow_shed", 18, 4, 3, {"cow": 40})
	_put("horse_stable", 18, 9, 5, {"horse": 40})
	_put("nursery_barn", 18, 14, 3, {"calf": 20})
	_put("beehive", 18, 19, 1, {"bee": 200}, {"queen": true})
	_put("orchard", 8, 12, 1, {"apple_tree": 3})
	_put("orchard", 8, 18, 3, {"cherry_tree": 9})
	_put("garage", 2, 13, 1, {"tractor": 1})
	_put("tractor", 3, 17, 1, {})
	_put("harvester", 3, 18, 1, {})
	_put("seeder", 4, 17, 1, {})
	_put("combine", 4, 18, 1, {})
	_put("combine", 5, 17, 1, {}, {"construction": {}})
	_put("duck_pond", 2, 0, 1, {"duck": 8})
	_put("sheep_pen", 2, 3, 1, {"sheep": 10})
	_put("goat_pen", 2, 6, 1, {"goat": 6})
	_put("rabbit_hutch", 2, 9, 1, {"rabbit": 3})
	var decor := ["hay_bale", "haystack", "scarecrow", "flower_bed", "pink_flamingo", "bench", "pine_tree", "water_trough",
		"bonfire", "wheelbarrow", "oak_tree", "birdhouse", "stone_wall", "birdbath", "picnic_table", "water_well",
		"garden_gnome", "lamp_post", "maple_tree", "sundial", "arbor", "wooden_bridge", "willow_tree", "hedge",
		"wooden_fence", "white_picket_fence", "dirt_path", "brick_path", "stone_path", "mastery_sign"]
	for k in decor.size():
		_put(decor[k], 6 + int(k / 6.0), k % 6, 1, {}, {"crop": "wheat"} if decor[k] == "mastery_sign" else {})
	_put("small_pond", 6, 7, 1, {})
	_put("fountain", 9, 7, 1, {})
	_put("gazebo", 6, 9, 1, {})
	_put("log_cabin", 9, 9, 1, {})
	for o in Game.objects:
		o["t"] = old
	Game.rebuild_occupancy()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	Game.objects_changed.emit()
	Game.farm_expanded.emit(Game.farm_size)
	await Objects3D.until_settled(get_tree())
	await _frames(10)
	var dir := ProjectSettings.globalize_path("res://ci_shots")
	DirAccess.make_dir_recursive_absolute(dir)
	_shot(dir + "/farm.png")
	# Close-ups of each row of buildings.
	var grid: FarmGrid = _main.get("grid")
	var cam: Camera2D = _main.get("camera")
	var spots := [[3, 4, "homes"], [7, 2, "decor_left"], [8, 8, "decor_right"], [3, 16, "vehicles"],
		[8, 16, "orchards"], [13, 2, "small_left"], [13, 13, "small_mid"], [13, 21, "small_right"],
		[18, 2, "big_left"], [18, 13, "big_mid"], [18, 21, "big_right"]]
	for spot in spots:
		(cam as FarmCamera).snap(grid.to_global(grid.center_of(Game.index_of(int(spot[0]) + 1, int(spot[1])))), 0.9)
		await _frames(4)
		_shot(dir + "/%s.png" % spot[2])
	# The fountain's running water, the gazebo and the sundial by it, close (decor-rebuild, 13 Dec).
	(cam as FarmCamera).snap(grid.to_global(grid.center_of(Game.index_of(9, 8))), DECOR_CLOSE)
	await _frames(4)
	_shot(dir + "/decor_close.png")
	# Dragging a cow: the Dairy Farms light up (the full one amber), the one under the finger brightest.
	(cam as FarmCamera).snap(grid.to_global(grid.center_of(Game.index_of(16, 5))), 0.6)
	grid.start_placing("cow")
	grid.placing["row"] = 18
	grid.placing["col"] = 5
	grid.placement.call("_hover_home", Vector2i(13, 5))
	await _frames(6)
	_shot(dir + "/homes_highlight.png")
	grid.cancel_placing()
	# Crafting buildings at 1, 3 and 5 stars, and the newer animals, on a fresh field.
	Game.objects.clear()
	_put("bakery", 2, 1, 1, {}, {"slots": []})
	_put("winery", 2, 6, 3, {}, {"slots": []})
	_put("spa", 2, 11, 5, {}, {"slots": []})
	var bakery_uid := int(Game.objects[0]["uid"])
	Game.objects[0]["slots"] = [{"r": "pumpkin_bread", "done": Game.now() + 7200}]
	var animals := ["brown_cow", "pink_cow", "jersey_cow", "longhorn", "hereford_cow", "gelbvieh_cow",
		"galician_blond_cow",
		"red_cow", "belted_cow", "hereford_calf", "pink_calf", "gray_horse", "black_pony", "mustang", "gray_foal",
		"black_sheep", "mouflon_sheep", "saddleback_pig", "boer_goat", "arapawa_goat", "ugly_duckling", "swan",
		"belted_duck", "baby_turkey", "wild_turkey", "cornish_chicken", "turtle"]
	for k in animals.size():
		_put(animals[k], 8 + 2 * int(k / 9.0), 1 + 2 * (k % 9), 1, {})
	for o in Game.objects:
		if not Game.crafting.is_crafting(o):
			o["t"] = Game.now()
	Game.rebuild_occupancy()
	Game.objects_changed.emit()
	(cam as FarmCamera).snap(grid.to_global(grid.center_of(Game.index_of(8, 9))), 0.62)
	await _frames(6)
	_shot(dir + "/crafting_and_animals.png")
	# The same farm a moment later, so the animals are caught mid-stride.
	await _frames(40)
	_shot(dir + "/animals_moving.png")
	# How long a frame's game logic and drawing take with these animals walking about (printed for the log).
	var process_ms := 0.0
	for k in 120:
		await RenderingServer.frame_post_draw
		process_ms += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	print("PERF animals=%d process_ms_avg=%.2f" % [Game.objects.size(), process_ms / 120.0])
	# Where it goes: the same farm with the animals' minds timed, and with the object layer off.
	var objects_layer: Node = grid.get("pieces")
	var behaviour_us := 0
	for k in 30:
		var t1 := Time.get_ticks_usec()
		for v in (objects_layer.get("pieces") as Dictionary).values():
			var fp := v as FarmPiece
			if fp.animal != null:
				fp.animal.update(1.0 / 60.0)  # the same minds FarmLife updates
		behaviour_us += Time.get_ticks_usec() - t1
	print("PERF behaviour_all_us=%.1f" % (behaviour_us / 30.0))
	objects_layer.process_mode = Node.PROCESS_MODE_DISABLED
	process_ms = 0.0
	for k in 60:
		await RenderingServer.frame_post_draw
		process_ms += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	print("PERF without_object_layer_process_ms_avg=%.2f" % (process_ms / 60.0))
	objects_layer.process_mode = Node.PROCESS_MODE_INHERIT
	# The Bakery's panel, mid-game.
	Game.crafting.bushels = {"pumpkins": 6, "wheat": 9, "strawberries": 2, "carrots": 3}
	Game.crafting.goods = {"pumpkin_bread": 2, "spicy_muffins": 1}
	Game.crafting.crafted = {"pumpkin_bread": 16, "spicy_muffins": 6}
	Game.objects[0]["level"] = 2
	(_main.get("hud") as FarmHud).open_full_panel(bakery_uid)   # (its full panel; a tap opens its sheet)
	await _frames(6)
	_shot(dir + "/crafting_panel.png")
	var hud: FarmHud = _main.get("hud")
	# The Market's animal shelf (cards with pictures made from the models) and Settings (the graphics level).
	await _frames(20)
	hud.side.more.open()
	await _frames(20)
	_shot(dir + "/main_screen.png")
	hud.side.more.shut()
	hud.show_market_for("animal")
	await _frames(90)   # (pictures are made a few a frame: two renders each, then developed)
	_shot(dir + "/market_animals.png")
	hud.show_market_for("building")
	await _frames(90)
	_shot(dir + "/market_buildings.png")
	hud.stall().close()
	hud.show_settings()
	await _frames(4)
	_shot(dir + "/settings_panel.png")
	hud.book.close_panel()
	# A building's own panel: picture, state, Move/Turn/Sell.
	for o in Game.objects:
		if Game.is_home(o) and not Game.under_construction(o):
			hud.show_building(int(o["uid"]))
			break
	await _frames(20)
	_shot(dir + "/building_panel.png")
	hud.book.close_panel()
	# Times of day and weather, on a farm of crops (using whatever finished art is in art/final).
	Game.objects.clear()
	var art_crops := [
		"strawberries",
		"raspberries",
		"blueberries",
		"cranberries",
		"blackberries",
		"elderberries",
		"wheat",
		"corn"
	]
	var plots: Array[int] = []
	for r in range(3, 13):
		for c in range(3, 13):
			var i := Game.index_of(r, c)
			Game.plots[i] = {"state": "planted", "crop": art_crops[(r + c) % art_crops.size()], "planted_at": 0}
			plots.append(i)
	_put("farmhouse", 3, 14, 1, {})
	_put("lamp_post", 8, 14, 1, {})
	_put("bonfire", 10, 15, 1, {})
	_put("bakery", 12, 14, 1, {}, {"slots": []})
	_put("cow", 13, 4, 1, {})
	_put("sheep", 13, 7, 1, {})
	Game.rebuild_occupancy()
	(cam as FarmCamera).snap(grid.to_global(grid.center_of(Game.index_of(8, 10))), 0.75)
	var scenes := [["noon_clear", 12.5, "clear"], ["partly_cloudy", 11.0, "partly_cloudy"],
		["golden_hour", 18.3, "clear"], ["night", 22.0, "clear"], ["rain", 14.0, "rain"], ["storm", 16.0, "storm"],
		["fog", 6.8, "fog"], ["snow", 13.0, "snow"]]
	(_main.get("hud") as FarmHud).visible = false   # (the Market or a card stood over every one of these: 23 Dec)
	for scene in scenes:
		var wall := int(Time.get_unix_time_from_system())
		Game.debug_time_offset = (int(float(scene[1]) * 3600) - wall % 86400 + 86400) % 86400
		Game.weather_override = scene[2]
		for k in plots.size():
			var crop: Dictionary = Game.crops[Game.plots[plots[k]]["crop"]]
			var grow := int(crop["grow_seconds"])
			var stage: float = [0.2, 0.6, 1.05, 3.0][k % 4] # planted, growing, ripe, withered
			Game.plots[plots[k]]["planted_at"] = Game.now() - int(grow * stage) - (
				Game.field.ripe_window(crop) if stage > 2.0 else 0
			)
		Game.objects_changed.emit()
		Game.plot_changed.emit(-1)
		await _frames(30)
		_shot(dir + "/time_%s.png" % scene[0])
	await _shots_low(dir)
	(_main.get("hud") as FarmHud).visible = true
	Game.weather_override = ""
	# A brand-new farm, framed the way a new player first sees it.
	Game.debug_time_offset = (int(12.0 * 3600) - int(Time.get_unix_time_from_system()) % 86400 + 86400) % 86400
	Game.reset_game()
	Game.objects_changed.emit()
	Game.plot_changed.emit(-1)
	Game.farm_expanded.emit(Game.farm_size)
	await _frames(20)
	_shot(dir + "/start.png")
	await _shots_3d(dir)
	print("Screenshots saved to " + dir)
	Sound.silence()
	await _frames(5)
	get_tree().quit()


## The same farm on the low graphics level, which draws its trees, light and haze its own way (EasyLight,
## CrownPictures): by day, in fog and at night.
func _shots_low(dir: String) -> void:
	var was := Quality.level()
	Quality.use("low")
	Quality.notifier.emitted.emit()
	for scene: Array in [["noon", 12.5, "clear"], ["fog", 6.8, "fog"], ["night", 22.0, "clear"]]:
		var wall := int(Time.get_unix_time_from_system())
		Game.debug_time_offset = (int(float(scene[1]) * 3600) - wall % 86400 + 86400) % 86400
		Game.weather_override = scene[2]
		await _frames(30)
		await Objects3D.until_settled(get_tree(), 300)
		_shot(dir + "/low_%s.png" % scene[0])
	Quality.use(was)
	Quality.notifier.emitted.emit()
	await _frames(10)


func _put(id: String, row: int, col: int, level: int, inside: Dictionary, extra := {}) -> void:
	var o := {"uid": Game.next_uid, "id": id, "row": row, "col": col, "t": Game.now(), "level": level, "inside": inside}
	o.merge(extra)
	Game.next_uid += 1
	Game.objects.append(o)


func _frames(n: int) -> void:
	for k in n:
		await RenderingServer.frame_post_draw


func _shot(path: String) -> void:
	get_viewport().get_texture().get_image().save_png(path)


## The same farm drawn in 3D (project setting farm/world/use_3d): a mixed farm at noon and at golden hour,
## a close-up of the buildings, and a brand-new farm.
func _shots_3d(dir: String) -> void:
	_main.queue_free()
	await _frames(2)
	ProjectSettings.set_setting(Farm3D.SETTING, true)
	Game.reset_game()
	# Noon, so the crops planted below are at the stages they're planted at when the close-ups are taken.
	Game.debug_time_offset = (int(12.5 * 3600) - int(Time.get_unix_time_from_system()) % 86400 + 86400) % 86400
	Game.farm_size = 24
	Game.xp = Game.xp_for_level(30)
	Game.objects.clear()
	for i in Game.plots.size():
		Game.plots[i] = {"state": "grass"}
	_put("chicken_coop", 2, 2, 1, {"chicken": 8})
	_put("cow_shed", 2, 7, 1, {"cow": 5})
	_put("horse_stable", 2, 13, 1, {"horse": 4})
	_put("barn", 2, 19, 1, {})
	_put("pig_pen", 8, 2, 1, {"pig": 4})
	_put("nursery_barn", 8, 7, 1, {"calf": 2})
	_put("beehive", 8, 13, 1, {"bee": 10})
	_put("duck_pond", 8, 17, 1, {"duck": 4})
	_put("bakery", 14, 2, 1, {}, {"slots": []})
	_put("winery", 14, 7, 1, {}, {"slots": []})
	_put("garage", 14, 12, 1, {})
	_put("orchard", 13, 20, 1, {"apple_tree": 3})
	_put("horse_stable", 18, 2, 1, {}, {"construction": {}})
	_put("garden_shed", 18, 8, 1, {})
	var loose: Array[String] = ["cow", "horse", "sheep", "pig", "goat", "calf", "foal", "chicken", "turkey",
		"duck", "brown_cow", "rabbit", "donkey", "lamb", "goose", "piglet"]
	for k in loose.size():
		_put(loose[k], 11 + int(k / 8.0), 2 + (k % 8) * 2, 1, {})
	# Every decoration along the back of the farm, and the vehicles.
	var decor: Array[String] = ["mailbox", "farm_stand", "dirt_path", "brick_path", "stone_path", "wooden_fence",
		"white_picket_fence", "hedge", "stone_wall", "hay_bale", "haystack", "scarecrow", "water_trough", "bonfire",
		"wheelbarrow", "water_well", "flower_bed", "pink_flamingo", "bench", "birdhouse", "birdbath",
		"picnic_table", "garden_gnome", "lamp_post"]
	for k in decor.size():
		_put(decor[k], 0, k, 1, {})
	_put("sundial", 1, 0, 1, {})
	_put("arbor", 1, 1, 1, {})
	_put("wooden_bridge", 1, 2, 1, {})
	_put("pine_tree", 1, 3, 1, {})
	_put("oak_tree", 1, 4, 1, {})
	_put("maple_tree", 1, 5, 1, {})
	_put("willow_tree", 1, 6, 1, {})
	_put("mastery_sign", 1, 7, 1, {}, {"crop": "wheat"})
	_put("perfect_bunch", 1, 8, 1, {}, {"flower": "red_tulips"})
	_put("small_pond", 20, 7, 1, {})
	_put("fountain", 20, 9, 1, {})
	_put("gazebo", 22, 7, 1, {})
	_put("log_cabin", 21, 12, 1, {})
	_put("farmhouse", 21, 16, 1, {})
	_put("tractor", 13, 15, 1, {})
	_put("harvester", 13, 16, 1, {})
	_put("seeder", 14, 15, 1, {})
	_put("combine", 14, 16, 1, {})
	_put("combine", 13, 17, 1, {}, {"construction": {}})
	var fruit_trees: Array[String] = ["apple_tree", "cherry_tree", "lemon_tree"]
	for k in 6:
		_put(fruit_trees[k % 3], 22 + int(k / 3.0), 2 + 2 * (k % 3), 1, {})
	# A field of every plant shape at every stage: seeds, sprouting, young, ripe, withered, plowed.
	var shapes: Array[String] = ["wheat", "corn", "strawberries", "tomatoes", "pumpkins", "carrots", "cabbage",
		"sunflowers", "lavender", "cotton"]
	var stages: Array[float] = [0.1, 0.3, 0.7, 1.05, 3.0, -1.0]
	for k in shapes.size():
		for s in stages.size():
			var i := Game.index_of(17 + s, 12 + k)
			if stages[s] < 0.0:
				Game.plots[i] = {"state": "plowed"}
				continue
			var grow := int(Game.crops[shapes[k]]["grow_seconds"])
			Game.plots[i] = {"state": "planted", "crop": shapes[k], "planted_at": Game.now() - int(grow * stages[s])
				- (Game.field.ripe_window(Game.crops[shapes[k]]) if stages[s] > 2.0 else 0)}
	# Homes most of the way to ready, so what they make has piled up by their doors.
	for o in Game.objects:
		if Game.is_home(o) and not Game.under_construction(o):
			o["t"] = Game.now() - int(Game.cycle_of(o) * 0.8)
	Game.rebuild_occupancy()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	Game.objects_changed.emit()
	Game.plot_changed.emit(-1)
	Game.farm_expanded.emit(Game.farm_size)
	await Objects3D.until_settled(get_tree())
	for scene in [["noon", 12.5, "clear"], ["golden_hour", 17.9, "clear"], ["night", 22.5, "clear"]]:
		var wall := int(Time.get_unix_time_from_system())
		Game.debug_time_offset = (int(float(scene[1]) * 3600) - wall % 86400 + 86400) % 86400
		Game.weather_override = scene[2]
		await _frames(20)
		_shot(dir + "/world3d_%s.png" % scene[0])
	var grid: FarmGrid = _main.get("grid")
	var cam: FarmCamera = _main.get("camera")
	Game.debug_time_offset = (int(12.5 * 3600) - int(Time.get_unix_time_from_system()) % 86400 + 86400) % 86400
	cam.snap(grid.to_global(grid.center_of(Game.index_of(6, 8))), 1.1)
	await _frames(12)
	_shot(dir + "/world3d_closeup.png")
	# The animals out on the farm, close up, then again a moment later, mid-stride.
	cam.snap(grid.to_global(grid.center_of(Game.index_of(12, 7))), 1.5)
	await _frames(30)
	_shot(dir + "/world3d_animals.png")
	await _frames(45)
	_shot(dir + "/world3d_animals_later.png")
	cam.snap(grid.to_global(grid.center_of(Game.index_of(19, 16))), 1.7)
	await _frames(12)
	_shot(dir + "/world3d_crops.png")
	cam.snap(grid.to_global(grid.center_of(Game.index_of(1, 6))), 1.7)
	await _frames(12)
	_shot(dir + "/world3d_decor_left.png")
	cam.snap(grid.to_global(grid.center_of(Game.index_of(1, 18))), 1.7)
	await _frames(12)
	_shot(dir + "/world3d_decor_right.png")
	cam.snap(grid.to_global(grid.center_of(Game.index_of(14, 16))), 2.4)
	await _frames(12)
	_shot(dir + "/world3d_vehicles.png")
	cam.snap(grid.to_global(grid.center_of(Game.index_of(21, 11))), 1.3)
	await _frames(12)
	_shot(dir + "/world3d_homes.png")
	# Autumn: the trees turned, leaves under them and coming down (Leaf Fall).
	var seasons := Season.active
	Season.active = true
	Season.held = "Autumn"
	Autumn.forget()
	Game.weather_override = "leaf_fall"
	cam.snap(grid.to_global(grid.center_of(Game.index_of(10, 10))), 1.0)
	await _frames(60)
	_shot(dir + "/world3d_autumn.png")
	Season.held = ""
	Season.active = seasons
	Autumn.forget()
	Game.weather_override = "clear"
	await _shots_progress(dir, cam, grid)
	await _shots_new_farm(dir, cam, grid)
	Game.weather_override = ""
	ProjectSettings.set_setting(Farm3D.SETTING, false)


## Buildings going up and growing: a horse stable at every stage of construction, then the buildings with
## sizes at each size, smallest to biggest.
func _shots_progress(dir: String, cam: FarmCamera, grid: FarmGrid) -> void:
	Game.objects.clear()
	for i in Game.plots.size():
		Game.plots[i] = {"state": "grass"}
	var need: Dictionary = Game.item_data("horse_stable")["build_materials"]
	var stages: Array[float] = [0.0, 0.2, 0.35, 0.55, 0.7, 0.85, 0.95]
	for k in stages.size():
		var have := {}
		for m in need:
			have[m] = int(round(int(need[m]) * stages[k]))
		_put("horse_stable", 1 + 4 * (k / 4), 1 + 5 * (k % 4), 1, {}, {"construction": have})
	# [id, level, row, col]
	var sized: Array = [["chicken_coop", 1, 10, 0], ["chicken_coop", 2, 10, 4], ["chicken_coop", 3, 10, 8],
		["bakery", 1, 10, 12], ["bakery", 3, 10, 16], ["bakery", 5, 10, 20],
		["cow_shed", 1, 14, 0], ["cow_shed", 2, 14, 5], ["cow_shed", 3, 14, 10], ["orchard", 2, 14, 15],
		["orchard", 3, 14, 19], ["horse_stable", 1, 18, 0], ["horse_stable", 2, 18, 4], ["horse_stable", 3, 18, 8],
		["horse_stable", 4, 18, 12], ["horse_stable", 5, 18, 16]]
	for b: Array in sized:
		_put(b[0], b[2], b[3], b[1], {})
	Game.rebuild_occupancy()
	Game.objects_changed.emit()
	await _frames(10)
	cam.snap(grid.to_global(grid.center_of(Game.index_of(4, 10))), 1.15)
	await _frames(12)
	_shot(dir + "/world3d_sites.png")
	cam.snap(grid.to_global(grid.center_of(Game.index_of(13, 11))), 1.0)
	await _frames(12)
	_shot(dir + "/world3d_sizes.png")
	cam.snap(grid.to_global(grid.center_of(Game.index_of(19, 10))), 1.15)
	await _frames(12)
	_shot(dir + "/world3d_sizes_big.png")
	# The showcase farm (debug builds): everything, laid out.
	Game.open_showcase()
	await Objects3D.until_settled(get_tree())
	await _frames(12)
	cam.snap(grid.to_global(grid.center_of(Game.index_of(15, 15))), 0.55)
	await _frames(12)
	_shot(dir + "/showcase_all.png")
	cam.snap(grid.to_global(grid.center_of(Game.index_of(4, 8))), 1.0)
	await _frames(12)
	_shot(dir + "/showcase_buildings.png")   # (ready buildings wear their golden sparkle)
	var barn := Game.storage.barn()
	if not barn.is_empty():
		barn["broken"] = true   # the starter Barn as it is before it is repaired
		Game.objects_updated()
		cam.snap(grid.to_global(grid.center_of(Game.index_of(int(barn["row"]) + 1, int(barn["col"]) + 1))), 1.8)
		await _frames(12)
		_shot(dir + "/showcase_barn_broken.png")
		barn.erase("broken")
		Game.objects_updated()
	cam.snap(grid.to_global(grid.center_of(Game.index_of(20, 12))), 1.0)
	await _frames(12)
	_shot(dir + "/showcase_trees_animals.png")
	cam.snap(grid.to_global(grid.center_of(Game.index_of(27, 14))), 1.0)
	await _frames(12)
	_shot(dir + "/showcase_crops.png")
	# A home's Breed tab: each parent's card wears its coat (HudBreeding, the coat sticker shader).
	var hud: FarmHud = _main.get("hud")
	var pens := Game.objects.filter(func(o: Dictionary) -> bool: return Game.breeding.stalls(o) > 0)
	if not pens.is_empty():
		hud.show_building(int(pens[0]["uid"]))
		await _frames(2)
		var specs: Array = hud.sheet._specs
		for k in specs.size():
			if str(specs[k][0]) == "SHEET_TAB_BREED":
				hud.sheet._tabs.pick(k)
		await _frames(60)   # (the item pictures are drawn a few a frame)
		_shot(dir + "/showcase_breeding.png")
		hud.close_panels()


## A new farm: run down as it opens, and brought back (StarterMends). The last of the farm's pictures: it starts anew.
func _shots_new_farm(dir: String, cam: FarmCamera, grid: FarmGrid) -> void:
	for whole: bool in [false, true]:
		Game.starter_scenery = true
		Game.reset_game()
		Game.starter_scenery = false
		if whole:
			Game.starter.step_done("welcome", StarterFarm.mends().size() - 1)
		cam.snap(grid.to_global(grid.center_of(Game.index_of(6, 6))), 1.3)
		await _frames(60)
		_shot(dir + "/world3d_new_farm_%s.png" % ("whole" if whole else "run_down"))
