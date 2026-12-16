class_name LevelUpPopup
extends Control
## Full-screen level-up celebration: confetti, the new level on a prize rosette before the farm's own sky, the
## coin reward and everything that just unlocked. Laid wide, for a phone held sideways (the owner, 3 Dec): the
## picture at the left, the words and the button at the right. Levels reached together queue up.

const INK := Color("#3a2614")
const WIDE := 760.0          # the card, at most
const MOST_SHOWN := 12       # pictures of what's new, at most (two rows of six): the rest is one "+N more" chip
const ROSETTE := 190.0       # the rosette across..
const PICTURE := 250.0       # ..and the column of sky it stands in
const NUMBER := 0.5          # the level's figures, of the rosette's width
const CONFETTI := [
	Color("#ffd34d"),
	Color("#ff6b6b"),
	Color("#7ccf5a"),
	Color("#5bc0eb"),
	Color("#ff9ad5"),
	Color("#fbefd2")
]

var _queue: Array[int] = []
var _card: PanelContainer
var _level_label: Label
var _reward_label: Label
var _unlocks: HFlowContainer
var _unlock_title: Label
var _confetti_layer: Control
var _dim: ColorRect
var _center: CenterContainer   # (what moves as it opens: the card's holder, outside any container)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, 0.5)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)

	var center := CenterContainer.new()
	_center = center
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_card = PanelContainer.new()   # (on the panels' paper, as every card is: owner, 19 Nov, one panel style)
	UiKit.paper(_card, UiTheme.size("book_margin"))
	_card.theme = UiKit.paper_theme()
	center.add_child(_card)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(UiTheme.size("book_margin") * 2.0))
	_card.add_child(row)

	var picture := CenterContainer.new()
	picture.custom_minimum_size.x = PICTURE - UiTheme.size("book_margin")
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(picture)
	var rosette := Rosette.make(ROSETTE)
	picture.add_child(rosette)
	_level_label = _label("", UiTheme.DISPLAY, BookPanel.INK)
	_level_label.set_meta(&"title", true)   # (the big moment's number: the one text larger than a heading)
	_level_label.add_theme_font_override("font", UiTheme.heavy())
	_level_label.add_theme_font_size_override("font_size", int(ROSETTE * NUMBER * Rosette.MIDDLE))
	_level_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_level_label.size = Vector2(ROSETTE, ROSETTE)   # (over the ruffle's middle)
	rosette.add_child(_level_label)
	var sky := SkyBand.add_to(_card, UiKit.PAPER_RADIUS, func() -> float:
		return row.position.x + picture.position.x + picture.size.x + UiTheme.size("book_margin"), true)
	picture.resized.connect(sky.fit)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", int(UiTheme.size("row_gap")))
	row.add_child(col)

	var eyebrow := _label(tr("LEVEL_UP"), UiTheme.TITLE, BookPanel.INK)
	eyebrow.add_theme_font_override("font", UiTheme.heavy())
	col.add_child(eyebrow)

	_reward_label = _label("", UiTheme.HEADING, BookPanel.INK)
	col.add_child(_reward_label)

	_unlock_title = _label(tr("NEW_IN_THE_MARKET"), UiTheme.BODY, BookPanel.SOFT)
	col.add_child(_unlock_title)

	_unlocks = HFlowContainer.new()
	_unlocks.alignment = FlowContainer.ALIGNMENT_BEGIN
	_unlocks.add_theme_constant_override("h_separation", int(UiTheme.size("hud_gap")))
	_unlocks.add_theme_constant_override("v_separation", int(UiTheme.size("hud_gap")))
	col.add_child(_unlocks)

	var go := Button.new()
	go.text = tr("KEEP_FARMING")
	go.custom_minimum_size = Vector2(UiTheme.size("wide_button_width"), UiTheme.size("button_size"))
	go.focus_mode = Control.FOCUS_NONE
	go.size_flags_horizontal = Control.SIZE_SHRINK_END
	UiKit.primary(go)
	go.pressed.connect(_next)
	col.add_child(go)

	_confetti_layer = Control.new()
	_confetti_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confetti_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_confetti_layer)


func celebrate(lvl: int) -> void:
	_queue.append(lvl)
	if not UiFx.is_open(self):
		_show(_queue.pop_front())


func _show(lvl: int) -> void:
	Game.modal_open = true
	_level_label.text = str(lvl)
	_reward_label.text = UiTheme.tidy(tr("COINS_GEM") % [Game.level_reward(lvl), Balance.i("economy.gems_per_level")])
	for child in _unlocks.get_children():   # (taken out now: a picture of the last level-up, still there until the
		_unlocks.remove_child(child)         #  frame's end, sat at the row's far end and held its height, 28 Nov)
		child.queue_free()
	# What's new, as pictures (its name on a long press): the pictures say it faster than a list of names.
	var ids := Game.unlock_ids_at(lvl)
	_unlock_title.visible = not ids.is_empty()
	# (a level that opens a lot, a family of variants with it, would push the card off a short screen: test 449)
	var shown := ids if ids.size() <= MOST_SHOWN else ids.slice(0, MOST_SHOWN - 1)
	for id in shown:
		_unlocks.add_child(_picture(id))
	if shown.size() < ids.size():
		var more := _label(UiTheme.tidy(tr("UNLOCKS_MORE") % UiTheme.number(ids.size() - shown.size())), UiTheme.HEADING,
			BookPanel.SOFT)
		more.custom_minimum_size = Vector2.ONE * UiTheme.size("unlock_picture")
		more.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		more.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_unlocks.add_child(more)
	_card.custom_minimum_size.x = minf(WIDE, get_viewport_rect().size.x - 64.0)
	_pop_in()
	_burst_confetti()


func _picture(id: String) -> Control:
	var pic := TextureRect.new()
	pic.texture = ItemIcons.of(id)
	pic.custom_minimum_size = Vector2.ONE * UiTheme.size("unlock_picture")
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var it: Dictionary = Game.item_data(id) if not Game.crops.has(id) else Game.crops[id]
	pic.tooltip_text = str(it.get("name", id))
	return pic


func _next() -> void:
	if _queue.is_empty():
		UiFx.close(self)
		Game.modal_open = false
	else:
		_show(_queue.pop_front())


## The card swells open like every panel (UiFx.open) and the new level swells once as it lands: the confetti is
## the celebration, nothing else bounces.
func _pop_in() -> void:
	if UiFx.is_open(self):
		UiFx.crossfade(_card)   # (the next level of several: the card changes, it stays up)
	UiFx.open(self, _center, _dim)
	_level_label.pivot_offset = _level_label.size / 2.0
	var land := create_tween()
	land.tween_interval(UiFx.OPEN_TIME * 0.6)
	land.tween_callback(func() -> void: UiFx.pulse(_level_label))


func _burst_confetti() -> void:
	var view := get_viewport_rect().size
	for k in 90:
		var piece := ColorRect.new()
		piece.color = CONFETTI[k % CONFETTI.size()]
		piece.size = Vector2(randf_range(8, 16), randf_range(12, 22))
		piece.pivot_offset = piece.size / 2.0
		piece.position = Vector2(randf_range(0, view.x), randf_range(-view.y * 0.4, -20))
		piece.rotation = randf_range(0, TAU)
		piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_confetti_layer.add_child(piece)
		var fall := randf_range(1.8, 3.2)
		var t := piece.create_tween().set_parallel(true)
		t.tween_property(piece, "position:y", view.y + 40, fall).set_delay(randf_range(0, 0.6)).set_ease(Tween.EASE_IN)
		t.tween_property(piece, "position:x", piece.position.x + randf_range(-120, 120), fall)
		t.tween_property(piece, "rotation", piece.rotation + randf_range(-8, 8), fall)
		t.chain().tween_callback(piece.queue_free)


func _label(words: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = words
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if size == UiTheme.DISPLAY else HORIZONTAL_ALIGNMENT_LEFT
	l.add_theme_font_size_override("font_size", UiTheme.font(size))
	l.add_theme_color_override("font_color", color)
	return l


