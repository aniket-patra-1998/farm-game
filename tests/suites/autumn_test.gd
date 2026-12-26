extends TestSuite
## Autumn (data/autumn.json, Autumn; owner's look C, 27 Dec 2026): which trees turn, and how the season turns them.

const DAY := 86400


func _start_of(date: String) -> int:
	return int(Time.get_unix_time_from_datetime_string(date + "T12:00:00")) - DayCycle.device_bias_minutes() * 60


func _turned(unix_time: int) -> float:
	Autumn.forget()
	return Autumn.turned(unix_time)


func test_975_every_kind_of_tree_turns_or_stays() -> void:
	var turns: Dictionary = Autumn.data()["turns"]
	var stays: Array = Autumn.data()["stays"]
	for kind: String in turns:
		_check(not stays.has(kind), "%s is in one list only" % kind)
		_check(Autumn.number_of(turns[kind]) > 0, "%s turns to a hue there is" % kind)
	for id: String in Game.items:
		var it: Dictionary = Game.items[id]
		if str(it.get("kind", "")) != "tree":
			continue
		var family := str(it.get("family", ""))
		_check(turns.has(family) or stays.has(family), "%s (%s) turns or stays" % [id, family])
		if str(it.get("variety", "")) != "":
			_eq(Autumn.hue_of(it), 0, "%s: a limited tree's leaves are its own" % id)
		else:
			_eq(Autumn.hue_of(it) > 0, turns.has(family), "%s turns as its family does" % id)
	for id: String in ["oak_tree", "maple_tree", "willow_tree"]:
		_check(Autumn.hue_of(Game.item_data(id)) > 0, "%s turns" % id)
	_eq(Autumn.hue_of(Game.item_data("pine_tree")), 0, "a pine is evergreen")


func test_976_autumn_turns_the_trees_and_winter_gives_their_leaves_back() -> void:
	Season.active = true
	Season.set_region("monsoon", false)
	_eq(_turned(_start_of("2026-09-30")), 0.0, "none has turned the day before autumn")
	var first := _turned(_start_of("2026-10-01"))
	_check(first > 0.0 and first < 0.2, "the first few turn on its first day (%.2f)" % first)
	var was := first
	for d in range(1, 12):
		var now := _turned(_start_of("2026-10-01") + d * DAY)
		_check(now > was, "more each day (day %d)" % (d + 1))
		was = now
	_eq(was, 1.0, "all of them by the twelfth")
	_eq(_turned(_start_of("2026-11-30")), 1.0, "to its last day")
	var back := _turned(_start_of("2026-12-03"))
	_check(back > 0.0 and back < 1.0, "winter gives their leaves back over some days (%.2f)" % back)
	_eq(_turned(_start_of("2026-12-12")), 0.0, "and is done with it")
	_eq(_turned(_start_of("2026-06-15")), 0.0, "none in the monsoon")
	Season.held = "Autumn"
	_eq(_turned(_start_of("2026-06-15")), 1.0, "a season held by hand is in full (the showcase's switch)")
	Season.held = ""
	Season.active = false
	_eq(_turned(_start_of("2026-10-20")), 0.0, "and none with the seasons off")
	Season.set_region("", false)
	Autumn.forget()


## The highest mark any leaf of `tree` carries, and whether its fruit's leaves carry the same.
func _marks(tree: Node3D) -> Vector2i:
	var out := Vector2i(-1, -1)
	for mi: MeshInstance3D in tree.find_children("*", "MeshInstance3D", true, false):
		for k in mi.mesh.get_surface_count():
			var m := mi.get_active_material(k) as ShaderMaterial
			if m == null or m.shader == null:
				continue
			var arrays := mi.mesh.surface_get_arrays(k)
			if m.shader.resource_path == ModelKit.CROWN_SHADER:
				for uv2: Vector2 in arrays[Mesh.ARRAY_TEX_UV2]:
					out.x = maxi(out.x, int(uv2.y / Autumn.MARK))
			elif m.shader.resource_path == ModelKit.FRUIT_SHADER:
				for uv: Vector2 in arrays[Mesh.ARRAY_TEX_UV]:
					out.y = maxi(out.y, int(floorf(uv.y * 0.5) / 256.0))
	return out


func test_977_a_crown_and_the_leaves_on_its_fruit_carry_their_hue() -> void:
	for id: String in ["cherry_tree", "apple_tree", "lemon_tree", "maple_tree", "oak_tree"]:
		var it := Game.item_data(id)
		var hue := Autumn.hue_of(it)
		var built := Node3D.new()
		TreeSpec.builder().build_at(built, Vector3.ZERO, it, 1.0, true, 3)
		var marks := _marks(built)
		_eq(marks.x, hue, "%s: its crown says which hue it turns to" % id)
		if marks.y >= 0:
			_eq(marks.y, hue, "%s: and so do the leaves on its fruit" % id)
		built.free()
		if AssetRegistry.has_model(id):
			var filed := AssetRegistry.instance(id, {"look": 0})
			_eq(_marks(filed).x, hue, "%s: its file too" % id)
			filed.free()
	var crown := FileAccess.get_file_as_string(ModelKit.CROWN_SHADER)
	var fruit := FileAccess.get_file_as_string(ModelKit.FRUIT_SHADER)
	_check(crown.contains("autumn_leaf(") and fruit.contains("autumn_leaf("),
		"both shaders turn them, by one rule")
	var rule := FileAccess.get_file_as_string("res://shaders/autumn.gdshaderinc")
	_check(rule.contains("AUTUMN_MARK = %.1f" % Autumn.MARK), "and read the mark as it is written")


func test_978_the_showcase_steps_through_the_seasons() -> void:
	Season.active = true
	var seen: Array[String] = []
	for k in (Season.data()["seasons"] as Array).size():
		ShowcaseFarm.step_season()
		seen.append(Game.season())
	_eq(seen, Season.data()["seasons"], "each season in turn")
	ShowcaseFarm.step_season()
	_eq(Season.held, "", "then the calendar's own")
	Season.held = "Autumn"
	var weather := SurfaceWeather.new()
	weather.advance(Game.weather(), 0.1)
	_eq(float(ShaderGlobals.value(&"autumn")), 1.0, "a held autumn shows at once")
	Season.held = "Winter"
	weather.advance(Game.weather(), 0.1)
	_eq(float(ShaderGlobals.value(&"autumn")), 0.0, "and is gone at once")
	weather.free()
	Season.held = ""
	Season.active = false
	SurfaceWeather.forget_pack()
