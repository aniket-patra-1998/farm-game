extends TestSuite
## Picking things up and dropping them: what is carried is offered only to the buildings that will take it now
## (finished, of the right kind, with room), never to an unbuilt, broken or full one; a drop that can't happen
## sends what was lifted back where it came from. The building rules are worked out from the catalog's own data,
## so a new home is covered without a new test.

const FIT := HousingSystem.Fit


func _finished(id: String, uid: int) -> Dictionary:
	return {"uid": uid, "id": id, "row": 20, "col": 20, "t": 0, "level": 1, "inside": {}}


func test_201_every_home_takes_what_it_holds_only_when_finished_with_room() -> void:
	var g := _farm()
	var pairs := 0
	for id: String in g.items:
		var def := g.catalog.get_def(id) as BuildingDef
		if def == null or def.stores_anything():
			continue
		for item: String in g.items:
			var loose := {"uid": 7001, "id": item, "row": 0, "col": 0, "t": 0}
			if not def.accepts(item, str(g.item_data(item).get("kind", ""))) or g.is_home(loose):
				continue
			pairs += 1
			var home := _finished(id, 7000)
			_eq(g.homes.fit(home, item, {"uid": 7001}), FIT.FITS, "a finished %s takes a %s" % [id, item])
			var frame := _finished(id, 7000)
			frame["construction"] = {}
			_check(g.homes.fit(frame, item, {"uid": 7001}) != FIT.FITS, "an unbuilt %s takes no %s" % [id, item])
			if not g.is_one_each(home, item):
				home["inside"] = {item: g.capacity(home)}
				_check(g.homes.fit(home, item, {"uid": 7001}) != FIT.FITS, "a full %s takes no %s" % [id, item])
	_check(pairs >= 10, "many home and kind pairs were checked (%d)" % pairs)
	_done(g)


func test_202_the_barn_takes_things_only_once_it_is_repaired() -> void:
	var g := _farm()
	var barn := g.storage.barn()
	_check(barn.get("broken", false), "the barn starts broken")
	var samples := {}
	for id: String in g.items:
		var kind := str(g.item_data(id).get("kind", ""))
		if not samples.has(kind) and not g.catalog.get_def(id) is CropDef:
			samples[kind] = id
	for kind: String in ["tree", "animal", "decor"]:
		_check(samples.has(kind), "the catalog has a %s" % kind)
		g.set_objects(g.objects.filter(func(o: Dictionary) -> bool: return o["id"] == "barn"))
		g.add_object({"uid": 7100, "id": samples[kind], "row": 3, "col": 3, "t": 0})
		_eq(g.homes.fit(barn, samples[kind], {"uid": 7100}), FIT.BARN_BROKEN, "a broken barn takes no %s" % kind)
	barn.erase("broken")
	for kind: String in ["tree", "animal", "decor"]:
		g.set_objects(g.objects.filter(func(o: Dictionary) -> bool: return o["id"] == "barn"))
		g.add_object({"uid": 7100, "id": samples[kind], "row": 3, "col": 3, "t": 0})
		_eq(g.homes.fit(barn, samples[kind], {"uid": 7100}), FIT.FITS, "a repaired barn takes a %s" % kind)
	g.add_object({"uid": 7101, "id": "cow_shed", "row": 9, "col": 9, "t": 0, "level": 1, "inside": {}})
	_eq(g.homes.fit(barn, "cow_shed", {"uid": 7101}), FIT.WRONG_KIND, "but not a building")
	_done(g)


## Needs real frames and the real scene, so the runner awaits it.
func test_203_a_drop_on_a_home_that_cannot_take_it_sends_the_thing_back() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	var grid: FarmGrid = main.get("grid")
	var world: Farm3D = main.get("world_3d")
	var barn := Game.storage.barn()
	_check(barn.get("broken", false), "the barn is broken")
	_check(Game.place_somewhere("cow"), "a cow is on the farm")
	var cow: Dictionary = Game.objects[-1]
	var uid := int(cow["uid"])
	var at := Vector2i(int(cow["row"]), int(cow["col"]))
	await get_tree().process_frame
	# Lifted, and carried over the broken barn: it is not offered, and letting go sends the cow back.
	grid.start_placing("cow", uid)
	var over := _screen_of(world, barn)
	grid.placement.input(_touch(over, false))
	_eq(int(grid.placing.get("home", -2)), -1, "a broken barn is not a target")
	_eq(int(grid.placing.get("refused", -1)), int(barn["uid"]), "but it is known to be the one under the finger")
	grid.placement.input(_touch(over, true))
	_check(grid.placing.is_empty(), "letting go empties the hand")
	_eq(Game.storage.stored.size(), 0, "nothing was stored")
	_eq([int(Game.object_by_uid(uid)["row"]), int(Game.object_by_uid(uid)["col"])], [at.x, at.y],
		"the cow is where it was")
	# The barn mended, the same drop stores it.
	barn.erase("broken")
	await get_tree().process_frame
	grid.start_placing("cow", uid)
	grid.placement.input(_touch(over, false))
	_eq(int(grid.placing.get("home", -1)), int(barn["uid"]), "a repaired barn is a target")
	_check(grid.outliner.is_valid() and grid.outliner.call(int(barn["uid"])).size() >= 4, "with an outline to light")
	grid.placement.input(_touch(over, true))
	_check(grid.placing.is_empty(), "the hand is empty")
	_check(Game.object_by_uid(uid).is_empty(), "the cow has left the farm")
	_eq(Game.storage.stored.size(), 1, "and is in the barn")
	main.queue_free()
	await get_tree().process_frame


func _screen_of(world: Farm3D, building: Dictionary) -> Vector2:
	var fp := Game.footprint(building["id"])
	return world.camera.unproject_position(
		Vector3(int(building["col"]) + fp.x / 2.0, 0.3, int(building["row"]) + fp.y / 2.0))


func _touch(pos: Vector2, released: bool) -> InputEventScreenTouch:
	var e := InputEventScreenTouch.new()
	e.pressed = not released
	e.position = pos
	return e


## The homes that can take what is carried are lit round their own shapes (Outline3D), and only those: the
## verdicts are HousingSystem's. Needs real frames and the real scene, so the runner awaits it.
func test_680_only_the_homes_that_fit_are_lit_round_their_own_shape() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.set_objects([])
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var grid: FarmGrid = main.get("grid")
	var world: Farm3D = main.get("world_3d")
	Game.set_objects([])
	Game.add_object({"uid": 9301, "id": "cow_shed", "row": 1, "col": 1, "t": Game.now(), "level": 1, "inside": {}})
	Game.add_object({"uid": 9302, "id": "chicken_coop", "row": 1, "col": 7, "t": Game.now(), "level": 1, "inside": {}})
	Game.add_object({"uid": 9303, "id": "cow_shed", "row": 7, "col": 1, "t": Game.now(), "level": 1, "inside": {}})
	Game.add_object({"uid": 9304, "id": "cow", "row": 6, "col": 7, "t": Game.now()})
	Game.add_object({"uid": 9305, "id": "chicken", "row": 6, "col": 9, "t": Game.now()})
	var full := Game.object_by_uid(9303)
	full["inside"] = {"cow": Game.capacity(full)}
	for i in 240:   # (the models arrive over a few frames)
		if world.objects.model_of(9301) != null and world.objects.model_of(9302) != null \
				and world.objects.model_of(9303) != null:
			break
		await get_tree().process_frame
	var lit := func(uid: int) -> int:
		var n := 0
		for part in Outline3D.shape_of(world.objects.model_of(uid), true):
			n += 1 if part.layers & Outline3D.LAYER != 0 else 0
		return n
	_eq(world.outline.picked().size(), 0, "nothing carried: nothing lit")
	grid.start_placing("cow", 9304)
	_eq(grid.fitting_homes(), [9301] as Array[int], "a cow in hand: the dairy with room, not the coop, not the full dairy")
	await get_tree().process_frame
	await get_tree().process_frame
	_eq(world.outline.picked(), [9301] as Array[int], "the line is round that dairy alone")
	_check(lit.call(9301) > 0, "its parts are on the line's layer")
	_eq(lit.call(9302) + lit.call(9303), 0, "the coop's and the full dairy's are not")
	var shape := Outline3D.shape_of(world.objects.model_of(9301), false)
	_check(shape.size() > 0 and shape.all(func(part: GeometryInstance3D) -> bool:
		return part.get_aabb().size.y > Outline3D.FLAT), "a shape without its yard has no flat ground in it")
	_check(shape.all(func(part: GeometryInstance3D) -> bool:
		return not str(part.get_path()).contains(Outline3D.SKIP_UNDER)), "nor the frame of its next size")
	_check(world.objects.yarded(9301), "a dairy's yard is part of its shape")
	# Another thing in hand: the homes lit change with it.
	grid.cancel_placing()
	grid.start_placing("chicken", 9305)
	await get_tree().process_frame
	await get_tree().process_frame
	_eq(world.outline.picked(), [9302] as Array[int], "a chicken in hand: the coop alone")
	_eq(lit.call(9301), 0, "the dairy is let go of")
	# Put down or cancelled: nothing stays lit.
	grid.cancel_placing()
	await get_tree().process_frame
	await get_tree().process_frame
	_eq(world.outline.picked().size(), 0, "cancelled: nothing lit")
	_eq(lit.call(9302), 0, "and no part left on the layer")
	main.queue_free()


func test_746_collecting_animals_trees_and_homes_rolls_no_surprises() -> void:
	# Owner, 5 Dec: FarmVille's collects paid coins and a collectible chance only; the golden and super harvests
	# and bonus XP are the crops'. (Twenty loose animals rolled twenty times what their home did.)
	var g := _farm(true)
	for k in 10:
		g.add_object({"uid": 7400 + k, "id": "cow", "row": 6, "col": 4 + k, "t": g.now()})
	g.add_object({"uid": 7450, "id": "cow_shed", "row": 9, "col": 9, "t": g.now(), "level": 1, "inside": {"cow": 10}})
	var surprises := 0
	for d in 40:
		_skip(g, 86400 + 5)
		for k in 10:
			surprises += 1 if str(g.collect(7400 + k).get("drop", "")) != "" else 0
		surprises += 1 if str(g.collect(7450).get("drop", "")) != "" else 0
	_eq(surprises, 0, "440 collects, no golden, super or bonus-XP surprise")
	_check(not g.rewards.luck("collect") and g.rewards.luck("harvest"), "(the rule is data/rewards.json's)")
	_done(g)
