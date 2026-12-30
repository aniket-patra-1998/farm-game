class_name MarketStall
extends Control
## The Market (docs/MARKET.md; owner's picks, 2 Dec): one of the interface's boxes taking the screen, its name on a
## plate over the strip of sky (the awning and wood sign of 2 Dec gave way to it: the owner, 3 Dec); a front page
## of category tiles; a category page with a rail of sections, a row of tall
## cards to swipe and filters; a card's detail with Buy. Presentation only: what is for sale, its price, whether
## and why it can't be bought come from HudMarket (card_face, price_of, shelf_items, sections), BuildingSystem and
## Requirements, and buying is FarmHud.place_requested (a seed: FarmHud.choose_seed), as before.

const EDGE := 26.0          # px from the screen's sides to the box..
const TOP := 14.0           # ..and from its top and bottom
const INSIDE := Vector2(24.0, 16.0)   # from the box's frame to what it holds
const SKY_BELOW := 8.0      # the strip of sky reaches this far under the top row
const RAIL_W := 150.0       # the sections' rail
const CARD_GAP := 12.0
const CARDS_SEEN := 4.0     # cards across the row on a phone
const CARD_TALL := 1.45     # a card's height, of its width (at most the page's room)
const NAME_PX := 18
const PICTURE_LEAST := 0.3    # the least share of its size a card's picture keeps when the words need the room
const GROW_ICON := 1.3        # a card's time and earnings icons, of their words' size
const PRICE_PX := 18
const DIM := 0.4
const DETAIL_WORDS_HIGH := 0.5   # the detail card's words at most this share of the screen's height (title, Buy kept)
const STAGE_LIGHT := Color(1.0, 0.93, 0.7)
const LOCK_SHADE := Color(0.55, 0.55, 0.55, 0.85)
const SEEDS := "seed"       # not-ui (the seeds' page)
const GEMS := "gems"        # not-ui (the gem packs' page)
const LAND := "@land"       # not-ui (the land card among the buildings)
const PAGE_KEY := "@page:"   # not-ui (a front tile's key among the cards, for the guide's arrow)
const LAND_PICTURE := "ui:land"   # more land: the expansion's own icon (as on the farm's expand tag)
const BOX := "@box"         # not-ui (the Mystery Box among the decorations)
const COUNT_USEC := 1500           # a frame, for counting what can be bought
## The front page's tiles: [page, title key, picture (an item id, or "ui:<icon>")].
const PAGES := [[SEEDS, "SEED_LIST", "strawberries"], ["tree", "TREES", "apple_tree"], ["animal", "ANIMALS", "cow"],
	["building", "BUILDINGS", "chicken_coop"], ["decor", "DECORATIONS", "fountain"], ["vehicle", "VEHICLES", "tractor"],
	[HudMarket.LIMITED, "LIMITED", "galaxy_cow"], [GEMS, "GEM_SHOP", "ui:gem"]]

var hud: FarmHud
var page := ""              # "" the front page, else a page of PAGES
var section := ""           # the rail's pick ("" all)
var can_buy_only := false
var last_page := ""         # the page last looked at (the Market opens on it again)
var query := ""             # what the search field holds ("" not searching)
var field: LineEdit         # the search field (every page, the whole Market)
var _index: SearchIndex
var _cards := {}            # id -> its card on the page now (the guide's arrow points at it)
var _frame: Control
var _body: VBoxContainer
var _detail: Control
var _to_count: Array = []          # the front page's tiles still to count: [page, its ids, the label]
var _counted := 0                  # of the first of them, how many ids are done..
var _able := 0                     # ..and can be bought
var _could_buy := {}               # page -> how many could be bought when last counted


func _init(owner: FarmHud) -> void:
	hud = owner
	name = "MarketStall"   # not-ui
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	theme = UiKit.paper_theme()
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, DIM)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_frame = Panel.new()
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.paper(_frame, 0.0)
	SkyBand.add_to(_frame, UiKit.PAPER_RADIUS, _sky_depth)
	add_child(_frame)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", int(UiTheme.size("row_gap")))
	add_child(_body)
	resized.connect(_lay_out)


## Open as the interface goes (a test's, the game quitting): the farm is let go with it.
func _exit_tree() -> void:
	Game.cover(self, false)


func is_open() -> bool:
	return visible and UiFx.is_open(self)


## Opens on the front page (or on `to`: a page, an item or a kind, the page that sells it).
func open(to := "") -> void:
	section = ""
	can_buy_only = false
	page = page_of(to) if to != "" else last_page   # (Hay Day's shop: it opens where you left it; Back: the tiles)
	query = ""
	_close_detail()
	hud.close_panels()
	Game.cover(self, true)
	_lay_out()
	_fill()
	UiFx.open_with(self, UiFx.fade_look(self), true)
	if to != "" and page_of(to) != to:   # (asked for a thing, a goal's Go: its card scrolled to and lit)
		_spot_later(to)
	Feedback.moment("tap")


## Back: the detail card first, then a page back to the tiles, then the stall. Whether it was open.
func back() -> bool:
	if not is_open():
		return false
	if _detail != null:
		_close_detail()
	elif query != "":
		search("")
	elif page != "":
		page = ""
		section = ""
		_fill()
	else:
		close()
	return true


func close() -> void:
	if not visible:
		return
	Game.cover(self, false)
	UiFx.close(self)


## The page that sells `to`: a page's own key, a kind, or an item's kind (a limited thing: Limited).
func page_of(to: String) -> String:
	for p: Array in PAGES:
		if str(p[0]) == to:
			return to
	if to == "gem":
		return GEMS
	if Game.crops.has(to):
		return SEEDS
	if to == "bloom" or str(Game.item_data(to).get("kind", "")) == "bloom":
		return "tree"
	if hud.market.on_limited_shelf(to):
		return HudMarket.LIMITED
	var kind := str(Game.item_data(to).get("kind", to))
	if kind == "crafting":
		return "building"
	for p: Array in PAGES:
		if str(p[0]) == kind:
			return kind
	return ""


func _lay_out() -> void:
	var view := get_viewport_rect().size
	_frame.position = Vector2(EDGE, TOP)
	_frame.size = view - 2.0 * _frame.position
	_body.position = _frame.position + INSIDE
	_body.size = _frame.size - 2.0 * INSIDE


## Where the strip of sky ends, in the box: just under the top row (the name, the counters, the search).
func _sky_depth() -> float:
	var row := _body.get_child(0) as Control if _body != null and _body.get_child_count() > 0 else null
	var under := row.size.y if row != null else UiTheme.size("panel_button_height")
	return INSIDE.y + under + SKY_BELOW


func _fill() -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", int(UiTheme.size("row_gap")))
	var plate := UiKit.title_plate()
	var title := Label.new()
	title.text = UiTheme.tidy(tr("MARKET") if page == "" else tr(_title_of(page)))
	title.name = "MarketTitle"   # not-ui (a node's name)
	title.add_theme_font_size_override("font_size", UiTheme.font(UiTheme.TITLE))
	title.add_theme_color_override("font_color", UiTheme.color("ink"))
	title.add_theme_font_override("font", UiTheme.heavy())
	title.set_meta(&"title", true)
	plate.add_child(title)
	top.add_child(plate)
	top.resized.connect(func() -> void: (_frame.get_meta(SkyBand.META) as SkyBand).fit())
	if page != "":
		var back := UiKit.chip_button(tr("MARKET_BACK"), false)
		back.name = "MarketBack"   # not-ui (a node's name)
		back.pressed.connect(func() -> void:
			page = ""
			_fill())
		top.add_child(back)
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(fill)
	top.add_child(_meter("coin", UiTheme.number(Game.coins)))
	top.add_child(_meter("gem", UiTheme.number(Game.gems)))
	var fill2 := Control.new()
	fill2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(fill2)
	field = LineEdit.new()
	field.name = "MarketSearch"   # not-ui (a node's name)
	field.placeholder_text = tr("SEARCH_HINT")
	field.text = query
	field.clear_button_enabled = true
	field.custom_minimum_size = Vector2(RAIL_W * 1.6, UiTheme.size("panel_button_height"))
	var pill := StyleBoxFlat.new()   # (the paper pill of every search field: SearchBar)
	pill.bg_color = UiTheme.color("paper").lightened(0.4)
	pill.border_color = UiTheme.color("card_edge")
	pill.set_border_width_all(1)
	pill.set_corner_radius_all(int(UiTheme.size("panel_button_height")))
	pill.content_margin_left = UiTheme.size("panel_button_height") * 0.4
	for look in ["normal", "focus"]:
		field.add_theme_stylebox_override(look, pill)
	field.add_theme_font_size_override("font_size", BookPanel.font_px(UiTheme.BODY))
	field.add_theme_color_override("font_color", UiTheme.color("ink"))
	field.add_theme_color_override("font_placeholder_color", BookPanel.SOFT)
	field.text_changed.connect(search)
	top.add_child(field)
	var shut := UiKit.close_button()
	shut.pressed.connect(close)
	top.add_child(shut)
	_body.add_child(top)
	_cards = {}
	if page != GEMS:
		last_page = page
	if query != "":
		_results()
	elif page == "":
		_front()
	elif page == GEMS and not Game.purchases.open():   # (no store on this device: said plainly, not a bare line)
		var none := VBoxContainer.new()
		none.alignment = BoxContainer.ALIGNMENT_CENTER
		none.size_flags_vertical = Control.SIZE_EXPAND_FILL
		none.add_child(_stage("ui:gem", _body.size.y * 0.4, false))
		none.add_child(_words(tr("STORE_UNAVAILABLE"), UiTheme.HEADING, BookPanel.SOFT))
		_body.add_child(none)
	elif page == GEMS:
		var packs := VBoxContainer.new()
		hud.market.build_gems(packs)
		var scroll := ScrollContainer.new()
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		UiKit.keep_place(scroll, "market_gems")
		packs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(packs)
		_body.add_child(scroll)
	else:
		_category()


func _title_of(p: String) -> String:
	for row: Array in PAGES:
		if str(row[0]) == p:
			return str(row[1])
	return "MARKET"


func _meter(icon: String, words: String) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	h.add_child(UiIcon.make(icon, UiTheme.size("toggle_size") * 0.6))
	var amount := Label.new()   # (bold ink on a paper plate: read the same whatever the sky behind is doing)
	amount.text = UiTheme.tidy(words)
	amount.add_theme_font_override("font", UiTheme.bold())
	amount.add_theme_font_size_override("font_size", BookPanel.font_px(UiTheme.HEADING))
	amount.add_theme_color_override("font_color", UiTheme.color("ink"))
	h.add_child(amount)
	var plate := UiKit.title_plate()
	plate.add_child(h)
	return plate


# ---------------------------------------------------------------- search


## Searches the whole Market (every page, seeds too; one typo forgiven: SearchIndex), "" back to the page.
func search(words: String) -> void:
	var had_focus := field != null and field.has_focus()
	query = words.strip_edges()
	_close_detail()
	_fill()
	if had_focus:
		field.grab_focus()
		field.caret_column = field.text.length()


## What a search finds now.
func found() -> Array[String]:
	if _index == null:
		_index = SearchIndex.new(hud.market.all_for_sale(), func(id: String) -> Dictionary:
			return {"name": str(_data(id).get("name", id)), "more": ""})
	return _index.find(query) if query != "" else []


func _results() -> void:
	var ids := found()
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	UiKit.keep_place(scroll, "market_found:" + query)
	var cards := LateCards.new()
	cards.add_theme_constant_override("separation", int(CARD_GAP))
	scroll.add_child(cards)
	_body.add_child(scroll)
	var w := (_body.size.x - (CARDS_SEEN - 1.0) * CARD_GAP) / CARDS_SEEN
	for id: String in ids:
		_late_card(cards, id, Vector2(w, w * CARD_TALL))
	cards.begin(UiKit.kept_place("market_found:" + query).x, _body.size.x)
	if ids.is_empty():
		cards.add_child(_words(tr("SEARCH_NONE"), UiTheme.HEADING, BookPanel.SOFT))


## The card for `id` on the page now (the first card when `id` is ""), or the detail's Buy when a card is open,
## scrolled into view (the guide's arrow).
func card_of(id: String) -> Control:
	if _detail != null:
		return _detail.find_child("MarketBuy", true, false) as Control   # not-ui (a node name)
	var card: Control = (_cards.values()[0] if id == "" and not _cards.is_empty() else _cards.get(id)) as Control
	if card == null and id != "":   # (a kind or a pick, "starter_seeds": the first card it covers here)
		for k: String in _cards:
			if not k.begins_with(PAGE_KEY) and Game.goals.matches(id, k):
				card = _cards[k] as Control
				break
	if card == null and id != "" and query == "":   # (not on this page: its page's tile, or back to the tiles)
		var back := find_child("MarketBack", true, false) as Control   # not-ui (a node name)
		card = _cards.get(PAGE_KEY + page_of(id)) as Control if page == "" else back
	if card is Container:   # (a card's room in the row: the card itself, made now if it was not yet)
		var scroll := card.get_parent().get_parent() as ScrollContainer
		if scroll != null:
			UiKit.bring_into_view(scroll, card)
		return LateCards.card_in(card)
	return card


func _spot_later(id: String) -> void:
	await get_tree().process_frame   # (laid out first: the row knows where each card stands)
	if is_open():
		spotlight(id)


## Scrolls `id`'s card (or the first card a kind or pick covers) into view and lights it a moment: every "Go"
## lands on the thing itself, never on a shelf to search (owner, 2 Dec). Whether there was a card.
func spotlight(id: String) -> bool:
	return Spotlight.show(self, id, Game.goals.matches)


## What the stall shows now, in a word the guide compares (it points again when this changes).
func scene_word() -> String:
	return "%s|%s|%s|%s" % [is_open(), page, query, _detail != null]


# ---------------------------------------------------------------- the front page


func _front() -> void:
	_to_count.clear()
	_counted = 0
	_able = 0
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", int(CARD_GAP))
	grid.add_theme_constant_override("v_separation", int(CARD_GAP))
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var w := (_body.size.x - 3.0 * CARD_GAP) / 4.0
	var strip := VBoxContainer.new()   # (the "Saving for" strip under the tiles, measured first: its words
	hud.market.save_strip(strip)       #  grow with a phone's text)
	_body.add_child(strip)
	var f := UiTheme.bold()   # (its height from its lines: a wrapping label has no width to measure by yet)
	var strip_h: float = 0.0
	if strip.get_child_count() > 0:
		strip_h = f.get_height(UiTheme.font(UiTheme.HEADING)) + f.get_height(UiTheme.font(UiTheme.CAPTION)) \
			+ UiTheme.size("pip_h") * 2.0 + 3.0 * CARD_GAP
	var top_h: float = maxf(UiTheme.size("toggle_size"), field.get_combined_minimum_size().y)   # (the top row)
	var h := (_body.size.y - top_h - 2.0 * CARD_GAP - strip_h) / 2.0
	for row: Array in PAGES:
		var p := str(row[0])
		if p == HudMarket.LIMITED and ids_of(p).is_empty():
			continue
		grid.add_child(_tile(p, tr(str(row[1])), str(row[2]), Vector2(w, h)))
	_body.add_child(grid)
	_body.move_child(strip, -1)
	set_process(true)


## How many of each page can be bought is counted a few things a frame (every rule of several hundred things is asked:
## at once it stopped the game as the Market opened); till then a tile says what it said last time.
func _process(_delta: float) -> void:
	var began := Time.get_ticks_usec()
	while not _to_count.is_empty():
		var tile: Array = _to_count[0]
		var ids: Array = tile[1]
		if not is_instance_valid(tile[2]):
			_to_count.clear()
			break
		if _counted >= ids.size():
			_could_buy[tile[0]] = _able
			(tile[2] as Label).text = UiTheme.tidy(tr("MARKET_CAN_BUY") % _able)
			_to_count.pop_front()
			_counted = 0
			_able = 0
			continue
		if Time.get_ticks_usec() - began > COUNT_USEC:
			return
		_able += int(bool(_face(ids[_counted]).get("buyable", false)))
		_counted += 1
	set_process(false)


func _tile(p: String, title: String, picture: String, at: Vector2) -> Control:
	var b := _card_button(at, false, false)
	var col := _stack(b)
	var f := UiTheme.bold()   # (the picture takes what the title and its line leave: they grow on a phone)
	var words_h := f.get_height(UiTheme.font(UiTheme.TITLE)) + f.get_height(UiTheme.font(UiTheme.BODY))
	col.add_child(_stage(picture, clampf(at.y - words_h - 3.0 * CARD_GAP, at.y * 0.3, minf(at.x, at.y) * 0.56),
		false))
	var head := _words(title, UiTheme.TITLE, BookPanel.INK)   # (smaller until it fits its card: "Decorat…" on a phone)
	head.add_theme_font_size_override("font_size", CardFace.fitted_px(f, title, at.x - 2.0 * CARD_GAP,
		head.get_theme_font_size("font_size")))
	col.add_child(head)
	if p != GEMS:
		var ids := ids_of(p)
		var told := _words(tr("MARKET_CAN_BUY") % int(_could_buy[p]) if _could_buy.has(p) else " ", UiTheme.BODY,
			BookPanel.SOFT)
		col.add_child(told)
		_to_count.append([p, ids, told])
		var fresh := ids.filter(func(id: String) -> bool:
			return int(_data(id).get("unlock_level", 0)) == Game.level()).size()
		if fresh > 0:
			_badge(b, str(fresh))
	else:
		col.add_child(_words(tr("MARKET_GEMS_LINE"), UiTheme.BODY, BookPanel.SOFT))
	b.pressed.connect(func() -> void:
		page = p
		section = ""
		_fill())
	_cards[PAGE_KEY + p] = b
	return b


# ---------------------------------------------------------------- a category


## What a page sells, in order: its shelf, a section's part of it (the rail), the land and box cards first.
func ids_of(p: String) -> Array[String]:
	var out: Array[String] = []
	match p:
		SEEDS:
			out = hud.seeds.gifts()   # (seeds a goal gave, Starter Seeds, first while any are held)
			for id in hud.seeds.shelf():
				if not out.has(id):
					out.append(id)
		"building":
			out.append(LAND)
			for s: Array in HudMarket.BUILDING_TABS:
				out.append_array(hud.market.building_section(str(s[0])))
		"decor":
			out.append(BOX)
			out.append_array(hud.market.shelf_items("decor"))
		"tree":   # (the trees and the blooms: what grows and is picked, the Farming tab's two shelves)
			out = hud.market.shelf_items("tree") + hud.market.shelf_items("bloom")
		_:
			out = hud.market.shelf_items(p)
	return out


## The rail's sections of a page: [key, words]; the first is All.
func sections_of(p: String) -> Array:
	var out: Array = [["", tr("MARKET_ALL")]]
	match p:
		"building":
			for s: Array in HudMarket.BUILDING_TABS:
				if not hud.market.building_section(str(s[0])).is_empty():
					out.append([str(s[0]), tr(str(s[1]))])
		"animal", "tree", "decor", HudMarket.LIMITED:
			var seen := {}
			for id: String in ids_of(p):
				var fam := str(_data(id).get("family", ""))
				if fam != "" and not seen.has(fam):
					seen[fam] = true
					out.append([fam, UiTheme.tidy(fam.capitalize())])
	return out if out.size() > 2 else [out[0]]


func _in_section(id: String) -> bool:
	if section == "":
		return true
	if page == "building":
		return hud.market.building_section(section).has(id)
	return str(_data(id).get("family", "")) == section


func _category() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(CARD_GAP))
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(row)
	var parts := sections_of(page)
	if parts.size() > 1:   # (made only when shown: a scroll box made and never added outlives the game, 2 Dec)
		var rail_scroll := ScrollContainer.new()
		rail_scroll.custom_minimum_size.x = RAIL_W
		rail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		UiKit.keep_place(rail_scroll, "market_rail:" + page)
		var rail := VBoxContainer.new()
		rail.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
		rail_scroll.add_child(rail)
		row.add_child(rail_scroll)
		for s: Array in parts:
			var key := str(s[0])
			var chip := UiKit.chip_button(str(s[1]), key == section)
			chip.custom_minimum_size.x = RAIL_W - 8.0
			chip.pressed.connect(func() -> void:
				section = key
				_fill())
			rail.add_child(chip)
	var cards_w := _body.size.x - (RAIL_W + CARD_GAP if parts.size() > 1 else 0.0)
	var card_w := (cards_w - (CARDS_SEEN - 1.0) * CARD_GAP) / CARDS_SEEN
	var card := Vector2(card_w, minf(_body.size.y - UiTheme.size("toggle_size") * 2.0 - 3.0 * UiTheme.size("row_gap"),
		card_w * CARD_TALL))
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var place := "market_cards:%s:%s:%s" % [page, section, can_buy_only]   # not-ui
	UiKit.keep_place(scroll, place)
	var cards := LateCards.new()
	cards.add_theme_constant_override("separation", int(CARD_GAP))
	scroll.add_child(cards)
	row.add_child(scroll)
	var shown := 0
	for id: String in ids_of(page):
		if (id == LAND or id == BOX) and section != "":
			continue
		if id != LAND and id != BOX and (not _in_section(id) or (can_buy_only and not bool(_face(id).get("buyable",
				false)))):
			continue
		_late_card(cards, id, card)
		shown += 1
	cards.begin(UiKit.kept_place(place).x, _body.size.x)
	if shown == 0:
		cards.add_child(_words(tr("MARKET_NONE_HERE"), UiTheme.HEADING, BookPanel.SOFT))
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", int(UiTheme.size("row_gap")))
	var only := UiKit.chip_button(tr("MARKET_CAN_BUY_NOW"), can_buy_only)
	only.pressed.connect(func() -> void:
		can_buy_only = not can_buy_only
		_fill())
	foot.add_child(only)
	foot.add_child(_words(tr("MARKET_SWIPE"), UiTheme.BODY, BookPanel.SOFT))
	_body.add_child(foot)


## A card's room in the row `cards`; the card is made when it comes into view (LateCards).
func _late_card(cards: LateCards, id: String, at: Vector2) -> void:
	_cards[id] = cards.add(at, _tall_card.bind(id, at))
	Spotlight.tag(_cards[id], id)


func _data(id: String) -> Dictionary:
	return Game.crops[id] if Game.crops.has(id) else Game.item_data(id)


## A card's face, from the shelves' own rules (HudMarket.card_face; a seed: HudSeeds.seed_face).
func _face(id: String) -> Dictionary:
	if id == LAND or id == BOX:
		return {"buyable": true}
	return hud.seeds.seed_face(id) if Game.crops.has(id) else hud.market.card_face(id)


## A card: its name, its picture, its line (a crop's time and earnings, "4h · earns 35": a tester, 8 Dec, and
## again 14 Dec, when the big cards had dropped it), its price.
func _tall_card(id: String, at: Vector2) -> Control:
	var special := id == LAND or id == BOX
	var face := _face(id)
	var locked := bool(face.get("locked", false))
	var buyable := bool(face.get("buyable", false))
	var b := _card_button(at, buyable and not special and not locked, locked)
	var col := _stack(b)
	var name := tr("MORE_LAND") if id == LAND else (tr("MYSTERY_BOX") if id == BOX else str(face.get("name", "")))
	col.add_child(_words(name, NAME_PX, BookPanel.INK))
	var line := str(face.get("line", ""))   # (what a thing needs first)
	if Game.crops.has(id):
		col.add_child(_grows(id))
		if Game.off_season(id):   # (its own line: on the row it ran past the card, a tester, 14 Dec)
			var off_px := BookPanel.font_px(UiTheme.CAPTION)
			col.add_child(_words(UiTheme.tidy(tr("CARD_OFF_SEASON")), off_px, BookPanel.SOFT))
	elif not special and line != "":
		col.add_child(_words(UiTheme.tidy(line), BookPanel.font_px(UiTheme.CAPTION), BookPanel.SOFT))
	var badge: Array = face.get("badge", [])
	if not special and not badge.is_empty():
		col.add_child(_price(badge, locked))
	elif id == LAND:
		var step := Game.land.next_expansion()
		col.add_child(_price(["coin", UiTheme.number(int(step.get("coins", 0)))] if not step.is_empty()
			else ["", tr("MARKET_LAND_FULL")], step.is_empty()))
	var picture := LAND_PICTURE if id == LAND else ("ui:gift" if id == BOX else id)
	col.add_child(_fitted(_stage(picture, minf(at.x * 0.86, at.y * 0.5), locked)))
	col.move_child(col.get_child(-1), 1)
	if not special and int(_data(id).get("unlock_level", 0)) == Game.level() and not locked:
		_badge(b, "!")
	b.pressed.connect(func() -> void:
		if Game.crops.has(id) and bool(_face(id).get("buyable", false)):
			_buy(id)   # (a seed: one tap and it is in hand, FarmVille's way; a locked one still says why)
		else:
			show_detail(id))
	return b


## A crop's time and earnings as icons, as the price under it: [clock] 1h  [coin] +35 (the owner, 14 Dec: "we
## had a timer icon"); the earnings are the season's (off-season: its own line under this).
func _grows(id: String) -> Control:
	var crop: Dictionary = Game.crops[id]
	var px := BookPanel.font_px(UiTheme.CAPTION)
	var row := HFlowContainer.new()   # (a narrow card puts the earnings under the time, never past its edge)
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("h_separation", int(UiTheme.size("hud_gap") * 2.0))
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_icon_words("clock", FarmGrid.format_duration(int(crop["grow_seconds"])), px))
	row.add_child(_icon_words("coin", "+" + UiTheme.number(Game.field.sells_for(id, Game.off_season(id))), px))
	return row


## An icon and its words, kept together on one line.
func _icon_words(icon: String, text: String, px: int) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(UiIcon.make(icon, px * GROW_ICON))
	h.add_child(_one_line(text, px))
	return h


## Words that keep their one line (a narrow card on a small phone squeezed them into a cut column, test 775).
func _one_line(text: String, px: int) -> Label:
	var l := _words(UiTheme.tidy(text), px, BookPanel.SOFT)
	l.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING   # (its whole width asked for: never trimmed to "…")
	return l


func _price(badge: Array, locked: bool) -> Control:
	var pill := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiTheme.color("tile_locked") if locked else Color(UiTheme.color("cream"), 1.0)
	sb.border_color = UiTheme.color("card_edge")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(int(UiTheme.size("button_radius")) + 8)
	sb.set_content_margin_all(5)
	pill.add_theme_stylebox_override("panel", sb)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	if str(badge[0]) != "":
		h.add_child(UiIcon.make(str(badge[0]), PRICE_PX * 1.3))
	var short := badge.size() > 2 and bool(badge[2])
	var amount := BookPanel.text(UiTheme.tidy(str(badge[1])), PRICE_PX,
		UiTheme.color("price_short") if short else BookPanel.INK)
	amount.autowrap_mode = TextServer.AUTOWRAP_OFF   # (a price keeps its line, never cut)
	amount.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(amount)
	pill.add_child(h)
	return pill


# ---------------------------------------------------------------- the detail card


## All about `id` over the page: its picture, what it gives, its needs, why not now, and Buy.
func show_detail(id: String) -> void:
	Feedback.moment("tap")
	if _detail != null:
		_detail.queue_free()
	_detail = ColorRect.new()
	(_detail as ColorRect).color = Color(0, 0, 0, DIM)
	_detail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_detail.mouse_filter = Control.MOUSE_FILTER_STOP
	(_detail as ColorRect).gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			_close_detail())
	add_child(_detail)
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail.add_child(middle)
	var card := PanelContainer.new()
	UiKit.paper(card, 22)
	middle.add_child(card)
	var d: Dictionary
	if id == LAND:
		d = hud.market.land_detail()
	elif id == BOX:
		d = hud.market.box_detail()
	else:
		d = _item_detail(id)
	_detail_layout(card, d)
	UiFx.open(_detail, card, null, true)


## A Market item's detail, as the one layout draws it (`_detail_layout`).
func _item_detail(id: String) -> Dictionary:
	var it := _data(id)
	var face := _face(id)
	var about: String = hud.market.detail_of(id, it) if not Game.crops.has(id) else str(face.get("long", ""))
	var extra: Array[Control] = []
	if MasteryStars.values(id).size() > 0:
		extra.append(MasteryStars.of(id))
	var buy := UiKit.primary(hud.panel_button(_buy_words(id, face)))
	buy.name = "MarketBuy"   # not-ui (a node's name)
	buy.disabled = not bool(face.get("buyable", false))
	GemAsk.on_press(buy, func() -> void: _buy(id),   # (a building priced in gems asks first: docs/QOL.md)
		func() -> int: return int(Game.buildings.price_of(id).get("gems", 0)) if not Game.crops.has(id) else 0)
	var buttons: Array[Control] = [buy]
	var price := int(Game.buildings.price_of(id).get("coins", 0)) if not Game.crops.has(id) else 0
	var offer := Game.offers.coins_offer(price - Game.coins) if price > Game.coins and not bool(face.get("locked",
		false)) else 0
	if offer > 0:   # (short of coins: an ad for what is missing, as the shelf offered)
		var watch := UiKit.ad_mark(hud.panel_button(tr("AD_FOR_COINS") % UiTheme.number(offer)))
		watch.name = "WatchForCoins"   # not-ui (a node's name)
		watch.pressed.connect(func() -> void:
			Game.offers.watch_coins(offer)
			_close_detail())
		buttons.append(watch)
	return {"picture": id, "locked": bool(face.get("locked", false)), "title": str(it.get("name", id)),
		"about": [about] if about != "" else [], "extra": extra, "needs": Requirements.list(Game, id),
		"why": str(face.get("why", "")), "buttons": buttons}


## The one layout of every Market detail (an item, the land, the Mystery Box: the land's had a body of its own,
## words in a box with no picture, and broke the interface's rules, the owner, 14 Dec): its picture on the left;
## its title, its facts (one a line), anything extra, its needs ticked with Go where to get each, why it can't be
## had now, and its buttons on the right. `d`: {picture, locked, title, about: [String], extra: [Control],
## needs: [{text, ok, what}], why, buttons: [Control]}.
func _detail_layout(card: PanelContainer, d: Dictionary) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(UiTheme.size("section_gap")))
	card.add_child(row)
	row.add_child(_stage(str(d["picture"]), minf(size.y * 0.42, 230.0), bool(d.get("locked", false))))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	col.custom_minimum_size.x = minf(size.x * 0.36, 420.0)
	row.add_child(col)
	col.add_child(_words(str(d["title"]), UiTheme.TITLE, BookPanel.INK, false))
	var words := _words_box(col)   # (what it is, its needs, why not: scrolls when taller than the screen allows)
	for line: String in d.get("about", []):
		var a := BookPanel.text(UiTheme.tidy(line), UiTheme.HEADING, BookPanel.SOFT)
		a.custom_minimum_size.x = col.custom_minimum_size.x
		words.add_child(a)
	for c: Control in d.get("extra", []):
		words.add_child(c)
	for n: Dictionary in d.get("needs", []):   # (each need, ticked when met, with Go: where to get it)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
		var done: bool = n["ok"]
		var w := BookPanel.text(tr("CHECK_DONE" if done else "CHECK_TODO") % n["text"], UiTheme.HEADING,
			UiTheme.color("done") if done else BookPanel.INK)
		w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(w)
		var what := str(n.get("what", ""))
		if not done and what != "" and (Game.name_of(what) != "" or Game.crops.has(what)):
			var go := UiKit.quiet_button(tr("GOAL_GO"), BookPanel.font_px(UiTheme.BODY))
			go.pressed.connect(func() -> void: hud.get_thing(what))
			line.add_child(go)
		words.add_child(line)
	var why := str(d.get("why", ""))
	if why != "":   # (why it can't be had now, under the rest and over its greyed button: docs/UI.md)
		var w := BookPanel.text(UiTheme.tidy(why), UiTheme.HEADING, UiTheme.color("price_short"))
		w.custom_minimum_size.x = col.custom_minimum_size.x
		words.add_child(w)
	var buttons := HFlowContainer.new()   # (two that don't fit side by side go one under the other)
	buttons.add_theme_constant_override("h_separation", int(UiTheme.size("row_gap")))
	buttons.add_theme_constant_override("v_separation", int(UiTheme.size("row_gap")))
	for b: Control in d.get("buttons", []):
		buttons.add_child(b)
	col.add_child(buttons)


## The detail card's words, in a scroll as tall as they are up to what the screen leaves (the title and the Buy
## button always show: a building's long line once pushed Buy off a phone's screen, 6 Dec).
func _words_box(col: VBoxContainer) -> VBoxContainer:
	var scroll := ScrollContainer.new()   # (not kept: a new thing's words start at their top)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	col.add_child(scroll)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(words)
	var fit := func() -> void:
		scroll.custom_minimum_size.y = minf(words.get_combined_minimum_size().y, size.y * DETAIL_WORDS_HIGH)
	words.minimum_size_changed.connect(fit)
	fit.call_deferred()
	return words


func _buy_words(id: String, face: Dictionary) -> String:
	if Game.crops.has(id):
		return tr("MARKET_PLANT")
	var badge: Array = face.get("badge", [])
	return tr("MARKET_BUY") % str(badge[1]) if badge.size() > 1 and str(badge[0]) != "lock" else tr("MARKET_BUY_PLAIN")


## Buys through the one path there is: a seed goes in hand to plant; anything else into placing (FarmHud).
func _buy(id: String) -> void:
	if not bool(_face(id).get("buyable", false)):
		return   # (asked again at the tap: nothing bought that can't be)
	_close_detail()
	close()
	if Game.crops.has(id):
		hud.choose_seed(id)
	else:
		hud.place_requested.emit(id)


func _close_detail() -> void:
	if _detail != null:
		var d := _detail
		_detail = null
		UiFx.close(d, func() -> void: d.queue_free())


# ---------------------------------------------------------------- pieces


func _card_button(at: Vector2, ready: bool, locked: bool) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = at
	var box := UiKit.card_box("tile_locked" if locked else "card_face")
	if ready:
		box.border_color = UiTheme.color("accent")
		box.set_border_width_all(3)
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, box)
	UiFx.press_bounce(b)
	return b


func _stack(b: Button) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.offset_left = 8
	col.offset_right = -8
	col.offset_top = 8
	col.offset_bottom = -8
	b.add_child(col)
	return col


## A picture on a softly lit stage (the item drawn; a lock over it when locked).
## A picture that takes the room its card's words leave, never more than its own size: larger text on a phone,
## an off-season line, the earnings under the time, and the words once ran off the card's foot (14 Dec).
func _fitted(stage: Control) -> Control:
	var holder := Control.new()
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	holder.custom_minimum_size.y = stage.custom_minimum_size.y * PICTURE_LEAST
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var side := stage.custom_minimum_size.x
	stage.size = Vector2.ONE * side
	holder.add_child(stage)
	holder.resized.connect(func() -> void:
		var s := clampf(minf(holder.size.x, holder.size.y) / side, 0.0, 1.0)
		stage.scale = Vector2.ONE * s
		stage.position = (holder.size - Vector2.ONE * side * s) / 2.0)
	return holder


func _stage(picture: String, side: float, locked: bool) -> Control:
	var stage := Control.new()
	stage.custom_minimum_size = Vector2.ONE * side
	stage.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.draw.connect(func() -> void:
		for k in 6:
			stage.draw_circle(stage.size / 2.0, side * (0.48 - k * 0.06), Color(STAGE_LIGHT, 0.06 if locked else 0.18)))
	var pic: Control
	if picture.begins_with(ItemIcons.UI):   # (an interface icon, drawn: the gems, the Mystery Box's gift)
		pic = UiIcon.make(picture.trim_prefix(ItemIcons.UI), side * 0.78)
		pic.position = Vector2.ONE * side * 0.11
	else:
		var tex := TextureRect.new()
		tex.texture = ItemIcons.of(picture)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pic = tex
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if locked:
		pic.modulate = LOCK_SHADE
	stage.add_child(pic)
	if locked:
		var lock := UiIcon.make("lock", side * 0.24)
		lock.position = Vector2(side * 0.72, side * 0.72)
		stage.add_child(lock)
	return stage


func _words(text: String, px: int, colour: Color, centred := true) -> Label:
	var l := BookPanel.text(UiTheme.tidy(text), px, colour)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if centred:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _badge(on: Control, words: String) -> void:
	var l := Label.new()
	l.text = words
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiTheme.color("badge")
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 7
	sb.content_margin_right = 7
	l.add_theme_stylebox_override("normal", sb)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_font_size_override("font_size", UiTheme.text_px("font_badge"))
	l.position = Vector2(-8, -10)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	on.add_child(l)
