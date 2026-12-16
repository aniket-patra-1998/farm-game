class_name WaterMirror
extends Node
## One mirror for every still water on the farm (docs/WATER.md, "Mirror"; owner's pick, 17 Dec). Every
## water lies at about the same height (a pond's surface), so one camera under that plane, mirrored from the
## farm's, sees the world as the water would show it; it renders a small picture the water shader samples (its x
## flipped: a mirror's camera turned to be a real one). Its background is clear: where nothing stands above the
## water the shader paints the sky. The flat ground is on its own layer the mirror leaves out (ModelKit.GROUND_LAYER),
## and a yard under the water's plane hides itself from an eye below the ground (shaders/yard3d). On a quality
## level without it (Quality `water_mirror`) the picture is not drawn and the water shows its painted sky.

const PLANE := 0.03           # the water's height (PondModel.WATER_LEVEL): the mirror's plane
const SHARE := 0.35           # of the screen's size, the mirror's picture (a soft, painted reflection needs little)

var source: Camera3D          # the farm's camera, followed
var _view: SubViewport
var _eye: Camera3D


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
	_apply_quality()


func _exit_tree() -> void:
	if Quality.notifier.emitted.is_connected(_apply_quality):
		Quality.notifier.emitted.disconnect(_apply_quality)


## The mirror's camera (tests).
func eye() -> Camera3D:
	return _eye


## On a level with the mirror, its picture is drawn and every water shows it; without, neither.
func _apply_quality() -> void:
	var on := bool(Quality.value("water_mirror"))
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	for m: ShaderMaterial in [DecorMotion.water(), DecorMotion.pond_water()]:
		m.set_shader_parameter("mirror", _view.get_texture())
		m.set_shader_parameter("mirror_on", 1.0 if on else 0.0)


func _process(_delta: float) -> void:
	if source == null or _view.render_target_update_mode == SubViewport.UPDATE_DISABLED:
		return
	var size := get_viewport().get_visible_rect().size * SHARE
	_view.size = Vector2i(maxi(int(size.x), 16), maxi(int(size.y), 16))
	_eye.projection = source.projection
	_eye.size = source.size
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
	_eye.global_transform = Transform3D(mirrored, Vector3(o.x, 2.0 * PLANE - o.y, o.z))
