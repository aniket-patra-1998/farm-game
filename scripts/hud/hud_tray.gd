class_name HudTray
extends HBoxContainer
## The plot tray (Township's way, our own touch on FarmVille): a tap by hand on a plot that wants work shows the
## tool it wants right beside it (the hoe on grass or a withered crop, the seed in hand on a plowed plot, with a
## button to pick another seed), and any vehicle that does that job. Tap one to work that plot, or press and drag
## it across the field: every plot the finger crosses is worked (FarmGrid's swipe); a vehicle is let go where its
## area should be. It follows the plot as the view moves and goes after a few seconds, on a panel, or on use.

const SHOW_FOR := 5.0     # seconds it stays untouched
const GAP := 10.0         # px between the plot and the tray
const EDGE := 8.0         # px kept from the screen's edges
const ICONS := {"plow": "hoe", "plant": "seeds"}   # a hand tool's icon (HudTools' icons)
const NAMES := {"plow": "TOOL_PLOW", "plant": "TOOL_PLANT"}

var hud: FarmHud
var grid: FarmGrid
var to_screen: Callable   # grid space -> screen (FarmMain)
var _at := Vector2.ZERO
var _plot := -1
var _left := 0.0
var _held := false        # a finger is on one of its tools (it stays while the drag lasts)
var _seed_at := []        # [at, plot] while the seeds it opened are being picked from (take_seed)


func _init(owner: FarmHud) -> void:
	hud = owner
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))


## Shows the tray for plot `plot`, `at` in the grid's space (FarmGrid.plot_tray).
func show_for(at: Vector2, plot: int) -> void:
	if grid == null:
		return
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_at = at
	_plot = plot
	for t: Dictionary in grid.tray_tools(plot):
		add_child(_button(str(t["tool"]), str(t["crop"])))
	if str(grid.tray_tools(plot)[0]["tool"]) == "plant":
		var pick := FloatText.action("seeds", tr("TRAY_OTHER_SEED"), UiTheme.size("toggle_size") * 0.7)
		pick.pressed.connect(_pick_seed)
		add_child(pick)
	_left = SHOW_FOR
	reset_size()
	UiFx.open_with(self, _look, true)
	_follow()


func close() -> void:
	UiFx.close(self)   # (it fades out where it is)
	_plot = -1


func _look(share: float) -> void:
	modulate.a = share
	_follow()


## The seeds, for the tray's plot: the one picked comes back to it (take_seed).
func _pick_seed() -> void:
	var back := [_at, _plot]
	close()
	hud.show_seeds()   # (which forgets any earlier ask: forget_seed)
	_seed_at = back


func forget_seed() -> void:
	_seed_at = []


## A seed picked (FarmHud.choose_seed): if the tray asked for it, it goes in the tray, back at its plot. Whether
## it was the tray's.
func take_seed(crop_id: String) -> bool:
	if _seed_at.is_empty() or grid == null:
		return false
	var back: Array = _seed_at
	_seed_at = []
	grid.last_crop = crop_id
	show_for(back[0], int(back[1]))
	return true


## One tool: tapped, it works the tray's plot; pressed and dragged, the field (FarmGrid.tray_*). A plowed
## plot with no seed in hand yet opens the seeds instead.
func _button(tool_name: String, crop: String) -> Button:
	var b: Button
	if tool_name == "vehicle":
		b = UiKit.icon_button("fuel", UiTheme.size("toggle_size"))
		var pic := ItemIcons.of(crop)
		if pic != null:
			(b.get_meta("icon") as Control).visible = false
			var tex := TextureRect.new()
			tex.texture = pic
			tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tex.set_anchors_preset(Control.PRESET_FULL_RECT)
			b.add_child(tex)
		UiKit.long_press_name(b, str(Game.item_data(crop).get("name", "")))
	else:
		b = FloatText.action(ICONS[tool_name], tr(NAMES[tool_name]) if crop == "" else
			str(Game.crops[crop]["name"]))
	b.set_meta("tool", tool_name)
	b.set_meta("crop", crop)
	if tool_name == "plant" and crop == "":
		b.pressed.connect(_pick_seed)
		return b
	b.gui_input.connect(func(e: InputEvent) -> void: _on_input(b, e))
	return b


func _on_input(b: Button, e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb := e as InputEventMouseButton
		if mb.pressed:
			press(str(b.get_meta("tool")), str(b.get_meta("crop")), mb.global_position)
		else:
			release()
	elif e is InputEventMouseMotion and _held:
		drag((e as InputEventMouseMotion).global_position)


## The finger landed on a tool (screen position): it is in hand.
func press(tool_name: String, crop: String, screen_pos: Vector2) -> void:
	_held = true
	grid.tray_begin(tool_name, crop, screen_pos)


func drag(screen_pos: Vector2) -> void:
	if _held:
		modulate.a = 0.4   # (out of the way of the field being worked)
		grid.tray_drag(screen_pos)


func release() -> void:
	if not _held:
		return
	_held = false
	grid.tray_end(_plot)
	close()


func _process(delta: float) -> void:
	if not visible:
		return
	if not _held:
		_left -= delta
		if (_left <= 0.0 or Game.modal_open) and UiFx.is_open(self):
			close()
	_follow()


func _follow() -> void:
	if not to_screen.is_valid():
		return
	var p: Vector2 = to_screen.call(_at)
	var at := p - Vector2(size.x / 2.0, size.y + GAP)
	var view := get_viewport().get_visible_rect().grow(-EDGE)
	at.x = clampf(at.x, view.position.x, maxf(view.position.x, view.end.x - size.x))
	at.y = clampf(at.y, view.position.y, maxf(view.position.y, view.end.y - size.y))
	global_position = at
