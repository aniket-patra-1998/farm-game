class_name HudBubble
extends PanelContainer
## What a tapped thing says, right above it (FarmVille's way, not a panel), as floating words with no box
## (FloatText): its name, one line (ready in 14 h, withered, needs feed), and small round icon buttons beside them
## for what can be done there (Feed, Expand) or more about it (its panel). It follows the thing as the view
## moves, rises in, and goes after a few seconds, when another thing is tapped, or when a panel opens.

const CLOCK_SHARE := 1.25   # the clock before a "Ready in" line, against the line's text size
const SHOW_FOR := 3.0         # seconds a bubble stays..
const SHOW_FOR_ACTION := 5.0  # ..and with a button to press
const SHOW_FOR_OFFER := 9.0   # ..and with a price to read first (a repair's coins, materials and time)
const GAP := 6.0              # px between the bubble's point and the thing
const EDGE := 8.0             # px the bubble keeps from the screen's edges (a thing tapped at an edge)
const WRAP_AFTER := 26        # characters past which a bubble's words wrap (at ui_theme's `bubble_width`)

var hud: FarmHud
var to_screen: Callable       # grid space -> screen, from the farm (FarmMain)
var _at := Vector2.ZERO
var _uid := -1
var _rusty := ""           # the vehicle whose repair this bubble offers (show_repair), or ""
var _left := 0.0
var _title: Label
var _line: Label
var _clock: UiIcon   # before the line when it says when something is ready
var _costs: HBoxContainer   # what an offer costs, each thing a tile with its count (a repair: _offer)
var _takes: Label           # ..and how long it takes
var _open: Button
var _act: Button          # the one thing to do right here (Feed), done from the bubble itself
var _rise := 0.0          # px still to rise as it comes in
var _things: HBoxContainer  # what can be done with the thing itself: Move, Turn, Store, Sell (a plot: Clear)
var _thing_buttons := {}    # "move", "turn", "store", "sell", "clear", "speed" -> its button
var _sell_armed := -1       # the thing whose Sell was pressed once (the next press sells)


func _init(owner: FarmHud) -> void:
	hud = owner
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())   # (no box: the words float)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(col)
	_title = FloatText.label("", 20)
	col.add_child(_title)
	_line = FloatText.label("", 16, UiTheme.color("float_line"))
	var line_row := HBoxContainer.new()   # (a clock before a "Ready in" line: the owner's pick A, 12 Dec)
	line_row.alignment = BoxContainer.ALIGNMENT_CENTER
	line_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clock = UiIcon.make("clock", UiTheme.font(16) * CLOCK_SHARE)
	_clock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line_row.add_child(_clock)
	line_row.add_child(_line)
	col.add_child(line_row)
	_costs = HBoxContainer.new()
	_costs.alignment = BoxContainer.ALIGNMENT_CENTER
	_costs.add_theme_constant_override("separation", int(UiTheme.size("hud_gap") * 0.5))
	_costs.visible = false
	col.add_child(_costs)
	_takes = FloatText.label("", 16, UiTheme.color("float_line"))
	_takes.visible = false
	col.add_child(_takes)
	_open = FloatText.action("info", tr("BUBBLE_OPEN"))
	_open.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_open.pressed.connect(func() -> void:
		var uid := _uid
		close()
		hud.show_building(uid))
	_act = FloatText.action("feed", "")
	_act.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_act.pressed.connect(func() -> void:
		var deed := repair_of(_rusty) if _rusty != "" else action_of(Game.object_by_uid(_uid))
		close()
		if not deed.is_empty():
			(deed["do"] as Callable).call())
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	buttons.add_child(_act)
	buttons.add_child(_open)
	col.add_child(buttons)
	# The thing's own buttons (owner's pick, 2 Dec, Hay Day's and Township's way): no tool to pick first.
	_things = HBoxContainer.new()
	_things.alignment = BoxContainer.ALIGNMENT_CENTER
	_things.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	for t: Array in [["move", "move", "BUBBLE_MOVE"], ["turn", "turn", "TURN"], ["another", "plus", "ANOTHER"],
			["store", "barn", "TOOL_STORE"], ["sell", "tag", "TOOL_SELL"], ["clear", "hoe", "BUBBLE_CLEAR"],
			["speed", "ad", "AD_SPEED"]]:
		var key := str(t[0])
		var words := tr(str(t[2]))
		if key == "speed":   # (watch an ad: sooner by ads.speed_minutes, AdOffers)
			words = words % Balance.i("ads.speed_minutes")
		var a := FloatText.action(str(t[1]), words, UiTheme.size("toggle_size") * 0.8)
		a.name = "Thing_" + key   # not-ui (a node's name)
		a.pressed.connect(func() -> void: _do_thing(key))
		_things.add_child(a)
		_thing_buttons[key] = a
	col.add_child(_things)
	visible = false


## What the thing's buttons show for the thing (or plot) tapped: each only where its verdict allows.
func _show_things(uid: int) -> void:
	for k: String in _thing_buttons:
		(_thing_buttons[k] as Control).visible = false
	(_thing_buttons["speed"] as Control).visible = uid != -1 and Game.offers.speed_shown(uid)
	if uid <= -2:   # (a plot: its key, -2 - its index)
		(_thing_buttons["clear"] as Control).visible = Game.field.can_clear_plot(-2 - uid)
	elif uid >= 0:
		var o := Game.object_by_uid(uid)
		if not o.is_empty() and not o.get("stray", false):
			(_thing_buttons["move"] as Control).visible = Game.buildings.can_move(o).ok()
			(_thing_buttons["turn"] as Control).visible = Game.buildings.can_rotate(o).ok() \
				and Game.buildings.can_move(o).ok()
			(_thing_buttons["another"] as Control).visible = can_buy_another(o)
			(_thing_buttons["store"] as Control).visible = Game.buildings.can_store(o).ok()
			(_thing_buttons["sell"] as Control).visible = Game.buildings.can_sell(o).ok()
	_things.visible = _thing_buttons.values().any(func(c: Control) -> bool: return c.visible)


## Whether the bubble offers another like decoration `o`: one the player can buy now (its level, limit and
## price: BuildingSystem.can_buy). A colour of a decoration repeats that colour.
static func can_buy_another(o: Dictionary) -> bool:
	return str(Game.item_data(str(o.get("id", ""))).get("kind", "")) == "decor" \
		and Game.buildings.can_buy(str(o["id"])).ok()


func _do_thing(key: String) -> void:
	var uid := _uid
	var grid := hud.grid
	if key == "sell" and _sell_armed != uid and not Game.buildings.sell_asks(Game.object_by_uid(uid)):
		# (a sale asks once: the button's second press sells; one worth keeping asks "Are you sure?" in a box: SellCheck)
		_sell_armed = uid
		var o0 := Game.object_by_uid(uid)
		_line.text = UiTheme.tidy(tr("BUBBLE_SELL_AGAIN") % UiTheme.number(Game.sell_value(o0)))
		_line.visible = true
		_clock.visible = false
		_left = SHOW_FOR_OFFER
		Feedback.moment("tap")
		return
	_sell_armed = -1
	close()
	if grid == null:
		return
	if key == "clear":
		grid.try_clear(-2 - uid)
		return
	if key == "speed":
		Game.offers.watch_speed(uid)
		return
	var o := Game.object_by_uid(uid)
	if o.is_empty():
		return
	match key:
		"move":
			grid.start_placing(str(o["id"]), uid)
		"another":
			grid.placement.hold_like(o)
			grid.start_placing(str(o["id"]))
		"turn":
			Feedback.moment("snap" if Game.edits.turn(uid) else "error")
		"store":
			Feedback.moment("place" if Game.edits.store(uid) else "error")
		"sell":
			grid.try_sell(o)


## Shows `title` and `line` over grid point `at`; `uid` the thing (-1: a plot), offering its panel when it has one.
func show_at(at: Vector2, title: String, line: String, uid: int) -> void:
	_uid = uid
	_rusty = ""
	var o := Game.object_by_uid(uid) if uid >= 0 else {}
	_present(at, title, line, has_panel(o), action_of(o))
	_sell_armed = -1
	_show_things(uid)
	reset_size()


## Offers the repair of rusty vehicle `id` over grid point `at` (its rust sign was tapped; docs/WEAR.md): what it
## costs and how long it takes, and the one button that starts it. Nothing more: the vehicle's own bubble and
## sheet are a tap on the vehicle.
func show_repair(at: Vector2, id: String) -> void:
	var uid := WearSystem.uid_of(id)
	if uid >= 0:
		_show_wear_repair(at, uid, id)
		return
	var cost := Game.wear.vehicle_repair_cost(id)
	if cost.is_empty():
		return
	_uid = -1
	_rusty = id
	_present(at, str(Game.item_data(id)["name"]), "", false, repair_of(id))
	_offer(int(cost["coins"]), {}, int(cost["seconds"]))


## A worn building's repair (docs/WEAR.md): how worn it is, then what the repair costs, each thing a tile of its
## own (coins, each material, short ones marked), how long it takes, and the one button. Being repaired, it says
## how long is left and offers nothing.
func _show_wear_repair(at: Vector2, uid: int, key: String) -> void:
	var o := Game.object_by_uid(uid)
	if o.is_empty():
		return
	_uid = -1
	_rusty = key
	if Game.wear.repairing(uid):
		_present(at, Game.name_of(str(o["id"])),
			tr("WEAR_REPAIR_LEFT") % FarmGrid.format_duration(Game.wear.repair_left(uid)), false, {})
		return
	var cost := Game.wear.repair_cost(uid)
	if cost.is_empty():
		return
	_present(at, Game.name_of(str(o["id"])), tr("WEAR_LEVEL") % [Game.wear.level_of(o), Game.wear.max_level()],
		false, repair_of(key))
	_offer(int(cost["coins"]), cost["materials"], int(cost["seconds"]))


## Adds what the bubble's offer costs under its words: `coins`, each of `materials` ({item id: count}) and the
## time it takes, the things as the kit's count tiles (one the farm is short of wears the red count).
func _offer(coins: int, materials: Dictionary, seconds: int) -> void:
	_costs.add_child(UiKit.count_tile(UiIcon.make("coin"), UiTheme.number(coins), "", Game.coins < coins))
	for part: String in materials:
		var need := int(materials[part])
		var have := int(Game.parts.get(part, 0))
		# (What the farm has of what it needs, as a recipe's tiles say it: "2/3".)
		_costs.add_child(UiKit.count_tile(ItemIcons.of(part), "%d/%d" % [mini(have, need), need], "", have < need))
		(_costs.get_child(-1) as Control).tooltip_text = Game.name_of(part)
	_costs.visible = true
	_takes.text = UiTheme.tidy(tr("WEAR_REPAIR_TAKES") % FarmGrid.format_duration(seconds))
	_takes.visible = true
	_left = SHOW_FOR_OFFER
	reset_size()
	_follow()


## The bubble itself: `title` and `line` over `at`, with the button to its panel (`open`) and the one for `deed`
## (see action_of; {} for none).
func _present(at: Vector2, title: String, line: String, open: bool, deed: Dictionary) -> void:
	_at = at
	_title.text = UiTheme.tidy(title)
	_line.text = UiTheme.tidy(line)
	# A long word (a reason something can't be done) wraps at a set width; a name stays on one line.
	var long := title.length() > WRAP_AFTER
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if long else TextServer.AUTOWRAP_OFF
	_title.custom_minimum_size.x = UiTheme.size("bubble_width") if long else 0.0
	_line.visible = line != ""
	var ready_words := tr("BUBBLE_READY_IN").get_slice("%s", 0)
	_clock.visible = _line.visible and ready_words != "" and line.begins_with(ready_words)
	for tile in _costs.get_children():   # (an offer's price is added after: _offer)
		_costs.remove_child(tile)
		tile.queue_free()
	_costs.visible = false
	_takes.visible = false
	_open.visible = open
	_act.visible = not deed.is_empty()
	if _act.visible:   # (its picture says what; its words are its long-press name)
		(_act.get_meta("icon") as UiIcon).kind = str(deed["icon"])
		_act.tooltip_text = str(deed["words"])   # (its long-press name: UiKit.long_press_name reads it)
	_left = SHOW_FOR_ACTION if _open.visible or _act.visible else SHOW_FOR
	# Comes in afresh for each thing tapped, in the interface's one motion, rising a little into place (its place
	# is kept by _follow; the rise is an offset that eases off).
	UiFx.open_with(self, _look, true)
	reset_size()
	_follow()


func close() -> void:
	UiFx.close(self)   # (it fades out, still following its thing)
	_uid = -1
	_rusty = ""


func _look(share: float) -> void:
	_rise = FloatText.RISE * (1.0 - share)
	modulate.a = share
	_follow()


## Whether a placed thing has a panel worth opening from its bubble: a building (its yard, its recipes, its
## level), a young one or a bloom (what it needs, buying more), a vehicle (its fuel). An animal or a tree has
## nothing more than its bubble says; feeding is the bubble's own button (`action_of`).
static func has_panel(o: Dictionary) -> bool:
	if o.is_empty() or Game.kind_of(o) in ["decor", "animal", "tree"]:
		return false
	return (Game.is_building_item(str(o["id"])) or Game.nurture.is_young(o) or Game.kind_of(o) in ["bloom", "vehicle"]
		or Game.nurture.supply_for(o) != "")


## The one thing to do for `o` right from its bubble, as {"words", "do"}, or {}: expand a building that can grow
## now, or feed a hungry animal or home with the best feed in the Barn, for more coins (the first effect),
## queued for the farmer as any farm work.
static func action_of(o: Dictionary) -> Dictionary:
	if o.is_empty():
		return {}
	var uid := int(o["uid"])
	if Game.is_building_item(str(o["id"])) and not Game.under_construction(o) and Game.buildings.can_expand(o).ok():
		# A building that can grow now (its parts in, the coins there): Expand, right from its bubble.
		return {"words": TranslationServer.translate("EXPAND"), "icon": "up",
			"do": func() -> void: Game.land.upgrade_building(uid)}
	if not Game.feeds.is_feedable(o) or not Game.feeds.effect_of(o).is_empty():
		return {}
	var best := Game.feeds.best_feed_for(o)
	if best.is_empty():
		return {}
	return {"words": TranslationServer.translate("BUBBLE_FEED"), "icon": "feed", "do": func() -> void:
		Game.player.enqueue({"kind": "feed", "uid": uid, "feed": best["feed"], "rich": best["rich"]})}


## The repair of rusty vehicle `id` as a bubble's one thing to do (as action_of): it starts now, for coins.
static func repair_of(id: String) -> Dictionary:
	var uid := WearSystem.uid_of(id)
	return {"words": TranslationServer.translate("WEAR_REPAIR"), "icon": "repair", "do": func() -> void:
		if uid >= 0:
			if not Game.wear.repair(uid):
				Game.message.emit(Game.wear.repair_short(uid))
		elif not Game.wear.repair_vehicle(id):
			Game.message.emit(TranslationServer.translate("WEAR_REPAIR_NO_COINS"))}


func _process(delta: float) -> void:
	if not visible:
		return
	_left -= delta
	if (_left <= 0.0 or Game.modal_open) and UiFx.is_open(self):
		close()
	_follow()


func _follow() -> void:
	if not to_screen.is_valid():
		return
	var p: Vector2 = to_screen.call(_at)
	# (screen space: the HUD root may sit inside safe insets)
	var at := p - Vector2(size.x / 2.0, size.y + GAP - _rise)
	var view := get_viewport().get_visible_rect().grow(-EDGE)
	if at.y < view.position.y:   # (no room above a thing at the top: it shows below it)
		at.y = p.y + GAP + _rise
	at.x = clampf(at.x, view.position.x, maxf(view.position.x, view.end.x - size.x))
	at.y = clampf(at.y, view.position.y, maxf(view.position.y, view.end.y - size.y))
	global_position = at
