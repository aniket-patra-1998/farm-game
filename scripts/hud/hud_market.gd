class_name HudMarket
extends RefCounted
## The Market: shelves of item cards by kind (tabs), the seeds, the land card and the mystery box.
## Moved out of FarmHud: builds its content into the book panel; shared helpers (buttons, messages) are on `hud`.

## [kind, title key] of the Market's shelves, in order.
const SHELVES := [["tree", "TREES"], ["bloom", "BLOOMS"], ["animal", "ANIMALS"], ["building", "BUILDINGS"],
	["vehicle", "VEHICLES"], ["decor", "DECORATIONS"], [LIMITED, "LIMITED"]]
## The Limited shelf is not a kind of item: the limited animals and trees (LimitedSystem) have it to themselves,
## last (owner, 20 Nov), and are not on their kinds' own shelves.
const HOLDS_NAMED := 3   # kinds a building's card names; the rest are "and N more"
const LIMITED := "limited"   # not-ui
const FARMING := [["seed", "SEED_LIST"], ["tree", "TREES"], ["bloom", "BLOOMS"]]   # not-ui (Farming's chips)
const DECOR := [["decor", "DECORATIONS"], [LIMITED, "LIMITED"]]   # not-ui (Decor's chips)
## Where each kind is sold: [tab, chip] (tab_for).
const TAB_OF := {"seed": [0, "seed"], "tree": [0, "tree"], "bloom": [0, "bloom"], "animal": [1, ""],   # not-ui
	"building": [2, ""], "vehicle": [2, ""], "decor": [3, "decor"], LIMITED: [3, LIMITED]}   # not-ui
const LIMITED_KINDS := [["animal", "ANIMALS"], ["tree", "TREES"]]   # the Limited shelf's sections, in order
## The Gems page's pack names, by data/store.json's product ids.
const PACK_NAMES := {"starter_pack": "STORE_STARTER_PACK", "gems_small": "STORE_GEMS_SMALL",
	"gems_medium": "STORE_GEMS_MEDIUM", "gems_large": "STORE_GEMS_LARGE"}   # (data/store.json's products)
## The Buildings shelf in FarmVille's sections, by each building's `tab` (BuildingDef.tab), crafting buildings
## among them.
const BUILDING_TABS := [["animal", "ANIMAL_BUILDINGS"], ["storage", "STORAGE_BUILDINGS"],
	["crafting", "CRAFTING"], ["decor", "DECORATIVE_BUILDINGS"]]

var hud: FarmHud
var _shelves := {}    # kind -> the ids for sale on that shelf, worked out once at load (the catalog doesn't change)
var _sections := {}   # building tab -> its ids
var _shelf_names := {}   # id -> the shelf it is on (a search result says it)
var _chip := {}          # a chipped tab's first kind -> the chip shown on it
var _limited_kind := ""  # the plain kind whose varieties the Limited shelf shows ("": its front, a card a kind)


func _init(owner: FarmHud) -> void:
	hud = owner
	for id in Game.item_order:
		if not _for_sale(id):
			continue
		if Game.is_building_item(id):
			var merged := Game.merges.merge_of(id).keys()   # (a merged home: on the shelf of the first home it is made from)
			var tab := Game.building_def(str(merged[0]) if not merged.is_empty() else id).tab()
			if not _sections.has(tab):
				_sections[tab] = [] as Array[String]
			(_sections[tab] as Array[String]).append(id)
		else:
			var kind := LIMITED if on_limited_shelf(id) else str(Game.item_data(id)["kind"])
			if not _shelves.has(kind):
				_shelves[kind] = [] as Array[String]
			(_shelves[kind] as Array[String]).append(id)


## What to save for (owner's pick 3A, 29 Nov: coins piled up with nothing asked of them): the cheapest building or
## land step unlocked at this level that the player can't afford yet. {id, name, coins, picture} or {}.
func save_target() -> Dictionary:
	var best := {}
	for tab: Array in BUILDING_TABS:
		for id in building_section(str(tab[0])):
			var it := Game.item_data(id)
			if int(it.get("unlock_level", 99)) > Game.level() or Game.objects.any(
					func(o: Dictionary) -> bool: return str(o["id"]) == id):
				continue
			var coins := int(Game.buildings.price_of(id).get("coins", 0))
			if coins > Game.coins and (best.is_empty() or coins < int(best["coins"])):
				best = {"id": id, "name": str(it["name"]), "coins": coins, "picture": ItemIcons.of(id)}
	var step := Game.land.next_expansion()
	if not step.is_empty() and Game.land.step_ready(step):
		var land := int(step.get("coins", 0))
		if land > Game.coins and (best.is_empty() or land < int(best["coins"])):
			best = {"id": "building", "name": tr("MORE_LAND"), "coins": land, "picture": null}   # not-ui (its tab)
	return best


## The "Saving for" strip over a tab: the target's picture, name and coins so far of its price; a tap opens it.
func save_strip(content: VBoxContainer) -> void:
	var t := save_target()
	if t.is_empty():
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	if t["picture"] is Texture2D:
		var pic := TextureRect.new()
		pic.texture = t["picture"]
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2.ONE * UiTheme.size("goal_reward_icon") * 2.0
		row.add_child(pic)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(BookPanel.text(UiTheme.tidy(tr("SAVING_FOR") % t["name"]), UiTheme.HEADING))
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = float(t["coins"])
	bar.value = float(Game.coins)
	bar.custom_minimum_size.y = UiTheme.size("pip_h") * 2.0
	words.add_child(bar)
	words.add_child(BookPanel.text(UiTheme.tidy(tr("SAVED_OF") % [UiTheme.number(Game.coins),
		UiTheme.number(int(t["coins"]))]), UiTheme.CAPTION, BookPanel.SOFT))
	row.add_child(words)
	var go := UiKit.primary(hud.panel_button(tr("SAVE_LOOK")))
	go.name = "SaveFor"   # not-ui (a node's name)
	go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	go.pressed.connect(func() -> void: hud.show_market_for(str(t["id"])))
	row.add_child(go)
	content.add_child(BookPanel.card_frame(row))


## The Gems page: the starter pack (until bought) and the three gem packs, each with what it gives and Play's own
## price; where the store can't sell (not a Play build, offline, Play not answered yet) it says so.
func build_gems(content: VBoxContainer) -> void:
	var store := Game.purchases
	if not store.open():
		content.add_child(BookPanel.info(tr("GEM_SHOP"), tr("STORE_UNAVAILABLE"), UiTheme.HEADING, BookPanel.SOFT))
		return
	for id: String in store.on_sale():
		var box := VBoxContainer.new()
		box.add_child(BookPanel.text(tr(str(PACK_NAMES.get(id, "GEM_SHOP"))), int(UiTheme.design("font_count_name")),
			BookPanel.HEAD))
		box.add_child(BookPanel.text(UiTheme.tidy(store.words(id)), int(UiTheme.design("font_card")), BookPanel.INK))
		var buy := UiKit.primary(hud.panel_button(str(store.prices.get(id, ""))))
		buy.pressed.connect(store.buy.bind(id))
		box.add_child(buy)
		content.add_child(BookPanel.card_frame(box))


## The tab that sells `id` (an item, or a kind of item): Seeds is tab 0 and the shelves follow; the first shelf for
## anything else.
func tab_for(id: String) -> int:
	var d := Game.catalog.get_def(id)
	var kind := LIMITED if on_limited_shelf(id) else (d.kind if d != null else id)
	if Game.limited.is_limited(id):
		_limited_kind = _plain_kind(id)   # (the shelf opens on that kind's varieties)
	var where: Array = TAB_OF.get(kind, [0, "tree"])
	if str(where[1]) != "":
		_chip["seed" if int(where[0]) == 0 else "decor"] = str(where[1])   # not-ui (the chipped tabs' keys)
	return int(where[0])


## A kind's card on the Limited shelf's front, by the first of its varieties (whose picture it wears): the plain
## kind's name and how many varieties it has.
func kind_face(first: String) -> Dictionary:
	var plain := _plain_kind(first)
	return {
		"name": Game.name_of(plain) if Game.items.has(plain) else plain,
		"line": "",
		"badge": ["", tr("N_VARIETIES") % UiTheme.number(limited_of_kind(plain).size())],
		"locked": false,
		"stars": [],
		"long": "",
		"buyable": true,
		"why": "",
	}


## A card found by the Market's search: its own face (a seed's or the Market's), saying which shelf it is on.
func search_face(id: String) -> Dictionary:
	var face: Dictionary = hud.seeds.seed_face(id) if Game.crops.has(id) else card_face(id)
	if str(face.get("line", "")) == "":
		face["line"] = _shelf_names.get(id, "")
	return face


## Everything for sale, every shelf (seeds first), in shelf order (what the Market's search looks among).
func all_for_sale() -> Array[String]:
	var out: Array[String] = hud.seeds.ids().duplicate()
	var naming := _shelf_names.is_empty()
	for id in out:
		_shelf_names[id] = tr("SEED_LIST")
	for shelf: Array in SHELVES:
		var ids := _shelf_ids(str(shelf[0]))
		out.append_array(ids)
		if naming:
			for id in ids:
				_shelf_names[id] = tr(str(shelf[1]))
	return out


## The ids on shelf `kind` (the Buildings shelf's sections one after another).
func _shelf_ids(kind: String) -> Array[String]:
	if kind != "building":
		return shelf_items(kind)
	var out: Array[String] = []
	for section: Array in BUILDING_TABS:
		out.append_array(building_section(str(section[0])))
	return out


## The items of one kind for sale, in catalog order (buildings have their own sections: building_section).
func shelf_items(kind: String) -> Array[String]:
	return _shelves.get(kind, [] as Array[String])


## The limited things of one kind (animal, tree) for sale, in catalog order: a section of the Limited shelf.
## Limited things `ids` by the plain kind each is a variety of, in order: [[that kind's name, its varieties]].
func limited_groups(ids: Array[String]) -> Array:
	var order: Array[String] = []
	var by := {}
	for id in ids:
		var plain := _plain_kind(id)
		if not by.has(plain):
			order.append(plain)
			by[plain] = [] as Array[String]
		(by[plain] as Array[String]).append(id)
	var out := []
	for plain in order:
		out.append([Game.name_of(plain) if Game.items.has(plain) else plain, by[plain]])
	return out


## The plain kind limited `id` is a variety of: a tree names it; an animal's is the first grown, plain animal of
## its family in the catalog.
func _plain_kind(id: String) -> String:
	var it := Game.item_data(id)
	var of := str(it.get("limited_of", ""))
	if of != "":
		return of
	var family := str(it.get("family", ""))
	for other: String in Game.item_order:
		var o := Game.item_data(other)
		if str(o.get("family", "")) == family and str(o.get("kind", "")) == str(it.get("kind", "")) \
				and not Game.limited.is_limited(other) and not bool(o.get("young", false)):
			return other
	return family


## Whether `id` is sold on the Limited shelf: a limited animal or tree, or a landmark.
func on_limited_shelf(id: String) -> bool:
	if Game.limited.is_limited(id):
		return true
	var d := Game.catalog.get_def(id) as DecorationDef
	return d != null and d.is_landmark()


## The landmarks for sale (the showpieces to save for), in catalog order.
func landmarks() -> Array[String]:
	return shelf_items(LIMITED).filter(func(id: String) -> bool: return not Game.limited.is_limited(id))


## The first variety of each plain kind that has limited ones of `kind` (animal, tree), in order: the kinds'
## cards on the Limited shelf's front.
func limited_kinds(kind: String) -> Array[String]:
	var out: Array[String] = []
	for group: Array in limited_groups(limited_section(kind)):
		out.append(str((group[1] as Array[String])[0]))
	return out


## The limited varieties of one plain kind (its id) for sale, in catalog order.
func limited_of_kind(plain: String) -> Array[String]:
	return shelf_items(LIMITED).filter(func(id: String) -> bool:
		return Game.limited.is_limited(id) and _plain_kind(id) == plain)


func limited_section(kind: String) -> Array[String]:
	return shelf_items(LIMITED).filter(func(id: String) -> bool: return str(Game.item_data(id)["kind"]) == kind)


## The buildings for sale in one section of the Buildings shelf (their catalog `tab`), in catalog order.
func building_section(tab: String) -> Array[String]:
	return _sections.get(tab, [] as Array[String])


static func _for_sale(id: String) -> bool:
	if Game.merges.on() and not Game.merges.merge_of(id).is_empty():
		return Release.has(id)   # (not bought: its card opens its own page, MergePage)
	return int(Game.item_data(id)["unlock_level"]) < 99 and Release.has(id)


## One item's card face (CardFace): its picture, name, a line, its price, and whether it can be bought now and if
## not why (`why`, shown in the shelf's strip when tapped).
func card_face(id: String) -> Dictionary:
	var it := Game.item_data(id)
	if not Game.merges.merge_of(id).is_empty():
		return {"name": str(it["name"]), "line": "", "badge": ["", tr("MERGE_MADE")], "locked": false, "stars": [],
			"long": "", "buyable": true, "why": ""}
	var locked := Game.level() < int(it["unlock_level"])
	var verdict := Game.buildings.can_buy(id)
	var blocked := locked or verdict.why in [BuildingSystem.Why.LIMIT, BuildingSystem.Why.GROUP_LIMIT,
		BuildingSystem.Why.REQUIRES, BuildingSystem.Why.DOWNLOAD]
	var unmet := 0
	for need in Requirements.list(Game, id):
		if not need["ok"]:
			unmet += 1
	var badge: Array
	var why := ""
	if locked:
		badge = ["lock", tr("UNLOCKS_LEVEL") % int(it["unlock_level"])]
		why = tr("UNLOCKS_AT_LEVEL") % [it["name"], int(it["unlock_level"])]
	elif blocked:
		badge = ["", verdict.short]
		why = verdict.text
	else:
		var price := price_of(id, it)
		badge = [price[0], price[1], _short_of(id)]
		why = verdict.text   # (the rule's own words: a busy builder once read as too few coins, a tester, 22 Dec)
	# Picture, name and price; what it earns and how fast on a long press (a card says only what's needed to pick).
	var detail := short_detail(id, it)
	return {
		"name": str(it["name"]),
		"line": tr("NEEDS_N_FIRST") % unmet if unmet > 0 and not locked \
			else (verdict.short if verdict.why == BuildingSystem.Why.BUILDER_BUSY else grows_in(it)),
		"badge": badge,
		"locked": blocked,
		"stars": MasteryStars.values(id),
		"long": "%s: %s" % [it["name"], detail] if detail != "" else "",
		"buyable": not blocked and verdict.ok() and unmet == 0,
		"why": why,
	}


## Whether the player has too little for `id`'s price (its price is drawn red: only then).
static func _short_of(id: String) -> bool:
	var price: Dictionary = Game.buildings.price_of(id)
	return Game.gems < int(price.get("gems", 0)) or Game.coins < int(price.get("coins", 0))


## What grows says how long it takes, on its card (a tester, 8 Dec: the Market's crops did not; the seed picker
## did): "Ready in 12h". Anything else: nothing.
func grows_in(it: Dictionary) -> String:
	if not it.has("grow_seconds"):
		return ""
	return tr("CARD_GROWS") % FarmGrid.format_duration(int(it["grow_seconds"]))


## Tapping a card buys it (and puts it in hand to place), or, when it can't be bought now, shows all about it in
## the shelf's strip (`tell`, given why).
func tap(id: String, tell: Callable) -> void:
	if not Game.merges.merge_of(id).is_empty():
		MergePage.open(hud, id)
		return
	var face := card_face(id)
	if face["buyable"]:
		hud.book.close_panel()
		hud.place_requested.emit(id)
	else:
		tell.call(id, Game.item_data(id), str(face["why"]))


## Land and the Mystery Box.
## What an item costs, as [badge icon, words]: coins, gems, or free.
func price_of(id: String, it: Dictionary) -> Array:
	if it["kind"] == "crafting":
		var price := Game.crafting.crafting_price(id)
		return ["gem", UiTheme.number(int(price["gems"]))] if price.has("gems") \
			else ["coin", UiTheme.number(int(price["coins"]))]
	if it.has("gem_cost"):
		return ["gem", UiTheme.number(int(it["gem_cost"]))]
	var coins := int(Game.buildings.price_of(id).get("coins", 0))   # (today's deal included: BuildingSystem)
	if coins > 0:
		return ["coin", tr("DEAL_PRICE") % UiTheme.number(coins) if id == Game.buildings.deal_id()
			else UiTheme.number(coins)]
	return ["", tr("FREE_FRAME")]


## A short line for a card: what the item gives and how often, or what it holds.
func short_detail(id: String, it: Dictionary) -> String:
	match str(it["kind"]):
		"building":
			return tr("HOLDS_N") % Game.building_def(id).capacity(1) if it.has("holds") or it.has("holds_kind") else ""
		"decor":
			return tr("PLUS_XP") % Game.buy_xp(id)
		"vehicle", "crafting":
			return ""
		_:
			if it.has("cycle_seconds") and it.has("payout"):
				return tr("EVERY_PAYS") % [FarmGrid.format_duration(int(it["cycle_seconds"])), int(it["payout"])]
	return ""


## The land's detail, in the Market's one layout (MarketStall._detail_layout): the expansion's icon; what the next
## step adds, the number first; its needs ticked (one unticked is why it can't be had yet); Expand for coins (the main
## button) and Expand now for gems. At full size, just that.
func land_detail() -> Dictionary:
	var step := Game.land.next_expansion()
	var size := Game.farm_size
	var d := {"picture": MarketStall.LAND_PICTURE, "title": tr("MORE_LAND"), "about": [], "needs": [], "why": "",
		"buttons": []}
	if step.is_empty():
		d["about"] = [tr("LAND_FULL") % [size, size]]
		return d
	var next := int(step["size"])
	d["about"] = [tr("LAND_PLOTS") % (next * next - size * size), tr("LAND_SIZES") % [next, next, size, size]]
	d["needs"] = Requirements.needs(Game, Game.land.step_requires(step))
	var ready := Game.land.step_ready(step)
	var coins := int(step["coins"])
	var gems := int(step["gems"])
	if ready and Game.coins < coins and Game.gems < gems:   # (a need not met is said once: unticked, above)
		d["why"] = tr("LAND_WHY_PRICE")
	var with_coins := UiKit.primary(hud.panel_button(tr("EXPAND_COINS") % UiTheme.number(coins)))
	with_coins.disabled = not ready or Game.coins < coins
	with_coins.pressed.connect(func() -> void: _expanded(Game.land.expand(false)))
	var with_gems := UiKit.priced(hud.panel_button(""), tr("EXPAND_NOW_GEMS"), gems)
	with_gems.disabled = not ready or Game.gems < gems
	GemAsk.on_press(with_gems, func() -> void: _expanded(Game.land.expand(true)))
	d["buttons"] = [with_coins, with_gems] as Array[Control]
	return d


## The Mystery Box's detail, in the Market's one layout: its gift icon, what's inside, Open one for gems.
func box_detail() -> Dictionary:
	var cost := int(Game.mystery.box_data.get("gem_cost", Balance.i("mystery.mystery_box_gem_cost")))
	var buy := UiKit.primary(UiKit.priced(hud.panel_button(""), tr("OPEN_ONE_GEMS"), cost))
	buy.disabled = Game.gems < cost
	GemAsk.on_press(buy, func() -> void:
		var prize := Game.mystery.buy_mystery_box()
		if prize != "":
			hud.reveal(RevealCard.BOX, tr("MYSTERY_BOX"), prize, Game.mystery.last_rarity)
			hud.book.refresh())
	return {"picture": "ui:gift", "title": tr("MYSTERY_BOX"),
		"about": [tr("ONE_SURPRISE_INSIDE_A_RARE_DECORATION"), tr("ONE_SURPRISE_INSIDE_A_RARE_DECORATION_INFO")],
		"why": tr("BOX_WHY_GEMS") if buy.disabled else "", "buttons": [buy] as Array[Control]}


## After an expansion asked for from the Market: when the farm grew, the Market goes, so the bigger farm and its
## card show at once (a tester, 14 Dec: the farm grew behind the Market and she saw nothing, and a second tap
## asked for the next step); when it did not, its message says why (over the Market: FarmHud.stall).
func _expanded(grew: bool) -> void:
	if grew:
		var stall := hud.stall()
		stall.call(&"_close_detail")
		stall.call(&"close")


## All about an item (the strip at the top of its shelf): what it holds or gives, and what it needs, with where
## to get what's missing.
func detail_of(id: String, it: Dictionary) -> String:
	var detail: String
	match it["kind"]:
		"building":
			var holds: String
			if it.has("holds_kind"):
				holds = tr("HOLDS_VEHICLES") if it["holds_kind"] == "vehicle" else tr("FRUIT_TREES")
			else:
				var names: Array[String] = []
				for a: String in it["holds"]:
					names.append(Game.item_data(a)["name"].to_lower() + "s")
				holds = ", ".join(PackedStringArray(names.slice(0, HOLDS_NAMED)))
				if names.size() > HOLDS_NAMED:   # (a long list ran off a phone's card: the coop's 21 kinds, 6 Dec)
					holds = tr("HOLDS_AND_MORE") % [holds, names.size() - HOLDS_NAMED]
			var fp := Game.footprint(id)
			var def := Game.building_def(id)
			detail = tr("HOLDS_X_TILES_UPGRADES_TO") % [def.capacity(1), holds, fp.x, fp.y, def.capacity(def.max_level())]
		"crafting":
			var hours := Balance.a("crafting.craft_hours_by_star")
			detail = tr("CRAFTING_RECIPES_OVER_STARS_PER_CRAFT") % [FarmGrid.format_duration(int(float(hours[0]) * 3600.0)),
				FarmGrid.format_duration(int(float(hours[-1]) * 3600.0))]
		"vehicle":
			var verbs := {
				"plow": tr("PLOWS"),
				"plant": tr("PLANTS"),
				"harvest": tr("HARVESTS"),
				"all": tr("HARVESTS_PLOWS_AND_PLANTS")
			}
			detail = tr("X_PLOTS_A_TAP_FUEL_A") % [
				verbs.get(it["job"], ""),
				int(it.get("fuel_per_plot", 1))
			]
			if it.has("build_materials"):
				detail += tr("CHASSIS_FINISHED_WITH_VEHICLE_PARTS") % int(it["build_materials"]["vehicle_parts"])
		"decor":
			var fpd := Game.footprint(id)
			detail = tr("DECORATION_XP_X_SELLS_FOR") % [
				Game.buy_xp(id),
				fpd.x,
				fpd.y,
				int(round(int(it["cost"]) * Balance.f("market.sell_share")))
			]
		_:
			var what: String = it.get("product", tr("FRUIT"))
			detail = tr("EVERY_COINS_XP") % [
				what, FarmGrid.format_duration(int(it["cycle_seconds"])), int(it["payout"]), int(it["xp"])]
	for need in Requirements.list(Game, id):
		detail += "\n" + ("✓ " if need["ok"] else "• ") + str(need["text"])
		if not need["ok"] and str(need.get("hint", "")) != "":
			detail += " — " + str(need["hint"])
	return detail

