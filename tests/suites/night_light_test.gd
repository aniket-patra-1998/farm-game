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


func test_716_the_farms_pools_are_two_batches_on_the_nights_layer() -> void:
	_fresh()
	var pools := LightPools.new()
	add_child(pools)
	_put("bonfire", 2, 2)
	_put("bonfire", 2, 6)
	_put("lamp_post", 6, 2)
	pools.rebuild()
	var batches := pools.find_children("*", "MultiMeshInstance3D", false, false)
	_eq(batches.size(), 2, "lamps and fires: two batches for the whole farm")
	var counts := {}
	for b: MultiMeshInstance3D in batches:
		counts[b.material_override] = b.multimesh.instance_count
		_eq(b.layers, ModelKit.NIGHT_LAYER, "drawn on the night's layer only")
		_eq(b.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "light casts no shadow")
	_eq(counts.get(ModelKit.fire_glow_material(), -1), 2, "two fires")
	_eq(counts.get(ModelKit.glow_material(), -1), 1, "one lamp")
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
