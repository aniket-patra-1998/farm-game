extends TestSuite
## What a tap does to each kind of thing (TapReactions; owner, 25 Dec).


func test_924_every_decoration_has_an_answer_and_every_shape_named_is_real() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TapReactions.FILE))
	var shapes := {}
	for id: String in Game.items:
		var it := Game.item_data(id)
		if str(it.get("kind", "")) == "decor":
			shapes[str(it.get("shape", ""))] = true
	var seen := {}
	for how: String in d["shapes"]:
		_check(how in ["leaves", "straw", "glint", "still"], "%s is something a tap can do" % how)
		for shape: String in d["shapes"][how]:
			_check(shapes.has(shape), "%s is a decoration's shape" % shape)
			_check(not seen.has(shape), "%s does one thing" % shape)
			seen[shape] = true
	_eq(TapReactions.kind_of({"id": "hay_bale"}), "straw", "straw flies off a hay bale")
	_eq(TapReactions.kind_of({"id": "bench"}), "rock", "a bench rocks: what is not named does")
	_eq(TapReactions.kind_of({"id": "apple_tree"}), "tree", "a tree")
	_eq(TapReactions.kind_of({"id": "tractor"}), "vehicle", "a vehicle")
	_eq(TapReactions.kind_of({"id": "bakery"}), "home", "a building")
	_eq(TapReactions.kind_of({"id": "cow"}), "", "an animal has its own already")


func test_925_a_tap_is_answered_in_kind_and_settles() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.objects.clear()
	var now := Game.now()
	for row: Array in [[9101, "apple_tree", 2, 2], [9102, "hay_bale", 2, 6], [9103, "tractor", 6, 2], [9104,
			"bench", 6, 6]]:
		Game.objects.append({"uid": row[0], "id": row[1], "row": row[2], "col": row[3], "t": now})
	Game.rebuild_occupancy()
	Game.player.guide_skipped = true
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	for k in 3:
		await get_tree().process_frame
	var world: Farm3D = main.get("world_3d")
	var grid: FarmGrid = main.get("grid")
	var taps := world.taps
	var leaves := world.trees.leaves
	_check(not taps.is_processing(), "nothing runs till something is tapped")
	var before := leaves.live()
	grid.object_poked.emit(9101, false)
	_eq(leaves.live() - before, TapReactions.TREE_LEAVES, "leaves fall from a tapped tree")
	before = leaves.live()
	grid.object_poked.emit(9101, true)
	_eq(leaves.live(), before, "one being gathered leaves that to its harvest")
	grid.object_poked.emit(9102, false)
	_eq(leaves.live() - before, TapReactions.BITS, "straw flies off a hay bale")
	grid.object_poked.emit(9103, false)
	_eq(taps._puffs.size(), TapReactions.PUFFS, "a tractor puffs")
	grid.object_poked.emit(9104, false)
	grid.plot_poked.emit(Game.index_of(8, 8))
	taps.tick(0.05)
	var push: Vector3 = ShaderGlobals.value(&"tap_wave", Vector3.ZERO)
	_check(absf(push.x - 8.5) < 0.01 and absf(push.y - 8.5) < 0.01 and absf(push.z) > 1.0,
		"what grows there is pushed over (%s)" % push)
	for k in 80:
		taps.tick(0.05)
	_eq((ShaderGlobals.value(&"tap_wave", Vector3.ZERO) as Vector3).z, 0.0, "and stands still again")
	_check(taps._puffs.is_empty() and not taps.is_processing(), "and nothing runs on")
	UiFx._calm = 1
	before = leaves.live()
	grid.object_poked.emit(9102, false)
	_eq(leaves.live(), before, "with Reduce motion only the small swell")
	UiFx._calm = -1
	main.free()
	Game.objects.clear()
	Game.rebuild_occupancy()


func test_926_a_rocked_thing_ends_upright() -> void:
	_eq(DecorLayer.rock_lean(0.0), 0.0, "it starts upright")
	_check(absf(DecorLayer.rock_lean(0.08)) > 0.05, "leans")
	_eq(DecorLayer.rock_lean(DecorLayer.ROCK_TIME), 0.0, "and ends upright")
	for k in 40:
		_check(absf(DecorLayer.rock_lean(k * 0.02)) <= DecorLayer.ROCK, "never far")
