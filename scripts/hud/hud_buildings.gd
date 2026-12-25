class_name HudBuildings
extends RefCounted
## Pieces of a tapped building's sheet (BuildingSheet): its next size, its own extras (Garage, hives, pig pen,
## shed, nursery), a site's materials, a Dog House's finds, the vehicles' fuel. Each builds into the page or part
## it is given; shared helpers (buttons, messages) are on `hud`.


## Each baby home's words: [with its father inside, without him, how to get him].
const BABY_WORDS := {
	"calf": ["BABIES_CALF_WITH", "BABIES_CALF_WITHOUT", "BABIES_CALF_ADOPT"],
	"foal": ["BABIES_FOAL_WITH", "BABIES_FOAL_WITHOUT", "BABIES_FOAL_ADOPT"],
	"lamb": ["BABIES_LAMB_WITH", "BABIES_LAMB_WITHOUT", "BABIES_LAMB_ADOPT"],
	"piglet": ["BABIES_PIGLET_WITH", "BABIES_PIGLET_WITHOUT", "BABIES_PIGLET_ADOPT"],
}

var hud: FarmHud


func _init(owner: FarmHud) -> void:
	hud = owner


## The words on a home's fill button: "Add 10 animals" for an animal home, "Add 3" for one that holds vehicles,
## trees or blooms (the home's picture says what).
static func move_in_words(o: Dictionary, n: int) -> String:
	var holds := str(Game.item_data(str(o.get("id", ""))).get("holds_kind", ""))
	if holds != "":
		return TranslationServer.translate("MOVE_IN") % n
	return TranslationServer.translate("MOVE_IN_ANIMAL" if n == 1 else "MOVE_IN_ANIMALS") % n


## A building's state in a few words: a frame and how far along, broken, ready, or how long until it is.
func state_line(o: Dictionary) -> String:
	if Game.under_construction(o):
		return tr("STATE_FRAME") % roundi(Game.land.construction_progress(o) * 100.0)
	if o.get("broken", false):
		return tr("STATE_BROKEN")
	if Game.is_ready(o):
		return tr("READY_TO_COLLECT")
	if not Game.is_home(o):
		return ""
	if Game.inside_total(o) > 0 and Game.object_payout(o) != Vector2i.ZERO:
		return tr("STATE_READY_IN") % FarmGrid.format_duration(Game.seconds_until_ready(o))
	return tr("STATE_STANDING") % [Game.inside_total(o), Game.capacity(o)]


## A home for what's found while farming (the Gopher Garden): each kind with how many you have (a question
## mark for the ones not found yet) and what it takes to grow.
func build_finds_home(content: VBoxContainer, o: Dictionary) -> void:
	content.add_child(finds_card(str(Game.item_data(o["id"]).get("home_of", "")), Game.size_name(o)))


## A family's finds as one card (the home's sheet, and Collections before the home is built): each kind with
## how many you have (a question mark for the ones not found yet), what it takes to grow, and what it helps.
static func finds_card(family: String, heading: String) -> PanelContainer:
	var fam: Dictionary = Game.finds.families.get(family, {})
	var card := BookPanel.card()
	card.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	card.add_child(BookPanel.text(heading, UiTheme.HEADING))
	card.add_child(BookPanel.text(TranslationServer.translate("FINDS_HOME_FOUND") % [fam.get("name", family),
		Game.finds.total(family), Game.finds.distinct(family), (fam.get("kinds", []) as Array).size()], UiTheme.HEADING))
	var tiers: Array = fam.get("tiers", [])
	var rules: Dictionary = fam.get("catch", {})
	if not rules.is_empty():
		card.add_child(BookPanel.text(TranslationServer.translate("FINDS_CATCH_HOW"), UiTheme.HEADING, BookPanel.SOFT))
	for kind: Dictionary in fam.get("kinds", []):
		var n := Game.finds.count(str(kind["id"]))
		var line := "%s  ×%d  (%s)" % [kind["name"], n, kind["rarity"]] if n > 0 else "?  (%s)" % kind["rarity"]
		if not rules.is_empty():
			# What a kind that is caught asks and pays, or from how many caught it starts to turn up.
			var opens := int(kind.get("opens", 0))
			if opens > Game.finds.tier(family) and opens <= tiers.size():
				line += "  ·  " + TranslationServer.translate("FINDS_KIND_OPENS") % int(tiers[opens - 1])
			else:
				line += "  ·  " + TranslationServer.translate("FINDS_KIND_DEAL") % [
					int((rules.get("cost", {}) as Dictionary).get(str(kind["rarity"]), 1)),
					int((rules.get("seeds", {}) as Dictionary).get(str(kind["rarity"]), 0))]
		card.add_child(BookPanel.text(line, UiTheme.HEADING, BookPanel.SOFT))
	var next_at := 0
	for t in tiers:
		if Game.finds.total(family) < int(t):
			next_at = int(t)
			break
	if next_at > 0:
		card.add_child(BookPanel.text(TranslationServer.translate("FINDS_HOME_NEXT") % next_at, UiTheme.HEADING,
			BookPanel.SOFT))
	for target: String in fam.get("helps", {}):
		card.add_child(BookPanel.text(TranslationServer.translate("FINDS_HELPS") % [
			roundi(float(fam["helps"][target]) * 100.0),
			str(Game.finds.families.get(target, {}).get("name", target)).to_lower()], UiTheme.HEADING, BookPanel.HEAD))
	return BookPanel.card_frame(card)


## FarmVille sold building materials for Farm Cash: a button to buy what's still missing with gems, then
## use them (`then`). Nothing when nothing is missing.
func add_buy_missing(content: Control, need: Dictionary, then: Callable) -> void:
	var gems := Game.buildings.gems_for(need)
	if gems <= 0:
		return
	var buy := UiKit.priced(hud.panel_button(""), tr("BUY_MISSING_FOR_GEMS"), gems)
	buy.disabled = Game.gems < gems
	GemAsk.on_press(buy, func() -> void:
		if Game.buildings.buy_missing(need):
			then.call()
		hud.refresh_panels())
	content.add_child(buy)


## What makes this building special, the FarmVille way.
func add_building_special_info(content: VBoxContainer, o: Dictionary) -> void:
	var it := Game.item_data(o["id"])
	match it.get("special", ""):
		"mystery_eggs":
			content.add_child(
				BookPanel.info(
					tr("HARVESTING_CAN_TURN_UP_MYSTERY_EGGS"), tr("HARVESTING_CAN_TURN_UP_MYSTERY_EGGS_INFO"),
					UiTheme.HEADING,
					BookPanel.SOFT
				)
			)
			var eggs := HFlowContainer.new()
			eggs.add_theme_constant_override("h_separation", int(UiTheme.size("hud_gap")))
			eggs.add_theme_constant_override("v_separation", int(UiTheme.size("hud_gap")))
			for colour in Game.mystery.egg_data.get("colours", {}):
				var n := int(Game.mystery.mystery_eggs.get(colour, 0))
				if n <= 0:
					continue
				var b := hud.panel_button(tr("OPEN") % [Game.mystery.egg_data["colours"][colour]["name"], n])
				var c: String = colour
				b.pressed.connect(func() -> void:
					var prize := Game.mystery.open_mystery_egg(c)
					if prize != "":
						hud.reveal(c, str(Game.mystery.egg_data["colours"][c]["name"]), prize, Game.mystery.last_rarity)
						hud.refresh_panels())
				eggs.add_child(b)
			if eggs.get_child_count() > 0:
				content.add_child(eggs)
			else:
				eggs.free()   # (no eggs: the row was never shown; one left out of the tree is never freed)
		"calves":
			add_babies_info(content, o, "bull", "calf")
			content.add_child(BookPanel.text(tr("HARVESTS_SOMETIMES_LEAVE_A_BAG_OF"), UiTheme.HEADING, BookPanel.SOFT))
		"foals":
			content.add_child(BookPanel.text(tr("HORSES_HERE_ARE_READY_EVERY_DAY") % [
				FarmGrid.format_duration(Game.cycle_of(o)),
				FarmGrid.format_duration(int(Game.item_data("horse").get("cycle_seconds", 0)))], UiTheme.HEADING))
			add_babies_info(content, o, "stallion", "foal")
			content.add_child(BookPanel.text(tr("HARVESTS_CAN_ALSO_GIVE_FARMHANDS_AND"), UiTheme.HEADING, BookPanel.SOFT))
		"lambs":
			add_babies_info(content, o, "ram", "lamb")
		"nursery":
			add_nursery_info(content, o)
		"beehive":
			add_hive_info(content, o)
		"truffles":
			add_babies_info(content, o, "boar", "piglet")
			add_pig_pen_info(content, o)
		"zoo":
			var home := str(o["id"])
			content.add_child(BookPanel.text(tr(Game.zoo.words(home, "odds")) % maxi(1,
				roundi(1.0 / maxf(Game.zoo.odds(home), 0.01))), UiTheme.HEADING))
			var whole: bool = Game.level_of(o) >= Game.max_level(str(o["id"]))
			content.add_child(BookPanel.text(tr(Game.zoo.words(home, "all" if whole else "more")), UiTheme.HEADING,
				BookPanel.SOFT))
			content.add_child(BookPanel.text(tr("ZOO_TO_BARN"), UiTheme.HEADING, BookPanel.SOFT))
		"garage":
			add_garage_info(content)
		"garden_shed":
			add_shed_info(content)
		"saplings":
			content.add_child(
				BookPanel.info(
					tr("HARVESTS_GIVE_A_MYSTERY_SEEDLING_OR"), tr("HARVESTS_GIVE_A_MYSTERY_SEEDLING_OR_INFO")
						% (Game.catalog.get_def("mystery_seedling") as YoungDef).needs(),
					UiTheme.HEADING,
					BookPanel.SOFT
				)
			)


## How babies come to home `o` (FarmVille's bull, stallion, ram and boar): with the father inside, each collection
## can bring one (its odds, from Balance); without him, how to get one. Nothing to tap: said, since players look
## for a button (owner's tester, 13 Dec: "I can't make babies in the cowshed").
func add_babies_info(content: VBoxContainer, o: Dictionary, father: String, baby: String) -> void:
	var words: Array = BABY_WORDS[baby]
	if Game.has_inside(o, father):
		var odds := maxi(1, roundi(1.0 / maxf(Balance.f("specials.%s_chance" % baby), 0.01)))
		content.add_child(BookPanel.text(tr(str(words[0])) % odds, UiTheme.HEADING))
		content.add_child(BookPanel.text(tr("BABIES_GO_TO_BARN"), UiTheme.HEADING, BookPanel.SOFT))
	else:
		content.add_child(BookPanel.text(tr(str(words[1])), UiTheme.HEADING))
		content.add_child(BookPanel.text(tr(str(words[2])) % Game.strays.feeds_needed(), UiTheme.HEADING,
			BookPanel.SOFT))


## The Garden Shed: Perfect Bunches found while harvesting flowers, ready to place for 14 days.
func add_shed_info(content: VBoxContainer) -> void:
	content.add_child(BookPanel.info(tr("PERFECT_BUNCHES_OF_HARVESTING_FLOWERS_SOMETIMES") % [
		Game.shed.bunches.size(), Game.shed.bunch_cap()], tr("PERFECT_BUNCHES_OF_HARVESTING_FLOWERS_SOMETIMES_INFO") % [
		Game.shed.bunches.size(), Game.shed.bunch_cap(), Balance.i("barn.bunch_days")], UiTheme.HEADING, BookPanel.SOFT))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", int(UiTheme.size("hud_gap")))
	flow.add_theme_constant_override("v_separation", int(UiTheme.size("hud_gap")))
	for k in Game.shed.bunches.size():
		var flower: String = Game.shed.bunches[k]
		var b := hud.panel_button(tr("PLACE") % Game.crops[flower]["name"])
		var idx := k
		b.pressed.connect(func() -> void:
			var at := Game.shed.unpack_bunch(idx)
			if at >= 0:
				hud.close_panels()
				hud.place_stored_requested.emit(at))
		flow.add_child(b)
	content.add_child(flow)


func add_garage_info(content: VBoxContainer) -> void:
	content.add_child(
		BookPanel.info(
			tr("VEHICLE_PARTS_HELD_THEY_TURN_UP") % int(Game.parts.get("vehicle_parts", 0)),
			tr("VEHICLE_PARTS_HELD_THEY_TURN_UP_INFO") % int(Game.parts.get("vehicle_parts", 0)),
			UiTheme.HEADING,
			BookPanel.SOFT
		)
	)
	var owned := Game.vehicles.usable_vehicles()
	var outside := Game.vehicles.loose_vehicles()
	if outside > 0:
		var parked := tr("ONE_VEHICLE_OUTSIDE") if outside == 1 else tr("X_VEHICLES_OUTSIDE") % outside
		content.add_child(BookPanel.text(parked, UiTheme.HEADING, BookPanel.SOFT))
	if owned.is_empty():
		content.add_child(
			BookPanel.text(tr("NO_VEHICLES_YET_BUY_A_TRACTOR"), UiTheme.HEADING, BookPanel.SOFT)
		)
		return
	content.add_child(BookPanel.text(tr("VEHICLES_ARE_PARKED_HERE"), UiTheme.HEADING, BookPanel.SOFT))
	for id in owned:
		var it := Game.item_data(id)
		var area := Game.vehicles.vehicle_area(id)
		var card := BookPanel.card()
		card.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
		card.add_child(
			BookPanel.text(
				tr("WORKS_X_PLOTS_UPGRADE_OF") % [
					it["name"],
					area.x,
					area.y,
					Game.vehicles.vehicle_level(id)
				],
				UiTheme.HEADING
			)
		)
		var cost := Game.vehicles.vehicle_upgrade_cost(id)
		var vid: String = id
		var drive := hud.panel_button(tr("USE_VEHICLE"))
		drive.pressed.connect(func() -> void: hud.use_vehicle(vid))
		card.add_child(drive)
		if cost < 0:
			card.add_child(BookPanel.text(tr("FULLY_UPGRADED"), UiTheme.HEADING))
		else:
			var next: Vector2i = GameState.VEHICLE_SIZES[Game.vehicles.vehicle_level(id) + 1]
			var need_lvl := Game.vehicles.vehicle_upgrade_level_needed(id)
			var line := tr("NEXT_X_FOR_VEHICLE_PARTS") % [next.x, next.y, cost]
			if need_lvl > Game.level():
				line += tr("LEVEL_3") % need_lvl
			card.add_child(BookPanel.text(line, UiTheme.HEADING))
			var up := hud.panel_button(tr("UPGRADE"))
			up.disabled = not Game.vehicles.can_upgrade_vehicle(id)
			up.pressed.connect(func() -> void: Game.vehicles.upgrade_vehicle(vid))
			card.add_child(up)
		add_rust_lines(card, id)
		content.add_child(BookPanel.card_frame(card))


## A vehicle's wear as a card of its own (the sheet of one standing on the farm).
func add_rust_card(content: VBoxContainer, id: String) -> void:
	if id == "" or not Game.wear.is_on():
		return
	var card := BookPanel.card()
	card.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	add_rust_lines(card, id)
	content.add_child(BookPanel.card_frame(card))


## A vehicle's wear (docs/WEAR.md; its paint rusts with it): its level and what that costs, where it stands, and
## its repair.
func add_rust_lines(card: Container, id: String) -> void:
	var wear := Game.wear
	if not wear.is_on():
		return
	var at := wear.vehicle_level(id)
	if wear.vehicle_repairing(id):
		card.add_child(BookPanel.text(tr("WEAR_REPAIR_LEFT") % FarmGrid.format_duration(wear.vehicle_repair_left(id)),
				UiTheme.HEADING))
	elif at <= 0:
		card.add_child(BookPanel.text(tr("WEAR_NONE"), UiTheme.HEADING, BookPanel.SOFT))
	elif wear.vehicle_seized(id):
		card.add_child(BookPanel.text(tr("WEAR_SEIZED_LINE"), UiTheme.HEADING))
	else:
		card.add_child(BookPanel.text(tr("WEAR_VEHICLE_LINE") % [at, wear.max_level(),
			roundi(Balance.f("wear.fuel_more") * at * 100.0), roundi(Balance.f("wear.area_less") * at * 100.0)],
				UiTheme.HEADING))
	if wear.stands_outside(id):
		card.add_child(BookPanel.text(tr("WEAR_OUTSIDE_LINE"), UiTheme.BODY, BookPanel.SOFT))
	var cost := wear.vehicle_repair_cost(id)
	if not cost.is_empty() and not wear.vehicle_repairing(id):
		var fix := hud.panel_button(tr("WEAR_REPAIR_BUTTON") % [int(cost["coins"]),
			FarmGrid.format_duration(int(cost["seconds"]))])
		fix.disabled = not wear.can_repair_vehicle(id)
		fix.pressed.connect(func() -> void:
			Game.wear.repair_vehicle(id)
			hud.refresh_panels())
		card.add_child(fix)


func build_fuel(content: VBoxContainer) -> void:
	var fuel := Game.vehicles.fuel_now()
	content.add_child(
		BookPanel.info(
			tr("ALL_VEHICLES_SHARE_ONE_TANK_OF") % Balance.i("vehicles.fuel_tank"),
			tr("ALL_VEHICLES_SHARE_ONE_TANK_OF_INFO") % [
				Balance.i("vehicles.fuel_tank"),
				int(Balance.i("vehicles.fuel_regen_seconds") / 60.0)
			],
			UiTheme.HEADING,
			BookPanel.SOFT
		)
	)
	var card := BookPanel.card()
	card.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	card.add_child(
		BookPanel.text(
			tr("TANK_OF_SPARE_TANKS") % [fuel, Balance.i("vehicles.fuel_tank"), Game.vehicles.fuel_tanks],
			UiTheme.HEADING
		)
	)
	var bar := UiKit.thin_bar(fuel, Balance.i("vehicles.fuel_tank"))
	card.add_child(bar)
	var buy := UiKit.priced(hud.panel_button(""), tr("BUY_A_FULL_TANK_GEMS"), Balance.i("vehicles.fuel_tank_gem_cost"))
	buy.disabled = Game.gems < Balance.i("vehicles.fuel_tank_gem_cost")
	GemAsk.on_press(buy, func() -> void: Game.vehicles.buy_fuel_tank())
	card.add_child(buy)
	content.add_child(BookPanel.card_frame(card))


## A nursery (RaisingSystem): its babies in line, oldest first, and its trough: how full, how far the first baby
## is from growing up, and a button that pours in the Animal Feed it can take (or says why not).
func add_nursery_info(content: VBoxContainer, o: Dictionary) -> void:
	var uid := int(o["uid"])
	var card := BookPanel.card()
	card.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	var line := Game.raising.babies(o)
	var need := Game.raising.need_each()
	card.add_child(BookPanel.text(tr("TROUGH_OF") % [Game.raising.trough(o), line.size() * need], UiTheme.BODY))
	var bar := UiKit.thin_bar(Game.raising.trough(o), line.size() * need)
	card.add_child(bar)
	if line.is_empty():
		card.add_child(BookPanel.text(tr("NURSERY_EMPTY"), UiTheme.HEADING))
	else:
		var queue: Array = []
		for k in line.size():   # each baby with the feed it has towards growing up
			var has := clampi(Game.raising.trough(o) - k * need, 0, need)
			queue.append([line[k], "%d/%d" % [has, need]])
		card.add_child(UiKit.count_row(queue))
		card.add_child(BookPanel.info(tr("NURSERY_HOW") % need, tr("NURSERY_HOW_INFO") % need, UiTheme.HEADING))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", int(UiTheme.size("row_gap")))
	var have := Game.nurture.has_supply("animal_feed")
	var pours := Game.raising.can_pour(o)
	var pour := hud.panel_button(tr("POUR_FEED") % pours if pours > 0 else (tr("TROUGH_FULL")
		if Game.raising.room(o) == 0 and not line.is_empty() else tr("NO_ANIMAL_FEED")))
	pour.disabled = pours <= 0
	pour.pressed.connect(func() -> void:
		var grown := Game.raising.pour(uid)
		if not grown.is_empty():
			Feedback.moment("level_up_soft")
		hud.refresh_panels())
	row.add_child(pour)
	card.add_child(row)
	card.add_child(BookPanel.text(tr("ANIMAL_FEED_HAVE") % have, UiTheme.BODY, BookPanel.SOFT))
	content.add_child(BookPanel.card_frame(card))


func add_hive_info(content: VBoxContainer, o: Dictionary) -> void:
	var uid := int(o["uid"])
	if Game.bees.has_queen(o):
		content.add_child(BookPanel.info(tr("THE_QUEEN_BEE_LIVES_HERE_WORKER") % Game.capacity(o),
			tr("THE_QUEEN_BEE_LIVES_HERE_WORKER_INFO") % Game.capacity(o), UiTheme.HEADING, BookPanel.SOFT))
	else:
		content.add_child(
			BookPanel.info(
				tr("THIS_HIVE_NEEDS_A_QUEEN_BEE"), tr("THIS_HIVE_NEEDS_A_QUEEN_BEE_INFO"),
				UiTheme.HEADING,
				BookPanel.SOFT
			)
		)
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", int(UiTheme.size("row_gap")))
		var put := hud.panel_button(tr("ADD_QUEEN_BEE_HELD") % Game.bees.queen_bees)
		put.disabled = Game.bees.queen_bees <= 0
		put.pressed.connect(func() -> void: Game.bees.add_queen(uid))
		row.add_child(put)
		var buy := UiKit.priced(hud.panel_button(""), tr("BUY_QUEEN_BEE_GEMS"), Balance.i("bees.queen_gem_cost"))
		buy.disabled = Game.gems < Balance.i("bees.queen_gem_cost")
		GemAsk.on_press(buy, func() -> void: Game.bees.add_queen(uid, true))
		row.add_child(buy)
		content.add_child(row)
	content.add_child(
		BookPanel.info(
			tr("POLLINATION_HARVESTING_A_FERTILIZED_CROP_HAS"),
			tr("POLLINATION_HARVESTING_A_FERTILIZED_CROP_HAS_INFO") % [
				int(round(Game.bees.pollination_chance() * 100)),
				Balance.i("bees.bees_stay_days")
			],
			UiTheme.HEADING,
			BookPanel.SOFT
		)
	)


func add_pig_pen_info(content: VBoxContainer, o: Dictionary) -> void:
	var uid := int(o["uid"])
	var pigs := Game.inside_total(o)
	var card := BookPanel.card()
	card.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	card.add_child(BookPanel.text(tr("TRUFFLES_HELD") % Game.pigpen.truffles, UiTheme.BODY))
	if not Game.pigpen.is_foraging(o):
		card.add_child(BookPanel.text(tr("FEED_THE_PIGS_SLOP_AND_THEY") % Balance.i("pigpen.pigs_per_truffle"),
				UiTheme.HEADING))
		var feed := hud.panel_button(tr("FEED_SLOP_COINS") % Balance.i("pigpen.slop_cost"))
		feed.disabled = pigs == 0 or Game.coins < Balance.i("pigpen.slop_cost")
		feed.pressed.connect(func() -> void: Game.pigpen.feed_slop(uid))
		card.add_child(feed)
	elif Game.pigpen.forage_seconds_left(o) > 0:
		card.add_child(
			BookPanel.text(tr("FORAGING_BACK_IN") + FarmGrid.format_duration(Game.pigpen.forage_seconds_left(o)),
				UiTheme.HEADING)
		)
	else:
		var dig := hud.panel_button(tr("COLLECT_TRUFFLES"))
		dig.pressed.connect(func() -> void:
			var n := Game.pigpen.collect_truffles(uid)
			if n > 0:
				hud.show_message(tr("TRUFFLES") % n))
		card.add_child(dig)
	card.add_child(BookPanel.text(tr("TRADE_TRUFFLES_FOR_A_RARE_PIG") % Balance.i("pigpen.truffles_per_pig"),
			UiTheme.HEADING))
	var breeds := HFlowContainer.new()
	breeds.add_theme_constant_override("h_separation", int(UiTheme.size("hud_gap")))
	breeds.add_theme_constant_override("v_separation", int(UiTheme.size("hud_gap")))
	for id in Game.pigpen.rare_pigs():
		var b := hud.panel_button(Game.item_data(id)["name"])
		b.disabled = Game.pigpen.truffles < Balance.i("pigpen.truffles_per_pig")
		var breed: String = id
		b.pressed.connect(func() -> void: Game.pigpen.trade_truffles(breed))
		breeds.add_child(b)
	card.add_child(breeds)
	content.add_child(BookPanel.card_frame(card))


## Next size and its material cost.
func add_expansion_card(content: VBoxContainer, o: Dictionary, uid: int) -> void:
	var need := Game.land.expansion_needs(o)
	if need.is_empty():
		content.add_child(BookPanel.text(tr("FULLY_EXPANDED"), UiTheme.HEADING, BookPanel.SOFT))
		return
	var next := Game.building_def(o["id"]).size(Game.level_of(o) + 1)
	var next_name := str(next.get("name", tr("NEXT_SIZE")))
	var card := BookPanel.card()
	card.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	# While this card is seen, the building shows its next size framed on the farm (Game.show_plan); hidden with
	# the sheet, or gone with its page, it shows none.
	var framed := func() -> void: Game.show_plan(uid if card.is_visible_in_tree() else -1)
	card.ready.connect(framed)
	card.visibility_changed.connect(framed)
	card.tree_exiting.connect(func() -> void:
		if Game.plan_uid == uid:
			Game.show_plan(-1))
	card.add_child(BookPanel.text(tr("EXPAND_TO_HOLDS") % [next_name, int(next["capacity"])], UiTheme.BODY))
	BookPanel.needs_list(card, Requirements.needs(Game, next.get("requires", {})))
	for m in need:
		var have := int(Game.parts.get(m, 0))
		var done := have >= int(need[m])
		card.add_child(BookPanel.text(tr("CHECK_DONE" if done else "CHECK_TODO") % (tr("OF") % [
			GameState.part_names[m], mini(have, int(need[m])), int(need[m])]), UiTheme.HEADING,
			UiTheme.color("done") if done else BookPanel.INK))
	var coins := Game.land.expansion_coins(o)
	if coins > 0:   # (its coins: dearer for every upgrade the farm has, docs/WEAR.md)
		var paid := Game.coins >= coins
		card.add_child(BookPanel.text(tr("CHECK_DONE" if paid else "CHECK_TODO") % (tr("SIZE_COINS") %
			UiTheme.number(coins)), UiTheme.HEADING, UiTheme.color("done") if paid else BookPanel.INK))
	var verdict := Game.buildings.can_expand(o)
	if not verdict.ok() and verdict.text != "":
		card.add_child(BookPanel.text(verdict.text, UiTheme.BODY, UiTheme.color("price_short")))
	var up := hud.panel_button(tr("EXPAND"))
	up.disabled = not verdict.ok()
	up.pressed.connect(func() -> void: Game.land.upgrade_building(uid))
	card.add_child(up)
	add_buy_missing(card, need, func() -> void: Game.land.upgrade_building(uid))
	content.add_child(BookPanel.card_frame(card))
