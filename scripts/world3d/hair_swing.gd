class_name HairSwing
extends RefCounted
## The weight of an animal's loose hair (owner, 22 Dec: will the fur "sway/bounce with the animal special moments?"):
## a mane, a tail and a long coat trail behind as the body moves, swing past as it stops and settle. The hair of the
## body, the neck and the tail each hangs on a spring behind its own bone (its file's hair bones: tools/animal_art
## export.py `_hair_bones`), so whatever the animal does moves it: a trick, a hop, a trot, a turn; no moment has hair
## of its own to animate. The wind is the shader's (shaders/coat_hair.gdshaderinc) and comes on top.

const PACE := 11.5            # how quickly it swings (radians a second: a little under two swings a second)
const EASE := 0.3             # how soon it settles (1: at once, 0: never)
const MOST := 0.13            # tiles the loosest hair is ever left behind
const LONGEST_STEP := 0.12    # a longer gap than this (a hitch, back from out of view) is counted as this
const JUMP := 0.6             # tiles in one step: it was put there, it did not run
const STILL := 0.0006         # tiles from rest, and..
const CALM := 0.006           # ..and hanging within this of its place it need not be watched (a sleeper: AnimalBones)
const STILL_PACE := 0.004     # ..tiles a second, below which it hangs still again
const WET := 0.5              # how much less it swings in the rain, heavy with water

# What a spring's place and pace are after `_for` seconds, by its place and pace before (the same for every animal
# posed in a frame, so worked out once): place = x.x * place + x.y * pace; pace = v.x * place + v.y * pace.
static var _for := -1.0
static var _x := Vector2.ZERO
static var _v := Vector2.ZERO

static var on := true         # (Quality `hair_swing`: a low-end phone's hair moves with its body only)

var _was := PackedVector3Array()    # where each root was last..
var _hair := PackedVector3Array()   # ..where its hair is..
var _pace := PackedVector3Array()   # ..and how fast that moves
var _off := PackedVector3Array()    # ..and how far it is from where it would hang
var _furthest := 0.0                # how far the one furthest from its place is from it


## Whether it hangs still, or as good as (a sleeper's breath stirs it a hair's breadth for ever).
func at_rest() -> bool:
	return _furthest < CALM


## Not seen: it hangs still, until it is next looked at. Whether it was swinging.
func let_go() -> bool:
	var swung := not at_rest()
	_was.clear()
	_furthest = 0.0
	return swung


## The animal's roots are at `roots` now, `delta` seconds after the last: how far each one's hair is from where it
## would hang (the same space as the roots; the array is this object's own, good until the next step). A damped spring
## whose root moves evenly has an exact answer, so a long step costs what a short one does and swings the same.
func step(roots: PackedVector3Array, delta: float) -> PackedVector3Array:
	var n := roots.size()
	if _was.size() != n or n == 0 or roots[0].distance_to(_was[0]) > JUMP:
		_was = roots.duplicate()
		_hair = roots.duplicate()
		_pace.resize(n)
		_pace.fill(Vector3.ZERO)
		_off.resize(n)
		_off.fill(Vector3.ZERO)
		_furthest = 0.0
		return _off
	var dt := clampf(delta, 0.0001, LONGEST_STEP)
	if dt != _for:
		_work_out(dt)
	var loose := 1.0 - WET * clampf(AnimalBehaviour.rain, 0.0, 1.0)
	_furthest = 0.0
	for k in n:
		var root := roots[k]
		var goes := (root - _was[k]) / dt
		var lag := goes * (-2.0 * EASE / PACE)   # (where it would trail for ever behind a root that goes so)
		var y := _hair[k] - _was[k] - lag
		var pace := _pace[k] - goes
		var off := y * _x.x + pace * _x.y + lag
		pace = y * _v.x + pace * _v.y + goes
		var far := off.length()
		if far > MOST:
			off *= MOST / far
			far = MOST
		elif far < STILL and pace.length() < STILL_PACE:
			off = Vector3.ZERO
			pace = Vector3.ZERO
			far = 0.0
		_furthest = maxf(_furthest, far)
		_was[k] = root
		_hair[k] = root + off
		_pace[k] = pace
		_off[k] = off * loose
	return _off


static func _work_out(dt: float) -> void:
	_for = dt
	var swings := PACE * sqrt(1.0 - EASE * EASE)
	var fades := exp(-EASE * PACE * dt)
	var c := cos(swings * dt) * fades
	var s := sin(swings * dt) * fades / swings
	_x = Vector2(c + EASE * PACE * s, s)
	_v = Vector2(-PACE * PACE * s, c - EASE * PACE * s)
