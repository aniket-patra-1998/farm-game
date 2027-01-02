class_name Proof
extends RefCounted
## What the test proof knows while it runs (tools/test_proof; only ever in its copy of the game): which functions have
## been used since last asked, and which one is broken now.

const MOST := 20000   # (more functions than there are: instrument.py counts them)

static var used := _none()
static var broken := -1
static var says := false   # what a broken yes-or-no function answers


static func at(n: int) -> bool:
	used[n] = 1
	return n == broken


static func _none() -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(MOST)
	return out
