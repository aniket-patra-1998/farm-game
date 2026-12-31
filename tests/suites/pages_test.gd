extends TestSuite
## The book's pages as one family (PageKit): their facts in the header, their cards the same width side by side.


func _main() -> Node:
	Game.saving_enabled = false
	Game.reset_game()
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	return main


func _settle() -> void:
	for k in 6:
		await get_tree().process_frame


func _list(hud: FarmHud) -> CardList:
	for n in hud.book.page().get_children():
		if n is CardList:
			return n
	return null


func test_1041_a_pages_cards_stand_side_by_side_alike() -> void:
	var main: Node = await _main()
	var hud: FarmHud = main.get("hud")
	for open: Callable in [hud.show_collections, hud.show_ribbons]:
		open.call()
		await _settle()
		var list := _list(hud)
		var cards := list.shown()
		_check(list.columns > 1 and cards.size() > list.columns, "several across (%d)" % list.columns)
		var wide: float = (cards[0] as Control).size.x
		_check(cards.all(func(c: Control) -> bool: return absf(c.size.x - wide) < 1.5),
			"every card as wide as the others, whatever its words")
		_check(cards.all(func(c: Control) -> bool: return c.position.x + c.size.x <= list.size.x + 1.0),
			"and none past the page's edge")
	hud.close_panels()
	main.queue_free()
	await get_tree().process_frame


func test_1042_the_header_says_what_its_own_page_says() -> void:
	var main: Node = await _main()
	var hud: FarmHud = main.get("hud")
	var head := hud.book.get("_head") as Control
	hud.show_ribbons()
	await _settle()
	_check(head.get_child_count() == 1, "the ribbons won stand in the header")
	hud.show_settings()
	await _settle()
	_check(head.get_child_count() == 0, "and leave with their page")
	var coll: Dictionary = Game.collectibles.collections[0]
	for item: Dictionary in coll["items"]:
		Game.collectibles.owned[item["id"]] = 20
	hud.show_collections()
	await _settle()
	_check(head.get_child_count() == HudBooks.SHOWS.size(), "Collections offers which sets to show")
	(head.get_child(1) as Button).pressed.emit()
	await _settle()
	_check(", ".join(_list(hud).ids) == str(coll["id"]), "Ready to trade: the one set that is whole")
	var trade := _list(hud).find_child("Trade_*", true, false) as Button
	_check(trade != null, "with its Trade on the card")
	(head.get_child(0) as Button).pressed.emit()
	await _settle()
	_check(_list(hud).ids.size() >= Game.collectibles.collections.size(), "All: every set again")
	hud.close_panels()
	main.queue_free()
	Game.reset_game()
	await get_tree().process_frame
