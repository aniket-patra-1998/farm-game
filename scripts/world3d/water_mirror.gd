class_name WaterMirror
extends Node
## One mirror for every still water on the farm (docs/WATER.md, "Mirror"; owner's pick, 17 Dec). Every
## water lies at about the same height (a pond's surface), so one camera under that plane, mirrored from the
## farm's, sees the world as the water would show it; it renders a small picture the water shader samples (its x
## flipped: a mirror's camera turned to be a real one). Its background is clear: where nothing stands above the
## water the shader paints the sky. The flat ground is on its own layer the mirror leaves out (ModelKit.GROUND_LAYER),
## and a yard under the water's plane hides itself from an eye below the ground (shaders/yard3d). On a quality
## level without it (Quality `water_mirror`) the picture is not drawn and the water shows its painted sky.
## It costs a second look at the farm, so it is drawn only while some still water is on the screen, and only the part
## of the screen that water is in (22 Dec: drawn whole and always, it doubled the draws with no water in sight).

const PLANE := 0.03           # the water's height (PondModel.WATER_LEVEL): the mirror's plane
const SHARE := 0.35           # of the screen's size, the mirror's picture (a soft, painted reflection needs little)

const PAD := 0.03             # of the screen, kept round the water in the picture: its ripples and blur reach out
const STEP := 0.25            # the picture's sides grow in these steps of the screen's (a new size is a new picture)

var source: Camera3D          # the farm's camera, followed
var objects: Objects3D        # the farm's things: where its still water is
var _view: SubViewport
var _eye: Camera3D
var _allowed := false         # the quality level has the mirror
var _on := false              # its picture is being drawn


func _ready() -> void:
	_view = SubViewport.new()
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_DISABLED
	_view.positional_shadow_atlas_size = 0
	add_child(_view)
	_eye = Camera3D.new()
	var plain := Environment.new()   # (the farm's own light and air, without its fog and grade: a calm reflection)
	plain.background_mode = Environment.BG_CLEAR_COLOR
	plain.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	plain.ambient_light_color = Color(0.6, 0.65, 0.7)
	_eye.environment = plain
	_eye.cull_mask = 0xFFFFF & ~ModelKit.GROUND_LAYER & ~ModelKit.NIGHT_LAYER & ~Outline3D.LAYER
	_view.add_child(_eye)
	Quality.notifier.emitted.connect(_apply_quality)
	_on = true
	_show(false)   # (until water is seen)
	_apply_quality()


func _exit_tree() -> void:
	if Quality.notifier.emitted.is_connected(_apply_quality):
		Quality.notifier.emitted.disconnect(_apply_quality)


## The mirror's camera (tests).
func eye() -> Camera3D:
	return _eye


## On a level with the mirror and with water on the screen, its picture is drawn and every water shows it; without,
## neither.
func _apply_quality() -> void:
	_allowed = bool(Quality.value("water_mirror"))
	_show(_allowed and seen().has_area())


## Whether its picture is being drawn (tests, tools).
func drawing() -> bool:
	return _on


## The part of the screen (0..1 each way) the still water on the farm takes, padded; no area: none is in view.
func seen() -> Rect2:
	if source == null or objects == null or not source.is_inside_tree():
		return Rect2()
	var screen := source.get_viewport().get_visible_rect().size
	var out := Rect2()
	for water: PackedVector3Array in objects.still_waters():
		var on_screen := Rect2(source.unproject_position(water[0]) / screen, Vector2.ZERO)
		for corner in water:
			on_screen = on_screen.expand(source.unproject_position(corner) / screen)
		on_screen = on_screen.grow(PAD).intersection(Rect2(0, 0, 1, 1))
		if on_screen.has_area():
			out = out.merge(on_screen) if out.has_area() else on_screen
	return out


## The part of the screen the picture covers for water in `water`: its sides rounded up to a STEP, inside the screen.
static func window_for(water: Rect2) -> Rect2:
	var size := (water.size / STEP).ceil() * STEP
	size = size.min(Vector2.ONE)
	return Rect2(water.position.clamp(Vector2.ZERO, Vector2.ONE - size), size)


func _show(on: bool) -> void:
	if on == _on:
		return
	_on = on
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	for m: ShaderMaterial in [DecorMotion.water(), DecorMotion.pond_water()]:
		m.set_shader_parameter("mirror", _view.get_texture())
		m.set_shader_parameter("mirror_on", 1.0 if on else 0.0)


func _process(_delta: float) -> void:
	if source == null or not _allowed:
		return
	var water := seen()
	_show(water.has_area())
	if not _on:
		return
	var window := window_for(water)
	var screen := get_viewport().get_visible_rect().size
	var size := screen * SHARE * window.size
	_view.size = Vector2i(maxi(int(size.x), 16), maxi(int(size.y), 16))
	# The window as the mirror has it: left and right swapped (the water shader reads it the same way).
	var from := Vector2(1.0 - window.end.x, window.position.y)
	for m: ShaderMaterial in [DecorMotion.water(), DecorMotion.pond_water()]:
		m.set_shader_parameter("mirror_from", from)
		m.set_shader_parameter("mirror_part", window.size)
	_eye.projection = source.projection   # (flat, as the farm is seen: IsoProjection)
	_eye.size = source.size * window.size.y
	_eye.fov = source.fov
	_eye.near = source.near
	_eye.far = source.far
	_eye.keep_aspect = source.keep_aspect
	# The farm's own ambient light, as the hour has it (a fixed one would light the reflection at night as by day).
	var farm_air := source.environment if source.environment != null else source.get_world_3d().environment
	if farm_air != null:
		var air := _eye.environment
		air.ambient_light_source = farm_air.ambient_light_source
		air.ambient_light_color = farm_air.ambient_light_color
		air.ambient_light_energy = farm_air.ambient_light_energy
		air.tonemap_mode = farm_air.tonemap_mode
		air.tonemap_exposure = farm_air.tonemap_exposure
	# The mirror of the farm's camera in the water's plane, its x turned back so it is a camera that can render
	# (a mirrored basis is left-handed): its picture is the reflection with left and right swapped.
	var b := source.global_transform.basis
	var flip := Basis(Vector3(1, 0, 0), Vector3(0, -1, 0), Vector3(0, 0, 1))
	var mirrored := flip * b
	mirrored.x = -mirrored.x
	var o := source.global_transform.origin
	var middle := from + window.size / 2.0 - Vector2(0.5, 0.5)   # (the window's middle from the picture's)
	var aside := mirrored.x.normalized() * middle.x * source.size * screen.aspect() \
		- mirrored.y.normalized() * middle.y * source.size
	_eye.global_transform = Transform3D(mirrored, Vector3(o.x, 2.0 * PLANE - o.y, o.z) + aside)
