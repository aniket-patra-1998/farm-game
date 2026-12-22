class_name WingBeat
extends RefCounted
## How a bird's wings go round one beat (owner, 23 Dec: the flap looked "stiff and too fast"): up at the top, down
## with the tips bent up behind, low, and up again with the wrist leading and the hand half shut. The four points are
## moves of its file (tools/animal_art/animal_art/wings.py); in between they flow into each other. One way for every
## winged animal.

const MOVES: Array[String] = ["wing_flap", "wing_down", "wing_low", "wing_lift"]   # not-ui (the moves' names)
const DOWN_SHARE := 0.42      # of a beat's time, the stroke down: quicker than the one up
const RATE := 2.1             # beats a second of a bird a hen's size..
const HEN := 0.28             # ..(tiles long), a bigger one's slower
const SLOWER := 0.45          # (by its length to this power)
const FLIGHT := 1.9           # in the air it beats this many times as fast
const OPENS := 0.4            # seconds to open them..
const SHUTS := 0.55           # ..and to fold them away


## Beats a second for a bird `length` tiles long.
static func rate(length: float) -> float:
	return RATE * pow(HEN / maxf(length, 0.05), SLOWER)


## How much of each of MOVES the wings are at `phase` (0..1 through a beat from the top), wide open.
static func at(phase: float) -> PackedFloat32Array:
	var p := fposmod(phase, 1.0)
	var u := p / DOWN_SHARE * 2.0 if p < DOWN_SHARE else 2.0 + (p - DOWN_SHARE) / (1.0 - DOWN_SHARE) * 2.0
	var k := int(u) % 4
	var f := u - floorf(u)
	var out := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	out[(k + 3) % 4] = (-f + 2.0 * f * f - f * f * f) / 2.0
	out[k] = (2.0 - 5.0 * f * f + 3.0 * f * f * f) / 2.0
	out[(k + 1) % 4] = (f + 4.0 * f * f - 3.0 * f * f * f) / 2.0
	out[(k + 2) % 4] = (-f * f + f * f * f) / 2.0
	return out


## How hard the stroke pushes it up at `phase`: 1 half way down, below zero on the way up.
static func push(phase: float) -> float:
	var p := fposmod(phase, 1.0)
	return sin(p / DOWN_SHARE * PI) if p < DOWN_SHARE else -0.35 * sin((p - DOWN_SHARE) / (1.0 - DOWN_SHARE) * PI)
