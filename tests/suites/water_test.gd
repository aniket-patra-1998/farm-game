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
	AnimalBehaviour.night = false
	AnimalBehaviour.rain = 0.0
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
	var shade: Transform3D = duck._shades._where[duck._shade_slot]
	_check(absf(shade.basis.x.y) < 0.001 and absf(shade.basis.z.y) < 0.001, "its shade lies flat all the same")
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
		sat += 1 if bird.behaviour.state == AnimalBehaviour.State.REST else 0
	_check(sat > 10 and bird.behaviour.offset == bird.behaviour.roost_at, "and sits there, not on the ice (%d)" % sat)
	AnimalBehaviour.frozen = false
	ShaderGlobals.reset()
	objects.queue_free()


func test_419_animals_drink_at_their_yards_trough() -> void:
	AnimalBehaviour.night = false
	AnimalBehaviour.rain = 0.0
	var spec := BuildingModel.spec("cow_shed", 1)
	var fp := Game.footprint("cow_shed")
	_eq(BuildingSpec.troughs(spec, fp).size(), 2, "a Cow Shed's yard has its water trough, and its food trough")
	# (A coop's hens drink too, owner 15 Dec, "logical" yards: a small waterer, shorter than a cow's trough.)
	var coop := BuildingModel.spec("chicken_coop", 1)
	var waterer := (coop["features"] as Array).filter(func(f: Dictionary) -> bool: return f["type"] == "water_trough")
	var trough := (spec["features"] as Array).filter(func(f: Dictionary) -> bool: return f["type"] == "water_trough")
	_check(waterer.size() == 1 and BuildingSpec.trough_size(waterer[0]).x < BuildingSpec.trough_size(trough[0]).x,
		"a Chicken Coop's is a small waterer")
	# At its place by the trough it stands turned to it, its head down to the water, lifting it now and then.
	var spots := YardLife.at_the("drink", spec, fp, BuildingFill.size_of("cow"))
	_check(spots.size() >= 2, "a cow has places to drink at (%d)" % spots.size())
	var cow := Animal3D.create(Game.item_data("cow"), AnimalBehaviour.new(AnimalRig.of(Game.item_data("cow")), 7,
		Vector2(14, 7)), Vector3(spots[0]["at"].x, 0, spots[0]["at"].y))
	add_child(cow)
	YardLife.give(cow, spots[0])
	cow.behaviour.settle()
	var drank := 0
	var looked := 0
	for step in 600:
		cow.behaviour.update(0.1)
		cow.update(0.1)
		drank += 1 if cow.behaviour.state == AnimalBehaviour.State.GRAZE else 0
		looked += 1 if cow.behaviour.state == AnimalBehaviour.State.LOOK else 0
	_check(drank > looked and looked > 0, "it drinks, looking up between (%d, %d)" % [drank, looked])
	_check(cow.behaviour.sip < 0.9 and cow.behaviour.offset == Vector2.ZERO, "to the water, not the ground, and stays")
	_check(absf(angle_difference(cow.heading, YardLife.TO_WATER)) < 0.01, "turned to the trough")
	var muzzle: Vector2 = spots[0]["at"] + Vector2(cos(cow.heading), -sin(cow.heading)) * cow.length() * YardLife.NOSE
	var pool := Rect2(BuildingSpec.troughs(spec, fp)[0], Vector2.ZERO).grow(BuildingSpec.trough_size(trough[0]).x / 2.0)
	_check(pool.has_point(muzzle), "its muzzle over the water")
	cow.free()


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
	# one camera under the water's plane (WaterMirror), on a quality level.
	var water := FileAccess.get_file_as_string("res://shaders/water3d.gdshader")
	var look := FileAccess.get_file_as_string("res://shaders/water_look.gdshaderinc")
	var ring := FileAccess.get_file_as_string("res://shaders/ring3d.gdshader")
	_check(look.contains("uniform sampler2D mirror") and water.contains("water_look") and ring.contains("water_look"),
		"the water and the rings on it show the one mirror's picture")
	_check(water.contains("night_lights"), "and the water the lamps' light at night")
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
	_check(mirror != null and mirror.source == world.camera and mirror.objects == world.objects,
		"the farm has one mirror, knowing its camera and what stands on it")
	if mirror != null:
		_eq(mirror.eye().cull_mask, WaterMirror.LAYER, "it sees only what is put on its layer")
		var lv := Quality.level()
		Quality.choose("low")
		await get_tree().process_frame
		_eq(float(DecorMotion.water().get_shader_parameter("mirror_on")), 0.0, "on low the water shows no mirror")
		Quality.choose(lv)
		await get_tree().process_frame
		_eq(float(DecorMotion.water().get_shader_parameter("mirror_on")), 1.0, "and has it back on mid")
	main.free()
	Game.reset_game()


func test_849_the_mirror_is_a_kept_picture_of_the_waters_in_view() -> void:
	# (owner, 22 Dec: the pond "looks even better but also is way cheaper"): the farm's camera never turns, so what
	# a water shows is drawn once and kept, framed on the waters in view, and nothing is drawn with none in view.
	var level := Quality.level()
	Quality.choose("mid")
	var pond := {"uid": 9851, "id": "small_pond", "row": 4, "col": 4, "t": Game.now()}
	var basin := {"uid": 9852, "id": "fountain", "row": 4, "col": 8, "t": Game.now()}
	var bench := {"uid": 9853, "id": "bench", "row": 7, "col": 4, "t": Game.now()}
	var cow := {"uid": 9854, "id": "cow", "row": 3, "col": 4, "t": Game.now()}
	var objects: Objects3D = await _world([pond, basin, bench, cow])
	var waters := objects.still_waters()
	_eq(waters.size(), 1, "the pond is a water at the ground's level, the fountain's basin is not")
	_check(waters.size() == 1 and Rect2(4, 4, 2, 2).grow(0.1).encloses(waters[0]), "lying in the pond's own plot")
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(camera)
	camera.size = 10.0
	camera.global_transform = Transform3D(Basis.looking_at(IsoProjection.forward()),
		Vector3(5, 0, 5) - IsoProjection.forward() * 40.0)
	var mirror := WaterMirror.new()
	mirror.source = camera
	mirror.objects = objects
	add_child(mirror)
	mirror.set_process(false)   # (its frames are played here, by hand)
	var known := objects._waters
	objects._waters = {}   # (a farm goes up over many frames: its pond is not there at the first look)
	mirror._process(0.1)
	_eq(mirror.drawn, 0, "no pond standing yet: nothing is drawn")
	objects._waters = known
	mirror._process(WaterMirror.LOOK)
	_eq(mirror.drawn, 1, "a pond in view: its picture is drawn")
	_check(mirror.framed().is_equal_approx(waters[0]), "framed on the pond alone")
	var eye := mirror.eye()
	# (23 Dec: the phones' renderer refuses a picture that is shown in the drawing of itself; the waters are in it.)
	var drawing := eye.get_viewport().get_texture()
	_check(mirror.shown() != drawing, "the waters show the other picture while this one is drawn")
	mirror._process(0.0)
	for m: ShaderMaterial in [DecorMotion.pond_water(), DecorMotion.water(), WaterRings.material()]:
		_eq(m.get_shader_parameter("mirror"), drawing, "and this one once it is ready")
	_check(eye.global_position.y < 0.0 and eye.global_transform.basis.z.y < 0.0, "by an eye under the water, looking up")
	var hits: Variant = Plane(Vector3.UP, WaterMirror.PLANE).intersects_ray(eye.global_position,
		-eye.global_transform.basis.z)
	_check(hits != null and Vector2(hits.x, hits.z).distance_to(waters[0].get_center()) < 0.01, "at the pond's middle")
	# A thing above the water is in the picture exactly where the water shows it: its mirror image under the plane
	# is the ground point the shader looks up, by the eye's own axes (shaders/water3d).
	var water: ShaderMaterial = DecorMotion.pond_water()
	var from: Vector3 = water.get_shader_parameter("eye_at")
	var right: Vector3 = water.get_shader_parameter("eye_right")
	var up: Vector3 = water.get_shader_parameter("eye_up")
	var span: Vector2 = water.get_shader_parameter("eye_span")
	var over := waters[0].get_center()
	for thing: Vector3 in [Vector3(over.x, 0.3, over.y), Vector3(over.x - 0.4, 0.5, over.y - 0.3)]:
		var below := Vector3(thing.x, 2.0 * WaterMirror.PLANE - thing.y, thing.z)
		var on_water: Vector3 = Plane(Vector3.UP, WaterMirror.PLANE).intersects_ray(below, -IsoProjection.forward())
		var want := Vector2(0.5 + (on_water - from).dot(right) / span.x, 0.5 - (on_water - from).dot(up) / span.y)
		var got := eye.unproject_position(thing) / Vector2((eye.get_viewport() as SubViewport).size)
		_check(want.distance_to(got) < 0.02, "the picture lines up with the water (%s, wanted %s)" % [got, want])
	camera.global_position += camera.global_transform.basis.x * 1.5
	camera.size = 8.0
	for k in 10:
		mirror._process(0.1)
	_eq(mirror.drawn, 1, "sliding and zooming with the pond in view draws nothing again")
	mirror._process(WaterMirror.KEEP)
	_eq(mirror.drawn, 2, "a picture grown old is drawn again")
	ShaderGlobals.set_value(&"dark", 0.5)
	mirror._process(0.1)
	_eq(mirror.drawn, 3, "and so is one the light has left behind")
	Game.objects_updated()
	mirror._process(0.1)
	_eq(mirror.drawn, 3, "a change to the farm waits till what was placed has landed")
	mirror._process(WaterMirror.SETTLE)
	_eq(mirror.drawn, 4, "then it is drawn")
	var aimed := camera.global_transform
	camera.global_transform = Transform3D(Basis.IDENTITY, aimed.origin)
	_check(not mirror.in_view().has_area(), "nor by a camera not aimed at the farm yet (its first frame)")
	camera.global_transform = aimed
	camera.global_position += camera.global_transform.basis.x * 60.0
	mirror._process(WaterMirror.KEEP)
	_eq(mirror.drawn, 4, "with no water in view nothing is drawn")
	# What stands still by the water is in it; an animal, a sign or a pond's own life is not.
	var on := func(n: Node) -> bool:
		return n.find_children("*", "GeometryInstance3D", true, false).any(func(g: GeometryInstance3D) -> bool:
			return g.layers & WaterMirror.LAYER != 0)
	_check(on.call(objects.decor), "the bench by it is mirrored")
	_check(not on.call(objects._views[9854]["node"]), "the cow, who walks on, is not")
	_check(not on.call(objects.ready_marks_node()) and objects.ready_marks_node().layers & WaterMirror.LAYER == 0,
		"nor a ready sign")
	mirror.free()
	camera.free()
	objects.free()
	ShaderGlobals.reset()
	Quality.choose(level)
	Game.reset_game()


func test_869_the_water_shows_the_hours_sky() -> void:
	# (owner, 23 Dec: "too pale .. not elegant and lively": a low sun's colours and a grey day now lie in it)
	var mirror := WaterMirror.new()
	add_child(mirror)
	var told := func(m: ShaderMaterial) -> Color: return m.get_shader_parameter("sky_low")
	mirror.set_sky(Color.BLUE, Color.ORANGE, 0.0, Vector3(1.0, 1.0, 0.0))
	for m: ShaderMaterial in [DecorMotion.water(), DecorMotion.pond_water(), WaterRings.material()]:
		_eq(told.call(m), Color.ORANGE, "every water and its rings know the hour's sky")
		_check((m.get_shader_parameter("sun_way") as Vector2).is_equal_approx(Vector2.RIGHT), "and where the sun is")
	mirror.set_sky(Color.BLUE, Color.ORANGE.lerp(Color.RED, WaterMirror.SKY_STEP), 0.0, Vector3(1.0, 1.0, 0.0))
	_eq(told.call(DecorMotion.water()), Color.ORANGE, "a change nobody could see is not told")
	mirror.set_sky(Color.BLUE, Color.ORANGE, 0.0, Vector3(1.0, 1.0, 0.0), Vector3(0.2, 0.2, 0.3))
	_eq(DecorMotion.water().get_shader_parameter("daylight"), Vector3(0.2, 0.2, 0.3),
		"it lights itself by the hour's light")
	mirror.set_sky(Color.BLUE, Color.ORANGE, 1.0, Vector3(1.0, 1.0, 0.0))
	_check(told.call(DecorMotion.water()).s < Color.ORANGE.s * 0.7, "under cloud it is grey")
	var day := DayCycle.sample(12.0)
	mirror.set_sky(day["top"], day["horizon"], 0.0, Vector3(0.6, 1.0, -0.8))
	mirror.free()


func test_870_a_swimmer_floats_by_its_back_and_shows_in_the_water() -> void:
	# (23 Dec: sunk by its whole height, a swan lay under the water with only its neck out)
	var was := Animal3D.in_water
	Animal3D.in_water = true
	for id in ["duck", "goose", "swan"]:
		var bird := Animal3D.create(Game.item_data(id), null, Vector3.ZERO)
		add_child(bird)
		var back := Animal3D._back_of(id) * bird._size
		var above := back - bird._draught() - WaterMirror.PLANE
		_check(absf(above - back * (1.0 - Animal3D.WATERLINE)) < 0.01,
			"%s: a good part of its body is out (%.3f)" % [id, above])
		var tall := Animal3D.file_height(id) * bird._size
		_check(back > 0.0 and back < tall * 0.75, "%s: its back is not its head" % id)
		_eq(bird._file_mesh.material_overlay, null, "%s: ashore nothing of it shows in the water" % id)
		bird.afloat = true
		for k in 60:
			bird.update(0.05)
		_eq(bird._file_mesh.material_overlay, DecorMotion.swimmer(), "%s: afloat its image does" % id)
		bird.small = true
		bird.update(0.05)
		_eq(bird._file_mesh.material_overlay, null, "%s: not from far off" % id)
		bird.small = false
		Animal3D.in_water = false
		bird.update(0.05)
		_eq(bird._file_mesh.material_overlay, null, "%s: nor on low" % id)
		Animal3D.in_water = true
		bird.free()
	Animal3D.in_water = was


func test_871_a_swimmer_rises_and_beats_its_wings_now_and_then() -> void:
	# (owner, 23 Dec: "occasionally they flap wings in the water")
	var was_night := AnimalBehaviour.night
	var was_rain := AnimalBehaviour.rain
	AnimalBehaviour.night = false   # (whatever the hour here: after dark it slept, and the test failed every evening)
	AnimalBehaviour.rain = 0.0
	var beats := func(on_water: bool) -> Vector2i:   # (how often it began, how many strokes)
		var mind := AnimalBehaviour.new(AnimalRig.of(Game.item_data("duck")), 5, Vector2(14, 7))
		mind.on_water = on_water
		mind.habit = "stand"
		var out := Vector2i.ZERO
		var was := false
		for k in 12000:   # (ten minutes)
			mind.update(0.05)
			var now := mind.state == AnimalBehaviour.State.FLAP
			out.x += int(now and not was)
			out.y += int(mind.struck)
			was = now
		return out
	var swims: Vector2i = beats.call(true)
	_check(swims.x >= 3 and swims.x <= 30, "on the water, now and then (%d in ten minutes)" % swims.x)
	_check(swims.y >= swims.x * 2, "each time a few strokes, each with its splash (%d)" % swims.y)
	_eq((beats.call(false) as Vector2i).x, 0, "one that keeps its place ashore does not")
	AnimalBehaviour.night = was_night
	var bird := Animal3D.create(Game.item_data("duck"), null, Vector3.ZERO)
	add_child(bird)
	bird.float_share = 1.0
	var pose := AnimalPose.rest()
	bird._pose_file(pose)
	var low := bird._body.position.y
	pose.tall = 1.0
	bird._pose_file(pose)
	_check(bird._body.position.y > low + 0.01, "it rises out of the water as it does")
	bird.free()
	AnimalBehaviour.night = was_night
	AnimalBehaviour.rain = was_rain


## A stroke of its wings on the water is one splash, however many frames pass before it thinks again (review, 23 Dec:
## on low each made two, and one out of sight more).
func test_876_a_stroke_on_the_water_is_told_once() -> void:
	var bird := Animal3D.create(Game.item_data("duck"), AnimalBehaviour.new(AnimalRig.of(Game.item_data("duck")), 5,
		Vector2(14, 7)), Vector3.ZERO)
	add_child(bird)
	bird.afloat = true
	bird.behaviour.struck = true
	_eq([bird.take_stroke(), bird.take_stroke()], [true, false], "one splash a stroke")
	bird.behaviour.struck = true
	bird._in_view = false
	_check(not bird.take_stroke() and not bird.behaviour.struck, "none where nobody sees it, nor when it comes back")
	bird.free()


func test_879_the_small_birds_are_the_farms_own_and_light() -> void:
	# (owner, 23 Dec, of the small extras: "make them look better and also lighter for the game at the same time")
	for one: Array in [["bluebird", WildBird.SPREAD, false], ["goldfinch", WildBird.SPREAD, false],
			["hummingbird", WildBird.SPREAD, false], ["duck", WildBird.FOLDED, true]]:
		var bird := WildBird.light(one[0], 1.0, one[1], one[2])
		_check(bird != null, "%s: its file is there" % one[0])
		var mi: MeshInstance3D = bird.get_child(0)
		var triangles: int = mi.mesh.surface_get_array_index_len(0) / 3
		_check(triangles > 200 and triangles <= WildBird.MOST_LIGHT, "%s: light (%d triangles)" % [one[0], triangles])
		_eq(mi.mesh.get_surface_count(), 1, "%s: one draw" % one[0])
		if one[2]:
			_check(mi.mesh.get_aabb().position.y > -0.2, "%s: no legs under the water" % one[0])
		bird.free()
	var pond := DecorModel.build(Game.item_data("small_pond"), Game.footprint("small_pond"), {})
	var moving := pond.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool:
		var mat := m.material_override as ShaderMaterial
		return mat != null and mat.shader.resource_path == DecorMotion.ORBIT_SHADER)
	_eq(moving.size(), 2, "two ducks on the small pond, a draw each")
	pond.free()
	var life := PondLife.create(Vector3.ZERO, Vector2.ONE, 1)
	var was: float = ShaderGlobals.value(&"dark", 0.0)
	ShaderGlobals.set_value(&"dark", 0.0)
	life._look()
	_check(not life.visible, "by day nothing is drawn over a pond")
	ShaderGlobals.set_value(&"dark", 1.0)
	life._look()
	_check(life.visible, "by night its fireflies are")
	ShaderGlobals.set_value(&"dark", was)
	life.free()
