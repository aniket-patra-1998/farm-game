extends Node
## Before and after: fixed views of the showcase farm, for comparing one change at a time. Writes nine pictures
## (all, buildings, trees_animals, crops, fences, orchard, orchard_far, garden, garage, barn_broken, home_panel,
## breed_panel, orders_panel, crafting_panel, seeds_panel, collections_panel, ribbons_panel,
## inbox_panel, goals_panel: the goal sheet on Today, goals_story: on Story) into the folder given
## by --out=<dir> (default ci_shots/look).
## --hour=<h> shows another local hour than noon (6 dawn, 18.5 dusk, 22 night).
## --weather=<state> holds the weather (clear, rain, storm...) so two hours differ only by the day's light.
## --season=<Season> holds a season (Spring, Summer, Monsoon, Autumn, Winter) whatever the date.
## --views=<a,b,...> takes only the named pictures (views and panels alike), e.g. --views=all,trees_animals.
## Panels also: pass_panel (Goals' Farm Pass), rewards_panel (the Hub's Rewards), login_panel (the daily login).
## --bare takes the farm views without the interface over them.
## Needs a renderer:
##   xvfb-run godot --rendering-method gl_compatibility --path . res://tools/look_shot.tscn -- --out=/tmp/before
## tools/look_compare.py joins two such folders side by side.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const VIEWS := [["all", 15, 15, 0.55], ["buildings", 4, 8, 1.0], ["trees_animals", 20, 12, 1.0], ["crops", 27, 14, 1.3]]
const NOON := 12.5
const SETTLE_SECONDS := 300.0   # how long a held weather has lasted when the pictures are taken


var _extra := []   # views asked for with --view


func _ready() -> void:
	var out := "res://ci_shots/look"
	var level := ""
	var hour := NOON
	var weather := ""
	var only := PackedStringArray()   # the pictures to take (empty: every one)
	var bare := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--hour="):   # the local hour to show (default noon), e.g. 6 dawn, 18.5 dusk, 22 night
			hour = float(a.substr(7))
		elif a.begins_with("--weather="):   # hold a weather state, e.g. clear (default: the real weather)
			weather = a.substr(10)
		elif a.begins_with("--season="):   # e.g. Autumn: its trees, its light, its lying snow
			Season.active = true
			Season.held = a.substr(9)
		elif a.begins_with("--views="):   # only these pictures, e.g. all,buildings,seeds_panel
			only = a.substr(8).split(",", false)
		elif a == "--bare":   # the farm views without the interface over them (cards, the guide, the bars)
			bare = true
		elif a.begins_with("--quality="):   # low, mid or high (default: this computer's choice)
			level = a.substr(10)
		elif a.begins_with("--view="):   # one more view, name:row:col:zoom (e.g. a close-up of animals)
			var v := a.substr(7).split(":")
			if v.size() == 4:
				_extra.append([v[0], float(v[1]), float(v[2]), float(v[3])])
				only.append(v[0])
	var was_level := Quality.level()
	if level != "":
		Quality.choose(level)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	Game.saving_enabled = false
	Game.reset_game()
	ProjectSettings.set_setting(Farm3D.SETTING, true)
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	Game.open_showcase()
	# (after the showcase is built: building it starts a fresh farm, which clears the clock offset)
	var local_now := int(Time.get_unix_time_from_system()) + DayCycle.device_bias_minutes() * 60
	Game.debug_time_offset = posmod(int(hour * 3600) - local_now, 86400)
	Game.weather_override = weather
	if weather != "":   # (a held weather has settled: snow lies and rain has wet everything, as after minutes)
		for sw: Node in get_tree().root.find_children("*", "SurfaceWeather", true, false):   # not-ui
			(sw as SurfaceWeather).advance(Game.weather(), SETTLE_SECONDS)
	Game.goals.showcase()   # (the new hour may be a new day: today's jobs again, one done)
	await Objects3D.until_settled(get_tree())
	for k in 12:
		await RenderingServer.frame_post_draw
	var cam: FarmCamera = main.get("camera")
	var grid: FarmGrid = main.get("grid")
	var views: Array = VIEWS.duplicate()
	views.append_array(_extra)
	var run := _centre_of(func(o: Dictionary) -> bool: return ShowcaseFarm.RUN_IDS.has(str(o["id"])))
	if run.x >= 0:
		views.append(["fences", run.x, run.y, 1.4])
	var orchard := _centre_of(func(o: Dictionary) -> bool: return str(o["id"]) == "orchard")
	if orchard.x >= 0:
		views.append(["orchard", orchard.x, orchard.y, 1.5])
		views.append(["orchard_far", orchard.x, orchard.y, 0.3])   # far out: its trees as they are up close
	var garden := _centre_of(func(o: Dictionary) -> bool: return str(o["id"]) == "bloom_garden")
	if garden.x >= 0:
		views.append(["garden", garden.x, garden.y, 1.5])
	var garage := _centre_of(func(o: Dictionary) -> bool: return str(o["id"]) == "garage")
	if garage.x >= 0:
		views.append(["garage", garage.x, garage.y, 1.8])
	var barn := Game.storage.barn()
	if not barn.is_empty():
		views.append(["barn_broken", int(barn["row"]) + 1, int(barn["col"]) + 1, 1.8])
	views = views.filter(func(v: Array) -> bool: return only.is_empty() or only.has(str(v[0])))
	(main.get("hud") as FarmHud).visible = not bare
	for v: Array in views:
		if str(v[0]) == "barn_broken":   # the starter Barn as it is before it is repaired
			barn["broken"] = true
			Game.objects_updated()
		cam.snap(grid.to_global(grid.center_of(Game.index_of(int(v[1]), int(v[2])))), float(v[3]))
		for k in 16:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(out + "/" + str(v[0]) + ".png"))
	if not barn.is_empty():
		barn.erase("broken")   # (the showcase's Barn is repaired; the shot only borrowed the broken look)
	(main.get("hud") as FarmHud).visible = true
	# Panels: the fullest home, and a crafting building.
	var hud := main.get("hud") as FarmHud
	var homes := Game.objects.filter(func(o: Dictionary) -> bool: return Game.is_home(o))
	homes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["inside"].size() > b["inside"].size())
	var crafting := Game.objects.filter(func(o: Dictionary) -> bool: return str(o["id"]) == "bakery")
	var barns := [barn] if not barn.is_empty() else []
	for p: Array in [["home_panel", homes], ["crafting_panel", crafting], ["barn_panel", barns]]:
		if (p[1] as Array).is_empty() or not (only.is_empty() or only.has(str(p[0]))):
			continue
		hud.show_building(int(p[1][0]["uid"]))
		for k in 60:   # (the item pictures are drawn a few a frame)
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(out + "/" + str(p[0]) + ".png"))
		hud.book.close_panel()
	var pens := Game.objects.filter(func(o: Dictionary) -> bool: return Game.breeding.stalls(o) > 0)
	pens.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:   # (one with a stall at work first: more to see)
		return not Game.breeding.stall(a, 0).is_empty() and Game.breeding.stall(b, 0).is_empty())
	if not pens.is_empty() and (only.is_empty() or only.has("breed_panel")):   # (a home's Breed tab: HudBreeding)
		hud.show_building(int(pens[0]["uid"]))
		await RenderingServer.frame_post_draw
		var specs: Array = hud.sheet._specs
		for k in specs.size():
			if str(specs[k][0]) == "SHEET_TAB_BREED":
				hud.sheet._tabs.pick(k)
		for k in 60:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(out + "/breed_panel.png"))
		hud.close_panels()
	for p: Array in [["seeds_panel", hud.show_seeds], ["market_panel", hud.show_market], ["orders_panel", hud.show_orders],
			["collections_panel", hud.show_collections],
			["ribbons_panel", hud.show_ribbons], ["inbox_panel", hud.show_inbox],
			["quests_panel", func() -> void: hud.show_quests()],
			["pass_panel", func() -> void: PassPage.open(hud)],
			["rewards_panel", func() -> void: hud.hub.open("rewards")],
			["login_panel", func() -> void: hud.login.view()]]:
		if not (only.is_empty() or only.has(str(p[0]))):
			continue
		(p[1] as Callable).call()
		for k in 90:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(out + "/" + str(p[0]) + ".png"))
		hud.book.close_panel()
		hud.close_panels()
		if hud.login.is_open():
			hud.login.back()
		if hud.stall_up():   # (the Market is not the book: left open it covered every later picture)
			hud.stall().close()
			for k in 20:
				await RenderingServer.frame_post_draw
	if level != "":
		Quality.choose(was_level)
	get_tree().quit()


## (row, col) in the middle of the showcase's objects that `wanted` picks, or (-1, -1) if there are none.
func _centre_of(wanted: Callable) -> Vector2i:
	var rows := 0
	var cols := 0
	var n := 0
	for o in Game.objects:
		if wanted.call(o):
			rows += int(o["row"])
			cols += int(o["col"])
			n += 1
	return Vector2i(rows / n, cols / n) if n > 0 else Vector2i(-1, -1)
