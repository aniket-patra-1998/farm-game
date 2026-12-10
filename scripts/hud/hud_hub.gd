class_name HudHub
extends Control
## The farm hub (owner's pick, round two, 2 Dec; the profile Gardenscapes, Hey Chef and Dragon Mania Legends open
## from the avatar at the top left): a compact paper pop-up over the farm, never the whole screen. Tabs:
## Me (picture, frame, name, level; VIP, the daily gift's week and the Farm Pass as cards that open their pages;
## the farm in numbers), Rewards (the VIP page: benefits and how to get points), Trophies (ribbons, collections,
## mastery), Account (settings, the farm's id). Frames unlock with level, VIP and the pass (Balance profile.frames).

const TABS := [["me", "HUB_ME"], ["rewards", "HUB_REWARDS"], ["trophies", "HUB_TROPHIES"], ["account", "HUB_ACCOUNT"]]
const WIDTH_SHARE := 0.62
const MOST_WIDTH := 860.0
const HEIGHT_SHARE := 0.8
const FACE := 2.0          # the big picture, in goal faces
## The farm in numbers: [stat (RibbonsSystem), words key].
const STATS := [["harvests", "HUB_STAT_HARVESTS"], ["crafted", "HUB_STAT_CRAFTED"],
	["neighbours_helped", "HUB_STAT_HELPED"], ["finds", "HUB_STAT_FINDS"], ["mastery_stars", "HUB_STAT_STARS"],
	["collections_traded", "HUB_STAT_SETS"]]

var hud: FarmHud
var tab := "me"
var _catch: Control
var _box: PanelContainer
var _tabs: HBoxContainer
var _page: VBoxContainer
var _scroll: ScrollContainer


func _init(owner: FarmHud) -> void:
	hud = owner
	name = "Hub"   # not-ui
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	theme = UiKit.paper_theme()
	_catch = ColorRect.new()
	(_catch as ColorRect).color = Color(0, 0, 0, HudMoments.DIM)
	_catch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_catch.mouse_filter = Control.MOUSE_FILTER_STOP
	_catch.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			close())
	add_child(_catch)
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(middle)
	_box = PanelContainer.new()
	UiKit.paper(_box, UiTheme.size("section_gap"), false)
	middle.add_child(_box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", int(UiTheme.size("row_gap")))
	_box.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	var title := BookPanel.text(tr("HUB_TITLE"), UiTheme.TITLE, BookPanel.HEAD)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	var plate := UiKit.title_plate()   # (words stand on paper over the sky: docs/UI.md)
	plate.add_child(title)
	head.add_child(plate)
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", int(UiTheme.size("hud_gap") * 0.5))
	_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(_tabs)
	var shut := UiKit.close_button()
	shut.pressed.connect(close)
	head.add_child(shut)
	col.add_child(head)
	SkyBand.under(_box, head)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_scroll)
	_page = VBoxContainer.new()
	_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page.add_theme_constant_override("separation", int(UiTheme.size("row_gap")))
	_scroll.add_child(_page)


func _exit_tree() -> void:
	if visible:
		Game.modal_open = false


func is_open() -> bool:
	return visible and UiFx.is_open(self)


func open(to := "me") -> void:
	tab = to
	hud.close_panels()
	Game.modal_open = true
	_fill()
	UiFx.open_with(self, UiFx.fade_look(self), true)
	Feedback.moment("tap")


func close() -> void:
	if not visible:
		return
	Game.modal_open = false
	UiFx.close(self)


func _fill() -> void:
	var view := get_viewport_rect().size
	var wide := minf(view.x * WIDTH_SHARE, MOST_WIDTH)
	_box.custom_minimum_size.x = wide
	_scroll.custom_minimum_size = Vector2(wide - 2.0 * UiTheme.size("section_gap"), 0)
	for c in _tabs.get_children():
		_tabs.remove_child(c)
		c.queue_free()
	for t: Array in TABS:
		var k := str(t[0])
		var chip := UiKit.chip_button(tr(str(t[1])), k == tab)
		chip.name = "HubTab_" + k   # not-ui
		chip.pressed.connect(func() -> void:
			tab = k
			_fill())
		_tabs.add_child(chip)
	for c in _page.get_children():
		_page.remove_child(c)
		c.queue_free()
	match tab:
		"rewards":
			hud.barn.build_vip(_page)
		"trophies":
			_trophies()
		"account":
			_account()
		_:
			_me()
	_scroll.custom_minimum_size.y = UiTheme.size("goal_face") * FACE
	_fit.call_deferred()


## As tall as its page, up to most of the screen (measured once laid out: wrapping words know their width then).
func _fit() -> void:
	await get_tree().process_frame
	var view := get_viewport_rect().size
	_scroll.custom_minimum_size.y = clampf(_page.get_combined_minimum_size().y, UiTheme.size("goal_face") * FACE,
		view.y * HEIGHT_SHARE - UiTheme.size("top_height"))
	_box.size = _box.get_combined_minimum_size()


## The farmer's face as the game draws it (the picture the Settings' choice names).
static func face_look() -> Dictionary:
	var face := Game.player.look.duplicate()
	var kind := str(face.get("body", "a"))
	face["style"] = HudSettings.FARMER_STYLES.get(kind, "short")
	face["portrait"] = HudSettings.FARMER_PICTURES.get(kind, "farmer_boy")
	return face


## The frames: [{id, color, level?, vip?, pass?}] (Balance profile.frames), and whether one is open to the farm.
static func frames() -> Array:
	return Balance.a("profile.frames")


static func frame_open(f: Dictionary) -> bool:
	if Game.level() < int(f.get("level", 0)):
		return false
	if int(f.get("vip", 0)) > 0 and (not Game.vip.is_on() or Game.vip.level() < int(f.get("vip", 0))):
		return false
	if bool(f.get("pass", false)) and Game.farm_pass.reached() < Game.farm_pass.tiers():
		return false
	return true


## The frame the player wears: theirs if still open, else the first.
static func frame_now() -> Dictionary:
	var all := frames()
	for f: Dictionary in all:
		if str(f["id"]) == Game.player.frame and frame_open(f):
			return f
	return all[0] if not all.is_empty() else {"id": "", "color": "#c9a46a"}


## The face in its frame (a ring of the frame's colour), `px` across.
static func framed(px: float, f: Dictionary) -> Control:
	var ring := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiTheme.color("portrait_back")
	sb.border_color = Color.html(str(f.get("color", "#c9a46a")))
	sb.set_border_width_all(int(px * 0.06))
	sb.set_corner_radius_all(int(px))
	ring.add_theme_stylebox_override("panel", sb)
	ring.custom_minimum_size = Vector2(px, px)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var face := PortraitIcon.of(face_look(), px * 0.86)
	face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ring.add_child(face)
	return ring


func _me() -> void:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", int(UiTheme.size("section_gap")))
	top.add_child(framed(UiTheme.size("goal_face") * FACE, frame_now()))
	var who := VBoxContainer.new()
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.add_theme_constant_override("separation", int(UiTheme.size("hud_gap") * 0.5))
	var name := Game.player.farmer_name if Game.player.farmer_name != "" else tr("MY_FARMER")
	who.add_child(BookPanel.text(UiTheme.tidy(name), UiTheme.HEADING, BookPanel.HEAD))
	if Game.landmarks.title() != "":   # (a finished landmark's title: a tap wears the next one earned)
		var worn := UiKit.quiet_button(tr(Game.landmarks.title()), BookPanel.font_px(UiTheme.BODY))
		worn.name = "Title"   # not-ui (a node's name)
		worn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		worn.pressed.connect(func() -> void:
			Game.landmarks.next_title()
			hud.refresh_panels())
		who.add_child(worn)
	who.add_child(BookPanel.text(UiTheme.tidy(tr("HUB_FARM_LINE") % [HudTop.farm_name(), Game.level()]),
		UiTheme.BODY, BookPanel.SOFT))
	var pick := HBoxContainer.new()   # (the frames: tap one open to wear it; a locked one says what opens it)
	pick.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	for f: Dictionary in frames():
		var open_f := frame_open(f)
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2.ONE * UiTheme.size("button_size") * 0.75
		var dot := StyleBoxFlat.new()
		dot.bg_color = Color(0, 0, 0, 0)
		dot.border_color = Color.html(str(f["color"]))
		dot.set_border_width_all(int(UiTheme.size("button_size") * 0.1))
		dot.set_corner_radius_all(int(UiTheme.size("button_size")))
		if str(f["id"]) == str(frame_now()["id"]):
			dot.bg_color = Color.html(str(f["color"])).lightened(0.6)
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(st, dot)
		b.modulate.a = 1.0 if open_f else 0.4
		var fid := str(f["id"])
		b.pressed.connect(func() -> void:
			if frame_open(f):
				Game.player.frame = fid
				Game.queue_save()
				_fill()
			else:
				hud.show_message(_frame_lock(f)))
		pick.add_child(b)
	who.add_child(pick)
	var edit := UiKit.quiet_button(tr("HUB_EDIT"), BookPanel.font_px(UiTheme.BODY))
	edit.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	edit.pressed.connect(func() -> void:
		close()
		hud.show_settings())
	who.add_child(edit)
	top.add_child(who)
	_page.add_child(top)
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	if Game.vip.is_on():
		cards.add_child(_card(tr("PLAYER_VIP") % Game.vip.level(), tr("HUB_VIP_LINE") % [UiTheme.number(Game.vip.points),
			UiTheme.number(Game.vip.next_level_points())], func() -> void:
				tab = "rewards"
				_fill()))
	cards.add_child(_card(tr("HUB_DAILY") % [Game.daily.login_day, DailySystem.CALENDAR],
		tr("HUB_DAILY_READY") if Game.daily.gift_waiting else tr("HUB_DAILY_DONE"), func() -> void:
			close()
			hud.login.view()))
	if Game.goals.active() and Game.farm_pass != null:
		cards.add_child(_card(tr("HUB_PASS") % Game.farm_pass.reached(), tr("DOOR_PASS_LEFT") % FarmPass.days_left(),
			func() -> void:
				close()
				PassPage.open(hud)))
	_page.add_child(cards)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", int(UiTheme.size("hud_gap")))
	grid.add_theme_constant_override("v_separation", int(UiTheme.size("hud_gap")))
	for s: Array in STATS:
		var box := VBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_theme_constant_override("separation", 0)
		var n := BookPanel.text(UiTheme.number(int(Game.ribbons.stat(str(s[0])))), UiTheme.HEADING, BookPanel.HEAD)
		n.autowrap_mode = TextServer.AUTOWRAP_OFF
		box.add_child(n)
		var w := BookPanel.text(tr(str(s[1])), UiTheme.CAPTION, BookPanel.SOFT)
		w.autowrap_mode = TextServer.AUTOWRAP_OFF
		box.add_child(w)
		grid.add_child(box)
	_page.add_child(grid)


## A card on the Me page: a title, a line, the whole card a button to its page.
func _card(title: String, line: String, go: Callable) -> Control:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := UiKit.card_box("card_face")
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, sb)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = UiTheme.size("hud_gap")
	col.offset_top = UiTheme.size("hud_gap") * 0.5
	col.add_theme_constant_override("separation", 0)
	var t := BookPanel.text(UiTheme.tidy(title), UiTheme.BODY, BookPanel.HEAD)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(t)
	var l := BookPanel.text(UiTheme.tidy(line), UiTheme.CAPTION, BookPanel.SOFT)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(l)
	b.add_child(col)
	b.custom_minimum_size.y = UiTheme.size("panel_button_height") * 1.4
	b.pressed.connect(go)
	UiFx.press_bounce(b)
	return b


func _frame_lock(f: Dictionary) -> String:
	if int(f.get("vip", 0)) > 0:
		return tr("HUB_FRAME_VIP") % int(f["vip"])
	if bool(f.get("pass", false)):
		return tr("HUB_FRAME_PASS")
	return tr("HUB_FRAME_LEVEL") % int(f.get("level", 0))


func _trophies() -> void:
	var rows: Array = [[tr("RIBBONS"), tr("HUB_RIBBONS_LINE") % Game.ribbons.ribbon_tiers.values().filter(
		func(v: Variant) -> bool: return int(v) > 0).size(), func() -> void:
			close()
			hud.show_ribbons()],
		[tr("COLLECTIONS"), tr("HUB_SETS_LINE") % int(Game.ribbons.stat("collections_traded")), func() -> void:
			close()
			hud.show_collections()]]
	for r: Array in rows:
		_page.add_child(_card(str(r[0]), str(r[1]), r[2]))


func _account() -> void:
	_page.add_child(_card(tr("SETTINGS"), tr("HUB_SETTINGS_LINE"), func() -> void:
		close()
		hud.show_settings()))
	_page.add_child(BookPanel.text(tr("HUB_SAVED_HERE"), UiTheme.CAPTION, BookPanel.SOFT))
