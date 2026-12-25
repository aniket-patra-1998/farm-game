class_name Fireworks3D
extends MultiMeshInstance3D
## The show over a building that has just been built or grown (our own touch; owner, 23 Dec: "there is no
## celebration"): a fountain of sparks each side of it, and rockets that climb and burst over its roof one after
## another, more of them the grander the occasion (`launch`, SHOWS). It lasts TIME, and the moment's card waits for
## it (HudMoments): one that opened at once hid it. Every spark is a quad in one MultiMesh held as a ring
## (shaders/spark3d.gdshader), so any amount of them is one draw, and nothing runs while the sky is empty (the node
## sleeps), as the dust (DustPuffs).

enum Occasion { GREW, TOPPED, GRAND }

const TIME := 2.6              # seconds a show is worth watching: the card with its words comes after
const CAPACITY := 400
const GRAVITY := 1.3           # how fast a spark falls, in tiles a second each second
const DRAG := 2.4              # how fast its flight slows (per second)
const ROCKET_FROM := 1.8       # how far under its burst a rocket starts, in tiles..
const ROCKET_RISE := 0.4       # ..the seconds it climbs..
const TRAIL := Vector2(0.16, 0.28)   # ..and the sparks it leaves behind: their size in tiles, the seconds they last
## A burst: how many sparks, how fast they fly out (tiles a second), their size in tiles and the seconds they last.
const BIG := {"sparks": 30, "speed": 3.4, "size": 0.42, "life": 1.1}
## The paper a rocket throws out with its sparks: how many slips, how fast they fly out, their size in tiles, the
## seconds they flutter, and how gently they fall (tiles a second each second) with how much the air holds them.
const PAPER := {"slips": 22, "speed": 3.0, "size": 0.21, "life": 2.2, "fall": 2.6, "drag": 2.9}
## A fountain at a building's foot: for how many seconds, how many sparks a second, how fast they shoot up and how
## far aside they lean (tiles a second), and the size and life of one.
const FOUNTAIN := {"time": 1.3, "rate": 46.0, "up": 7.5, "aside": 1.1, "size": 0.3, "life": 0.95}
const GOLD: Array[Color] = [Color("#ffc21a"), Color("#ff8a1a"), Color("#fff1a8")]
const RED: Array[Color] = [Color("#ff3d4a"), Color("#ff8fa0")]
const BLUE: Array[Color] = [Color("#35b8ff"), Color("#a8e4ff")]
const GREEN: Array[Color] = [Color("#57d84a"), Color("#d2ffb0")]
## The rockets: where each bursts (across the screen and up, as shares of the building's half width and height from
## the middle of its roof's top: beside the roof and just over it, so a near view has them too), its colours, and
## the seconds before it goes up. SHOWS says how many of them an occasion has: a building built or grown, one grown
## to its biggest, the Barn or a finished landmark.
const SHOW := [[Vector2(-1.1, -0.1), GOLD, 0.1], [Vector2(1.1, 0.05), BLUE, 0.4], [Vector2(0, 0.3), RED, 0.75],
	[Vector2(-0.8, 0.35), GREEN, 1.0], [Vector2(0.9, 0.4), GOLD, 1.25]]
const HIGHEST := 3.6   # tiles: a castle's show goes off before its towers, not over the screen's top
const SHOWS := [2, 3, 5]

var _pos: Array[Vector3] = []
var _vel: Array[Vector3] = []
var _age := PackedFloat32Array()    # seconds lived
var _life := PackedFloat32Array()   # seconds a spark lives (0: the slot is free)
var _size := PackedFloat32Array()   # size at birth, in tiles
var _tint: Array[Color] = []
var _phase := PackedFloat32Array()  # where each is in its twinkle or its turning (0..1)
var _paper := PackedByteArray()     # 1 for a slip of paper, 0 for a spark
var _next := 0
var _live := 0
var _rockets: Array = []            # rockets waiting or climbing: {"wait", "age", "to", "colours"}
var _fountains: Array = []          # fountains playing: {"at", "left", "owed"}
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-4.0, -1.0, -4.0), Vector3(80.0, 12.0, 80.0))
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = CAPACITY
	multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/spark3d.gdshader")
	mat.render_priority = 2   # (after the farm: it draws over what stands in front)
	material_override = mat
	_pos.resize(CAPACITY)
	_vel.resize(CAPACITY)
	_tint.resize(CAPACITY)
	_paper.resize(CAPACITY)
	for arr: PackedFloat32Array in [_age, _life, _size, _phase]:
		arr.resize(CAPACITY)
	for i in CAPACITY:
		_hide(i)
	_wake(false)


func _process(delta: float) -> void:
	advance(delta)


## The show over what stands in `box`: its fountains at the box's left and right corners (as the camera sees it),
## and as many rockets over its top as the `occasion` has.
func launch(box: AABB, occasion := Occasion.GREW) -> void:
	var top := Vector3(box.get_center().x, minf(box.end.y, HIGHEST), box.get_center().z)
	var half := (box.size.x + box.size.z) / 4.0
	for shot: Array in SHOW.slice(0, SHOWS[occasion]):
		var at: Vector2 = shot[0]
		var to := top + Vector3(at.x * half, at.y * box.size.y, -at.x * half)
		_rockets.append({"wait": float(shot[2]), "age": 0.0, "to": to, "colours": shot[1]})
	var low := box.position
	for foot: Vector3 in [Vector3(low.x, low.y, box.end.z), Vector3(box.end.x, low.y, low.z)]:
		_fountains.append({"at": foot, "left": float(FOUNTAIN["time"]), "owed": 0.0})
	_wake(true)


## One burst at `at`: sparks of `colours` flying out every way, as `kind` says (BIG).
func burst(at: Vector3, colours: Array[Color], kind: Dictionary) -> void:
	for k in int(kind["sparks"]):
		var size := float(kind["size"]) * _rng.randf_range(0.7, 1.0)
		_spark(at, _any_way() * float(kind["speed"]) * _rng.randf_range(0.7, 1.0), size,
			float(kind["life"]) * _rng.randf_range(0.75, 1.0), colours[k % colours.size()])


## A burst's paper: slips of every colour thrown out, that flutter down.
func shower(at: Vector3) -> void:
	for k in int(PAPER["slips"]):
		var colours: Array[Color] = [GOLD, RED, BLUE, GREEN][k % 4]
		_spark(at, _any_way() * float(PAPER["speed"]) * _rng.randf_range(0.4, 1.0) + Vector3.UP,
			float(PAPER["size"]) * _rng.randf_range(0.75, 1.0),
			float(PAPER["life"]) * _rng.randf_range(0.7, 1.0), colours[0], 1)


func _any_way() -> Vector3:
	var up := _rng.randf_range(-1.0, 1.0)
	var round := _rng.randf() * TAU
	return Vector3(cos(round) * sqrt(1.0 - up * up), up, sin(round) * sqrt(1.0 - up * up))


## Time passes: rockets go up and burst, sparks fly, fall and die.
func advance(delta: float) -> void:
	for rocket: Dictionary in _rockets.duplicate():
		if float(rocket["wait"]) > 0.0:
			rocket["wait"] = float(rocket["wait"]) - delta
			continue
		rocket["age"] = float(rocket["age"]) + delta
		var u := minf(float(rocket["age"]) / ROCKET_RISE, 1.0)
		var to: Vector3 = rocket["to"]
		var colours: Array[Color] = rocket["colours"]
		_spark((to - Vector3(0, ROCKET_FROM, 0)).lerp(to, 1.0 - (1.0 - u) * (1.0 - u)), Vector3.ZERO, TRAIL.x, TRAIL.y,
			colours[-1])
		if u >= 1.0:
			_rockets.erase(rocket)
			burst(to, colours, BIG)
			shower(to)
	for f: Dictionary in _fountains.duplicate():
		_play(f, delta)
	var held := [exp(-DRAG * delta), exp(-float(PAPER["drag"]) * delta)]   # (a spark's, a slip's)
	var falls := [GRAVITY * delta, float(PAPER["fall"]) * delta]
	for i in CAPACITY:
		if _life[i] <= 0.0:
			continue
		_age[i] += delta
		if _age[i] >= _life[i]:
			_life[i] = 0.0
			_live -= 1
			_hide(i)
			continue
		_vel[i] = (_vel[i] + Vector3(0, -float(falls[_paper[i]]), 0)) * float(held[_paper[i]])
		_pos[i] += _vel[i] * delta
		_draw(i)
	if _live <= 0 and _rockets.is_empty() and _fountains.is_empty():
		_wake(false)


## A fountain plays on: the sparks it owes for `delta` seconds go up, and it stops when its time is over.
func _play(f: Dictionary, delta: float) -> void:
	f["left"] = float(f["left"]) - delta
	f["owed"] = float(f["owed"]) + float(FOUNTAIN["rate"]) * delta
	while float(f["owed"]) >= 1.0:
		f["owed"] = float(f["owed"]) - 1.0
		var lean := float(FOUNTAIN["aside"])
		_spark(f["at"], Vector3(_rng.randf_range(-lean, lean), float(FOUNTAIN["up"]) * _rng.randf_range(0.7, 1.0),
			_rng.randf_range(-lean, lean)), float(FOUNTAIN["size"]) * _rng.randf_range(0.7, 1.0),
			float(FOUNTAIN["life"]) * _rng.randf_range(0.75, 1.0), GOLD[_rng.randi() % GOLD.size()])
	if float(f["left"]) <= 0.0:
		_fountains.erase(f)


## Wakes it, or puts it to sleep: asleep it is not drawn either (an empty batch still cost the farm one draw).
func _wake(on: bool) -> void:
	visible = on
	set_process(on)


## How many sparks are in the air, and how many rockets are waiting or on their way up.
func live() -> int:
	return _live


func rockets() -> int:
	return _rockets.size()


func _spark(at: Vector3, velocity: Vector3, size: float, life: float, tint: Color, paper := 0) -> void:
	var i := _next
	_next = (_next + 1) % CAPACITY
	if _life[i] <= 0.0:
		_live += 1
	_pos[i] = at
	_vel[i] = velocity
	_age[i] = 0.0
	_life[i] = maxf(life, 0.05)
	_size[i] = size
	_tint[i] = tint
	_paper[i] = paper
	_phase[i] = _rng.randf()
	_draw(i)
	_wake(true)


func _draw(i: int) -> void:
	multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, _pos[i]))
	multimesh.set_instance_color(i, _tint[i])
	multimesh.set_instance_custom_data(i, Color(_age[i] / _life[i], _size[i], _paper[i], _phase[i]))


func _hide(i: int) -> void:
	multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3.ZERO))
	multimesh.set_instance_custom_data(i, Color(1, 0, 0, 0))
