class_name FrameLine
extends Node2D
## The line of light inside a box's frame (the interface's look, docs/UI.md "Barnlight"): a thin gold line just
## inside the dusk frame of every panel, sheet, card and pop-up. On a box that takes the screen a glint travels
## round it (shaders/frame_line.gdshader); on one that stays up over the farm the line is still. At night the
## line burns warmer. One shared material each way; the line is drawn again only when its box changes size.

const NAME := "FrameLine"   # not-ui (a node's name)
const META := &"frame_line"
const SHADER := preload("res://shaders/frame_line.gdshader")

static var _materials := {}   # travels (bool) -> ShaderMaterial

var radius := 0.0   # the box's own corner

var _fitted := Vector2(-1, -1)   # the box's size the line was last drawn for


## Gives `box` its line (once), under what it holds. `travels`: with the glint.
static func add_to(box: Control, corner: float, travels: bool) -> FrameLine:
	var line := (box.get_meta(META) if box.has_meta(META) else null) as FrameLine
	if line == null:
		line = FrameLine.new()
		line.name = NAME
		box.add_child(line, false, Node.INTERNAL_MODE_FRONT)   # (under what the box holds, and not one of its children
		box.set_meta(META, line)                                #  to the code that lays those out or counts them)
		box.resized.connect(line._fit)
		box.draw.connect(line._fit)   # (a box sized before it stood in the tree says nothing: it is drawn, though)
	line.radius = corner
	line.material = _material(travels)
	line._fitted = Vector2(-1, -1)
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
	if box.size == _fitted:
		return
	_fitted = box.size
	position = box.size / 2.0
	queue_redraw()


func _draw() -> void:
	var box := get_parent() as Control
	if box == null:
		return
	var wide := UiTheme.size("frame_line")
	var inset := UiTheme.size("frame_border")
	var half := box.size / 2.0 - Vector2(inset, inset)
	if half.x <= wide or half.y <= wide:
		return
	var ring := StyleBoxFlat.new()   # (a rounded ring, smooth at any size; drawn round the node's own middle)
	ring.draw_center = false
	ring.border_color = UiTheme.color("frame_line")
	ring.set_border_width_all(ceili(wide))
	ring.set_corner_radius_all(int(clampf(radius - inset, 0.0, minf(half.x, half.y))))
	ring.anti_aliasing_size = 0.6
	ring.draw(get_canvas_item(), Rect2(-half, half * 2.0))
