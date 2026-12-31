class_name HudDoors
extends RefCounted
## The feature doors down the left (owner's pick A, 2 Dec; as tiles, his pick of 31 Dec), under the farmer's picture
## (PlayerBadge): each with its count or timer: the daily gift, the quests, the Farm Pass (its edge fills with how far
## into its next tier, gold once premium) and a free gift (while an ad can be watched: HudAds). VIP's own page is in
## the hub, a tap on the picture away. While the guided start runs, its goal face stands there instead.

const REFRESH := 1.0   # seconds between looks at the counts and timers
const RING_WIDTH := 4.0  # the Pass door's progress ring
const RING_POINTS := 48

var hud: FarmHud
var card: Button      # the farmer's picture (HudTop's)
var column: VFlowContainer
var doors := {}        # door key -> its button ("daily", "quests", "pass", "free")
var _badges := {}      # door key -> its count badge (a Label inside a dot)
var _timers := {}      # door key -> its timer words
var _ring: Control           # the Pass door's progress ring
var _ring_share := 0.0
var _ring_gold := false


func _init(owner: FarmHud) -> void:
	hud = owner


## The doors' column, under the top row at the left.
func build(root: Control) -> void:
	var margin := UiTheme.size("hud_margin")
	# The doors keep to the room between the meters and the bottom row: on a short screen they fold into a second
	# column inward, never over the buttons under them (a tester, 8 Dec).
	column = VFlowContainer.new()
	column.name = "Doors"   # not-ui
	column.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	column.offset_left = margin
	column.offset_top = HudTop.below()
	column.offset_bottom = -(UiTheme.size("tile") + margin + UiTheme.size("hud_gap"))
	column.add_theme_constant_override("v_separation", int(UiTheme.size("hud_gap") * 0.75))
	column.add_theme_constant_override("h_separation", int(UiTheme.size("row_gap")))
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(column)
	card = hud.top.xp
	_door("daily", "calendar", "DOOR_DAILY", func() -> void: hud.login.view())
	_door("quests", "star", "DOOR_QUESTS", func() -> void: hud.show_quests())
	_door("pass", "ticket", "DOOR_PASS", func() -> void: PassPage.open(hud))
	_pass_ring()
	_door("free", "ad", "DOOR_FREE", func() -> void: Game.offers.watch_gift())
	var tick := Timer.new()
	tick.wait_time = REFRESH
	tick.autostart = true
	tick.timeout.connect(refresh)
	column.add_child(tick)
	refresh()


func _door(key: String, icon: String, words: String, open: Callable) -> void:
	var tile := UiKit.tile(icon, tr(words), tr(words))
	var b: Button = tile.get_meta("button")
	b.name = "Door_" + key   # not-ui (a node's name: the guide and tests find it)
	b.pressed.connect(func() -> void:
		Feedback.moment("tap")
		open.call())
	column.add_child(tile)
	doors[key] = b
	_badges[key] = UiKit.count_badge(b)
	_timers[key] = tile.get_meta("words")


## A door's count (its words are the caller's).
func badge(key: String) -> Label:
	return _badges[key]


## The card's words and each door's count, timer and whether it shows now.
func refresh() -> void:
	if not is_instance_valid(column):
		return
	var guided := HudGuide.guiding()
	column.visible = not hud.interface_hidden
	hud.top.xp.show_player(Game.vip.level() if Game.vip.is_on() else 0)
	_show("daily", true, "!" if Game.daily.gift_waiting else "")
	var ready := Game.goals.open_keys().filter(func(k: String) -> bool: return Game.goals.is_done(k)).size()
	_show("quests", Game.goals.active(), UiTheme.number(ready) if ready > 0 else "")
	var pass_on := Game.goals.active() and Game.farm_pass != null
	_show("pass", pass_on, UiTheme.number(Game.farm_pass.waiting()) if pass_on and Game.farm_pass.waiting() > 0
		else "")
	if pass_on:
		(_timers["pass"] as Label).text = UiTheme.tidy(tr("DOOR_PASS_LEFT") % FarmPass.days_left())
	if pass_on:
		_ring_share = Game.farm_pass.share()
		_ring_gold = Game.farm_pass.premium
		_ring.queue_redraw()
	if guided:   # (the doors wait while the guided start runs: its goal face stands under the picture)
		for key: String in doors:
			(doors[key] as Control).visible = false


## The Pass door's edge: how far into the next tier, round the tile; gold once the premium lane is on.
func _pass_ring() -> void:
	_ring = Control.new()
	_ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.draw.connect(func() -> void:
		if _ring_share <= 0.0:
			return
		var line := UiKit.round_edge(Rect2(Vector2.ZERO, _ring.size).grow(-RING_WIDTH * 0.5),
			_ring.size.x * UiKit.TILE_ROUND, RING_POINTS)
		var last := maxi(int(line.size() * _ring_share), 2)
		_ring.draw_polyline(line.slice(0, last), UiTheme.color("pass_gold" if _ring_gold else "accent"), RING_WIDTH, true))
	(doors["pass"] as Control).add_child(_ring)
	(doors["pass"] as Control).move_child(_ring, 0)


func _show(key: String, on: bool, badge: String) -> void:
	var b: Control = doors[key]
	b.visible = on
	var dot := (_badges[key] as Label).get_parent() as Control
	dot.visible = badge != ""
	(_badges[key] as Label).text = badge
