class_name AskBox
extends ColorRect
## A question in a box before something that can't be lightly taken back (a dear thing sold: SellCheck; two homes
## merging: MergeCheck): a small card in the middle over a dim, as other farm games ask, with one way out (Back too) and
## the button that does it. That one answers only after a moment (ARM_TIME), so the tap that opened the box can't run on
## into it.

const PAD := 22.0         # the card's paper margin
const ARM_TIME := 0.6     # s before the button that does it answers

var hud: FarmHud
var _card: PanelContainer


func _init(owner: FarmHud) -> void:
	hud = owner
	color = Color(0, 0, 0, HudMoments.DIM)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP   # (the farm waits: the way out closes it)
	visible = false


## Whether the box is up.
func is_open() -> bool:
	return UiFx.is_open(self)


## Puts up a card `wide` (px, at most the screen's) with `title` and `parts` under it, one over the other.
func _ask(title: String, parts: Array, wide: float) -> void:
	get_parent().move_child(self, -1)   # (over everything, the guide's card too: nothing is done unseen)
	z_index = HudGuide.BUBBLE_Z + 1
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(middle)
	_card = PanelContainer.new()
	UiKit.paper(_card, PAD)
	_card.theme = UiKit.paper_theme()
	_card.custom_minimum_size.x = _width(wide)
	middle.add_child(_card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	_card.add_child(col)
	var head := UiKit.plaque(UiTheme.tidy(title))
	head.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(head)
	for part: Control in parts:
		col.add_child(part)
	Game.cover(self, true)
	UiFx.open(self, _card, null, true)
	Feedback.moment("tap")


func _width(wide: float) -> float:
	return minf(wide, get_viewport_rect().size.x - 2.0 * PAD)


## Words that wrap in a card `wide`, `beside` of it taken by what stands beside them.
func _words(words: String, wide: float, beside := 0.0, colour := BookPanel.INK) -> Label:
	var ask := BookPanel.text(UiTheme.tidy(words), UiTheme.BODY, colour)
	ask.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ask.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ask.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ask.custom_minimum_size.x = _width(wide) - 2.0 * PAD - beside
	return ask


## The two buttons: `keep` closes the box; `does` closes it and calls `then`, once it has been up for ARM_TIME.
func _answers(keep: Button, does: Button, then: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", int(UiTheme.size("row_gap")))
	keep.pressed.connect(close)
	row.add_child(keep)
	does.disabled = true
	does.pressed.connect(func() -> void:
		close()
		then.call())
	row.add_child(does)
	var id := does.get_instance_id()   # (by its id: a closed box's button may be gone when the time is up)
	get_tree().create_timer(ARM_TIME).timeout.connect(func() -> void:
		var still := instance_from_id(id) as Button
		if still != null:
			still.disabled = false)
	return row


## Closes the box, doing nothing.
func close() -> void:
	if not is_open():
		return
	Game.cover(self, false)
	UiFx.close(self)


## Back: the way out.
func back() -> bool:
	if not is_open():
		return false
	close()
	return true
