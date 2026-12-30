extends TestSuite
## The world around the farm: day and night, weather, and touch input on the real scene.

## The farm grid and the main scene (camera), in the order Godot delivers input to them.
var _input_targets: Array = []


func test_33_day_and_night_follow_the_clock() -> void:
	_eq(DayCycle.darkness(12.0), 0.0, "noon is full daylight")
	_eq(DayCycle.darkness(0.0), 1.0, "midnight is full night")
	_eq(DayCycle.darkness(23.0), 1.0, "11 pm is night")
	var dawn := DayCycle.darkness(DayCycle.SUNRISE)
	_check(dawn > 0.0 and dawn < 1.0, "sunrise is part-way (got %.2f)" % dawn)
	_eq(DayCycle.phase_name(12.0), "midday", "noon label")
	_eq(DayCycle.phase_name(2.0), "night", "2 am label")
	_eq(DayCycle.phase_name(6.0), "dawn", "6 am label")
	_check(DayCycle.sun_progress(12.0) > 0.0 and DayCycle.sun_progress(12.0) < 1.0, "sun is up at noon")
	_eq(DayCycle.sun_progress(23.0), -1.0, "sun is down at night")
	_check(DayCycle.moon_progress(23.0) >= 0.0, "moon is up at night")
	_eq(DayCycle.moon_progress(12.0), -1.0, "moon is down at noon")






func test_34_day_colours_change_smoothly_and_wrap_at_midnight() -> void:
	var before := DayCycle.sample(23.99)
	var after := DayCycle.sample(0.0)
	_check((before["top"] as Color).is_equal_approx(after["top"]), "sky matches across midnight")
	# No jumps: a minute apart the light changes by only a little, all day long.
	var worst := 0.0
	for m in range(0, 24 * 60, 5):
		var a: Color = DayCycle.sample(m / 60.0)["light"]
		var b: Color = DayCycle.sample((m + 1) / 60.0)["light"]
		worst = maxf(worst, absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b))
	_check(worst < 0.05, "light never jumps between minutes (worst %.3f)" % worst)
	var noon: Color = DayCycle.sample(12.0)["light"]
	var night: Color = DayCycle.sample(1.0)["light"]
	_check(noon.get_luminance() > night.get_luminance() + 0.2, "noon is clearly brighter than night")






func test_35_local_time_and_clock_text() -> void:
	_eq(DayCycle.local_hour(0, 0), 0.0, "unix 0 is midnight UTC")
	_eq(DayCycle.local_hour(0, 330), 5.5, "India is 5 h 30 m ahead")
	_eq(DayCycle.local_hour(3600, -300), 20.0, "behind UTC wraps to the previous evening")
	_eq(DayCycle.clock_text(19.7), "7:42 pm", "evening clock")
	_eq(DayCycle.clock_text(0.25), "12:15 am", "just after midnight")
	_eq(DayCycle.clock_text(12.0), "12:00 pm", "noon")






func test_36_the_whole_game_scene_loads() -> void:
	# Catches broken scripts anywhere in the game, not just the rules.
	var packed := MAIN_SCENE
	_check(packed != null, "main scene loads")
	if packed == null:
		return
	var main := packed.instantiate()
	_check(main != null, "main scene instantiates")
	if main == null:
		return
	add_child(main)
	_check(main.get("grid") != null, "farm grid created")
	_check(main.get("hud") != null, "HUD created")
	_check(main.get("sky") != null, "sky created")
	await get_tree().process_frame  # let the layout's queued (deferred) work run before the scene goes
	main.free() # free now, so the next test doesn't share the screen with this one







## Hands a touch straight to the farm and camera handlers. (Faking touches through the
## OS layer on a screenless test machine adds emulated mouse moves a phone never sends.)
func _touch(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = pos
	ev.pressed = pressed
	for t in _input_targets:
		t._unhandled_input(ev)
	await get_tree().process_frame






func _drag(pos: Vector2, relative: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = 0
	ev.position = pos
	ev.relative = relative
	for t in _input_targets:
		t._unhandled_input(ev)
	await get_tree().process_frame






func _screen_pos(grid: FarmGrid, i: int) -> Vector2:
	return get_viewport().get_canvas_transform() * grid.to_global(grid.center_of(i))






## Needs real frames for input to arrive: the runner awaits it.
func test_37_tap_farms_swipe_farms_and_hand_drag_moves_the_view() -> void:
	Game.player.guide_skipped = true   # (the guided start frames its steps: these taps measure the view as it is)
	var main = MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	var cam: Camera2D = main.get("camera")
	var grid: FarmGrid = main.get("grid")
	_input_targets = [grid, main] # children get input before their parent
	cam.force_update_scroll()
	var view := get_viewport().get_visible_rect().size

	# Select is in hand at first; with Plow chosen, a tap on grass plows it.
	_eq(grid.tool, "hand", "the game opens on Select")
	grid.set_tool("plow", "")
	var i := Game.index_of(11, 11)
	_eq(Game.field.phase(i), GameState.Phase.GRASS, "tile starts as grass")
	var tap_at := _screen_pos(grid, i)
	_check(grid.on_farm_area(tap_at), "the tile is on screen (view %s, tile at %s)" % [str(view), str(tap_at)])
	await _touch(tap_at, true)
	await _touch(tap_at, false)
	Game.player.advance(60.0)  # the farmer walks over and does it
	_eq(Game.field.phase(i), GameState.Phase.PLOWED, "a tap plows")

	# With the Hand tool, a drag moves the view and leaves the plot under the finger alone.
	grid.tool = "hand"
	main.call("_zoom_at", view / 2.0, 2.0)
	await get_tree().process_frame
	cam.force_update_scroll()
	var start := view / 2.0
	var under := grid.index_at(grid.to_local(get_viewport().get_canvas_transform().affine_inverse() * start))
	var before_plot: Dictionary = Game.plots[under].duplicate() if under >= 0 else {}
	var objects_before := Game.objects.size()
	var cam_before := cam.position
	await _touch(start, true)
	for k in range(1, 11):
		await _drag(start + Vector2(20 * k, 0), Vector2(20, 0))
	await _touch(start + Vector2(200, 0), false)
	if under >= 0:
		_eq(Game.plots[under], before_plot, "the plot under the drag is unchanged")
	_eq(Game.objects.size(), objects_before, "nothing placed or removed by a drag")
	_check(not cam.position.is_equal_approx(cam_before), "the drag moved the view")

	# A tiny wobble while tapping still counts as a tap.
	grid.tool = "plow"
	var k2 := Game.index_of(11, 10)
	cam.position = cam_before
	main.call("_fit_camera")
	await get_tree().process_frame
	cam.force_update_scroll()
	var wobble_at := _screen_pos(grid, k2)
	await _touch(wobble_at, true)
	await _drag(wobble_at + Vector2(4, 3), Vector2(4, 3))
	await _touch(wobble_at + Vector2(4, 3), false)
	Game.player.advance(60.0)  # the farmer walks over and does it
	_eq(Game.field.phase(k2), GameState.Phase.PLOWED, "a slightly shaky tap still plows")

	# Swipe to farm: with the plow, a drag across a row of grass plows every plot it crosses, once each, and
	# the view stays put; the finger's first plot lit the moment it landed.
	var row: Array[int] = []
	for r in Game.farm_size:
		for c in Game.farm_size - 4:
			if not row.is_empty():
				break
			var run: Array[int] = []
			for k in 4:
				var p := Game.index_of(r, c + k)
				if Game.field.phase(p) == GameState.Phase.GRASS and grid.on_farm_area(_screen_pos(grid, p)) \
						and grid.swipe_start(_screen_pos(grid, p), "plow") == p:   # (open, nothing drawn over it)
					run.append(p)
			if run.size() == 4:
				row = run
	_eq(row.size(), 4, "(a row of four grass plots to swipe across)")
	var cam_still := cam.position
	var from := _screen_pos(grid, row[0])
	var to := _screen_pos(grid, row[3])
	await _touch(from, true)
	_eq(grid.touched_plot(), row[0], "the plot under the finger lights as it lands")
	await _drag(to, to - from)   # one fast flick, straight across all four: none of them is skipped
	_check(grid.is_swiping() and not grid.is_dragging(), "a swipe farms, it doesn't move the view")
	await _touch(to, false)
	_check(cam.position.is_equal_approx(cam_still), "the view stayed put")
	for p in row:
		_check(Game.player.queued_plots().has(p), "plot %d queued by one flick across it" % p)
	# Swiping the same row again before the farmer gets there takes nothing back: a swipe only adds.
	await _touch(from, true)
	await _drag(to, to - from)
	await _touch(to, false)
	for p in row:
		_check(Game.player.queued_plots().has(p), "plot %d still queued after a second swipe" % p)
	Game.player.advance(240.0)
	for p in row:
		_eq(Game.field.phase(p), GameState.Phase.PLOWED, "plot %d plowed by the swipe" % p)
	# A drag from a plot the tool can't work (the plow on plowed ground) pans, as any drag would.
	await _touch(from, true)
	_check(grid.touched_plot() == row[0] and not grid.is_swiping(), "(lit, but nothing to plow there)")
	await _drag(to, to - from)
	_check(grid.is_dragging(), "so the drag moves the view")
	await _touch(to, false)
	cam.snap(cam_still, cam.zoom.x)   # (back where it was, and no glide)
	await get_tree().process_frame
	cam.force_update_scroll()
	from = _screen_pos(grid, row[0])
	to = _screen_pos(grid, row[3])
	# Out of coins half way: said once, not once a plot, and the swipe works no more plots.
	grid.tool = "plant"
	grid.selected_crop = Game.crops.keys()[0]
	var seed_cost := int(Game.crops[grid.selected_crop]["seed_cost"])
	Game.coins = seed_cost * 2
	var said := [0]
	var count_it := func(_t: String) -> void: said[0] += 1
	grid.info.connect(count_it)
	await _touch(from, true)
	await _drag(to, to - from)
	await _touch(to, false)
	grid.info.disconnect(count_it)
	_eq(Game.player.queued_plots().size(), 2, "two plots' seeds paid for, two planted")
	_eq(said[0], 1, "and running out is said once")
	Game.player.advance(240.0)
	# A second finger ends a swipe (a pinch), and with swiping switched off every drag pans.
	Game.coins = 100000
	grid.tool = "fertilize"
	await _touch(from, true)
	_check(grid.is_swiping(), "a fertilizer swipe starts on growing crops")
	grid.cancel_paint()
	_check(not grid.is_swiping(), "a second finger ends it")
	await _touch(from, false)
	Balance.override("input.swipe_farm", 0)
	await _touch(from, true)
	_check(not grid.is_swiping(), "swipe to farm switched off: no swipe")
	await _touch(from, false)
	Balance.reload()
	grid.tool = "plow"
	await get_tree().process_frame  # queued effects of the taps run while their scene still stands
	main.free()








func test_83_weather_is_steady_seasonal_and_eases_in() -> void:
	var t0 := 1_800_000_000 - 1_800_000_000 % Weather.block()
	_eq(
		Weather.state_at(t0 + 100, "Summer", 12.0),
		Weather.state_at(t0 + 9000, "Summer", 14.5),
		"one weather per 3-hour block"
	)
	_eq(
		Weather.state_at(t0 + 100, "Summer", 12.0),
		Weather.state_at(t0 + 100, "Summer", 12.0),
		"the same every time you look"
	)
	var count := {}
	for b in 2000:
		var t := t0 + b * Weather.block()
		var hour := fposmod(12.0 + b * 3.0, 24.0)
		var s := Weather.state_at(t, "Summer", hour)
		count[s] = int(count.get(s, 0)) + 1
		_check(Weather.STATES.has(s), "%s is a known state" % s)
		if s == "fog":
			_check(hour >= 3.0 and hour < 9.0, "fog only in the early morning (got it at %.0f:00)" % hour)
	_check(not count.has("snow"), "no snow in summer")
	_check(int(count.get("clear", 0)) > int(count.get("rain", 0)) * 3, "summer is mostly sunny (%s)" % str(count))
	_check(count.has("rain") and count.has("storm"), "but it rains sometimes")
	var winter_snow := 0
	for b in 500:
		if Weather.state_at(t0 + b * Weather.block(), "Winter", 12.0) == "snow":
			winter_snow += 1
	_check(winter_snow > 0 and winter_snow < 150,
		"winter snows now and then (owner, 5 Dec: back, as a build-up that never covers the farm) (%d)" % winter_snow)
	_eq(Weather.strength_at(t0), 0.0, "weather starts faded out at a block's edge")
	_eq(Weather.strength_at(t0 + Weather.block() / 2), 1.0, "and is full strength mid-block")
	var storm := Weather.current(t0, "Summer", 12.0, "storm")
	_eq(storm["state"], "storm", "an override forces the weather")
	_eq(float(storm["rain"]), 1.0, "a storm rains hard")
	_check(float(storm["lightning"]) > 0.0 and float(storm["dim"]) > float(Weather.look_of("rain")["dim"]),
		"with lightning, and darker than rain")
	var g := _farm()
	g.weather_override = "fog"
	_eq(tr(g.weather()["name"]), "Fog", "the game reports its weather, by a key in the strings file")
	_done(g)


## One weather into the next (15 Dec, the weather groundwork): every state has every part of a look (so none is
## lost in a blend: rain's cool light was), a block blends straight into its neighbour at its edges (the two meet on
## the same look; two rainy blocks never clear up between them), and the wind is the weather's own.
func test_828_weather_blends_straight_into_the_next_with_its_own_wind() -> void:
	var keys := (Weather.look_of("clear") as Dictionary).keys()
	for state: String in Weather.STATES:
		_eq((Weather.look_of(state) as Dictionary).keys(), keys, "%s has every part of a look" % state)
	_check(float(Weather.look_of("storm")["wind"]) > float(Weather.look_of("clear")["wind"]),
		"a storm blows harder than a clear day")
	_check(float(Weather.look_of("fog")["wind"]) < float(Weather.look_of("clear")["wind"]), "fog is still air")
	_check(float(Weather.current(0, "Summer", 12.0, "rain").get("cool", 0.0)) > 0.0,
		"rain's cool light reaches the weather the game reads (until 15 Dec the blend dropped it)")
	var length := Weather.block()
	var t0 := 1767225600 - 1767225600 % length
	var meets := 0
	var kept := 0
	for b in 300:
		var edge := t0 + b * length
		var before := Weather.current(edge - 1, "Spring", 12.0)
		var after := Weather.current(edge, "Spring", 12.0)
		for k: String in keys:
			if absf(float(before[k]) - float(after[k])) > 0.01:
				_check(false, "block %d: %s jumps at the edge (%.2f to %.2f)" % [b, k, before[k], after[k]])
		meets += 1
		if str(before["state"]) == "rain" and str(after["state"]) == "rain":
			kept += 1   # (as hard as the rain's own day curve says there, with no dip at the edge)
			_check(is_equal_approx(float(after["rain"]), float(Weather._lived("rain", edge, 12.0)["rain"])
				* Weather.shower("rain", edge)), "two rainy blocks: it rains as hard across the edge, shower or pause")
	_check(meets == 300, "every edge checked")
	_check(kept > 0, "some rainy blocks follow each other (else the last check checks nothing)")
	_eq(float(Weather.current(t0, "Summer", 12.0, "storm")["wind"]), float(Weather.look_of("storm")["wind"]),
		"an override is its weather in full")


func test_113_finding_an_object_by_uid_stays_right_however_the_list_changes() -> void:
	# object_by_uid is an index now (it was a scan of every object, many times a frame); systems add, remove
	# and replace objects directly, so it must notice every kind of change by itself.
	var g := _farm()
	g.farm_size = GameState.MAX_SIZE
	var uids: Array[int] = []
	for o in g.objects:
		uids.append(int(o["uid"]))
	for uid in uids:
		_eq(int(g.object_by_uid(uid).get("uid", -1)), uid, "uid %d found" % uid)
	var gone: Dictionary = g.objects[0]
	g.objects.erase(gone)
	_check(g.object_by_uid(int(gone["uid"])).is_empty(), "a removed object is no longer found")
	for o in g.objects:
		_eq(int(g.object_by_uid(int(o["uid"])).get("uid", -1)), int(o["uid"]), "the rest still are, shifted along")
	g.objects = g.objects.slice(1)
	_eq(int(g.object_by_uid(int(g.objects[0]["uid"])).get("uid", -1)), int(g.objects[0]["uid"]),
		"after the list is replaced too")
	g.objects.append({"uid": 99999, "id": "hay_bale", "row": 25, "col": 25, "t": 0})
	_eq(str(g.object_by_uid(99999).get("id", "")), "hay_bale", "and an object added directly is found")
	_check(g.object_by_uid(-1).is_empty(), "nothing has uid -1")
	_done(g)


## The overlay draws what is being placed (its ghost footprint, the homes that take it): a guard against the call
## being lost when the overlay's other layers change, as it once was.
func test_322_the_overlay_draws_what_is_being_placed() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/farm_grid.gd")
	var start := src.find("func draw_overlay_on(")
	var end := src.find("\nfunc ", start + 10)
	_check(start >= 0 and src.substr(start, end - start).contains("_draw_placing(ci)"),
		"draw_overlay_on draws the placing ghost")


## The closest zoom shows about the same few tiles across on any farm (it used to be a multiple of the whole-farm
## view, so it got weaker as the farm grew), and you can pull back a little past the whole farm.
func test_323_the_closest_zoom_is_the_same_on_any_farm_and_you_can_pull_back() -> void:
	var width := 1280.0
	for tiles: int in [12, 20, 30]:
		var base := width / (tiles * FarmGrid.TILE_W * 1.04)   # the whole farm fits across
		var limits := FarmMain.zoom_limits(width, base)
		var across := width / (limits.y * FarmGrid.TILE_W)
		_check(across <= FarmMain.CLOSEST_TILES + 0.01, "a %d-tile farm: the closest zoom shows %.1f tiles" % [tiles, across])
		_check(limits.x < base, "a %d-tile farm: you can pull back past the whole farm" % tiles)
		_check(limits.y >= base * FarmMain.MIN_CLOSE_FACTOR, "and the closest is always closer than the whole farm")


## The player's settings live in one file, read and written only through PlayerSettings: a section's keys are
## kept without touching another's, and the full-screen choice (Display) is kept there too.
func test_325_player_settings_keep_each_owners_keys_and_the_window_choice() -> void:
	var was_full := Display.fullscreen()
	var was_volume: Variant = PlayerSettings.value("sound", "volume", 1.0)
	PlayerSettings.keep("test_section", {"a": 3})
	_eq(int(PlayerSettings.value("test_section", "a", 0)), 3, "a value is kept")
	_eq(PlayerSettings.value("sound", "volume", 1.0), was_volume, "and another section's is untouched")
	_eq(PlayerSettings.value("test_section", "missing", "none"), "none", "a missing key gives the default")
	Display.set_fullscreen(true)
	_check(Display.fullscreen(), "full screen is kept")
	_eq(Display.mode(), DisplayServer.WINDOW_MODE_FULLSCREEN, "and asks for a full-screen window")
	Display.set_fullscreen(false)
	_eq(Display.mode(), DisplayServer.WINDOW_MODE_MAXIMIZED, "otherwise a maximised one")
	_check(not Display.has_window(), "(no window to size in a headless run)")
	Display.set_fullscreen(was_full)
	PlayerSettings.keep("test_section", {"a": null})


## AutoQuality keeps watching while the player hasn't chosen: a slow window steps one rung down at once (a 30 fps
## cap first, then a level), only a never-measured computer may step up, and the player's own choice always wins.
func test_327_auto_quality_steps_down_when_frames_stay_slow_and_the_players_choice_wins() -> void:
	var was_chosen: Variant = PlayerSettings.value(Quality.SECTION, Quality.KEY, null)
	var was_auto: Variant = PlayerSettings.value(Quality.SECTION, Quality.AUTO_KEY, null)
	var was_cap: Variant = PlayerSettings.value(Quality.SECTION, Quality.AUTO_CAP_KEY, null)
	var rules := Quality.auto_rules()
	_check(not rules.is_empty(), "the rules are all in data/quality.json")
	var hold := float(rules["hold_ms"])
	var down := float(rules["down_ms"])
	var fast := float(rules["up_ms"]) - 2.0
	var auto := AutoQuality.new()
	_eq(auto.verdict(["mid", 0], hold + 4.0, false), ["mid", 30], "mid that can't hold about 55 fps: capped at 30")
	_eq(auto.verdict(["mid", 30], hold + 4.0, false), ["mid", 30], "capped, it holds 30 at that cost: stays")
	_eq(auto.verdict(["mid", 30], down + 4.0, false), ["low", 30], "can't even hold 30: low")
	_eq(auto.verdict(["high", 0], hold + 4.0, false), ["mid", 0], "high that can't keep up: mid")
	_eq(auto.verdict(["low", 30], down + 50.0, false), ["low", 30], "never past the bottom")
	_eq(auto.verdict(["high", 0], fast, true), ["ultra", 0], "a fast computer may step up")
	_eq(auto.verdict(["high", 0], fast, false), ["high", 0], "but not where it may not")
	_eq(AutoQuality.median(PackedFloat32Array([30.0, 5.0, 80.0, 10.0, 12.0])), 12.0, "the median frame, not one hitch")
	auto.free()
	PlayerSettings.keep(Quality.SECTION, {Quality.KEY: null, Quality.AUTO_KEY: null, Quality.AUTO_CAP_KEY: null})
	Quality._level = ""
	Quality.keep_measured("mid", 0)
	_check(AutoQuality.should_watch(), "a device the player hasn't set is watched")
	# The flow on a phone: the warmup, a resume's long frame not counted, then one slow window steps down at once;
	# after a fresh warmup the next window goes further only if still too slow for the new rung.
	auto = AutoQuality.new()
	auto.mobile = true
	var frame := 1.0 / 60.0
	_eq(auto.add_sample(float(rules["warmup"]) + 1.0, hold + 4.0, true), [], "a long frame (a resume) decides nothing")
	var window := ceili(float(rules["warmup"]) / frame) + int(rules["frames"])
	var rung: Array = []
	var n := 0
	while rung.is_empty() and n < window * 2:
		rung = auto.add_sample(frame, hold + 4.0, true)
		n += 1
	_check(n <= window, "the warmup, then one window (%d frames)" % n)
	_eq(rung, ["mid", 30], "a phone that can't hold 55 on mid is capped at 30")
	Quality.keep_measured(str(rung[0]), int(rung[1]))
	_eq(Quality.level(), "mid", "used at once")
	_eq(Engine.max_fps, 30, "with the cap")
	rung = []
	for k in window + 1:
		rung = auto.add_sample(frame, hold + 4.0, true)
		if not rung.is_empty():
			break
	_eq(rung, [], "holding 30 when capped: no further step")
	rung = []
	for k in window + 1:
		rung = auto.add_sample(frame, fast, true)
		if not rung.is_empty():
			break
	_eq(rung, [], "a fast phone never steps up (its first farm is its lightest)")
	auto.free()
	Quality.choose("high")
	_eq(Engine.max_fps, int(Quality.value("max_fps")), "choosing a level sets its own frame cap")
	_check(not AutoQuality.should_watch(), "and then nothing is watched")
	Quality.keep_measured("low", 30)
	_eq(Quality.level(), "high", "a level the player chose is never moved")
	PlayerSettings.keep(Quality.SECTION, {Quality.KEY: was_chosen, Quality.AUTO_KEY: was_auto,
		Quality.AUTO_CAP_KEY: was_cap})
	Quality._level = ""
	Quality.apply_frame_cap()
	Quality.notifier.emitted.emit()


## A phone so slow that every frame is over `max_frame_ms` (the Galaxy A05s on mid: ~256 ms) is still watched: a
## steady run of slow frames is its pace and counts, and a window that slow goes straight to the last rung. A lone
## long frame, or slow frames that jump about (first draws, a resume), still count for nothing.
func test_555_auto_quality_steps_a_phone_slower_than_the_hitch_limit_to_the_last_rung() -> void:
	var rules := Quality.auto_rules()
	var most := float(rules["max_frame_ms"])
	var run := int(rules["slow_run"])
	var ladder: Array = rules["ladder"]
	var last: Array = [str(ladder[-1][0]), int(ladder[-1][1])]
	var auto := AutoQuality.new()
	auto._rules = rules
	auto.mobile = true
	_check(auto.counts(most - 1.0), "a frame under the limit counts")
	_check(not auto.counts(most * 1.6), "a lone long frame is a hitch")
	_check(auto.counts(16.0), "and the next quick frame counts again")
	var uneven := [most * 1.2, most * 2.4, most * 1.1, most * 3.0, most * 1.3, most * 2.6, most * 1.2, most * 2.9,
		most * 1.1, most * 2.5]
	var counted := 0
	for ms: float in uneven:
		counted += 1 if auto.counts(ms) else 0
	_eq(counted, 0, "slow frames that jump about (first draws) are never a pace")
	var steady := most + 6.0
	counted = 0
	for k in run + 2:
		counted += 1 if auto.counts(steady) else 0
	_eq(counted, 3, "a steady run counts from its %d-th frame" % run)
	_eq(auto.verdict(["mid", 0], steady, false), last, "a window over the limit: straight to the last rung")
	_eq(auto.verdict(["mid", 0], float(rules["hold_ms"]) + 4.0, false), ["mid", 30], "a little slow: one rung")
	# The flow: from the warmup, every frame of a phone at that pace; one window, then the last rung.
	auto.restart()
	var rung: Array = []
	var n := 0
	var window := ceili(float(rules["warmup"]) * 1000.0 / steady) + run + int(rules["frames"]) + 2
	while rung.is_empty() and n < window * 2:
		rung = auto.add_sample(steady / 1000.0, steady, true)
		n += 1
	_check(n <= window, "the warmup, the run, then one window (%d frames)" % n)
	_eq(rung, last, "the phone that can't play mid at all goes to %s" % str(last))
	auto.free()



func test_433_a_tap_on_the_mailbox_opens_the_inbox() -> void:
	Game.reset_game()
	var main = MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var grid: FarmGrid = main.get("grid")
	var asked: Array[String] = []
	grid.panel_requested.connect(func(panel: String) -> void: asked.append(panel))
	var box := {"uid": Game.next_uid, "id": "mailbox", "row": 2, "col": 2, "t": Game.now()}
	Game.next_uid += 1
	Game.add_object(box)
	grid.tool = "hand"
	grid.call("_act_on_object", box, true)
	_eq(asked, ["inbox"] as Array[String], "the mailbox asks for the inbox")
	var hud: FarmHud = main.get("hud")
	await get_tree().process_frame
	_check(hud.book.is_open(), "and the inbox opens")
	hud.close_panels()
	main.free()


func test_446_every_tool_tap_on_a_thing_is_answered() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	var main = MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var grid: FarmGrid = main.get("grid")
	var heard := func(tool: String, obj: Dictionary) -> String:
		PerfReadout.note("none")
		grid.tool = tool
		grid.call("_act_on_object", obj, true)
		return PerfReadout.last_action
	_check(Game.place_somewhere("hay_bale"), "a hay bale is on the farm")
	var bale: Dictionary = Game.objects[Game.objects.size() - 1]
	var turned: String = heard.call("rotate", bale)
	_check(turned == "snap" or turned == "error", "turning it is heard (%s)" % turned)
	_eq(heard.call("sell", bale), "tap", "a first tap to sell asks again, heard")
	var barn := Game.storage.barn()
	_eq(heard.call("store", bale), "error", "a broken Barn turning it away is heard")
	barn.erase("broken")
	_eq(heard.call("store", bale), "place", "storing it in the mended Barn is heard")
	_eq(heard.call("store", barn), "error", "a Barn that can't be stored says so, heard")
	_eq(heard.call("sell", barn), "error", "nor sold")
	main.free()
	Game.reset_game()


func test_546_the_2d_world_is_gone() -> void:
	# The 3D farm draws itself; the 2D world's drawing (PlaceholderArt, AnimalArt and its shapes, the ground and plant
	# layers) was taken out on 4 Dec. The overlay's few marks over the 3D farm are OverlayArt's.
	for path: String in ["res://scripts/placeholder_art.gd", "res://scripts/world/animals/animal_art.gd",
			"res://scripts/world/ground_layer.gd", "res://scripts/world/crop_plants.gd"]:
		_check(not FileAccess.file_exists(path), "%s is gone" % path)
	_check(OverlayArt.new() != null, "the overlay draws with OverlayArt")


func test_799_grass_grows_thick_along_edges_and_few_on_the_open_lawn() -> void:
	var edge_least := int(Ground3D.EDGE_TUFTS / 2.0)  # (an edge leaves some of its tufts out at random: EDGE_TUFT_GAPS)
	# (the soft tufts, PR #119, 11 Dec: a mower misses the edges of plots, paths and buildings)
	Game.saving_enabled = false
	Game.reset_game()
	Game.objects.clear()
	Game.farm_size = 24
	Game.objects.append({"uid": 9901, "id": "cow_shed", "row": 6, "col": 6, "t": Game.now(), "level": 1, "inside": {}})
	Game.plots[Game.index_of(18, 18)]["state"] = "plowed"
	Game.rebuild_occupancy()
	var ground := Ground3D.new()
	add_child(ground)
	var fp := Game.footprint("cow_shed")
	var count := func(r: int, c: int) -> int:
		return ground.tile_tuft_count(r, c)
	var by_shed: int = count.call(6, 6 + fp.x)
	var by_plot: int = count.call(18, 19)
	var most_open := 0
	for r in range(1, 4):
		for c in range(18, 22):
			most_open = maxi(most_open, count.call(r, c))
	_check(by_shed >= edge_least, "tufts gather along a building's foot (%d)" % by_shed)
	_check(by_plot >= edge_least, "and along a plot's edge (%d)" % by_plot)
	_check(most_open < Ground3D.EDGE_TUFTS, "while the open lawn has only a few (at most %d)" % most_open)
	_eq(count.call(18, 18), 0, "and none grow on the plot itself")
	# A plot dug later thickens its neighbours' edges too; a change that moves no grass lays nothing again.
	var tufts := ground.get("_tufts") as MultiMeshInstance3D
	var before := tufts.multimesh
	ground.update_tiles([Game.index_of(18, 18)])
	_check(tufts.multimesh == before, "a plot's crop growing or watered lays no tufts again (a harvest's every frame)")
	Game.plots[Game.index_of(10, 10)]["state"] = "plowed"
	ground.update_tiles([Game.index_of(10, 10)])
	_check(tufts.multimesh != before, "a plot dug lays them again")
	var sides := ground.tile_tuft_count(10, 11)
	_check(sides >= edge_least, "with the tile beside it grown thick along the new edge (%d)" % sides)
	# Told of the whole farm (an hour gone, rain starting): only what changed is laid, and it is what laying it all is.
	before = tufts.multimesh
	ground.update_tiles([])
	_check(tufts.multimesh == before, "an hour that touched no ground lays no tufts again")
	Game.plots[Game.index_of(14, 14)]["state"] = "plowed"
	Game.plots[Game.index_of(18, 18)]["state"] = "grass"
	ground.update_tiles([])
	var kept: Dictionary = (ground.get("_farm_tufts") as Dictionary).duplicate()
	var flowers: Dictionary = (ground.get("_farm_flowers") as Dictionary).duplicate()
	ground.call("_scatter_tufts", Game.farm_size)
	_check(kept == ground.get("_farm_tufts") and flowers == ground.get("_farm_flowers"),
		"a plot dug and one grown over among them: the same grass as laid anew")
	# A building placed: its wear and its edge reach the grass beside it (Ground3D's shade, painted again).
	var foot := Vector2i(12 + fp.y, 4)   # (row, column) just below where it will stand
	var open_before := ground.tile_tuft_count(foot.x, foot.y)
	Game.add_object({"uid": 9902, "id": "cow_shed", "row": 12, "col": 3, "t": Game.now(), "level": 1, "inside": {}})
	ground.queue_rebuild()   # (as Farm3D's hearing of Game.objects_changed does)
	_check(await _until(func() -> bool: return ground.tile_tuft_count(foot.x, foot.y) >= edge_least),
		"a building placed thickens the grass along its foot (%d, before %d)" % [ground.tile_tuft_count(foot.x, foot.y),
		open_before])
	ground.free()
	Game.reset_game()


func test_800_a_weak_phone_draws_fewer_grass_tufts() -> void:
	var low := float(Quality.value("grass_tufts", "low"))
	_check(low < 1.0 and low > 0.0, "low draws a share of the tufts (%.2f)" % low)
	_eq(float(Quality.value("grass_tufts", "mid")), 1.0, "mid draws every one")
	var shader := FileAccess.get_file_as_string("res://shaders/grass_tuft3d.gdshader")
	_check(shader.contains("global uniform float grass_tufts"), "the tuft shader reads the share")
	var was := Quality.level()
	Quality.use("low")
	Farm3D.apply_quality_finish()
	_eq(float(ShaderGlobals.value(&"grass_tufts")), low, "and the level sets it")
	Quality.use(was)
	Farm3D.apply_quality_finish()


## Owner, 24 Dec ("boost the performance and fps"): Android 15 starts a game at 60 Hz unless it asks for more.
func test_905_a_phone_is_asked_for_the_rate_the_game_wants() -> void:
	var modes := [60.0, 90.0, 120.0, 144.0]
	_eq(PhoneSpeed.rate_for(modes, 0), 144.0, "on Auto, the screen's best")
	_eq(PhoneSpeed.rate_for(modes, 120), 120.0, "the player's 120")
	_eq(PhoneSpeed.rate_for(modes, 60), 60.0, "no faster than the player asked: it saves the battery")
	_eq(PhoneSpeed.rate_for(modes, 30), 60.0, "an even 30 is shown at 60")
	_eq(PhoneSpeed.rate_for([60.0], 120), 60.0, "a screen with nothing faster")
	_eq(PhoneSpeed.rate_for([59.94, 119.88], 120), 119.88, "a rate a hair under what it is called")
	_eq(PhoneSpeed.rate_for([], 0), 0.0, "and one that says nothing is not asked")
	var was := PhoneSpeed.best_hz
	PhoneSpeed.best_hz = 0.0
	_check(not Quality.fps_choices(60.0).has(120), "120 is not offered on a 60 Hz screen")
	PhoneSpeed.best_hz = was


func test_990_things_stand_on_their_own_foot() -> void:
	# (owner, 30 Dec: "feels like glass as if objects are floating": the grass was shaded and worn by whole tiles)
	var packed: Dictionary = DataFile.read("res://data/pack_looks.json")
	var stale: Array[String] = []
	for id: String in Feet.kinds():
		if JSON.stringify(packed).contains('"%s"' % id):
			continue   # (measured from its bought model, which is not in this repo)
		var now := Feet.measure(id)
		var kept := Feet.of(id)
		if now.position.distance_to(kept.position) > 0.02 or now.size.distance_to(kept.size) > 0.02:
			stale.append(id)
	_check(stale.is_empty(), "every kept foot is its model's (run tools/feet.tscn): %s" % [stale])
	var bench := {"id": "bench", "row": 4, "col": 7}
	var straight := Feet.under(bench)
	_check(straight.has_area() and Rect2(7, 4, 1, 1).encloses(straight), "a bench's foot is on its tile (%s)" % straight)
	bench["turn"] = 1
	var turned := Feet.under(bench)
	_check(Rect2(7, 4, 1, 1).encloses(turned) and turned.size.is_equal_approx(Vector2(straight.size.y, straight.size.x)),
		"and turns with it (%s)" % turned)
	_check(not Feet.under({"id": "wooden_fence", "row": 1, "col": 1}).has_area(), "a fence, joined to the next, has none")
	var kinds: Array[String] = []
	kinds.resize(64)
	kinds.fill("")
	kinds[3 * 8 + 3] = "decor@3.40,3.40,3.60,3.60"
	var shade := Ground3D.shade_image(8, kinds)
	var at := func(p: Vector2) -> float:
		var texel := Vector2i(((p + Vector2.ONE * Ground3D.SHADE_PAD) * Ground3D.SHADE_RES).floor())
		return shade.get_pixelv(texel).r
	_check(float(at.call(Vector2(3.5, 3.5))) > 0.5, "the ground is dark at its foot")
	_check(float(at.call(Vector2(3.05, 3.05))) < 0.05, "and is lawn by the edge of its tile")
