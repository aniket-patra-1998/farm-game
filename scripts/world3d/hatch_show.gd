class_name HatchShow
extends Node3D
## Two full homes become one (MergeSystem.hatch; the simple version the owner picked, 1 Jan 2027): wherever they stand,
## each shrinks into a light, the two lights fly into the golden egg, it rocks twice, cracks, and in its light the new
## home stands. The farm is changed and saved before this starts, so nothing hangs on it: a tap ends it at once, and
## with Reduce motion it is not played at all. Everything is worked out from the time alone (`at`).
## Objects3D hands it the models (`hand`); Farm3D moves the view by its signals.

signal sets_off                   # the homes go: what stands in their yards goes with them
signal comes_in(seconds: float)   # the lights set off: the view goes to the egg with them
signal revealed                   # the new home is there from here on
signal ended

const SHRINK := Vector2(0.6, 1.25)   # the homes go into their lights..
const FLY := Vector2(1.2, 2.2)       # ..which fly to the egg..
const ROCKS := [2.5, 2.95]           # ..which rocks twice..
const CRACK := 3.3                   # ..and opens
const READY := 3.47                  # the new home stands there from here on
const LENGTH := 5.3
const ROCK_TIME := 0.4
const LEANS := 0.24                  # ..this far, in radians
const TAKES := 0.3                   # the egg swells for this long as the lights reach it..
const SWELLS := 0.16                 # ..by this much
const LIGHTS := [Color(1.0, 0.82, 0.36), Color(0.55, 0.9, 1.3)]   # one home's light, and the other's
const SPARKS := [Color("#ffe08a"), Color("#a8e6ff")]              # ..and the sparks it leaves
const LIGHT_SIZE := 2.1
const ARC := 1.5                     # how high they fly
const TRAIL := 56
const TRAIL_LASTS := 0.55
const FEATHERS := 16
const DOWN := [Color("#ffffff"), Color("#fff6e2"), Color("#e8a468")]
const BURST := Color(1.25, 1.2, 1.1)
const BURST_SIZE := Vector2(1.5, 17.0)
const LIGHT_HIGH := 0.5              # where a light leaves its home, and where it goes into the egg
const ROOM := 40.0                   # what is drawn of it reaches this far from the egg, at most

var _homes: Array[Node3D] = []
var _egg: MergeEgg
var _middle := Vector3.ZERO          # the egg's place
var _bulbs: Array[MeshInstance3D] = []
var _burst: MeshInstance3D
var _trail: MultiMeshInstance3D
var _down: MultiMeshInstance3D
var _glow: StandardMaterial3D
var _t := 0.0
var _last := -1.0


## Takes over the two homes' models and the egg's, each where it stands, and starts; they go with it.
func hand(homes: Array[Node3D], egg: Node3D) -> void:
	_homes = homes
	_middle = egg.position
	_egg = egg.find_children("*", "MergeEgg", true, false)[0] as MergeEgg   # not-ui (a class's name)
	_glow = _light(Color(LIGHTS[0], 0.0))
	_glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	for home in homes:
		_overlay(home)
		_bulbs.append(_soft_light())
	_burst = _soft_light()
	_trail = _swarm(TRAIL, _petal(0.05, 0.068))
	_down = _swarm(FEATHERS, _petal(0.13, 0.042))
	at(0.0)


func _process(delta: float) -> void:
	_t += delta
	at(_t)
	if _t >= LENGTH:
		_end()


## Ends it now (a tap): the new home stands there.
func skip() -> void:
	if _last < READY:
		revealed.emit()
	_end()


func _end() -> void:
	set_process(false)
	for node: Node3D in _homes + [_egg.get_parent()]:
		node.queue_free()
	ended.emit()
	queue_free()


## Everything as it is `t` seconds in.
func at(t: float) -> void:
	for cue: Array in [[SHRINK.x, "merge_gather"], [FLY.x, "merge_fly"], [FLY.y, "merge_in"], [ROCKS[0], "egg_rocks"],
			[ROCKS[1], "egg_rocks"], [CRACK, "egg_cracks"], [READY, "merge_reveal"]]:
		if _last < float(cue[0]) and t >= float(cue[0]):
			Feedback.moment(str(cue[1]))
	if _last < SHRINK.x and t >= SHRINK.x:
		sets_off.emit()
	if _last < FLY.x and t >= FLY.x:
		comes_in.emit(FLY.y - FLY.x)
	if _last < READY and t >= READY:
		revealed.emit()
	_last = t
	_homes_go(t)
	_lights_fly(t)
	_egg_goes(t)
	_feathers_fall(t)


func _homes_go(t: float) -> void:
	var u := clampf((t - SHRINK.x) / (SHRINK.y - SHRINK.x), 0.0, 1.0)
	_glow.albedo_color.a = 0.35 * smoothstep(0.1, SHRINK.x, t) + 0.6 * u
	for home in _homes:
		home.visible = u < 1.0
		home.process_mode = Node.PROCESS_MODE_INHERIT if u < 1.0 else Node.PROCESS_MODE_DISABLED   # (its ducks are in)
		home.scale = Vector3.ONE * maxf(1.0 + 0.05 * sin(PI * clampf(u * 2.5, 0.0, 1.0)) - pow(u, 1.8), 0.001)


## Where home `k`'s light is, `u` of its way along.
func _way(k: int, u: float) -> Vector3:
	var high := Vector3(0, LIGHT_HIGH, 0)
	return (_homes[k].position + high).lerp(_middle + high, u) + Vector3(0, ARC * sin(PI * u), 0)


static func _along(t: float) -> float:
	return smoothstep(0.0, 1.0, (t - FLY.x) / (FLY.y - FLY.x))


func _lights_fly(t: float) -> void:
	var on := smoothstep(SHRINK.x + 0.2, SHRINK.y, t) * (1.0 - smoothstep(FLY.y, FLY.y + 0.2, t))
	for k in _bulbs.size():
		_bulbs[k].visible = on > 0.0
		_bulbs[k].position = _way(k, _along(t))
		_bulbs[k].scale = Vector3.ONE * LIGHT_SIZE * maxf(on, 0.001)
		(_bulbs[k].material_override as StandardMaterial3D).albedo_color = LIGHTS[k % LIGHTS.size()]
	var facing := _facing()
	for i in TRAIL:
		var k := i % maxi(_homes.size(), 1)
		var born := lerpf(FLY.x, FLY.y, i / float(TRAIL))
		var age := t - born
		var size := clampf(1.0 - age / TRAIL_LASTS, 0.0, 1.0) if age > 0.0 else 0.0
		var spot := _way(k, _along(born)) + Vector3(_own(i, 1) - 0.5, _own(i, 2) - 0.5 - 0.6 * age, _own(i, 3) - 0.5) * 0.35
		_put(_trail, i, facing, size, spot, SPARKS[k % SPARKS.size()])


func _egg_goes(t: float) -> void:
	var lean := 0.0
	for from: float in ROCKS:
		var s := (t - from) / ROCK_TIME
		if s > 0.0 and s < 1.0:
			lean += LEANS * sin(s * TAU * 1.5) * (1.0 - s)
	_egg.lean(lean)
	var swells := clampf((t - FLY.y) / TAKES, 0.0, 1.0)
	var egg := _egg.get_parent() as Node3D
	egg.scale = Vector3.ONE * (1.0 + SWELLS * sin(PI * swells))
	egg.visible = t < READY + 0.15
	_egg.open(0.35 * float(t > ROCKS[0] + 0.1) + 0.65 * float(t > ROCKS[1] + 0.1), clampf((t - CRACK) / 0.35, 0.0, 1.0))
	var bright := smoothstep(CRACK - 0.02, READY - 0.02, t) * (1.0 - smoothstep(READY + 0.08, READY + 0.85, t))
	_burst.visible = bright > 0.0
	_burst.position = _middle + Vector3(0, 0.6, 0)
	_burst.scale = Vector3.ONE * lerpf(BURST_SIZE.x, BURST_SIZE.y, smoothstep(CRACK - 0.02, READY + 0.05, t))
	(_burst.material_override as StandardMaterial3D).albedo_color = Color(BURST, bright)


## A few feathers drift down over the new home.
func _feathers_fall(t: float) -> void:
	for k in FEATHERS:
		var s := t - READY - 0.25 * _own(k, 4)
		var size := 0.0
		var p := _middle
		if s > 0.0:
			var a := TAU * _own(k, 5)
			p += Vector3(cos(a), 0, sin(a)) * lerpf(0.6, 3.0, _own(k, 6)) * (1.0 - exp(-3.0 * s))
			p.y = 0.8 + lerpf(1.4, 2.8, _own(k, 7)) * (1.0 - exp(-4.0 * s)) - 0.75 * maxf(s - 0.3, 0.0)
			p += Vector3(1, 0, -1) * 0.16 * sin(s * 3.2 + k)
			size = 1.25 * clampf(s * 6.0, 0.0, 1.0) * clampf((p.y - 0.15) * 4.0, 0.0, 1.0) * clampf((LENGTH - t) * 3.0, 0.0, 1.0)
		var turn := Basis(Vector3.UP, k * 1.7 + s) * Basis(Vector3.RIGHT, 0.6 * sin(s * 3.2 + k))
		_put(_down, k, turn, size, p, DOWN[k % DOWN.size()])


# ---------------------------------------------------------------- what it is made of


## Spark or feather `k`'s own number between 0 and 1, the same every time.
static func _own(k: int, of: int) -> float:
	return fposmod(sin(k * 12.9898 + of * 78.233) * 43758.5453, 1.0)


func _facing() -> Basis:
	var eye := get_viewport().get_camera_3d() if is_inside_tree() else null
	return eye.global_basis if eye != null else Basis.IDENTITY


static func _put(swarm: MultiMeshInstance3D, k: int, turn: Basis, size: float, spot: Vector3, colour: Color) -> void:
	swarm.multimesh.set_instance_transform(k, Transform3D(turn.scaled(Vector3.ONE * maxf(size, 0.0001)), spot))
	swarm.multimesh.set_instance_color(k, colour)


static func _light(colour: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = colour
	return m


## The home's own model glows as it goes (not its animals, nor what stands in its yard).
func _overlay(home: Node3D) -> void:
	for mi: MeshInstance3D in home.find_children("*", "MeshInstance3D", true, false):   # not-ui
		var p := mi.get_parent()
		while p != home and not p is BuildingFill:
			p = p.get_parent()
		if p == home:
			mi.material_overlay = _glow


## A soft glow that always faces the view, over everything.
func _soft_light() -> MeshInstance3D:
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.18, 0.45, 1.0])
	fade.colors = PackedColorArray([Color(1.0, 0.93, 0.66, 1.0), Color(1.0, 0.82, 0.38, 0.75), Color(1.0, 0.68, 0.2, 0.22),
		Color(1.0, 0.6, 0.1, 0.0)])
	var disc := GradientTexture2D.new()
	disc.gradient = fade
	disc.fill = GradientTexture2D.FILL_RADIAL
	disc.fill_from = Vector2(0.5, 0.5)
	disc.fill_to = Vector2(1.0, 0.5)
	var m := _light(Color.WHITE)
	m.albedo_texture = disc
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.no_depth_test = true
	var mi := MeshInstance3D.new()
	mi.mesh = QuadMesh.new()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _swarm(n: int, mesh: Mesh) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = n
	var m := _light(Color.WHITE)
	m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(_middle - Vector3.ONE * ROOM, Vector3.ONE * ROOM * 2.0)
	add_child(mi)
	return mi


## A flat leaf shape `long` and `wide` from its middle, pointed at its ends: a spark (upright), a feather (lying).
static func _petal(long: float, wide: float) -> ArrayMesh:
	var lies := long > wide
	var pts: Array[Vector3] = []
	for k in 8:
		var a := TAU * k / 8.0
		var across := sin(a) * wide * (1.0 if lies else 1.0 - 0.25 * absf(sin(2.0 * a)))
		pts.append(Vector3(cos(a) * long, 0, across) if lies else Vector3(cos(a) * long, across, 0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for k in range(1, pts.size() - 1):
		for v: Vector3 in [pts[0], pts[k], pts[k + 1]]:
			st.add_vertex(v)
	return st.commit()
