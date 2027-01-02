extends TestSuite
## The player's way to a merged home (MergePage, MergeEgg, HatchShow): from a full home's sheet to the page, the place,
## the warming egg, the hatching, and its golden egg a day.

const FARM := "poultry_farm"
const EGG := 73


func _home(uid: int, id: String, level: int, row: int, col: int, inside: Dictionary) -> Dictionary:
	return {"uid": uid, "id": id, "row": row, "col": col, "t": Game.now(), "level": level, "inside": inside}


## A running farm with both homes far apart, the pond full or not.
func _open(ducks := 40) -> Node:
	Game.saving_enabled = false
	Game.reset_game()
	Season.active = false
	BuildTimers.take_time = true
	Game.farm_size = 24
	for i in Game.plots.size():
		Game.plots[i] = {"state": "grass"}
	Game.set_objects([_home(71, "chicken_coop", 5, 1, 1, {"chicken": 100}), _home(72, "duck_pond", 3, 18, 18,
		{"duck": ducks})])
	Game.next_uid = EGG
	Game.rebuild_occupancy()
	Game.coins = 900000
	for m in ["bricks", "nails", "boards"]:
		Game.parts[m] = 50
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await _settle(3)
	return main


func _settle(frames := 6) -> void:
	for k in frames:
		await get_tree().process_frame


func _shut(main: Node) -> void:
	BuildTimers.take_time = false
	Game.weather_override = ""
	(main.get("hud") as FarmHud).close_panels()
	main.queue_free()
	await get_tree().process_frame


func _tile(world: Farm3D, row: int, col: int) -> Vector2:
	return world.camera.unproject_position(Vector3(col + 0.5, 0, row + 0.5))


func _touch(pos: Vector2, released: bool) -> InputEventScreenTouch:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.pressed = not released
	e.position = pos
	return e


func _named(hud: FarmHud, called: String) -> Button:
	return hud.book.page().find_child(called, true, false) as Button


func _words(hud: FarmHud) -> String:
	var out := ""
	for l: Label in hud.book.page().find_children("*", "Label", true, false):
		out += l.text + "|"
	return out


func test_1073_a_full_homes_sheet_leads_to_the_page_and_the_page_says_what_is_missing() -> void:
	var main: Node = await _open(28)
	var hud: FarmHud = main.get("hud")
	hud.show_building(71)
	await _settle()
	_check(hud.sheet._merge.is_visible_in_tree(), "the largest coop's sheet shows what it can become part of")
	_check(hud.sheet._next.text.contains(Game.building_def("duck_pond").size_name(3)), "and the home it joins")
	hud.sheet._merge.pressed.emit()
	await _settle()
	_check(hud.book.is_open(), "a tap opens the page")
	_check(_words(hud).contains(tr("MERGE_LACKS_ANIMALS") % 12), "which says what the pond still lacks")
	_check(_named(hud, "Place").disabled and _named(hud, "Go_duck_pond") != null, "no place to pick yet: to the pond")
	Game.object_by_uid(72)["inside"] = {"duck": 40}
	hud.refresh_panels()
	await _settle()
	_check(not _named(hud, "Place").disabled and _named(hud, "Go_duck_pond") == null, "both full, its place is picked")
	Game.object_by_uid(71)["level"] = 4
	hud.close_panels()
	hud.show_building(71)
	await _settle()
	_check(not hud.sheet._merge.visible, "a smaller coop's sheet shows its next size, as it did")
	await _shut(main)


func test_1074_it_is_placed_as_anything_is_and_its_egg_warms_there() -> void:
	var main: Node = await _open()
	var hud: FarmHud = main.get("hud")
	var grid: FarmGrid = main.get("grid")
	var world: Farm3D = main.get("world_3d")
	MergePage.open(hud, FARM)
	await _settle()
	_named(hud, "Place").pressed.emit()
	await _settle(30)
	_eq(str(grid.placing.get("item", "")), FARM, "it is in hand")
	grid.cancel_placing()
	_eq([Game.coins, Game.objects.size()], [900000, 2], "put away again it has cost nothing")
	grid.start_placing(FARM)
	await _settle(30)
	_check(int(grid.placing["row"]) >= 0, "it starts out where it fits")
	grid.placement.input(_touch(_tile(world, 10, 10), false))
	grid.placement.input(_touch(_tile(world, 10, 10), true))
	await _settle()
	_check(hud.merge_check.is_open() and Game.objects.size() == 2, "let go, it is asked about before anything is paid")
	(hud.merge_check.find_child("Keep", true, false) as Button).pressed.emit()
	await _settle()
	_check(not hud.merge_check.is_open() and not grid.placing.is_empty(), "Not here: still in hand")
	grid.placement.input(_touch(_tile(world, 10, 10), false))
	grid.placement.input(_touch(_tile(world, 10, 10), true))
	await _settle()
	(hud.merge_check.find_child("Build", true, false) as Button).pressed.emit()
	await _settle()
	_check(grid.placing.is_empty() and Game.coins == 150000, "Build here: paid for and put down")
	var egg := Game.merges.egg(FARM)
	_check(not world.objects._node(EGG).find_children("*", "MergeEgg", true, false).is_empty(), "its egg lies there")
	hud.show_building(EGG)
	await _settle()
	var said := _words(hud)
	_check(range(4).any(func(ago: int) -> bool: return said.contains(UiTheme.tidy(MergePage.words_of("MERGE_WARMING")
		% FarmGrid.format_duration(Game.builds.left(egg) + ago)))),
		"a tap on it says how long it takes (a few seconds may have gone by since)")
	var off := _named(hud, "CallOff")
	off.pressed.emit()
	_check(not Game.merges.egg(FARM).is_empty(), "calling it off asks once more")
	off.pressed.emit()
	await _settle()
	_check(Game.merges.egg(FARM).is_empty() and Game.coins == 900000, "then it is gone and everything is back")
	await _shut(main)


func test_1075_the_hatching_shows_the_new_farm_at_its_end_and_a_tap_ends_it() -> void:
	for tapped: bool in [false, true]:
		var main: Node = await _open()
		var world: Farm3D = main.get("world_3d")
		Game.merges.start(FARM, 10, 10)
		await _settle()
		Game.merges.egg(FARM)["construction"]["until"] = Game.now() - 1
		var old: Array[Node3D] = [world.objects._node(71), world.objects._node(72), world.objects._node(EGG)]
		(main.get("hud") as FarmHud).show_building(EGG)
		_check(not Game.merges.is_egg(Game.object_by_uid(EGG)) and Game.objects.size() == 1, "the farm is changed at once")
		await _settle()
		var shows := world.objects.find_children("*", "HatchShow", true, false)
		_eq(shows.size(), 1, "a tap on the ready egg plays its hatching")
		var show := shows[0] as HatchShow
		var new := world.objects._node(EGG)
		_check(new != null and not new.visible and old.all(func(n: Node3D) -> bool: return is_instance_valid(n)),
			"the new farm is out of sight, the old things still there")
		_check(Game.modal_open, "and nothing else takes a tap")
		if tapped:
			show.skip()
		else:
			show.set_process(false)
			for t: float in [0.5, 1.0, 2.0, 2.7, 3.4]:
				show.at(t)
			_check(not new.visible, "nor is it seen before the egg opens")
			show.at(HatchShow.READY + 0.01)
			_check(new.visible, "it stands there as the egg opens")
			show._process(HatchShow.LENGTH + 1.0)
		await _settle(3)
		_check(world.objects._node(EGG).visible, "the farm stands there")
		_check(world.find_children("*", "HatchShow", true, false).is_empty(), "and its show is over")
		_eq(world.objects._node(EGG).process_mode, Node.PROCESS_MODE_INHERIT, "its birds move")
		_check(old.all(func(n: Variant) -> bool: return not is_instance_valid(n)), "the old things are gone")
		await _shut(main)


func test_1076_it_is_found_in_the_market_told_by_the_phone_and_has_a_goal() -> void:
	var main: Node = await _open(28)
	var hud: FarmHud = main.get("hud")
	_check(hud.market.all_for_sale().has(FARM), "the Market's search finds it")
	_eq(hud.market.card_face(FARM)["badge"], ["", tr("MERGE_MADE")], "as something made, not bought")
	hud.market.tap(FARM, Callable())
	await _settle()
	_check(hud.book.is_open() and _named(hud, "Place") != null, "its card opens the page")
	Game.object_by_uid(71)["level"] = 4
	Game.object_by_uid(72)["level"] = 2
	_check(not Game.merges.in_sight(FARM), "no goal while neither home is at its last size")
	Game.object_by_uid(71)["level"] = 5
	_check(Game.merges.in_sight(FARM), "one at its last size opens it")
	Game.object_by_uid(72)["level"] = 3
	Game.object_by_uid(72)["inside"] = {"duck": 40}
	Game.merges.start(FARM, 10, 10)
	_check(PhoneNotices._more(Game).any(func(n: Dictionary) -> bool: return n["text"] == tr("NOTIFY_EGG")),
		"the phone tells when the egg is ready")
	Release.whole = false
	_check(not HudMarket._for_sale(FARM) and not Game.merges.in_sight(FARM), "none of it in this release")
	Release.whole = true
	await _shut(main)


func test_1077_a_tap_takes_the_golden_egg_of_the_day_first() -> void:
	var main: Node = await _open()
	var world: Farm3D = main.get("world_3d")
	var grid: FarmGrid = main.get("grid")
	Game.set_objects([_home(74, FARM, 1, 8, 8, {"chicken": 100, "duck": 40})])
	Game.objects_changed.emit()
	await _settle(30)
	var birds := world.objects.fill_of(74).birds()
	_check(birds._gift != null and birds._gift.visible, "it lies at the statue's foot")
	grid._act_on_object(Game.object_by_uid(74), true)
	_check(not Game.merges.gift_ready(Game.object_by_uid(74)), "a tap takes it")
	await _settle()
	_check(not birds._gift.visible, "and it is gone until tomorrow")
	await _shut(main)


## On a full farm the box says what goes to the Barn, and a home that went there sends its light from the Barn.
func test_1084_the_box_shows_what_goes_to_the_barn() -> void:
	var main: Node = await _open()
	var hud: FarmHud = main.get("hud")
	var world: Farm3D = main.get("world_3d")
	Game.add_object(_home(90, "barn", 1, 1, 18, {}))
	Game.add_object({"uid": 91, "id": "hay_bale", "row": 12, "col": 12, "t": Game.now()})
	Game.add_object({"uid": 92, "id": "hay_bale", "row": 13, "col": 12, "t": Game.now()})
	Game.objects_changed.emit()
	await _settle(20)
	_eq(MergeCheck.counted(Game.merges.site.in_the_way(FARM, 10, 10)), [["hay_bale", "×2"]], "two bales in the way")
	hud.merge_check.open(FARM, 1, 1)
	await _settle()
	var said := ""
	for l: Label in hud.merge_check.find_children("*", "Label", true, false):
		said += l.text + "|"
	_check(said.contains(tr("MERGE_ASK_AWAY")) and said.contains(tr("MERGE_ASK_HOME")
		% Game.building_def("chicken_coop").size_name(5)), "it says what goes, and its own home")
	hud.merge_check.back()
	_check(Game.merges.start(FARM, 1, 1), "placed over the coop")
	await _settle(20)
	Game.merges.egg(FARM)["construction"]["until"] = Game.now() - 1
	Game.merges.hatch(int(Game.merges.egg(FARM)["uid"]))
	await _settle()
	var shows := world.objects.find_children("*", "HatchShow", true, false)
	_eq(shows.size(), 1, "it hatches with its show")
	if not shows.is_empty():
		var show := shows[0] as HatchShow
		_check(show._homes[0].position.distance_to(world.objects._node(90).position) < 0.01, "a light from the Barn")
		show.skip()
	await _settle(3)
	_check(world.objects._node(int(Game.objects.back()["uid"])) != null, "and the farm stands")
	await _shut(main)
