class_name HudDoors
extends RefCounted
## The player's card and the feature doors (owner's pick A, 2 Dec, after Township and Gardenscapes): at the top
## left, under the money, the farmer's picture, level and VIP on one card (a tap opens the farm hub); under it
## doors, each with its count or timer: the daily gift, the quests, the Farm Pass (a ring: how far into its next
## tier, gold once premium), VIP (a crown, while VIP runs) and a free gift (while an ad can be watched). While the
## guided start runs, its own goal face stands there instead (one thing at a time).

const REFRESH := 1.0   # seconds between looks at the counts and timers
const PORTRAIT := 0.9  # the picture on the card, as a share of a goal face
const RING_WIDTH := 4.0  # the Pass door's progress ring
const RING_POINTS := 48

var hud: FarmHud
var card: Button
var column: VFlowContainer
var doors := {}        # door key -> its button ("daily", "quests", "pass", "vip", "free")
var _badges := {}      # door key -> its count badge (a Label inside a dot)
var _timers := {}      # door key -> its timer words
var _vip: Label
var _ring: Control           # the Pass door's progress ring
var _ring_share := 0.0
var _ring_gold := false
var _level: Label
var _face_at: HBoxContainer   # the card's row (its first child the framed face, made again when it changes)
var _face_key := ""


func _init(owner: FarmHud) -> void:
	hud = owner


## The player's card, at the head of the doors' column.
func player_card() -> Button:
	card = Button.new()
	card.name = "PlayerCard"   # not-ui (a node's name)
	card.focus_mode = Control.FOCUS_NONE
	var pill := UiKit.meter_box(UiTheme.color("paper"), UiTheme.color("card_edge"))
	for st in ["normal", "hover", "pressed", "focus"]:
		card.add_theme_stylebox_override(st, pill)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.add_child(row)
	var px := UiTheme.size("goal_face") * PORTRAIT
	_face_at = row
	_put_face(px)
	_level = BookPanel.text("", UiTheme.CAPTION, UiTheme.color("ink"))
	_level.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_level.autowrap_mode = TextServer.AUTOWRAP_OFF
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_constant_override("separation", 0)
	var under := VBoxContainer.new()   # (no name on the card: the top row has no room for one, the hub shows it)
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	under.add_theme_constant_override("separation", 0)
	under.add_child(_level)
	_level.visible = false   # (owner, 4 Dec: the level is the star by the XP bar; said once)
	_vip = BookPanel.text("", UiTheme.CAPTION, UiTheme.color("accent_text"))
	_vip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vip.autowrap_mode = TextServer.AUTOWRAP_OFF
	_vip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var vip_box := StyleBoxFlat.new()
	vip_box.bg_color = UiTheme.color("vip")
	vip_box.set_corner_radius_all(int(UiTheme.size("button_radius")))
	vip_box.content_margin_left = UiTheme.size("hud_gap")
	vip_box.content_margin_right = UiTheme.size("hud_gap")
	_vip.add_theme_stylebox_override("normal", vip_box)
	under.add_child(_vip)
	words.add_child(under)
	row.add_child(words)
	var pad := Control.new()
	pad.custom_minimum_size.x = UiTheme.size("hud_gap")
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pad)
	card.custom_minimum_size = Vector2(0, px + UiTheme.size("hud_gap"))
	card.pressed.connect(func() -> void: hud.show_hub())
	UiFx.press_bounce(card)
	return card


func _put_face(px: float) -> void:
	_face_key = "%s|%s" % [Game.player.look.get("body", ""), HudHub.frame_now().get("id", "")]
	var face := HudHub.framed(px, HudHub.frame_now())
	face.name = "Face"   # not-ui
	var old := _face_at.get_node_or_null("Face")   # not-ui (a node name)
	if old != null:
		_face_at.remove_child(old)
		old.queue_free()
	_face_at.add_child(face)
	_face_at.move_child(face, 0)


## The doors' column, under the top row at the left.
func build(root: Control) -> void:
	var margin := UiTheme.size("hud_margin")
	# The doors keep to the room between the meters and the bottom row: on a short screen they fold into a second
	# column inward, never over the buttons under them (a tester, 8 Dec).
	column = VFlowContainer.new()
	column.name = "Doors"   # not-ui
	column.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	column.offset_left = margin
	column.offset_top = UiTheme.size("top_height") + margin + UiTheme.size("hud_gap")
	column.offset_bottom = -(UiTheme.size("bottom_height") + margin + UiTheme.size("hud_gap"))
	column.add_theme_constant_override("v_separation", int(UiTheme.size("row_gap")))
	column.add_theme_constant_override("h_separation", int(UiTheme.size("row_gap")))
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(column)
	column.add_child(player_card())   # (first, over the doors: the top row has no room left at 1024 wide)
	_door("daily", "calendar", "DOOR_DAILY", func() -> void: hud.login.view())
	_door("quests", "star", "DOOR_QUESTS", func() -> void: hud.show_quests())
	_door("pass", "ticket", "DOOR_PASS", func() -> void: PassPage.open(hud))
	_pass_ring()
	_door("vip", "crown", "DOOR_VIP", func() -> void: hud.show_hub("rewards"))
	_door("free", "ad", "DOOR_FREE", func() -> void: Game.offers.watch_gift())
	if hud.goals.column != null:   # (the guided start's face, under the card)
		hud.goals.column.position.y += UiTheme.size("goal_face") + UiTheme.size("row_gap")
	var tick := Timer.new()
	tick.wait_time = REFRESH
	tick.autostart = true
	tick.timeout.connect(refresh)
	column.add_child(tick)
	refresh()


func _door(key: String, icon: String, words: String, open: Callable) -> void:
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 0)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var b := UiKit.icon_button(icon, UiTheme.size("button_size"))
	b.name = "Door_" + key   # not-ui (a node's name: the guide and tests find it)
	b.pressed.connect(func() -> void:
		Feedback.moment("tap")
		open.call())
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(b)
	var label := BookPanel.text(tr(words), UiTheme.CAPTION, UiTheme.color("hud_hint"))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.add_theme_color_override("font_shadow_color", UiTheme.color("bar_text_shadow"))
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(label)
	column.add_child(stack)
	doors[key] = b
	_badges[key] = UiKit.count_badge(b)
	_timers[key] = label


## The card's words and each door's count, timer and whether it shows now.
func refresh() -> void:
	if not is_instance_valid(column):
		return
	var guided := HudGuide.guiding()
	column.visible = not hud.interface_hidden
	if is_instance_valid(card):
		_level.text = UiTheme.tidy(tr("PLAYER_LEVEL") % Game.level())
		_vip.visible = Game.vip.is_on() and Game.vip.level() > 0
		_vip.text = UiTheme.tidy(tr("PLAYER_VIP") % Game.vip.level())
		if _face_key != "%s|%s" % [Game.player.look.get("body", ""), HudHub.frame_now().get("id", "")]:
			_put_face(UiTheme.size("goal_face") * PORTRAIT)   # (a new picture or frame picked)
		var row := card.get_child(0) as Control   # (a button holds no size of its children: its row's, then)
		card.custom_minimum_size = row.get_combined_minimum_size().max(Vector2(0, card.custom_minimum_size.y))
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
	_show("vip", Game.vip.is_on(), "")
	if Game.vip.is_on():
		(_timers["vip"] as Label).text = UiTheme.tidy(tr("PLAYER_VIP") % Game.vip.level()) if Game.vip.level() > 0 \
			else tr("DOOR_VIP")
	_show("free", Game.offers.gift_shown(), "")
	if guided:   # (the card stays while the guided start runs; the doors wait, its goal face stands under the card)
		for key: String in doors:
			(doors[key] as Control).get_parent().visible = false


## The Pass door's ring: how far into the next tier, round the button; its rim gold once the premium lane is on.
func _pass_ring() -> void:
	_ring = Control.new()
	_ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.draw.connect(func() -> void:
		var c := _ring.size / 2.0
		var r := minf(c.x, c.y) + RING_WIDTH * 0.5
		_ring.draw_arc(c, r, 0.0, TAU, RING_POINTS, UiTheme.color("pass_gold") if _ring_gold
			else UiTheme.color("pass_wood"), RING_WIDTH * (1.4 if _ring_gold else 1.0), true)
		if _ring_share > 0.0:
			_ring.draw_arc(c, r, -PI / 2.0, -PI / 2.0 + TAU * _ring_share, RING_POINTS,
				UiTheme.color("pass_gold_light") if _ring_gold else UiTheme.color("pass_leaf_colour"), RING_WIDTH, true))
	(doors["pass"] as Control).add_child(_ring)
	(doors["pass"] as Control).move_child(_ring, 0)


func _show(key: String, on: bool, badge: String) -> void:
	var b: Control = doors[key]
	b.get_parent().visible = on
	var dot := (_badges[key] as Label).get_parent() as Control
	dot.visible = badge != ""
	(_badges[key] as Label).text = badge
