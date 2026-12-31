extends TestSuite
## Building as an event (BuildingWorks): the scaffolding round a building that is being upgraded, and the new one
## unveiled behind a cloud.


func _farm_of(level: int) -> Dictionary:
	Game.saving_enabled = false
	Game.reset_game()
	Season.active = false
	Game.set_objects([{"uid": 71, "id": "chicken_coop", "row": 6, "col": 6, "t": Game.now(), "level": level,
		"inside": {}}])
	BuildTimers.take_time = true
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	return {"main": main, "objects": (main.get("world_3d") as Farm3D).objects, "o": Game.object_by_uid(71)}


func _over(farm: Dictionary) -> void:
	BuildTimers.take_time = false
	(farm["main"] as Node).queue_free()
	await get_tree().process_frame


func _within(done: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while not done.call() and Time.get_ticks_msec() < end:
		await get_tree().process_frame
	return done.call()


func test_1037_a_building_being_upgraded_stands_in_scaffolding_and_is_unveiled() -> void:
	var farm: Dictionary = await _farm_of(1)
	var objects: Objects3D = farm["objects"]
	var o: Dictionary = farm["o"]
	var old := objects._node(71)
	_check(BuildingWorks.of(old) == null, "a building at rest has no scaffolding")
	Game.builds.start_upgrade(o, 2)
	Game.objects_updated(71)
	await get_tree().process_frame
	await get_tree().process_frame
	var works := BuildingWorks.of(old)
	_check(works != null and objects._node(71) == old, "an upgrade begun, the scaffolding goes up round it")
	o["col"] = 7
	Game.objects_updated(71)
	Game.objects_changed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	old = objects._node(71)
	_check(BuildingWorks.of(old) != null, "moved meanwhile, it stands there too")
	var seen := []
	objects.unveiled.connect(func(_at: Vector3) -> void: seen.append(objects._node(71).visible))
	o["upgrade"]["until"] = Game.now() - 1
	Game.builds.finish_due()
	_check(objects.unveils_in(71) > 0.5, "its words wait until it is seen")
	await get_tree().process_frame
	await get_tree().process_frame
	var new := objects._node(71)
	_check(new != old and not new.visible and is_instance_valid(old) and old.visible,
		"done, the old one stands until the cloud")
	var shown: bool = await _within(func() -> bool: return new.visible, 3.0)
	_check(shown and seen == [false], "the new one comes behind the cloud")
	var clear: bool = await _within(func() -> bool: return BuildingWorks.of(new) == null and new.get_children().all(
		func(c: Node) -> bool: return not c is BuildingWorks), 3.0)
	_check(clear and not is_instance_valid(old), "and the scaffolding and the old one are gone")
	await _over(farm)


func test_1038_sold_or_kept_still_nothing_of_the_works_is_left() -> void:
	var farm: Dictionary = await _farm_of(1)
	var objects: Objects3D = farm["objects"]
	var o: Dictionary = farm["o"]
	Game.builds.start_upgrade(o, 2)
	o["upgrade"]["until"] = Game.now() - 1
	var old := objects._node(71)
	Game.builds.finish_due()
	await get_tree().process_frame
	await get_tree().process_frame
	Game.remove_object(o)
	Game.objects_changed.emit()
	var kept: WeakRef = weakref(old)   # (a lambda that holds what is freed is an error in the log)
	old = null
	var gone: bool = await _within(func() -> bool: return kept.get_ref() == null, 0.5)
	_check(objects._node(71) == null, "sold in the middle of it, it is gone")
	_check(gone, "and the old one with it")
	var calm := UiFx.calm()
	UiFx.set_calm(true)
	Game.add_object({"uid": 72, "id": "chicken_coop", "row": 2, "col": 2, "t": Game.now(), "level": 1, "inside": {}})
	await get_tree().process_frame
	await get_tree().process_frame
	o = Game.object_by_uid(72)
	Game.builds.start_upgrade(o, 2)
	o["upgrade"]["until"] = Game.now() - 1
	Game.builds.finish_due()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(objects.unveils_in(72) == 0.0 and objects._node(72).visible, "with Reduce motion it is simply there")
	UiFx.set_calm(calm)
	await _over(farm)


func test_1040_an_open_home_has_no_scaffolding_in_its_water() -> void:
	var model: Variant = BuildingSpec.model()
	for id: String in ["duck_pond", "gopher_garden", "chicken_coop", "bakery"]:
		var frame: Node3D = model.scaffold_round(Game.item_data(id), Game.footprint(id), 1)
		_check((frame.get_child_count() > 0) == (id in ["chicken_coop", "bakery"]), "%s: only walls get scaffolding" % id)
		frame.free()


## A card wrote "+%d XP" (31 Dec): its word was "XP", which was also the key of another text, so the label
## translated it again. No text may be another text's key.
func test_1039_no_word_is_the_key_of_another_text() -> void:
	var f := FileAccess.open("res://locale/strings.csv", FileAccess.READ)
	var texts := {}
	while not f.eof_reached():
		var row := f.get_csv_line()
		if row.size() > 1:
			texts[row[0]] = row[1]
	var twice := texts.keys().filter(func(k: String) -> bool:
		return texts.has(texts[k]) and texts[texts[k]] != texts[k])
	_check(twice.is_empty(), "translated twice: %s" % ", ".join(PackedStringArray(twice)))
