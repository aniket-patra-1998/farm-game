extends TestSuite
## The short looks (the light pass, 1 Jan 2027): what answers a change looks only at what the change names, and a count
## asked every second is kept until it can have changed. Each must say what looking at the whole farm says.



func _settle(frames := 6) -> void:
	for k in frames:
		await get_tree().process_frame


## A running farm of 20 x 20 with a coop, some trees, a fence and animals.
func _open() -> Node:
	Game.saving_enabled = false
	Game.reset_game()
	Season.active = false
	Game.farm_size = 20
	for i in Game.plots.size():
		Game.plots[i] = {"state": "grass"}
	var list := []
	for k in 6:
		var id: String = ["apple_tree", "cow", "bench"][k % 3]
		list.append({"uid": 100 + k, "id": id, "row": 2, "col": 1 + k * 2, "t": Game.now()})
		list.append({"uid": 200 + k, "id": "white_picket_fence", "row": 12, "col": 3 + k, "t": Game.now()})
	Game.set_objects(list)
	Game.next_uid = 300
	Game.coins = 900000
	Game.xp = 10000000   # (everything is for sale)
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await Objects3D.until_settled(get_tree())
	await _settle()
	return main


## A farm with nothing on it.
func _bare() -> GameState:
	var g := _farm()
	for i in g.plots.size():
		g.plots[i] = {"state": "grass"}
	g.set_objects([])
	g.objects_updated()
	return g


func test_1091_looking_at_what_changed_gives_what_looking_at_everything_does() -> void:
	var main := await _open()
	var farm: Farm3D = main.get("world_3d")
	var pieces: ObjectLayer = (main.get("grid") as FarmGrid).pieces
	var all_right := func(after: String) -> void:
		_eq(farm.ground._standing, Ground3D._kinds(Game.farm_size), "the ground after %s" % after)
		_eq(pieces.pieces.size(), Game.objects.size(), "a piece for each thing after %s" % after)
		var joined := 0
		for o in Game.objects:
			if Game.links.group_of(str(o["id"])) != "":
				joined += 1
				_eq(int(farm.objects._links._slot[int(o["uid"])]["mask"]), Game.links.mask(o), "each fence joins as it stands")
		_eq(farm.objects._links._slot.size(), joined, "and no fence is left over after %s" % after)
		_eq(farm.trees.trees().size(), Game.objects.filter(func(o: Dictionary) -> bool:
			return Game.kind_of(o) == "tree").size(), "the trees after %s" % after)
	var at := {"bench": Vector2i(6, 6), "white_picket_fence": Vector2i(12, 9), "chicken": Vector2i(7, 9),
		"apple_tree": Vector2i(8, 14)}
	for id: String in at:
		_check(Game.buy_and_place(id, at[id].x, at[id].y), "%s is placed" % id)
		await _settle(3)
		all_right.call("placing a " + id)
	Game.move_object(300, 7, 6)
	Game.move_object(301, 15, 9)
	await _settle(3)
	all_right.call("two moves")
	for uid in [301, 303, 302, 300, 203]:
		Game.sell_object(uid)
		await _settle(3)
		all_right.call("a sale")
	main.queue_free()
	await get_tree().process_frame


func test_1092_the_farmers_map_is_made_only_for_a_path_and_is_right() -> void:
	var g := _bare()
	g.add_object({"uid": 900, "id": "chicken_coop", "row": 3, "col": 3, "t": g.now(), "level": 1, "inside": {}})
	g.objects_updated(900)
	g.player.pos = Vector2(0.5, 0.5)
	g.player.advance(0.1)
	_check(g.player._stale(), "nobody walks: no map is made")
	var map := g.player._walkable()
	var wrong := 0
	for r in GameState.MAX_SIZE:
		for c in GameState.MAX_SIZE:
			var shut := not g.in_farm(r, c) or g.player._stands_in_the_way(g.index_of(r, c))
			wrong += int(map.is_point_solid(Vector2i(c, r)) != shut)
	_eq(wrong, 0, "every tile as it is")
	g.player.pos = Vector2(3.5, 3.5)
	g.player._grid_stale = true
	g.player.advance(0.1)
	var on := g.index_of(int(g.player.pos.y), int(g.player.pos.x))
	_check(not g.player._stands_in_the_way(on), "stepped out of the coop")
	_done(g)


func test_1093_the_crops_in_trouble_are_counted_again_only_when_they_can_have_changed() -> void:
	var g := _bare()
	g.weather_override = "clear"
	for i in 3:
		g.plots[i] = {"state": "planted", "crop": "strawberries", "planted_at": g.now()}
	g.plot_changed.emit(-1)
	_eq(int(g.field.trouble()["withered"]), 0, "nothing has withered")
	_check(is_same(g.field.trouble(), g.field.trouble()), "asked again, it is not counted again")
	_skip(g, int(g.crops["strawberries"]["grow_seconds"]) * 10)
	_eq(int(g.field.trouble()["withered"]), g.withered_count(), "time withers them")
	_eq(g.withered_count(), 3, "all three")
	g.plots[0] = {"state": "grass"}
	g.plot_changed.emit(0)
	_eq(int(g.field.trouble()["withered"]), 2, "one cleared is one fewer")
	_eq(g.field.trouble()["risk"], g.field.at_risk(), "and what the weather will spoil is the same answer")
	_done(g)


func test_1094_the_buttons_counts_say_what_the_lists_hold() -> void:
	var g := _bare()
	_eq(g.goals.own_count("cow"), 0, "no cow")
	g.add_object({"uid": 900, "id": "cow", "row": 3, "col": 3, "t": g.now()})
	_eq(g.goals.own_count("cow"), 1, "one the moment it stands there")
	g.remove_object(g.object_by_uid(900))
	_eq(g.goals.own_count("cow"), 0, "and none once it is gone")
	g.add_object({"uid": 901, "id": "chicken_coop", "row": 3, "col": 3, "t": g.now(), "level": 1, "inside": {}})
	g.objects_updated()
	_skip(g, 60 * 86400)
	_eq(g.wear.repair_count(), g.wear.to_repair().size(), "as many as the list")
	_eq(g.wear.repair_count(), 1, "the coop is worn")
	_done(g)


## Five looks of the same pace, started together, came due in the same frame each second.
func test_1095_slow_looks_never_come_together() -> void:
	var host := Node.new()
	add_child(host)
	var firsts: Array[float] = []
	for k in 6:
		firsts.append(SlowLook.every(host, 1.0, func() -> void: pass).wait_time)
	firsts.sort()
	for k in range(1, firsts.size()):
		_check(firsts[k] - firsts[k - 1] > 0.03, "each first comes frames after the last")
	var t := host.get_child(0) as Timer
	t.timeout.emit()
	_near_to(t.wait_time, 1.0)
	host.free()


func _near_to(a: float, b: float) -> void:
	_check(is_equal_approx(a, b), "and then at its own pace")


## The players' builds leave out the pictures of what the release does not have (tools/make_level_packs.py, `released`):
## that list must be Release.has's own, or a picture in use would be missing.
func test_1096_the_players_app_leaves_out_only_pictures_the_release_never_shows() -> void:
	var was := Release.whole
	Release.whole = false
	var cfg := ConfigFile.new()
	cfg.load("res://export_presets.cfg")
	var looks: Dictionary = DataFile.read("res://data/pack_looks.json")["looks"]
	var players := 0
	for n in 8:
		var section := "preset.%d" % n
		var called := str(cfg.get_value(section, "name", "")) if cfg.has_section(section) else ""
		var out := str(cfg.get_value(section, "exclude_filter", "")).split(", ") if called != "" else PackedStringArray()
		var gone := {}
		for f in out:
			if f.ends_with(".photo") or (f.ends_with(".svg") and f.begins_with("art/icons/items/")):
				gone[f] = true
				var id := f.get_file().get_slice(".", 0)
				_check(not Game.items.has(id) or not Release.has(id), "%s: %s is not in the release" % [called, f])
			elif f.begins_with("art/licensed/"):   # (bought models, never in git: named from data/pack_looks.json)
				gone[f] = true
				_check(not Release.has(f.get_file().get_basename()), "%s: the model %s is not in the release" % [called, f])
		if called.contains("player") or called.contains("AAB"):
			players += 1
			for id: String in Game.items:
				if not Release.has(id) and FileAccess.file_exists(ItemIcons.photo_file(id)):
					_check(gone.has(ItemIcons.photo_file(id).trim_prefix("res://")), "%s leaves %s out" % [called, id])
			for id: String in looks:
				if Game.items.has(id) and not Release.has(id):
					_check(gone.has("art/licensed/%s.scn" % id), "%s leaves %s's model out" % [called, id])
		elif called != "":
			_eq(gone.size(), 0, "%s keeps every picture and model" % called)
	_eq(players, 3, "the Play Store's and the two desktop ones")
	Release.whole = was
