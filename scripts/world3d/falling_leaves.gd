class_name FallingLeaves
extends MultiMeshInstance3D
## Leaves let go by the farm's trees (the owner approved the motion from a film, 27 Dec 2026): a broad one rocks from
## side to side, a slim one spins, one the wind tears off rolls over first; each flattens out as it lands, one edge
## first, lies a moment and is gone. One MultiMesh holds them as a ring (the oldest gives way to the newest): one
## draw, and the whole fall is worked out by the shader from when a leaf let go (shaders/leaf3d.gdshader), so none is
## moved from here. Nothing runs while none is falling. For show only (TreeLife decides what falls and when).

enum Motion { ROCK, SPIN, ROLL, WHIRL }

const CAPACITY := 192
const SHADER := "res://shaders/leaf3d.gdshader"
const SHAPES := "res://art/textures/fallen_leaves.png"
const MOTIONS := 4.0            # a leaf's motion rides over its shape in steps of this (leaf3d.gdshader)
const WHIRLS := 4.0             # seconds a whirl carries its leaves before they fall (leaf3d.gdshader)
const PACE := [0.27, 0.31, 0.40, 0.40]        # how fast each motion falls (tiles a second)..
const PACE_VARY := Vector2(0.88, 1.14)  # ..this leaf's own, of that..
const RAIN_PACE := 0.6                  # ..and this much faster in full rain
const SLIM := 2                 # the shape that spins (Autumn.SHAPES)
const ROLLS_FROM := 0.75        # pushed harder than this (tiles a second), a leaf rolls
const CARD := 2.9               # a leaf's card, of its radius
const DRAG := 1.05              # (leaf3d.gdshader: its push dies away, and the air carries it)
const DRIFT := 0.17
const RISE_DRAG := 3.0
const LAND := Vector2(0.018, 0.03)      # how high over the ground a fallen leaf lies
const STAYS := 3.3              # seconds a leaf is still seen after it lands (leaf3d LIES and GOES)

var clock := 0.0

var _pos: Array[Vector3] = []        # where each let go
var _tint: Array[Color] = []
var _motion := PackedInt32Array()
var _until := PackedFloat32Array()   # the clock when each is gone (0: the slot is free)
var _next := 0
var _last := 0.0                     # the clock when the last of them is gone
var _mat: ShaderMaterial


func _init() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-4.0, -1.0, -4.0), Vector3(80.0, 9.0, 80.0))
	multimesh = cards(CAPACITY)
	multimesh.visible_instance_count = 0
	_mat = material(0)
	material_override = _mat
	_pos.resize(CAPACITY)
	_tint.resize(CAPACITY)
	_motion.resize(CAPACITY)
	_until.resize(CAPACITY)
	set_process(false)


## `n` leaf cards, for this shader.
static func cards(n: int) -> MultiMesh:
	var card := PlaneMesh.new()
	card.size = Vector2.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = card
	mm.instance_count = n
	return mm


## The leaves' material: `does` 0 falls, 1 lies, 2 floats.
static func material(does: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(SHADER)
	m.set_shader_parameter("does", does)
	m.set_shader_parameter("shapes", load(SHAPES))
	return m


## A tree's painted leaf colour is shown as this share of it in full sun: so is its leaf, or it falls pale.
static func painted() -> float:
	return pow(ModelKit.SPRAY_DEPTH, 1.0 / ModelKit.SPRAY_CURVE)


## How many are in the air or just landed.
func live() -> int:
	var n := 0
	for until in _until:
		n += int(until > clock)
	return n


## One leaf of a whirl that starts round `from` (its height: as high as this one is carried): up and round as the whirl
## crosses the grass, then down as any leaf (TreeLife.whirl).
func whirl(from: Vector3, col: Color, size: float, own: float, shape: int) -> void:
	drop(from, Vector3.ZERO, col, size, own, shape, true, -1.0, Motion.WHIRL)


## One leaf lets go at `at`, pushed `push`, of radius `size`, coloured `col` (as a tree's leaves are painted; `shown`:
## as the screen is to show it), of `shape` (Autumn.SHAPES), its own number `own` (0..1), landing at height `land`
## (under 0: the grass). `as_motion` is the motion it has
## (under 0: as it is pushed and shaped). Returns [where it lands, seconds until it does].
func drop(at: Vector3, push: Vector3, col: Color, size: float, own := 0.0, shape := 1, shown := false,
		land := -1.0, as_motion := -1) -> Array:
	own = fposmod(own, 1.0)
	var hard := Vector2(push.x, push.z).length()
	var motion := Motion.ROLL if hard > ROLLS_FROM else (Motion.SPIN if shape == SLIM else Motion.ROCK)
	if as_motion >= 0:
		motion = as_motion as Motion
	var pace: float = PACE[motion] * lerpf(PACE_VARY.x, PACE_VARY.y, own) \
		* (1.0 + RAIN_PACE * float(ShaderGlobals.value(&"rain")))
	if land < 0.0:
		land = lerpf(LAND.x, LAND.y, own)
	var falls := maxf(at.y + push.y / RISE_DRAG - land, 0.02) / pace
	var i := _next
	_next = (_next + 1) % CAPACITY
	_pos[i] = at
	_tint[i] = col
	_motion[i] = motion
	_until[i] = clock + falls + STAYS + (WHIRLS if motion == Motion.WHIRL else 0.0)
	_last = maxf(_last, _until[i])
	var card := size * CARD
	multimesh.set_instance_transform(i, Transform3D(Vector3(card, 0, 0), push, Vector3(0, 0, 1), at))
	var as_seen := 1.0 if shown else painted()
	var seen := Color(col.r * as_seen, col.g * as_seen, col.b * as_seen)
	multimesh.set_instance_color(i, Color(seen.r, seen.g, seen.b, own))
	multimesh.set_instance_custom_data(i, Color(clock, shape + motion * MOTIONS, pace, land))
	multimesh.visible_instance_count = CAPACITY if _until[CAPACITY - 1] > 0.0 else _next
	if not is_processing():
		_mat.set_shader_parameter("clock", clock)
		set_process(true)
	var blown := (1.0 - exp(-DRAG * falls)) / DRAG
	return [Vector3(at.x + push.x * blown + TreeLife.BLOWS.x * DRIFT * falls, land,
		at.z + push.z * blown + TreeLife.BLOWS.z * DRIFT * falls), falls]


func _process(delta: float) -> void:
	tick(delta)


## Moves the leaves' clock on by `delta` seconds (the frame's own; tests step it).
func tick(delta: float) -> void:
	clock += delta
	_mat.set_shader_parameter("clock", clock)
	if clock >= _last:   # (none left: nothing is drawn or run, and the clock starts again, so it never grows coarse)
		multimesh.visible_instance_count = 0
		_until.fill(0.0)
		_next = 0
		_last = 0.0
		clock = 0.0
		set_process(false)
