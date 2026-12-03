class_name AwayCard
extends PanelContainer
## "While you were away", as a card under the top bar when the farm opens (our own touch: FarmVille said nothing):
## a row for each kind of thing that happened (crops ripened, crops withered, things ready, things hungry, a stray
## waiting), and a press on a row takes the view to the nearest such thing (FarmHud.go_to). It is the reason to
## come back, put where the eye lands. It goes by itself after a while, at its cross, or when a row is pressed.
## Made once and kept; it is not a modal: the farm under it works.

const ICONS := {"ripe": "basket", "withered": "hoe", "ready": "ready", "hungry": "barn", "stray": "star"}
const WIDTH := 480.0
const GO := "›"              # not-ui: a row's "go there" mark
const ROW_HEIGHT := 52.0
const GAP_BELOW_BAR := 14.0

var hud: FarmHud
var _rows: VBoxContainer
var _left := 0.0             # seconds until it leaves by itself


func _init(owner: FarmHud) -> void:
	hud = owner
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	UiKit.paper(self, 14.0)
	theme = UiKit.paper_theme()
	anchor_left = 0.5
	anchor_right = 0.5
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	offset_top = FarmHud.top_h() + GAP_BELOW_BAR
	custom_minimum_size.x = WIDTH
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	add_child(column)
	var head := HBoxContainer.new()
	column.add_child(head)
	var title := Label.new()
	title.text = tr("AWAY_TITLE")
	title.add_theme_color_override("font_color", UiTheme.color("ink"))
	title.add_theme_font_size_override("font_size", UiTheme.font(UiTheme.TITLE))
	title.set_meta(&"title", true)   # (the card's one text larger than a heading)
	var plate := UiKit.title_plate()   # (words stand on paper over the sky: docs/UI.md)
	plate.add_child(title)
	head.add_child(plate)
	var room := Control.new()
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(room)
	var cross := UiKit.close_button()
	cross.pressed.connect(close)
	head.add_child(cross)
	SkyBand.under(self, head)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	column.add_child(_rows)
	UiKit.keep_fitted(self)   # (shrinks back when it holds fewer rows than last time)
	set_process(false)


## Shows the card for `rows` ([{kind, count}], AbsenceReport.items) with `notes` (plain lines) under them.
func open(rows: Array, notes: Array) -> void:
	for c in _rows.get_children():
		c.queue_free()
	for item: Dictionary in rows:
		_rows.add_child(_row(item))
	for text: String in notes:
		var note := Label.new()
		note.text = text
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.custom_minimum_size.x = WIDTH
		note.add_theme_color_override("font_color", UiTheme.color("soft"))
		note.add_theme_font_size_override("font_size", UiTheme.font(UiTheme.BODY))
		_rows.add_child(note)
	_left = Balance.f("feel.away_card_seconds")
	offset_top = FarmHud.top_h() + GAP_BELOW_BAR
	UiFx.open(self)   # (the interface's one motion: it fades and rises into place)
	set_process(true)


func close() -> void:
	set_process(false)
	UiFx.close(self)


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		close()


## One row: its picture, its words, and an arrow: a press goes to the nearest such thing.
func _row(item: Dictionary) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(WIDTH, ROW_HEIGHT)
	b.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = UiTheme.color("tab_face").darkened(0.08) if state.contains("pressed") else UiTheme.color("tab_face")
		sb.set_corner_radius_all(14)
		b.add_theme_stylebox_override(state, sb)
	var line := HBoxContainer.new()
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 12
	line.offset_right = -12
	line.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(line)
	var icon := UiIcon.make(str(ICONS.get(item["kind"], "star")), 30.0)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(icon)
	var words := Label.new()
	words.text = AbsenceReport.words(item)
	words.add_theme_color_override("font_color", UiTheme.color("ink"))
	words.add_theme_font_size_override("font_size", UiTheme.font(UiTheme.HEADING))
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.clip_text = true   # (a long line in another language is cut, not pushed out of the row)
	words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(words)
	var go := Label.new()
	go.text = GO
	go.add_theme_color_override("font_color", UiTheme.color("soft"))
	go.add_theme_font_size_override("font_size", UiTheme.font(UiTheme.HEADING))
	go.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(go)
	var kind := str(item["kind"])
	if kind == "withered":   # (one tap clears them all, plowed and ready to plant: owner's pick 2B, 29 Nov)
		go.visible = false
		var clear := UiKit.primary(hud.panel_button(tr("CLEAR_WITHERED")))
		clear.name = "ClearWithered"   # not-ui (a node's name)
		clear.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		clear.pressed.connect(func() -> void:
			Game.clear_withered()
			b.queue_free())
		line.add_child(clear)
	b.pressed.connect(func() -> void:
		Feedback.moment("tap")
		if hud.go_to.is_valid():
			hud.go_to.call(kind)
		close())
	UiFx.press_bounce(b)
	return b
