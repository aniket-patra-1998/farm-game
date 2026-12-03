class_name MasteryStars
extends Control
## An item's mastery as FarmVille showed it on its card: three stars, gold for each one earned, and a thin bar
## of the way to the next (full and gold once all three are earned). Drawn, so it is crisp at any size and needs
## no font glyph. Reads Game.mastery when built (`of`); nothing for an item that can't be mastered.

const STAR_INNER := 0.45   # a star's inner points, of its outer radius
const BAR_GAP := 3.0       # between the stars and the bar, in pixels
const STAMP_TURN := -0.1   # the Mastered stamp's lean (radians)
const STAMP_WORDS := 0.6   # its words' size, of the room's height
const STAMP_PAD := 0.5     # the room each side of its words, of their size

var earned := 0
var progress := 0.0        # of the way to the next star (1 when all are earned)


## The stars of `id`, or null when it can't be mastered.
static func of(id: String) -> MasteryStars:
	# (None until there is something to show: a card with no stars yet and no points toward one shows nothing.)
	var v := values(id)
	if v.is_empty():
		return null
	var m := MasteryStars.new()
	m.earned = int(v[0])
	m.progress = float(v[1])
	m.tooltip_text = TranslationServer.translate("MASTERY_PROGRESS") % [m.earned, Game.mastery.points_of(id),
		Game.mastery.next_need(id)] if m.earned < 3 else TranslationServer.translate("MASTERED")
	m.custom_minimum_size = Vector2(UiTheme.size("mastery_star") * 3.4, UiTheme.size("mastery_star") + BAR_GAP
		+ UiTheme.size("mastery_bar"))
	m.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	m.mouse_filter = Control.MOUSE_FILTER_PASS
	return m


## [stars earned, progress to the next] of `id`, or empty when there is nothing to show (not masterable, or no
## points yet).
static func values(id: String) -> Array:
	if not Game.mastery.masterable(id) or (Game.mastery.stars(id) == 0 and Game.mastery.progress(id) <= 0.0):
		return []
	return [Game.mastery.stars(id), Game.mastery.progress(id)]


func _draw() -> void:
	paint(self, Rect2(Vector2.ZERO, size), earned, progress)


## Draws `earned` stars and the bar of `progress` on `on` inside `rect` (a CardFace draws them itself).
static func paint(on: CanvasItem, rect: Rect2, earned: int, progress: float) -> void:
	if earned >= 3:
		_stamp(on, rect)
		return
	var r := UiTheme.size("mastery_star") / 2.0
	var gold := UiTheme.color("mastery_gold")
	var empty := UiTheme.color("mastery_empty")
	var edge := UiTheme.color("card_edge")
	var step := rect.size.x / 3.0
	for k in 3:
		var c := rect.position + Vector2(step * (k + 0.5), r)
		var pts := PackedVector2Array()
		for p in 10:
			var a := -PI / 2.0 + p * PI / 5.0
			pts.append(c + Vector2(cos(a), sin(a)) * (r if p % 2 == 0 else r * STAR_INNER))
		on.draw_colored_polygon(pts, gold if k < earned else empty)
		pts.append(pts[0])
		on.draw_polyline(pts, edge, 1.2, true)
	var bar := Rect2(rect.position + Vector2(0, r * 2.0 + BAR_GAP), Vector2(rect.size.x, UiTheme.size("mastery_bar")))
	on.draw_rect(bar, empty)
	on.draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(progress, 0.0, 1.0), bar.size.y)), gold)


## All three stars earned: a rubber stamp, "Mastered", leaning across the stars' room (the owner's pick, 3 Dec).
static func _stamp(on: CanvasItem, rect: Rect2) -> void:
	var words := TranslationServer.translate("MASTERED_STAMP").to_upper()
	var font := UiTheme.heavy()
	var px := maxi(UiTheme.MIN_FONT, int(rect.size.y * STAMP_WORDS))
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var box := Vector2(wide + px * STAMP_PAD * 2.0, rect.size.y)
	var fit := minf(1.0, rect.size.x / box.x)
	var red := UiTheme.color("stamp")
	on.draw_set_transform(rect.get_center(), STAMP_TURN, Vector2(fit, fit))
	var edge := StyleBoxFlat.new()
	edge.draw_center = false
	edge.border_color = red
	edge.set_border_width_all(2)
	edge.set_corner_radius_all(4)
	edge.draw(on.get_canvas_item(), Rect2(-box / 2.0, box))
	on.draw_string(font, Vector2(-wide / 2.0, px * 0.36), words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, red)
	on.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
