class_name WaterMirror
extends Node
## What the farm's still waters mirror (docs/WATER.md, "Mirror"; owner's picks, 17 and 22 Dec). Every water lies at
## about the same height and the farm's camera never turns, it only slides and zooms: so what a pond shows of the
## farm above it is the same wherever the camera is, and is drawn once and kept, not every frame. One small camera
## under the water's plane, mirrored from the farm's, is framed on the waters in view and draws one picture of
## them; the water shader finds its place in it by where it is in the world. The picture is drawn again when other
## waters come into view, when the farm or the light has changed, and now and then (KEEP); with no water in view
## nothing is drawn. Only what stands still is in it (`show_still`: LAYER): an animal or a sign would leave its
## reflection behind as it moved. On a quality level without it (Quality `water_mirror`) the water shows its
## painted sky.

const LAYER := 1 << 13        # the render layer of what the water mirrors: buildings, trees, decorations, fences
const PLANE := 0.03           # the water's height (PondModel.WATER_LEVEL): the mirror's plane
const MARGIN := 0.15          # tiles round the waters the picture takes in: the ripples look a little past them
const PX_TILE := 120.0        # the picture's pixels a tile, as long as it stays under..
const PX_MOST := 1024         # ..this many along its longer side
const NEAR := 6.0             # what stands this near a water (tiles) can be seen in it
const DEEP := 8.0             # how far under the plane the eye stands..
const FAR := 26.0             # ..and how far it sees
const KEEP := 20.0            # seconds a picture is kept at most (each new one catches the trees at another sway: at 4
                              # seconds the reflections were seen to jump)
const SETTLE := 1.0           # a change to the farm is drawn this long after it (what was placed has landed)
const LOOK := 1.0             # the farm's waters are looked up this often (a farm goes up over many frames)
const LIGHT_STEP := 0.05      # the night this much deeper or lighter: drawn again at once
const OVERCAST := Color("#aebac2")   # a clouded sky in the water..
const OVERCAST_MOST := 0.7    # ..this much of it under full cloud
const SKY_STEP := 0.01        # the least change of the sky the waters are told of
const LOOKS_DOWN := 0.1       # the farm's camera looks down at least this much once it is aimed
const ROOMY := 4.0            # a picture framed on this many times the waters in view is framed again

var source: Camera3D          # the farm's camera, followed
var objects: Objects3D        # what stands on the farm: its waters, and what is near them
var drawn := 0                # how many pictures were drawn (tests, tools)

# Two pictures take turns: the waters show the one that is ready while the other is drawn. The waters stand in what is
# drawn, and a picture may not be shown in the drawing of itself (23 Dec: the phones' renderer refuses it, the tools'
# one said nothing).
var _views: Array[SubViewport] = [null, null]
var _last := 0                   # the picture drawn last..
var _ready_next := {}            # ..and where it lies, till the frame it is drawn in is over ({}: the waters have it)
var _on := false
var _waters: Array[Rect2] = []   # the farm's still waters, on the ground (x, z)
var _look_in := 0.0              # seconds until they are looked up again
var _frame := Rect2()            # what the kept picture is framed on (none: not drawn yet)
var _age := 0.0
var _dark := 0.0
var _sky_high := Color.BLACK     # the sky the waters were last told of (set_sky)
var _sky_low := Color.BLACK
var _sun_way := Vector2.ZERO
var _daylight := Vector3.ZERO


func _ready() -> void:
	for k in _views.size():
		_views[k] = _picture()
		add_child(_views[k])
	Quality.notifier.emitted.connect(_apply_quality)
	Game.objects_changed.connect(_on_farm_changed)
	Game.object_changed.connect(_on_thing_changed)
	_apply_quality()


## One of the two pictures: its view, with the mirrored camera in it.
static func _picture() -> SubViewport:
	var view := SubViewport.new()
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X   # (drawn now and then, not each frame: a clean edge costs little)
	view.positional_shadow_atlas_size = 0
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var eye_in := Camera3D.new()
	var plain := Environment.new()   # (the farm's own light and air, without its fog and grade: a calm reflection)
	plain.background_mode = Environment.BG_CLEAR_COLOR
	plain.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	plain.ambient_light_color = Color(0.6, 0.65, 0.7)
	eye_in.environment = plain
	eye_in.cull_mask = LAYER
	eye_in.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye_in.keep_aspect = Camera3D.KEEP_HEIGHT
	eye_in.near = 0.05
	eye_in.far = FAR
	view.add_child(eye_in)
	return view


func _exit_tree() -> void:
	if Quality.notifier.emitted.is_connected(_apply_quality):
		Quality.notifier.emitted.disconnect(_apply_quality)


## The mirror's camera (tests).
func eye() -> Camera3D:
	return _views[_last].get_child(0)


## The picture the waters show (tests).
func shown() -> Texture2D:
	return _views[_last if _ready_next.is_empty() else 1 - _last].get_texture()


## What the kept picture is framed on, on the ground (tests).
func framed() -> Rect2:
	return _frame


## On a level with the mirror, its picture is drawn and every water shows it; without, neither.
func _apply_quality() -> void:
	_on = bool(Quality.value("water_mirror"))
	_frame = Rect2()
	for m: ShaderMaterial in _materials():
		m.set_shader_parameter("mirror", shown())
		m.set_shader_parameter("mirror_on", 1.0 if _on else 0.0)


## The sky every water shows (Farm3D.set_daylight, each frame): blue overhead, `low` toward the horizon, both greyer the
## more `cover` of cloud there is, which way `to_sun` is, and the `light` that falls
## on level ground. Told only when it has moved on by what can be seen.
func set_sky(high: Color, low: Color, cover: float, to_sun: Vector3, light := Vector3.ONE) -> void:
	high = high.lerp(OVERCAST, cover * OVERCAST_MOST)
	low = low.lerp(OVERCAST, cover * OVERCAST_MOST)
	var way := Vector2(to_sun.x, to_sun.z).normalized()
	if _far(high, _sky_high) < SKY_STEP and _far(low, _sky_low) < SKY_STEP \
			and (way - _sun_way).length() < SKY_STEP and (light - _daylight).length() < SKY_STEP:
		return
	_sky_high = high
	_sky_low = low
	_sun_way = way
	_daylight = light
	for m: ShaderMaterial in _materials():
		m.set_shader_parameter("sky_high", high)
		m.set_shader_parameter("sky_low", low)
		m.set_shader_parameter("sun_way", way)
		m.set_shader_parameter("daylight", light)


static func _far(a: Color, b: Color) -> float:
	return maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b)))


static func _materials() -> Array[ShaderMaterial]:
	return [DecorMotion.water(), DecorMotion.pond_water(), WaterRings.material(), DecorMotion.ice(),
		DecorMotion.ice_foot()]


func _on_farm_changed() -> void:
	_age = maxf(_age, KEEP - SETTLE)


func _on_thing_changed(_uid: int) -> void:
	_on_farm_changed()


func _process(delta: float) -> void:
	if not _on or source == null or objects == null:
		return
	_hand_over()
	_age += delta
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOK
		_waters = objects.still_waters()
	if _waters.is_empty():
		return
	var seen := in_view()
	if not seen.has_area():
		return
	var dark := float(ShaderGlobals.value(&"dark"))
	var fits := _frame.encloses(seen) and _frame.get_area() <= seen.get_area() * ROOMY
	if fits and _age < KEEP and absf(dark - _dark) < LIGHT_STEP:
		return
	_dark = dark
	_draw(seen)


## The ground all the waters now on screen lie in (no area: none is).
func in_view() -> Rect2:
	var b := source.global_transform.basis.orthonormalized()
	if b.z.y < LOOKS_DOWN:
		return Rect2()   # (the farm's first frame: its camera is not aimed yet)
	var o := source.global_transform.origin
	var screen := source.get_viewport().get_visible_rect().size
	var half := Vector2(source.size * screen.x / maxf(screen.y, 1.0), source.size) / 2.0
	var out := Rect2()
	for w in _waters:
		var mid := w.get_center()
		var off := Vector3(mid.x, PLANE, mid.y) - o
		var reach := w.size.length() / 2.0
		if absf(off.dot(b.x)) > half.x + reach or absf(off.dot(b.y)) > half.y + reach:
			continue
		out = w if not out.has_area() else out.merge(w)
	return out


## Draws the picture framed on `waters`, once, and tells the water shader where it lies.
func _draw(waters: Rect2) -> void:
	_last = 1 - _last
	var view := _views[_last]
	var lens := eye()
	_frame = waters
	_age = 0.0
	drawn += 1
	for thing in objects.near(waters.grow(NEAR)):
		show_still(thing)
	# The farm's own ambient light, as the hour has it (a fixed one would light the reflection at night as by day).
	var farm_air := source.environment if source.environment != null else source.get_world_3d().environment
	if farm_air != null:
		var air := lens.environment
		air.ambient_light_source = farm_air.ambient_light_source
		air.ambient_light_color = farm_air.ambient_light_color
		air.ambient_light_energy = farm_air.ambient_light_energy
		air.tonemap_mode = farm_air.tonemap_mode
		air.tonemap_exposure = farm_air.tonemap_exposure
	# The farm's camera mirrored in the water's plane, its x turned back so it is a camera that can render (a
	# mirrored basis is left-handed); the shader goes by these same axes, so nothing has to be swapped there.
	var b := source.global_transform.basis.orthonormalized()
	var turned := Basis(Vector3(1, 0, 0), Vector3(0, -1, 0), Vector3(0, 0, 1)) * b
	turned.x = -turned.x
	var room := waters.grow(MARGIN)
	var mid := Vector3(room.get_center().x, PLANE, room.get_center().y)
	var half := Vector3(room.size.x / 2.0, 0.0, room.size.y / 2.0)
	var span := Vector2(absf(turned.x.x) * half.x + absf(turned.x.z) * half.z,
		absf(turned.y.x) * half.x + absf(turned.y.z) * half.z) * 2.0
	var px := minf(PX_TILE, PX_MOST / maxf(span.x, span.y))
	view.size = Vector2i(maxi(roundi(span.x * px), 16), maxi(roundi(span.y * px), 16))
	lens.size = span.y
	span.x = span.y * view.size.x / view.size.y   # (whole pixels: what the eye really takes in)
	var at := mid + turned.z * DEEP
	lens.global_transform = Transform3D(turned, at)
	_ready_next = {"eye_at": at, "eye_right": turned.x, "eye_up": turned.y, "eye_span": span}
	view.render_target_update_mode = SubViewport.UPDATE_ONCE


## The picture drawn last is ready (its frame is over): the waters show it, and where it lies.
func _hand_over() -> void:
	if _ready_next.is_empty():
		return
	var lies := _ready_next
	_ready_next = {}
	for m: ShaderMaterial in _materials():
		m.set_shader_parameter("mirror", shown())
		for key: String in lies:
			m.set_shader_parameter(key, lies[key])


## Puts everything that stands still under `n` on the mirror's layer: not an animal, a pond's own life or a shade on
## the grass, and not what is on another layer than the farm's own (the night's pools of light).
static func show_still(n: Node) -> void:
	if n is Animal3D or n is PondLife or n is GroundShade:
		return
	var g := n as GeometryInstance3D
	if g != null and g.layers & 1 != 0:
		g.layers |= LAYER
	for c in n.get_children():
		show_still(c)
