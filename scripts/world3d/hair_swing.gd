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
const STEP := 0.025           # seconds a step of the sum covers
const LONGEST_STEP := 0.12    # a longer gap than this (a hitch, back from out of view) is counted as this
const JUMP := 0.6             # tiles in one step: it was put there, it did not run
const STILL := 0.0006         # tiles from rest, and..
const CALM := 0.006           # ..and hanging within this of its place it need not be watched (a sleeper: AnimalBones)
const STILL_PACE := 0.004     # ..tiles a second, below which it hangs still again
const WET := 0.5              # how much less it swings in the rain, heavy with water

static var on := true         # (Quality `hair_swing`: a low-end phone's hair moves with its body only)

var _was := PackedVector3Array()    # where each root was last..
var _hair := PackedVector3Array()   # ..where its hair is..
var _pace := PackedVector3Array()   # ..and how fast that moves
var _furthest := 0.0                # how far the one furthest from its place is from it


## Whether it hangs still, or as good as (a sleeper's breath stirs it a hair's breadth for ever).
func at_rest() -> bool:
	return _furthest < CALM


## The animal's roots are at `roots` now, `delta` seconds after the last: how far each one's hair is from where it
## would hang (the same space as the roots).
func step(roots: PackedVector3Array, delta: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(roots.size())
	if _was.size() != roots.size() or roots.is_empty() or roots[0].distance_to(_was[0]) > JUMP:
		_was = roots.duplicate()
		_hair = roots.duplicate()
		_pace = out.duplicate()
		_furthest = 0.0
		return out
	var span := minf(delta, LONGEST_STEP)
	var steps := maxi(ceili(span / STEP), 1)
	var dt := span / steps
	var loose := 1.0 - WET * clampf(AnimalBehaviour.rain, 0.0, 1.0)
	_furthest = 0.0
	for k in roots.size():
		var hair := _hair[k]
		var pace := _pace[k]
		for i in steps:
			var root := _was[k].lerp(roots[k], float(i + 1) / steps)
			pace += ((root - hair) * PACE * PACE - pace * 2.0 * EASE * PACE) * dt
			hair += pace * dt
		var off := (hair - roots[k]).limit_length(MOST)
		hair = roots[k] + off
		if off.length() < STILL and pace.length() < STILL_PACE:
			hair = roots[k]
			pace = Vector3.ZERO
			off = Vector3.ZERO
		_furthest = maxf(_furthest, off.length())
		_hair[k] = hair
		_pace[k] = pace
		out[k] = off * loose
	_was = roots.duplicate()
	return out
