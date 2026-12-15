extends TestSuite
## The weather's moments (docs/WEATHER.md, data/weather.json): lightning only in a storm and as often as the
## data says, thunder for every strike, a bolt and a flash in 3D, fog that begins past the farm, and the rain's
## sound only while it rains.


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
