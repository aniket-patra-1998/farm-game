extends TestSuite
## Rows of cards that are made as they come into view (LateCards): the Market's shelves, the Farm Pass's track.


## A dialog's row of cards makes only what is seen of it (owner, 30 Dec: the pass and other dialogs "very
## laggy"): the rest as it is dragged there, any one at once when a "Go" asks for it; and a claim leaves the pass's
## track where it was.
func test_988_a_row_makes_only_the_cards_in_view() -> void:
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var level_was := Game.xp
	Game.xp = 999999
	var stall: Control = hud.stall()
	stall.call(&"open", MarketStall.SEEDS)
	for k in 12:
		await get_tree().process_frame
	var row := stall.find_children("*", "LateCards", true, false)[0] as LateCards   # not-ui
	var all := row.get_child_count()
	var made := func() -> int:
		return row.get_children().filter(func(room: Node) -> bool: return room.get_child_count() > 0).size()
	_check(all > 20, "a shelf of many (%d)" % all)
	_check(made.call() > 3 and made.call() < all, "a part of them made (%d of %d)" % [made.call(), all])
	var last: Control = row.get_child(-1)
	_check(last.custom_minimum_size.x > 0.0 and last.get_child_count() == 0, "the last has its room, and no card yet")
	(row.get_parent() as ScrollContainer).scroll_horizontal = 1000000
	await get_tree().process_frame
	await get_tree().process_frame
	_eq(last.get_child_count(), 1, "dragged there, its card is made")
	for room: Control in row.get_children():
		_eq(LateCards.card_in(room), room.get_child(0), "and any is made at once when asked for")
	stall.call(&"close")
	Game.farm_pass.turn()
	_check(Game.farm_pass.open(), "a pass runs")
	if Game.farm_pass.open():
		PassPage.open(hud)
		for k in 8:
			await get_tree().process_frame
		var track := hud.find_children("*", "LateCards", true, false).filter(func(n: Node) -> bool:
			return n != row and (n as Control).is_visible_in_tree())[0].get_parent().get_parent() as ScrollContainer
		track.scroll_horizontal = 300
		await get_tree().process_frame
		var at := track.scroll_horizontal
		hud.refresh_panels()
		for k in 8:
			await get_tree().process_frame
		_eq(UiKit.kept_place(PassTrack.PLACE).x, at, "the track is where it was after a refresh")
	Game.xp = level_was
	main.queue_free()


## The Market's front page counts what can be bought a few things a frame: each tile ends with the very number, also
## when the page is made again while it counts.
func test_994_the_market_counts_what_can_be_bought_to_the_end() -> void:
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var stall: Control = hud.stall()
	stall.call(&"open", "")
	await get_tree().process_frame
	stall.call(&"_front")
	for k in 600:
		if not stall.is_processing():
			break
		await get_tree().process_frame
	_check(not stall.is_processing(), "it comes to an end")
	var could: Dictionary = stall.get("_could_buy")
	_check(could.size() > 3, "each page was counted (%d)" % could.size())
	for page: String in could:
		var able := (stall.call(&"ids_of", page) as Array).filter(func(id: String) -> bool:
			return bool((stall.call(&"_face", id) as Dictionary).get("buyable", false))).size()
		_eq(int(could[page]), able, "%s: as many as can be bought" % page)
	stall.call(&"close")
	main.queue_free()
