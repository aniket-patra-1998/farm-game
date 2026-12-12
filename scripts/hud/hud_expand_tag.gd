class_name HudExpandTag
extends Button
## The next land's tag (FarmVille 3's way, the owner's pick B of 12 Dec): a paper pill at the front corner of the
## dashed land the next step adds (FarmGrid.next_land_outline), saying it in pictures, not words: the land icon,
## the size it grows to, and what it asks for. Coins when you have them, gems when you are short of coins and have
## those, the level's star greyed while the level is not reached (a lock for any other need still open). A tap
## opens the Market's land card (FarmHud.show_land), as a tap on the dashed land does. It follows the corner as
## the view moves, and is away while a panel is open, something is being placed, the corner is off screen, or the
## farm is full size.

const REFRESH := 0.5      # seconds between looks at the price and the needs (coins, gems, level, stars)
const WAITING := 0.6      # how bright a tag still waiting on a need is drawn

var hud: FarmHud
var to_screen: Callable   # grid space -> screen (FarmMain)
var _pill: PanelContainer
var _size: Label
var _price: Label
var _row: HBoxContainer
var _money: UiIcon
var _since := REFRESH
var _shown_key := ""


func _init(owner: FarmHud) -> void:
	hud = owner
	name = "ExpandTag"   # not-ui
	flat = true
	visible = false
	focus_mode = Control.FOCUS_NONE
	tooltip_text = tr("MORE_LAND")
	_pill = PanelContainer.new()
	_pill.add_theme_stylebox_override("panel", UiKit.meter_box(UiTheme.color("paper"), UiTheme.color("plate_edge")))
	_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pill)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", int(UiTheme.size("bar_padding")))
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pill.add_child(_row)
	_row.add_child(UiIcon.make("land"))
	_size = _label()
	_money = UiIcon.make("coin")
	_row.add_child(_money)
	_price = _label()
	pressed.connect(func() -> void: hud.show_land())
	_pill.resized.connect(_fit)


func _label() -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", UiTheme.bold())
	l.add_theme_font_size_override("font_size", UiTheme.text_px("font_bar"))
	l.add_theme_color_override("font_color", UiTheme.color("ink"))
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_child(l)
	return l


func _fit() -> void:
	custom_minimum_size = _pill.get_combined_minimum_size()
	UiKit.tappable(self)
	size = custom_minimum_size
	_pill.position = (size - _pill.get_combined_minimum_size()) / 2.0


func _process(delta: float) -> void:
	var grid := hud.grid
	var next := grid.next_land_size() if grid != null and to_screen.is_valid() else 0
	var want := next > 0 and not Game.modal_open
	if want:
		_since += delta
		if _since >= REFRESH:
			_since = 0.0
			show_state(state(next))
		var at: Vector2 = to_screen.call(grid.next_land_corner())
		position = at - size / 2.0
		want = get_viewport().get_visible_rect().encloses(Rect2(position, size))
	if want and not UiFx.is_open(self):
		UiFx.open_with(self, UiFx.fade_look(self))
	elif not want and UiFx.is_open(self):
		UiFx.close(self)


## What the tag says for the next step: {"size", "money": "coin"/"gem"/"star"/"lock", "price", "ready"}.
static func state(next: int) -> Dictionary:
	var step := Game.land.next_expansion()
	var out := {"size": next, "money": "coin", "price": int(step.get("coins", 0)), "ready": true}
	var level := int(step.get("level", 1))
	if Game.level() < level:
		out.merge({"money": "star", "price": level, "ready": false}, true)
	elif not Game.land.step_ready(step):
		out.merge({"money": "lock", "price": -1, "ready": false}, true)
	elif Game.coins < int(step.get("coins", 0)) and Game.gems >= int(step.get("gems", 0)):
		out.merge({"money": "gem", "price": int(step.get("gems", 0))}, true)
	return out


func show_state(s: Dictionary) -> void:
	var key := str(s)
	if key == _shown_key:
		return
	_shown_key = key
	_size.text = UiTheme.tidy(tr("SIZE_X_BY_X") % [int(s["size"]), int(s["size"])])
	_money.kind = str(s["money"])
	var price := int(s["price"])
	_price.visible = price >= 0
	_price.text = UiTheme.number(price) if price >= 0 else ""
	_pill.modulate = Color(1, 1, 1) if bool(s["ready"]) else Color(WAITING, WAITING, WAITING)
	_fit()
