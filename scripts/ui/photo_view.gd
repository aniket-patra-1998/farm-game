class_name PhotoView
extends TextureRect
## A thing's photo (ItemIcons.photo) filling its place edge to edge, its corners round: a card's top, a page's side, a
## size's tile. What does not fit is cut from the sky and the grass, never squeezed.

const SHADER := preload("res://shaders/photo_round.gdshader")
const MIDDLE := 0.49   # where down the photo its middle is taken, when it is cut: the thing stands a little low
const EDGE := 0.05     # (ItemIcons.where leaves this much air round the thing)
const LOCKED := Color(0.62, 0.62, 0.62, 0.9)

var corners := Vector4.ZERO:   # top left, top right, bottom right, bottom left
	set(value):
		corners = value
		_fit()

var _thing := Vector2(0.0, 1.0)   # where down the photo the thing itself begins and ends


## `picture`: an item's id, or a building's at a size (ItemIcons.at).
static func of(picture: String, radii := Vector4.ZERO) -> PhotoView:
	var out := PhotoView.new()
	out.corners = radii
	out.show_photo(picture)
	return out


func _init() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	material = ShaderMaterial.new()
	(material as ShaderMaterial).shader = SHADER
	resized.connect(_fit)


func show_photo(picture: String) -> void:
	texture = ItemIcons.photo(picture)
	var part := ItemIcons.where(picture)
	_thing = Vector2(float(part[1]), float(part[1]) + float(part[2])) + Vector2(EDGE, -EDGE) * float(part[2])
	_fit()


## Where down the photo the part shown begins, when `high` of it is: lower than usual for a tall thing, so its feet are
## in it, but never past its head.
func part_top(high: float) -> float:
	var top := clampf(MIDDLE - high * 0.5, 0.0, 1.0 - high)
	return clampf(clampf(_thing.y - high, top, maxf(top, _thing.x)), 0.0, 1.0 - high)


func _fit() -> void:
	var m := material as ShaderMaterial
	if m == null or size.x < 1.0 or size.y < 1.0:
		return
	var seen := size / maxf(size.x, size.y)   # (a photo is square)
	m.set_shader_parameter("size", size)
	m.set_shader_parameter("corners", corners)
	var top := part_top(seen.y)
	m.set_shader_parameter("part", Vector4((1.0 - seen.x) * 0.5, top, seen.x, seen.y))
