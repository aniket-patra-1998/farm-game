extends TestSuite
## The weather's moments (docs/WEATHER.md, data/weather.json): lightning only in a storm and as often as the
## data says, thunder for every strike, a bolt and a flash in 3D, fog that begins past the farm, and the rain's
## sound only while it rains.

const WINTER_HOURS := 60 * 24        # two months of winter, for how much of it is white


func test_389_lightning_strikes_only_in_a_storm_as_often_as_the_data_says() -> void:
	var events := WeatherEvents.new()
	add_child(events)
	var strikes := [0]
	events.struck.connect(func(_far: float, _toward: float) -> void: strikes[0] += 1)
	events.look = {"rain": 0.7, "lightning": 0.0}
	for k in 600:   # (a minute of rain, in tenths of a second)
		events._process(0.1)
	_eq(strikes[0], 0, "no lightning in plain rain")
	events.look = {"rain": 1.0, "lightning": 1.0}
	for k in 6000:   # (ten minutes of a full storm)
		events._process(0.1)
	var rate: Array = WeatherEvents.rule("storm", "strikes_per_minute")
	_check(strikes[0] >= int(float(rate[0]) * 10 * 0.6) and strikes[0] <= int(float(rate[1]) * 10 * 1.4),
		"a storm strikes about as often as the data says (%d in ten minutes)" % strikes[0])
	for name in ["thunder_near", "thunder_mid", "thunder_far"]:
		_check(Feedback.has_moment(name), "%s is a moment" % name)
	_check(Feedback.has_hum("rain"), "rain has its sound")
	events.look = {}
	events._process(0.1)
	events.queue_free()


func test_390_a_strike_draws_a_bolt_past_the_farm_and_the_fog_begins_past_it() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	var world: Farm3D = main.get("world_3d")
	_check(world != null, "the 3D world is up")
	if world == null:
		main.queue_free()
		return
	world.lightning.strike(0.1, PI, world.camera, Game.farm_size, WeatherEvents.data("storm"))
	var bolt: MeshInstance3D = world.lightning.get_child(0)
	_check(bolt.mesh != null and bolt.visible, "a strike draws a bolt")
	var n := float(Game.farm_size)
	var middle := Vector3(n / 2.0, 0.0, n / 2.0)
	var foot := Vector2(world.lightning.foot.x, world.lightning.foot.z)   # (where it meets the ground, not its branches)
	var on_farm := foot.x > 0.0 and foot.x < n and foot.y > 0.0 and foot.y < n
	_check(not on_farm, "it falls past the farm's edge, never on it (%s)" % foot)
	_check(world.lightning.flash > 0.0, "and the frame flashes")
	var w := Weather.current(Game.now(), "summer", 12.0, "fog")
	world.set_daylight(12.0, w)
	world._fit_fog()   # (at once: the next frame's own weather would set the day's sky again)
	var env := world.environment
	_check(env.fog_enabled and env.fog_mode == Environment.FOG_MODE_DEPTH, "fog is depth fog")
	var ahead := -world.camera.global_transform.basis.z
	var far_corner := (middle - world.camera.global_position).dot(ahead) + n * 0.7071
	_check(env.fog_depth_begin >= far_corner - 0.5, "it begins past the farm's far corner: the farm stays clear")
	main.queue_free()
	await get_tree().process_frame


## On the low level the easy shaders draw the haze and the engine's fog never comes on (23 Dec: turned on as rain began,
## it had a weak phone make every material anew, a second at 200 ms a frame).
func test_877_on_low_the_haze_is_drawn_without_the_engines_fog() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	var was := Quality.level()
	Quality._level = "low"
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	var world: Farm3D = main.get("world_3d")
	world.set_daylight(12.0, Weather.current(Game.now(), "summer", 12.0, "fog"))
	world._show_haze()
	_check(EasyLight.on and not world.environment.fog_enabled, "the engine's fog stays off")
	var haze: Vector4 = ShaderGlobals.value(&"easy_fog")
	var reach: Vector4 = ShaderGlobals.value(&"easy_fog_reach")
	_check(is_equal_approx(haze.w, world.environment.fog_density) and haze.w > 0.1, "as thick as it (%s)" % haze.w)
	_check(is_equal_approx(reach.x, world.environment.fog_depth_begin), "from as far off")
	world.set_daylight(12.0, Weather.current(Game.now(), "summer", 12.0, "clear"))
	world._show_haze()
	_eq((ShaderGlobals.value(&"easy_fog") as Vector4).w, 0.0, "and gone when it clears")
	world.set_daylight(12.0, Weather.current(Game.now(), "summer", 12.0, "fog"))
	world._show_haze()
	EasyLight.use(false, 0)
	world._process_timed(0.02)
	_eq((ShaderGlobals.value(&"easy_fog") as Vector4).w, 0.0, "and when another level is chosen: the engine's fog is back")
	main.queue_free()
	await get_tree().process_frame
	Quality._level = was
	EasyLight.use(false, 0)


## The table the shaders read their noise from is even chance from 0 to 1, as the sine they worked out was.
func test_878_the_shaders_noise_table_is_even_chance() -> void:
	var table := (load(str(ProjectSettings.get_setting("shader_globals/noise_table")["value"])) as Texture2D).get_image()
	_eq(table.get_size(), Vector2i(256, 256), "as wide as value_noise.gdshaderinc reads it")
	var in_quarter := PackedInt32Array([0, 0, 0, 0])
	for i in 65536:
		in_quarter[mini(int(table.get_pixel(i % 256, i / 256).r * 4.0), 3)] += 1
	_check(Array(in_quarter).all(func(k: int) -> bool: return absi(k - 16384) < 800), "even chance (%s)" % in_quarter)
	_eq(table.get_pixel(5, 9).g, table.get_pixel(5 + 37, 9 + 17).r, "green is the next layer up")


## Winter's powder heaps in drifts along the feet of things (owner, 14 Dec, the snow sheet's B): never on plowed
## land; the same farm gives the same drifts; drawn only while snow lies and on a quality level that has them.
## A vehicle's paint keeps little of the snow; flowers take their dusting (a field's crops none: the shader's own).
func test_815_snow_drifts_lie_along_things_never_on_plowed_land() -> void:
	var g := Game
	var was := g.objects.duplicate(true)
	var was_plots := g.plots.duplicate(true)
	var spots := SnowDrifts.spots()
	_check(not spots.is_empty(), "a farm with things on it has drifts")
	_check(spots.all(func(s: Array) -> bool:
		var i := g.index_of(int(floor(s[0].y)), int(floor(s[0].x)))
		return g.on_farm(i) and g.field.phase(i) == g.Phase.GRASS), "every drift lies on grass")
	_eq(SnowDrifts.spots(), spots, "the same farm, the same drifts")
	var first: Vector2 = spots[0][0]
	var under := g.index_of(int(floor(first.y)), int(floor(first.x)))
	g.plots[under] = {"state": "plowed"}
	_check(SnowDrifts.spots().all(func(s: Array) -> bool:
		return g.index_of(int(floor(s[0].y)), int(floor(s[0].x))) != under), "plowed, a tile has no drift")
	var levels: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Quality.DATA))
	for level: String in ["low", "mid", "high", "ultra"]:
		_check((levels["levels"][level] as Dictionary).has("snow_drifts"), "%s says whether it draws drifts" % level)
	var surface := SurfaceWeather.new()
	var drifts := SnowDrifts.new()
	drifts.surface = surface
	add_child(drifts)
	surface.snow = 0.0
	drifts._process(1.0)
	_check(not drifts.visible, "no snow: no drifts drawn")
	surface.snow = 0.2
	drifts._process(1.0)
	_eq(drifts.visible, bool(Quality.value("snow_drifts")) and SnowDrifts.ground_keeps(),
		"snow lying: drawn where the quality level has them and the ground keeps snow")
	drifts.queue_free()
	surface.free()
	_check(float(ModelKit.vehicle_paint(Color.RED).get_shader_parameter("snow_keep")) < 0.5,
		"a vehicle's paint keeps little snow")
	_eq(PaintedBloom.card_material("daisy_1_open").get_shader_parameter("snow_dust"), 1.0, "flowers take a dusting")
	g.plots = was_plots
	g.set_objects(was)


## The drifts are laid out again only when what they heap against changes or a tile under one is plowed, not at
## every change to the farm: an hour's skip touches every plot and many things (CI, 14 Dec: a 64 ms frame).
func test_816_drifts_are_not_laid_out_again_for_nothing() -> void:
	var g := Game
	var was_plots := g.plots.duplicate(true)
	var budget: Dictionary = WeatherEvents.rule("snow", "budget")
	var was_ground: float = budget["ground"]
	budget["ground"] = 0.4   # (a ground that keeps snow: the data keeps none on it now, so no drifts are heaped)
	var surface := SurfaceWeather.new()
	surface.snow = 0.2
	var drifts := SnowDrifts.new()
	drifts.surface = surface
	add_child(drifts)
	drifts.lay_out()
	var batches := drifts._batches.duplicate()
	drifts.queue_rebuild()
	drifts.plot_changed(-1)
	drifts._process(1.0)
	_eq(drifts._batches, batches, "nothing they heap against changed: the same batches")
	if not drifts._tiles.is_empty():
		var under: int = drifts._tiles.keys()[0]
		g.plots[under] = {"state": "plowed"}
		drifts.plot_changed(under)
		drifts._process(1.0)
		_check(drifts._batches != batches, "a tile under a drift plowed: laid out again")
		_check(not drifts._tiles.has(under), "and none stands on it now")
	g.plots = was_plots
	budget["ground"] = was_ground
	drifts.queue_free()
	surface.free()


## Falling snow (the snow sheet's C): flakes only while it snows, as many as the quality level says; each flake
## at least two screen pixels whatever the zoom (smaller ones flickered, as the powder on the ground once did), and
## falling steadily (turbulence turned the flakes' way at random: they wandered up and the air emptied).
func test_820_snow_falls_only_while_it_snows_and_never_under_two_pixels() -> void:
	var g := Game
	var was := g.weather_override
	var levels: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Quality.DATA))
	var last := 0
	for level: String in ["low", "mid", "high", "ultra"]:
		var n := int((levels["levels"][level] as Dictionary).get("snow_flakes", 0))
		_check(n > last, "%s has more flakes than the level below (%d)" % [level, n])
		last = n
	var fall := SnowFall.new()
	add_child(fall)
	g.weather_override = "clear"
	fall._wait = 0.0
	fall._process(0.1)
	_check(not fall.emitting, "clear: no flakes fall")
	g.weather_override = "snow"
	fall._wait = 0.0
	fall._process(0.1)
	_check(fall.emitting and fall.amount_ratio > 0.0, "snowing: flakes fall")
	_check(not (fall.process_material as ParticleProcessMaterial).turbulence_enabled, "they fall steadily")
	var shader := FileAccess.get_file_as_string(SnowFall.SHADER)
	var min_px := shader.get_slice("const float MIN_PX = ", 1).get_slice(";", 0).to_float()
	_check(min_px >= 2.0, "a flake is never under two pixels (%s)" % min_px)
	fall.queue_free()
	g.weather_override = was


## How much of the lying snow each surface keeps is set in one place, data/weather.json snow.budget, and every shader
## that draws snow reads it (the owner, 14 Dec: the ground's snow to about 30%, less around the farm; it had been
## tuned by hand in six shaders, each with numbers of its own, and the picked look drifted).
func test_823_every_snowy_surface_keeps_its_share_from_the_one_budget() -> void:
	var budget: Dictionary = WeatherEvents.rule("snow", "budget")
	var surface := SurfaceWeather.new()
	surface.advance({"snow": 0.0}, 0.1)   # (its first look sets the budget)
	for k: String in ["ground", "around", "tops", "edge_fade"]:
		_eq(float(ShaderGlobals.value(StringName("snow_" + k), -1.0)), float(budget[k]), "the shaders' snow_%s" % k)
	surface.free()
	_check(float(budget["ground"]) < 1.0 and float(budget["around"]) < 1.0, "the ground and the land around keep less")
	for dir: String in ["res://shaders/"]:
		for f: String in DirAccess.get_files_at(dir):
			if not (f.ends_with(".gdshader") or f.ends_with(".gdshaderinc")) or f == "snow.gdshaderinc":
				continue
			var src := FileAccess.get_file_as_string(dir + f)
			if not src.contains("snow_cover"):
				continue
			_check(src.contains("snow_ground") or src.contains("snow_tops") or src.contains("snow.gdshaderinc")
				or src.contains("ground3d.gdshaderinc"), "%s reads its share of the snow from the budget" % f)


## The snow's life day to day (SnowPack; owner, 15 Dec: snow fully thought through, step 1 the warmth): one warmth
## from the season, the hour and the weather, below 0 in winter nights and above 0 on summer days, smooth through
## the day; melt only above 0, icicles grown only where melt water meets the cold, frost formed only on nights
## below 0 and gone by late morning; and the levels the same whichever way time got there (offline, on any phone).
func test_829_one_warmth_melts_and_freezes_the_snow() -> void:
	var start := 1767225600   # (a winter week: 1 Jan 2026)
	var melt_above := true
	var frost_morning := 0
	var frosts := 0
	var last_w := SnowPack.warmth(start, "Winter")
	var hour_ago := last_w   # (the pack moves by the hour: snow may go on melting up to an hour after it turns cold)
	var grew_warm := true
	var last := SnowPack.levels(start, "Winter")
	for i in 7 * 48:
		var t := start + i * 1800
		var w := SnowPack.warmth(t, "Winter")
		_check(absf(w - last_w) < 3.0, "the warmth moves smoothly (%.1f to %.1f)" % [last_w, w])
		var lv := SnowPack.levels(t, "Winter")
		for k: String in SnowPack.LEVELS:
			_check(float(lv[k]) >= 0.0 and float(lv[k]) <= 1.0, "%s stays 0..1" % k)
		if float(lv["melt"]) > float(last["melt"]) + 0.01 and w < -0.5 and last_w < -0.5 and hour_ago < -0.5:
			melt_above = false   # (an hour and more of frost, and still melting: wrong in any time zone)
		if float(lv["icicles"]) > float(last["icicles"]) + 0.01 and w > 2.0:
			grew_warm = false
		var hour := DayCycle.local_hour(t, DayCycle.device_bias_minutes())
		if float(lv["frost"]) > 0.05:
			frosts += 1
		if hour >= 12.0 and hour < 18.0 and float(lv["frost"]) > 0.05:
			frost_morning += 1
		last = lv
		hour_ago = last_w   # (half an hour before this sample: the next sample's hour ago)
		last_w = w
	_check(melt_above, "the snow melts only when it is above freezing")
	_check(grew_warm, "icicles grow only where melt water meets the cold, never in the warm")
	_check(frosts > 0, "a winter week has frosty nights")
	_eq(frost_morning, 0, "and every frost is gone by midday")
	var noon := start + 86400 * 3 + 12 * 3600
	_check(SnowPack.warmth(noon, "Summer") > 0.0, "a summer day is above freezing")
	_check(SnowPack.levels(noon, "Summer")["icicles"] == 0.0, "and grows no icicles")
	var night := start + 86400 * 2 + 3 * 3600
	_check(SnowPack.warmth(night, "Winter") < 0.0, "a winter night is below freezing")
	# The same whichever way time got there: worked out fresh, after other times, or jumped to.
	var t0 := start + 86400 * 5 + 5 * 3600 + 777
	var walked := SnowPack.levels(t0, "Winter")
	SnowPack.levels(t0 - 86400 * 3, "Summer")
	SnowPack.levels(t0 + 86400 * 9, "Winter")
	_eq(SnowPack.levels(t0, "Winter"), walked, "the same levels after time away, on any phone")


## Lying snow goes (owner, 27 Dec: "i switched the weather in showcase farm from snow to rain then to sunny but the
## ice is still there"): a weather tried by hand clears it within half a minute in rain and in sun, a cloudy sky
## leaves it, snow brings it back; and in real play rain and warm sun take it over hours, a snowfall returns it.
func test_973_rain_and_sun_take_the_lying_snow() -> void:
	var was_offset := Game.debug_time_offset
	Season.active = true
	Season.set_region("monsoon", false)
	SurfaceWeather.forget_pack()
	Game.debug_time_offset += 1768003200 - Game.now()   # (10 Jan 2026: deep winter, snow lying)
	var most := SurfaceWeather.snow_pack(Game.now())
	_check(most > 0.0, "deep winter has snow to lie")
	var looks := {"snow": {"snow": 0.8, "rain": 0.0, "cover": 0.9}, "cloudy": {"snow": 0.0, "rain": 0.0, "cover": 0.9},
		"rain": {"snow": 0.0, "rain": 0.7, "cover": 0.9}, "clear": {"snow": 0.0, "rain": 0.0, "cover": 0.1}}
	var w := SurfaceWeather.new()
	Game.hold_weather("snow", 0)
	w.advance(looks["snow"], 60.0)
	_check(w.snow > most * 0.9, "tried snow lies (%.3f)" % w.snow)
	Game.hold_weather("cloudy", 0)
	w.advance(looks["cloudy"], 60.0)
	_check(w.snow > most * 0.9, "a cloudy sky leaves it lying (%.3f)" % w.snow)
	for id: String in ["rain", "clear"]:
		Game.hold_weather("snow", 0)
		w.advance(looks["snow"], 60.0)
		Game.hold_weather(id, 0)
		for k in 30:
			w.advance(looks[id], 1.0)
		_check(w.snow < 0.005, "half a minute of tried %s clears it (%.3f)" % [id, w.snow])
	_check(w.wet < 0.01, "and the ground dries in the tried sun (%.2f)" % w.wet)
	Game.hold_weather("", 0)
	w.advance(looks["cloudy"], 600.0)
	var real := most * float(SnowPack.levels(Game.now())["keep"])
	_check(absf(w.snow - real) < 0.02, "let go, the snow is the real weather's again (%.3f of %.3f)" % [w.snow, real])
	w.free()
	Game.debug_time_offset = was_offset
	Season.set_region("", false)
	Season.active = false
	SurfaceWeather.forget_pack()
	var start := 1767225600   # (real play: two winter months by the hour)
	var lost := false
	var back := false
	var rained_up := false
	var bare := 0
	var last := float(SnowPack.levels(start, "Winter")["keep"])
	for h in range(1, WINTER_HOURS):
		var t := start + h * 3600
		var keep := float(SnowPack.levels(t, "Winter")["keep"])
		var look := Weather.current(t - 1800, "Winter", DayCycle.local_hour(t - 1800, DayCycle.device_bias_minutes()))
		lost = lost or keep < 0.15
		bare += 1 if keep < 0.15 else 0
		back = back or (keep > last + 0.1 and float(look.get("snow", 0.0)) > 0.0)
		rained_up = rained_up or (keep > last + 0.001 and float(look.get("rain", 0.0)) > 0.0
			and float(look.get("snow", 0.0)) <= 0.0)
		last = keep
	_check(lost, "a mild spell of real winter melts the snow away")
	_check(back, "and a snowfall brings it back")
	_check(not rained_up, "rain never adds to it")
	_check(bare < WINTER_HOURS * 0.25, "but a winter is mostly white (bare %d hours of %d)" % [bare, WINTER_HOURS])


## Snow with a shape over the day (owner, 15 Dec: one rate all day felt monotonous; light and slow in the morning,
## building towards night, today's rate the peak): never above the peak, at the peak exactly as made, lighter in the
## morning than late at night, smooth through the day, the same time the same on every phone.
func test_830_snow_falls_lightly_in_the_morning_and_peaks_at_night_as_made() -> void:
	var t0 := 1767225600
	var most := 0.0
	var last := Weather.intensity("snow", t0, 0.0)
	for m in 24 * 60:
		var hour := m / 60.0
		var i := Weather.intensity("snow", t0 + m * 60, hour)
		_check(i >= 0.0 and i <= 1.0, "never above the peak (%.2f at %.1f h)" % [i, hour])
		_check(absf(i - last) < 0.05, "smooth minute to minute (%.2f to %.2f at %.1f h)" % [last, i, hour])
		last = i
		most = maxf(most, Weather._day_curve(WeatherEvents.data("life")["snow"]["day"], hour))
	_eq(most, 1.0, "the day's curve reaches the peak")
	_check(Weather._day_curve(WeatherEvents.data("life")["snow"]["day"], 8.0)
		< Weather._day_curve(WeatherEvents.data("life")["snow"]["day"], 22.0) * 0.5, "the morning is light, the night full")
	_eq(Weather.intensity("snow", t0 + 999, 9.5), Weather.intensity("snow", t0 + 999, 9.5), "the same on every phone")
	_eq(Weather.intensity("clear", t0, 8.0), 1.0, "a weather with no life of its own is always at its peak")
	var fall := SnowFall.new()
	add_child(fall)
	fall._shape(1.0)
	var mat := (fall.draw_pass_1 as QuadMesh).surface_get_material(0) as ShaderMaterial
	var made: Dictionary = WeatherEvents.rule("snow", "fall")
	_eq(fall.speed_scale, 1.0, "at the peak the flakes fall as made")
	_eq(float(mat.get_shader_parameter("flake_share")), float(made["screen"]), "as big")
	_eq(float(mat.get_shader_parameter("sway")), float(made["sway"]), "swaying as much")
	fall._shape(0.0)
	_check(fall.speed_scale < 1.0 and float(mat.get_shader_parameter("flake_share")) < float(made["screen"])
		and float(mat.get_shader_parameter("sway")) > float(made["sway"]), "light snow: slower, finer, drifting more")
	fall.queue_free()


## Rain falls in the farm's 3D as drizzle, rain or heavy rain (owner, 15 Dec: the rain sheet's C, soft cozy dashes
## with rings where they land; drizzle, rain and heavy rain like real weather): drizzle slow, short and ringless
## next to rain, heavy rain fast, long and full; the rain weather between drizzle and rain over its day (drizzly
## mornings, the afternoon's showers the heaviest), a storm heavy rain; the old streaks on the screen gone from
## the 3D farm; the wet farm drying over `rain.dry_minutes`, not two and a half minutes.
func test_831_rain_falls_in_3d_as_drizzle_rain_or_heavy_rain() -> void:
	var kinds: Dictionary = WeatherEvents.rule("rain", "fall")["kinds"]
	var drizzle := RainFall.kind_at(float(kinds["drizzle"]["at"]))
	var rain := RainFall.kind_at(float(kinds["rain"]["at"]))
	var heavy := RainFall.kind_at(float(kinds["heavy"]["at"]))
	for k: String in kinds["rain"]:
		_eq(float(rain[k]), float(kinds["rain"][k]), "rain is the picked look exactly (%s)" % k)
	_check(float(drizzle["speed"]) < float(rain["speed"]) and float(rain["speed"]) < float(heavy["speed"]),
		"drizzle falls slowest, heavy rain fastest")
	_check(float(drizzle["length"]) < float(rain["length"]) and float(rain["length"]) < float(heavy["length"]),
		"drizzle is shortest, heavy rain longest")
	_check(float(drizzle["rings"]) < float(rain["rings"]) * 0.5, "drizzle hardly rings")
	_eq(float(heavy["drops"]), 1.0, "heavy rain has every drop the quality level allows")
	_eq(float(RainFall.kind_at(0.0)["drops"]), 0.0, "no rain, no drops")
	for level: String in ["low", "mid", "high", "ultra"]:
		var q: Dictionary = (DataFile.read("res://data/quality.json")["levels"] as Dictionary)[level]
		_check(q.has("rain_drops") and q.has("rain_rings"), "%s says how many drops and rings" % level)
	var t0 := 1767225600
	_check(Weather._day_curve(WeatherEvents.data("life")["rain"]["day"], 8.0)
		< Weather._day_curve(WeatherEvents.data("life")["rain"]["day"], 15.0) * 0.5, "mornings drizzle, afternoons pour")
	for m in 24 * 4:
		var look := Weather.current(t0 + m * 900, "Summer", m / 4.0, "rain")
		_check(float(look["rain"]) >= float(kinds["drizzle"]["at"]) - 0.01
			and float(look["rain"]) <= float(kinds["rain"]["at"]) + 0.001, "the rain weather: drizzle to rain")
	_eq(float(Weather.current(t0, "Summer", 15.0, "storm")["rain"]), float(kinds["heavy"]["at"]), "a storm pours")
	var fall := RainFall.new()
	add_child(fall)
	fall.shape(float(kinds["rain"]["at"]))
	_check(is_equal_approx(fall.drops.amount_ratio, float(kinds["rain"]["drops"])), "rain: its drops")
	_eq(fall.drops.speed_scale, 1.0, "falling as made")
	fall.shape(float(kinds["heavy"]["at"]))
	_check(fall.drops.speed_scale > 1.0, "heavy rain falls faster")
	fall.queue_free()
	_check(FileAccess.get_file_as_string("res://scripts/weather_layer.gd").contains("flat_rain"),
		"the old streaks on the screen are for the 2D world only")
	# drying
	var surface := SurfaceWeather.new()
	surface.wet = 1.0
	var dry := float(WeatherEvents.rule("rain", "dry_minutes")) * 60.0
	surface.advance({"rain": 0.0, "snow": 0.0}, dry * 0.5)
	_check(surface.wet > 0.3, "half the drying time on, the farm is still wet")
	surface.advance({"rain": 0.0, "snow": 0.0}, dry * 0.6)
	_eq(surface.wet, 0.0, "and dry by the end of it")
	surface.free()


## Wet surfaces (owner, 15 Dec: the rain surfaces sheet's B): every solid shader takes its wet look from the one
## place (shaders/wet.gdshaderinc: richer, a sky gloss, heavy rain's bounce), none keeps a copy of its own; and every
## global value any shader reads is one the project declares (a slip in project.godot renamed finish_grain, 15 Dec,
## and only a rendered picture showed it).
func test_832_one_wet_look_and_every_shader_global_declared() -> void:
	for f: String in ["paint3d.gdshader", "master_solid.gdshader", "wall3d.gdshader"]:
		var code := FileAccess.get_file_as_string("res://shaders/" + f)
		_check(code.contains("wet.gdshaderinc") and code.contains("wet_colour("), "%s is wet the shared way" % f)
		_check(not code.contains("0.22 * wetness"), "%s keeps no wet look of its own" % f)
	var ground := FileAccess.get_file_as_string("res://shaders/ground3d.gdshaderinc")
	_check(ground.contains("PUDDLE_MIRROR") and ground.contains("smoothstep(0.25, 0.6, clamp(rings("),
		"puddles mirror the sky, broken by crisp rings")
	var found := 0
	for f: String in DirAccess.get_files_at("res://shaders"):
		if not (f.ends_with(".gdshader") or f.ends_with(".gdshaderinc")):
			continue
		for line: String in FileAccess.get_file_as_string("res://shaders/" + f).split("\n"):
			if not line.begins_with("global uniform "):
				continue
			var words := line.split(" ", false)
			var name := words[3].trim_suffix(";")
			found += 1
			_check(ProjectSettings.has_setting("shader_globals/" + name), "%s reads %s: the project declares it" % [f, name])
	_check(found > 20, "the shaders' globals were found (%d)" % found)


## Snow and rain stop for some time (owner, 27 Dec: "why does it always snow?"): no spell goes on for days, and within
## one it falls in showers, the sky opening up between them, smoothly and the same on every phone.
func test_970_snow_and_rain_come_and_go() -> void:
	var length := Weather.block()
	var t0 := 1767225600 - 1767225600 % length
	var odds: Dictionary = Balance.d("weather.odds")
	var spells: Dictionary = Balance.d("weather.spells")
	for season: String in odds:
		for kind: String in spells:
			var run := 0
			var most := 0
			var fell := 0
			for b in 3000:
				var state := Weather.state_at(t0 + b * length, season, fposmod(b * 3.0, 24.0))
				run = run + 1 if str(Weather.SPELL_OF.get(state, "")) == kind else 0
				fell += 1 if run > 0 else 0
				most = maxi(most, run)
			_check(most <= int(spells[kind]["on"]), "%s: %s for %d blocks on end at most" % [season, kind, most])
			if kind == "snow":
				_eq(fell > 0, float((odds[season] as Dictionary).get("snow", 0.0)) > 0.0,
					"%s: it still snows where it can" % season)
	for state: String in ["snow", "rain"]:
		var falling := 0
		var paused := 0
		var last := Weather.shower(state, t0)
		var minutes := 24 * 60 * 10
		for m in minutes:
			var now := Weather.shower(state, t0 + m * 60)
			_check(absf(now - last) < 0.45, "%s eases off and on" % state)
			last = now
			falling += 1 if now >= 1.0 else 0
			paused += 1 if now <= 0.0 else 0
		_check(falling > minutes * 0.5, "%s falls most of a spell (%d of %d minutes)" % [state, falling, minutes])
		_check(paused > minutes * 0.1, "and holds off for a good part of it (%d)" % paused)
	# A pause in the snow: nothing falls, the sky's picture and name say so, and it is still a snowy spell for the rules.
	var seen := {}
	for b in 3000:
		var at := t0 + b * length + 1800 + (b % 12) * 600   # (all through a block, away from its edges)
		if Weather.state_at(at, "Winter", 13.5) != "snow":
			continue
		var w := Weather.current(at, "Winter", 13.5)
		if Weather.shower("snow", at) <= 0.0:
			seen["pause"] = true
			_eq([float(w["snow"]), w["seen"], w["state"]], [0.0, "partly_cloudy", "snow"], "a pause")
			_eq(w["name"], Weather.NAMES["partly_cloudy"], "by its name too")
		elif Weather.shower("snow", at) >= 1.0:
			seen["shower"] = true
			_check(float(w["snow"]) > 0.0 and w["seen"] == "snow", "a shower")
	_eq(seen.size(), 2, "both were met")
	_check(float(Weather.current(t0, "Winter", 22.0, "snow")["snow"]) > 0.0, "a weather tried by hand always falls")
