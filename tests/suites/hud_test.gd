extends TestSuite
## Every panel the HUD can open builds without a script error, with a full farm behind it (the panels live in
## scripts/hud/ and are only built when opened, so a broken one would otherwise show only to a player).

const SETTLE_FRAMES := 60   # frames a sweep waits at most for a panel to stop moving
const ADS_SCRIPT := "res://scripts/systems/rewarded_ads.gd"   # (Android only: read, never run, here)
const PHONE_LEAST := 28   # a dense phone's smallest text (UiTheme: 14 dp at 480 dpi on a 1080-pixel-high screen)
const SCREENS := [   # the shapes the panels are held to: a name, the screen's pixels (held sideways), its dpi
	["small phone 20:9", Vector2i(1600, 720), 270], ["phone 16:9", Vector2i(1920, 1080), 440],
	["phone 20:9", Vector2i(2400, 1080), 400], ["tall phone 21:9", Vector2i(2520, 1080), 410],
	["tablet 16:10", Vector2i(2560, 1600), 280], ["tablet 4:3", Vector2i(2048, 1536), 320]]
const TOUCH_MM := 7.0   # the least a button may be across, on the screen (Android asks 48 dp: 7.6 mm)
const OVERLAP_SHARE := 0.25   # two buttons overlap when this share of the smaller one lies under the other


func test_145_every_hud_panel_opens_on_the_showcase_farm() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.open_showcase()
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	_check(hud != null, "the HUD exists")
	if hud == null:
		main.queue_free()
		await get_tree().process_frame
		return
	var book: BookPanel = hud.get("book")
	var opened := 0
	hud.show_market()
	_check(hud.stall().is_open(), "show_market opens the market stall")
	hud.stall().close()
	opened += 1
	for panel in ["show_collections", "show_ribbons", "show_settings"]:
		hud.call(panel)
		opened += 1
		_check(book.is_open(), "%s opens the book" % panel)
	var seen := {}
	for f in Game.feeds.feed_ids():
		Game.feeds.add(f)   # so the feed cards have buttons to build
	for o in Game.objects.duplicate():
		var key := str(o["id"])
		var opens := Game.kind_of(o) in ["building", "bloom"] or Game.feeds.is_feedable(o)  # (what the farm opens)
		if seen.has(key) or not opens:
			continue
		seen[key] = true
		hud.show_building(int(o["uid"]))
		opened += 1
		var sheet_up: bool = hud.sheet != null and hud.sheet.is_open()   # (a finished building opens as its sheet)
		_check(book.is_open() or sheet_up, "tapping %s opens its panel" % key)
	_check(opened > 20, "many different panels were opened (%d)" % opened)
	var box := VBoxContainer.new()
	main.add_child(box)
	hud.barn.build_barn_storage(box)
	_check(box.get_child_count() > 0, "the barn's storage list builds")
	book.close_panel()  # (the book holds the farm's taps while open: leave it as found)
	await get_tree().process_frame
	Game.open_own_farm()
	await get_tree().process_frame
	main.queue_free()
	await get_tree().process_frame


func test_146_the_perf_readout_counts_frames_and_is_kept_switched() -> void:
	var r := PerfReadout.new()
	add_child(r)
	for k in 10:
		r._process(0.02)
	var text := r.text_now()
	_check(text.contains("20.0"), "ten 20 ms frames read as 20.0 ms (%s)" % text.replace("\n", " | "))
	r._process(0.1)
	_check(r.text_now().contains("100.0"), "the worst frame shows")
	r.free()
	var was := PerfReadout.wanted()
	PerfReadout.set_wanted(true)
	_check(PerfReadout.wanted(), "switched on, it stays on (in a debug build)")
	PerfReadout.set_wanted(was)
	_eq(PerfReadout.wanted(), was, "and back")


## The HUD at the shapes phones and tablets come in: every part on screen, none on another, every button big
## enough for a thumb, and the five tools in FarmVille's order (no Move: hold lifts; Store and Sell on the thing).
func test_147_the_hud_fits_every_screen_shape_without_overlaps() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var ids: Array[String] = []
	for t: Array in HudTools.TOOLS:
		ids.append(str(t[0]))
	_eq(ids, ["hand", "plow", "plant", "harvest", "fertilize"], "the five tools (Store and Sell on the thing; hold lifts)")
	var window := get_tree().root
	var was := window.size
	for shape: Vector2i in [Vector2i(1280, 720), Vector2i(2340, 1080), Vector2i(1024, 768), Vector2i(2560, 1600)]:
		window.size = shape
		await get_tree().process_frame
		await get_tree().process_frame
		var view := hud.get_viewport().get_visible_rect()
		var parts: Array[Control] = hud.top.hideable()
		parts.append(hud.tools.panel)
		parts.append_array(hud.side.hideable())
		for a in parts:
			var ra := a.get_global_rect()
			_check(view.grow(1.0).encloses(ra), "%s: %s is on screen (%s in %s)" % [shape, a.name, ra, view.size])
			for b in parts:
				if a == b or a.is_ancestor_of(b) or b.is_ancestor_of(a):
					continue
				if a.get_global_rect().intersects(b.get_global_rect()):
					_check(false, "%s: %s and %s don't overlap" % [shape, a.name, b.name])
		for b: Button in hud.find_children("*", "Button", true, false):
			if b.is_visible_in_tree() and not b.get_parent() is HFlowContainer:
				_check(b.size.x >= 44.0 and b.size.y >= 44.0, "%s: a button is big enough to tap (%s)" % [shape, b.size])
	window.size = was
	main.queue_free()
	await get_tree().process_frame


func test_148_plant_asks_for_a_seed_and_the_eye_hides_the_interface() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var grid: FarmGrid = main.get("grid")
	(hud.tools.buttons["plant"] as Button).pressed.emit()
	_check(hud.stall_up() and hud.stall().page == MarketStall.SEEDS, "Plant opens the Market's seeds")
	hud.choose_seed("strawberries")
	_check(not hud.stall_up(), "picking a seed closes it")
	_eq(grid.tool, "plant", "and the plant tool is in hand")
	_eq(grid.selected_crop, "strawberries", "with that seed")
	_check((hud.tools.buttons["plant"] as Button).button_pressed, "Plant is lit")
	(hud.tools.buttons["harvest"] as Button).pressed.emit()
	_eq(grid.tool, "harvest", "Harvest goes in hand")
	hud.set_interface_hidden(true)
	_check(not hud.tools.panel.visible and not hud.top.xp.visible and not hud.side.menu.visible,
		"hiding the interface hides it all")
	hud.set_interface_hidden(false)
	_check(hud.tools.panel.visible, "and brings it back")
	main.queue_free()
	await get_tree().process_frame


## The Market opens on its shelves as tabs; every shelf is a grid with a card for every item of its kind, and
## tapping a card of something affordable puts it in hand to place.
func test_149_the_market_stall_sells_every_item_on_its_page() -> void:
	# (docs/MARKET.md, owner's picks 2 Dec: a front page of categories, a page of tall cards each, a detail card
	# with Buy.) Every item for sale is on exactly one page, counted from the catalog's classes.
	Game.saving_enabled = false
	Game.reset_game()
	Game.coins = 1000000
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	hud.show_market()
	var st: MarketStall = hud.stall()
	_check(st.is_open() and st.page == "", "the Market opens on its front page")
	var want := {}
	for id in Game.item_order:
		var it := Game.item_data(id)
		if int(it["unlock_level"]) >= 99 or not Release.has(id):
			continue
		var page := st.page_of(id)
		want[page] = int(want.get(page, 0)) + 1
		if Game.catalog.get_def(id) is BuildingDef and not hud.market.on_limited_shelf(id):
			var n := 0
			for tab: Array in HudMarket.BUILDING_TABS:
				n += 1 if hud.market.building_section(str(tab[0])).has(id) else 0
			_eq(n, 1, "%s is in exactly one section of the Buildings page" % id)
	for page: String in ["tree", "animal", "building", "decor", "vehicle"]:
		var ids := st.ids_of(page)
		var extra := 1 if page in ["building", "decor"] else 0   # (the land card, the Mystery Box)
		_eq(ids.size() - extra, int(want.get(page, 0)), "the %s page has a card for each" % page)
		if page == "animal":
			_eq(ids.filter(func(i: String) -> bool: return Game.limited.is_limited(i)).size(), 0,
				"the limited animals are on the Limited page and no other")
	_eq(st.page_of("rose_bloom"), "tree", "blooms are sold with the trees")
	_eq(st.page_of("gem"), MarketStall.GEMS, "the gem meter's + opens the gem packs")
	var placed := []
	hud.place_requested.connect(func(id: String) -> void: placed.append(id))
	hud.show_market_for("decor")
	await get_tree().process_frame
	var locked := ""
	var open := ""
	for id in st.ids_of("decor"):
		if id == MarketStall.BOX:
			continue
		var face: Dictionary = hud.market.card_face(id)
		if locked == "" and not face["buyable"]:
			locked = id
		if open == "" and face["buyable"]:
			open = id
	_check(locked != "" and open != "", "the decorations have one card that can be bought and one that can't")
	st.show_detail(locked)
	await get_tree().process_frame
	var buy := st.find_child("MarketBuy", true, false) as Button
	_check(buy != null and buy.disabled and placed.is_empty(), "its detail says why, Buy off, nothing bought")
	st.call("_buy", locked)
	_check(placed.is_empty(), "nor when asked to buy it anyway")
	st.show_detail(open)
	await get_tree().process_frame
	buy = st.find_child("MarketBuy", true, false) as Button
	_check(buy != null and not buy.disabled, "a card that can be bought has Buy on")
	buy.pressed.emit()
	_check(placed == [open] and not st.is_open(), "Buy puts that item in hand, once, and closes the Market")
	_check(not Game.modal_open, "and lets the farm go")
	main.queue_free()
	await get_tree().process_frame


## Item pictures are made for the cards on screen first (the ones asked for last), and kept under a key that
## changes with the item's data, so an item that changes gets a new picture.
func test_150_item_pictures_come_on_screen_first_and_are_kept_by_key() -> void:
	var was_waiting := ItemIcons._waiting.duplicate()
	var was_asked := ItemIcons._asked.duplicate()
	ItemIcons._waiting.assign(["a_item", "b_item", "c_item"])
	ItemIcons._asked = {"a_item": 5, "b_item": 9, "c_item": 9}
	_eq(ItemIcons._next(), "b_item", "the first of the cards asked for last comes first")
	ItemIcons._asked["a_item"] = 12
	_eq(ItemIcons._next(), "a_item", "a card asked for again moves ahead")
	ItemIcons._waiting.assign(was_waiting)
	ItemIcons._asked = was_asked
	_check(ItemIcons._file("cow") != ItemIcons._file("chicken"), "each item has its own picture file")
	_check(ItemIcons._file("cow").begins_with(ItemIcons.CACHE + "/cow-"), "kept under the item's name and key")


## Every building's panel opens with its picture, name and state, and Move, Turn and Sell; a refusal is
## explained under the buttons (from Game.buildings), and selling asks twice.
func test_151_a_building_panel_moves_turns_and_sells_or_says_why_not() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.coins = 1000000
	Game.xp = Game.xp_for_level(20)
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var book: BookPanel = hud.get("book")
	var spot := Vector2i(-1, -1)
	for r in Game.farm_size:
		for c in Game.farm_size:
			if spot.x < 0 and Game.can_place("chicken_coop", r, c):
				spot = Vector2i(r, c)
	_check(Game.buy_and_place("chicken_coop", spot.x, spot.y), "a Coop")
	var coop := Game.object_at(Game.index_of(spot.x, spot.y))
	hud.show_building(int(coop["uid"]))
	var buttons := {}
	for b: Button in hud.sheet.find_children("*", "Button", true, false):
		if not b.is_queued_for_deletion() and b.is_visible_in_tree():
			buttons[b.text] = b
	for word: String in [tr("TOOL_MOVE"), tr("TOOL_SELL")]:
		_check(buttons.has(word), "the panel offers %s" % word)
	var turn := Game.buildings.can_rotate(coop)
	_eq(buttons.has(tr("TURN")), turn.ok(),
		"Turn is offered only to what can ever turn")
	if buttons.has(tr("TURN")):
		var was := GameState.turn_of(coop)
		(buttons[tr("TURN")] as Button).pressed.emit()
		_eq(GameState.turn_of(coop) != was, turn.ok(), "Turn turns it exactly when the rules allow")
	# Something that can't be sold (the starter Barn) has Sell greyed, with the reason already showing.
	var barn := Game.storage.barn()
	if not barn.is_empty():
		hud.show_building(int(barn["uid"]))
		# What is never sold (the Barn) has no Sell and no word about it, as what never turns has no Turn.
		var refusal := Game.buildings.can_sell(barn)
		var shown := false
		var told := false
		for b: Button in book.find_children("*", "Button", true, false):
			shown = shown or (not b.is_queued_for_deletion() and b.text == tr("TOOL_SELL") and b.is_visible_in_tree())
		for l: Label in book.find_children("*", "Label", true, false):
			told = told or (not l.is_queued_for_deletion() and l.is_visible_in_tree() and l.text.contains(refusal.text))
		_check(not refusal.ok() and not shown and not told, "the Barn, never sold, has no Sell and no refusal under it")
		hud.show_building(int(coop["uid"]))
		buttons.clear()
		for b: Button in hud.sheet.find_children("*", "Button", true, false):
			if not b.is_queued_for_deletion():
				buttons[b.text] = b
	var sell: Button = buttons[tr("TOOL_SELL")]
	_check(Game.buildings.sell_asks(coop), "a Coop is worth keeping: its sale asks in a box")
	sell.pressed.emit()
	await _settled(hud)
	_check(not Game.object_by_uid(int(coop["uid"])).is_empty(), "Sell only asks")
	_check(hud.sell_check.is_open() and not hud.sheet.is_open(), "the sale's box takes the sheet's place")
	await get_tree().create_timer(SellCheck.ARM_TIME + 0.1).timeout
	(hud.sell_check.find_child("Sell", true, false) as Button).pressed.emit()
	_check(Game.object_by_uid(int(coop["uid"])).is_empty(), "its Sell sells it")
	main.queue_free()
	await get_tree().process_frame


## Mastery shows where FarmVille showed it: three stars and the way to the next on every seed, tree and animal
## card; a seed card picks its crop.
func test_328_seed_tree_and_animal_cards_wear_their_mastery_stars() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	var crop: String = Game.crop_order[0]
	var need: Array = Game.mastery.thresholds(crop)
	Game.mastery.points[crop] = int(need[0]) + (int(need[1]) - int(need[0])) / 2
	_eq(Game.mastery.stars(crop), 1, "(one star earned)")
	_check(is_equal_approx(Game.mastery.progress(crop), 0.5), "half way to the second")
	_eq(Game.mastery.next_need(crop), int(need[1]), "the second star's points are next")
	Game.mastery.points[crop] = int(need[2])
	_eq(Game.mastery.progress(crop), 1.0, "a mastered crop's bar is full")
	var stars := MasteryStars.of(crop)
	_eq(stars.earned, 3, "and its card shows three stars")
	stars.free()
	var deco := ""
	for id: String in Game.items:
		if str(Game.items[id].get("kind", "")) == "decor":
			deco = id
			break
	_check(MasteryStars.of(deco) == null, "a decoration has no mastery, so no stars")
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var content := VBoxContainer.new()
	hud.seeds.build_seeds(content)
	var list: CardList = content.find_children("*", "CardList", true, false)[0]
	_eq(list.ids.size(), hud.seeds.shelf().size(),
		"a card for every crop on the shelf: those to plant and the next to unlock (test 583)")
	_eq(hud.seeds.seed_face(crop)["stars"], [3, 1.0], "each wearing its stars")
	# The card's price is what a harvest pays now: three stars raise it (it showed the bare price before).
	var price := int(Game.crops[crop]["sell_price"])
	var pays := Game.field.sells_for(crop, Game.off_season(crop))
	var raised := roundi(price * (1.0 + 3 * Balance.f("economy.mastery_price_bonus"))
		* (Balance.f("seasons.off_price_mult") if Game.off_season(crop) else 1.0))
	_eq(pays, raised, "a mastered crop sells for its price raised by its stars")
	_check(str(hud.seeds.seed_face(crop)["line"]).contains("earns %d" % pays), "and its seed card says so")
	list.press(crop)
	_eq(main.get("grid").get("selected_crop"), crop, "tapping a card picks its seed")
	content.free()
	main.free()
	Game.reset_game()


## Every "what's inside" row shows each thing's picture, count and name: animals in a home, bushels (crops) and a
## recipe's inputs, and the building parts; so every crop and part has a picture model and a name.
func test_330_contents_rows_show_a_picture_a_count_and_a_name_for_everything() -> void:
	for id: String in Game.crops.keys() + GameState.part_ids:
		var model := ItemIcons._model(id)
		_check(model != null, "%s has a picture" % id)
		_check(Game.name_of(id) != "", "and a name")
		if model != null:
			model.free()
	var crop: String = Game.crop_order[0]
	var row := UiKit.count_row([[crop, "3/5", true], [GameState.part_ids[0], "×2"]])
	_eq(row.get_child_count(), 2, "one tile each")
	var names := row.find_children("*", "Label", true, false).filter(
		func(l: Label) -> bool: return l.has_meta(&"count_name"))
	_eq((names[0] as Label).text, Game.name_of(crop), "its name under it")
	var counts := (row.get_child(0) as Node).find_children("*", "Label", true, false)
	_check(counts.any(func(l: Label) -> bool: return l.text == "3/5"), "its count on it")
	row.free()


## Every collection item has a picture: a look whose shape ThingIcon draws, and two colours.
func test_331_every_collection_item_has_a_picture() -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/collections.json"))
	var n := 0
	for coll: Dictionary in (data as Dictionary)["collections"]:
		for item: Dictionary in coll["items"]:
			var look: Array = item.get("look", [])
			_check(look.size() == 3 and ThingIcon.SHAPES.has(str(look[0])), "%s has a known shape" % item["name"])
			_check(look.size() == 3 and Color.html_is_valid(str(look[1])) and Color.html_is_valid(str(look[2])),
				"%s has its two colours" % item["name"])
			n += 1
	_check(n >= 100, "(every item looked at: %d)" % n)


## Every ribbon tier the data names has its colour in the theme, so a fifth tier can't come out magenta.
func test_332_every_ribbon_tier_has_its_colour() -> void:
	var tiers: Array = Game.ribbons.ribbon_data.get("tiers", [])
	_check(tiers.size() >= 4, "(the four tiers)")
	var colours: Array = UiTheme.colors()
	for k in tiers.size():
		_check(colours.has("ribbon_tier_%d" % k), "tier %d (%s) has a colour" % [k, tiers[k]])


## The interface keeps clear of a phone's notch and gesture bar: a safe area's insets in the view's own units.
func test_334_the_interface_keeps_inside_the_safe_area() -> void:
	var inset := Display.insets_for(Vector2(1080, 2400), Rect2(0, 120, 1080, 2400 - 120 - 60), Vector2(540, 1200))
	_eq(inset, Vector4(0, 60, 0, 30), "a notch at the top and a gesture bar below, at the view's half scale")
	_eq(Display.insets_for(Vector2(1920, 1080), Rect2(0, 0, 1920, 1080), Vector2(1920, 1080)), Vector4.ZERO,
		"no cut-outs: nothing moves")
	# Owner, 19 Nov (an iQOO 15R): icons sat in the phone's rounded corners, which no safe area reports.
	_eq(Display.at_least(Vector4(0, 0, 90, 0), Vector4(30, 12, 30, 12)), Vector4(30, 12, 90, 12),
		"every side keeps a phone's edge; a camera hole's side keeps its own, bigger one")
	_check(ItemIcons.side() >= ItemIcons.SIDE and ItemIcons.side() <= ItemIcons.SIDE_MOST,
		"pictures are made at this screen's density, within bounds")


## The interface takes a set share of the screen, and on a phone never less than a comfortable touch.
func test_337_the_interface_scales_with_the_screen() -> void:
	var rules := {"short_share": 0.075, "touch_mm": 7.0, "least": 0.7, "most": 1.2}
	_check(is_equal_approx(UiTheme.scale_for(720.0, 64.0, 1.0, 96.0, false, rules), 0.075 * 720.0 / 64.0),
		"a computer: its share of the screen")
	var phone := UiTheme.scale_for(720.0, 64.0, 2.0, 440.0, true, rules)
	_check(64.0 * phone * 2.0 / 440.0 * 25.4 >= 6.99, "a dense phone: never under 7 mm to touch")
	_eq(UiTheme.scale_for(4000.0, 64.0, 1.0, 96.0, false, rules), 1.2, "never past the most")
	var capped := {"short_share": 0.075, "touch_mm": 7.0, "least": 0.7, "most": 1.0, "phone_most": 1.15}
	_eq(UiTheme.scale_for(720.0, 64.0, 1.5, 440.0, true, capped), 1.15, "a phone grows past the most, up to its own")
	_eq(UiTheme.scale_for(960.0, 64.0, 1.6, 320.0, true, capped), 1.0, "a tablet a fingertip covers stays at the most")
	_check(is_equal_approx(UiTheme.touch_for(440.0, 1.5, true, capped), 7.0 / 25.4 * 440.0 / 1.5),
		"a fingertip, in units")
	_eq(UiTheme.touch_for(96.0, 1.0, false, capped), 0.0, "off a phone a mouse points: no reach added")
	_eq(UiTheme.size("round_share"), 0.5, "shares aren't scaled")


func test_352_the_release_shows_only_its_items_and_features() -> void:
	Release.whole = false
	var data := JSON.parse_string(FileAccess.get_file_as_string(Release.DATA)) as Dictionary
	for id: String in data["items"]:
		_check(Game.items.has(id) or Game.crops.has(id), "%s in data/v1.json is a catalog item or crop" % id)
	for f: String in data["features"]:
		_eq(Release.on(f), bool(data["features"][f]), "feature %s as the release sets it" % f)
	_check(Release.on("no_such_feature"), "a feature the release doesn't name is on")
	var off := ""
	for id in Game.item_order:
		if not Release.has(id) and int(Game.item_data(id)["unlock_level"]) < 99:
			off = id
			break
	_check(off != "", "some content is left for updates")
	if off != "":
		_check(not HudMarket._for_sale(off), "%s, not in this release, is not for sale" % off)
		var lvl := int(Game.item_data(off)["unlock_level"])
		_check(not Game.unlocks_at(lvl).has(str(Game.item_data(off)["name"])), "and doesn't unlock")
	Release.whole = true
	_check(Release.has(off) and Release.balance("synergy.enabled") == null, "with everything on, all is in")


func test_353_a_tapped_thing_tells_about_itself_in_a_bubble() -> void:
	var hen := {"uid": 7001, "id": "chicken", "row": 0, "col": 0, "t": Game.now()}
	_check(FarmGrid.status_of(hen).begins_with(tr("BUBBLE_READY_IN").split("%")[0]),
		"a hen not ready says when it will be")
	_eq(FarmGrid.status_of({"uid": 7002, "id": "bench", "row": 0, "col": 0}), "", "a decoration just says its name")
	_check(not HudBubble.has_panel({"uid": 7002, "id": "bench", "row": 0, "col": 0}), "a decoration has no panel")
	_check(HudBubble.has_panel({"uid": 7003, "id": "chicken_coop", "row": 0, "col": 0}), "a home offers its panel")
	_check(not HudBubble.has_panel(hen), "an animal has no panel: its bubble says it all")
	_check(HudBubble.action_of({"uid": 7002, "id": "bench", "row": 0, "col": 0}).is_empty(), "a bench has nothing to do")
	var hud := FarmHud.new()
	add_child(hud)
	await get_tree().process_frame
	hud.bubble.to_screen = func(p: Vector2) -> Vector2: return p
	hud.bubble.show_at(Vector2(300, 300), "Chicken", "Ready in 14 h", -1)
	_check(UiFx.is_open(hud.bubble), "the bubble shows")
	_check(hud.bubble.global_position.y < 300.0, "above the thing")
	hud.bubble.close()
	var view := hud.get_viewport().get_visible_rect()
	for at: Vector2 in [Vector2(2, 2), Vector2(view.end.x - 2, 10), Vector2(3, view.end.y - 3), view.end - Vector2(1, 1)]:
		hud.bubble.show_at(at, "Chicken", "Ready in 14 h", -1)
		await get_tree().process_frame
		hud.bubble.call("_follow")
		_check(view.encloses(hud.bubble.get_global_rect()), "a bubble for a thing at the edge (%s) stays on the screen" % at)
		hud.bubble.close()
	_check(not UiFx.is_open(hud.bubble), "and goes")
	hud.queue_free()


func test_354_a_home_opens_as_a_sheet_that_is_kept_and_only_refilled() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.coins = 1000000
	Game.xp = Game.xp_for_level(20)
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var spot := Vector2i(-1, -1)
	for r in Game.farm_size:
		for c in Game.farm_size:
			if spot.x < 0 and Game.can_place("chicken_coop", r, c):
				spot = Vector2i(r, c)
	_check(Game.buy_and_place("chicken_coop", spot.x, spot.y), "a Coop")
	var coop := Game.object_at(Game.index_of(spot.x, spot.y))
	hud.show_building(int(coop["uid"]))
	_check(hud.sheet != null and hud.sheet.is_open(), "a finished home opens as its sheet")
	_check(not (hud.get("book") as BookPanel).visible, "not as the full panel")
	var before: Array[Node] = hud.sheet.find_children("*", "Control", true, false)
	var words := ""
	for l: Label in hud.sheet.find_children("*", "Label", true, false):
		words += l.text + "|"
	_check(words.contains(tr("ADDS_NESTS")), "it says what the next size adds (%s)" % words)
	# A change on the farm, and tapping the same home again, refill it: nothing is built again.
	Game.objects_changed.emit()
	hud.show_building(int(coop["uid"]))
	var after: Array[Node] = hud.sheet.find_children("*", "Control", true, false)
	_eq(after.size(), before.size(), "refilled with the same parts")
	_check(after.size() > 0 and after[0] == before[0] and after[-1] == before[-1], "the very same ones")
	# One window at a time: a panel opened from the HUD puts the sheet away (it was drawn over the panel).
	hud.show_seeds()
	_check(hud.stall_up(), "Seeds opens over a home's sheet")
	_check(not hud.sheet.is_open(), "and the sheet goes")
	hud.stall().close()   # (Game.modal_open is shared with the next test)
	# A card's line too wide for it leaves off its last parts whole, never cut mid-word ("4h · 53 coins ·").
	var f := ThemeDB.fallback_font
	var short := "4h · 53 coins"   # not-ui
	_eq(CardFace.fitted_line(f, short, 1000.0, 12), short, "a line that fits is whole")
	var room := f.get_string_size(short, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 1.0
	_eq(CardFace.fitted_line(f, short + " · off-season", room, 12), short, "a wide one loses its last part")   # not-ui
	# Cards in a row keep their pictures level whether a name takes one line or two (the album's rings stood lower
	# under a one-line name).
	var tops: Array[float] = []
	# A card with a bar (a ribbon on its way) stands level too: it was centred taller, so its picture stood higher.
	var faces: Array[Dictionary] = [{"name": "Pea Pod"}, {"name": "Wildflower Meadow Overflowing"},   # not-ui
		{"name": "Regular", "bar": [0.2, "1 / 5"]}]   # not-ui
	for face: Dictionary in faces:
		var card := CardFace.new()
		card.size = Vector2(UiTheme.size("card_width"), UiTheme.size("card_icon") + UiTheme.size("card_words"))
		add_child(card)
		face["ring"] = [0.0, "0/5"]   # not-ui
		card.show_face("pea", face, null)
		await get_tree().process_frame
		await get_tree().process_frame
		tops.append(card.picture_top)
		card.queue_free()
	_check(tops[0] > 0.0, "a card's picture was drawn")
	_eq(tops[0], tops[1], "a one-line and a two-line name leave the picture at one height")
	_eq(tops[0], tops[2], "a card with a bar leaves its picture at the same height")
	# A shelf where some cards have mastery stars and some none (the Market's trees): pictures stand level too.
	var starred := {"name": "Apple Tree", "stars": [1, 0.5], "badge": ["coin", "150"]}   # not-ui
	var plain := {"name": "Lemon Tree", "badge": ["coin", "250"]}   # not-ui
	var shelf_tops: Array[float] = []
	var high := 0.0
	for face: Dictionary in [starred, plain]:
		var card := CardFace.new()
		add_child(card)
		card.show_face("tree", face, null)
		high = maxf(high, card.needed_height())
		card.queue_free()
	for face: Dictionary in [starred, plain]:
		var card := CardFace.new()
		card.size = Vector2(UiTheme.size("card_width"), high)
		add_child(card)
		card.show_face("tree", face, null)
		await get_tree().process_frame
		await get_tree().process_frame
		shelf_tops.append(card.picture_top)
		card.queue_free()
	_eq(shelf_tops[0], shelf_tops[1], "a card with no stars leaves its picture where a starred card's is")
	main.queue_free()
	await get_tree().process_frame


## A run of the same work climbs a scale and counts: a swipe's plots as they are given to the farmer, and the
## farmer's jobs of one kind done one after another (feel only: it pays nothing).
func test_358_a_swipe_and_a_streak_climb_a_scale_and_count() -> void:
	_eq(Feedback.pitch_of(0), 1.0, "the first of a run plays as written")
	_check(Feedback.pitch_of(3) > Feedback.pitch_of(2) and Feedback.pitch_of(2) > 1.0, "each step is a note higher")
	_eq(Feedback.pitch_of(500), Feedback.pitch_of(Balance.a("feel.run_scale").size() - 1), "and the top note holds")
	Game.saving_enabled = false
	Game.reset_game()
	Game.coins = 100000
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	var grid: FarmGrid = main.get("grid")
	_eq(int(grid.call("_run", "harvest", 0)), 0, "a first harvest starts a streak")
	_eq(int(grid.call("_run", "harvest", 1)), 1, "the next one soon after is a step on")
	_eq(int(grid.call("_run", "plow", 1)), 0, "another kind of work starts again")
	grid.set("_streak_msec", Time.get_ticks_msec() - 60000)
	_eq(int(grid.call("_run", "plow", 2)), 0, "and so does the same work after a pause")
	grid.tool = "plow"
	var given := 0
	for i in Game.plots.size():
		if given < 3 and not Game.is_occupied(i) and Game.field.phase(i) == GameState.Phase.GRASS:
			grid.call("_queue", grid.job_for(i), false)
			given += 1
	_eq(int(grid.get("_swipe_count")), 3, "a swipe counts the plots it gives the farmer")
	var combo: Label = grid.get("_combo")
	_check(combo != null and combo.text == FarmGrid.COUNT_TAG % 3, "and says the count over the last one")
	if combo != null:
		_check(combo.get_theme_font("font") == FloatText.bold()
				and combo.get_theme_color("font_outline_color") == UiTheme.color("float_outline")
				and combo.get_theme_constant("shadow_offset_y") == FloatText.SHADOW_DROP,
				"in the floating words' look (bold, their outline, their shadow), as every word over the farm")
	var words_before := grid.get_child_count()
	grid.float_words(Vector2.ZERO, "+1500", "coins")
	var words: Label = grid.get_child(words_before)
	_check(words.get_theme_font("font") == FloatText.bold()
			and words.get_theme_color("font_outline_color") == UiTheme.color("float_outline"),
			"coins and XP over a plot float in the same look")
	_eq(words.text, UiTheme.tidy("+1500"), "with their numbers tidied as every shown number")
	main.queue_free()
	await get_tree().process_frame
	Game.reset_game()


## Harvest juice (wow build): the crop's picture flies from the plot in a small reused pool, never more at once
## than the pool holds; a sweep ends on its count once, only when the farmer has no more of that work queued and
## the run was long enough; the trail is off on the low graphics level.
func test_560_harvest_produce_flies_pooled_and_a_sweep_ends_on_its_count() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	var grid: FarmGrid = main.get("grid")
	var fx: FxLayer = grid.fx
	var pic := UiIcon.glow_texture()
	for k in FxLayer.PRODUCE_POOL * 2:
		fx.produce(Vector2(100, 400), pic)
	_eq(fx.produce_made(), FxLayer.PRODUCE_POOL, "a fast sweep reuses the produce flyers, it never makes more")
	fx.produce(Vector2(100, 400), null)
	_eq(fx.produce_made(), FxLayer.PRODUCE_POOL, "and a crop with no picture flies nothing")
	_check(not bool(Quality.value("fx_trails", "low")) and bool(Quality.value("fx_trails", "mid")),
			"the sparkle trail is off on low, on from mid")
	Game.player.clear_queue()
	var least := Balance.i("feel.combo_min")
	_check(least > 1, "a sweep needs a few in a row to say its count")
	for k in least - 1:
		grid.call("_run", "harvest", 0)
	_check(not bool(grid.call("_sweep_end", "harvest", 0)), "a run shorter than that ends quietly")
	grid.call("_run", "harvest", 0)
	Game.player.queue.append({"kind": "harvest", "plot": 1})
	_check(not bool(grid.call("_sweep_end", "harvest", 0)), "while more of it is queued the sweep goes on")
	Game.player.queue.clear()
	_check(not bool(grid.call("_sweep_end", "plow", 0)), "another kind of work's end says nothing of it")
	var before := grid.get_child_count()
	_check(bool(grid.call("_sweep_end", "harvest", 0)), "the sweep's last harvest says its count")
	var said: Label = grid.get_child(before)
	_eq(said.text, FarmGrid.COUNT_TAG % least, "the run's length, once, over the last plot")
	Balance.override("feel.combo_min", 0)
	_check(not bool(grid.call("_sweep_end", "harvest", 0)), "0 turns it off")
	Balance.override("feel.combo_min", least)
	main.queue_free()
	await get_tree().process_frame
	Game.reset_game()

## Collecting juice (wow build, the owner's pick of harvest juice applied to animals, trees and buildings): a round
## of collecting climbs and ends on its count like a harvest sweep, over the last thing collected from.
func test_561_a_round_of_collecting_ends_on_its_count_over_the_last_thing() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	var grid: FarmGrid = main.get("grid")
	Game.player.clear_queue()
	_check(not Game.objects.is_empty(), "a new farm has something to collect from")
	var uid := int(Game.objects[0]["uid"])
	var at: Vector2 = grid.call("_show_collect", uid, {"coins": 5, "xp": 1})
	_check(at.is_finite(), "collecting shows over the thing collected from")
	_check(not (grid.call("_show_collect", -12345, {"coins": 5, "xp": 1}) as Vector2).is_finite(),
			"a thing gone from the farm shows nowhere")
	_check(not bool(grid.call("_sweep_end_at", "collect", Vector2.INF)), "and ends no round")
	var least := Balance.i("feel.combo_min")
	for k in least - 2:   # (the collect shown above began the round)
		grid.call("_run_at", "collect", at)
	_eq(int(grid.call("_run_at", "collect", at)), least - 1, "each collect in a round is a step higher")
	Game.player.queue.append({"kind": "collect", "uid": uid})
	_check(not bool(grid.call("_sweep_end_at", "collect", at)), "while more collecting is queued the round goes on")
	Game.player.queue.clear()
	var before := grid.get_child_count()
	_check(bool(grid.call("_sweep_end_at", "collect", at)), "the round's last collect says its count")
	var said: Label = grid.get_child(before)
	_eq(said.text, FarmGrid.COUNT_TAG % least, "the round's length, once")
	_check(said.position.distance_to(at - Vector2(100, 132)) < 1.0, "over the last thing collected from")
	main.queue_free()
	await get_tree().process_frame
	Game.reset_game()


## The Next ready button goes to the nearest ready thing it has not shown yet, round and round, and the view
## travels there by itself until a finger takes it.
func test_359_next_ready_goes_round_everything_ready() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.coins = 100000
	var planted := 0
	for i in Game.plots.size():
		if planted < 3 and not Game.is_occupied(i) and Game.field.phase(i) == GameState.Phase.GRASS:
			Game.field.plow(i)
			Game.field.plant(i, "strawberries")
			planted += 1
	Game.debug_time_offset += int(Game.crops["strawberries"]["grow_seconds"]) + 60
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	var grid: FarmGrid = main.get("grid")
	var hud: FarmHud = main.get("hud")
	var camera: FarmCamera = main.get("camera")
	var spots := grid.ready_spots()
	_check(spots.size() >= 3, "the ripe plots are ready spots (%d)" % spots.size())
	_eq(grid.ready_count(), spots.size(), "counted as they are listed")
	var from: Vector2 = spots[0]["at"]
	var first := grid.next_ready(from)
	_eq(first["key"], spots[0]["key"], "the nearest first")
	var seen := {first["key"]: true}
	for k in spots.size() - 1:
		var next := grid.next_ready(from)
		_check(not seen.has(next["key"]), "then one not shown yet (%s)" % next["key"])
		seen[next["key"]] = true
	_eq(grid.next_ready(from)["key"], first["key"], "and when all were shown, round again")
	hud.side.show_ready_count()
	var button: Button = hud.side.get("_ready")
	_check(button.visible, "the button is there while something is ready")
	_eq((hud.side.get("_ready_badge") as Label).text, str(spots.size()), "with the count on it")
	var far: Dictionary = spots[spots.size() - 1]
	camera.go_to(grid.to_global(far["at"]))
	_check(camera.is_going(), "the view sets off")
	var before := camera.position.distance_to(grid.to_global(far["at"]))
	for k in 40:
		camera._process(0.1)
	_check(not camera.is_going(), "and arrives")
	_check(camera.position.distance_to(grid.to_global(far["at"])) <= before, "nearer than it was")
	camera.go_to(camera.position + Vector2(4000, 0))
	camera.begin_drag()
	_check(not camera.is_going(), "a finger on the view ends the journey")
	camera.end_drag()
	var withered := grid.spots_of("withered").size()
	Game.debug_time_offset += 60 * 86400
	_check(grid.spots_of("withered").size() >= withered + 3, "two months on, the plots are withered spots")
	_eq(grid.spots_of("ripe").size(), 0, "and no longer ripe ones")
	Game.debug_time_offset = 0
	main.queue_free()
	await get_tree().process_frame
	Game.reset_game()


## While you were away is a card of rows that each go to their thing; and an idle farm sheds its interface until
## the next touch, which brings it back and does nothing else.
func test_360_the_away_card_and_the_idle_view() -> void:
	var g := _farm()
	var i := _free(g)
	g.field.plow(i)
	g.field.plant(i, "strawberries")
	var from_t := g.now()
	_skip(g, int(g.crops["strawberries"]["grow_seconds"]) + 600)
	var rows := AbsenceReport.items(g, from_t, g.now())
	_check(not rows.is_empty() and str(rows[0]["kind"]) == "ripe", "crops ripened: the first row")
	_check(int(rows[0]["count"]) >= 1, "the one planted among them")
	_eq(AbsenceReport.words(rows[0]), tr("ABSENT_RIPE") % int(rows[0]["count"]), "said in the row's words")
	_eq(AbsenceReport.line(rows), AbsenceReport.build(g, from_t, g.now()), "the one line says the same rows")
	var said: Array = []
	g.message.connect(func(text: String) -> void: said.append(text))
	g.absence_note = "a line"   # not-ui
	g.call("_show_absence")
	_eq(said, ["a line"], "with nothing to show a card, it is said as a line")
	_done(g)
	Game.saving_enabled = false
	Game.reset_game()
	Game.tutorial_step = GameState.Tutorial.DONE
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	Game.absence_items = [{"kind": "ripe", "count": 3}]
	Game.absence_head = "head"   # not-ui
	Game.absence_note = "head\nthe bees left"   # not-ui
	Game.call("_show_absence")
	var card: AwayCard = hud.get("_away")
	_check(card != null and card.visible, "the card shows")
	_eq(Game.absence_note, "", "and it is said once")
	if card != null:
		var list: VBoxContainer = card.get("_rows")
		_eq(list.get_child_count(), 2, "a row for the crops and the bees' line under it")
		_check(list.get_child(0) is Button and list.get_child(1) is Label, "the row is pressed, the line is read")
		_check(hud.reading(), "the interface doesn't fade from under it")
		main.set("_last_input_msec", Time.get_ticks_msec() - 600000)
		main.call("_rest_when_idle")
		_check(not hud.resting, "so an idle farm keeps its interface while the card is up")
		card.visible = false
	main.set("_last_input_msec", 0)
	main.call("_rest_when_idle")
	_check(not hud.resting, "never touched (a tool, a test): the interface stays")
	main.set("_last_input_msec", Time.get_ticks_msec() - 600000)
	main.call("_rest_when_idle")
	_check(hud.resting, "ten minutes with no touch: the interface fades away")
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	main.call("_input", press)
	_check(not hud.resting, "a touch brings it back")
	_check(main.get("_waking"), "and that press does nothing else")
	press.pressed = false
	main.call("_input", press)
	_check(not main.get("_waking"), "to its release")
	main.queue_free()
	await get_tree().process_frame
	Game.reset_game()



func test_373_no_text_in_the_interface_is_under_the_smallest_size() -> void:
	# Every word on the main screen and in every panel is at least UiTheme.min_font: nothing to squint at.
	Game.saving_enabled = false
	Game.reset_game()
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var least := UiTheme.min_font()
	var screens: Array = [["the main screen", func() -> void: pass], ["the Market", hud.show_market],
		["Collections", hud.show_collections], ["Ribbons", hud.show_ribbons], ["Settings", hud.show_settings],
		["the inbox", hud.show_inbox],
		["the Barn", func() -> void: hud.show_building(int(Game.objects.filter(
			func(o: Dictionary) -> bool: return o["id"] == "barn")[0]["uid"]))]]
	for screen: Array in screens:
		(screen[1] as Callable).call()
		await get_tree().process_frame
		for l: Label in hud.find_children("*", "Label", true, false):
			if l.is_visible_in_tree() and l.text.strip_edges() != "":
				var px := l.get_theme_font_size("font_size")
				_check(px >= least, "%s: \"%s\" is %d, at least %d" % [screen[0], l.text.left(30), px, least])
	(hud.get("book") as BookPanel).close_panel()
	Game.modal_open = false
	main.queue_free()
	await get_tree().process_frame


## A menu of cards scales to any number of items (scaling report: menus build only what's visible): a list of
## 5,000 made-up items keeps only the cards in view, opens, scrolls and refreshes within a budget, and a refresh
## reads only the faces on screen.
func test_374_a_card_list_of_thousands_keeps_only_the_cards_in_view() -> void:
	const ITEMS := 5000
	const MOST_CARDS := 90       # cards that may exist at once, whatever the count (a screen and a spare row each way)
	const OPEN_MS := 20.0        # budgets on a desktop CI runner (a phone is a few times slower); about 2 ms now
	const SCROLL_MS := 20.0
	const REFRESH_MS := 10.0
	var ids: Array[String] = []
	for k in ITEMS:
		ids.append("fake_%d" % k)
	var asked := [0]
	var picture := ImageTexture.create_from_image(Image.create(8, 8, false, Image.FORMAT_RGBA8))
	var face := func(id: String) -> Dictionary:
		asked[0] += 1
		return {"name": id, "line": "", "badge": ["coin", "100"], "locked": false, "stars": [], "buyable": true}
	var tapped := []
	var scroll := ScrollContainer.new()
	scroll.size = Vector2(1200, 700)
	add_child(scroll)
	var page := VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(page)
	# (Only the list's own work is timed: making it, then laying out its first screen. The frames between are the
	# engine's and the whole test scene's, not the list's, and timing them made the budget flaky.)
	var started := Time.get_ticks_usec()
	var list := CardList.make(ids, face, func(id: String) -> void: tapped.append(id), 1200.0,
		func(_id: String) -> Texture2D: return picture)
	page.add_child(list)
	var open_ms := (Time.get_ticks_usec() - started) / 1000.0
	await get_tree().process_frame
	await get_tree().process_frame
	for card: CardFace in list.shown():   # (the first screen again, from nothing, now the list has its size)
		card.queue_free()
	list._shown.clear()
	list._spare.clear()
	await get_tree().process_frame
	open_ms += _fastest_ms(func() -> void:   # (the first screen laid out from nothing, each try)
		for card: CardFace in list.shown():
			card.free()
		list._shown.clear()
		list._spare.clear()
		list._lay_out())
	_check(list.get_child_count() <= MOST_CARDS and not list.shown().is_empty(),
		"only the cards in view are made (%d of %d)" % [list.get_child_count(), ITEMS])
	_check(list.custom_minimum_size.y > scroll.size.y * 10.0, "but the list is as tall as all its rows")
	_check(open_ms < OPEN_MS, "it opens within budget (%.1f ms)" % open_ms)
	var scroll_ms := _fastest_ms(func() -> void:
		for k in 10:
			scroll.scroll_vertical = int(list.custom_minimum_size.y * k / 10.0)
			list._lay_out())
	_check(scroll_ms < SCROLL_MS, "scrolling the whole list is within budget (%.1f ms)" % scroll_ms)
	_check(list.get_child_count() <= MOST_CARDS, "and the cards are reused, not made again (%d)" % list.get_child_count())
	var last: CardFace = list.shown()[0]
	_check(int(last.id.trim_prefix("fake_")) > ITEMS / 2, "the cards show the items scrolled to")
	asked[0] = 0
	var refresh_ms := _fastest_ms(func() -> void: list.refresh())
	_check(asked[0] == list.shown().size() * TIMING_TRIES, "a refresh reads only the faces on screen")
	_check(refresh_ms < REFRESH_MS, "within budget (%.1f ms)" % refresh_ms)
	list.press("fake_4999")
	_eq(tapped, ["fake_4999"], "a card's item can be pressed whether it is on screen or not")
	scroll.free()


## A home's sheet is exactly as tall as what it says and sits wholly on the screen at the bottom: its wrapped
## lines were once measured before they had a width (a word a line), so it opened screen-tall with only its
## buttons in view, the rest an empty box. It also shrinks back when it says less, comes back fitted after a stale
## size, keeps inside a narrow screen, and the away card (the other free-floating card) shrinks the same way.
func test_366_a_home_sheet_fits_what_it_says_and_stays_on_the_screen() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.coins = 1000000
	Game.xp = Game.xp_for_level(20)
	Game.tutorial_step = GameState.Tutorial.DONE
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var homes := 0
	for id: String in ["chicken_coop", "dairy_farm", "horse_stable", "pig_pen", "goat_pen"]:
		if not Game.items.has(id):
			continue
		var spot := Vector2i(-1, -1)
		for r in Game.farm_size:
			for c in Game.farm_size:
				if spot.x < 0 and Game.can_place(id, r, c):
					spot = Vector2i(r, c)
		if spot.x < 0 or not Game.buy_and_place(id, spot.x, spot.y):
			continue
		var home := Game.object_at(Game.index_of(spot.x, spot.y))
		_all_materials(Game, 10)
		Game.land.add_materials(int(home["uid"]))
		if not BuildingSheet.suits(home):
			continue
		homes += 1
		hud.show_building(int(home["uid"]))
		for f in 4:   # (the slide, and the frame its wrapped lines learn their width)
			await get_tree().process_frame
		await _motion_ends(hud.sheet)
		_sheet_fits(hud.sheet, "%s's sheet" % id)
	_check(homes >= 2, "several homes opened as sheets (%d)" % homes)
	var sheet: BuildingSheet = hud.sheet
	if sheet == null:
		main.queue_free()
		await get_tree().process_frame
		return
	# Says more, then less: it grows, then shrinks back, still at the bottom.
	var note: Label = sheet.get("_note")
	var before := sheet.size.y
	note.text = "a\nb\nc\nd\ne"   # not-ui
	note.visible = true
	await get_tree().process_frame
	await get_tree().process_frame
	_check(sheet.size.y > before, "five more lines: taller (%d > %d)" % [sheet.size.y, before])
	_sheet_fits(sheet, "taller")
	note.text = ""
	note.visible = false
	await get_tree().process_frame
	await get_tree().process_frame
	_check(absf(sheet.size.y - before) < 1.0, "the lines gone: back to its size (%d, was %d)" % [sheet.size.y, before])
	_sheet_fits(sheet, "shrunk back")
	# A stale, screen-high size (the bug) is gone when it opens again.
	var uid := int(sheet.get("_uid"))
	sheet.close()
	sheet.size = Vector2(sheet.size.x, sheet.get_parent_area_size().y * 3.0)
	hud.show_building(uid)
	await _motion_ends(sheet)
	_sheet_fits(sheet, "opened again after a stale size")
	sheet.close()
	for area: Vector2 in [Vector2(360, 780), Vector2(780, 360), Vector2(2560, 1440)]:
		var w := BuildingSheet.width_for(area)
		_check(w <= area.x - 2.0 * BuildingSheet.EDGE and w > 0.0, "a %s screen keeps it inside (%d)" % [area, w])
	# The away card, the other free-floating card: fewer rows, smaller card.
	Game.absence_items = [{"kind": "ripe", "count": 3}, {"kind": "ripe", "count": 4}, {"kind": "ripe", "count": 5}]
	Game.absence_note = "head\none\ntwo\nthree"   # not-ui
	Game.call("_show_absence")
	await get_tree().process_frame
	await get_tree().process_frame
	var card: AwayCard = hud.get("_away")
	var tall := card.size.y if card != null else 0.0
	Game.absence_items = [{"kind": "ripe", "count": 1}]
	Game.absence_note = "head"   # not-ui
	Game.call("_show_absence")
	for f in 3:
		await get_tree().process_frame
	if card != null:
		_check(card.size.y < tall, "the away card shrinks with fewer rows (%d < %d)" % [card.size.y, tall])
		_check(absf(card.size.y - card.get_combined_minimum_size().y) < 1.0, "and is just as big as they are")
		card.close()
	main.queue_free()
	await get_tree().process_frame


func _sheet_fits(sheet: BuildingSheet, what: String) -> void:
	var area := sheet.get_parent_area_size()
	_check(sheet.is_open(), "%s is up" % what)
	_check(absf(sheet.size.y - sheet.get_combined_minimum_size().y) < 1.0,
		"%s is as tall as what it says (%d, needs %d)" % [what, sheet.size.y, sheet.get_combined_minimum_size().y])
	_check(sheet.size.y < area.y * 0.8, "%s is not screen-tall (%d of %d)" % [what, sheet.size.y, area.y])
	_check(sheet.position.y >= 0.0 and absf(sheet.position.y + sheet.size.y - (area.y - BuildingSheet.EDGE)) < 1.0,
		"%s sits wholly on the screen at the bottom (top %d)" % [what, sheet.position.y])
	_check(sheet.position.x >= 0.0 and sheet.position.x + sheet.size.x <= area.x + 0.5, "%s is inside the width" % what)


## The farmer pictures in Settings sit in the middle of their buttons: they were centred before they had a size,
## so each hung off its button's corner over the line below. Anything anchored to the middle of its parent in the
## panel lies inside it, and `UiKit.centered` centres a thing that has no size yet.
func test_367_centred_pictures_sit_inside_their_buttons() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.tutorial_step = GameState.Tutorial.DONE
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var book: BookPanel = hud.get("book")
	hud.call("show_settings")
	for f in 3:
		await get_tree().process_frame
	var faces := book.find_children("*", "PortraitIcon", true, false)
	_check(faces.size() >= 2, "a picture for each farmer (%d)" % faces.size())
	for face: PortraitIcon in faces:
		var inside: Rect2 = face.get_global_rect()
		var holder: Rect2 = (face.get_parent() as Control).get_global_rect()
		_check(face.size.x > 0.0 and holder.grow(0.5).encloses(inside),
			"a farmer picture lies inside its button (%s in %s)" % [inside, holder])
		_check(inside.get_center().distance_to(holder.get_center()) < 1.0, "and in its middle")
	var centred := 0
	for c: Control in book.find_children("*", "Control", true, false):
		var parent := c.get_parent() as Control
		if parent == null or not c.is_visible_in_tree() or c.anchor_left != 0.5 or c.anchor_top != 0.5:
			continue
		centred += 1
		_check(parent.get_global_rect().grow(0.5).encloses(c.get_global_rect()),
			"%s, centred, lies inside %s" % [c.name, parent.name])
	_check(centred >= 2, "the panel has centred things to check (%d)" % centred)
	book.close_panel()
	Game.modal_open = false
	# Centred before it has a size: it grows from the middle once it gets one.
	var box := Control.new()
	box.size = Vector2(100, 100)
	add_child(box)
	var thing := UiKit.centered(Control.new())
	thing.custom_minimum_size = Vector2(40, 20)
	box.add_child(thing)
	await get_tree().process_frame
	_eq(thing.position, Vector2(30, 40), "a thing centred before it had a size grows from the middle")
	box.free()
	main.queue_free()
	await get_tree().process_frame


## The words on every label and button showing under `node`, and the buttons by their words.
func _words_on(node: Node) -> Dictionary:
	var out := {"words": {}, "buttons": {}}
	for c in node.find_children("*", "Control", true, false):
		if c.is_queued_for_deletion() or not (c as Control).is_visible_in_tree():
			continue
		if c is Label:
			out["words"][(c as Label).text] = true
		elif c is Button:
			out["words"][(c as Button).text] = true
			if not out["buttons"].has((c as Button).text):
				out["buttons"][(c as Button).text] = []
			out["buttons"][(c as Button).text].append(c)
	return out


## The card lists on the page showing, top to bottom.
func _lists_on(book: BookPanel) -> Array:
	return _lists_in(book.page())


## The card lists in `node` (a panel's page, a sheet's page).
func _lists_in(node: Node) -> Array:
	var out: Array = []
	for c in node.find_children("*", "CardList", true, false):
		if not c.is_queued_for_deletion():
			out.append(c)
	return out


func test_373_the_crafting_menu_is_tabs_of_slots_recipe_cards_goods_and_a_pantry() -> void:
	Game.saving_enabled = false
	Balance.override("crafting.repeat", 0)   # (the menu by hand here; the repeat is crafting_test's)
	Game.reset_game()
	Game.coins = 1000000
	Game.xp = Game.xp_for_level(30)
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var book := hud.book
	var tab_row: SheetTabs
	var page: VBoxContainer
	var spot := Vector2i(-1, -1)
	for r in Game.farm_size:
		for c in Game.farm_size:
			if spot.x < 0 and Game.can_place("bakery", r, c):
				spot = Vector2i(r, c)
	_check(Game.buy_and_place("bakery", spot.x, spot.y), "a Bakery")
	var o := Game.object_at(Game.index_of(spot.x, spot.y))
	var uid := int(o["uid"])
	Game.crafting.bushels = {"pumpkins": 8, "wheat": 12, "strawberries": 4}
	_check(Game.crafting.start_craft(uid, "pumpkin_bread"), "a loaf in the oven")
	Game.crafting.goods = {"strawberry_shortcake": 2}
	hud.open_full_panel(uid)
	for f in 3:
		await get_tree().process_frame
	_check(hud.sheet.is_open() and not book.is_open(), "the menu is in the building's sheet, not another window")
	tab_row = hud.sheet.get("_tabs")
	page = hud.sheet.get("_page")
	var tabs: Array = hud.sheet.get("_specs")
	_eq(tabs.map(func(t: Array) -> String: return str(t[0])), [tr("CRAFT_TAB_MAKE"), tr("CRAFT_TAB_GOODS"),
		tr("CRAFT_TAB_PANTRY")], "three tabs: Make, Goods, Pantry")
	_eq(hud.crafting.tabs({"id": "feed_mill"}).size(), 2, "a Feed Mill makes no goods: no Goods tab")
	# Make: the slots and the recipes are the menus' own card lists; the recipe picked is told in the strip.
	var lists := _lists_in(page)
	_eq(lists.size(), 2, "Make is two card lists: the slots, the recipes")
	var slots: CardList = lists[0]
	var recipes: CardList = lists[1]
	_eq(slots.ids, [HudCrafting.SLOT + "0", HudCrafting.FREE + "0", HudCrafting.NEXT] as Array[String],
		"the craft under way, the second slot free (two at 1 star, owner 20 Nov) and the next star's slot")
	var cooking: Dictionary = slots.face_of.call(slots.ids[0])
	_eq(cooking["name"], Game.name_of("pumpkin_bread"), "the slot's card names what is cooking")
	_check(cooking.has("bar") and float(cooking["bar"][0]) < 0.1, "with a bar that has just begun")
	_check(bool(slots.face_of.call(HudCrafting.NEXT)["locked"]), "the next star's slot is locked")
	_eq(recipes.ids.size(), 15, "every recipe has its card")
	var bread: Dictionary = recipes.face_of.call("pumpkin_bread")
	_eq(bread["badge"], ["coin", UiTheme.number(Game.crafting.good_price("pumpkin_bread"))],
		"a recipe's card says what the good sells for")
	_check(bool(recipes.face_of.call("truffle_pie")["locked"]) and recipes.face_of.call("truffle_pie")["line"]
		== tr("UNLOCKS_AT_STARS") % 4, "a locked one says the star it unlocks at")
	_eq(recipes.face_of.call("carrot_muffins")["line"], tr("CRAFT_NEEDS_MORE") % 5,
		"one short of ingredients says how many (3 carrots, 2 eggs)")
	var seen := _words_on(page)
	_check(seen["words"].has(hud.crafting.gives(Game.catalog.get_def("pumpkin_bread") as RecipeDef)),
		"the strip tells what the recipe picked gives (the first there are ingredients for)")
	var makes: Array = seen["buttons"].get(tr("MAKE_IT"), [])
	_eq(makes.size(), 1, "one Make button, for the recipe picked")
	_check(not (makes[0] as Button).disabled, "which can start: a slot is free")
	# The craft finishes while the panel is open: it lands in Goods and the slot is free.
	Game.debug_time_offset += 3600
	await get_tree().create_timer(HudCrafting.TICK + 0.3).timeout
	for f in 3:
		await get_tree().process_frame
	_eq(int(Game.crafting.goods.get("pumpkin_bread", 0)), 1, "the loaf is done, with the panel open")
	lists = _lists_in(page)
	_eq((lists[0] as CardList).ids, [HudCrafting.FREE + "0", HudCrafting.FREE + "1", HudCrafting.NEXT] as Array[String],
		"its slots show free")
	(lists[1] as CardList).press("strawberry_shortcake")
	for f in 3:
		await get_tree().process_frame
	_eq((o.get("slots", []) as Array).size(), 1, "tapping a recipe that can be made makes it (one tap, Township's)")
	_eq(str(o["slots"][0]["r"]), "strawberry_shortcake", "the recipe picked")
	# Goods: each good a card; the one picked is sold or used; all sold at once.
	tab_row.pick(1)
	for f in 3:
		await get_tree().process_frame
	lists = _lists_in(page)
	_eq((lists[0] as CardList).ids, ["pumpkin_bread", "strawberry_shortcake"] as Array[String], "the goods on the shelf")
	_eq((lists[0] as CardList).face_of.call("strawberry_shortcake")["count"], tr("TIMES_N") % 2, "two shortcakes")
	(lists[0] as CardList).press("strawberry_shortcake")
	for f in 3:
		await get_tree().process_frame
	seen = _words_on(page)
	_check(seen["buttons"].has(tr("USE_FUEL") % Game.crafting.good_fuel("strawberry_shortcake")),
		"the one picked can be used for fuel")
	var coins := Game.coins
	var worth := 2 * Game.crafting.good_price("strawberry_shortcake") + Game.crafting.good_price("pumpkin_bread")
	_check(seen["buttons"].has(tr("SELL_ALL_GOODS") % UiTheme.number(worth)), "Sell all says what it brings")
	(seen["buttons"][tr("SELL_ALL_GOODS") % UiTheme.number(worth)][0] as Button).pressed.emit()
	_check(Game.coins >= coins + worth, "and brings it (a first sale's ribbon may add its own)")
	_check(Game.crafting.goods.is_empty(), "the shelf is empty")
	# Pantry: what is held, and the Farmers Market's offer as cards: a tap buys one.
	tab_row.pick(2)
	for f in 3:
		await get_tree().process_frame
	seen = _words_on(page)
	_check(seen["words"].has(tr("BUSHELS_OF") % [Game.crafting.total_bushels(), Balance.i("crafting.bushel_cap")]),
		"the pantry says how full it is")
	var stall: CardList = _lists_in(page)[0]
	_eq(stall.ids.size(), Balance.i("crafting.stall_crops"), "the market's offer for today")
	var id: String = stall.ids[0]
	_eq(stall.face_of.call(id)["badge"], ["coin", UiTheme.number(Game.crafting.bushel_price(id)), false],
		"a market card says its price")
	var had := int(Game.crafting.bushels.get(id, 0))
	stall.press(id)
	_eq(int(Game.crafting.bushels.get(id, 0)), had + 1, "a tap buys one")
	hud.sheet.close()
	Balance.reload()
	main.queue_free()


## Numbers and type (the type pass): one formatter (grouped digits, short past a million where room is tight, a
## reward's sign), every text size on the type scale, and the bold face's digits one width so a changing number
## never shifts sideways.
func test_375_numbers_are_written_alike_and_text_sits_on_the_type_scale() -> void:
	_eq(UiTheme.number(950), "950", "in full below a thousand")
	_eq(UiTheme.number(4860), "4.8k", "short from a thousand, rounded down")
	_eq(UiTheme.number(12000), "12k", "no .0")
	_eq(UiTheme.number(125999), "125k", "whole units from a hundred")
	_eq(UiTheme.number(1250000), "1.2M", "millions")
	_eq(UiTheme.number(-1500), "-1.5k", "a negative too")
	_eq(UiTheme.exact(12450), "12,450", "exact: every digit, grouped by commas")
	_eq(UiTheme.signed(4860), "+4.8k", "a reward carries its sign")
	_eq(UiTheme.tidy("Sold the Cow for 12450 coins, +1,500 XP at 10:30, level 12"),
		"Sold the Cow for 12.4k coins, +1.5k XP at 10:30, level 12", "numbers in words come out the one way")
	for px in [11.0, 13.0, 17.0, 20.0, 26.0, 40.0]:
		_check(UiTheme.on_scale(px) in UiTheme.TYPE_SCALE, "%d px asked comes out on the scale" % px)
	var bold := UiTheme.bold()
	var widths := {}
	for d in 10:
		widths[bold.get_string_size(str(d), HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x] = true
	_eq(widths.size(), 1, "every digit of the bold face is one width")


func test_391_the_helpers_flower_opens_close_round_its_button() -> void:
	var side := 100.0
	for n in [1, 3, 5, 6]:   # (the flower holds six at most)
		var spots := HudHelpers.spots_for(n, side)
		_eq(spots.size(), n, "every petal has a place (%d)" % n)
		var petal := side * HudHelpers.PETAL_SHARE
		for i in n:
			_check(spots[i].length() <= side * 2.3, "petals stay close: within 2.3 buttons (%d)" % n)
			_check(spots[i].x >= -0.01 and spots[i].y <= 0.01, "up and to the right, on the screen (%d)" % n)
			for j in range(i + 1, n):
				_check(spots[i].distance_to(spots[j]) >= petal * 0.99, "petals never overlap (%d)" % n)


## The info texts name the data's numbers, not their own copy of them (a changed number in the data changes the
## text): the Stable's day against a loose horse's three, the seedling's cans, a Single Bloom's days ready.
func test_440_info_texts_take_their_numbers_from_the_data() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.farm_size = GameState.MAX_SIZE
	Game.coins = 1000000
	Game.xp = Game.xp_for_level(ShowcaseFarm.top_level(Game))
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var shown := func(content: VBoxContainer) -> String:
		var out := ""
		for l: Label in content.find_children("*", "Label", true, false):
			out += l.text + "\n"
		for b: BaseButton in content.find_children("*", "BaseButton", true, false):
			out += b.tooltip_text + "\n"   # (an info button's longer words)
		content.free()
		return out
	var stable_box := VBoxContainer.new()
	hud.buildings.add_building_special_info(stable_box, {"id": "horse_stable", "uid": -1})
	var horse := int(Game.item_data("horse")["cycle_seconds"])
	var text: String = shown.call(stable_box)
	var stable_day := int(Game.item_data("horse_stable").get("cycle_seconds", 0))
	_check(FarmGrid.format_duration(horse) in text and FarmGrid.format_duration(stable_day) in text,
		"the Stable's text names its day and a loose horse's cycle: %s" % text)
	var sapling_box := VBoxContainer.new()
	hud.buildings.add_building_special_info(sapling_box, {"id": "orchard", "uid": -1})
	var cans := (Game.catalog.get_def("mystery_seedling") as YoungDef).needs()
	text = shown.call(sapling_box)
	_check(str(cans) in text and not "%d" in text, "the Orchard's text names the seedling's %d cans" % cans)
	_check(Game.buy_and_place("rose_bloom", 20, 20), "(a Single Rose Bloom)")
	hud.building_uid = int(Game.object_at(Game.index_of(20, 20))["uid"])
	var bloom_box := VBoxContainer.new()
	hud.barn.build_bloom(bloom_box)
	text = shown.call(bloom_box)
	_check(text.count(FarmGrid.format_duration(Balance.i("blooms.wither_after"))) >= 2 and not "%s" in text,
		"a Single Bloom's text names its days ready")
	main.queue_free()
	await get_tree().process_frame


## The inbox's lines keep one column: a line with no thing to show (a help, a plain gift) keeps the thing's room,
## so every sender's name starts where the others' do instead of jumping left under the picture above it.
func test_524_an_inbox_line_says_who_and_what_with_a_small_picture() -> void:
	# Owner, 19 Nov: one short line, "Poppy sent you a gift" with the thing's small picture beside the words; a
	# line with no thing to show has no picture (no empty box), and every line is one height.
	Game.saving_enabled = false
	Game.reset_game()
	Game.open_showcase()
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var heights: Array[float] = []
	for give: Dictionary in [{"what": InboxItem.ITEM, "id": "cow", "n": 1}, {"what": InboxItem.COINS, "n": 50}]:
		var item := InboxItem.make(900 + heights.size(), InboxItem.GIFT, 1, 0, give)
		var line: Control = hud.inbox.line_for(item)
		add_child(line)
		var pictures := line.get_children().filter(func(c: Node) -> bool: return c is TextureRect)
		_eq(pictures.size(), 1 if give["what"] == InboxItem.ITEM else 0, "a picture only for a thing (%s)" % give)
		var words: Label = line.get_child(1)
		_eq(words.text, UiTheme.tidy(hud.inbox.sentence(item)), "the words say who and what")
		_check(words.get_combined_minimum_size().x > 0.0 or words.clip_text, "the words keep their width")
		heights.append(line.get_combined_minimum_size().y)
		line.queue_free()
	_check(absf(heights[0] - heights[1]) < 1.0, "every line one height %s" % str(heights))
	_check(heights[0] <= UiTheme.size("button_size") + 8.0, "a short line (%s)" % heights[0])
	main.queue_free()
	await get_tree().process_frame


## The top bar at its widest: the longest farm name (in the widest letter) and a late farm's counters fit beside
## the coins and the level star on every screen; a longer name from a hand-edited save is cut to the longest.
func test_525_the_top_bar_fits_the_longest_name_and_the_biggest_counters() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	var data := {}
	Game.player.farm_name = "W".repeat(PlayerSystem.NAME_MAX * 3)
	Game.player.save_to(data)
	Game.player.load_from(data)
	_eq(Game.player.farm_name, "W".repeat(PlayerSystem.NAME_MAX), "a saved name longer than the longest is cut")
	Game.player.set_farm_name("  %s  " % "M".repeat(PlayerSystem.NAME_MAX + 5))
	_eq(Game.player.farm_name.length(), PlayerSystem.NAME_MAX, "a name is kept at most the longest")
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	Game.player.farm_name = "W".repeat(PlayerSystem.NAME_MAX)
	hud.top.show_name()
	Game.coins = 987654321
	Game.gems = 99999
	Game.xp = 99999999
	Game.coins_changed.emit(Game.coins)
	Game.gems_changed.emit(Game.gems)
	Game.xp_changed.emit(Game.xp, Game.level())
	var window := get_tree().root
	var was := window.size
	for shape: Vector2i in [Vector2i(1280, 720), Vector2i(2340, 1080), Vector2i(1024, 768)]:
		window.size = shape
		await get_tree().process_frame
		await get_tree().process_frame
		var parts: Array[Control] = hud.top.hideable()
		for a in parts:
			for b in parts:
				if a != b and a.get_global_rect().intersects(b.get_global_rect()):
					_check(false, "%s: %s and %s don't overlap at the widest" % [shape, a.name, b.name])
	window.size = was
	main.queue_free()
	await get_tree().process_frame


func test_545_the_panels_compile_after_the_first_screen() -> void:
	# The start compiles every script the first screen names (8.2 s on the Galaxy A05s, ~3.7 s of it compiling): the
	# HUD loads its panels and the building sheet by path, so nothing on the way to the first screen names their
	# classes (docs/PERF_RUN.md, the start). Each panel is still its own class, made once, on first use.
	for path: String in ["res://scripts/hud.gd", "res://scripts/ui/card_face.gd", "res://scripts/hud/hud_goals.gd"]:
		var code := RegEx.create_from_string("#.*").sub(FileAccess.get_file_as_string(path), "", true)
		for cls in ["HudMarket", "HudCrafting", "HudBuildings", "HudBarn", "HudFeed", "HudBooks", "HudInbox",
				"HudSettings", "HudSeeds", "BuildingSheet"]:
			_check(not RegEx.create_from_string("\\b%s\\b" % cls).search(code), "%s does not name %s" % [path, cls])
	Game.reset_game()
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	for id: StringName in FarmHud.PANEL_SCRIPTS:
		var panel: Variant = hud.get(id)
		_check(panel != null and (panel as RefCounted).get_script().resource_path == FarmHud.PANEL_SCRIPTS[id],
			"%s is its own panel" % id)
		_check(is_same(panel, hud.get(id)), "%s is made once" % id)
	main.queue_free()
	await get_tree().process_frame


func test_551_the_pictures_renderer_compiles_after_the_first_screen() -> void:
	# ItemIcons is the lookup the first screen needs (shipped and kept pictures); the renderer that makes a missing
	# one from its model loads by path a frame after the first screen, so the start never compiles it or the models
	# it pictures (docs/PERF_RUN.md, the start).
	var code := RegEx.create_from_string("#.*").sub(FileAccess.get_file_as_string("res://scripts/ui/item_icons.gd"),
		"", true)
	for cls in ["IconStyle", "IconDevelop", "GpuRead", "GoodsModel", "MaterialModel", "AssetRegistry", "PaintedCrops",
			"ScaleGuide"]:
		_check(not RegEx.create_from_string("\\b%s\\b" % cls).search(code), "ItemIcons does not name %s" % cls)
	Game.reset_game()
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	var hud: FarmHud = main.get("hud")
	_check(hud.find_children("*", "SubViewport", true, false).is_empty(), "no renderer at the first screen")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(is_instance_valid(ItemIcons._shown) and ItemIcons._shown.get_script().resource_path == ItemIcons.MAKER,
		"the renderer comes a frame later, from its own file")
	_check(not ItemIcons.is_made("a_thing_never_asked"), "an unknown picture is not made")
	main.queue_free()
	await get_tree().process_frame


func test_552_the_moment_cards_compile_when_first_shown() -> void:
	# The level-up, a mystery's reveal and the away card are made when first needed and load by path then (and a
	# few frames after the first screen), so the start never compiles them (docs/PERF_RUN.md, the start).
	var code := RegEx.create_from_string("#.*").sub(FileAccess.get_file_as_string("res://scripts/hud.gd"), "", true)
	for cls in ["LevelUpPopup", "RevealCard", "AwayCard"]:
		_check(not RegEx.create_from_string("\\b%s\\b" % cls).search(code), "the HUD does not name %s" % cls)
	Game.reset_game()
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	_check(hud.get("_level_popup") == null, "no level-up at the first screen")
	Game.leveled_up.emit(2)
	var popup: Control = hud.get("_level_popup")
	_check(popup != null and popup.get_script().resource_path == FarmHud.LEVEL_SCRIPT, "made at the first level up")
	_check(popup != null and popup.get_parent() == hud.get("_level_slot") and popup.visible, "in its layer, shown")
	_check(is_same(popup, hud.level_popup()), "made once")
	Game.modal_open = false
	main.queue_free()
	await get_tree().process_frame


func test_578_a_planting_vehicle_asks_for_its_seed_first() -> void:
	# Owner, 19 Nov: the combine only planted if a seed had been picked in the Seeds menu before choosing it, else it
	# just plowed. Choosing a seeder or the combine now opens the seed list for it; the pick puts it in hand with it.
	Game.saving_enabled = false
	Game.reset_game()
	Game.open_showcase()
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var grid: FarmGrid = main.get("grid")
	grid.last_crop = ""
	hud.use_vehicle("combine")
	_check(hud.stall_up(), "the seeds open for the combine")
	hud.choose_seed("wheat")
	_eq(grid.tool, "vehicle", "the combine is in hand")
	_eq(grid.selected_crop, "combine", "..the combine itself")
	_eq(grid.last_crop, "wheat", "with the seed picked")
	hud.show_seeds()
	hud.choose_seed("wheat")
	_eq(grid.tool, "plant", "the Seeds menu itself still gives the Plant tool")
	main.queue_free()
	await get_tree().process_frame


func test_579_the_showcase_clock_tries_every_weather() -> void:
	# Owner, 19 Nov: a way to see rain, a storm and the rest on the showcase. A tap on the clock there tries the next
	# weather, then the real one again; leaving the showcase leaves the tried weather behind.
	Game.saving_enabled = false
	Game.reset_game()
	Game.open_showcase()
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var seen: Array[String] = []
	for k in Weather.ORDER.size() + 1:
		hud.call("_sky_tapped")
		seen.append(str(Game.weather()["state"]))
	for want in ["rain", "storm", "snow", "fog"]:
		_check(seen.has(want), "the showcase shows %s %s" % [want, str(seen)])
	hud.call("_sky_tapped")
	_eq(Game.weather_override, "", "then back to the real weather")
	hud.call("_sky_tapped")
	Game.open_own_farm()
	_eq(Game.weather_override, "", "the tried weather stays in the showcase")
	main.queue_free()
	await get_tree().process_frame


func test_583_a_young_farm_sees_its_seeds_and_short_panels() -> void:
	# Owner, 19 Nov (the owner's-eye pass): the seed shelf shows what can be planted and the next three to unlock,
	# the rest folded into one line; a panel with little in it is short, not a screen-high empty sheet; and while a
	# step's hint shows at the top, the forecast waits (one message at a time).
	Game.saving_enabled = false
	Game.reset_game()
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var shelf: Array[String] = hud.seeds.shelf()
	var locked := shelf.filter(func(id: String) -> bool: return not Game.can_plant(id))
	_eq(locked.size(), mini(HudSeeds.NEXT_LOCKED, hud.seeds.ids().size() - (shelf.size() - locked.size())),
		"only the next locked seeds")
	_check(shelf.size() < hud.seeds.ids().size(), "a young farm's shelf is not a wall of locks")
	hud.show_ribbons()   # (a young farm's few ribbons: a short sheet)
	for k in 4:
		await get_tree().process_frame
	var view := main.get_viewport().get_visible_rect().size
	var scroll: ScrollContainer = hud.book.get("_scroll")
	_check(scroll.custom_minimum_size.y < view.y * BookPanel.HEIGHT_SHARE - 1.0,
		"a sheet with little in it is short (%.0f of %.0f)" % [scroll.custom_minimum_size.y, view.y])
	hud.book.close_panel()
	if Game.tutorial_text() != "":
		hud.call("_refresh_tutorial")
		hud.call("_refresh_clock")
		_check(not hud.top.forecast.visible, "no forecast under a hint")
	main.queue_free()
	await get_tree().process_frame


func test_627_settings_show_the_licences_their_parts_ask_for() -> void:
	var parts := HudSettings.licences()
	var names: Array = parts.map(func(p: Array) -> String: return str(p[0]))
	_check(names.has("Godot Engine") and names.has("Titan One") and names.has("Baloo 2"),
		"Godot's licence and the fonts' are shown")
	_check(parts.size() > 5, "with every third-party part Godot lists")
	for p: Array in parts:
		_check(str(p[1]).length() > 20, "%s has its notice" % p[0])
	for path: String in HudSettings.FONT_LICENCES.values():
		_check(FileAccess.get_file_as_string(path).contains("SIL OPEN FONT LICENSE"), "%s is the OFL" % path)
	var presets := ConfigFile.new()
	presets.load("res://export_presets.cfg")
	for section: String in presets.get_sections():
		if section.ends_with(".options") or not presets.has_section_key(section, "include_filter"):
			continue
		_check(str(presets.get_value(section, "include_filter")).contains("fonts/OFL-*.txt"),
			"%s ships the fonts' licences" % section)


func test_671_settings_offer_the_ad_privacy_choices_where_the_law_asks() -> void:
	# (Google's rule for its consent form: where it is required (the EU, the UK), the player can change the ad
	# choices from the game; elsewhere there is no such row.)
	var hud := FarmHud.new()
	add_child(hud)
	await get_tree().process_frame
	var was: Callable = AdOffers.privacy_needed
	AdOffers.privacy_needed = func() -> bool: return false
	var card: Control = hud.settings.about_card()
	_check(card.find_child("PrivacyChoices", true, false) == null, "no Privacy choices where none are asked for")
	card.free()
	AdOffers.privacy_needed = func() -> bool: return true
	card = hud.settings.about_card()
	_check(card.find_child("PrivacyChoices", true, false) != null, "Privacy choices where the law asks")
	card.free()
	AdOffers.privacy_needed = was
	_check(load(ADS_SCRIPT).get_script_constant_map()["TEST_UNITS"]["android_unit"] \
		.begins_with("ca-app-pub-3940256099942544/"), "a debug build plays only Google's test ads")
	hud.queue_free()
	await get_tree().process_frame


func test_673_testers_are_offered_a_newer_build_never_an_older_or_unknown_one() -> void:
	_check(UpdateCheck.is_newer(120, 118), "a newer build is offered")
	_check(not UpdateCheck.is_newer(118, 118) and not UpdateCheck.is_newer(117, 118), "never the same or older")
	_check(not UpdateCheck.is_newer(120, 0), "never from a build of unknown number (made outside CI)")
	var ok := HTTPRequest.RESULT_SUCCESS
	_eq(UpdateCheck.build_in(ok, 200, '{"build": 120}'.to_utf8_buffer()), 120, "the build the release names")
	_eq(UpdateCheck.build_in(ok, 404, '{"build": 120}'.to_utf8_buffer()), 0, "nothing from an answer that failed")
	_eq(UpdateCheck.build_in(HTTPRequest.RESULT_CANT_CONNECT, 0, PackedByteArray()), 0, "nor with no internet")
	for odd: String in ["", "<html>", "[1]", "7", "{}", '{"build": null}', '{"build": [9]}']:
		_eq(UpdateCheck.build_in(ok, 200, odd.to_utf8_buffer()), 0, "nor from '%s'" % odd)
	_eq(UpdateCheck.begin(self), null, "nothing off Android (and in Play's copy: installed_by_play)")
	_check(UpdateCheck.installed_by_play(), "where the installer can't be read, treated as Play's: no offer")
	var hud := FarmHud.new()
	add_child(hud)
	await get_tree().process_frame
	Game.reset_game()
	Game.goals.chain_step.erase(HudGuide.CHAIN)
	hud.offer_update("https://example.com/x.apk")
	await get_tree().process_frame
	_check(hud.book.visible and hud.book.find_child("UpdateNow", true, false) != null, "the card offers Update")
	hud.book.close_panel()
	hud.queue_free()
	await get_tree().process_frame


func test_675_the_market_says_what_to_save_for() -> void:
	# (Owner's pick 3A, 29 Nov: coins piled up with nothing asked of them.) The cheapest building or land step
	# unlocked at this level that can't be afforded yet, over each tab, a tap opening it.
	Game.reset_game()
	Game.player.introduced = true
	Game.goals.chain_step.erase(HudGuide.CHAIN)
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	Game.xp = Game.xp_for_level(8)   # (buildings and land unlocked by then)
	Game.coins = 10
	var t: Dictionary = hud.market.save_target()
	_check(not t.is_empty() and int(t["coins"]) > Game.coins, "a target above what the farm has")
	hud.show_market()
	await get_tree().process_frame
	_check(hud.stall().find_child("SaveFor", true, false) != null, "the Market's front shows it")
	hud.stall().close()
	Game.coins = 100000000
	_check(hud.market.save_target().is_empty(), "nothing to save for when everything can be bought")
	main.queue_free()
	await get_tree().process_frame


## Every person the game shows has a picture of her own (art/portraits, tools/make_portraits.py: the owner found
## the faces drawn by code "too bad"): the two farmers in Settings and each neighbour. PortraitIcon shows it, no
## two people share one, and a look that names no picture is still drawn as a face.
func test_660_people_have_their_own_pictures() -> void:
	var looks: Array[Dictionary] = []
	for who: String in HudSettings.FARMER_PICTURES.values():
		looks.append({"portrait": who})
	var social: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/social.json"))
	for neighbour: Dictionary in social["neighbours"]:
		looks.append(neighbour["look"])
	var seen := {}
	for look: Dictionary in looks:
		var who := str(look.get("portrait", ""))
		var face := PortraitIcon.of(look, 44.0)
		_check(who != "" and face.picture != null, "a picture for %s" % [who if who != "" else str(look)])
		_check(not seen.has(who), "and nobody else's (%s)" % who)
		seen[who] = true
		face.free()
	_check(seen.size() == 8, "two farmers and six neighbours (%d)" % seen.size())
	var stranger := PortraitIcon.of({"skin": "#f1c7a1", "hair": "#6b4423", "style": "short"}, 44.0)
	_check(stranger.picture == null, "a look that names no picture is drawn as a face")
	stranger.free()


## (Owner, 2 Dec: finds, stars and rewards were one line of words.) A moment is a card: a big one in the middle
## over a dim, holding the farm until Collect; a small one at the bottom that goes by itself; one at a time.
## With no interface (the simulator, rule tests), a moment is said in words as before.
func test_681_moments_are_cards_one_at_a_time() -> void:
	await _no_other_interfaces()
	var g := _farm()
	var said: Array[String] = []
	g.message.connect(func(t: String) -> void: said.append(t))
	g.tell({"big": true, "title": "Big", "words": "words"})
	_eq(said, ["Big words"] as Array[String], "no cards shown: said in words")
	_done(g)
	var hud := FarmHud.new()
	add_child(hud)
	await get_tree().process_frame
	Game.modal_open = false
	Game.tell({"big": true, "picture": "cow", "title": "Cow mastered!", "words": "Three stars.",
		"gains": {"coins": 1000, "xp": 100, "parts": {"bricks": 2}}})
	Game.tell({"big": false, "picture": "chicken", "title": "Chicken mastery: star 1!", "gains": {"coins": 100}})
	await get_tree().process_frame
	_check(hud.moments.busy() and Game.modal_open, "the big card is up and holds the farm")
	_eq(hud.moments.get("_gains").get_child_count(), 3, "coins, XP and bricks as tiles")
	_eq(HudMoments.gains_line({"coins": 100, "xp": 10, "parts": {"bricks": 1, "nails": 1}}),
		"+100 coins   +10 XP   +2 materials", "a small card's line")
	hud.moments.call("_collect_big")
	await get_tree().create_timer(0.6).timeout
	_check(not Game.modal_open and (hud.moments.get("_small") as Control).visible, "then the small one comes up")
	await get_tree().create_timer(HudMoments.SMALL_STAY + 0.8).timeout
	_check(not hud.moments.busy(), "and goes by itself")
	hud.queue_free()
	await get_tree().process_frame


## (Owner, 2 Dec: "where is the login board?") The day's gift waits on its board: shown, it is claimed with
## Claim (its coins and VIP points given, the calendar a day on); until then nothing is given.
func test_682_the_login_board_holds_the_days_gift_until_claimed() -> void:
	await _no_other_interfaces()
	Game.saving_enabled = false
	Game.reset_game()
	var hud := FarmHud.new()
	add_child(hud)
	await get_tree().process_frame
	Game.modal_open = false
	Game.daily.last_daily_day = Game.day_number() - 1
	var coins := Game.coins
	Game.daily.check_daily_gift()
	await get_tree().process_frame
	_check(Game.daily.gift_waiting and hud.login.is_open(), "the board is up with today's gift waiting")
	_eq(Game.coins, coins, "nothing given before Claim")
	_eq(hud.login.get("_row").get_child_count(), DailySystem.CALENDAR, "the week's seven days")
	hud.login.claim()
	_eq(Game.coins - coins, int(Game.daily.daily_reward(1)["coins"]), "Claim gives day 1's coins")
	_check(not Game.daily.gift_waiting and Game.daily.login_day == 2, "and the calendar moves on")
	await get_tree().create_timer(HudLogin.CLOSE_AFTER + 0.6).timeout
	_check(not hud.login.is_open() and not Game.modal_open, "then the board goes")
	hud.queue_free()
	await get_tree().process_frame
	Game.reset_game()


## Frees any interface an earlier test left standing: each listens for the game's moments and login gift, and a
## card up in one holds the farm for the next.
func _no_other_interfaces() -> void:
	for h: Node in get_tree().root.find_children("*", "FarmHud", true, false):
		var holder := h.get_parent()
		(h if holder == self else holder).queue_free()   # (a farm scene goes whole: its parts reach its interface)
	await get_tree().process_frame
	Game.modal_open = false


## The left doors and player card (owner's pick A, 2 Dec), and every "go" landing on the thing lit: the doors
## show with their counts, the daily gift's door opens the board even once claimed, a Go into the Market lights the
## asked-for card (far down the row too), and Get on an ingredient goes to its seeds.
func test_687_doors_and_every_go_lands_on_the_thing() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.player.introduced = true
	Game.player.guide_skipped = true
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	if hud.login.is_open():
		hud.login.claim()
		await get_tree().create_timer(HudLogin.CLOSE_AFTER + 0.3).timeout
	hud.doors.refresh()
	_check(hud.doors.card != null and hud.doors.card.is_visible_in_tree(), "the player's card shows")
	_check((hud.doors.doors["daily"] as Control).is_visible_in_tree(), "the daily gift's door shows")
	_check((hud.doors.doors["quests"] as Control).is_visible_in_tree(), "the quests' door shows")
	hud.login.view()
	_check(hud.login.is_open(), "the daily door opens the board even once claimed")
	Game.modal_open = false
	hud.login.queue_free()
	var last: String = hud.stall().ids_of("animal")[-1]
	hud.show_market_for(last)
	for i in 4:
		await get_tree().process_frame
	var card := Spotlight.find(hud.stall(), last)
	_check(card != null and card.get_node_or_null(Spotlight.RING) != null, "a Go lights the asked-for card")
	hud.stall().close()
	_check(hud.get_thing("wheat") and hud.stall_up() and hud.stall().page == MarketStall.SEEDS,
		"Get wheat goes to its seeds")
	hud.stall().close()
	Game.modal_open = false
	main.queue_free()
	await get_tree().process_frame


## The farm hub (owner's pick, round two): the player's card opens it compact over the farm; its tabs fill; a frame
## opens with the level and is worn and kept; one still locked says what opens it.
func test_688_the_players_card_opens_the_farm_hub() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.player.introduced = true
	Game.player.guide_skipped = true
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	if hud.login.is_open():
		Game.modal_open = false
		hud.login.queue_free()
	hud.doors.card.pressed.emit()
	_check(hud.hub.is_open(), "the card opens the hub")
	for k in ["rewards", "trophies", "account", "me"]:
		hud.hub.tab = k
		hud.hub.call("_fill")
		_check((hud.hub.get("_page") as Control).get_child_count() > 0, "the %s tab has something in it" % k)
	var frames := HudHub.frames()
	_check(frames.size() >= 3, "frames to pick")
	_eq(str(HudHub.frame_now()["id"]), str(frames[0]["id"]), "the first frame is worn at first")
	var later: Dictionary = frames.filter(func(f: Dictionary) -> bool: return int(f.get("level", 0)) > 1)[0]
	_check(not HudHub.frame_open(later), "a frame for a later level is locked")
	Game.xp = Game.xp_for_level(int(later["level"]))
	_check(HudHub.frame_open(later), "and opens at its level")
	Game.player.frame = str(later["id"])
	_eq(str(HudHub.frame_now()["id"]), str(later["id"]), "and is worn once picked")
	var data := {}
	Game.player.save_to(data)
	_eq(str(data.get("frame", "")), str(later["id"]), "and kept in the save")
	hud.hub.close()
	Game.modal_open = false
	main.queue_free()
	await get_tree().process_frame


## Fewer taps (owner's picks, 2 Dec): Back closes what is on top, one thing a press, and on the bare farm asks
## again before leaving; a tapped thing's bubble carries Move, Turn, Store and Sell (Sell asks once); a field tool
## left idle goes back to the hand, and one tapped on a thing becomes the hand.
func test_689_back_the_things_buttons_and_the_hand_coming_back() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.player.introduced = true
	Game.player.guide_skipped = true
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var grid: FarmGrid = main.get("grid")
	if hud.login.is_open():
		Game.modal_open = false
		hud.login.queue_free()
	hud.show_market_for("chicken")
	hud.stall().show_detail("chicken")
	_check(hud.go_back(), "Back closes the detail card")
	_check(hud.stall_up() and hud.stall().page != "", "..leaving the page")
	_check(hud.go_back() and hud.stall().page == "", "then the page goes back to the tiles")
	_check(hud.go_back() and not hud.stall().is_open(), "then the Market closes")
	hud.show_quests()
	_check(hud.go_back() and not hud.quests.is_open(), "Back closes the quests")
	grid.set_tool("plow", "")
	_check(hud.go_back() and grid.tool == "hand", "Back puts a tool away")
	_check(not hud.go_back(), "on the bare farm Back has nothing to close (Main asks again before leaving)")
	var coop := {}
	for o in Game.objects:
		if Game.buildings.can_store(o).ok() and Game.buildings.can_sell(o).ok():
			coop = o
			break
	if not coop.is_empty():
		hud.bubble.show_at(Vector2.ZERO, "x", "", int(coop["uid"]))
		var things: Dictionary = hud.bubble.get("_thing_buttons")
		_check((things["store"] as Control).visible and (things["sell"] as Control).visible,
			"a tapped thing's bubble offers Store and Sell")
		var coins := Game.coins
		(things["sell"] as Button).pressed.emit()
		_eq(Game.coins, coins, "Sell asks once before selling")
		(things["sell"] as Button).pressed.emit()
		_check(Game.object_by_uid(int(coop["uid"])).is_empty(), "and sells on the second press")
	grid.set_tool("fertilize", "")
	grid.set("_tool_used", Time.get_ticks_msec() - int(Balance.f("input.tool_rest") * 1000.0) - 100)
	await get_tree().process_frame
	_eq(grid.tool, "hand", "a field tool left idle goes back to the hand")
	_check(Balance.a("input.swipe_tools").has("hand"), "the hand drags too (ripe crops, ready things)")
	main.queue_free()
	await get_tree().process_frame


## Just-in-time tips (owner's pick A, 2 Dec): past the guided start, the first time a feature is met its tip card
## comes, once; during the guided start none.
func test_692_a_tip_the_first_time_a_feature_is_met() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.player.introduced = true
	PlayerSettings.keep(HudTips.SEEN, {"TIP_CRAFT": false})
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var cards: Array = []
	Game.moment.connect(func(c: Dictionary) -> void: cards.append(c))
	Game.record("craft", "pumpkin_bread")
	_eq(cards.size(), 0, "no tips while the guided start runs")
	Game.goals.chain_step.erase(HudGuide.CHAIN)
	Game.goals.chains_done.append(HudGuide.CHAIN)
	Game.record("craft", "pumpkin_bread")
	_check(cards.any(func(c: Dictionary) -> bool: return str(c.get("words", "")) == tr("TIP_CRAFT")), "its tip comes")
	cards.clear()
	Game.record("craft", "pumpkin_bread")
	_eq(cards.filter(func(c: Dictionary) -> bool: return str(c.get("words", "")) == tr("TIP_CRAFT")).size(), 0,
		"once only")
	hud.moments.call("_close_big")
	Game.modal_open = false
	main.queue_free()
	await get_tree().process_frame


func test_745_a_snowflake_drifts_down_swaying_and_a_tap_catches_it() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.drops_enabled = true
	var hud := FarmHud.new()
	add_child(hud)
	await get_tree().process_frame
	var drift := hud.drift
	_check(drift.falling() == null, "nothing falls when it doesn't snow")
	Game.weather_override = "snow"
	drift.drop("crystal_star")
	var flake := drift.falling()
	_check(flake != null and flake.position.y < 0.0, "a flake starts above the screen")
	var xs: Array[float] = []
	for k in 8:
		drift.call("_fall", 0.5)
		xs.append(flake.position.x)
	_check(flake.position.y > 0.0, "and drifts down")
	_check(xs.max() - xs.min() > 10.0, "swaying side to side as it falls")
	flake.pressed.emit()
	_eq(Game.finds.count("crystal_star"), 1, "a tap catches it into the collection")
	_check(flake.disabled, "once")
	drift.call("_gone")
	drift.drop("star_flake")
	drift.call("_fall", SnowDrift.FALL_SECONDS + 1.0)
	_check(drift.falling() == null, "one left alone drifts off the bottom")
	_eq(Game.finds.count("star_flake"), 0, "and is not caught")
	Game.weather_override = ""
	Game.drops_enabled = false
	hud.queue_free()
	await get_tree().process_frame


## A list made again by a tap keeps its place (UiKit.keep_place): on every phone shape, the Market's Animals rail
## scrolled down and a lower kind tapped stays where it was (tester, 15 Dec: it jumped to its top at every tap,
## and the still pictures and fit sweeps could not see it), and the cards' row keeps its place when the page is
## made again; a different kind's row starts at its start.
func test_827_a_list_made_again_by_a_tap_keeps_its_place() -> void:
	Game.saving_enabled = false
	var root := get_tree().root
	var was := root.size
	var scrolled_rails := 0
	for shape: Array in SCREENS:
		root.size = Vector2i(shape[1])
		await get_tree().process_frame
		UiTheme.pretend_screen(Vector2(shape[1]), root.get_visible_rect().size, float(shape[2]))
		Game.reset_game()
		Game.open_showcase()
		var main := MAIN_SCENE.instantiate()
		add_child(main)
		await get_tree().process_frame
		var st: MarketStall = (main.get("hud") as FarmHud).stall()
		st.open("animal")
		for k in 3:
			await get_tree().process_frame
		var rail := _rail_of(st)
		_check(rail != null, "%s: the Animals page has its rail" % shape[0])
		if rail != null and rail.get_v_scroll_bar().max_value > rail.size.y + 1.0:
			scrolled_rails += 1
			rail.scroll_vertical = int(rail.get_v_scroll_bar().max_value)
			await get_tree().process_frame
			var at := rail.scroll_vertical
			var chips := rail.get_child(0).get_children()
			(chips[chips.size() - 1] as Button).pressed.emit()   # (the lowest kind)
			for k in UiKit.KEEP_PLACE_FRAMES + 1:
				await get_tree().process_frame
			var after := _rail_of(st)
			_check(after != rail, "%s: the tap made the page again" % shape[0])
			_eq(after.scroll_vertical, at, "%s: the rail stays where it was scrolled to" % shape[0])
		main.queue_free()
		await get_tree().process_frame
	root.size = was
	UiTheme.rescale()
	Game.open_own_farm()
	_check(scrolled_rails > 0, "on some phone the rail is taller than the box (else this checks nothing)")
	# Kept by name: a list made again opens where the last of its name was; another name starts at its start.
	for k in 2:
		var box := ScrollContainer.new()
		box.size = Vector2(100, 100)
		box.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		UiKit.keep_place(box, "test_827" if k == 0 else "test_827_other")
		var tall := Control.new()
		tall.custom_minimum_size = Vector2(50, 1000)
		box.add_child(tall)
		add_child(box)
		for f in 3:
			await get_tree().process_frame
		if k == 0:
			box.scroll_vertical = 400
			await get_tree().process_frame
			_eq(UiKit.kept_place("test_827"), Vector2i(0, 400), "its place is kept as it scrolls")
			box.queue_free()
			var again := ScrollContainer.new()
			again.size = Vector2(100, 100)
			UiKit.keep_place(again, "test_827")
			var t2 := Control.new()
			t2.custom_minimum_size = Vector2(50, 1000)
			again.add_child(t2)
			add_child(again)
			for f in 3:
				await get_tree().process_frame
			_eq(again.scroll_vertical, 400, "made again, it opens where it was")
			again.queue_free()
		else:
			_eq(box.scroll_vertical, 0, "a different list starts at its start")
			box.queue_free()
	# Every scroll box the panels make in code keeps its place, or says why not.
	for f: String in ["res://scripts/hud/", "res://scripts/"]:
		for file: String in DirAccess.get_files_at(f):
			if not file.ends_with(".gd"):
				continue
			var lines := FileAccess.get_file_as_string(f + file).split("\n")
			for i in lines.size():
				if not lines[i].contains("ScrollContainer.new()"):
					continue
				var near := "\n".join(lines.slice(i, i + 6))
				_check(near.contains("keep_place") or lines[i].contains("(not kept:"),
					"%s:%d: a scroll box made in code keeps its place (UiKit.keep_place) or says why not" % [file, i + 1])


func _rail_of(st: MarketStall) -> ScrollContainer:
	for n in st.find_children("*", "ScrollContainer", true, false):
		var s := n as ScrollContainer
		if s.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED and s.get_child_count() > 0 \
				and s.get_child(0) is VBoxContainer and not s.is_queued_for_deletion():
			return s
	return null


func test_772_the_markets_cards_let_a_drag_scroll_their_row() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	hud.stall().open(MarketStall.SEEDS)
	await get_tree().process_frame
	var cards := 0
	var stopped := 0
	for n in hud.stall().find_children("*", "BaseButton", true, false):
		var up := n.get_parent()
		while up != null and not up is ScrollContainer:
			up = up.get_parent()
		if up != null:
			cards += 1
			if (n as Control).mouse_filter == Control.MOUSE_FILTER_STOP:
				stopped += 1
	_check(cards > 0, "the seeds page has cards in a scrolling row")
	_eq(stopped, 0, "none of them stops a finger's drag (the row scrolls on a phone; a tap still buys)")
	main.queue_free()


func test_773_a_buildings_card_names_a_few_kinds_then_how_many_more() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var coop: String = hud.market.detail_of("chicken_coop", Game.item_data("chicken_coop"))
	_check(coop.contains(tr("HOLDS_AND_MORE").split(" ")[1]), "the coop's 21 kinds end in \"and N more\"")
	for id: String in ["chicken_coop", "nursery_barn", "cow_shed", "duck_pond"]:
		var line: String = hud.market.detail_of(id, Game.item_data(id))
		_check(line.length() <= 110, "%s's line fits a phone's card (%d letters)" % [id, line.length()])
	main.queue_free()


func test_774_the_detail_card_keeps_its_buy_button_on_the_screen() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	UiTheme.pretend(1.0, PHONE_LEAST)   # (a phone's larger text: where the card ran off its screen)
	var stall := hud.stall()
	stall.open()
	for id: String in ["nursery_barn", "chicken_coop"]:
		stall.show_detail(id)
		await get_tree().create_timer(0.6).timeout   # (past the card's opening pop)
		var buy := stall.find_child("MarketBuy", true, false) as Control
		var screen := stall.get_global_rect()
		_check(buy != null and screen.encloses(buy.get_global_rect()), "%s's Buy button is on the screen" % id)
	UiTheme.rescale()
	main.queue_free()


## What runs off the screen in `root`: shown buttons and words not inside a scroll (those may be out of view).
func _off_screen(root: Node, screen: Rect2, where: String, out: Array[String], mm_per_unit := 0.0) -> void:
	var taps: Array[Control] = []
	for n in root.find_children("*", "Control", true, false):
		var c := n as Control
		if not (c is BaseButton or c is Label) or not _shown(c) or c.size == Vector2.ZERO:
			continue
		var up := c.get_parent()
		while up != null and not up is ScrollContainer:
			up = up.get_parent()
		if up == null and not screen.grow(1.0).encloses(c.get_global_rect()):
			out.append("%s: %s \"%s\"" % [where, c.get_class(), str(c.get("text")).left(30)])
		elif c is Label and _cut(c as Label):   # (inside the screen but its words clipped: ".emo" for Lemons, 7 Dec)
			out.append("%s: cut \"%s\"" % [where, (c as Label).text.left(30)])
		elif c is CardFace and (c as CardFace).name_cut():   # (a third line of a name was cut: "Chestnut Stallion,")
			out.append("%s: name cut \"%s\"" % [where, str((c as CardFace).face.get("name", "")).left(30)])
		elif c is BaseButton and _overfull(c as BaseButton) != "":   # (words past a card's edge: "+144 · off-s", 14 Dec)
			out.append("%s: past its card \"%s\"" % [where, _overfull(c as BaseButton)])
		elif c is BaseButton and mm_per_unit > 0.0 and c.mouse_filter != Control.MOUSE_FILTER_IGNORE \
				and (up == null or (up as Control).get_global_rect().grow(1.0).encloses(c.get_global_rect())):
			taps.append(c)
	for i in taps.size():
		var c := taps[i]
		var hit := UiKit.touch_rect(c).size if c.get_script() in UiKit.FINGERS.values() else c.size
		var mm := minf(hit.x, hit.y) * c.get_global_transform().get_scale().x * mm_per_unit
		if mm < TOUCH_MM - 0.05:
			out.append("%s: small %.1f mm %s" % [where, mm, _called(c)])
		for j in range(i + 1, taps.size()):
			var d := taps[j]
			if c.is_ancestor_of(d) or d.is_ancestor_of(c) or _piece(c) != _piece(d):
				continue   # (a panel floats over the bars under it by design: only one piece's own buttons may not)
			var both := c.get_global_rect().intersection(d.get_global_rect())
			var least := minf(c.get_global_rect().get_area(), d.get_global_rect().get_area())
			if both.get_area() > OVERLAP_SHARE * least:
				out.append("%s: overlap %s / %s" % [where, _called(c), _called(d)])


## What a card (a button) holds that needs more room than the card has, as its words ("": all fits): its laid out
## content asks for its least size, and past the card's edge the next card is drawn over it ("+144 · off-s", 14 Dec).
## (A badge sits on a card's corner by design: it is no container of the card's content.)
func _overfull(b: BaseButton) -> String:
	for n in b.get_children():
		var box := n as Container
		if box == null or not box.visible or box is PanelContainer and box.size.x < b.size.x * 0.5:
			continue
		var need := box.get_combined_minimum_size()
		if need.x > b.size.x + 1.0 or need.y > b.size.y + 1.0:
			return " ".join(box.find_children("*", "Label", true, false).map(func(l: Label) -> String:
				return l.text)).left(40)
	return ""


## Whether `c` is on the screen to be seen: shown, and not faded out (a bar that fades away under a sheet).
func _shown(c: CanvasItem) -> bool:
	if not c.is_visible_in_tree():
		return false
	var alpha := c.self_modulate.a
	var up: Node = c
	while up is CanvasItem:
		alpha *= (up as CanvasItem).modulate.a
		up = up.get_parent()
	return alpha > 0.05


## The piece of the interface `c` is part of: its outermost framed panel, else the part two steps under its layer
## (the rail, the tool bar, the Market's shelves).
func _piece(c: Node) -> Node:
	var piece: Node = null
	var up := c
	while up != null and not up is CanvasLayer:
		if up is PanelContainer:
			piece = up
		if piece == null and up.get_parent() != null and up.get_parent().get_parent() is CanvasLayer:
			return up
		up = up.get_parent()
	return piece


## A button as a finding names it: its words, else its tip, else its node's name.
func _called(b: Control) -> String:
	var words := str(b.get("text"))
	return "\"%s\"" % (words if words != "" else b.tooltip_text if b.tooltip_text != "" else str(b.name)).left(24)


## Whether a one-line label's words are wider than the label, so the screen shows only part of them: clipped
## anywhere, or a name of one word ended with "…" (a long sentence of a list's row may end so, on purpose).
func _cut(l: Label) -> bool:
	if l.autowrap_mode != TextServer.AUTOWRAP_OFF or l.text.contains("\n") or l.text.contains("…"):
		return false
	if l.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING and l.text.strip_edges().contains(" "):
		return false
	var font := l.get_theme_font("font")
	var wide := font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
	var pad := l.get_theme_stylebox("normal").get_minimum_size().x
	return wide + pad > l.size.x + 1.0


## Waits until nothing in `root` moves any more (a panel's opening slide or pop is over), at most a second.
func _settled(root: Node) -> void:
	var last := ""
	var same := 0
	for f in SETTLE_FRAMES:
		await get_tree().process_frame
		var now := ""
		for c in root.find_children("*", "Control", true, false):
			if (c as Control).is_visible_in_tree():
				now += str((c as Control).get_global_rect())
		same = same + 1 if now == last else 0
		last = now
		if same >= 3:
			return


func test_775_on_every_screen_shape_no_panel_runs_off_is_cut_overlaps_or_is_too_small_to_touch() -> void:
	Game.saving_enabled = false
	var root := get_tree().root
	var was := root.size
	var found: Array[String] = []
	for shape: Array in SCREENS:
		root.size = Vector2i(shape[1])
		await get_tree().process_frame
		var view := root.get_visible_rect().size
		UiTheme.pretend_screen(Vector2(shape[1]), view, float(shape[2]))
		Game.reset_game()
		Game.open_showcase()
		var main := MAIN_SCENE.instantiate()
		add_child(main)
		await get_tree().process_frame
		var mm_per_unit := float(shape[1].y) / view.y / float(shape[2]) * 25.4
		for f in await _sweep(main.get("hud"), mm_per_unit):
			found.append("%s: %s" % [shape[0], f])
		main.queue_free()
		await get_tree().process_frame
	root.size = was
	UiTheme.rescale()
	Game.open_own_farm()
	await get_tree().process_frame
	_eq(found.slice(0, 40), [] as Array[String], "every panel fits every screen (%d found)" % found.size())


## A breeding home's own page (HudBreeding.open): each of its pairs, a parent being chosen, and the book.
func _breeding_pages(hud: FarmHud, o: Dictionary, screen: Rect2, off: Array[String], mm_per_unit: float) -> void:
	var uid := int(o["uid"])
	for k in Game.breeding.stalls(o):
		hud.breeding._selected[uid] = k
		hud.breeding.open(uid)
		await _settled(hud)
		_off_screen(hud, screen, "%s breeding, pair %d" % [o["id"], k + 1], off, mm_per_unit)
		var change := hud.book.find_child("Change", true, false) as Button
		if change != null:
			change.pressed.emit()
			await _settled(hud)
			_off_screen(hud, screen, "%s breeding, choosing" % o["id"], off, mm_per_unit)
	hud.breeding.open(uid, true)
	await _settled(hud)
	_off_screen(hud, screen, "%s breeding, the book" % o["id"], off, mm_per_unit)
	hud.close_panels()
	await _settled(hud)


## Opens every panel of `hud` in turn (each building's, the books, the hub, the Market's detail of every building
## and a few of each other kind) and lists what runs off the screen, is cut, overlaps or is under a fingertip.
func _sweep(hud: FarmHud, mm_per_unit: float) -> Array[String]:
	var book: BookPanel = hud.get("book")
	var screen := hud.get_viewport().get_visible_rect()
	var off: Array[String] = []
	for panel in ["show_collections", "show_ribbons", "show_settings", "show_seeds"]:
		hud.call(panel)
		await _settled(hud)
		_off_screen(hud, screen, panel, off, mm_per_unit)
		hud.close_panels()
		await _settled(hud)
	var seen := {}
	for o in Game.objects.duplicate():
		var key := str(o["id"])
		if seen.has(key) or not Game.kind_of(o) in ["building", "bloom"]:
			continue
		seen[key] = true
		hud.show_building(int(o["uid"]))
		await _settled(hud)
		_off_screen(hud, screen, key, off, mm_per_unit)
		if Game.breeding.stalls(o) > 0:
			await _breeding_pages(hud, o, screen, off, mm_per_unit)
	for o: Dictionary in Game.objects:   # (a landmark's own page: LandmarkPage)
		if Game.landmarks.is_landmark(o):
			hud.show_building(int(o["uid"]))
			await _settled(hud)
			_check(hud.book.is_open(), "a tap on a landmark opens its page")
			_off_screen(hud, screen, "%s page" % o["id"], off, mm_per_unit)
	hud.close_panels()
	for opener: Callable in [hud.show_orders, hud.show_inbox, hud.show_quests,
			hud.show_hub.bind("me"), hud.show_hub.bind("rewards"), hud.show_hub.bind("trophies"),
			hud.show_hub.bind("account"), hud.show_gems, PassPage.open.bind(hud), hud.login.view]:
		opener.call()
		await _settled(hud)
		_off_screen(hud, screen, opener.get_method() + str(opener.get_bound_arguments().filter(
			func(a: Variant) -> bool: return a is String)), off, mm_per_unit)
		hud.close_panels()
		await _settled(hud)
	hud.show_market()
	var stall := hud.stall()
	var per_kind := {}
	var picks: Array[String] = []
	for id: String in hud.market.all_for_sale():
		var kind := Game.kind_of({"id": id})
		per_kind[kind] = int(per_kind.get(kind, 0)) + 1
		if kind == "building" or int(per_kind[kind]) <= 3:
			picks.append(id)
	for id: String in picks:
		stall.show_detail(id)
		await _settled(hud)
		_off_screen(stall, screen, id, off, mm_per_unit)
	hud.close_panels()
	return off


func test_776_a_level_up_waits_for_a_big_card_one_popup_at_a_time() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	Game.tell({"big": true, "title": "A visitor!", "name": "Goose", "picture": "goose"})
	await get_tree().process_frame
	_check(hud.moments.big_up(), "the big card is up")
	Game.leveled_up.emit(2)
	await get_tree().create_timer(0.3).timeout
	_check(not UiFx.is_open(hud.level_popup()), "the level-up waits behind it, unseen")
	hud.moments.back()
	await get_tree().create_timer(1.2).timeout
	_check(not hud.moments.big_up(), "the card is gone")
	_check(UiFx.is_open(hud.level_popup()), "and then the level-up shows")
	main.queue_free()
	await get_tree().process_frame


func test_778_the_gem_counter_rolls_up_like_the_coins() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().create_timer(1.0).timeout
	var hud: FarmHud = main.get("hud")
	var label: Label = hud.top.gems_label
	var before := Game.gems
	Game.add_gems(50)
	await get_tree().create_timer(0.1).timeout
	_check(label.text != UiTheme.number(before + 50), "it is still rolling a moment after (%s)" % label.text)
	await get_tree().create_timer(FarmHud.ROLL_TIME + 0.4).timeout
	_eq(label.text, UiTheme.number(before + 50), "then shows the new amount")
	Game.spend_gems(20)
	await get_tree().process_frame
	_eq(label.text, UiTheme.number(before + 30), "a spend shows at once")
	main.queue_free()
	await get_tree().process_frame


func test_781_a_goods_name_fits_its_tile_whole_at_a_phones_text_size() -> void:
	UiTheme.pretend(1.0, PHONE_LEAST)
	var font := UiKit.theme_font()
	for id: String in ["lemons", "lettuce", "feathers", "strawberries", "wheat"]:
		if Game.catalog.get_def(id) == null:
			continue
		var tile := UiKit.count_tile(ItemIcons.of(id), "0/3", Game.name_of(id), true)
		var caption: Label
		for c in tile.find_children("*", "Label", true, false):
			if c.has_meta(&"count_name"):
				caption = c
		var px := caption.get_theme_font_size("font_size")
		var wide := font.get_string_size(caption.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		_check(not caption.clip_text and caption.get_combined_minimum_size().x >= wide - 0.5,
			"%s's name (%s at %d px) has its whole width, never cut at the edges" % [id, caption.text, px])
		_check(wide <= UiTheme.size("count_tile") * UiKit.NAME_SPILL + 0.5, "and runs at most a little past its tile")
		_check(caption.text == Game.name_of(id) or caption.text.contains("…"), "whole, or cut with …: %s" % caption.text)
		tile.free()
	UiTheme.rescale()


func test_782_ads_never_hang_on_a_silent_consent_step() -> void:
	var ads: GDScript = load(ADS_SCRIPT)
	var limit := float(ads.get_script_constant_map()["CONSENT_SECONDS"])
	_check(limit > 0.0 and limit <= 30.0, "the consent step has a time limit (%.0f s)" % limit)
	var src := ads.source_code
	_check(src.contains("ConsentStatus.NOT_REQUIRED") and src.contains("ConsentStatus.OBTAINED"),
		"past it, ads go on only where consent allows them")
	_eq(src.count("\t_start()"), 1, "ads are started in one place (_go: once, whichever answer comes first)")


func test_783_every_box_has_one_way_out() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.open_showcase()
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var none: Array[String] = []
	for opener: Callable in [hud.show_collections, hud.show_ribbons, hud.show_settings, hud.show_seeds,
			hud.show_orders, hud.show_inbox, hud.show_quests, hud.show_hub.bind("me"), hud.show_gems,
			PassPage.open.bind(hud), hud.login.view, hud.show_market]:
		opener.call()
		await _settled(hud)
		if _close_of(hud) == null:
			none.append(opener.get_method() + str(opener.get_bound_arguments()))
		hud.close_panels()
		hud.login.back()   # (a board, not a panel: it holds the farm till it is closed)
		await _settled(hud)
	while hud.login.is_open():   # (a gift claimed: it shows a moment more)
		await get_tree().process_frame
	_eq(none, [] as Array[String], "every panel has its close button")
	Game.tell({"big": true, "title": "A visitor!", "name": "Goose", "picture": "goose"})
	await _settled(hud)
	_check(hud.moments.big_up(), "the popup card is up")
	var extra := _close_of(hud.moments)
	_check(extra == null, "its own button is its way out: no close as well (%s)" % (extra.get_path() if extra else ""))
	Game.open_own_farm()
	main.queue_free()
	await get_tree().process_frame


## The close button on the screen in `root`, if one shows (its tip is "Close").
func _close_of(root: Node) -> BaseButton:
	for b in root.find_children("*", "BaseButton", true, false):
		if (b as Control).is_visible_in_tree() and (b as Control).tooltip_text == tr("CLOSE"):
			return b
	return null


func test_788_a_sale_worth_keeping_asks_in_a_box_and_a_plain_one_on_a_second_tap() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.open_showcase()
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var dear := {}
	var plain := {}
	for o: Dictionary in Game.objects:
		if not Game.can_sell(o):
			continue
		if dear.is_empty() and Game.buildings.sell_asks(o) and Game.inside_total(o) == 0:
			dear = o
		elif plain.is_empty() and not Game.buildings.sell_asks(o) and Game.kind_of(o) == "decor":
			plain = o
	_check(not dear.is_empty() and not plain.is_empty(), "the showcase has a dear thing and a plain one")
	var uid := int(dear["uid"])
	hud.grid.try_sell(dear)
	var sell := hud.sell_check.find_child("Sell", true, false) as Button
	_check(sell != null and sell.disabled, "its Sell waits a moment, so the opening tap can't run on")
	await _settled(hud)
	_check(hud.sell_check.is_open(), "selling a dear thing opens the box at once")
	var words: Dictionary = _words_on(hud.sell_check)["words"]
	_check(words.has(UiTheme.tidy(tr("SELL_ASK_TITLE"))), "it asks: Are you sure?")
	_check(words.has(UiTheme.tidy(tr("SELL_ASK_WORDS") % [Game.name_of(str(dear["id"])),
		UiTheme.number(Game.sell_value(dear))])), "naming the thing and its coins")
	_check(_close_of(hud.sell_check) == null, "Keep it is its one way out: no close as well")
	(hud.sell_check.find_child("Keep", true, false) as Button).pressed.emit()
	await _settled(hud)
	_check(not hud.sell_check.is_open(), "Keep it closes it")
	_check(not Game.object_by_uid(uid).is_empty(), "and nothing was sold")
	hud.grid.try_sell(Game.object_by_uid(uid))
	await get_tree().create_timer(SellCheck.ARM_TIME + 0.1).timeout
	sell = hud.sell_check.find_child("Sell", true, false) as Button
	_check(not sell.disabled, "after a moment Sell answers")
	var coins := Game.coins
	var value := Game.sell_value(dear)
	sell.pressed.emit()
	await _settled(hud)
	_check(Game.object_by_uid(uid).is_empty(), "Sell sells it")
	_eq(Game.coins, coins + value, "for its coins")
	var p := int(plain["uid"])
	hud.grid._try_sell(plain)
	await _settled(hud)
	_check(not hud.sell_check.is_open(), "a plain thing has no box")
	_check(not Game.object_by_uid(p).is_empty(), "its first tap only asks")
	hud.grid._try_sell(plain)
	_check(Game.object_by_uid(p).is_empty(), "the second sells it")
	hud.go_back()
	Game.open_own_farm()
	main.queue_free()
	await get_tree().process_frame


func test_789_a_craft_under_way_stops_from_its_slot_with_a_second_tap() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.open_showcase()
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var at := {}
	for o: Dictionary in Game.objects:
		for k in (o.get("slots", []) as Array).size():
			if Game.crafting.can_stop(int(o["uid"]), k):
				at = {"o": o, "k": k}
	_check(not at.is_empty(), "the showcase has a craft under way")
	if at.is_empty():
		main.queue_free()
		return
	var o: Dictionary = at["o"]
	var slot: Dictionary = o["slots"][at["k"]]
	slot["took"] = int(slot["done"]) - Game.now() + Balance.i("crafting.stop_free_seconds") * 2   # (run a while)
	var before := (o["slots"] as Array).size()
	hud.crafting.set("_picked", [str(slot["r"]), int(slot["done"])])
	hud.show_building(int(o["uid"]))   # (not open_on: it lights the recipe, up the list)
	await _settled(hud)
	var stop := hud.sheet.find_child("CraftStop", true, false) as Button
	_check(stop != null and stop.is_visible_in_tree(), "the picked craft shows Stop")
	var scroll := UiKit.scroll_parent(stop)
	if scroll != null:
		_check(scroll.get_global_rect().encloses(stop.get_global_rect().grow(-1.0)),
			"scrolled into view, not left under the fold (10 Dec)")
	hud.close_panels()   # ..and again when the sheet is put away and the same craft picked once more
	await _settled(hud)
	_eq(hud.crafting.get("_scrolled_to"), [], "the sheet put away forgets what it scrolled to (review, 10 Dec)")
	var pick := [str(slot["r"]), int(slot["done"])]
	hud.crafting.set("_picked", pick)
	hud.show_building(int(o["uid"]))   # (not open_on: it lights the recipe, up the list)
	await _settled(hud)
	_eq(hud.crafting.get("_scrolled_to"), pick, "so the same craft picked after reopening is scrolled to again")
	stop = hud.sheet.find_child("CraftStop", true, false) as Button
	stop.pressed.emit()
	_eq((Game.object_by_uid(int(o["uid"]))["slots"] as Array).size(), before, "a craft that has run a while asks first")
	_eq(stop.text, UiTheme.tidy(tr("CRAFT_STOP_SURE")), "saying its time is lost")
	var had := Game.crafting.bushels.duplicate()
	stop.pressed.emit()
	_eq((Game.object_by_uid(int(o["uid"]))["slots"] as Array).size(), before - 1, "the second tap stops it")
	_check(Game.crafting.bushels != had, "and its ingredients are back")
	hud.close_panels()
	Game.open_own_farm()
	main.queue_free()
	await get_tree().process_frame


func test_793_the_quests_pop_up_stays_on_the_screen_and_scrolls_its_rows() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.open_showcase()
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	hud.quests.open("chain")
	await _settled(hud)
	var rows := hud.quests.get("_list") as VBoxContainer
	var key: String = Game.goals.open_keys()[0]
	for k in 30:   # (more quests than any screen holds, as the tester's Story tab had)
		rows.add_child(hud.quests.row(key, 400.0))
	hud.quests.call("_shrink")
	await _settled(hud)
	var view := hud.quests.get_viewport_rect().size
	var box := hud.quests.get("_box") as PanelContainer
	_check(box.position.y + box.size.y <= view.y + 1.0,
		"the pop-up ends on the screen (%d of %d)" % [box.position.y + box.size.y, view.y])
	var scroll := rows.get_parent() as ScrollContainer
	_check(scroll != null, "its rows are in a scroll area")
	if scroll != null:
		_check(scroll.get_v_scroll_bar().max_value > scroll.size.y + 1.0, "and those past its foot scroll there")
	hud.quests.close()
	Game.open_own_farm()
	main.queue_free()
	await get_tree().process_frame


## A big card (a visitor, a find) is drawn over everything while it is up, its dim catching taps on the quest
## board and the doors too, and goes back under the panels when it closes (a render, 14 Dec: a visitor's card
## drawn under an open panel). The login says one gem as one.
func test_817_a_big_card_is_over_everything_while_up() -> void:
	var hud := FarmHud.new()
	add_child(hud)
	await get_tree().process_frame
	var m := hud.moments
	var parent := m.get_parent()
	var home := m.get_index()
	_check(home < parent.get_child_count() - 1, "at rest it sits under the panels")
	m.tell({"big": true, "title": "A visitor!", "name": "Piglet"})
	await get_tree().process_frame
	_eq(m.get_index(), parent.get_child_count() - 1, "a big card up: on top of everything")
	m._close_big()
	for k in 40:
		await get_tree().process_frame
	_eq(m.get_index(), home, "closed: back where it was")
	_check(HudLogin._amount_of({"gems": 1}).contains(UiTheme.tidy(tr("LOGIN_GEM"))), "one gem said as one")
	_check(HudLogin._amount_of({"gems": 3}).contains(UiTheme.tidy(tr("LOGIN_GEMS"))), "three as gems")
	hud.queue_free()


## Expanding from the Market shows: the farm grew, so the Market goes and the bigger farm and its card show at
## once; and the game's messages are drawn over the Market, not under it (a tester, 14 Dec: "it shows nothing").
func test_818_expanding_from_the_market_shows() -> void:
	var g := Game
	var was := [g.farm_size, g.coins, g.xp]
	g.xp = 999999
	g.coins = 1000000
	g.farm_size = int(g.land.expansion_steps[0]["size"]) - 2   # (a young farm: the first step is ahead)
	var hud := FarmHud.new()
	add_child(hud)
	await get_tree().process_frame
	var stall: Control = hud.stall()
	_check(hud._toast_holder.get_index() > stall.get_index() and hud._toast_holder.get_parent() == stall.get_parent(),
		"messages are drawn over the Market")
	stall.call(&"open")
	stall.call(&"show_detail", stall.get(&"LAND"))
	await get_tree().process_frame
	var size := g.farm_size
	var step := g.land.next_expansion()
	_check(not step.is_empty(), "a small farm can grow")
	var label := UiTheme.tidy(tr("EXPAND_COINS") % UiTheme.number(int(step.get("coins", 0))))
	var button: Button = null
	for b: Button in stall.find_children("*", "Button", true, false):
		if b.text == label:
			button = b
	_check(button != null, "the land card offers expanding with coins")
	if button != null:
		button.pressed.emit()
		for k in 30:
			await get_tree().process_frame
		_check(g.farm_size > size, "the farm grew")
		_check(not stall.visible, "the Market went, so the farm shows")
	hud.queue_free()
	g.farm_size = was[0]
	g.coins = was[1]
	g.xp = was[2]
	g.farm_expanded.emit(g.farm_size)


## Every crop's Market card says how long it grows and what it earns ("4h · earns 35"): the big cards had
## dropped the line once (a tester, 8 Dec; again 14 Dec), so every seed the Market shows is looked at, at the
## Market's own card size and off-season too, and no words run past a card's edge ("+144 · off-s", 14 Dec).
func test_819_every_seed_card_says_its_time() -> void:
	var main := MAIN_SCENE.instantiate()   # (the whole game: the cards laid out as a player sees them)
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var stall: Control = hud.stall()
	var xp_was := Game.xp
	var active_was := Season.active
	Game.xp = 999999   # (seasons count from a level, in a region with a winter: some crops off-season, their
	Season.active = true   # cards' longest)
	Season.set_region("north", false)
	stall.call(&"open", MarketStall.SEEDS)
	await get_tree().process_frame
	await get_tree().process_frame
	var seen := 0
	var off := 0
	var past: Array[String] = []
	var cards: Dictionary = stall.get(&"_cards")
	for id: String in Game.crops:
		if not cards.has(id):
			continue
		var card: BaseButton = cards[id]
		var words := "\n".join(card.find_children("*", "Label", true, false).map(
			func(l: Label) -> String: return l.text))
		var grow := FarmGrid.format_duration(int(Game.crops[id].get("grow_seconds", 0)))
		_check(words.contains(UiTheme.tidy(grow)), "%s's card says its time (%s)" % [id, grow])
		if _overfull(card) != "":
			past.append("%s: %s" % [id, _overfull(card)])
		off += int(Game.off_season(id))
		seen += 1
	_check(seen > 10, "every crop looked at (%d)" % seen)
	_check(off > 0, "some off-season")
	_eq(past, [] as Array[String], "no card's words run past its edge")
	Season.set_region("", false)
	Season.active = active_was
	Game.xp = xp_was
	main.queue_free()


## Every Market detail is drawn by the one layout, the land's and the Mystery Box's too (the owner, 14 Dec: the
## land's was words in a box, no picture, its reason on its greyed button): a picture, a title, its facts, and a
## greyed button's reason in words under the rest. The land says what it adds, the number first.
func test_824_every_market_detail_is_the_one_layout() -> void:
	var g := Game
	var was := [g.farm_size, g.xp]
	g.xp = 0
	g.farm_size = int(g.land.expansion_steps[0]["size"]) - 2
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var stall: Control = hud.stall()
	stall.call(&"open")
	for id: String in [MarketStall.LAND, MarketStall.BOX, "cow", "strawberries"]:
		stall.call(&"show_detail", id)
		await get_tree().process_frame
		var detail: Control = stall.get(&"_detail")
		var words := "\n".join(detail.find_children("*", "Label", true, false).map(func(l: Label) -> String:
			return l.text))
		var pictures := detail.find_children("*", "TextureRect", true, false).size() \
			+ detail.find_children("*", "UiIcon", true, false).size()
		_check(pictures > 0, "%s: its detail has its picture" % id)
		_check(detail.find_children("*", "HFlowContainer", true, false).size() > 0, "%s: drawn by the one layout" % id)
		if id == MarketStall.LAND:
			var step := g.land.next_expansion()
			var n := int(step["size"])
			_check(words.contains(UiTheme.tidy(tr("LAND_PLOTS") % (n * n - g.farm_size * g.farm_size))),
				"the land says what it adds, the number first")
			var level_need: Array = g.land.step_requires(step).keys()
			var unmet := Requirements.needs(g, g.land.step_requires(step)).filter(func(n: Dictionary) -> bool:
				return not n["ok"])
			_check(not unmet.is_empty() and words.contains(tr("CHECK_TODO") % unmet[0]["text"]),
				"a farm too young to grow says why in words, once (%s)" % [level_need])
			var expand: Array = detail.find_children("*", "Button", true, false).filter(func(b: Button) -> bool:
				return b.text == UiTheme.tidy(tr("EXPAND_COINS") % UiTheme.number(int(step["coins"]))))
			_check(not expand.is_empty() and (expand[0] as Button).disabled, "and its Expand is greyed")
		stall.call(&"_close_detail")
		await get_tree().process_frame
	main.queue_free()
	g.farm_size = was[0]
	g.xp = was[1]
	g.farm_expanded.emit(g.farm_size)


## A tester, 22 Dec: "after buying one thing from the Market, why can't I buy anything else?" While one home was being
## built every other said there were too few coins. A card gives the rule's own reason, and its price is red only
## when the player is short of it.
func test_848_a_market_card_gives_the_real_reason_it_cannot_be_bought() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.coins = 1000000
	Game.add_xp(Game.xp_for_level(6))
	BuildTimers.take_time = true
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var home := {}
	for i in Game.farm_size * Game.farm_size:
		if home.is_empty() and Game.buy_and_place("chicken_coop", GameState.row_of(i), GameState.col_of(i)):
			home = Game.objects.back()
	_check(Game.builds.busy(), "a Chicken Coop is being built")
	var other := ""
	for id: String in ["cow_shed", "beehive", "bakery"]:
		if other == "" and Game.buildings.can_buy(id).why == BuildingSystem.Why.BUILDER_BUSY:
			other = id
	_check(other != "", "another building waits for the builder")
	var face: Dictionary = hud.market.card_face(other)
	_check(not face["buyable"] and not (face["badge"] as Array)[2], "it can't be bought, and not for want of coins")
	_check(str(face["why"]).contains(Game.name_of("chicken_coop")), "it says what the builder is on (%s)" % face["why"])
	_eq(str(face["line"]), tr("BUILDER_BUSY_SHORT"), "and its card says so before it is opened")
	var decor: Array = hud.market.shelf_items("decor").filter(func(id: String) -> bool:
		return bool(hud.market.card_face(id)["buyable"]))
	_check(not decor.is_empty(), "what needs no builder is still sold")
	Game.coins = 0
	face = hud.market.card_face(other)
	_check((face["badge"] as Array)[2], "with no coins its price is red")
	BuildTimers.take_time = false
	main.queue_free()
	await get_tree().process_frame


## A building's card waits for the whole show over it, also when a card was already waiting its turn (review, 23 Dec: it
## opened in the middle of it).
func test_885_a_grown_buildings_card_waits_for_its_show() -> void:
	await _no_other_interfaces()
	var hud := FarmHud.new()
	add_child(hud)
	await get_tree().process_frame
	Game.modal_open = true
	Game.tell({"big": true, "title": "Found!", "words": "One."})   # (something is open: it asks again in a moment)
	Game.modal_open = false
	Game.tell({"big": true, "grew": true, "title": "Grown!", "words": "Two."})
	await get_tree().create_timer(HudMoments.WAIT + 0.4).timeout
	_check(not hud.moments.busy(), "no card while the show is on")
	await get_tree().create_timer(Fireworks3D.TIME).timeout
	_check(hud.moments.busy(), "then the cards come")
	hud.moments.call("_collect_big")
	hud.queue_free()
	Game.modal_open = false
	await get_tree().process_frame
