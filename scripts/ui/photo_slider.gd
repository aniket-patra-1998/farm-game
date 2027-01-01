class_name PhotoSlider
extends Control
## The photos of a building at each of its sizes, side by side (the owner's idea, 1 Jan 2027: "show all the levels as a
## slide that the player can scroll to see the future prospects"): swiped or stepped with the arrows, dots under them
## saying which. A thing with one look is its photo alone. It opens at the size asked for; `turned` says which shows.

signal turned(level: int)

const SWIPE := 0.18          # of its width: a pull this long turns it..
const FLICK := 500.0         # ..or one this quick (px a second)
const DOT := 11.0
const DOT_ON := 22.0         # the one that shows, this wide
const EDGE := 10.0           # the arrows' and the dots' gap from its edge
const TIME := 0.22

var level := 1               # the size that shows..
var sizes := 1               # ..of this many
var corners := Vector4.ZERO:
	set(value):
		corners = value
		for view in _views:
			view.corners = value

var says := Callable():      # (level) -> String: what a size is, on a plate over the dots ("": nothing)
	set(value):
		says = value
		_say()
var foot := 0.0:             # px at its foot that something else stands on: the dots stand over it
	set(value):
		foot = value
		_place()
var swiping := false         # the press under way (or the last one) pulled it sideways

var _id := ""
var _views: Array[PhotoView] = []   # the one that shows, and the one coming in
var _arrows: Array[Button] = []
var _dots: Control
var _pull := 0.0             # px it is pulled sideways
var _from := Vector2(-1, -1)   # where a press began
var _at := 0                 # (ms) when
var _plate: PanelContainer
var _words: Label
var _tween: Tween


func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_PASS   # (a pull up or down is its page's own)
	for k in 2:
		var view := PhotoView.new()
		view.visible = k == 0
		_views.append(view)
		add_child(view)
	_dots = Control.new()
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dots.draw.connect(_draw_dots)
	add_child(_dots)
	for k in 2:
		var b := _arrow("‹" if k == 0 else "›")   # not-ui (an arrow)
		b.name = ["Before", "After"][k]   # not-ui (a node's name)
		b.pressed.connect(func() -> void: turn(-1 if k == 0 else 1))
		_arrows.append(b)
		add_child(b)
	_plate = UiKit.title_plate()
	_words = BookPanel.text("", UiTheme.BODY, BookPanel.INK)
	_words.autowrap_mode = TextServer.AUTOWRAP_OFF
	_plate.add_child(_words)
	_plate.minimum_size_changed.connect(_place)
	add_child(_plate)
	resized.connect(_place)


static func _arrow(mark: String) -> Button:
	var px := UiTheme.size("panel_button_height")
	var b := UiKit.sky_button(mark, BookPanel.font_px(UiTheme.HEADING))
	b.custom_minimum_size = Vector2(px, px)
	var round_box := (b.get_theme_stylebox("normal") as StyleBoxFlat).duplicate() as StyleBoxFlat
	round_box.set_corner_radius_all(int(px))
	round_box.set_content_margin_all(0)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, round_box)
	return b


## Shows `id` at size `at_level`, one of `of_sizes` (1: a thing with one look).
func show_thing(id: String, at_level := 1, of_sizes := 1) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_id = id
	sizes = of_sizes
	level = clampi(at_level, 1, sizes)
	_pull = 0.0
	_views[0].show_photo(ItemIcons.at(id, level))
	_views[1].visible = false
	_say()
	_place()


func _say() -> void:
	_words.text = UiTheme.tidy(str(says.call(level))) if says.is_valid() and _id != "" else ""
	_plate.visible = _words.text != ""
	_plate.reset_size()


## Turns by `by` sizes, sliding; at either end it stays.
func turn(by: int) -> void:
	var to := clampi(level + by, 1, sizes)
	if _tween != null and _tween.is_valid():
		return
	_tween = create_tween()
	if to == level:
		_tween.tween_method(_drag_to, _pull, 0.0, TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		return
	_tween.tween_method(_drag_to, _pull, -signf(by) * size.x, TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(func() -> void:
		show_thing(_id, to, sizes)
		turned.emit(level))


## Pulled `px` sideways: the next size comes in from the side it is pulled from.
func _drag_to(px: float) -> void:
	_pull = px
	var coming := level - int(signf(px))
	var shows := px != 0.0 and coming >= 1 and coming <= sizes
	if shows:
		_views[1].show_photo(ItemIcons.at(_id, coming))
	_views[1].visible = shows
	_views[0].position.x = px if shows else px * 0.25   # (at an end it gives a little, and no more)
	_views[1].position.x = px - signf(px) * size.x


func _place() -> void:
	for view in _views:
		view.size = size
		view.position = Vector2.ZERO
	_dots.size = Vector2(size.x, size.y - foot)
	var px := UiTheme.scale()
	_plate.position = Vector2((size.x - _plate.size.x) * 0.5,
		_dots.size.y - _plate.size.y - ((EDGE * 2.0 + DOT) if sizes > 1 else EDGE) * px)
	_dots.visible = sizes > 1
	_dots.queue_redraw()
	for k in 2:
		var b := _arrows[k]
		b.visible = sizes > 1
		b.disabled = level == (1 if k == 0 else sizes)
		b.modulate.a = 0.4 if b.disabled else 1.0
		b.size = b.custom_minimum_size
		b.position = Vector2(EDGE if k == 0 else size.x - b.size.x - EDGE, (size.y - b.size.y) * 0.56)


func _draw_dots() -> void:
	var px := UiTheme.scale()
	var wide := (sizes - 1) * DOT * 1.7 * px + DOT_ON * px
	var x := (size.x - wide) * 0.5
	for k in range(1, sizes + 1):
		var on := k == level
		var box := StyleBoxFlat.new()
		box.bg_color = UiTheme.color("accent") if on else Color(UiTheme.color("paper"), 0.8)
		box.set_corner_radius_all(int(DOT * px))
		var w := (DOT_ON if on else DOT) * px
		_dots.draw_style_box(box, Rect2(x, _dots.size.y - (EDGE + DOT) * px, w, DOT * px))
		x += w + DOT * 0.7 * px


func _gui_input(e: InputEvent) -> void:
	if sizes < 2:
		return
	var press := e as InputEventMouseButton
	if press != null and press.button_index == MOUSE_BUTTON_LEFT:
		if press.pressed:
			_from = press.global_position
			_at = Time.get_ticks_msec()
			swiping = false
		elif _from.x >= 0.0:
			var moved := press.global_position.x - _from.x
			var quick := absf(moved) / maxf((Time.get_ticks_msec() - _at) / 1000.0, 0.001) > FLICK
			_from = Vector2(-1, -1)
			if swiping:
				turn(-int(signf(moved)) if absf(moved) > size.x * SWIPE or quick else 0)
		return
	var move := e as InputEventMouseMotion
	if move == null or _from.x < 0.0:
		return
	var by := move.global_position - _from
	if not swiping and absf(by.x) > 12.0 and absf(by.x) > absf(by.y) * 1.3:
		swiping = true
	if swiping:
		_drag_to(clampf(by.x, -size.x, size.x))
		accept_event()   # (its page is not pulled down by a slanting swipe)
