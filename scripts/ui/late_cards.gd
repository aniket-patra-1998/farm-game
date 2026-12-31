class_name LateCards
extends GridContainer
## A row of cards dragged sideways that costs only what is seen of it: each card has its room from the start, and is
## made when it comes into view, those a view further on one a frame, so neither opening the row nor dragging it stops
## the game (owner, 30 Dec: the pass and other dialogs "very laggy"; the Market's shelves made up to a hundred cards at
## once, the pass sixty). With `across` set it is a grid that many cards wide, dragged down instead (the Market's).

const MAKE := &"make"        # not-ui: on a card's room, what makes the card, until it has
const FROM := &"from"        # not-ui: ..and how far along the row it starts
const AHEAD := 1.0           # cards are made ready this many views to either side

var across := 0              # cards in a line of a grid that scrolls down (0: one row, dragged sideways)

var _long := 0.0             # the way so far, with its gaps
var _scroll: ScrollContainer


## A card's room, `at` big; `make` () -> Control makes the card. The room stands for the card till then.
func add(at: Vector2, make: Callable) -> Control:
	var room := MarginContainer.new()
	room.custom_minimum_size = at
	room.set_meta(MAKE, make)
	if across > 0:
		columns = across
		room.set_meta(FROM, floorf(get_child_count() / float(across)) * (at.y + get_theme_constant("v_separation")))
	else:
		columns = get_child_count() + 1
		room.set_meta(FROM, _long)
		_long += at.x + get_theme_constant("h_separation")
	add_child(room)
	return room


## Makes now what a view `wide` sees that starts at `from` (before the row is laid out: no frame of it empty).
func begin(from: float, wide: float) -> void:
	for room: Control in get_children():
		if _seen(room, from, wide):
			card_in(room)


## The card in `room`, made now if it was not yet.
static func card_in(room: Control) -> Control:
	if room.has_meta(MAKE):
		var make: Callable = room.get_meta(MAKE)
		room.remove_meta(MAKE)
		room.add_child(make.call())
	return room.get_child(0) as Control


func _ready() -> void:
	var up := get_parent()
	while up != null and not up is ScrollContainer:
		up = up.get_parent()
	_scroll = up as ScrollContainer
	if _scroll != null:
		var bar: ScrollBar = _scroll.get_v_scroll_bar() if across > 0 else _scroll.get_h_scroll_bar()
		bar.value_changed.connect(func(_v: float) -> void: set_process(true))
		_scroll.resized.connect(func() -> void: set_process(true))


## Whatever is in view is made at once; one of those near it, a frame. With nothing left to make near, it rests.
func _process(_delta: float) -> void:
	if _scroll == null or _scroll.size.x <= 0.0:
		return
	var from := float(_scroll.scroll_vertical if across > 0 else _scroll.scroll_horizontal)
	var wide := _scroll.size.y if across > 0 else _scroll.size.x
	var near: Control = null
	for room: Control in get_children():
		if not room.has_meta(MAKE):
			continue
		if _seen(room, from, wide):
			card_in(room)
		elif near == null and _seen(room, from - wide * AHEAD, wide * (1.0 + 2.0 * AHEAD)):
			near = room
	if near != null:
		card_in(near)
	else:
		set_process(false)


func _seen(room: Control, from: float, wide: float) -> bool:
	var x := float(room.get_meta(FROM))
	var long := room.custom_minimum_size.y if across > 0 else room.custom_minimum_size.x
	return room.has_meta(MAKE) and x < from + wide and x + long > from
