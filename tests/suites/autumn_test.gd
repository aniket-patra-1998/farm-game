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
	Game.look_turn = LookTurn.new()   # (none under way: held by itself, as a farm opened in it)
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


## Out of autumn the showcase's Leaf Fall brings autumn's trees with it, its snow winter, and the next weather gives
## back the season there was (owner, 30 Dec: "I don't see the autumn weather in the game").
func test_987_a_tried_weather_comes_with_its_season() -> void:
	Season.active = true
	Season.set_region("monsoon", false)
	Season.held = "Summer"
	ShowcaseFarm.try_weather("leaf_fall")
	_eq(Game.season(), "Autumn", "Leaf Fall comes with autumn")
	_eq(Autumn.turned(Game.now()), 1.0, "and its trees have turned")
	ShowcaseFarm.try_weather("rain")
	_eq(Season.held, "Summer", "rain gives back the season there was")
	ShowcaseFarm.try_weather("snow")
	_eq(Game.season(), "Winter", "snow comes with winter")
	ShowcaseFarm.try_weather("")
	_eq([Season.held, Game.weather_override], ["Summer", ""], "and the real weather with the season there was")
	Season.held = "Autumn"
	ShowcaseFarm.try_weather("leaf_fall")
	ShowcaseFarm.try_weather("clear")
	_eq(Season.held, "Autumn", "a season chosen by hand stays")
	Season.held = ""
	Season.set_region("", false)
	Season.active = false
	Game.weather_override = ""
	SurfaceWeather.forget_pack()


## A farm of 20 with these things on it: [id, row, col] each.
func _farm_of(things: Array) -> TreeLife:
	Game.reset_game()
	Game.farm_size = 20
	Game.objects.clear()
	Game.next_uid = 1
	for t: Array in things:
		Game.objects.append({"uid": Game.next_uid, "id": t[0], "row": t[1], "col": t[2], "t": Game.now()})
		Game.next_uid += 1
	Game.rebuild_occupancy()
	Season.active = true
	Season.held = "Autumn"
	Autumn.forget()
	ShaderGlobals.set_value(&"autumn", 1.0)   # (the trees shown turned, as a farm opened in autumn has them)
	var life := TreeLife.new()
	add_child(life)
	return life


func _put_back(life: TreeLife) -> void:
	life.free()
	Season.held = ""
	Season.active = false
	ShaderGlobals.set_value(&"autumn", 0.0)
	SurfaceWeather.forget_pack()
	Game.reset_game()


func test_979_leaves_lie_under_turned_trees_and_never_on_plots() -> void:
	var life := _farm_of([["cherry_tree", 5, 5], ["lemon_tree", 5, 12], ["maple_tree", 12, 5], ["bench", 5, 6]])
	Game.plots[Game.index_of(6, 5)] = {"state": "plowed"}
	_eq(life.turned().size(), 2, "a cherry and a maple have turned, the lemon has not")
	var fallen := FallenLeaves.new()
	fallen.life = life
	add_child(fallen)
	fallen.look()
	fallen.finish()
	var spots := fallen.spots.duplicate()
	_check(spots.size() > 60 and spots.size() <= int(Quality.value("fallen_leaves")), "leaves lie (%d)" % spots.size())
	var by_lemon := 0
	var by_maple := 0
	for s in spots:
		var i := Game.index_of(floori(s.z), floori(s.x))
		_check(Game.field.phase(i) == Game.Phase.GRASS, "never on a plot")
		var there := Game.object_at(i)
		_check(there.get("id", "") != "bench", "nor under a bench")
		by_lemon += int(Vector2(s.x, s.z).distance_to(Vector2(12.5, 5.5)) < 2.5)
		by_maple += int(Vector2(s.x, s.z).distance_to(Vector2(5.5, 12.5)) < 2.5)
	_check(by_lemon > 0 and by_lemon * 2 < by_maple, "and a few under an evergreen (%d, %d)" % [by_lemon, by_maple])
	_eq(fallen.get_child_count(), 2, "all of them two draws: those that lie, those that float")
	Game.set_objects(Game.objects.slice(1))   # (the cherry is sold)
	Game.objects_updated()
	fallen.queue_rebuild()
	fallen.look()
	fallen.finish()
	var left := fallen.spots.duplicate()
	_check(left.size() > 20 and left.size() < spots.size(), "the maple keeps its leaves (%d)" % left.size())
	var stayed := 0
	for s in left:
		_check(Vector2(s.x, s.z).distance_to(Vector2(5.5, 5.5)) > 1.5, "a tree takes its leaves with it")
		stayed += int(spots.has(s))
	_eq(stayed, left.size(), "and the others' lie where they lay")
	Season.held = "Winter"
	Autumn.forget()
	fallen._process(float(WeatherEvents.rule("gather", "leaves_go")))
	fallen.look()
	await get_tree().process_frame
	_eq(fallen.get_child_count(), 0, "and there is nothing of it outside autumn")
	fallen.free()
	_put_back(life)


func test_980_the_carpet_builds_thins_and_is_gone_before_the_snow() -> void:
	Season.active = true
	Season.set_region("monsoon", false)
	var at := func(date: String) -> float:
		Autumn.forget()
		return Autumn.carpet(_start_of(date))
	_eq(at.call("2026-09-30"), 0.0, "no leaves lie before autumn")
	_check(at.call("2026-10-01") > 0.0 and at.call("2026-10-01") < at.call("2026-10-12"), "it builds up")
	_eq(at.call("2026-11-05"), 1.0, "to a thick carpet")
	_check(at.call("2026-11-28") < 1.0, "thins at the season's end")
	_check(at.call("2026-12-01") > 0.0 and at.call("2026-12-01") < at.call("2026-11-30"), "goes in winter's first days")
	_eq(at.call("2026-12-03"), 0.0, "and is gone before the snow builds")
	Season.set_region("", false)
	Season.active = false
	Autumn.forget()


func test_981_a_turned_tree_lets_its_own_leaves_go() -> void:
	var life := _farm_of([["cherry_tree", 5, 5]])
	life.shed(life.turned()[0])
	var hue: Dictionary = (Autumn.data()["hues"] as Dictionary)["pink"]
	var near := false
	for c: String in hue["fallen"]:
		var want := Color.html(c)
		near = near or absf(life.leaves._tint[0].h - want.h) < 0.03
	_check(near, "a cherry's leaf falls pink")
	_eq(life.leaves._motion[0], FallingLeaves.Motion.SPIN, "a slim one spins")
	life.shed(life.turned()[0], 0.0, 2.0)
	_eq(life.leaves._motion[1], FallingLeaves.Motion.ROLL, "one the wind tears off rolls")
	var had := life.leaves.live()
	for step in 600:
		life._autumn(0.1)
	_check(life.leaves.live() > had, "and they go on falling through the season")
	_put_back(life)
	var code := FileAccess.get_file_as_string(FallingLeaves.SHADER)
	for said: String in ["MOTIONS = %.1f" % FallingLeaves.MOTIONS, "DRAG = %.2f" % FallingLeaves.DRAG,
			"RISE_DRAG = %.1f" % FallingLeaves.RISE_DRAG, "DRIFT = %.2f" % FallingLeaves.DRIFT,
			"GLIDES = %.2f" % FallingLeaves.GLIDES]:
		_check(code.contains(said), "the shader and the script agree: %s" % said)


func test_982_leaf_fall_is_autumns_own_weather() -> void:
	var length := Weather.block()
	var t0 := 1767225600 - 1767225600 % length
	for season: String in Balance.d("weather.odds"):
		var fell := 0
		for b in 2000:
			fell += int(Weather.state_at(t0 + b * length, season, fposmod(b * 3.0, 24.0)) == "leaf_fall")
		_eq(fell > 0, season.begins_with("Autumn"), "%s: %d blocks of Leaf Fall" % [season, fell])
	var noon := t0 + 6 * 3600
	var by_day := Weather.current(noon, "Autumn", 16.0, "leaf_fall")
	var by_night := Weather.current(noon, "Autumn", 2.0, "leaf_fall")
	_check(float(by_day["leaves"]) > 0.6 and float(by_night["leaves"]) < 0.35,
		"strongest late in the afternoon, nearly still at night (%.2f, %.2f)" % [by_day["leaves"], by_night["leaves"]])
	_eq([float(by_day["rain"]), float(by_day["snow"])], [0.0, 0.0], "and dry")
	_eq(by_day["name"], "WEATHER_LEAF_FALL", "by its own name")
	_check(HudTop.WEATHER_ICONS.has("leaf_fall"), "and picture")


func test_983_leaf_fall_sends_more_leaves_down_and_whirls_them_over_open_grass() -> void:
	var life := _farm_of([["cherry_tree", 5, 5], ["bench", 5, 9]])
	var count := func(hard: float) -> int:
		life.leaves.free()
		life.leaves = FallingLeaves.new()
		life.add_child(life.leaves)
		life.leaf_fall = hard
		life._whirl_in = 1000.0
		for step in 400:
			life._autumn(0.1)
		return life.leaves._pos.filter(func(p: Vector3) -> bool: return p != Vector3.ZERO).size()
	var calm: int = count.call(0.0)
	var blows: int = count.call(1.0)
	_check(blows * 2 > calm * 3 and calm > 3, "more in Leaf Fall (%d, %d on a calm day)" % [blows, calm])
	var last := 0
	var waits: Array[float] = []   # (slow and even: owner, 30 Dec)
	life.leaf_fall = 1.0
	for step in 400:
		life._autumn(0.1)
		if life.leaves._next != last:
			last = life.leaves._next
			waits.append(life._autumn_in)
	waits = waits.slice(1)   # (the first was the calm day's)
	var tree: Dictionary = life.shedding()[0]
	for k in 20:   # (seen: from the crown's edge, toward the eye; from inside it the tree hid every one)
		life.shed(tree)
		var off: Vector3 = life.leaves._pos[posmod(life.leaves._next - 1, FallingLeaves.CAPACITY)] - life.crown_of(tree)
		var far := Vector2(off.x, off.z)
		_check(far.length() >= life.top_of(tree) * TreeLife.CROWN_WIDE * 0.8, "it lets go at the crown's edge")
		_check(far.normalized().dot(Vector2(1, 1).normalized()) > -0.15, "on the side that is seen")
	_check(waits.min() >= 0.8 and waits.max() <= 1.6, "one tree alone lets one go about every second (%s)" % [waits])
	life.leaves.free()
	life.leaves = FallingLeaves.new()
	life.add_child(life.leaves)
	var went := false
	for k in 40:
		went = went or life.whirl(life.turned()[0])
	_check(went and life.leaves._motion.has(FallingLeaves.Motion.WHIRL), "a whirl takes leaves up")
	for row in 20:   # (plots all round: nowhere for one)
		for col in 20:
			Game.plots[Game.index_of(row, col)] = {"state": "plowed"}
	for k in 20:
		_check(not life.whirl(life.turned()[0]), "never over the crops")
	_put_back(life)


func test_984_nut_trees_love_leaf_fall_and_it_is_sunny_too() -> void:
	var loves: Dictionary = DataFile.read(WeatherEffects.CONFIG)["loves"]
	for family: String in loves["trees"]["leaf_fall"]:
		_check((Autumn.data()["turns"] as Dictionary).has(family), "%s turns in autumn" % family)
		for state: String in loves["trees"]:
			_check(state == "leaf_fall" or not (loves["trees"][state] as Array).has(family), "%s loves no other" % family)
	var spoils: Dictionary = DataFile.read(WeatherEffects.CONFIG)["spoils_ripe"]
	_check(not spoils.has("leaf_fall"), "it spoils nothing")
	_eq(Game.finds.drift_family("leaf_fall"), "autumn_leaf", "leaves of its own drift down to be caught")
	for id: String in LeafFindModel.LEAVES:
		_eq(Game.finds.family_of(id), "autumn_leaf", "%s is one of them" % id)
		var model := LeafFindModel.build(id)
		_check(model != null and model.get_child_count() > 0, "%s has a look of its own" % id)
		model.free()


func test_991_a_look_picked_by_hand_turns_over_a_few_seconds() -> void:
	# (owner, 30 Dec: "the transition in the game has no animation, it's like an abrupt start")
	var turn := Game.look_turn
	var real := turn.clock
	var time := [0]
	turn.clock = func() -> int: return int(time[0])
	var whole := int(1000.0 * Balance.f("weather.turn_seconds"))
	Season.active = true
	Season.set_region("monsoon", false)
	Season.held = "Summer"
	Game.weather_override = "clear"
	SurfaceWeather.forget_pack()
	var sky := SurfaceWeather.new()
	sky.advance(Game.weather(), 0.1)
	var before := float(Game.weather()["cover"])
	ShowcaseFarm.try_weather("leaf_fall")
	sky.advance(Game.weather(), 0.1)
	_check(float(ShaderGlobals.value(&"autumn")) < 0.01, "the trees are still green as it begins")
	_check(absf(float(Game.weather()["cover"]) - before) < 0.01 and float(Game.weather()["leaves"]) < 0.01,
		"and the sky is as it was")
	time[0] = whole / 2
	var trees := float(WeatherEvents.rule("gather", "trees"))
	sky.advance(Game.weather(), trees / 2.0)
	var half := float(ShaderGlobals.value(&"autumn"))
	_check(half > 0.3 and half < 0.7, "half way they have half turned (%.2f)" % half)
	time[0] = whole + 1
	sky.advance(Game.weather(), trees)
	_eq(float(ShaderGlobals.value(&"autumn")), 1.0, "and then altogether")
	_eq(Game.weather(), Game._weather, "with the weather in full")
	_check(not turn.on(), "and the turn is over")
	ShowcaseFarm.try_weather("snow")
	time[0] += whole / 2
	sky.advance(Game.weather(), 5.0)
	_check(sky.snow > 0.0 and sky.snow < float(WeatherEvents.rule("snow", "most")), "snow comes on little by little")
	ShowcaseFarm.try_weather("")
	time[0] += whole * 2
	sky.advance(Game.weather(), 0.1)
	sky.free()
	turn.clock = real
	Season.held = ""
	Season.set_region("", false)
	Season.active = false
	Game.weather_override = ""
	SurfaceWeather.forget_pack()


func test_992_every_weather_button_brings_the_season() -> void:
	# (owner, 30 Dec: leaves fell and the trees stayed green: Settings' own weather button set the weather by itself)
	for path: String in ["res://scripts/hud.gd", "res://scripts/hud/hud_settings.gd"]:
		var code := FileAccess.get_file_as_string(path)
		_check(not code.contains("Game.weather_override = "), "%s tries a weather through ShowcaseFarm" % path)
		_check(code.contains("ShowcaseFarm.try_weather("), "%s has its weather button" % path)


func test_995_a_harvest_lays_no_leaves_again() -> void:
	# (the review of autumn: every change on the farm had each thing on it asked where it stands)
	var life := _farm_of([["cherry_tree", 5, 5], ["maple_tree", 5, 12], ["bench", 9, 9]])
	var fallen := FallenLeaves.new()
	fallen.life = life
	add_child(fallen)
	fallen.look()
	fallen.finish()
	_check(not fallen._changed, "laid out, and nothing more to look at")
	Game.changed_uids.assign([1])   # (the cherry, harvested where it stands)
	fallen.queue_rebuild()
	_check(not fallen._changed, "a tree harvested moves no leaf")
	Game.objects[2]["col"] = 14
	Game.changed_uids.assign([3])
	fallen.queue_rebuild()
	_check(fallen._changed, "a bench moved may")
	fallen._changed = false
	Game.changed_uids.assign([99])
	fallen.queue_rebuild()
	_check(not fallen._changed, "nor does an animal, or a thing gone that no leaf lay by")
	Game.changed_uids.clear()
	fallen.queue_rebuild()
	_check(fallen._changed, "a change that does not say what is looked at")
	# Whoever goes by stirs them, the fourth as the first, and one newly come by does not seem to race.
	fallen._was.assign([Vector2(1, 1), Vector2(2, 2), Vector2(3, 3), Vector2(4, 4)])
	life.passers = func() -> Array[Vector2]:
		return [Vector2(1, 1), Vector2(2, 2), Vector2(3, 3), Vector2(4.05, 4)] as Array[Vector2]
	fallen._stirred(0.05)
	_check(fallen._stir[3] > 0.9 and fallen._stir[0] == 0.0 and fallen._told_some, "the fourth walks, the others stand")
	life.passers = func() -> Array[Vector2]:
		return [Vector2(2, 2), Vector2(3, 3), Vector2(9, 9)] as Array[Vector2]
	fallen._stir.fill(0.0)
	fallen._stirred(0.05)
	_eq(Array(fallen._stir), [0.0, 0.0, 0.0, 0.0], "one gone and one come: nobody ran")
	fallen.free()
	_put_back(life)


func test_1004_a_turn_of_one_thing_leaves_the_rest() -> void:
	var turn := LookTurn.new()
	var clock := [0]
	turn.clock = func() -> int: return clock[0]
	turn.start(&"hour")
	_check(turn.on(&"hour") and not turn.on(&"snow"), "always daytime turns the hour, not the snow")
	turn.toward(&"hour", 0.0, 1.0)
	clock[0] = int(500.0 * Balance.f("weather.turn_seconds"))
	_check(absf(turn.toward(&"hour", 0.0, 1.0) - 0.5) <= 0.01, "the hour is on its way")
	_check(absf(turn.toward(&"snow", 0.0, 1.0) - 1.0) <= 0.001, "the rest is simply what it is")
	turn.start()
	turn.start(&"hour")
	_check(turn.on(&"snow"), "a weather already on its way still gets there")


func test_1006_fallen_leaves_gather_and_go_one_by_one() -> void:
	# (owner, 30 Dec: "the leaves accumulate all instant, ideally they should accumulate with time")
	var life := _farm_of([["cherry_tree", 5, 5]])
	var fallen := FallenLeaves.new()
	fallen.life = life
	add_child(fallen)
	fallen.set_process(false)
	Season.held = "Summer"
	Autumn.forget()
	fallen._process(0.1)
	_eq(fallen._there, 0.0, "a summer farm has none")
	ShowcaseFarm.try_weather("")
	Season.held = "Autumn"
	Autumn.forget()
	var whole := float(WeatherEvents.rule("gather", "leaves"))
	fallen._process(whole * 0.1)
	_check(fallen._there > 0.05 and fallen._there < 0.15, "picked by hand: a few lie at first (%.2f)" % fallen._there)
	fallen.finish()
	fallen._process(whole * 0.4)
	_check(absf(fallen._there - 0.5) < 0.05, "more and more of them (%.2f)" % fallen._there)
	fallen._process(whole)
	_eq(fallen._there, 1.0, "till the carpet lies")
	Season.held = "Summer"
	Autumn.forget()
	fallen._process(1.0)
	_check(fallen._there > 0.9 and fallen._there < 1.0, "and they go little by little too")
	fallen.free()
	var opened := FallenLeaves.new()
	opened.life = life
	add_child(opened)
	Season.held = "Autumn"
	Autumn.forget()
	opened._process(0.1)
	_eq(opened._there, 1.0, "a farm opened in autumn has its carpet at once")
	opened.free()
	Season.held = ""
	Autumn.forget()
	Game.look_turn = LookTurn.new()
	_put_back(life)


## Trees by a building and in an orchard are the farm's trees in autumn (owner, 30 Dec: "one system only"): each is
## known where it stands, sheds, and has its own leaves under it, in its own colour; trees that stay green shed too.
func test_1017_every_tree_sheds_wherever_it_stands() -> void:
	var life := _farm_of([["orchard", 2, 2], ["duck_pond", 2, 8], ["bakery", 8, 2], ["lemon_tree", 8, 8],
		["pine_tree", 8, 10]])
	Game.objects[0]["inside"] = {"apple_tree": 3, "lemon_tree": 2}
	Game.objects[2]["level"] = 3
	var farm := Objects3D.new()
	add_child(farm)
	life.objects = farm
	farm.trees_stood.connect(life._home_stood)
	life.shedding()   # (looked at before anything stands: what comes up later is told)
	_check(await _until(func() -> bool: return farm._views.size() == 5 and BuildingFill.planting == 0), "all stand")
	var ids := life.shedding().map(func(o: Dictionary) -> String: return str(o["id"]))
	_eq([ids.count("apple_tree"), ids.count("lemon_tree"), ids.count("pine_tree"), ids.count("cherry_tree")], [4, 3, 1, 1],
		"the orchard's, the Bakery's, the pond's and those alone all shed")
	_eq(life.turned().size(), 5, "of them the apples and the cherry turn")
	for o: Dictionary in farm.stands():
		var at := Vector2(o["crown"].x, o["crown"].z)
		var home := Game.object_by_uid(int(o["uid"]))
		var fp := Game.footprint(str(home["id"]))
		_check(Rect2(home["col"], home["row"], fp.x, fp.y).has_point(at), "%s stands on its building's plot" % o["id"])
		_check(farm.yard_at(int(o["uid"]), at) >= 0.0, "on open ground")
	var small := BuildingGreens.tree_of(BuildingSpec.spec("bakery", 3), Vector2i(3, 3))
	var model := BuildingModel.build(Game.item_data("bakery"), Vector2i(3, 3), 3)
	var trunk := false
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var box := ModelKit.relative(model, mi) * mi.get_aabb()
		var off := box.get_center() - (small["at"] as Vector3)
		trunk = trunk or (box.size.x < 0.12 and box.size.y > 0.3 and Vector2(off.x, off.z).length() < 0.02)
	model.free()
	_check(trunk, "the Bakery's small tree is where it is said to be")
	var fallen := FallenLeaves.new()
	fallen.life = life
	add_child(fallen)
	fallen.look()
	fallen.finish()
	var in_orchard := 0
	var by_pond := 0
	for s in fallen.spots:
		var there := Game.object_at(Game.index_of(floori(s.z), floori(s.x)))
		in_orchard += int(there.get("id", "") == "orchard")
		by_pond += int(there.get("id", "") == "duck_pond")
		if there.get("id", "") == "duck_pond":
			var pond: Array = farm.waters()[0]
			var off := (Vector2(s.x, s.z) - Vector2(pond[0].x, pond[0].z)) / (pond[1] as Vector2)
			_check(off.length() >= Objects3D.SHORE, "none lies in the water")
	_check(in_orchard > 30 and by_pond > 5, "leaves lie in the orchard and by the pond (%d, %d)" % [in_orchard, by_pond])
	_check(fallen._floating.multimesh.instance_count > 0, "and float on it")
	fallen.free()
	farm.free()
	_put_back(life)


## The duck house has a habitat's open room on every storey: ducks stand in them, all of them when the home is full, no
## goose (too tall for a room), and nobody at night (owner, 30 Dec).
func test_1018_ducks_look_out_of_the_duck_houses_rooms() -> void:
	Game.reset_game()
	for level: int in [1, 3]:
		var pond := {"uid": 9700, "id": "duck_pond", "row": 2, "col": 2, "t": Game.now(), "level": level, "inside": {}}
		Game.set_objects([pond])
		var room := Game.capacity(pond)
		var fill := BuildingFill.create(pond, Node3D.new())
		add_child(fill)
		var rooms := Habitat.rooms(fill.spec(), fill.footprint())
		_eq(rooms.size(), 1 if level == 1 else 2, "size %d has a room to a storey" % level)
		_eq(fill._lodgers.looking_out().size(), 0, "nobody at home")
		pond["inside"] = {"duck": room - 1, "goose": 1}
		fill.refresh(pond)
		var out := fill._lodgers.looking_out()
		_check(out.size() >= rooms.size() * 2 and out.count("duck") == out.size(), "full: ducks in each, no goose %s" % [out])
		AnimalBehaviour.night = true
		fill._lodgers.step(0.1, false, null)
		_eq(fill._lodgers.looking_out().size(), 0, "in bed at night")
		AnimalBehaviour.night = false
		for many in range(0, room + 1):   # (what you see is what you own)
			pond["inside"] = {"duck": many}
			fill.refresh(pond)
			var shown := fill.residents.size() + fill._lodgers.looking_out().size()
			_check(shown <= many, "%d ducks: %d seen" % [many, shown])
			_check(many == 0 or not fill.residents.is_empty(), "%d ducks: some are on the pond" % many)
		var kinds: Array = (Game.catalog.get_def("duck_pond") as BuildingDef).holds()
		pond["inside"] = {}
		for id: String in kinds:   # (a few of each: a kind in a window and on the pond too is where one shows twice)
			pond["inside"][id] = ceili(room / 2.0 / kinds.size())
		fill.refresh(pond)
		var seen: Array = fill._lodgers.looking_out()
		_check(not seen.is_empty(), "some of them are at the windows")
		seen.append_array(fill.residents.map(func(a: Animal3D) -> String: return a.item_id()))
		for id: String in kinds:
			_check(seen.count(id) <= int(pond["inside"][id]), "%s: %d seen of %d" % [id, seen.count(id), pond["inside"][id]])
		fill.free()
	Game.reset_game()


## In autumn a change to one thing looks at that thing's trees again, not at every building's (the review of 30 Dec:
## each tap measured every home's trees against every other's).
func test_1023_one_change_looks_at_one_home_s_trees() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	var things: Array[Dictionary] = []
	for k in 6:
		things.append({"uid": 9800 + k, "id": "orchard", "row": 1 + 5 * floori(k / 2.0), "col": 1 + 6 * (k % 2),
			"t": Game.now(), "level": 1, "inside": {"apple_tree": 6}})
	Game.set_objects(things)
	Game.objects_updated()
	var farm := Objects3D.new()
	add_child(farm)
	Game.objects_changed.connect(farm.queue_sync)
	var life := TreeLife.new()
	life.objects = farm
	add_child(life)
	await Objects3D.until_settled(get_tree())
	var all := life.shedding().size()
	_check(all >= 6 * 6, "every orchard's trees shed (%d)" % all)
	_eq(all, life._trees.size() + life._loose.size() + farm.stands().size(), "and none is counted twice")
	var before := life.looked
	things[5]["col"] = 14
	Game.objects_updated(9805)
	life.shedding()   # (asked before its picture has moved)
	await Objects3D.until_settled(get_tree())
	await get_tree().process_frame
	for o: Dictionary in life.shedding():
		_check(int(o["uid"]) != 9805 or o["crown"].x > 14.0, "one moved takes its trees with it (%.1f)" % o["crown"].x)
	before = life.looked
	Game.remove_object(things[0])
	Game.objects_updated(9800)
	life.shedding()
	_eq(life.looked - before, 1, "one orchard sold: no other's trees are looked at")
	_eq(life.shedding().size(), all - 6, "and its own shed no more")
	all -= 6
	_check(life._open.size() < all and not life._open.is_empty(), "leaves fall from those nothing stands before (%d of %d)"
		% [life._open.size(), all])
	life.free()
	farm.free()
	Game.reset_game()


## A leaf is the colour of the tree it comes from, all the while the trees turn (owner, 30 Dec: "there are pink
## leaves on the pond but the tree has not turned pink"): green off a green tree, and none of its autumn leaves lie
## before it has turned. The trees turned over 45 seconds; what fell and lay went by the date, and was pink from the
## first.
func test_1025_a_leaf_is_the_colour_its_tree_shows() -> void:
	var life := _farm_of([["cherry_tree", 3, 3], ["cherry_tree", 9, 14], ["maple_tree", 14, 4], ["lemon_tree", 15, 15]])
	var code := FileAccess.get_file_as_string("res://shaders/autumn.gdshaderinc")
	for said: String in ["AUTUMN_LATE = %s" % Autumn.LATE, "AUTUMN_FOOT = %s" % Autumn.FOOT,
			"0.5 + 0.25 * sin(at.x * 0.61 + at.z * 0.23 + hue * 1.9) + 0.25 * sin(at.z * 0.57 - at.x * 0.31 + hue)"]:
		_check(code.contains(said), "the crown's shader and the leaves agree: %s" % said)
	var fallen := FallenLeaves.new()
	fallen.life = life
	add_child(fallen)
	var last := {}   # each tree -> how far it had turned when last looked at
	for step in 11:
		var far := step / 10.0
		ShaderGlobals.set_value(&"autumn", far)
		for o: Dictionary in life.shedding():
			var hue := Autumn.hue_of(TreeLife.item_of(o))
			life.shed(o)
			var k := posmod(life.leaves._next - 1, FallingLeaves.CAPACITY)
			var col: Color = life.leaves._tint[k]
			var turned := Autumn.turned_at(hue, life.leaves._pos[k])
			if turned <= 0.0:
				_check(_near_any(col, _own(life, o)), "%s at %.1f: its own colour before it turns" % [o["id"], far])
			elif turned >= 1.0:
				_check(_near_any(col, _hues(hue)), "%s at %.1f: its autumn's after" % [o["id"], far])
			_check(turned >= float(last.get(o["uid"], 0.0)) - 0.2, "it only turns on")
			last[o["uid"]] = turned
	_eq([life.shedding().size(), last.values().min(), last.values().max()], [4, 0.0, 1.0], "all but the lemon turned")
	fallen.look()
	while fallen._todo.size() > 1:   # (all but showing them: there is no screen to read them back from)
		fallen._work(1000000 if fallen._todo.size() > 5 else 1)
	var lemon := _own(life, life.shedding().filter(func(o: Dictionary) -> bool: return o["id"] == "lemon_tree")[0])
	var stays := 0
	var cards := fallen._cards
	var many := floori(cards.size() / float(FallenLeaves.FLOATS))
	for k in many:
		var c := k * FallenLeaves.FLOATS
		var col := Color(cards[c + 12], cards[c + 13], cards[c + 14])
		var from := cards[c + 19]
		if from <= 0.0:
			stays += 1
			_check(_near_any(col, lemon), "what lies from the first is the lemon's, its own colour")
		else:
			_check(from >= 0.39 and from < 0.95, "an autumn leaf waits for its tree (%.2f)" % from)
	_check(stays > 0 and stays < many / 2.0, "a few of them (%d of %d)" % [stays, many])
	for o: Dictionary in life.turned():
		var hue := Autumn.hue_of(TreeLife.item_of(o))
		ShaderGlobals.set_value(&"autumn", Autumn.lies_from(hue, life.crown_of(o)))
		var shows := Autumn.turned_at(hue, life.crown_of(o))
		_check(absf(shows - Autumn.ALL_BUT) < 0.01, "%s has turned by the time its leaves lie (%.2f)" % [o["id"], shows])
	fallen.free()
	_put_back(life)


## The colours a leaf of tree `o` has on the tree before autumn, as the screen shows them.
func _own(life: TreeLife, o: Dictionary) -> Array[Color]:
	var out: Array[Color] = []
	for k in 12:
		out.append(life.leaf_colour(o) * FallingLeaves.painted())
	return out


func _hues(hue: int) -> Array[Color]:
	var out: Array[Color] = []
	for k in 12:
		out.append(Autumn.fallen(hue, RandomNumberGenerator.new()))
	return out


func _near_any(col: Color, all: Array[Color]) -> bool:
	return all.any(func(c: Color) -> bool: return Vector3(c.r - col.r, c.g - col.g, c.b - col.b).length() < 0.2)


## Every tree in view lets a leaf go every few seconds in Leaf Fall, however many stand there (owner, 30 Dec: "all trees
## should have the fall animation"): one for the whole screen, each tree's came once a minute.
func test_1026_every_tree_in_view_lets_leaves_go() -> void:
	var things := []
	for k in 24:
		var id: String = ["cherry_tree", "pine_tree", "lemon_tree"][k % 3]
		things.append([id, 1 + 3 * (k % 6), 1 + 4 * floori(k / 6.0)])
	var life := _farm_of(things)
	life.leaf_fall = 1.0
	life._whirl_in = 1000.0
	var fell := 0
	var was := life.leaves._next
	for step in 600:   # (thirty seconds)
		life._autumn(0.05)
		fell += posmod(life.leaves._next - was, FallingLeaves.CAPACITY)
		was = life.leaves._next
	var each := fell / 24.0
	_check(each > 6.0 and each < 14.0, "about one every three seconds a tree (%.1f in thirty)" % each)
	_put_back(life)


## A leaf is as big as the leaves on the tree it fell from (owner, 1 Jan: "why are the leaves so big?"): a small tree at
## a building had a full grown tree's leaves falling from it, and lying under it.
func test_1043_a_leaf_is_as_big_as_its_trees_leaves() -> void:
	var life := _farm_of([["bakery", 2, 2], ["cherry_tree", 10, 10]])
	Game.objects[0]["level"] = 3
	var farm := Objects3D.new()
	add_child(farm)
	life.objects = farm
	_check(await _until(func() -> bool: return farm._views.size() == 2 and BuildingFill.planting == 0), "both stand")
	var small: Dictionary = farm.stands()[0]
	var alone: Dictionary = life.trees()[0]
	_eq(TreeLife.leaf_share(alone), 1.0, "a full grown tree's leaves are as they were")
	var crown_leaf := float(small["half"]) * TreeModel.SPRAY_LEAF / 2.0
	var middle := (TreeLife.LEAF_SIZE.x + TreeLife.LEAF_SIZE.y) / 2.0
	_check(is_equal_approx(TreeLife.leaf_share(small) * middle, crown_leaf * TreeLife.LEAF_OVER),
		"the Bakery's small tree sheds its own crown's leaf")
	var fallen := FallenLeaves.new()
	fallen.life = life
	add_child(fallen)
	var luck := RandomNumberGenerator.new()
	var size: Array = Autumn.rule("carpet", "size")
	fallen._lay(Vector3.ZERO, small, size, 0.0, luck)
	_check(fallen._cards[0] < float(size[0]), "and what lies under it is no bigger")
	fallen.free()
	farm.free()
	_put_back(life)


## Leaf Fall breathes: a soft front crosses the farm, each tree it passes lets leaves go from its top, and they glide on
## far past its crown, each with its shadow, in the one draw there always was (owner, 2 Jan, from a film).
func test_1099_a_breath_of_leaf_fall_lifts_leaves_off_the_treetops() -> void:
	var life := _farm_of([["cherry_tree", 5, 5], ["maple_tree", 9, 9]])
	life.leaf_fall = 1.0
	life._gust_in = 1000.0
	life._autumn_in = 1000.0
	life._leaf_in = 1000.0
	life._whirl_in = 1000.0
	life._breath_in = 0.0
	var most := 0.0
	var took := 0
	for step in 400:
		var had := life.leaves._next
		life.tick(0.05)
		life._breath_in = maxf(life._breath_in, 1000.0) if took > 0 else life._breath_in
		took += 1
		most = maxf(most, life.gust)
		if life.leaves._next != had:
			_eq(life.leaves._motion[had], FallingLeaves.Motion.GLIDE, "what a breath lifts glides")
			var at := life.leaves._pos[had]
			var off: Dictionary = life.shedding()[0]
			for o: Dictionary in life.shedding():
				if life.crown_of(o).distance_to(at) < life.crown_of(off).distance_to(at):
					off = o
			_check(at.y > life.crown_of(off).y, "and lets go over the middle of its crown")
	_check(life.leaves._next >= 12 and life.leaves._next <= 60, "%d leaves, not a storm of them" % life.leaves._next)
	_check(most > 0.0 and most < TreeLife.GUST_WIND.x, "softer than any gust")
	_check(life.gust == 0.0 and not life._breath, "and it dies away")
	var glides := life.leaves.drop(Vector3(5, 2, 5), Vector3.ZERO, Color.RED, 0.05, 0.5, 1, true, -1.0,
		FallingLeaves.Motion.GLIDE)
	var drops := life.leaves.drop(Vector3(5, 2, 5), Vector3.ZERO, Color.RED, 0.05, 0.5)
	var start := Vector3(5, 0, 5)
	_check((glides[0] as Vector3).distance_to(start) > (drops[0] as Vector3).distance_to(start) * 2.0, "it goes far")
	_eq(life.leaves.multimesh.mesh.get_surface_count(), 1, "leaf and shadow are one draw")
	life.cross(0.5)
	_check(not life._breath and life.gust == TreeLife.GUST_WIND.y, "a gust put in its way is a gust")
	_put_back(life)
