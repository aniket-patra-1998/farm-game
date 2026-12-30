extends TestSuite
## The farm at night (owner, 3 Dec): every fire and lamp throws its light on the ground round it (LightPools,
## from the catalog's `light` and a building's lantern posts), a fire's wavering; gold is drawn as metal that keeps
## a lustre of its own after dark (ModelKit.gold, finish_gold); and a model kept or read from a file shares the
## kit's own pools of light, so they follow the hour.

const LAMP_SHADER := "res://shaders/lamp3d.gdshader"


func _fresh() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.farm_size = 24
	Game.set_objects([])


func _put(id: String, row: int, col: int, extra := {}) -> Dictionary:
	var o := {"uid": Game.next_uid, "id": id, "row": row, "col": col, "t": Game.now()}
	o.merge(extra, true)
	Game.next_uid += 1
	Game.add_object(o)
	return o


## Every glowing part (shaders/lamp3d) in decoration `id`'s model: [any, any a fire's].
func _glows_in(id: String) -> Array:
	var it := Game.item_data(id)
	var model := DecorModel.build(it, Game.footprint(id), {"uid": -1, "id": id, "row": 0, "col": 0})
	var lit := false
	var fire := false
	if model == null:
		return [false, false]
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for k in (mi.mesh.get_surface_count() if mi.mesh != null else 0):
			var m := mi.get_active_material(k) as ShaderMaterial
			if m != null and m.shader != null and m.shader.resource_path == LAMP_SHADER:
				lit = true
				fire = fire or float(m.get_shader_parameter("fire")) > 0.5
	model.free()
	return [lit, fire]


func test_714_every_decoration_with_a_flame_or_a_lamp_throws_its_light_and_a_fire_wavers() -> void:
	_fresh()
	var checked := 0
	for id: String in Game.items:
		var it := Game.item_data(id)
		if str(it.get("kind", "")) != "decor" or it.get("landmark", false) or it.has("like"):
			continue
		var glows := _glows_in(id)
		var light: Dictionary = it.get("light", {})
		if glows[0]:
			checked += 1
			_check(not (light.get("pools", []) as Array).is_empty(), "%s has a flame or a lamp: it lights the ground" % id)
			_eq(bool(light.get("fire", false)), bool(glows[1]), "%s's light is a fire's exactly when it burns" % id)
	_check(checked >= 3, "the bonfire, the lamp post and the ranch arch at least (%d found)" % checked)


func test_715_light_pools_lie_round_what_gives_light_turned_with_it_and_a_yards_lanterns() -> void:
	_fresh()
	var fire := LightPools.pools_of(_put("bonfire", 5, 5))
	_eq(fire.size(), 1, "a bonfire throws one pool")
	_eq([(fire[0][0] as Vector3).x, (fire[0][0] as Vector3).z, fire[0][2]], [5.5, 5.5, true],
		"round its middle, a fire's")
	_check(float(fire[0][1]) > 2.0, "wide: it lights the ground well past its own tile")
	var arch := LightPools.pools_of(_put("farm_arch", 10, 10))
	_eq(arch.size(), 2, "a ranch arch: a pool under each lantern")
	_check(absf((arch[0][0] as Vector3).x - 10.5) < 0.01, "along its way through (not turned)")
	var turned := LightPools.pools_of(_put("farm_arch", 12, 12, {"turn": 1}))
	_check(absf((turned[0][0] as Vector3).z - 12.5) < 0.01 and absf((turned[0][0] as Vector3).x - 12.5) > 0.3,
		"turned across: its lanterns' pools turn with it")
	_eq(LightPools.pools_of(_put("hay_bale", 3, 3)).size(), 0, "a hay bale gives no light")
	var shed := {"uid": 9500, "id": "cow_shed", "row": 15, "col": 15, "t": 0, "level": 1, "inside": {}}
	_eq(LightPools.pools_of(shed).size(), 0, "a small dairy has no lantern posts")
	shed["level"] = Game.max_level("cow_shed")
	_check(LightPools.pools_of(shed).size() >= 2, "at its top size its yard's lantern posts light the ground")


func test_716_the_farms_pools_are_a_few_batches_on_the_nights_layer() -> void:
	_fresh()
	var pools := LightPools.new()
	add_child(pools)
	_put("bonfire", 2, 2)
	_put("bonfire", 2, 6)
	_put("lamp_post", 6, 2)
	pools.rebuild()
	var batches := pools.find_children("*", "MultiMeshInstance3D", false, false)
	_eq(batches.size(), 4, "lamps, fires, what lamps and homes spill, and the glow in the air: for the whole farm")
	var counts := {}
	for b: MultiMeshInstance3D in batches:
		counts[b.material_override] = b.multimesh.instance_count
		_eq(b.layers, ModelKit.NIGHT_LAYER, "drawn on the night's layer only")
		_eq(b.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "light casts no shadow")
	_eq(counts.get(ModelKit.fire_glow_material(), -1), 2, "two fires")
	_eq(counts.get(ModelKit.glow_material(), -1), 1, "one lamp")
	_eq(counts.get(ModelKit.spill_material(), -1), 1, "its wide light (a fire's own pool is wide already)")
	_eq(counts.get(ModelKit.halo_material(), -1), 1, "and the glow round it")
	pools.free()


func test_717_gold_is_metal_that_merges_and_a_kept_model_shares_the_kits_light() -> void:
	_check(ModelKit.shine_of(ModelKit.gold()) >= 0.97, "gold is paint at the top of the shine scale")
	_check(ModelKit.is_coatable(ModelKit.gold(Color("#d6a531"))),
		"so it merges with a model's other paint: no draw of its own")
	var sign := DecorModel.build(Game.item_data("mastery_sign"), Vector2i.ONE, {"uid": -1, "id": "mastery_sign",
		"row": 0, "col": 0})
	var golden := false
	for mi: MeshInstance3D in sign.find_children("*", "MeshInstance3D", true, false):
		for k in (mi.mesh.get_surface_count() if mi.mesh != null else 0):
			var m := mi.get_active_material(k)
			if m == ModelKit.coat():
				var colours: PackedColorArray = mi.mesh.surface_get_arrays(k)[Mesh.ARRAY_COLOR]
				golden = golden or Array(colours).any(func(c: Color) -> bool: return c.a >= 0.97)
			elif m is ShaderMaterial and ModelKit.is_coatable(m):
				golden = golden or ModelKit.shine_of(m) >= 0.97
	sign.free()
	_check(golden, "a mastery sign's cap is gold")
	var kept := ModelKit.fire_glow_material().duplicate() as ShaderMaterial
	kept.resource_name = ModelKit.LIVE_FIRE_GLOW
	_check(ModelStore._one_of(kept) == ModelKit.fire_glow_material(), "a kept model's fire light is the kit's own")
	var window := ModelKit.glow_material().duplicate() as ShaderMaterial
	window.resource_name = ModelKit.LIVE_GLOW
	window.set_shader_parameter("strength", 0.0)
	_check(ModelStore._one_of(window) == ModelKit.glow_material(), "and its windows' light follows the hour")


func test_718_lit_windows_lamps_and_fires_light_what_stands_near_them_the_nearest_to_the_view() -> void:
	_fresh()
	var shed := {"uid": 9600, "id": "cow_shed", "row": 4, "col": 4, "t": 0, "level": 1, "inside": {}}
	var lit := LightPools.lights_of(shed)
	_eq(lit.size(), 2, "a lit building lights what is near its door and its windows")
	_check(lit.all(func(l: Array) -> bool: return float(l[1]) > 1.0 and not l[3]), "far enough to reach, steady")
	shed["construction"] = {}
	_eq(LightPools.lights_of(shed).size(), 0, "a frame going up gives no light")
	var fire := LightPools.lights_of(_put("bonfire", 10, 10))
	_eq(fire.size(), 1, "a bonfire lights what is round it")
	_check(fire[0][3] and (fire[0][0] as Vector3).y > 0.0, "a fire's, from a little above the ground")
	_eq(LightPools.lights_of(_put("hay_bale", 2, 2)).size(), 0, "a hay bale gives none")
	# The shaders get the lights nearest the view, only at night, as many as the quality level allows.
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(10.5, 8, 18)
	cam.look_at(Vector3(10.5, 0, 10.5))
	cam.make_current()
	var pools := LightPools.new()
	add_child(pools)
	for c in range(0, 24, 2):
		_put("lamp_post", 20, c)
	pools.rebuild()
	ShaderGlobals.set_value(&"dark", 1.0)
	pools._choose_lights()
	var most := mini(int(Quality.value("night_lights")), LightPools.NIGHT_MOST)
	_eq(int(ShaderGlobals.value(&"night_light_count")), mini(most, 13), "the nearest lights, at most the level's")
	if most > 0:
		var first: Color = pools._picture.get_pixel(0, 0)
		_check(absf(first.r - 10.5) < 0.01 and absf(first.b - 10.5) < 0.01, "the bonfire under the view first")
		_eq(pools._picture.get_pixel(0, 1).a, 1.0, "marked a fire's")
	ShaderGlobals.set_value(&"dark", 0.0)
	pools._choose_lights()
	_eq(int(ShaderGlobals.value(&"night_light_count")), 0, "by day the shaders get none")
	pools.free()
	cam.free()


func test_719_a_ponds_birds_go_to_their_roost_on_the_bank_at_night_and_sleep_there_together() -> void:
	var duck := AnimalRig.of(Game.item_data("duck"))
	var mind := AnimalBehaviour.new(duck, 7, Vector2(14, 7))
	mind.roost_at = Vector2(40, 18)
	var was := AnimalBehaviour.night
	AnimalBehaviour.night = true
	for k in 1200:   # (twenty seconds)
		mind.update(1.0 / 60.0)
	_check(mind.offset.distance_to(mind.roost_at) <= 4.0, "at night it has gone to its roost (%s)" % mind.offset)
	_eq(mind.state, AnimalBehaviour.State.SLEEP, "and sleeps there")
	for k in 1800:
		mind.update(1.0 / 60.0)
	_check(mind.offset.distance_to(mind.roost_at) <= 4.0, "it stays there the night: it does not swim off to stir")
	AnimalBehaviour.night = false
	var free := AnimalBehaviour.new(duck, 7, Vector2(14, 7))
	AnimalBehaviour.night = true
	for k in 600:
		free.update(1.0 / 60.0)
	_check(free.offset.length() < 30.0, "an animal with no roost sleeps where it is, as before")
	AnimalBehaviour.night = was


## Follows `mind` for `seconds`, and gives the nearest it came to `point` on the way.
func _nearest_on_way(mind: AnimalBehaviour, point: Vector2, seconds: float) -> float:
	var nearest := INF
	for k in int(seconds * 60.0):
		mind.update(1.0 / 60.0)
		nearest = minf(nearest, mind.offset.distance_to(point))
	return nearest


func test_839_a_duck_with_a_lodge_goes_in_by_its_ramp_at_night_and_in_the_rain_and_comes_out_the_same_way() -> void:
	# (owner, 16 Dec: some ducks stay in the lodge at night and in the rain, some outside; claude/duck-pond-design)
	var duck := AnimalRig.of(Game.item_data("duck"))
	var was := [AnimalBehaviour.night, AnimalBehaviour.rain]
	var mind := AnimalBehaviour.new(duck, 7, Vector2(14, 7))
	mind.roost_at = Vector2(-60, -40)
	mind.roost_via = Vector2(-50, 10)
	mind.roost_in_rain = true
	AnimalBehaviour.night = true
	_check(_nearest_on_way(mind, mind.roost_via, 70.0) <= 3.0, "at night it goes by the ramp's foot..")
	_check(mind.offset.distance_to(mind.roost_at) <= 4.0, "..up into the lodge (%s)" % mind.offset)
	_eq(mind.state, AnimalBehaviour.State.SLEEP, "and sleeps there")
	AnimalBehaviour.night = false
	_check(_nearest_on_way(mind, mind.roost_via, 70.0) <= 3.0, "in the morning it comes out by the ramp too")
	_check(mind.offset.distance_to(mind.roost_at) > 20.0, "and is out of the lodge")
	AnimalBehaviour.rain = 1.0
	for k in 4200:   # (seventy seconds: a duck waddles)
		mind.update(1.0 / 60.0)
	_check(mind.offset.distance_to(mind.roost_at) <= 4.0, "in the rain it goes into the lodge as well")
	_check(mind.state != AnimalBehaviour.State.SLEEP, "awake there: it is day")
	var out := AnimalBehaviour.new(duck, 7, Vector2(14, 7))
	out.roost_at = Vector2(40, 18)   # (a bank roost, as before)
	for k in 900:
		out.update(1.0 / 60.0)
	_check(out.offset.distance_to(out.roost_at) > 10.0, "one roosting on the bank stays out in the rain, on the water")
	AnimalBehaviour.night = was[0]
	AnimalBehaviour.rain = was[1]


func test_840_a_duck_lodge_takes_half_the_ducks_in_on_its_floor_and_its_ramp_climbs_to_it() -> void:
	for level in range(1, BuildingSpec.sizes_of("duck_pond").size() + 1):
		var lodge := BuildingSpec.lodge_of(BuildingSpec.spec("duck_pond", level), Vector2i(3, 3))
		_check(not lodge.is_empty(), "the Duck Pond has a lodge at size %d" % level)
		var floor_rect: Rect2 = lodge["floor"]
		var spots := BuildingFill.lodge_roosts(lodge, 3)
		_eq(spots.size(), 3, "a spot inside for each that goes in")
		for p: Vector2 in spots:
			_check(floor_rect.has_point(p), "each on the lodge's floor (%s in %s)" % [p, floor_rect])
			_eq(BuildingFill.perch_at(lodge, p), float(lodge["high"]), "standing at the floor's height")
		var door: Vector2 = lodge["door"]
		var foot: Vector2 = lodge["foot"]
		_check(absf(BuildingFill.perch_at(lodge, foot) - BuildingSpec.RAMP_FOOT) < 0.01, "the ramp's foot on the ground")
		var mid := BuildingFill.perch_at(lodge, door.lerp(foot, 0.5))
		_check(mid > BuildingSpec.RAMP_FOOT and mid < float(lodge["high"]), "halfway up the ramp, halfway up (%.2f)" % mid)
		_eq(BuildingFill.perch_at(lodge, foot + Vector2(0.5, 0.3)), 0.0, "off the lodge and its ramp, on the ground")
	_eq(BuildingFill.lodge_goers(6), [0, 2, 4], "half of a pond's ducks go in, every other one")
	_eq(BuildingFill.lodge_goers(1), [0], "one alone goes in")
	_check(BuildingSpec.lodge_of(BuildingSpec.spec("chicken_coop", 1), Vector2i(3, 3)).is_empty(), "a coop has none")


## Light spills from homes (owner's pick B, 25 Dec): before the door and the windows of every building with a
## house and of
## the farmhouse and the cabins; never from a pond, a beehive or bare soil, nor from a frame going up.
func test_923_homes_spill_warm_light_at_night() -> void:
	_fresh()
	for id: String in ["cow_shed", "bakery", "farmhouse", "log_cabin", "porch_cottage", "dormer_farmhouse"]:
		_eq(LightPools.homes_of({"uid": 1, "id": id, "row": 4, "col": 4, "level": 1}).size(), 2, "%s: door and windows" % id)
	for id: String in ["duck_pond", "beehive", "gopher_garden", "hay_bale", "lamp_post"]:
		_eq(LightPools.homes_of({"uid": 1, "id": id, "row": 4, "col": 4, "level": 1}).size(), 0, "%s: no house" % id)
	_eq(LightPools.homes_of({"uid": 1, "id": "bakery", "row": 4, "col": 4, "level": 1, "construction": {}}).size(), 0,
		"a frame going up is dark")
	ModelKit.set_window_glow(0.0)
	_eq(ModelKit.glass().get_shader_parameter("albedo"), ModelKit.GLASS_DAY, "by day a window is glass")
	_eq(float(ModelKit.halo_material().get_shader_parameter("strength")), 0.0, "and nothing glows")
	ModelKit.set_window_glow(1.0)
	var lit: Color = ModelKit.glass().get_shader_parameter("albedo")
	_check(lit.is_equal_approx(ModelKit.GLASS_LIT), "at night it is golden")
	_eq(float(ModelKit.halo_material().get_shader_parameter("strength")), 1.0, "and the air by it glows")
	ModelKit.set_window_glow(0.0)


## Every part of a building's file knows what it is drawn with (an outside audit, 30 Dec: the lamp on the largest of
## eight homes had lost its glass in the file, and was plain and dark at night).
func test_1016_a_lamp_keeps_its_glass_in_a_buildings_file() -> void:
	var lamps := 0
	for file in DirAccess.get_files_at("res://art/models/buildings"):
		if not file.ends_with(".glb.import"):   # (one a model, in the app too, where only these are)
			continue
		var node := (load("res://art/models/buildings/" + file.trim_suffix(".import")) as PackedScene).instantiate()
		for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
			for k in (mi.mesh.get_surface_count() if mi.mesh != null else 0):
				var m := mi.get_active_material(k)
				var known := m is ShaderMaterial or (m != null and m.resource_name != "")   # (put back, or named for it)
				_check(known, "%s: %s surface %d has its material" % [file, mi.name, k])
				if m != null and m.resource_name.begins_with(ModelKit.LIVE_LAMP):
					lamps += 1
					_check(ModelKit.live(m) == DecorModel.lamp_glass(Color.html(m.resource_name.get_slice("_", 2))),
						"%s: its lamp is the game's own, lit after dark" % file)
		node.free()
	_check(lamps >= 8, "the homes' lamps are in their files (%d)" % lamps)
