class_name FallingBits
extends MultiMeshInstance3D
## Fruit that falls from a tree: it drops, bounces, rolls and fades (its leaves: FallingLeaves). One MultiMesh holds
## every piece as a ring (the oldest gives way to the newest), so any number of them is one draw, and nothing runs while
## none is falling. For show only: nothing here is picked up, and nothing here changes the game (TreeLife decides what
## falls and when).

const CAPACITY := 96
const FRUIT_LIES := 1.6       # seconds a fruit lies on the grass before it fades..
const FADE := 0.5             # ..and takes to shrink away
const GRAVITY := 7.5          # a fruit's fall (tiles a second, each second)
const BOUNCE := 0.38          # the speed a fruit keeps when it bounces..
const BOUNCES := 2            # ..how many times it does, before it rolls..
const ROLL_DRAG := 3.0        # ..and how fast the roll dies away (per second)

var _pos: Array[Vector3] = []
var _vel: Array[Vector3] = []
var _tint: Array[Color] = []
var _age := PackedFloat32Array()     # seconds since it left the tree
var _down := PackedFloat32Array()    # seconds since it came to rest (-1: still falling)
var _size := PackedFloat32Array()    # its radius, in tiles (0: the slot is free)
var _hits := PackedInt32Array()      # times it has hit the ground
var _next := 0
var _live := 0


func _init() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-4.0, -1.0, -4.0), Vector3(80.0, 8.0, 80.0))
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 10
	ball.rings = 5
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = ball
	mm.instance_count = CAPACITY
	mm.visible_instance_count = 0   # (none falling: 16,000 triangles of nothing were drawn every frame)
	multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/plain3d.gdshader")
	mat.set_shader_parameter("by_corner", true)
	mat.set_shader_parameter("roughness", 0.85)
	material_override = mat
	_pos.resize(CAPACITY)
	_vel.resize(CAPACITY)
	_tint.resize(CAPACITY)
	for arr: PackedFloat32Array in [_age, _down, _size]:
		arr.resize(CAPACITY)
	_hits.resize(CAPACITY)
	for i in CAPACITY:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	set_process(false)


## How many pieces are in the air or on the grass.
func live() -> int:
	return _live


## One piece leaves a tree at `at`, moving at `push`, `size` across (its radius, in tiles), in `col`.
func drop(at: Vector3, push: Vector3, col: Color, size: float, beat := 0.0) -> void:
	var i := _next
	_next = (_next + 1) % CAPACITY
	if _size[i] <= 0.0:
		_live += 1
	_pos[i] = at
	_vel[i] = push
	_tint[i] = col
	_age[i] = 0.0
	_down[i] = -1.0
	_size[i] = size
	_hits[i] = 0
	multimesh.set_instance_color(i, col)
	multimesh.visible_instance_count = CAPACITY
	set_process(true)


func _process(delta: float) -> void:
	tick(delta)


## Moves every piece on by `delta` seconds (the frame's own; tests step it).
func tick(delta: float) -> void:
	for i in CAPACITY:
		if _size[i] <= 0.0:
			continue
		_age[i] += delta
		_move_fruit(i, delta)
		var left := 1.0
		if _down[i] >= 0.0:
			_down[i] += delta
			left = clampf(1.0 - (_down[i] - FRUIT_LIES) / FADE, 0.0, 1.0)
		if left <= 0.0:
			_size[i] = 0.0
			_live -= 1
			multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
			continue
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(
			Vector3.ONE * _size[i] * left), _pos[i]))
	if _live <= 0:
		multimesh.visible_instance_count = 0
		set_process(false)


func _move_fruit(i: int, delta: float) -> void:
	if _hits[i] <= BOUNCES:
		_vel[i].y -= GRAVITY * delta
	_pos[i] += _vel[i] * delta
	if _pos[i].y <= _size[i] and _hits[i] <= BOUNCES:
		_pos[i].y = _size[i]
		_hits[i] += 1
		_vel[i] = Vector3(_vel[i].x * 0.6, -_vel[i].y * BOUNCE if _hits[i] <= BOUNCES else 0.0, _vel[i].z * 0.6)
		if _hits[i] > BOUNCES:
			_down[i] = 0.0
	if _hits[i] > BOUNCES:
		_vel[i] = _vel[i].lerp(Vector3.ZERO, clampf(delta * ROLL_DRAG, 0.0, 1.0))

