class_name StageActor
extends RefCounted
## One animal out on its home's stage (StageLife), going through a plan, a step at a time (owner, 25 Dec:
## "the movements and physics"; the movement he approved). On its feet it goes by its own mind (AnimalBehaviour), as the
## farm's do; in the air, on its belly and in the water it is carried by its weight: a leap is a true arc, a slide
## gathers speed downhill, a swimmer leans into its turns, and a floe gives under it (IceLife).
##
## A plan's steps (data/zoo.json, life.shows; places are [x, z] in tiles from the plot's back left corner, `face` in
## degrees: 0 to the right, -90 to the front):
##   ["stand", seconds, face, act]   act: "look", "flap", "graze", "hitch" (it shuffles along on the spot),
##                                   "shower" (its trunk up, water over its back: an elephant) or none
##   ["walk", [place, ...], pace]    through these places, a short look about at each but the last
##   ["crouch"]                      it gathers itself for a leap
##   ["leap", place, high, "dive" or "land"]   up over the higher of its two ends by `high` tiles
##   ["slide", place]                on its belly
##   ["swim", [place, ...], speed]   at the surface; ["under", [...], speed]: down, along and up again
##   ["spy", seconds]                on end in the water, to look round
##   ["gone"]                        out of sight under the water, it is there no more; ["go"]: it goes in softly

const GRAVITY := 5.0         # tiles a second a second (the farm's animals are small: it reads as weight at their size)
const WATER := PondModel.WATER_LEVEL
const DEEP := 0.42           # how far under the surface it goes..
const HIDDEN := 0.26         # ..and from where it is not seen
const SINKS := 0.3           # a swimmer sits this share of its height in the water
const LYING := 0.22          # on its belly its middle is this share of its height lower than standing
const MIDDLE := 0.42         # it turns over about this share of its height
const PITCH_DOWN := -PI / 2.0
const PUSH := 1.5            # tiles a second a second it gathers sliding down..
const RUB := 0.9             # ..and loses on the flat
const LEAST_SLIDE := 0.45
const TURNS := 7.0           # how quickly a swimmer comes round to its way
const LEAN := 0.16
const WAKE_EVERY := 1.25
const LOST := 9.0            # seconds after which a walk that never arrived is over
const NEAR := 0.07
const CROUCHES := 0.2
const PAUSE := 0.9           # seconds it looks about at a place on its way
const POSE_STEP := 1.0 / 31.0
const TRUNK_RATE := 1.7      # how fast a trunk goes up, of its way a second..
const TRUNK_TIP := Vector2(0.57, 1.17)   # ..where its end is then: ahead of the middle and up, of the animal's height..
const SHOWER_EVERY := 0.011  # ..the seconds between two drops out of it, and how fast they go: back and up
const SHOWER_WAY := Vector2(-1.75, 2.15)
const DROPS_MOST := 0.85     # all who shower at once have this share of the pool's drops in the air between them

var animal: Animal3D
var id := ""
var weight := 0.12           # what it weighs on what gives under it (StageLife.footing_at)
var at := Vector3.ZERO       # where its feet are
var footing := -1               # what of that kind it stands on, a floe (-1: none)
var over := false            # it has gone
var softly := false          # ..and is still to be seen going
var _life: StageLife           # whose stage it is on, while it steps (kept, the two would hold each other for good)
var _plan: Array = []
var _k := -1
var _t := 0.0
var _v := Vector3.ZERO
var _yaw := 0.0
var _pitch := 0.0
var _roll := 0.0
var _head := 0.0
var _stride := 0.0
var _gait := 0.0
var _wake := 0.6
var _tall := 0.0
var _due := 0.0
var _to := Vector3.ZERO      # where the leap or slide under way ends
var _from := Vector3.ZERO
var _long := 0.0             # seconds the leap lasts
var _speed := 0.0
var _path: Curve3D
var _run := 0.0
var _trunk := 0.0            # how far up its trunk is
var _drop_in := 0.0


static func create(who: Animal3D, plan: Array, face: float, weighs: float) -> StageActor:
	var one := StageActor.new()
	one.animal = who
	one.id = who.item_id()
	one._plan = plan
	one._yaw = face
	one.weight = weighs
	one.at = who.home
	one._tall = Animal3D.file_height(one.id) * who.drawn_size()
	return one


## Which way it faces, a step's `face` in degrees.
static func faces(degrees: float) -> float:
	return deg_to_rad(degrees)


## How tall it stands (tiles), and whether it is walking now.
func tall() -> float:
	return _tall


## Whether it showers, or its trunk is on the way up to (counted before its first drop: StageLife.showering).
func showers() -> bool:
	return _trunk > 0.0


func walks() -> bool:
	return _k >= 0 and _k < _plan.size() and _plan[_k][0] == "walk"


## Its next `dt` seconds, on the stage of `life`.
func step(life: StageLife, dt: float) -> void:
	_life = life
	_step(dt)
	_life = null


func _step(dt: float) -> void:
	if _k < 0:
		_next()
	if over:
		return
	_t += dt
	var s: Array = _plan[_k]
	match str(s[0]):
		"walk":
			_walk(dt)
		"stand":
			_stand(dt, s)
		"crouch":
			_carry(dt, -0.16, 10.0)
			if _t >= CROUCHES:
				_next()
		"leap":
			_leap(dt, s)
		"slide":
			_slide(dt)
		"swim":
			_swim(dt, float(s[2]))
		"under":
			_under(dt, float(s[2]))
		"spy":
			_spy(dt, float(s[1]))


func _next() -> void:
	_k += 1
	_t = 0.0
	animal.home = at
	animal.behaviour.offset = Vector2.ZERO
	var s: Array = _plan[_k] if _k < _plan.size() else ["go"]   # not-ui
	match str(s[0]):
		"walk":
			_set_off(s)
		"stand":
			_take_stand(s)
		"crouch":
			animal.motion.press(0.75)
		"leap":
			_spring(s)
		"slide":
			_from = at
			_to = _life.place(s[1])
			_speed = maxf(Vector2(_v.x, _v.z).length(), LEAST_SLIDE)
		"swim", "under":
			_path = _curve(s[1])
			_run = 0.0
		"gone", "go":
			over = true
			softly = s[0] == "go"


# ---------------------------------------------------------------- on its feet


func _set_off(s: Array) -> void:
	var mind := animal.behaviour
	var tour: Array[Vector2] = []
	var rests: Array[float] = []
	var acts: Array[String] = []
	for p: Array in s[1]:
		tour.append(IsoProjection.grid_of(Vector3(float(p[0]) - at.x, 0.0, float(p[1]) - at.z)))
		rests.append(PAUSE)
		acts.append("look")   # not-ui
	_to = Vector3(float(s[1][-1][0]), at.y, float(s[1][-1][1]))
	rests[-1] = LOST
	mind.posted = false
	mind.keep_facing = false
	mind.pace = float(s[2])
	mind.tour = tour
	mind.tour_rests = rests
	mind.tour_acts = acts
	mind.state = AnimalBehaviour.State.IDLE
	mind.go_on()
	animal.heading = _yaw
	animal.drop = 0.0


func _walk(dt: float) -> void:
	var mind := animal.behaviour
	mind.update(dt)
	animal.update(dt)
	at = animal.position
	_yaw = animal.heading
	_pitch = 0.0
	_v = Vector3(cos(_yaw), 0.0, -sin(_yaw)) * mind.walk_speed() * mind.pace
	var there := mind.state != AnimalBehaviour.State.WALK and Vector2(at.x - _to.x, at.z - _to.z).length() < NEAR
	if there or _t > LOST * maxi((_plan[_k][1] as Array).size(), 1):
		_next()


func _take_stand(s: Array) -> void:
	animal.behaviour.hold(str(s[3]) if s.size() > 3 else "", float(s[1]), faces(float(s[2])))


func _stand(dt: float, s: Array) -> void:
	if footing >= 0:
		at.y = _life.footing_top(footing, at)
	var was := _yaw
	_yaw = lerp_angle(_yaw, faces(float(s[2])), 1.0 - exp(-4.0 * dt))
	var stride := 0.0
	if absf(angle_difference(was, _yaw)) > 0.12 * dt:
		stride = 0.45
		_gait += dt * 1.3
	elif s.size() > 3 and s[3] == "hitch":
		stride = 0.8
		_gait += dt
	animal.behaviour.update(dt)
	animal.behaviour.offset = Vector2.ZERO
	if s.size() > 3 and s[3] == "shower":
		_shower(dt, float(s[1]))
	_place(dt, 0.0, 10.0, stride)
	if _t >= float(s[1]):
		_next()


## An elephant's bath (owner, 25 Dec): its trunk goes up over its head, water falls over its back in a fountain, rings
## go out round it, and the trunk comes down again before its `seconds` are over.
func _shower(dt: float, seconds: float) -> void:
	_trunk = move_toward(_trunk, 1.0 if _t < seconds - 1.0 / TRUNK_RATE else 0.0, TRUNK_RATE * dt)
	animal.behaviour.pose.display = smoothstep(0.0, 1.0, _trunk)
	if _trunk < 1.0:
		return
	var ahead := Vector3(cos(_yaw), 0.0, -sin(_yaw))
	var every := maxf(SHOWER_EVERY, StageLife.drop_lasts(SHOWER_WAY.y * sqrt(_tall)) * _life.showering
		/ (DustPuffs.CAPACITY * DROPS_MOST))
	_drop_in -= dt
	while _drop_in <= 0.0:
		_drop_in += every
		_life.spray(at + ahead * TRUNK_TIP.x * _tall + Vector3(0, TRUNK_TIP.y * _tall, 0),
			(ahead * SHOWER_WAY.x + Vector3(0, SHOWER_WAY.y, 0)) * sqrt(_tall), _tall)
	_wake -= dt
	if _wake <= 0.0:
		_wake = WAKE_EVERY * 0.5
		_life.ring(at, _tall * 0.4, _tall * 1.1, 1.7)


# ---------------------------------------------------------------- in the air, on its belly, in the water


## Off the ground: how fast up and along, to come down on its mark.
func _spring(s: Array) -> void:
	_to = _life.place(s[1])
	if s[3] == "dive":
		_to.y = WATER
	var high := maxf(at.y, _to.y) + float(s[2])
	var up := sqrt(2.0 * GRAVITY * (high - at.y))
	_long = up / GRAVITY + sqrt(2.0 * (high - _to.y) / GRAVITY)
	_v = Vector3((_to.x - at.x) / _long, up, (_to.z - at.z) / _long)
	if at.y <= WATER + 0.02:
		_life.splash(at, 0.75)
	if footing >= 0:
		_life.press_footing(footing, at, 0.035)
		footing = -1


func _leap(dt: float, s: Array) -> void:
	var bird := animal.behaviour.is_bird()
	var dives: bool = s[3] == "dive"
	_v.y -= GRAVITY * dt
	at += _v * dt
	_yaw = atan2(-_v.z, _v.x)
	var along := atan2(_v.y, Vector2(_v.x, _v.z).length())
	var early := _t < _long * 0.45
	var tip := along * 0.8
	if bird:
		tip = along + PITCH_DOWN if dives or early else 0.12
	animal.behaviour.stand_still(dt)
	_place(dt, tip, 13.0 if dives or early else 11.0, 0.0, 1.0)
	if _t < _long:
		return
	at = _to
	if dives:
		_life.splash(at, 1.0 if bird else 1.15)
	else:
		footing = _life.footing_at(at)
		animal.motion.press(1.0)
		if footing >= 0:
			at.y = _life.footing_top(footing, at)
			_life.press_footing(footing, at, weight)
		_life.powder(at + Vector3(0, 0.02, 0), Vector3(0.12, 0.15, 0.05))
		_life.powder(at + Vector3(0, 0.02, 0), Vector3(-0.12, 0.15, -0.05))
	_next()


func _slide(dt: float) -> void:
	var way := Vector3(_to.x - _from.x, 0.0, _to.z - _from.z)
	var total := way.length()
	way /= total
	_speed = maxf(_speed + (PUSH if _to.y < _from.y else -RUB) * dt, 0.0)
	at += way * _speed * dt
	var gone := Vector2(at.x - _from.x, at.z - _from.z).length()
	at.y = lerpf(_from.y, _to.y, clampf(gone / total, 0.0, 1.0))
	_yaw = atan2(-way.z, way.x)
	_v = way * _speed
	animal.behaviour.stand_still(dt)
	_roll = sin(_t * 9.0) * 0.07
	_head = move_toward(_head, -0.7, 4.0 * dt)
	_place(dt, PITCH_DOWN if animal.behaviour.is_bird() else -0.05, 12.0, 0.0, 1.0, LYING)
	_wake -= dt
	if _wake <= 0.0:
		_wake = 0.07
		_life.powder(at - way * 0.06 + Vector3(0, 0.015, 0),
			Vector3(sin(_t * 40.0) * 0.12, 0.16, cos(_t * 33.0) * 0.12) - way * 0.1)
	if gone >= total or (_speed <= 0.02 and _t > 0.2):
		_wake = 0.6
		_next()


func _swim(dt: float, speed: float) -> void:
	_run += speed * (0.86 + 0.14 * sin(_gait * TAU)) * dt
	var p := _path.sample_baked(_run)
	var was := _yaw
	_turn_to(_path.sample_baked(_run + 0.05) - p, TURNS, dt)
	at = Vector3(p.x, WATER - _tall * SINKS + sin(_t * 2.2 + p.x) * 0.006, p.z)
	_gait += dt * 0.9
	var lean := clampf(angle_difference(was, _yaw) / maxf(dt, 0.001) * LEAN, -0.35, 0.35)
	_roll = lerpf(_roll, lean, 1.0 - exp(-6.0 * dt))
	animal.behaviour.stand_still(dt)
	_place(dt, 0.07 + sin(_gait * TAU) * 0.06, 7.0, 0.5, 0.0, 0.0, true)
	_wake -= dt
	if _wake <= 0.0:
		_wake = WAKE_EVERY
		_life.ring(at, 0.14, 0.46, 1.7)
	if _run >= _path.get_baked_length() - 0.01:
		_next()


func _under(dt: float, speed: float) -> void:
	var bird := animal.behaviour.is_bird()
	_run += speed * dt
	var p := _path.sample_baked(_run)
	var way := _path.sample_baked(_run + 0.05) - p
	_turn_to(way, 9.0, dt)
	var left := _path.get_baked_length() - _run
	var sink := clampf(_t / 0.45, 0.0, 1.0) if _k > 0 else 1.0   # (a plan that begins under water begins deep)
	var rise := clampf(left / speed / 0.35, 0.0, 1.0)
	if _k + 1 < _plan.size() and _plan[_k + 1][0] == "gone":
		rise = 1.0
	var from := WATER - (0.0 if bird else _tall * SINKS)
	at = Vector3(p.x, lerpf(from, WATER - DEEP, minf(smoothstep(0.0, 1.0, sink), smoothstep(0.0, 1.0, rise))), p.z)
	_v = Vector3(way.x, 0.0, way.z).normalized() * speed
	_gait += dt * 1.4
	var tip := -0.75 if sink < 0.8 else (0.8 if rise < 0.9 else 0.0)
	animal.behaviour.stand_still(dt)
	_place(dt, tip + (PITCH_DOWN if bird else 0.0), 10.0, 0.7, 1.0 if bird else 0.0)
	animal.visible = at.y >= WATER - HIDDEN
	if left <= 0.012:
		_next()
		animal.visible = not over


func _spy(dt: float, seconds: float) -> void:
	var up := smoothstep(0.0, 0.75, sin(clampf(_t / seconds, 0.0, 1.0) * PI))
	at.y = WATER - _tall * lerpf(SINKS, 0.75, up) + sin(_t * 2.2) * 0.006
	_yaw += sin(_t / seconds * TAU) * 0.55 * dt
	if _t >= 0.4 and _t - dt < 0.4:
		_life.splash(at, 0.7)
	animal.behaviour.stand_still(dt)
	_place(dt, 1.05 * up, 8.0, 0.0, 0.0, 0.0, true)
	if _t >= seconds:
		_next()


func _carry(dt: float, tip: float, rate: float) -> void:
	if footing >= 0:
		at.y = _life.footing_top(footing, at)
	animal.behaviour.stand_still(dt)
	_place(dt, tip, rate, 0.0)


func _turn_to(way: Vector3, rate: float, dt: float) -> void:
	if way.length() > 0.003:
		_yaw = lerp_angle(_yaw, atan2(-way.z, way.x), 1.0 - exp(-rate * dt))


## Puts its body where it is: tipped toward `tip` (its front up), at `rate`, turning over about its middle by `about`,
## its legs or flippers going by `stride`, `lies` of its height lower on its belly.
func _place(dt: float, tip: float, rate: float, stride: float, about := 0.0, lies := 0.0, wet := false) -> void:
	_pitch = lerpf(_pitch, tip, 1.0 - exp(-rate * dt))
	_stride = move_toward(_stride, stride, 4.0 * dt)
	if lies == 0.0:
		_head = move_toward(_head, 0.0, 4.0 * dt)
		if not wet:
			_roll = lerpf(_roll, 0.0, 1.0 - exp(-6.0 * dt))
	var pose := animal.behaviour.pose
	if _stride > 0.0 or stride > 0.0:
		pose.gait = fposmod(_gait, 1.0)
	pose.stride = _stride
	if _head < 0.0:
		pose.head = _head
	var tilt := _life.footing_tilt(footing)
	var turned := Basis(Vector3.BACK, tilt.x) * Basis(Vector3.RIGHT, tilt.y) * Basis(Vector3.UP, _yaw) \
		* Basis(Vector3.BACK, _pitch) * Basis(Vector3.RIGHT, _roll)
	var middle := Vector3(0, _tall * MIDDLE, 0) * about
	var down := _tall * lies * clampf(_pitch / PITCH_DOWN, 0.0, 1.0)
	var ground := _life.footing_top(footing, at) if footing >= 0 else minf(at.y, _life.ground())
	_due += dt
	var due := _due >= POSE_STEP * maxi(int(Quality.value("pose_every")), 1) or dt <= 0.0
	if due:
		_due = 0.0
	animal.visible = true
	animal.carry(dt, Transform3D(turned, at + middle - turned * middle - Vector3(0, down, 0)), _yaw,
		maxf(at.y - ground, 0.0), wet, at.y >= WATER - 0.01 and not wet, due)


func _curve(places: Array) -> Curve3D:
	var all: Array[Vector3] = [Vector3(at.x, 0.0, at.z)]
	for p: Array in places:
		all.append(Vector3(float(p[0]), 0.0, float(p[1])))
	var c := Curve3D.new()
	c.bake_interval = 0.02
	for k in all.size():
		var way := (all[mini(k + 1, all.size() - 1)] - all[maxi(k - 1, 0)]) / 6.0
		c.add_point(all[k], -way, way)
	return c
