class_name HudBooks
extends RefCounted
## The Collections and Ribbons books.
## Moved out of FarmHud: builds its content into the book panel; shared helpers (buttons, messages) are on `hud`.

const RARITY_KEYS := {"common": "RARITY_COMMON", "uncommon": "RARITY_UNCOMMON", "rare": "RARITY_RARE"}

const SETS_ACROSS := 2          # sets side by side..
const SET_WIDE := 6.4           # ..each at least this wide, in count tiles
const ITEM := 0.86              # a set's item on its card, of a count tile..
const ITEM_IN := 0.72           # ..and its picture, of that
const MISSING := Color(0.55, 0.52, 0.48, 0.32)   # an item not found yet: its shape, pale
const RIBBONS_ACROSS := 5       # ribbons side by side..
const RIBBON_WIDE := 2.5        # ..each at least this wide, in count tiles..
const MEDAL := 1.3              # ..and its medal's size
const NOT_WON := 0.45           # the medal of a tier still to win: this strong
const SHOWS := ["SETS_ALL", "SETS_READY", "SETS_NEAR"]   # which sets are shown: all, those to trade in, those near it
const NEAR := 4                 # items held that make a set nearly whole
const FINDS := "finds:"   # not-ui (a card id: a family of finds, not a collection)

var hud: FarmHud
var _shows := 0   # of SHOWS


func _init(owner: FarmHud) -> void:
	hud = owner


## Collections: a card for each set with its items on it (what is missing as a pale shape), how many are held, and its
## prize; Trade once it can be traded in. A tap opens the set (`build_collection`). The header picks which are shown.
func build_collections(content: VBoxContainer) -> void:
	content.add_child(BookPanel.info(
		tr("ITEMS_TURN_UP_WHILE_YOU_FARM"), tr("ITEMS_TURN_UP_WHILE_YOU_FARM_INFO"), UiTheme.BODY, BookPanel.SOFT))
	var none := BookPanel.text(tr("SETS_NONE"), UiTheme.HEADING, BookPanel.SOFT)
	content.add_child(none)
	var list := CardList.tiles(_sets(), func() -> Control: return PageKit.card(),
		func(card: Control, coll_id: String) -> void: CardList.refill(card, _set_card(coll_id)),
		SETS_ACROSS, UiTheme.size("count_tile") * SET_WIDE)
	list.search_menu = "collections"
	list.search_words = func(coll_id: String) -> Dictionary: return {"name": str(set_face(coll_id)["name"]), "more": ""}
	content.add_child(list)
	var update := func() -> void:
		hud.book.set_head(_show_chips(), BoxContainer.ALIGNMENT_BEGIN)
		list.set_ids(_sets())
		none.visible = list.ids.is_empty()
		list.refresh()
	update.call()
	BookPanel.set_live(content, update)


## The sets shown now, by the header's choice.
func _sets() -> Array[String]:
	var ids: Array[String] = []
	if _shows == 0:
		for family: String in Game.finds.families:   # (what was found and has a home: shown here too, owner, 28 Nov)
			if Game.finds.in_book(family) and Game.finds.total(family) > 0:
				ids.append(FINDS + family)
	for coll in Game.collectibles.collections:
		if _shows == 0 or (_shows == 1 and Game.collectibles.can_trade_in(coll)) or (_shows == 2 and _held(coll) >= NEAR):
			ids.append(str(coll["id"]))
	return ids


func _show_chips() -> Array:
	var chips: Array = []
	for k in SHOWS.size():
		var chip := UiKit.chip_button(tr(SHOWS[k]), k == _shows)
		chip.pressed.connect(func() -> void:
			_shows = k
			hud.book.refresh())
		chips.append(chip)
	return chips


## How many of a set's items are held.
static func _held(coll: Dictionary) -> int:
	return (coll["items"] as Array).filter(func(item: Dictionary) -> bool:
		return int(Game.collectibles.owned.get(item["id"], 0)) > 0).size()


## Opens a set, or a family of finds.
func _open_set(coll_id: String) -> void:
	if coll_id.begins_with(FINDS):
		var family := coll_id.trim_prefix(FINDS)
		hud.book.open_panel(str(Game.finds.families[family]["name"]), func(c: VBoxContainer) -> void:
			build_finds(c, family))
		return
	hud.book.open_panel(str(_set_of(coll_id)["name"]), func(c: VBoxContainer) -> void: build_collection(c, coll_id))


## What a set's card holds: its name, how many are held (or Trade), its items and its prize.
func _set_card(coll_id: String) -> Control:
	var whole := MarginContainer.new()
	var touch := Button.new()   # (the whole card is its button; Trade stands on it)
	touch.flat = true
	touch.focus_mode = Control.FOCUS_NONE
	touch.mouse_filter = Control.MOUSE_FILTER_PASS
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		touch.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	touch.pressed.connect(func() -> void: _open_set(coll_id))
	whole.add_child(touch)
	var face := set_face(coll_id)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	whole.add_child(col)
	var coll := _set_of(coll_id)
	var ready := not coll.is_empty() and Game.collectibles.can_trade_in(coll)
	var head: Array = [PageKit.line(str(face["name"]), UiTheme.HEADING, BookPanel.INK, true)]
	if ready:
		var trade := UiKit.primary(hud.panel_button(tr("TRADE_IN")), true)
		trade.name = "Trade_" + coll_id   # not-ui (a node's name)
		trade.pressed.connect(func() -> void:
			Game.collectibles.trade_in(coll_id)
			hud.book.refresh())
		head.append(trade)
	else:
		head.append(PageKit.line(tr("PAGE_OF") % Array((face["ring"][1] as String).split("/")), UiTheme.BODY, BookPanel.SOFT))
	var top := PageKit.row(head)
	top.custom_minimum_size.y = UiTheme.size("panel_button_height")   # (a card with Trade is no taller than one without)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(top)
	var items := PageKit.row(_find_tiles(coll_id) if coll.is_empty() else _item_tiles(coll))
	items.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var room := Control.new()
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	items.add_child(room)
	if not coll.is_empty():
		items.add_child(_prize_of(coll))
	col.add_child(items)
	return whole


## A set's items on their tiles (uncommon and rare ones on their own colours), with how many are held.
func _item_tiles(coll: Dictionary) -> Array:
	var out: Array = []
	for item: Dictionary in coll["items"]:
		var rarity := str(item.get("rarity", "common"))
		out.append(_small_tile(ThingIcon.of(item.get("look", []), UiTheme.size("count_tile") * ITEM * ITEM_IN),
			int(Game.collectibles.owned.get(item["id"], 0)), str(item["name"]),
			"count_tile" if rarity == "common" else "count_tile_" + rarity))
	return out


## The kinds of a family of finds, the same way.
func _find_tiles(coll_id: String) -> Array:
	var out: Array = []
	for kind: Dictionary in Game.finds.families[coll_id.trim_prefix(FINDS)].get("kinds", []):
		var id := str(kind["id"])
		out.append(_small_tile(PageKit.picture(ItemIcons.of(id), UiTheme.size("count_tile") * ITEM * ITEM_IN),
			Game.finds.count(id), str(kind.get("name", Game.name_of(id))), "count_tile"))
	return out


func _small_tile(picture: Control, held: int, name: String, face: String) -> Control:
	var side := UiTheme.size("count_tile") * ITEM
	var tile := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = UiTheme.color(face)
	box.set_corner_radius_all(int(UiTheme.size("panel_radius")))
	tile.add_theme_stylebox_override("panel", box)
	tile.custom_minimum_size = Vector2.ONE * side
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.tooltip_text = name
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if held <= 0:
		picture.modulate = MISSING
	tile.add_child(picture)
	if held > 1:
		tile.add_child(PageKit.corner_count(held))
	return tile


## What trading the set in gives next.
func _prize_of(coll: Dictionary) -> Control:
	var prize: Array = Game.collectibles.coll_reward(coll)["prize"]
	var px := UiTheme.size("count_tile") * ITEM
	var picture: Control
	if str(prize[0]) == "item" and not Game.item_data(str(prize[1])).is_empty():   # not-ui
		picture = PageKit.picture(ItemIcons.of(str(prize[1])), px)
	else:
		picture = UiIcon.make("gift", px)
	picture.tooltip_text = prize_text(prize)
	return picture


## One set's card face: a ring (items held of the set's items) with the count in it, its name, and Ready once it
## can be traded in.
func set_face(coll_id: String) -> Dictionary:
	if coll_id.begins_with(FINDS):   # (a family of finds: kinds found of its kinds, and how many in all)
		var family := coll_id.trim_prefix(FINDS)
		var kinds := (Game.finds.families[family].get("kinds", []) as Array).size()
		var distinct := Game.finds.distinct(family)
		var first_kind: Array = Game.finds.families[family].get("kinds", [])
		return {
			"name": str(Game.finds.families[family]["name"]),
			"ring": [float(distinct) / maxf(kinds, 1.0), "%d/%d" % [distinct, kinds]],   # not-ui
			"ring_picture": ItemIcons.of(str(first_kind[0])) if not first_kind.is_empty() else null,
			"count": "%d/%d" % [distinct, kinds],   # not-ui
			"line": tr("FINDS_FOUND_IN_ALL") % Game.finds.total(family),
		}
	var coll := _set_of(coll_id)
	var items: Array = coll["items"]
	var held := 0
	for item: Dictionary in items:
		held += 1 if int(Game.collectibles.owned.get(item["id"], 0)) > 0 else 0
	return {
		"name": str(coll["name"]),
		"ring": [float(held) / maxf(items.size(), 1.0), "%d/%d" % [held, items.size()]],   # not-ui
		"ring_picture": _set_picture(coll),
		"count": "%d/%d" % [held, items.size()],   # not-ui
		"line": tr("SLOT_READY") if Game.collectibles.can_trade_in(coll) else "",
		"line_colour": BookPanel.GOOD,
	}


## A set's picture in its ring: the first crop it is found on, else the first thing it pays (orchard, barnyard).
static func _set_picture(coll: Dictionary) -> Texture2D:
	var crops: Array = coll.get("crops", [])
	if not crops.is_empty():
		return ItemIcons.of(str(crops[0]))
	for prize: Array in coll.get("rewards", []):
		if str(prize[0]) == "item" and not Game.item_data(str(prize[1])).is_empty():   # not-ui
			return ItemIcons.of(str(prize[1]))
	return null


## A family of finds opened from Collections: its card, and where they live (or wait).
func build_finds(content: VBoxContainer, family: String) -> void:
	var home := Game.finds.home_of(family)
	content.add_child(HudBuildings.finds_card(family, str(Game.finds.families[family]["name"])))
	if home != "":
		content.add_child(BookPanel.text(tr("FINDS_LIVE_IN") % [Game.item_data(home)["name"],
			int(Game.item_data(home).get("unlock_level", 1))], UiTheme.BODY, BookPanel.SOFT))


func _set_of(coll_id: String) -> Dictionary:
	for coll in Game.collectibles.collections:
		if str(coll["id"]) == coll_id:
			return coll
	return {}


## One set opened: its items with how many you hold of how many a trade needs, Trade in once it can be, and its
## prize; a Back to the grid.
func build_collection(content: VBoxContainer, coll_id: String) -> void:
	var back := hud.panel_button(tr("BACK"))
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(hud.show_collections)
	content.add_child(back)
	for coll in Game.collectibles.collections:
		if str(coll["id"]) != coll_id:
			continue
		var inner := BookPanel.card()
		inner.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))

		var head := HBoxContainer.new()   # (the set's name is the panel's title)
		head.alignment = BoxContainer.ALIGNMENT_END
		var trade := Button.new()
		trade.text = tr("TRADE_IN")
		trade.custom_minimum_size = Vector2(UiTheme.size("trade_button_width"), UiTheme.size("panel_button_height"))
		trade.focus_mode = Control.FOCUS_NONE
		trade.visible = Game.collectibles.can_trade_in(coll)   # (there only when a set is complete)
		trade.pressed.connect(func() -> void: Game.collectibles.trade_in(coll_id))
		head.add_child(trade)
		inner.add_child(head)

		# Each item as its picture with how many you have of how many the next trade needs (red while short), its
		# name under it; uncommon and rare ones on their own tile colours.
		var items := HFlowContainer.new()
		items.add_theme_constant_override("h_separation", int(UiTheme.size("hud_gap") * 0.5))
		items.add_theme_constant_override("v_separation", int(UiTheme.size("hud_gap") * 0.5))
		var need := Game.collectibles.coll_need(coll)
		for item: Dictionary in coll["items"]:
			var count := int(Game.collectibles.owned.get(item["id"], 0))
			var wanted := int(need[item["id"]])
			var rarity := str(item.get("rarity", "common"))
			var pic := ThingIcon.of(item.get("look", []), UiTheme.size("count_tile"))
			pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			var tile := UiKit.count_tile(pic, "%d/%d" % [count, wanted], str(item["name"]), count < wanted,
				"count_tile" if rarity == "common" else "count_tile_" + rarity)
			tile.tooltip_text = "%s (%s)" % [item["name"], tr(RARITY_KEYS.get(rarity, "RARITY_COMMON"))]
			items.add_child(tile)
		inner.add_child(items)

		var reward := Game.collectibles.coll_reward(coll)
		inner.add_child(
			BookPanel.text(
				tr("LEVEL_REWARD_COINS_XP_AND") % [
					Game.collectibles.coll_level(coll) + 1,
					int(reward["coins"]),
					int(reward["xp"]),
					prize_text(reward["prize"])
				],
				UiTheme.HEADING
			)
		)
		content.add_child(BookPanel.card_frame(inner))


## A prize ([kind, amount or item]) in words, for reward lines (the same words as winning it).
func prize_text(prize: Array) -> String:
	return MysterySystem.prize_words(prize)


## Each ribbon as one card: the medal of the tier being worked toward (or the last one won), its name, what it is for
## and a bar to the next tier. In the header, how many are won of each tier: the medal's colour is the tier.
func build_ribbons(content: VBoxContainer) -> void:
	var ids: Array[String] = []
	for r in Game.ribbons.ribbon_data.get("ribbons", []):
		ids.append(str(r["id"]))
	var list := CardList.tiles(ids, func() -> Control: return PageKit.card(),
		func(card: Control, ribbon_id: String) -> void: CardList.refill(card, _ribbon_card(ribbon_id)),
		RIBBONS_ACROSS, UiTheme.size("count_tile") * RIBBON_WIDE)
	list.search_menu = "ribbons"
	list.search_words = func(ribbon_id: String) -> Dictionary:
		return {"name": str(ribbon_face(ribbon_id)["name"]), "more": ""}
	content.add_child(list)
	var update := func() -> void:
		hud.book.set_head([_won_pill()])
		list.refresh()
	update.call()
	BookPanel.set_live(content, update)


## How many ribbons stand at each tier, the best first.
func _won_pill() -> Control:
	var parts: Array = []
	var tiers := (Game.ribbons.ribbon_data.get("tiers", []) as Array).size()
	for t in range(tiers, 0, -1):
		var n := Game.ribbons.ribbon_tiers.values().filter(func(won: int) -> bool: return won == t).size()
		var medal := UiIcon.make("ribbon", UiTheme.size("tab_icon"), UiTheme.color("ribbon_tier_%d" % (t - 1)))
		parts.append(PageKit.bit(medal, str(n)))
	return PageKit.pill(parts)


func _ribbon_card(ribbon_id: String) -> Control:
	var face := ribbon_face(ribbon_id)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", int(UiTheme.size("card_pad") * 0.5))
	var medal := UiIcon.make("ribbon", UiTheme.size("count_tile") * MEDAL, face["icon"][1])
	medal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if bool(face["icon"][2]):
		medal.modulate.a = NOT_WON
	col.add_child(medal)
	col.add_child(PageKit.middle(str(face["name"]), UiTheme.HEADING, BookPanel.INK, true))
	col.add_child(PageKit.middle(str(face["what"]), UiTheme.CAPTION, BookPanel.SOFT, true))
	col.add_child(UiKit.thin_bar(float(face["bar"][0]), 1.0))
	col.add_child(PageKit.middle(str(face["bar"][1]), UiTheme.CAPTION, BookPanel.SOFT))
	return col


## One ribbon's card face: the medal of the tier being worked toward (or the last one won, faded while still to
## win), its name, and a bar for how far along it is ("12 / 25"); none before it is started.
func ribbon_face(ribbon_id: String) -> Dictionary:
	var data: Dictionary = Game.ribbons.ribbon_data
	var tier_names: Array = data.get("tiers", [])
	for r in data.get("ribbons", []):
		if str(r["id"]) != ribbon_id:
			continue
		var earned := int(Game.ribbons.ribbon_tiers.get(r["id"], 0))
		var thresholds: Array = r["thresholds"]
		var value := Game.ribbons.stat(r["stat"])
		var done := earned >= thresholds.size()
		var shown := mini(earned, tier_names.size() - 1) if done else earned
		var face := {"name": str(r["name"]), "what": str(r["what"]),
			"icon": ["ribbon", UiTheme.color("ribbon_tier_%d" % shown), not done],
			"long": "%s: %s" % [r["name"], r["what"]]}
		if done:
			face["bar"] = [1.0, tr("RIBBON_DONE")]
			face["long"] = tr("COMPLETE") % [value, r["what"]]
		else:   # (not started too: "0 / 25", so every ribbon in the row has the same shape; owner, 19 Nov)
			var goal := int(thresholds[earned])
			var so_far := "%s / %s" % [UiTheme.number(mini(value, goal)), UiTheme.number(goal)]   # not-ui (10k / 100k)
			face["bar"] = [float(mini(value, goal)) / goal, so_far]
		return face
	return {}
