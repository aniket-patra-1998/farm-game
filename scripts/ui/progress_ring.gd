class_name ProgressRing
extends Control
## How far along a home is, as a ring that fills (a building's sheet; CardFace and the goal faces draw one with
## `paint`). Its own file, not BuildingSheet's inner class, so the cards and goal faces drawn on the first screen
## do not compile the whole sheet before it (docs/PERF_RUN.md, the start).

const LINE := 6.0         # the ring's line, px
const INSIDE := 0.9        # the share of the ring's inside the words may take, across
const LINE_HEIGHT := 1.1   # a line of words, in font sizes
const SMALLEST := 9        # px: words drawn smaller than this would not read

var share := 0.0: set = _set_share
var words := "": set = _set_words   # the time left, written in the middle


func _set_share(value: float) -> void:
	share = value
	queue_redraw()


func _set_words(value: String) -> void:
	if value != words:
		words = value
		queue_redraw()


func _draw() -> void:
	paint(self, Rect2(Vector2.ZERO, size), share, words, get_theme_default_font())


## Draws a ring `share` full with `words` in the middle on `on`, inside `rect` (a CardFace draws one itself).
static func paint(on: CanvasItem, rect: Rect2, filled: float, middle: String, font: Font) -> void:
	var r := minf(rect.size.x, rect.size.y) / 2.0 - 4.0
	var c := rect.get_center()
	on.draw_arc(c, r, 0.0, TAU, 40, UiTheme.color("track"), LINE, true)
	if filled > 0.0:
		on.draw_arc(c, r, -PI / 2.0, -PI / 2.0 + TAU * filled, 40, UiTheme.color("accent"), LINE, true)
	if middle == "":
		return
	# Written inside the ring, never over it: a time too wide for one line goes on two ("3h" over "41m"), and
	# a word still too wide is drawn smaller (owner, 13 Dec: "3h 41m" ran over the ring).
	var room := (r - LINE) * 2.0 * INSIDE
	var px := UiTheme.min_font()
	var lines := PackedStringArray([middle])
	if _width(font, middle, px) > room and middle.contains(" "):
		lines = middle.split(" ", false)
	var widest := 0.0
	for line in lines:
		widest = maxf(widest, _width(font, line, px))
	if widest > room:
		px = maxi(SMALLEST, floori(px * room / widest))
	var tall := px * LINE_HEIGHT
	var top := c.y - tall * lines.size() / 2.0
	for k in lines.size():
		var w := _width(font, lines[k], px)
		on.draw_string(font, Vector2(c.x - w / 2.0, top + tall * k + px * 0.85), lines[k],
			HORIZONTAL_ALIGNMENT_LEFT, -1, px, UiTheme.color("ink"))


static func _width(font: Font, words: String, px: int) -> float:
	return font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
