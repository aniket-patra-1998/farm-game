class_name FrameLine
extends Node2D
## The line of light inside a box's frame (the interface's look, docs/UI.md "Barnlight"): a thin gold line just
## inside the dusk frame of every panel, sheet, card and pop-up. On a box that takes the screen a glint travels
## round it (shaders/frame_line.gdshader); on one that stays up over the farm the line is still. At night the
## line burns warmer. One shared material each way; the line is drawn again only when its box changes size.

const NAME := "FrameLine"   # not-ui (a node's name)
const META := &"frame_line"
const SHADER := preload("res://shaders/frame_line.gdshader")
const CORNER_STEPS := 8     # points round a corner

static var _materials := {}   # travels (bool) -> ShaderMaterial

var radius := 0.0   # the box's own corner


## Gives `box` its line (once), under what it holds. `travels`: with the glint.
static func add_to(box: Control, corner: float, travels: bool) -> FrameLine:
	var line := (box.get_meta(META) if box.has_meta(META) else null) as FrameLine
	if line == null:
		line = FrameLine.new()
		line.name = NAME
		box.add_child(line, false, Node.INTERNAL_MODE_FRONT)   # (under what the box holds, and not one of its children
		box.set_meta(META, line)                                #  to the code that lays those out or counts them)
		box.resized.connect(line._fit)
	line.radius = corner
	line.material = _material(travels)
	line._fit()
	return line


static func _material(travels: bool) -> ShaderMaterial:
	if not _materials.has(travels):
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("travels", 1.0 if travels else 0.0)
		m.set_shader_parameter("lamp", UiTheme.color("frame_line_night"))
		_materials[travels] = m
	return _materials[travels]


## Lets go of the shared materials (a clean quit; UiKit.release_statics).
static func release_statics() -> void:
	_materials.clear()


func _fit() -> void:
	var box := get_parent() as Control
	if box == null:
		return
	position = box.size / 2.0
	queue_redraw()


func _draw() -> void:
	var box := get_parent() as Control
	if box == null:
		return
	var wide := UiTheme.size("frame_line")
	var inset := UiTheme.size("frame_border") + wide / 2.0
	var half := box.size / 2.0 - Vector2(inset, inset)
	if half.x <= 0.0 or half.y <= 0.0:
		return
	var r := clampf(radius - inset, 0.0, minf(half.x, half.y))
	var pts := PackedVector2Array()
	for corner in 4:   # from the right side's top, clockwise
		var sx := 1.0 if corner in [0, 1] else -1.0
		var sy := -1.0 if corner in [0, 3] else 1.0
		var mid := Vector2(sx * (half.x - r), sy * (half.y - r))
		var from := [-PI / 2.0, 0.0, PI / 2.0, PI][corner] as float
		for k in CORNER_STEPS + 1:
			var a := from + PI / 2.0 * float(k) / float(CORNER_STEPS)
			pts.append(mid + Vector2(cos(a), sin(a)) * r)
	pts.append(pts[0])
	draw_polyline(pts, UiTheme.color("frame_line"), wide, true)
