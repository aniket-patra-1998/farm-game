class_name MergePage
extends RefCounted
## The page of a merged home (MergeSystem; the Poultry Farm first): the full homes that become one at the left, each
## ticked or with what it still lacks, and what comes of them at the right; under them the price, and the one thing to
## do next: pick its place, or, while its egg warms, the time left with an ad or gems off it, and calling it off. A
## ready egg hatches from here too. Opened from a home's sheet, from the egg, and from the Market's search.
## The rules are MergeSystem's; laid out with the book's pages' kit (PageKit).

const HOME_PICTURE := 1.05    # a home's picture, of a count tile
const FARM_PICTURE := 2.5     # ..and the new home's
const FACT_PICTURE := 0.5     # ..and what it does
const TICK := 0.5             # the tick on a home that is ready, of a count tile
const SIDES := [1.0, 1.15]    # how the two halves share the page's width
const ARROW := 40.0           # the arrow between them


## Opens the page of merged home `id`.
static func open(hud: FarmHud, id: String) -> void:
	if Game.merges.merge_of(id).is_empty() or not Game.merges.on():
		return
	hud.close_panels()
	hud.book.open_panel(Game.name_of(id), func(page: VBoxContainer) -> void: build(hud, page, id))
	Game.record("merge_page", id)


static func build(hud: FarmHud, page: VBoxContainer, id: String) -> void:
	var egg := Game.merges.egg(id)
	var halves := PageKit.row([], "row_gap")
	var homes := VBoxContainer.new()
	homes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	homes.size_flags_stretch_ratio = SIDES[0]
	homes.add_theme_constant_override("separation", int(UiTheme.size("row_gap")))
	for home: String in Game.merges.merge_of(id):
		var card := _home(hud, id, home, not egg.is_empty())
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		homes.add_child(card)
	halves.add_child(homes)
	halves.add_child(_arrow())
	var farm := _farm(id)
	farm.size_flags_stretch_ratio = SIDES[1]
	halves.add_child(farm)
	page.add_child(halves)
	page.add_child(_price(hud, id) if egg.is_empty() else _warming(hud, egg))
	if not egg.is_empty():
		var ready := Game.merges.can_hatch(egg)
		BookPanel.set_live(page, func() -> void: _tick(hud, page, id, ready))


static func words_of(key: String) -> String:
	return TranslationServer.translate(key)


# ---------------------------------------------------------------- the homes, and what comes of them


## One of the two homes: its picture, its name at the size it must be, and that it is ready or what it lacks.
static func _home(hud: FarmHud, id: String, home: String, in_egg: bool) -> Control:
	var tile := UiTheme.size("count_tile")
	var size := int(Game.merges.merge_of(id)[home])
	var o := Game.merges.best_home(id, home)
	var lacks := "" if in_egg else Game.merges.home_lacks(id, o)
	var says := VBoxContainer.new()
	says.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	says.add_theme_constant_override("separation", 0)
	says.add_child(PageKit.line(Game.building_def(home).size_name(size), UiTheme.BODY, BookPanel.INK, true))
	says.add_child(PageKit.line(lack_words(id, o, home, lacks), UiTheme.BODY,
		BookPanel.GOOD if lacks == "" else BookPanel.SOFT, true))
	var parts: Array = [PageKit.picture(ItemIcons.sized(home, size), tile * HOME_PICTURE), says]
	if lacks == "":
		parts.append(PageKit.done_tick(tile * TICK))
	elif not o.is_empty():   # (the home that is nearest: its own sheet, to go on with it)
		var go := hud.panel_button(words_of("MERGE_OPEN_HOME"))
		go.name = "Go_" + home   # not-ui (a node's name)
		var uid := int(o["uid"])
		go.pressed.connect(func() -> void:
			hud.close_panels()
			hud.show_building(uid))
		parts.append(go)
	var card := PageKit.card()
	card.add_child(PageKit.row(parts))
	return card


## What home `o` (a `home`, {} for none on the farm) still lacks for merged home `id`, in a few words.
static func lack_words(id: String, o: Dictionary, home: String, lacks: String) -> String:
	if o.is_empty():
		return words_of("MERGE_NO_HOME") % Game.name_of(home)
	match lacks:
		"size":
			return words_of("MERGE_LACKS_SIZE") % [Game.level_of(o), int(Game.merges.merge_of(id)[home])]
		"animals":
			var more := Game.capacity(o) - Game.inside_total(o)
			return words_of("MERGE_LACKS_ONE") if more == 1 else words_of("MERGE_LACKS_ANIMALS") % more
		"busy":
			return words_of("MERGE_LACKS_BUSY")
		"repair":
			return words_of("MERGE_LACKS_REPAIR")
	return words_of("MERGE_FULL")


static func _arrow() -> Control:
	var a := Control.new()
	a.custom_minimum_size = Vector2.ONE * ARROW
	a.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	a.draw.connect(func() -> void:
		a.draw_colored_polygon(PackedVector2Array([Vector2(0.0, 0.36) * ARROW, Vector2(0.5, 0.36) * ARROW,
			Vector2(0.5, 0.12) * ARROW, Vector2(1.0, 0.5) * ARROW, Vector2(0.5, 0.88) * ARROW, Vector2(0.5, 0.64) * ARROW,
			Vector2(0.0, 0.64) * ARROW]), UiTheme.color("frame_line")))
	return a


## What comes of them: its picture, large, and the four things it does that the two homes did not.
static func _farm(id: String) -> Control:
	var def := Game.building_def(id)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 0)
	for fact: Array in [["", words_of("MERGE_HOLDS") % def.capacity(1)],
			["coin", words_of("MERGE_PAYS") % roundi((float(def.data.get("pay", 1.0)) - 1.0) * 100.0)],
			["basket", words_of("MERGE_KEEPS") % def.rounds()],
			["golden_egg", words_of("MERGE_GIFT")]]:
		col.add_child(PageKit.row([_fact_picture(id, str(fact[0])),
			PageKit.line(str(fact[1]), UiTheme.BODY)], "hud_gap"))
	var card := PageKit.card()
	var pic := PageKit.picture(_trimmed(ItemIcons.of(id)), UiTheme.size("count_tile") * FARM_PICTURE)
	var inside := PageKit.row([pic, col])
	inside.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(inside)
	return card


## A wide thing's picture without the empty room over and under it, so it fills its place.
static func _trimmed(tex: Texture2D) -> Texture2D:
	var img := tex.get_image() if tex != null else null
	if img == null or img.is_compressed():
		return tex
	var out := AtlasTexture.new()
	out.atlas = tex
	out.region = Rect2(img.get_used_rect())
	return out


## A fact's picture: an interface icon, or ("") one of the animals that live in it.
static func _fact_picture(id: String, icon: String) -> Control:
	var px := UiTheme.size("count_tile") * FACT_PICTURE
	if icon != "":
		return UiIcon.make(icon, px)
	return PageKit.picture(ItemIcons.of(str(Game.building_def(str(Game.merges.merge_of(id).keys()[0])).holds()[0])), px)


# ---------------------------------------------------------------- the price, and the egg


## The price (coins, materials, the day it takes), that there is no way back, and the button that picks its place.
static func _price(hud: FarmHud, id: String) -> Control:
	var verdict := Game.merges.can_start(id)
	var goods: Array = [PageKit.good(ItemIcons.UI + "coin", Game.coins, Game.merges.coins_for(id),
		words_of("MERGE_COINS"))]
	var needs := Game.merges.materials_for(id)
	for m: String in needs:
		goods.append(PageKit.good(m, int(Game.parts.get(m, 0)), int(needs[m])))
	var says := VBoxContainer.new()
	says.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	says.add_theme_constant_override("separation", 0)
	says.add_child(PageKit.line(words_of("MERGE_TAKES") % FarmGrid.format_duration(Game.merges.seconds_for(id)),
		UiTheme.BODY, BookPanel.INK, true))
	says.add_child(PageKit.line(words_of("MERGE_NO_WAY_BACK"), UiTheme.BODY, BookPanel.SOFT, true))
	var go := UiKit.primary(hud.panel_button(words_of("MERGE_PLACE")), true)
	go.name = "Place"   # not-ui (a node's name)
	go.disabled = not verdict.ok()
	if verdict.ok() and Game.merges.best_place(id) == SiteClearing.NOWHERE:   # (nothing is paid)
		var fp := Game.footprint(id)
		says.add_child(PageKit.line(words_of("MERGE_NO_ROOM") % [fp.x, fp.y], UiTheme.BODY,
			UiTheme.color("price_short"), true))
		go.text = words_of("MERGE_MAKE_ROOM")
		go.pressed.connect(func() -> void:
			hud.close_panels()
			hud.grid.set_tool("move", "")
			hud.grid.tool_changed.emit("move"))
	else:
		go.pressed.connect(func() -> void:
			hud.close_panels()
			hud.grid.start_placing(id))
	goods.append_array([says, go])
	var card := PageKit.card()
	card.add_child(PageKit.row(goods, "row_gap"))
	return card


## While the egg warms: the time left on a bar, an ad or gems off it, and calling it off; warm enough, Hatch.
static func _warming(hud: FarmHud, egg: Dictionary) -> Control:
	var uid := int(egg["uid"])
	var ready := Game.merges.can_hatch(egg)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", int(UiTheme.size("card_pad")))
	var left := PageKit.line(_left_words(egg), UiTheme.BODY, BookPanel.GOOD if ready else BookPanel.INK, true)
	left.name = "Left"   # not-ui (a node's name)
	col.add_child(left)
	var bar := UiKit.thin_bar(Game.builds.share(egg) * 100.0, 100.0)
	bar.name = "Bar"   # not-ui (a node's name)
	col.add_child(bar)
	var parts: Array = [col]
	if ready:
		var hatch := UiKit.primary(hud.panel_button(words_of("MERGE_HATCH")), true)
		hatch.name = "Hatch"   # not-ui (a node's name)
		hatch.pressed.connect(func() -> void:
			hud.close_panels()
			Game.merges.hatch(uid))
		parts.append(hatch)
	else:
		var off := UiKit.quiet_button(words_of("MERGE_CALL_OFF"), UiTheme.font(UiTheme.BODY))
		off.name = "CallOff"   # not-ui (a node's name)
		off.pressed.connect(func() -> void: _call_off(hud, off, uid))
		parts.append(off)
		if Game.offers.build_shown(uid):
			var ad := UiKit.ad_mark(hud.panel_button(words_of("BUILD_AD") % roundi(Balance.f("builds.ad_share") * 100.0)))
			ad.name = "Ad"   # not-ui (a node's name)
			ad.pressed.connect(func() -> void:
				Game.offers.watch_build(uid)
				hud.refresh_panels())
			parts.append(ad)
		var gems := Game.builds.gems_to_finish(egg)
		var now := UiKit.priced(UiKit.primary(hud.panel_button("")), words_of("BUILD_FINISH_NOW"), gems)
		now.name = "Now"   # not-ui (a node's name)
		now.disabled = Game.gems < gems
		GemAsk.on_press(now, func() -> void:
			Game.builds.finish_now(uid)
			hud.refresh_panels())
		parts.append(now)
	var card := PageKit.card()
	card.add_child(PageKit.row(parts, "row_gap"))
	return card


## Calls the egg off, asking once more on the same button: everything it cost comes back.
static func _call_off(hud: FarmHud, off: Button, uid: int) -> void:
	if not off.has_meta(&"sure"):
		off.set_meta(&"sure", true)
		off.text = words_of("MERGE_CALL_OFF_SURE")
		return
	if Game.merges.cancel(uid):
		Feedback.moment("place")
		Game.message.emit(words_of("MERGE_CALLED_OFF"))
	hud.close_panels()


static func _left_words(egg: Dictionary) -> String:
	if Game.merges.can_hatch(egg):
		return words_of("MERGE_READY")
	return UiTheme.tidy(words_of("MERGE_WARMING") % FarmGrid.format_duration(Game.builds.left(egg)))


## Once a second: the time and its bar; the page is made again when the egg is ready or gone.
static func _tick(hud: FarmHud, page: Control, id: String, was_ready: bool) -> void:
	var egg := Game.merges.egg(id)
	if egg.is_empty() or Game.merges.can_hatch(egg) != was_ready:
		hud.refresh_panels()
		return
	(page.find_child("Left", true, false) as Label).text = _left_words(egg)   # not-ui (a node's name)
	(page.find_child("Bar", true, false) as ProgressBar).value = Game.builds.share(egg) * 100.0   # not-ui (a node's name)
