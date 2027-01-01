extends TestSuite
## The sweep of every menu: every panel the game opens (each Market tab, Collections and each set, Ribbons,
## Settings, the seed list, the inbox, the fuel panel, every kind of thing on the showcase farm as it opens and
## each building's full panel), on a laptop, a wide phone and a tablet, read for what a player would see broken:
## a word broken inside itself (a wrapping line with no width: letters stacked one a line), a raw id or an
## untranslated key in place of words, a "%s" never filled, text or a box spilling past its panel's sides, a panel
## running off the screen (a sheet where it rests, not on its way up), and a button too small for a finger (under
## panel_button_height either way, less `TAP_SLACK`).
## And the one look (docs/UI.md): every word standing on the paper reads on it (contrast at least `LEAST_CONTRAST`:
## no cream or yellow left over from the wooden panels), and no wooden box sits inside a panel.
## Every problem is reported once, with where it was, so one run lists them all.

## Every screen shape the game meets (owner, 19 Nov: "boxes, panels, texts... hardcoded, not dynamic for laptop /
## phone / device / orientation"): a small laptop window, a laptop, a full-HD laptop, a cheap 20:9 phone, a
## 19.5:9 phone, a sharp 21:9 phone and a 4:3 tablet.
const SHAPES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1920, 1080), Vector2i(1600, 720),
	Vector2i(2340, 1080), Vector2i(3200, 1440), Vector2i(1024, 768)]
const LONG_BAR := 0.5   # a progress bar beside other things wider than this share of its panel reads as a long line
const RAW_ID := "\\b[a-z]+_[a-z0-9_]+\\b"        # snake_case: an item or feed id shown as it is stored
const RAW_KEY := "\\b[A-Z]{2,}_[A-Z0-9_]+\\b"    # a strings.csv key never translated

const TAP_SLACK := 2.0   # (units: a measured size may round a unit or two under; the rule is about 48 dp, 4 Dec)
const LEAST_CONTRAST := 3.0   # WCAG's least for large text: words on paper must reach it
const POP_SETTLES := 1.1   # seconds the level-up's pop-in and its number's pulses take
const BUSIEST_UP_TO := 70   # levels searched for the level-up with the most unlocks
const WOOD_KEYS: Array[String] = ["wood", "wood_dark", "wood_light", "plaque"]   # the old frame's colours

var _raw_id := RegEx.create_from_string(RAW_ID)
var _raw_key := RegEx.create_from_string(RAW_KEY)


func test_380_every_menu_reads_whole_on_every_screen() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.open_showcase()
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var book: BookPanel = hud.get("book")
	for f in Game.feeds.feed_ids():
		Game.feeds.add(f)   # (so feed cards have their buttons)
	var window := get_tree().root
	var was := window.size
	var bad := {}
	var seen := 0
	for shape: Vector2i in SHAPES:
		window.size = shape
		await get_tree().process_frame
		for screen: Array in _screens(hud):
			(screen[1] as Callable).call()
			await _settle()
			if book.is_open() or (hud.sheet != null and hud.sheet.is_open()):   # (swept where it rests, not on its way up)
				await _motion_ends(book)
				await _motion_ends(hud.sheet)
				await _settle()
			var tabs: Array = book.get("_tabs")
			for k in maxi(tabs.size(), 1):
				if tabs.size() > 1:
					book.show_tab(k)
					await _settle()
				var where := "%dx%d %s%s" % [shape.x, shape.y, screen[0],
					"" if tabs.size() < 2 else " / " + str(tabs[k][0])]
				for part: Control in [book, hud.sheet]:   # (one on its way out is not swept)
					if part != null and part.is_visible_in_tree() and part.call("is_open"):
						_sweep(part, where, bad)
						seen += 1
			book.close_panel()
			if hud.sheet != null:
				hud.sheet.close()
			Game.modal_open = false
	window.size = was
	_check(seen > 60, "many screens swept (%d)" % seen)
	for problem: String in bad:
		_check(false, problem)
	Game.open_own_farm()
	main.queue_free()
	await get_tree().process_frame


## Every building, tapped, opens as the one sheet (never an old panel): on the screen at the bottom, as tall as
## what it says, with something to do in it, and everything it does there: no other window.
func test_369_every_building_opens_as_the_sheet() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.open_showcase()
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var book: BookPanel = hud.get("book")
	var kinds := {}
	var seen := {}
	for o in Game.objects.duplicate():
		var id := str(o["id"])
		if seen.has(id) or not Game.is_building_item(id):
			continue
		seen[id] = true
		hud.show_building(int(o["uid"]))
		await _settle()
		var sheet: BuildingSheet = hud.sheet
		_check(sheet != null and sheet.is_open() and not book.is_open(), "%s opens as the sheet" % id)
		if sheet == null or not sheet.is_open():
			continue
		kinds[BuildingSheet.kind_of(o)] = true
		var area := sheet.get_parent_area_size()
		_check(absf(sheet.size.y - sheet.get_combined_minimum_size().y) < 1.0 and sheet.size.y < area.y * 0.8,
			"%s's sheet is as tall as what it says (%d of %d)" % [id, sheet.size.y, area.y])
		# Something to do on it, each saying what: the big button (Collect, Make, Open...), Add N, or More (a
		# store that never pays, the Garage or the Shed, has no Collect: what is inside, Add N and More).
		var doing := 0
		for b: Button in [sheet.get("_collect"), sheet.get("_fill")]:
			if b.visible:
				doing += 1
				_check(b.text.strip_edges() != "", "%s's sheet: a button with no words" % id)
		for part: String in ["_tabs", "_extras", "_page_scroll"]:   # (its pages, its own extras)
			doing += 1 if (sheet.get(part) as Control).visible else 0
		if not Game.is_ready(o) and (sheet.get("_state") as Control).visible:
			doing += 1   # (a full garden still growing, at its biggest: how long it takes)
		_check(doing > 0, "%s's sheet has something to do" % id)
		if BuildingSheet.kind_of(o) == BuildingSheet.Kind.BUILD:
			_check((sheet.get("_collect") as Button).visible, "%s's sheet has its big button" % id)
		hud.open_full_panel(int(o["uid"]))
		await _settle()
		_check(sheet.is_open() and not book.is_open(), "%s: everything is in its sheet, no other window" % id)
		sheet.close()
		Game.modal_open = false
	_check(seen.size() >= 6, "many buildings tapped (%d)" % seen.size())
	for k: BuildingSheet.Kind in [BuildingSheet.Kind.HOME, BuildingSheet.Kind.CRAFT, BuildingSheet.Kind.BARN]:
		_check(kinds.has(k), "a %s among them" % BuildingSheet.Kind.keys()[k])
	# A building site gets the sheet too: its materials, and Add my materials.
	Game.coins = 10000000
	Game.xp = Game.xp_for_level(40)
	var site := {}
	for id: String in Game.items:
		if site.is_empty() and Game.is_building_item(id) \
				and not (Game.item_data(id).get("build_materials", {}) as Dictionary).is_empty():
			for r in Game.farm_size:
				for c in Game.farm_size:
					if site.is_empty() and Game.can_place(id, r, c) and Game.buy_and_place(id, r, c):
						site = Game.object_at(Game.index_of(r, c))
	_check(not site.is_empty() and Game.under_construction(site), "a building site")
	if not site.is_empty():
		hud.show_building(int(site["uid"]))
		await _settle()
		_check(hud.sheet.is_open() and BuildingSheet.kind_of(site) == BuildingSheet.Kind.BUILD, "a site opens as the sheet")
		_eq((hud.sheet.get("_collect") as Button).text, tr("ADD_MY_MATERIALS"), "its big button adds materials")
		_check((hud.sheet.get("_detail") as Label).visible, "and it lists the materials")
		hud.sheet.close()
	Game.open_own_farm()
	main.queue_free()
	await get_tree().process_frame


## A crafting recipe that makes Animal Feed says so by name (not "Rich animal_feed"), and finishing it says it
## went to the young ones' supplies, not the Barn.
func test_370_feed_recipes_name_what_they_make() -> void:
	var g := _farm()
	var feeds := 0
	var supplies := 0
	for id: String in g.items:
		if str(g.item_data(id).get("kind", "")) != "crafting":
			continue
		for r: RecipeDef in g.crafting.recipes_of(id):
			if not r.makes_feed():
				continue
			feeds += 1
			var words := g.crafting.feed_product_name(r)
			_check(_raw_id.search(words) == null, "%s makes \"%s\", in words" % [r.id, words])
			if CraftingSystem.makes_supply(r):
				supplies += 1
				_eq(words, g.nurture.supply_name(str(r.feed()["type"])), "%s makes the supply by its name" % r.id)
	_check(feeds > 1 and supplies >= 1, "feed recipes checked (%d, %d of them supplies)" % [feeds, supplies])
	_done(g)


func _settle() -> void:
	for f in 3:
		await get_tree().process_frame


## Every screen to sweep: [name, how to open it].
func _screens(hud: FarmHud) -> Array:
	var out: Array = [["Market", hud.show_market], ["Collections", hud.show_collections],
		["Ribbons", hud.show_ribbons], ["Settings", hud.show_settings], ["Seeds", hud.show_seeds],
		["Inbox", hud.show_inbox], ["Quests", hud.show_quests],
		["Fuel", func() -> void: hud.book.open_panel(tr("FUEL"), hud.buildings.build_fuel)]]
	for coll: Dictionary in Game.collectibles.collections:
		var cid := str(coll["id"])
		out.append(["Collection " + cid, func() -> void:
			hud.book.open_panel(str(coll["name"]), func(c: VBoxContainer) -> void: hud.books.build_collection(c, cid))])
	var seen := {}
	for o in Game.objects:
		var id := str(o["id"])
		if seen.has(id) or not HudBubble.has_panel(o):
			continue
		seen[id] = true
		var uid := int(o["uid"])
		out.append(["tap " + id, func() -> void: hud.show_building(uid)])
		if Game.is_building_item(id):
			out.append(["full panel " + id, func() -> void: hud.open_full_panel(uid)])
	return out


## Reads every visible thing under `root` for what a player would see broken; each problem once, in `bad`.
## Whether `c` stands in a row that scrolls sideways (the Farm Pass's track, the VIP levels) inside `root`: the
## scroller clips it, so it reaches past the panel's side by design (the scroller itself is checked).
static func _scrolls_sideways(c: Control, root: Control) -> bool:
	var at := c.get_parent()
	while at != null and at != root:
		if at is ScrollContainer and (at as ScrollContainer).horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
			return true
		at = at.get_parent()
	return false


func _sweep(root: Control, where: String, bad: Dictionary) -> void:
	if root is BookPanel:
		root = root.get("_panel") as Control   # (what it shows: not the full-screen frame that centres it)
	var page := root.get_global_rect()
	var screen := root.get_viewport_rect().grow(1.0)
	if not screen.encloses(page):
		bad["%s: the panel runs off the screen (%s on %s)" % [where, page, screen.size]] = true
	for c: Control in root.find_children("*", "Control", true, false):
		if c.is_queued_for_deletion() or not c.is_visible_in_tree():
			continue
		var text := ""
		if c is Label:
			text = (c as Label).text
		elif c is Button:
			text = (c as Button).text
		if text.strip_edges() != "":
			var short := text.replace("\n", " ").left(60)
			if _raw_id.search(text) != null:
				bad["%s: a raw id in \"%s\"" % [where, short]] = true
			if _raw_key.search(text) != null:
				bad["%s: an untranslated key in \"%s\"" % [where, short]] = true
			if UiTheme.tidy(text) != text:
				bad["%s: a number written long in \"%s\" (UiTheme.number: 4.8k)" % [where, short]] = true
			var size_px := c.get_theme_font_size("font_size")
			if size_px > UiTheme.font(UiTheme.HEADING) and not c.has_meta(&"title"):
				bad["%s: %s \"%s\" is larger than a heading (%d px; only titles are)" % [where, c.get_class(), short,
					size_px]] = true
			if text.contains("%s") or text.contains("%d"):
				bad["%s: an unfilled \"%%s\" in \"%s\"" % [where, short]] = true
			if c is Label and (c as Label).autowrap_mode != TextServer.AUTOWRAP_OFF:
				var l := c as Label
				var font := l.get_theme_font("font")
				var px := l.get_theme_font_size("font_size")
				for word in text.replace("\n", " ").split(" ", false):
					if font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > l.size.x + 1.0:
						bad["%s: \"%s\" breaks inside a word (%d px wide)" % [where, short, l.size.x]] = true
						break
		if c is Label and text.strip_edges() != "" and _on_paper(c, root):
			var ratio := contrast(c.get_theme_color("font_color"), UiTheme.color("paper"))
			if ratio < LEAST_CONTRAST:
				bad["%s: \"%s\" is too faint on the paper (%.1f:1)" % [where, text.left(40), ratio]] = true
		if c is PanelContainer and c.has_theme_stylebox("panel") and c.get_theme_stylebox("panel") is StyleBoxFlat:
			var face := (c.get_theme_stylebox("panel") as StyleBoxFlat).bg_color
			for key in WOOD_KEYS:
				if face.a > 0.5 and face.is_equal_approx(UiTheme.color(key)):
					bad["%s: a %s box inside the paper" % [where, key]] = true
		if c is BaseButton and minf(c.size.x, c.size.y) < UiTheme.size("panel_button_height") - TAP_SLACK:
			bad["%s: %s \"%s\" is too small to tap (%dx%d)" % [where, c.get_class(), text.left(40), c.size.x,
				c.size.y]] = true
		if c is ProgressBar and not c.has_meta(&"across") and c.size.x > page.size.x * LONG_BAR \
				and c.get_parent() is HBoxContainer and c.get_parent().get_child_count() > 1:
			bad["%s: a bar across the panel (%d of %d px), a long line" % [where, c.size.x, page.size.x]] = true
		if (c is Label or c is Container) and c.size.x > 0.0 and not _scrolls_sideways(c, root):
			var r := c.get_global_rect()
			if r.position.x < page.position.x - 1.0 or r.end.x > page.end.x + 1.0:
				bad["%s: %s \"%s\" spills past the panel's side" % [where, c.get_class(), text.left(40)]] = true


## Whether label `l` stands on the paper itself: not on a button, nor on a tile, badge or box of its own.
func _on_paper(l: Control, root: Control) -> bool:
	var n := l.get_parent()
	while n != null and n != root:
		if n is BaseButton:
			return false
		if n is PanelContainer and (n as Control).has_theme_stylebox("panel"):
			var box := (n as Control).get_theme_stylebox("panel")
			if box is StyleBoxFlat and (box as StyleBoxFlat).bg_color.a > 0.5:
				return false
		n = n.get_parent()
	return true


## How far apart two colours read (WCAG): 1 is the same, 21 black on white.
static func contrast(a: Color, b: Color) -> float:
	var la := _luminance(a)
	var lb := _luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


static func _luminance(c: Color) -> float:
	var lin := func(v: float) -> float: return v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * float(lin.call(c.r)) + 0.7152 * float(lin.call(c.g)) + 0.0722 * float(lin.call(c.b))


## A crafting building does everything in its sheet, never another window: its menu's tabs (Make, Goods,
## Pantry) are the sheet's pages, and a done craft is collected from the sheet's big button.
func test_382_crafting_happens_in_the_sheet() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.open_showcase()
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var book: BookPanel = hud.book
	var o := {}
	for x: Dictionary in Game.objects:
		if o.is_empty() and Game.crafting.is_crafting(x) and not Game.under_construction(x) \
				and HudCrafting.makes_goods(x):
			o = x
	_check(not o.is_empty(), "a crafting building")
	if o.is_empty():
		main.queue_free()
		return
	var uid := int(o["uid"])
	o["slots"] = []
	hud.show_building(uid)
	await _settle()
	var tabs: SheetTabs = hud.sheet.get("_tabs")
	_check(hud.sheet.is_open() and tabs.visible and not book.is_open(), "its menu's tabs in the sheet, no other window")
	_eq(tabs.get_child_count(), hud.crafting.tabs(o).size(), "Make, Goods and Pantry")
	_check((hud.sheet.get("_page") as Control).get_child_count() > 0, "its Make page is filled")
	var r: RecipeDef = Game.crafting.recipes_of(str(o["id"]))[0]
	for crop: String in r.inputs():
		Game.crafting.bushels[crop] = int(r.inputs()[crop])
	_check(Game.crafting.start_craft(uid, r.id), "a craft started")
	for slot: Dictionary in Game.object_by_uid(uid)["slots"]:
		slot["done"] = 0
	hud.sheet.call("_refill")
	var collect: Button = hud.sheet.get("_collect")
	_check(collect.visible, "something done: Collect")
	collect.pressed.emit()
	await _settle()
	_eq((Game.object_by_uid(uid)["slots"] as Array).size(), 0, "collected from the sheet")
	_check(not book.is_open(), "and still no other window")
	hud.sheet.close()
	main.queue_free()
	await get_tree().process_frame


## The sheet drags: a crafting building's goes up to tall (its page filling it), down to compact, down again to
## close; a home with pages (Feed, Grow) goes tall too; one with nothing more to show only closes.
func test_383_the_sheet_drags_tall_and_closed() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.open_showcase()
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var craft_uid := -1
	var home_uid := -1
	for x: Dictionary in Game.objects:
		match BuildingSheet.kind_of(x):
			BuildingSheet.Kind.CRAFT:
				craft_uid = int(x["uid"]) if craft_uid < 0 else craft_uid
			BuildingSheet.Kind.HOME:
				home_uid = int(x["uid"]) if home_uid < 0 else home_uid
	hud.show_building(craft_uid)
	await _motion_ends(hud.sheet)
	var sheet: BuildingSheet = hud.sheet
	var compact := sheet.size.y
	await _pull(sheet, -200.0)
	_check(sheet.tall, "pulled up: tall")
	_check(sheet.size.y > compact * 1.3, "and taller (%d > %d)" % [sheet.size.y, compact])
	_check((sheet.get("_page_scroll") as Control).visible, "its page fills the tall sheet")
	await _pull(sheet, 200.0)
	_check(not sheet.tall and sheet.is_open(), "pulled down: compact")
	await _pull(sheet, 200.0)
	_check(not sheet.is_open(), "pulled down again: closed")
	hud.show_building(home_uid)
	await _motion_ends(hud.sheet)
	var pages := (sheet.get("_tabs") as Control).visible
	await _pull(sheet, -200.0)
	_check(sheet.tall == pages and sheet.is_open(), "a home goes tall only with pages to show (pages: %s)" % pages)
	sheet.close()
	main.queue_free()
	await get_tree().process_frame


## A drag of `dy` px on the sheet (from its middle), then time to settle.
func _pull(sheet: BuildingSheet, dy: float) -> void:
	var at := sheet.size / 2.0
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = at
	down.global_position = sheet.global_position + at
	sheet._gui_input(down)
	for k in 5:
		var move := InputEventMouseMotion.new()
		move.global_position = down.global_position + Vector2(0, dy * (k + 1) / 5.0)
		sheet._gui_input(move)
		await get_tree().process_frame
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.global_position = down.global_position + Vector2(0, dy)
	sheet._gui_input(up)
	await get_tree().create_timer(BuildingSheet.SETTLE + 0.15).timeout


## The cards that come over the farm (While you were away with every kind of row and its notes, the level-up
## with the most unlocks) read whole on every screen, as the menus do, and the away card keeps
## clear of the tool bar and the side buttons, whose taps it would otherwise cover.
func test_449_the_cards_over_the_farm_read_whole_on_every_screen() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.tutorial_step = GameState.Tutorial.DONE
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var rows: Array = []
	for kind: String in AwayCard.ICONS:
		rows.append({"kind": kind, "count": 12})
	var notes: Array = ["The bees left the hive while you were away", "Some buildings changed shape and moved"]   # not-ui
	var busiest := 2
	for lvl in range(2, BUSIEST_UP_TO + 1):
		if Game.unlock_ids_at(lvl).size() > Game.unlock_ids_at(busiest).size():
			busiest = lvl
	var window := get_tree().root
	var was := window.size
	var bad := {}
	for shape: Vector2i in SHAPES:
		window.size = shape
		await _settle()
		var where := "%dx%d" % [shape.x, shape.y]
		hud.call("_show_away", rows, notes)
		await _settle()
		var card: AwayCard = hud.get("_away")
		_sweep(card, where + " away card", bad)
		var others: Array[Control] = [hud.tools.panel]
		others.append_array(hud.side.hideable())
		for other in others:
			if other.is_visible_in_tree() and card.get_global_rect().intersects(other.get_global_rect()):
				bad["%s away card covers %s" % [where, other.name]] = true
		card.close()
		var popup: LevelUpPopup = hud.call("level_popup")
		popup.call("_show", busiest)
		await get_tree().create_timer(POP_SETTLES).timeout   # (read where it rests, not mid-pop or mid-pulse)
		var party := {}   # (a celebration on its own dark card: its big words and light colours are its look)
		_sweep(popup.get("_card") as Control, "%s level-up %d" % [where, busiest], party)
		for problem: String in party:
			if not ("larger than a heading" in problem or "too faint" in problem):
				bad[problem] = true
		popup.visible = false
		Game.modal_open = false
	window.size = was
	_check(Game.unlock_ids_at(busiest).size() > 1, "the busiest level-up shows several unlocks (level %d)" % busiest)
	for problem: String in bad:
		_check(false, problem)
	main.queue_free()
	await get_tree().process_frame


## The owner's pick (31 Dec 2026): every button over the farm is one kind of tile, four on the right with the quieter
## ones folded into More, the level round the farmer's picture, and the doors in one column on a phone's screen.
func test_1031_the_main_screen_is_a_few_tiles() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.xp = Game.xp_for_level(12)
	Game.goals.chain_step.erase(HudGuide.CHAIN)
	Game.goals.chains_done.append(HudGuide.CHAIN)
	Game.player.introduced = true
	Game.player.guide_skipped = true
	AdOffers.ads_ready = func() -> bool: return true
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	for k in 3:
		await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	hud.ads.refresh()
	hud.doors.refresh()
	await get_tree().process_frame
	await get_tree().process_frame
	var shown := hud.side.menu.get_children().filter(func(c: Node) -> bool: return (c as Control).visible)
	_eq(shown.size(), 4, "four tiles on the right")
	_eq(hud.doors.doors.size(), 4, "four doors on the left")
	var left := hud.doors.doors.values().map(func(b: Button) -> int: return int(b.get_global_rect().get_center().x))
	_eq(left.max() - left.min() <= 2, true, "all four in one column (%s)" % [left])
	_eq(hud.top.xp.level, 12, "the level is on the farmer's picture")
	# What stands over the farm is drawn under every box that opens (31 Dec: the Revive pill stood on the hub's page).
	for over: Control in [hud.doors.column, hud.goals.column, hud.ads.rescue, hud.side.menu, hud.side.orders]:
		for box: Control in [hud.bubble, hud.tray, hud.moments, hud.sell_check, hud.login, hud.quests, hud.hub, hud.book]:
			_check(over.get_index() < box.get_index(), "%s is under %s" % [over.name, box.name])
	var barn: Button = hud.side.buttons["BARN"]
	barn.pressed.emit()
	await get_tree().process_frame
	_check(hud.sheet != null and hud.sheet.is_open(), "the Barn's tile opens the Barn")
	hud.go_back()
	hud.side.more.open()
	for key: String in ["COLLECTIONS", "RIBBONS", "SETTINGS"]:
		_check((hud.side.buttons[key] as Button).is_visible_in_tree(), "More holds %s" % key)
	_check(hud.get_viewport().get_visible_rect().encloses(hud.side.more.card.get_global_rect()), "whole on the screen")
	_check(hud.go_back() and not hud.side.more.is_open(), "Back folds it away")
	hud.side.more.open()
	(hud.side.buttons["SETTINGS"] as Button).pressed.emit()
	_check(hud.book.is_open() and not hud.side.more.is_open(), "a tap on one opens it and folds the rest away")
	AdOffers.ads_ready = Callable()
	main.queue_free()
	await get_tree().process_frame


## The owner's pick (31 Dec 2026): the Market is its pages down the left and a grid of cards that scrolls down; a price
## that can be paid buys at one tap (and the card under it does not open too), the rest of the card opens its detail.
func test_1032_the_market_is_pages_and_a_grid_and_a_price_buys() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.xp = Game.xp_for_level(12)
	Game.coins = 100000
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var stall: Control = hud.stall()
	stall.call(&"open", "animal")
	await get_tree().process_frame
	await get_tree().process_frame
	var cards: Dictionary = stall.get("_cards")
	var grid := stall.find_children("*", "LateCards", true, false)[0] as LateCards   # not-ui
	_check(grid.across >= 3, "a grid (%d across)" % grid.across)
	(cards[MarketStall.PAGE_KEY + "tree"] as Button).pressed.emit()
	_eq(stall.get("page"), "tree", "a page's tab opens it")
	stall.call(&"open", "animal")
	var placed: Array[String] = []
	hud.place_requested.connect(func(id: String) -> void: placed.append(id))
	var card := LateCards.card_in((stall.get("_cards") as Dictionary)["duck"]) as Button
	var price := card.find_child("CardPrice", true, false) as Button
	price.pressed.emit()
	card.pressed.emit()   # (the same tap, heard by the card under it)
	_eq(placed, ["duck"] as Array[String], "the price puts it in hand, once")
	_check(stall.get("_detail") == null and not stall.call(&"is_open"), "and nothing opens over the farm")
	await get_tree().process_frame
	stall.call(&"open", "animal")
	card = LateCards.card_in((stall.get("_cards") as Dictionary)["duck"]) as Button
	card.pressed.emit()
	_check(stall.get("_detail") != null, "the rest of the card opens its detail")
	stall.call(&"_close_detail")
	(stall.find_child("CanBuyNow", true, false) as Button).pressed.emit()
	var left: Array = (stall.get("_cards") as Dictionary).keys().filter(func(id: String) -> bool:
		return not id.begins_with(MarketStall.PAGE_KEY))
	_check(not left.is_empty() and left.all(func(id: String) -> bool:
		return bool((stall.call(&"_face", id) as Dictionary).get("buyable", false))), "the switch leaves what can be bought")
	stall.call(&"close")
	main.queue_free()
	await get_tree().process_frame


## The owner's pick (31 Dec 2026): a home's panel shows its size in stars, a free place that goes to what the Market
## sells for it, and its next size with Upgrade, which opens Grow.
func test_1033_a_home_s_panel_shows_its_size_a_free_place_and_upgrade() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.xp = Game.xp_for_level(12)
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var uid := Game.next_uid
	Game.next_uid += 1
	Game.add_object({"uid": uid, "id": "chicken_coop", "row": 1, "col": 1, "t": Game.now(), "level": 2,
		"inside": {"chicken": 3}})
	hud.show_building(uid)
	await _settle()
	var sheet: BuildingSheet = hud.sheet
	var stars := (sheet.get("_stars") as Control).get_children()
	_eq(stars.size(), Game.max_level("chicken_coop"), "a star for each of its sizes")
	_eq(stars.filter(func(s: Control) -> bool: return s.modulate == Color.WHITE).size(), 2, "two of them lit")
	_eq((sheet.get("_inside") as Control).get_child_count(), 2, "its hens, and a free place")
	var side := (sheet.get("_side") as Control).get_global_rect()
	_check(sheet.size.x > sheet.get_parent_area_size().x * 0.75 and side.size.x < sheet.size.x * 0.35,
		"wide, its picture's side about a quarter of it")
	var photos: PhotoSlider = sheet.get("_photos")
	_check(photos.level == 2 and photos.sizes == stars.size(), "its photo is of the size it is, and turns to the others")
	_check(photos.size.x > side.size.x and photos.size.y > side.size.y, "and fills its side")
	photos.show_thing("chicken_coop", 4, photos.sizes)
	photos.turned.emit(4)
	_eq(stars.filter(func(s: Control) -> bool: return s.modulate == Color.WHITE).size(), 4, "a larger one: its stars")
	(sheet.get("_upgrade") as Button).pressed.emit()
	_check((sheet.get("_page_scroll") as Control).visible, "Upgrade opens Grow")
	sheet.show_page("SHEET_TAB_HOME")
	(sheet.find_child("AddOne", true, false) as Button).pressed.emit()
	_check(hud.stall_up() and not sheet.is_open(), "Add goes to the Market")
	_eq(hud.stall().page, "animal", "to its animals")
	hud.stall().close()
	main.queue_free()
	await get_tree().process_frame


## The farm's own interface on every screen shape: the top bar, the goal faces, the side buttons, the toolbar and
## the floating hint each stand whole on the screen and never on top of one another (owner, 19 Nov).
func test_584_the_hud_fits_every_screen_without_overlaps() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.open_showcase()
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var window := get_tree().root
	var was := window.size
	for shape: Vector2i in SHAPES:
		window.size = shape
		for k in 3:
			await get_tree().process_frame
		var parts: Array = []
		for c: Control in hud.top.hideable() + hud.side.hideable():
			parts.append([str(c.name), c])
		parts.append(["toolbar", hud.tools.panel])
		parts.append(["goal faces", hud.goals.column])
		parts.append(["hint", hud.get("_tutorial")])
		var screen := Rect2(Vector2.ZERO, main.get_viewport().get_visible_rect().size).grow(1.0)
		var rects: Array = []
		for p: Array in parts:
			var c: Control = p[1]
			if c == null or not c.is_visible_in_tree() or c.get_global_rect().size == Vector2.ZERO:
				continue
			var r := c.get_global_rect()
			_check(screen.encloses(r), "%dx%d: %s stands whole on the screen (%s)" % [shape.x, shape.y, p[0], r])
			rects.append([p[0], r.grow(-2.0)])
		for a in rects.size():
			for b in range(a + 1, rects.size()):
				_check(not (rects[a][1] as Rect2).intersects(rects[b][1]),
					"%dx%d: %s and %s don't overlap" % [shape.x, shape.y, rects[a][0], rects[b][0]])
		# (and every button on the bars is big enough for a thumb, as in the panels: about 48 dp, 4 Dec)
		for b: Control in hud.find_children("*", "BaseButton", true, false):
			if b.is_visible_in_tree() and b.mouse_filter != Control.MOUSE_FILTER_IGNORE and not hud.book.is_ancestor_of(b):
				var side := minf(b.size.x, b.size.y) * b.get_global_transform().get_scale().y
				_check(side >= UiTheme.size("panel_button_height") - TAP_SLACK, "%dx%d: %s \"%s\" is big enough to tap (%d)"
					% [shape.x, shape.y, b.name, str(b.get("text")).left(20), side])
	window.size = was
	Game.open_own_farm()
	main.queue_free()
	await get_tree().process_frame


func test_663_a_finger_dragged_on_a_card_scrolls_the_panel() -> void:
	# (28 Nov: Settings would not scroll on a phone: its cards stopped the drag.)
	Game.saving_enabled = false
	Game.reset_game()
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	for i in 5:
		await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	hud.show_settings()
	await get_tree().create_timer(0.6).timeout
	var sc: ScrollContainer = hud.book.get("_scroll")
	var r := sc.get_global_rect()
	_check(sc.get_v_scroll_bar().max_value > sc.get_v_scroll_bar().page, "Settings is taller than its panel")
	var tf := get_viewport().get_final_transform()
	var from := Vector2(r.position.x + r.size.x * 0.3, r.end.y - 40.0)
	var to := Vector2(from.x, r.position.y + 40.0)
	var e := InputEventScreenTouch.new()
	e.pressed = true
	e.position = tf * from
	Input.parse_input_event(e)
	await get_tree().process_frame
	for i in 10:
		var d := InputEventScreenDrag.new()
		d.position = tf * from.lerp(to, (i + 1) / 10.0)
		d.relative = tf.basis_xform((to - from) / 10.0)
		Input.parse_input_event(d)
		await get_tree().process_frame
	var u := InputEventScreenTouch.new()
	u.position = tf * to
	Input.parse_input_event(u)
	await get_tree().create_timer(0.3).timeout
	_check(sc.scroll_vertical > 0, "a drag up on a card scrolled it (%d)" % sc.scroll_vertical)
	main.queue_free()
	await get_tree().process_frame


## The same sweep with a phone's type (owner, 2 Dec: "are the sizes dynamic?"): text at a 400-dpi phone's 14 dp
## floor (24 units, the type scale lifted whole), every menu still reads whole on every screen.
func test_691_every_menu_reads_whole_with_a_phones_text() -> void:
	UiTheme.pretend(1.0, 24)
	UiKit.release_statics()   # (the paper theme's size is made again at the phone's)
	_check(UiTheme.font(UiTheme.BODY) >= 24 and UiTheme.font(UiTheme.TITLE) > UiTheme.font(UiTheme.BODY),
		"a phone's text: body at the floor, titles over it (%d, %d)" % [UiTheme.font(UiTheme.BODY),
		UiTheme.font(UiTheme.TITLE)])
	await test_380_every_menu_reads_whole_on_every_screen()
	UiTheme.rescale()
	UiKit.release_statics()


## Settings' Text size (accessibility, 4 Dec): every text is drawn larger, and at the largest, on a phone's floor,
## every menu still reads whole.
func test_735_every_menu_reads_whole_at_the_largest_text() -> void:
	UiTheme.pretend(1.0, 24)
	UiTheme._text = 1.0
	var normal := UiTheme.font(UiTheme.BODY)
	UiTheme._text = UiTheme.text_factor_of("largest")
	UiKit.release_statics()
	_check(UiTheme.font(UiTheme.BODY) > normal and UiTheme.text_px("font_tool") >= roundi(24 * UiTheme._text),
		"the largest text is larger (%d against %d)" % [UiTheme.font(UiTheme.BODY), normal])
	await test_380_every_menu_reads_whole_on_every_screen()
	await test_584_the_hud_fits_every_screen_without_overlaps()
	UiTheme._text = 0.0
	UiTheme.rescale()
	UiKit.release_statics()



## The frame of what a building's next size adds shows only while its upgrade is open (owner, 16 Dec: "only when
## a building is being upgraded"; the rest of the time it is not drawn at all).
func test_841_a_buildings_next_size_shows_only_while_its_upgrade_is_open() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.open_showcase()
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var home := {}
	var other := {}
	for x: Dictionary in Game.objects:
		if not Game.is_building_item(str(x["id"])) or Game.under_construction(x) or x.get("broken", false):
			continue
		if home.is_empty() and Game.is_home(x) and Game.special_of(x) != "finds_home" \
				and Game.max_level(str(x["id"])) > 1 and Game.feeds.is_feedable(x):
			home = x
			home["level"] = 1   # (the showcase's homes are at full size: this one can grow again)
		elif other.is_empty():
			other = x
	_check(not home.is_empty() and not other.is_empty(), "a home that can grow, and another building")
	if home.is_empty() or other.is_empty():
		main.queue_free()
		return
	var states := Objects3D.new()
	var plan := func(o: Dictionary) -> bool: return bool(states.state_of(o).get(BuildingSpec.PLAN, false))
	_check(not plan.call(home) and not plan.call(other), "on the farm no building shows its next size")
	hud.show_building(int(home["uid"]))
	await _settle()
	_check(not plan.call(home), "nor while its sheet is on another page")
	var tabs: SheetTabs = hud.sheet.get("_tabs")
	tabs.pick((tabs.get("_keys") as Array).find("SHEET_TAB_GROW"))
	await _settle()
	_check(plan.call(home), "its upgrade open, the home shows its next size")
	_check(not plan.call(other), "and only that home")
	hud.sheet.close()
	for f in 30:
		await get_tree().process_frame
	_check(not plan.call(home), "the sheet closed, it is gone again")
	states.free()
	main.queue_free()


## The three time-savers on screen (owner's picks A, A, B of 22 Dec): the seed's tag only while something is ripe and
## clear of the buttons; the board's one button for two or more; the repair button only while something is worn, its
## card on the screen over it, closed by Back.
func test_858_the_time_savers_show_only_when_there_is_something_to_do() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.coins = 1000000
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	for i in Game.plots.size():   # (a new farm starts with a ripe row)
		if Game.field.phase(i) == GameState.Phase.RIPE:
			Game.plots[i] = {"state": "plowed"}
	hud.choose_seed("strawberries")
	_check(hud.find_child("DoesBoth", true, false) == null, "nothing ripe: no tag")
	var ripe := range(Game.plots.size()).filter(func(i: int) -> bool:
		return Game.on_farm(i) and not Game.is_occupied(i))[0] as int
	Game.plots[ripe] = {"state": "planted", "crop": "wheat",
		"planted_at": Game.now() - int(Game.crops["wheat"]["grow_seconds"])}
	Game.plot_updated(ripe)
	hud.choose_seed("strawberries")
	await get_tree().process_frame
	var tag := hud.tools.get("_both") as Control
	_check(tag != null, "something ripe: the seed says it does both")
	if tag != null:
		_check(hud.get_viewport().get_visible_rect().encloses(tag.get_global_rect()), "on the screen")
		for b: Control in [hud.tools.panel, hud.side.zoom]:
			_check(not tag.get_global_rect().intersects(b.get_global_rect()), "clear of %s" % b.name)
	Game.wear.worn.clear()
	hud.side.show_repair_count()
	_check(not hud.side.repair.visible, "nothing worn: no repair button")
	Game.open_showcase()
	await get_tree().process_frame
	hud.side.show_repair_count()
	var n := Game.wear.to_repair().size()
	_check(n > 0 and hud.side.repair.visible, "the showcase has worn things (%d)" % n)
	hud.show_repairs()
	await get_tree().process_frame
	await get_tree().process_frame
	var box: Control = hud.repairs.get("_box")
	_check(hud.repairs.is_open(), "its card opens")
	var view := hud.get_viewport().get_visible_rect()
	_check(view.encloses(box.get_global_rect()), "on the screen (%s)" % box.get_global_rect())
	_check(not box.get_global_rect().intersects(hud.side.zoom.get_global_rect()), "over its button, not on it")
	Game.daily.gift_waiting = false   # (today's gift would be claimed first, which takes its own time)
	for k in 300:   # (the showcase's own cards may stand over it: Back takes those first, one after another)
		if not hud.repairs.is_open():
			break
		hud.go_back()
		await get_tree().process_frame
	_check(not hud.repairs.is_open(), "Back closes it")
	hud.show_repairs()
	(hud.repairs.find_child("Go", true, false) as Button).pressed.emit()
	_check(Game.wear.to_repair().size() < n, "its button starts them")
	_check(not hud.repairs.is_open(), "and it closes")
	for k in Game.orders.slots.size():
		if not Game.orders.slots[k].has(OrderSystem.NEXT):
			Game.orders.slots[k]["on"] = false
			Game.orders.slots[k]["crate"] = {}
	hud.show_orders()
	await get_tree().process_frame
	var all := hud.book.find_child("All", true, false) as Button
	var waiting := Game.orders.to_start().size()
	_check(waiting < HudOrders.ALL_FROM or (all != null and all.text == tr("ORDERS_START_ALL") % waiting), "Start all")
	main.queue_free()
	await get_tree().process_frame
	Game.reset_game()


## A level-up over an open panel, and Back on it (25 Dec: closing it said no panel was open, and Back said "press
## again to leave" with the card still up: a second press quit the game).
func test_940_each_card_holds_the_farm_for_itself_and_back_closes_it() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.modal_open = false
	var hud := FarmHud.new()
	add_child(hud)
	await get_tree().process_frame
	hud.show_collections()
	Game.leveled_up.emit(5)
	_check(UiFx.is_open(hud.level_popup()), "the level-up is up, over the panel")
	_check(hud.go_back(), "Back is for the card")
	_check(not UiFx.is_open(hud.level_popup()), "which goes")
	_check(hud.book.is_open() and Game.modal_open, "the panel under it still holds the farm")
	_check(hud.go_back() and not Game.modal_open, "Back again closes the panel, and the farm is free")
	Game.leveled_up.emit(6)
	hud.close_panels()
	_check(Game.modal_open, "closing the panels leaves a card its hold")
	hud.go_back()
	_check(not Game.modal_open, "till it goes")
	hud.reveal(RevealCard.BOX, "A box", "A prize", "common")
	_check(hud.go_back() and Game.modal_open, "Back waits for a reveal to open")
	hud.get("_reveal").set("_open", true)
	_check(hud.go_back() and not Game.modal_open, "then lets it go")
	Game.leveled_up.emit(7)
	hud.free()
	_check(not Game.modal_open, "a card that goes with the interface lets the farm go")
