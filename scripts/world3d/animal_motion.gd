class_name AnimalMotion
extends RefCounted
## The weight of an animal's body: the secondary motion a mind doesn't decide but a body has, worked out
## with springs so it gives and settles like flesh does instead of snapping (firmly damped: a body with
## weight comes to rest in one go, where rubber would wobble). It leans into the turns, lifts its front as it
## sets off and dips it as it pulls up; its head goes round first and the body follows, and turns to look at you when
## you tap it; its tail swings on after the body moves; and it squashes when it lands from a hop. Its legs and
## hips are its file's own walk: the springs on top are only what that walk can't know (owner, 17 Dec: "simpler
## without losing the quality"; the ears, a rested hind leg, the trot and a steadied head were worked out every
## frame and never shown, and are gone).
##
## One per 3D animal (Animal3D owns it); fed the animal's speed and turning every frame.

const MAX_STEP := 1.0 / 30.0     # a long frame is taken in steps no longer than this (springs stay stable)
const LEAN_ACCEL := 0.035        # radians of pitch per (walking speeds per second) of speeding up or slowing
const LEAN_TURN := 0.025         # radians of roll per (radian/s of turn x walking speeds)
const MAX_LEAN := 0.16
const HEAD_LEADS := 0.75         # how much of the way it still has to turn its head has gone already (owner, 23 Dec)..
const HEAD_TURN := 0.8           # ..to this far at most, radians
const HEAD_FREE := 0.12          # a turn smaller than this the head does not trouble with
const PRESS := 2.6               # how hard it is pressed down as it lies down (`press`)
const TAIL_SWING := 0.32         # radians of tail swing per radian/s of turn
const SQUASH := 0.16             # how much it squashes landing from its highest hop

var pitch := 0.0      ## the body's nose-up (+) or nose-down lean, radians
var roll := 0.0       ## its lean to the near (+) or far side, radians
var head_yaw := 0.0   ## the head's turn from straight ahead, radians (+ toward the far side)
var tail := 0.0       ## the tail's swing, radians
var squash := 0.0     ## 0 none .. how flattened the body is from landing

var _pitch := Spring.new()
var _roll := Spring.new()
var _head := Spring.new()
var _tail := Spring.new()
var _squash := Spring.new()
var _speed := 0.0
var _heading := 0.0
var _started := false
var _air := 0.0                # the top of the hop it is in (0 on the ground)


func _init(_seed_value: int) -> void:
	pass


## One frame: how fast it's going (in walking speeds: 1 is its walk) and which way it faces, how high it
## is in a hop (0 on the ground), how far it still has to come round (radians, + to its left), and where it should
## look (yaw from straight ahead, and how keenly, 0..1).
func step(delta: float, speed: float, heading: float, hop: float, to_turn: float, look_yaw := 0.0,
		keen := 0.0) -> void:
	if not _started:
		_started = true
		_speed = speed
		_heading = heading
	var left := minf(delta, 0.25)
	while left > 0.0:
		var dt := minf(left, MAX_STEP)
		_step(dt, speed, heading, hop, to_turn, look_yaw, keen)
		left -= dt


## It comes down onto the ground as it lies down: its weight presses it a little flat, and it settles.
func press(hard: float) -> void:
	_squash.v -= hard * PRESS


func _step(dt: float, speed: float, heading: float, hop: float, to_turn: float, look_yaw: float, keen: float) -> void:
	var accel := (speed - _speed) / dt
	var turn := wrapf(heading - _heading, -PI, PI) / dt
	_speed = lerpf(_speed, speed, minf(dt * 12.0, 1.0))
	_heading = heading
	# Leaning: pitched by speeding up and slowing down, rolled into turns.
	# (Setting off, the hindquarters push and the front lifts; pulling up, the weight comes forward onto the
	# front. A turn leans it in toward the inside, which is its left, -z, for a turn to the left, +heading.)
	pitch = _pitch.step(clampf(accel * LEAN_ACCEL, -MAX_LEAN, MAX_LEAN), dt, 2.2, 0.8)
	roll = _roll.step(clampf(-turn * speed * LEAN_TURN, -MAX_LEAN, MAX_LEAN), dt, 2.6, 0.8)
	# The head goes round first, toward where it is turning to, and the body comes after it (it lagged behind, as a
	# load would, not a neck that looks where it is going); keenly, it looks where it's told.
	var ahead := clampf(to_turn * HEAD_LEADS, -HEAD_TURN, HEAD_TURN) if absf(to_turn) > HEAD_FREE else 0.0
	var want := lerpf(ahead, look_yaw, keen)
	head_yaw = _head.step(clampf(want, -1.1, 1.1), dt, 3.0 if keen > 0.1 else 2.4, 0.8)
	# The tail is carried round by the body, and swings on after it.
	tail = _tail.step(clampf(-turn * TAIL_SWING, -0.9, 0.9) + pitch * 1.5, dt, 1.6, 0.25)
	# Landing from a hop squashes it, and it springs back (the higher the hop, the harder the landing).
	if hop > 0.02:
		_air = maxf(_air, hop)
	elif _air > 0.05:
		_squash.v -= _air * SQUASH * 25.0
		_air = 0.0
	squash = -_squash.step(0.0, dt, 4.0, 0.7)


## A damped spring: pulled toward a target, it overshoots and settles (frequency in Hz; damping 1 settles
## without overshooting, less wobbles).
class Spring:
	var x := 0.0
	var v := 0.0

	func step(target: float, dt: float, frequency: float, damping: float) -> float:
		var w := TAU * frequency
		v += (w * w * (target - x) - 2.0 * damping * w * v) * dt
		x += v * dt
		return x
