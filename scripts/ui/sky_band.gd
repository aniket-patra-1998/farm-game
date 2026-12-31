class_name SkyBand
extends Node2D
## The strip of sky at the top of a panel, behind its title and counters (the interface's look, docs/UI.md
## "Barnlight"; the owner's idea, 3 Dec): the farm's own sky at this hour and in this weather, drawn by
## shaders/sky_band.gdshader. It asks the farm's clock and weather now and then (LOOK_EVERY), never each frame;
## on the low quality level it is the plain sky, with nothing moving.

const NAME := "SkyBand"   # not-ui (a node's name)
const META := &"sky_band"
const SHADER := preload("res://shaders/sky_band.gdshader")
const CORNER_PX := 92.0    # a sky round a corner has its sun and clouds as on a strip this tall
const LOOK_EVERY := 15.0   # seconds between looks at the farm's hour and weather
const LOW := "low"         # not-ui (the quality level with nothing moving)
const BELOW_HEADER := 0.6  # how far the strip reaches under a header, of the gap to the next row (BookPanel's)

var depth := Callable()   # the strip's lower edge, in its box (down its side: its right edge)
var notch := Callable()   # () -> Vector2: down the left side to its x and across the top to its y, over a lawn
var side := false         # down the box's left side (a pop-up's picture) instead of across its top
var corner := 0.0         # the box's own corner

var _look_in := 0.0
var _notch := Vector2.ZERO
var _size := Vector2.ZERO   # the strip as last drawn


## Gives `box` its sky (once), from its frame's top down to `depth` (a Callable giving that place in the box),
## under what the box holds and under the frame's line.
static func add_to(box: Control, corner_radius: float, depth_of: Callable, down_side := false) -> SkyBand:
	var band := (box.get_meta(META) if box.has_meta(META) else null) as SkyBand
	if band == null:
		band = SkyBand.new()
		band.name = NAME
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("line", UiTheme.size("frame_line"))
		m.set_shader_parameter("line_colour", UiTheme.color("frame_line"))
		band.material = m
		box.add_child(band, false, Node.INTERNAL_MODE_FRONT)
		box.move_child(band, 0)   # (under the frame's line)
		box.set_meta(META, band)
		box.resized.connect(band.fit)
		box.draw.connect(band.fit)   # (a box sized before it stood in the tree says nothing: it is drawn, though)
	band.corner = corner_radius
	band.depth = depth_of
	band.side = down_side
	(band.material as ShaderMaterial).set_shader_parameter("side", 1.0 if down_side else 0.0)
	band._size = Vector2.ZERO
	band.fit()
	band.look()
	return band


## Gives `box` its sky across the top, down to just under `header` (a row anywhere inside it: its title and close
## button), as every panel and card has it (docs/UI.md, "Sky, in three tiers"). Measured through the transforms,
## so a box growing in as it opens (UiFx) keeps the strip where it belongs.
static func under(box: Control, header: Control) -> SkyBand:
	var band := add_to(box, UiKit.PAPER_RADIUS, func() -> float:
		if not header.is_inside_tree():
			return 0.0
		var foot := box.get_global_transform().affine_inverse() * header.get_global_transform() \
			* Vector2(0, header.size.y)
		return foot.y + UiTheme.size("hud_gap") * BELOW_HEADER)
	header.resized.connect(band.fit)
	header.item_rect_changed.connect(band.fit)
	return band


## Gives `box` its sky down its left side and across its top, one sky round the corner, with a lawn at the foot of the
## side (a building's panel: the owner's pick, 31 Dec). `reach` () -> Vector2 is the side's width and the top's depth.
static func round_corner(box: Control, reach: Callable) -> SkyBand:
	var band := add_to(box, UiKit.PAPER_RADIUS, func() -> float: return 1.0)
	band.notch = reach
	var m := band.material as ShaderMaterial
	m.set_shader_parameter("base_px", CORNER_PX * UiTheme.scale())
	for part: String in ["lawn_top", "lawn_foot", "lawn_snow_top", "lawn_snow_foot"]:
		m.set_shader_parameter(part, UiTheme.color(part))
	band._size = Vector2.ZERO
	band.fit()
	return band


## The sun's (by night the moon's) place along the strip for `hour`: 0..1.
static func orb_at(hour: float) -> float:
	var day := DayCycle.sun_progress(hour)
	return clampf(day if day >= 0.0 else DayCycle.moon_progress(hour), 0.0, 1.0)


## Takes the box's size (and the strip's depth) again.
func fit() -> void:
	var box := get_parent() as Control
	if box == null or not depth.is_valid():
		return
	var b := UiTheme.size("frame_border")
	position = Vector2(b, b)
	if notch.is_valid():
		var at: Vector2 = (notch.call() as Vector2) - Vector2(b, b)
		if at != _notch:
			_notch = at
			queue_redraw()
			(material as ShaderMaterial).set_shader_parameter("notch", at)
	var reach := float(depth.call()) - b
	var size := (Vector2(reach, box.size.y - 2.0 * b) if side else Vector2(box.size.x - 2.0 * b, reach)).max(Vector2.ONE)
	if notch.is_valid():
		size = (box.size - Vector2(b, b) * 2.0).max(Vector2.ONE)
	if size == _size:
		return
	_size = size
	(material as ShaderMaterial).set_shader_parameter("size", size)
	(material as ShaderMaterial).set_shader_parameter("corner", maxf(0.0, corner - b))
	queue_redraw()


## Asks the farm's clock, weather and quality level.
func look() -> void:
	var m := material as ShaderMaterial
	var local := DayCycle.local_hour(Game.look_now(), DayCycle.device_bias_minutes())
	var hour := DayCycle.lit_hour(DayCycle.summer_hour(local, Game.season()))
	# (clear of the title and the close button; round a corner, over the building)
	var across := Vector2(0.03, 0.2) if notch.is_valid() else Vector2(0.3, 0.7)
	m.set_shader_parameter("sun", lerpf(across.x, across.y, orb_at(hour)))
	m.set_shader_parameter("snowing", float(Game.weather().get("snow", 0.0)))
	m.set_shader_parameter("still", 1.0 if Quality.level() == LOW else 0.0)


func _process(delta: float) -> void:
	_look_in -= delta
	if _look_in <= 0.0 and is_visible_in_tree():
		_look_in = LOOK_EVERY
		look()


func _draw() -> void:
	var size := _size
	if size.x <= 1.0 or size.y <= 1.0:
		return
	if notch.is_valid():   # (round a corner: the side and the top, never the paper between them)
		_piece(Rect2(0, 0, minf(_notch.x, size.x), size.y), size)
		_piece(Rect2(_notch.x, 0, size.x - _notch.x, minf(_notch.y, size.y)), size)
	else:
		_piece(Rect2(Vector2.ZERO, size), size)


## Draws the part `r` of a sky `whole` big.
func _piece(r: Rect2, whole: Vector2) -> void:
	if not r.has_area():
		return
	var corners := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	var at := PackedVector2Array()
	for c in corners:
		at.append(c / whole)
	draw_primitive(corners, PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE]), at)
