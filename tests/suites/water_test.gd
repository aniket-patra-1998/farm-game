extends TestSuite
## Water (our own touch): where a thing's water is, what lives at a pond, birds that swim and dabble, the rings
## on it, the weather on it, and animals that drink.


## The 3D farm with `things` standing on it, settled.
func _world(things: Array) -> Objects3D:
	Game.saving_enabled = false
	Game.reset_game()
	ShaderGlobals.reset()
	Game.farm_size = 24
	Game.set_objects([])
	for o: Dictionary in things:
		Game.add_object(o)
	var objects := Objects3D.new()
	add_child(objects)
	await Objects3D.until_settled(get_tree(), 600)
	objects.sync()
	return objects


func test_417_a_pond_is_found_and_comes_to_life_and_a_tap_on_water_splashes() -> void:
	var pond := {"uid": 9601, "id": "small_pond", "row": 2, "col": 2, "t": Game.now()}
	var basin := {"uid": 9602, "id": "fountain", "row": 2, "col": 8, "t": Game.now()}
	var bench := {"uid": 9603, "id": "bench", "row": 8, "col": 2, "t": Game.now()}
	var objects: Objects3D = await _world([pond, basin, bench])
	var found: Dictionary = objects._views[9601]["water"]
	_check(bool(found.get("pond", false)), "the small pond's water is found, and it is a pond")
	_check((found["reach"] as Vector2).x > 0.5 and absf((found["at"] as Vector3).x) < 0.2,
		"in the middle of its plot, most of its width")
	_check(not bool(objects._views[9602]["water"].get("pond", true)), "the fountain's is a basin, not a pond")
	_check((objects._views[9603]["water"] as Dictionary).is_empty(), "a bench has no water")
	var lives := func(uid: int) -> int:
		return (objects._views[uid]["node"] as Node3D).find_children("*", "PondLife", true, false).size()
	_eq([lives.call(9601), lives.call(9602), lives.call(9603)], [1, 0, 0], "only the pond has a pond's life")
	# A tap on water splashes: rings on it. Not beside water, and not on ice.
	var rings := objects.rings_node()
	objects.splash(9603, Vector3(2.5, 0, 8.5))
	_eq(rings.live(), 0, "a tap on a bench splashes nothing")
	objects.splash(9601, Vector3(3.0, 0, 3.0))
	_eq(rings.live(), WaterRings.SPLASH.size(), "a tap on the pond: a splash's rings")
	rings.advance(WaterRings.SPLASH_LIFE + 0.5)
	_check(rings.live() == 0 and not rings.is_processing(), "they spread and are gone, and the layer sleeps")
	ShaderGlobals.set_value(&"water_ice", 1.0)
	objects.splash(9601, Vector3(3.0, 0, 3.0))
	_eq(rings.live(), 0, "frozen over: no splash")
	ShaderGlobals.reset()
	objects.queue_free()


func test_418_birds_on_a_pond_swim_low_and_dabble_and_stand_on_its_ice() -> void:
	var home := {"uid": 9611, "id": "duck_pond", "row": 2, "col": 2, "t": Game.now(), "level": 1, "inside": {"duck": 6}}
	var objects: Objects3D = await _world([home])
	var fill := objects.fill_of(9611)
	_check(not fill._water.is_empty(), "the Duck Pond's yard knows its pond")
	fill._swim(0.1)
	var swimmers := fill.residents.filter(func(a: Animal3D) -> bool: return a.afloat)
	_check(swimmers.size() > 0, "ducks over the water are afloat (%d of %d)" % [swimmers.size(), fill.residents.size()])
	var duck: Animal3D = swimmers[0]
	for step in 20:
		duck.update(0.1)
	_check(duck.float_share > 0.99 and duck.position.y < -0.01, "it settles low in the water, its legs under")
	_check(is_zero_approx(duck.rotation.z), "and sits level while it is not feeding")
	duck.behaviour.state = AnimalBehaviour.State.GRAZE
	duck.behaviour.pose.head = 1.0
	for step in 20:
		duck.update(0.1)
	_check(duck.rotation.z < -1.0, "feeding, it tips forward: head under, tail up")
	duck.behaviour.state = AnimalBehaviour.State.SLEEP
	for step in 20:
		duck.update(0.1)
	_check(is_zero_approx(duck.rotation.z), "asleep with its head low, it does not go under")
	# Swimmers leave rings on the water, each in its turn.
	var rings := objects.rings_node()
	fill._swim(0.0)
	var afloat := 0
	for a: Animal3D in fill.residents:
		a.float_share = 1.0 if a.afloat else 0.0
		afloat += 1 if a.afloat else 0
	rings.advance(60.0)   # (whatever was on the water while the farm settled is gone)
	fill._wake_in = 0.0
	for turn in BuildingFill.WAKE_TURNS:
		fill._swim(BuildingFill.WAKE_EVERY + 0.01)
	_eq(rings.live(), afloat, "one ring from each swimmer over a round of turns")
	# Frozen over, they stand on the ice.
	ShaderGlobals.set_value(&"water_ice", 1.0)
	fill._swim(0.1)
	_check(not fill.residents.any(func(a: Animal3D) -> bool: return a.afloat), "on ice nobody swims")
	# ..and they go and sit it out on the bank, where they roost (owner, 5 Dec).
	AnimalBehaviour.frozen = true
	var bird: Animal3D = fill.residents[0]
	bird.behaviour.offset = Vector2.ZERO
	bird.behaviour._choose_next()
	_check(bird.behaviour.state == AnimalBehaviour.State.WALK and bird.behaviour._to_roost,
		"a pond bird on a frozen day walks to the bank")
	bird.behaviour.offset = bird.behaviour.roost_at
	var sat := 0
	for k in 40:
		bird.behaviour._choose_next()
		sat += 1 if bird.behaviour.state == AnimalBehaviour.State.SLEEP else 0
	_check(sat > 10 and bird.behaviour.offset == bird.behaviour.roost_at, "and sits there, not on the ice (%d)" % sat)
	AnimalBehaviour.frozen = false
	ShaderGlobals.reset()
	objects.queue_free()


func test_419_animals_with_a_trough_near_go_to_it_and_drink() -> void:
	var spec := BuildingModel.spec("cow_shed", 1)
	var fp := Game.footprint("cow_shed")
	_eq(BuildingSpec.troughs(spec, fp).size(), 1, "a Cow Shed's yard has its water trough")
	# (A coop's hens drink too, owner 15 Dec, "logical" yards: a small waterer, shorter than a cow's trough.)
	var coop := BuildingModel.spec("chicken_coop", 1)
	var waterer := (coop["features"] as Array).filter(func(f: Dictionary) -> bool: return f["type"] == "water_trough")
	var trough := (spec["features"] as Array).filter(func(f: Dictionary) -> bool: return f["type"] == "water_trough")
	_check(waterer.size() == 1 and BuildingSpec.trough_size(waterer[0]).x < BuildingSpec.trough_size(trough[0]).x,
		"a Chicken Coop's is a small waterer")
	var mind := AnimalBehaviour.new(AnimalRig.of(Game.item_data("cow")), 7, Vector2(14, 7))
	mind.offset = Vector2.ZERO
	var drank := false
	for step in 4000:
		mind.update(0.1)
		drank = drank or mind.drinking
	_check(not drank, "with no water near, a cow never goes to drink")
	mind.drink_at = Vector2(30, 6)
	var nearest := INF
	for step in 4000:
		mind.update(0.1)
		if mind.drinking:
			drank = true
			nearest = minf(nearest, mind.offset.distance_to(mind.drink_at))
			_check(mind.state == AnimalBehaviour.State.GRAZE, "while it drinks its head is down")
			break
	_check(drank and nearest < 1.0, "with a trough near, it walks to it and drinks (within %.1f px)" % nearest)


func test_420_the_weather_shows_on_the_water() -> void:
	ShaderGlobals.reset()
	var weather := SurfaceWeather.new()
	weather.advance({"rain": 0.7}, 10.0)
	_check(float(ShaderGlobals.value(&"rain")) > 0.9, "rain is told to the water at once, for its rings")
	weather.advance({}, 10.0)
	_check(float(ShaderGlobals.value(&"rain")) < 0.1, "and stops with the rain, while the farm is still wet")
	_check(weather.wet > 0.1, "(the wetness lingers)")
	_check(ItemIcons.MOODS.has(&"rain"), "a picture of a thing is never kept from a rainy moment")
	_check(not PondLife.frozen(), "open water on a day without snow")
	ShaderGlobals.set_value(&"water_ice", 1.0)
	_check(PondLife.frozen(), "snow lying: ponds are frozen over")
	ShaderGlobals.reset()
	weather.free()


func test_844_still_water_mirrors_the_farm() -> void:
	# The anime water (owner, 17 Dec: "I like the water"): every still water mirrors the farm above it through
	# one camera under the water's plane (WaterMirror), the ground left out of what it sees, on a quality level.
	var water := FileAccess.get_file_as_string("res://shaders/water3d.gdshader")
	_check(water.contains("uniform sampler2D mirror") and water.contains("night_lights"),
		"the water shows the mirror's picture and the lamps' light at night")
	_check(not bool(Quality.value("water_mirror", "low")) and bool(Quality.value("water_mirror", "mid")),
		"low goes without the mirror, a phone's mid has it")
	_check(ModelKit.GROUND_LAYER & 1 == 0, "the ground is on its own layer, not the first")
	_check(FileAccess.get_file_as_string("res://shaders/yard3d.gdshader").contains("CAMERA_POSITION_WORLD.y < 0.0"),
		"a yard under the water's plane is hidden from the mirror's eye")
	Game.reset_game()
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	var world: Farm3D = main.get("world_3d")
	if world == null:
		main.free()
		_check(false, "the farm is drawn in 3D")
		return
	var mirror: WaterMirror = world.water_mirror
	_check(mirror != null and mirror.source == world.camera, "the farm has one mirror following its camera")
	if mirror != null:
		var eye := mirror.eye()
		_check(eye.cull_mask & ModelKit.GROUND_LAYER == 0 and eye.cull_mask & ModelKit.NIGHT_LAYER == 0,
			"the mirror sees past the ground and the light pools on it")
		_check(eye.cull_mask & 1 != 0, "and sees everything standing on the farm")
		_check((eye.global_transform.basis.z.y > 0.0) == (world.camera.global_transform.basis.z.y < 0.0),
			"looking up where the farm's camera looks down")
		_check(not mirror.drawing(), "no water on the farm: its picture is not drawn")
		_eq(float(DecorMotion.water().get_shader_parameter("mirror_on")), 0.0, "nor asked for")
		Game.add_object({"uid": Game.next_uid, "id": "small_pond", "row": 6, "col": 6, "t": Game.now()})
		for frame in 200:   # (until it is built)
			if world.objects.still_waters().is_empty():
				await get_tree().process_frame
		_eq(world.objects.still_waters().size(), 1, "a pond is still water")
		var mid := world.objects.still_waters()[0]
		var over := (mid[0] + mid[2]) / 2.0
		var cam := Camera3D.new()   # (the test's own, so the farm's 2D view does not move it back)
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = 12.0
		cam.basis = world.camera.global_transform.basis
		main.add_child(cam)
		cam.global_position = over + cam.basis * Vector3(3.0, 1.5, 60.0)   # (the pond off the middle of the screen)
		cam.current = true
		mirror.source = cam
		await get_tree().process_frame
		await get_tree().process_frame
		_check(mirror.drawing(), "with the pond on the screen it is drawn")
		_check(mirror.seen().get_area() < 0.5, "only the part of the screen the pond is in (%s)" % mirror.seen())
		# A thing above the water is in the picture exactly where the water shows it: its mirror image under the
		# plane, as the farm's camera sees it, left and right swapped, inside the window.
		var part: Vector2 = DecorMotion.pond_water().get_shader_parameter("mirror_part")
		var from: Vector2 = DecorMotion.pond_water().get_shader_parameter("mirror_from")
		var screen := cam.get_viewport().get_visible_rect().size
		var picture := Vector2((eye.get_viewport() as SubViewport).size)
		for thing: Vector3 in [over + Vector3(0, 0.3, 0), over + Vector3(-0.6, 0.9, -0.4), over + Vector3(0.5, 0.1, 0.2)]:
			var below := Vector3(thing.x, 2.0 * WaterMirror.PLANE - thing.y, thing.z)
			var shown := cam.unproject_position(below) / screen
			var want := (Vector2(1.0 - shown.x, shown.y) - from) / part
			var got := eye.unproject_position(thing) / picture
			_check(want.distance_to(got) < 0.02, "the picture lines up with the water (%s, wanted %s)" % [got, want])
		cam.global_position += cam.basis * Vector3(200.0, 0, 0)
		await get_tree().process_frame
		await get_tree().process_frame
		_check(not mirror.drawing(), "looking away from it, it is not")
		cam.global_position -= cam.basis * Vector3(200.0, 0, 0)
		await get_tree().process_frame
		await get_tree().process_frame
		_eq(WaterMirror.window_for(Rect2(0.9, 0.4, 0.1, 0.3)), Rect2(0.75, 0.4, 0.25, 0.5),
			"its window grows in steps and stays on the screen")
		var lv := Quality.level()
		Quality.choose("low")
		await get_tree().process_frame
		_eq(float(DecorMotion.water().get_shader_parameter("mirror_on")), 0.0, "on low the water shows no mirror")
		Quality.choose(lv)
		await get_tree().process_frame
		_eq(float(DecorMotion.water().get_shader_parameter("mirror_on")), 1.0, "and has it back on mid")
	main.free()
	Game.reset_game()
