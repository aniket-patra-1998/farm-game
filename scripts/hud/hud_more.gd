class_name HudMore
extends Control
## The "More" tile's fold-out (the owner's pick, 31 Dec: fewer buttons over the farm): the menu's quieter doors on a
## paper card beside it. A tap on one, or anywhere else, folds it away.

var card: PanelContainer
var row: HBoxContainer
var _by: Control   # the tile it opens beside


func _init(beside: Control) -> void:
	_by = beside
	name = "More"   # not-ui (a node's name)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	card = PanelContainer.new()
	UiKit.paper(card, UiTheme.size("section_gap"), false)
	add_child(card)
	row = HBoxContainer.new()
	row.add_theme_constant_override("separation", int(UiTheme.size("row_gap")))
	card.add_child(row)


## Puts `tile` (UiKit.tile) on the card; tapped, it folds the card away first.
func hold(tile: Control) -> void:
	row.add_child(tile)
	var words := tile.get_meta("words") as Label   # (on paper here, not over the farm)
	words.add_theme_color_override("font_color", UiTheme.color("ink"))
	words.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	(tile.get_meta("button") as Button).pressed.connect(shut)


## Whether anything on the card shows now (a new farm's doors come one by one: HudReveal).
func holds_any() -> bool:
	return row.get_children().any(func(t: Node) -> bool: return (t as Control).visible)


func is_open() -> bool:
	return UiFx.is_open(self)


func open() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.reset_size()
	var at := _by.get_global_rect()
	var gap := UiTheme.size("hud_gap")
	card.global_position = Vector2(at.position.x - card.size.x - gap,
		clampf(at.get_center().y - card.size.y / 2.0, gap, maxf(size.y - card.size.y - gap, gap)))
	UiFx.open(self, card)


func shut() -> void:
	if visible:
		UiFx.close(self)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		shut()
		accept_event()
