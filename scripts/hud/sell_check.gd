class_name SellCheck
extends ColorRect
## "Are you sure?" before something worth keeping is sold (docs/QOL.md, 3; BuildingSystem.sell_asks): a small card
## in the middle over a dim, as other farm games ask: the thing's picture, "Sell the Coop for 300 coins?", Keep it
## (the one way out, Back too) and Sell. Sell answers only after a moment (ARM_TIME), so the tap that opened the
## box can't run on into it. Anything else still sells on the quick second tap (FarmGrid).

const CARD_W := 520.0     # the card's width (px): wide and low, the question on a line or two
const PAD := 22.0         # its paper margin
const PICTURE := 64.0     # the thing's picture (px), beside the question
const ARM_TIME := 0.6     # s before Sell answers

var hud: FarmHud
var _card: PanelContainer


func _init(owner: FarmHud) -> void:
	hud = owner
	name = "SellCheck"   # not-ui (a node's name)
	color = Color(0, 0, 0, HudMoments.DIM)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP   # (the farm waits: Keep it closes it)
	visible = false


## Whether the box is up.
func is_open() -> bool:
	return UiFx.is_open(self)


## Asks about selling the thing `uid`; nothing when it isn't worth asking about (it sells the quick way).
func open(uid: int) -> void:
	var o := Game.object_by_uid(uid)
	if not Game.buildings.sell_asks(o):
		return
	get_parent().move_child(self, -1)   # (over everything, the guide's card too: nothing sells unseen)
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
	_card.custom_minimum_size.x = minf(CARD_W, get_viewport_rect().size.x - 2.0 * PAD)
	middle.add_child(_card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	_card.add_child(col)
	var title := UiKit.plaque(UiTheme.tidy(tr("SELL_ASK_TITLE")))
	title.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(title)
	var line := HBoxContainer.new()   # (the picture beside the question: a low card, not a tall one)
	line.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	col.add_child(line)
	var picture := TextureRect.new()
	picture.texture = ItemIcons.of(str(o["id"]))
	picture.custom_minimum_size = Vector2.ONE * PICTURE
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(picture)
	var ask := BookPanel.text(UiTheme.tidy(tr("SELL_ASK_WORDS") % [Game.name_of(str(o["id"])),
		UiTheme.number(Game.sell_value(o))]), UiTheme.BODY)
	ask.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ask.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ask.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ask.custom_minimum_size.x = _card.custom_minimum_size.x - 2.0 * PAD - PICTURE - UiTheme.size("hud_gap")
	line.add_child(ask)
	col.add_child(_buttons(uid))
	Game.modal_open = true
	UiFx.open(self, _card, null, true)
	Feedback.moment("tap")


## Closes the box, selling nothing.
func close() -> void:
	if not is_open():
		return
	Game.modal_open = false
	UiFx.close(self)


## Back: Keep it.
func back() -> bool:
	if not is_open():
		return false
	close()
	return true


## Keep it (gold, the safe choice) and Sell, which answers after ARM_TIME.
func _buttons(uid: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", int(UiTheme.size("row_gap")))
	var keep := UiKit.primary(hud.panel_button(tr("SELL_ASK_KEEP")))
	keep.name = "Keep"   # not-ui (a node's name)
	keep.pressed.connect(close)
	row.add_child(keep)
	var sell := hud.panel_button(tr("SELL_ASK_SELL"))
	sell.name = "Sell"   # not-ui (a node's name)
	sell.disabled = true
	sell.pressed.connect(func() -> void:
		close()
		if hud.grid != null:
			hud.grid.sell_now(uid)
		else:
			Game.sell_object(uid))
	row.add_child(sell)
	var id := sell.get_instance_id()   # (by its id: a closed box's button may be gone when the time is up)
	get_tree().create_timer(ARM_TIME).timeout.connect(func() -> void:
		var still := instance_from_id(id) as Button
		if still != null:
			still.disabled = false)
	return row
