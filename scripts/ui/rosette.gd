class_name Rosette
extends Control
## A county-fair prize rosette (the interface's look, docs/UI.md "Barnlight"; the owner's pick, 3 Dec): a ruffle
## of gold pleats with two tails under it and a paper middle that holds a number (a new level). Drawn, so it is
## crisp at any size; what stands in its middle is its child.

const PLEATS := 20          # the ruffle's pleats, two golds by turns
const MIDDLE := 0.64        # the paper middle, of the ruffle's radius
const LINE := 0.035         # the ink line, of the radius
const TAIL := Vector2(0.44, 1.0)   # a tail's width and length, of the radius
const TAIL_TURN := 0.17     # how far each tail leans out (radians)
const TAIL_NOTCH := 0.22    # the notch cut in a tail's end, of its length
const HIGH := 1.42          # the whole rosette's height, of its width (the tails hang under the ruffle)


## A rosette `wide` across.
static func make(wide: float) -> Rosette:
	var r := Rosette.new()
	r.custom_minimum_size = Vector2(wide, wide * HIGH)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## The middle of the ruffle, in the rosette (where its number stands).
func middle() -> Vector2:
	return Vector2(size.x / 2.0, size.x / 2.0)


func _draw() -> void:
	var r := size.x / 2.0
	var c := middle()
	var ink := UiTheme.color("ink")
	var gold := UiTheme.color("primary_face")
	var deep := UiTheme.color("primary_edge")
	var line := maxf(1.5, r * LINE)
	for way: float in [-1.0, 1.0]:
		var tail := PackedVector2Array()
		for p: Vector2 in [Vector2(-0.5, 0.0), Vector2(0.5, 0.0), Vector2(0.5, 1.0), Vector2(0.0, 1.0 - TAIL_NOTCH),
				Vector2(-0.5, 1.0)]:
			tail.append(c + Vector2(way * r * 0.3, r * 0.45) + (p * TAIL * r).rotated(-way * TAIL_TURN))
		draw_colored_polygon(tail, deep.lerp(gold, 0.45))
		tail.append(tail[0])
		draw_polyline(tail, ink, line, true)
	for k in PLEATS:
		var a := TAU * float(k) / float(PLEATS)
		var b := TAU * float(k + 1) / float(PLEATS)
		draw_colored_polygon(PackedVector2Array([c, c + Vector2(cos(a), sin(a)) * r, c + Vector2(cos(b), sin(b)) * r]),
			gold if k % 2 == 0 else deep.lerp(gold, 0.35))
	draw_arc(c, r - line / 2.0, 0.0, TAU, 64, ink, line, true)
	draw_circle(c, r * MIDDLE, UiTheme.color("paper"))
	draw_arc(c, r * MIDDLE, 0.0, TAU, 48, ink, line, true)
