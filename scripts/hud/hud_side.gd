class_name HudSide
extends RefCounted
## The right side of the screen (the owner's pick, 31 Dec): four tiles, the Market (the largest), the Barn, the Inbox
## and More, which holds the quieter doors (the collections, the ribbons, Settings: HudMore); and above the tools
## Repair all, Next ready and the whole-farm view. The order board's tile stands at the bottom left once orders open.

const SEEN := "seen"   # PlayerSettings section: what the player has already looked at (the menu's dots)
const READY_MOST := 99           # the Next ready count stops here ("99+")
const INBOX_CHECK := 300.0       # seconds between catching the neighbours' mail up (the inbox's count)

var hud: FarmHud
var menu: VFlowContainer
var zoom: HBoxContainer
var buttons := {}    # menu entry ("MARKET", "INBOX") -> its button (HudReveal shows them as goals need them)
var repair: Button   # Repair all: its price card (HudRepairs; hidden when nothing is worn)
var more: HudMore     # what the More tile folds out
var orders: Control   # the order board's tile, at the bottom left
var _more_tile: Control
var _more_dot: Label
var _ready: Button   # Next ready: goes to the nearest thing with something to take (hidden when nothing has)
var _ready_badge: Label   # how many there are
var _repair_badge: Label   # how many things are worn
var _badge: Label   # the inbox's count on the Neighbours button
var _orders_badge: Label   # the order board's crates ready to send
var _news := {}      # menu entry ("MARKET", "COLLECTIONS") -> its dot: something new inside


func _init(owner: FarmHud) -> void:
	hud = owner


func build(root: Control) -> void:
	var margin := UiTheme.size("hud_margin")
	var gap := UiTheme.size("hud_gap")

	# The menu keeps to the room between the meters and the zoom row: on a short screen (a phone held sideways,
	# its buttons a fingertip each) it folds into a second column inward, never over the tools (a tester, 8 Dec).
	menu = VFlowContainer.new()
	menu.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	menu.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	menu.reverse_fill = true
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.offset_right = -margin
	menu.offset_top = margin
	menu.offset_bottom = -(UiTheme.size("bottom_height") + margin + gap * 2.0 + UiTheme.size("zoom_size"))
	menu.add_theme_constant_override("v_separation", int(gap))
	menu.add_theme_constant_override("h_separation", int(gap))
	root.add_child(menu)
	_more_tile = UiKit.tile("gear", tr("MORE"), tr("MORE"))
	more = HudMore.new(_more_tile)
	(_more_tile.get_meta("button") as Button).pressed.connect(more.open)
	_more_dot = UiKit.count_badge(_more_tile.get_meta("button"))
	_more_dot.text = "!"   # not-ui (a sign, not a word)
	(_more_dot.get_parent() as Control).visible = false
	for entry: Array in [["market", "MARKET", hud.show_market], ["barn", "BARN", show_barn],
			["inbox", "INBOX", _show_neighbours], ["crate", "ORDERS", hud.show_orders],
			["album", "COLLECTIONS", hud.show_collections], ["ribbon", "RIBBONS", hud.show_ribbons],
			["gear", "SETTINGS", hud.show_settings]]:
		if (entry[1] == "COLLECTIONS" and not Release.on("collections")) or (entry[1] == "RIBBONS"
				and not Release.on("ribbons")):
			continue   # (not in this release: docs/V1.md)
		var words := tr(str(entry[1]))
		var tile := UiKit.tile(str(entry[0]), words, "" if entry[1] == "ORDERS" else words, entry[1] == "MARKET")
		var b: Button = tile.get_meta("button")
		b.pressed.connect(entry[2])
		if entry[1] in ["MARKET", "BARN", "INBOX"]:
			menu.add_child(tile)
		elif entry[1] == "ORDERS":
			orders = tile
		else:
			more.hold(tile)
			b.visibility_changed.connect(_show_more)
		buttons[str(entry[1])] = b
		if entry[1] in ["MARKET", "COLLECTIONS"]:
			var dot := UiKit.count_badge(b)
			dot.text = "!"   # not-ui (a sign, not a word)
			_news[entry[1]] = dot
			if entry[1] == "MARKET":
				b.pressed.connect(func() -> void:   # (opening the Market sees what is new in it)
					PlayerSettings.keep(SEEN, {"market_level": Game.level()})
					show_news())
		if entry[1] == "ORDERS":   # (the board: from its level; its count is the crates full and ready to send)
			_orders_badge = UiKit.count_badge(b)
			Game.inventory_changed.connect(show_orders_count)
			Game.leveled_up.connect(func(_l: int) -> void: show_orders_count())
			show_orders_count.call_deferred()
		if entry[1] == "INBOX":
			_badge = UiKit.count_badge(b)   # how many things wait in the inbox
			Game.inbox_changed.connect(show_inbox_count)
			show_inbox_count()
			var mail := Timer.new()   # the neighbours' mail comes in through the day
			mail.wait_time = INBOX_CHECK
			mail.autostart = true
			mail.timeout.connect(func() -> void: Game.social.settle())
			b.add_child(mail)
			Game.social.settle.call_deferred()

	menu.add_child(_more_tile)
	orders.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)   # (beside the boosts: HudHelpers)
	orders.grow_vertical = Control.GROW_DIRECTION_BEGIN
	orders.offset_left = margin + UiTheme.size("tile") + gap
	orders.offset_bottom = -margin
	root.add_child(orders)
	root.add_child(more)
	_show_more.call_deferred()
	Game.leveled_up.connect(func(_l: int) -> void: show_news())
	Game.collections_changed.connect(show_news)
	show_news.call_deferred()

	zoom = HBoxContainer.new()
	zoom.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	zoom.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	zoom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	zoom.offset_right = -margin
	zoom.offset_bottom = -(UiTheme.size("bottom_height") + margin + gap)
	zoom.add_theme_constant_override("separation", int(gap))
	root.add_child(zoom)
	# Repair all (our own touch; owner's pick B, 22 Dec): there only while something is worn, with how many.
	repair = _small("repair")
	repair.name = "RepairAll"   # not-ui (a node's name)
	repair.visible = false
	UiKit.long_press_name(repair, tr("REPAIR_ALL"))
	repair.pressed.connect(func() -> void: hud.show_repairs())
	zoom.add_child(repair)
	_repair_badge = UiKit.count_badge(repair)
	# Next ready (our own touch): one press goes to the nearest thing to collect or harvest, the next press to the
	# one after. It counts what is ready every couple of seconds, and is away when nothing is.
	_ready = _small("ready")
	_ready.pressed.connect(func() -> void:
		if hud.next_ready.is_valid():
			hud.next_ready.call()
		show_ready_count())
	zoom.add_child(_ready)
	_ready_badge = UiKit.count_badge(_ready)
	var count := Timer.new()
	count.wait_time = Balance.f("feel.ready_check_seconds")
	count.autostart = true
	count.timeout.connect(show_ready_count)
	count.timeout.connect(show_repair_count)
	_ready.add_child(count)
	show_ready_count.call_deferred()
	show_repair_count.call_deferred()
	# The whole farm in one press (pinching zooms in and out; on a computer, the wheel).
	var fit := _small("fit")
	fit.pressed.connect(func() -> void: hud.zoom_view(0.0))
	zoom.add_child(fit)


## A smaller tile, for the row over the tools.
static func _small(kind: String) -> Button:
	var side := UiTheme.size("zoom_size")
	var b := UiKit.icon_button(kind, side)
	UiKit.tile_face(b, side)
	return b


## More is there while anything it holds is.
func _show_more() -> void:
	if is_instance_valid(_more_tile):
		(_more_tile.get_meta("button") as Button).visible = more.holds_any()


## The farm's own Barn, opened.
func show_barn() -> void:
	for o: Dictionary in Game.objects:
		if str(Game.item_data(str(o.get("id", ""))).get("kind", "")) == "barn":
			hud.show_building(int(o["uid"]))
			return


## The dots on the menu: the Market has something new (unlocked since it was last opened), a collection can
## be traded in. Asked again when the level or the collections change.
func show_news() -> void:
	if not is_instance_valid(menu):   # (a HUD that has gone: the game's signals outlive it)
		return
	if _news.has("MARKET"):
		var fresh := _opened_since(int(PlayerSettings.value(SEEN, "market_level", Game.level())))
		(_news["MARKET"] as Label).get_parent().visible = fresh
		_glow(buttons.get("MARKET"), fresh)
	if _news.has("COLLECTIONS"):
		var full := false
		for coll in Game.collectibles.collections:
			full = full or Game.collectibles.can_trade_in(coll)
		(_news["COLLECTIONS"] as Label).get_parent().visible = full
		(_more_dot.get_parent() as Control).visible = full
		_glow(buttons.get("COLLECTIONS"), full)


## Whether the Market has opened anything between level `seen` and the farm's own.
func _opened_since(seen: int) -> bool:
	if seen >= Game.level():
		return false
	return Game.item_order.any(func(id: String) -> bool:
		var at := int(Game.item_data(id).get("unlock_level", 0))
		return at > seen and at <= Game.level() and Release.has(id))


## How many things are ready, on the Next ready button (the button is away when nothing is). Not counted while
## the interface is hidden: nobody is looking at the number.
func show_ready_count() -> void:
	if hud.grid == null or not zoom.is_visible_in_tree():
		return
	var n := hud.grid.ready_count()
	_ready.visible = n > 0 and Release.on("next_ready")   # (off in the first release: the owner's call)
	_ready_badge.text = str(mini(n, READY_MOST)) + ("+" if n > READY_MOST else "")   # not-ui


## How many things are worn, on the Repair all button (the button is away when none is).
func show_repair_count() -> void:
	if not is_instance_valid(repair) or not zoom.is_visible_in_tree():
		return
	var n := Game.wear.to_repair().size()
	repair.visible = n > 0
	_repair_badge.text = str(n)


## The order board's button: shown once orders open (OrderSystem.open), with the crates full and ready to send.
func show_orders_count() -> void:
	if not is_instance_valid(_orders_badge):   # (a HUD that has gone: the game's signals outlive it)
		return
	var b: Control = buttons.get("ORDERS")
	b.visible = Game.orders.open()
	var n := Game.orders.ready_count() if b.visible else 0
	_orders_badge.text = str(n)
	_orders_badge.get_parent().visible = n > 0
	_glow(b, n > 0)


## The inbox's count on the Neighbours button (hidden when nothing waits).
func show_inbox_count() -> void:
	if not is_instance_valid(_badge):   # (a HUD that has gone: the game's signals outlive it)
		return
	var n := Game.social.inbox.size()
	_badge.text = str(n)
	_badge.get_parent().visible = n > 0
	_glow(buttons.get("INBOX"), n > 0)


## A menu button's picture glows blue-white while something new waits behind it (the owner's pick C).
static func _glow(button: Variant, waiting: bool) -> void:
	var icon := UiKit.icon_of(button as Control) if button is Control else null
	if icon != null:
		icon.fresh = waiting


## The neighbours' button and faces open the one inbox (their mail and your farm's gifts).
func _show_neighbours() -> void:
	hud.show_inbox()


## What hides with the rest of the interface.
func hideable() -> Array[Control]:
	var out: Array[Control] = [menu, zoom, orders]
	return out
