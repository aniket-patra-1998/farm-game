class_name Outline3D
extends Node
## The line of light round the buildings that can take what is being carried (owner, 2 Dec: a box round a
## building "is not the desired presentation"; the line must follow the building itself). The buildings picked
## are put on a render layer of their own, a second camera that matches the farm's draws only that layer into a
## small see-through picture (the mask), and shaders/outline_mask.gdshader draws the line just outside the
## shapes in it, over the farm and under the interface. Which buildings is not decided here: FarmGrid gives the
## homes HousingSystem says fit. Nothing is drawn, and the second camera rests, while there are none.

const LAYER := 1 << 11          # the render layer of the buildings picked (ModelKit.NIGHT_LAYER is 1 << 10)
const MASK_SHARE := 0.5         # the mask's size, of the screen's (the line is soft, so half is plenty)
const FLAT := 0.02              # a part lower than this is ground (a yard's grass, an apron of dirt)
const SKIP_UNDER := "when_plan" # the frame of what a building's next size adds is not the building
const BREATH := Vector2(0.9, 2.4)   # the line's strength falls to this share and back, once in this many seconds
const HOT_GROW := 0.02          # the part of the view round the one under the finger, grown by this much of it
const SHADER := preload("res://shaders/outline_mask.gdshader")

var _view: SubViewport
var _eye: Camera3D
var _rect: ColorRect
var _material: ShaderMaterial
var _marked := {}     # uid -> [the model's node id, its parts on the layer]
var _picked: Array[int] = []


func _ready() -> void:
	_view = SubViewport.new()
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_DISABLED
	_view.debug_draw = Viewport.DEBUG_DRAW_UNSHADED   # (only the shapes matter: no light, no shadows)
	_view.positional_shadow_atlas_size = 0
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_eye = Camera3D.new()
	_eye.cull_mask = LAYER
	var plain := Environment.new()   # (none of the farm's fog, glow or grade in the mask)
	plain.background_mode = Environment.BG_CLEAR_COLOR
	_eye.environment = plain
	_view.add_child(_eye)
	var layer := CanvasLayer.new()
	layer.layer = 0   # over the farm, under the interface
	add_child(layer)
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.set_shader_parameter("mask", _view.get_texture())
	_rect = ColorRect.new()
	_rect.material = _material
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.visible = false
	layer.add_child(_rect)


## Shows the line round the things `models` (uid -> its model's node) and no others; `yard_of(uid)` says whether
## a thing's yard is part of its shape (asked once, when it is first picked); `hot` is the part of the view (0..1
## both ways) round the one under the finger, or an empty rect. Called every frame by Farm3D with `camera` as the
## farm's; cheap when nothing changed.
func show_round(models: Dictionary, yard_of: Callable, camera: Camera3D, hot := Rect2()) -> void:
	for uid: int in _marked.keys():
		var node := instance_from_id(int(_marked[uid][0]))
		if not models.has(uid) or node == null or node != models[uid]:
			_unmark(uid)
	for uid: int in models:
		if not _marked.has(uid) and is_instance_valid(models[uid]):
			var parts := shape_of(models[uid], bool(yard_of.call(uid)))
			for part: GeometryInstance3D in parts:
				part.layers |= LAYER
			_marked[uid] = [(models[uid] as Node).get_instance_id(), parts]
	_picked.assign(_marked.keys())
	var on := not _marked.is_empty()
	_rect.visible = on
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if not on:
		return
	var full := get_viewport().get_visible_rect().size
	var pixels := Vector2i((Vector2(get_tree().root.size) * MASK_SHARE).max(Vector2.ONE))
	if _view.size != pixels:
		_view.size = pixels
	_eye.global_transform = camera.global_transform
	_eye.projection = camera.projection
	_eye.keep_aspect = camera.keep_aspect
	_eye.size = camera.size
	_eye.fov = camera.fov
	_eye.near = camera.near
	_eye.far = camera.far
	_eye.h_offset = camera.h_offset
	_eye.v_offset = camera.v_offset
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * TAU / BREATH.y)
	_material.set_shader_parameter("aspect", full.x / maxf(full.y, 1.0))
	_material.set_shader_parameter("strength", lerpf(BREATH.x, 1.0, beat))
	var wide := hot.grow(HOT_GROW)
	_material.set_shader_parameter("hot", Vector4(wide.position.x, wide.position.y, wide.end.x, wide.end.y))
	_material.set_shader_parameter("hot_more", 1.0 if hot.has_area() else 0.0)


## The things the line is round now (for tests).
func picked() -> Array[int]:
	return _picked


## The parts of a building's model that make its shape: everything it shows but what lives or is kept in it
## (BuildingFill: animals in its yard, a stored tree beside it), the frame of its next size, the pools of light it
## throws at night, and (unless its yard is part of it: `yard`) the flat ground under it.
static func shape_of(model: Node, yard: bool) -> Array[GeometryInstance3D]:
	var out: Array[GeometryInstance3D] = []
	if model != null:
		_gather(model, yard, out)
	return out


static func _gather(node: Node, yard: bool, out: Array[GeometryInstance3D]) -> void:
	if node is BuildingFill or str(node.name).begins_with(SKIP_UNDER) \
			or (node is Node3D and not (node as Node3D).visible):
		return
	if node is MeshInstance3D or node is MultiMeshInstance3D:
		var part := node as GeometryInstance3D
		var lit_only := part.layers & ModelKit.NIGHT_LAYER != 0 and part.layers & 1 == 0
		if not lit_only and (yard or part.get_aabb().size.y > FLAT):
			out.append(part)
	for child in node.get_children():
		_gather(child, yard, out)


func _unmark(uid: int) -> void:
	for part: Variant in _marked[uid][1]:
		if is_instance_valid(part):
			(part as GeometryInstance3D).layers &= ~LAYER
	_marked.erase(uid)


func _exit_tree() -> void:
	for uid: int in _marked.keys():
		_unmark(uid)
