class_name OverlayLayer
extends Node2D
## Drawn over the whole farm: where a vehicle just worked, building count signs, hearts over lost animals, the next
## land's border and the ghost of something being placed. It is drawn again only while something on it moves
## (FarmGrid.overlay_moves) or when what it shows has changed (overlay_shows): it used to be drawn thirty times a
## second, whatever it showed, asking every thing on the farm each time.

const REDRAW_EVERY := 1.0 / 30.0   # twinkles and signs need no more than 30 a second

var grid: FarmGrid
var draws := 0   # how many times it has been drawn (tests)
var _since := 0.0
var _moved := true
var _shown: Array = []


func _process(delta: float) -> void:
	_since += delta
	if _since < REDRAW_EVERY:
		return
	_since = 0.0
	var moves := grid.overlay_moves()
	var shows := grid.overlay_shows()
	if moves or _moved or shows != _shown:   # (once more after the last move, to clear it)
		_moved = moves
		_shown = shows
		queue_redraw()


func _draw() -> void:
	draws += 1
	grid.draw_overlay_on(self)
