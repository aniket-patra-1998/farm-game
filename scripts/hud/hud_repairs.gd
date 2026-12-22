class_name HudRepairs
extends Control
## Repair all (owner's pick B, 22 Dec): the price card over its button by the zoom row (HudSide.repair). Everything
## worn, buildings and vehicles, in one price: the coins, each material (one the farm is short of marked), the longest
## time, and one button. Short of the whole price it repairs the most worn it can pay for first, and says so before it
## is pressed. A tap outside closes it. The rules are WearSystem's (`repair_plan`, `repair_all`).

const WIDTH := 460.0        # px of the 720-high design
const MOST_WIDTH := 0.8     # of the screen's width, at most

var hud: FarmHud
var _box: PanelContainer
var _col: VBoxContainer


func _init(owner: FarmHud) -> void:
	hud = owner
	name = "Repairs"   # not-ui
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	theme = UiKit.paper_theme()
	var catch := Control.new()   # (a tap outside the card closes it)
	catch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	catch.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			close())
	add_child(catch)
	_box = PanelContainer.new()
	_box.add_theme_stylebox_override("panel", UiKit.card_box())
	add_child(_box)
	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	_box.add_child(_col)
	_box.minimum_size_changed.connect(_place)


func _exit_tree() -> void:
	if visible:
		Game.modal_open = false


func is_open() -> bool:
	return visible and UiFx.is_open(self)


func open() -> void:
	var plan := Game.wear.repair_plan()
	if (plan["keys"] as Array).is_empty():
		return
	hud.close_panels()
	Game.modal_open = true
	_fill(plan)
	UiFx.open_with(self, UiFx.fade_look(self), true)
	Feedback.moment("tap")
	_place.call_deferred()


func close() -> void:
	if not visible:
		return
	Game.modal_open = false
	UiFx.close(self)


func _fill(plan: Dictionary) -> void:
	for c in _col.get_children():
		_col.remove_child(c)
		c.queue_free()
	var n: int = (plan["keys"] as Array).size()
	var can: int = (plan["can"] as Array).size()
	_col.add_child(_line(tr("REPAIR_ALL_N") % n, UiTheme.HEADING))
	var row := HFlowContainer.new()
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("h_separation", int(UiTheme.size("hud_gap")))
	row.add_theme_constant_override("v_separation", int(UiTheme.size("hud_gap")))
	row.add_child(UiKit.count_tile(UiIcon.make("coin"), UiTheme.number(int(plan["coins"])), "",
		Game.coins < int(plan["coins"])))
	for part: String in plan["materials"]:
		var need := int(plan["materials"][part])
		var have := int(Game.parts.get(part, 0))
		var tile := UiKit.count_tile(ItemIcons.of(part), "%d/%d" % [mini(have, need), need], "", have < need)
		tile.tooltip_text = Game.name_of(part)
		row.add_child(tile)
	_col.add_child(row)
	_col.add_child(_line(tr("REPAIR_ALL_TAKES") % FarmGrid.format_duration(int(plan["seconds"])), UiTheme.CAPTION))
	if can > 0 and can < n:
		_col.add_child(_line(tr("REPAIR_ALL_SHORT") % [can, n], UiTheme.CAPTION))
	var words := tr("REPAIR_ALL") if can == n else (tr("REPAIR_SOME") % can if can > 0 else tr("REPAIR_ALL_NONE"))
	var go := UiKit.primary(hud.panel_button(words))
	go.name = "Go"   # not-ui (a node's name)
	go.disabled = can == 0
	go.pressed.connect(func() -> void:
		if Game.wear.repair_all() > 0:
			Feedback.moment("tap")
		close()
		hud.side.show_repair_count())
	_col.add_child(go)


func _line(words: String, role: int) -> Label:
	var out := BookPanel.text(UiTheme.tidy(words), role)
	out.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return out


## Over its button, its right edge on the zoom row's; never off the top of the screen.
func _place() -> void:
	var view := get_viewport_rect().size
	_box.custom_minimum_size.x = minf(WIDTH * UiTheme.scale(), view.x * MOST_WIDTH)
	_box.reset_size()
	var zoom := hud.side.zoom.get_global_rect()
	_box.position = Vector2(zoom.end.x - _box.size.x,
		maxf(UiTheme.size("hud_margin"), zoom.position.y - _box.size.y - UiTheme.size("hud_gap") * 2.0))
