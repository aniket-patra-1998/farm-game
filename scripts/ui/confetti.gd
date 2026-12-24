class_name Confetti
extends RefCounted
## Paper confetti falling over the whole screen, for the big moments (a new level, the farm ready). None with Reduce
## motion.

const COLOURS: Array[Color] = [Color("#ffd34d"), Color("#ff6b6b"), Color("#7ccf5a"), Color("#5bc0eb"), Color("#ff9ad5"),
	Color("#fbefd2")]
const PIECES := 90


## A burst of it over `layer` (a full-screen Control that lets taps through); each piece goes when it has fallen.
static func burst(layer: Control) -> void:
	if UiFx.calm():
		return
	var view := layer.get_viewport_rect().size
	for k in PIECES:
		var piece := ColorRect.new()
		piece.color = COLOURS[k % COLOURS.size()]
		piece.size = Vector2(randf_range(8, 16), randf_range(12, 22))
		piece.pivot_offset = piece.size / 2.0
		piece.position = Vector2(randf_range(0, view.x), randf_range(-view.y * 0.4, -20))
		piece.rotation = randf_range(0, TAU)
		piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(piece)
		var fall := randf_range(1.8, 3.2)
		var t := piece.create_tween().set_parallel(true)
		t.tween_property(piece, "position:y", view.y + 40, fall).set_delay(randf_range(0, 0.6)).set_ease(Tween.EASE_IN)
		t.tween_property(piece, "position:x", piece.position.x + randf_range(-120, 120), fall)
		t.tween_property(piece, "rotation", piece.rotation + randf_range(-8, 8), fall)
		t.chain().tween_callback(piece.queue_free)
