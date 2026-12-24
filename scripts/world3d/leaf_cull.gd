class_name LeafCull
extends RefCounted
## Leaves out the clumps of a crown that nobody can see. The farm's camera never turns, and a crown is some two hundred
## cards one over another, so half of them lay wholly behind nearer ones and two thirds showed next to nothing: a phone
## painted nine to nineteen leaves deep for what the front few show (owner, 24 Dec: "boost the performance"; on a full
## farm leaves were a third of a Galaxy S26's frame). The cards are laid on a small grid, the nearest first, each
## one kept
## only when enough of it still shows; the nearest are drawn first too, so what they cover is not worked out.

const CELLS := 12              # squares of the grid across one card
const SLIVER := 0.05           # a card showing this share of its leaves or less is left out (its neighbours fill it)
const TURNS := 24              # directions a card's turn is told apart in
const SIZE_STEP := 0.06        # ..and its width, of the usual card's
const HANG_SHAPE := Vector2(0.6, 1.7)   # a hanging clump, against a round one (crown3d.gdshader `hang_shape`)
# Where the clump of leaves (art/textures/leaf_clump.png) has leaves, in squares across and down it: a row a number, its
# first square the lowest bit (test 903 holds it to the picture).
const LEAVES: Array[int] = [0x0000, 0x0080, 0x0bf8, 0x1ff8, 0x1ffc, 0x7ffc, 0x3ffc, 0x3ffc,
	0x7ffe, 0x3ffe, 0x3ffc, 0x3ffc, 0x0ffc, 0x0fc4, 0x0440, 0x0000]
const ACROSS := 16             # squares of LEAVES each way

static var _stamps := {}       # a card's turn and size -> the squares its leaves cover, from its middle


## The cards of `b` from its vertex `from` on (four corners each, LeafClumps.card) as an eye towards `eye` sees them:
## those that show, the nearest first, and then whatever else `b` holds. `usual`: how wide its usual card is.
static func seen(b: LeafClumps.Batch, eye: Vector3, usual: float) -> void:
	var right := Vector3.UP.cross(eye).normalized()
	var up := eye.cross(right)
	var cell := usual / CELLS
	var cards: Array = []     # [how near, its first index, where it is on the grid, its stamp]
	var rest := PackedInt32Array()
	var lo := Vector2i.MAX
	var hi := Vector2i.MIN
	var k := 0
	while k < b.i.size():
		var first := b.i[k]
		var size := -b.uv2[first].x
		if size <= 0.0:
			rest.append_array(b.i.slice(k, k + 3))
			k += 3
			continue
		var p := b.v[first]
		var at := Vector2i(roundi(p.dot(right) / cell), roundi(p.dot(up) / cell))
		var stamp := _stamp(b.uv2[first].y, size / usual)
		cards.append([p.dot(eye), first, at, stamp])
		var far := Vector2i.ONE * ceili(size / cell * HANG_SHAPE.y)
		lo = lo.min(at - far)
		hi = hi.max(at + far)
		k += 6
	if cards.is_empty():
		return
	cards.sort_custom(func(one: Array, other: Array) -> bool: return one[0] > other[0])
	var wide := hi.x - lo.x + 1
	var covered := PackedByteArray()
	covered.resize(wide * (hi.y - lo.y + 1))
	var order := PackedInt32Array()
	for card: Array in cards:
		var stamp: Array[Vector2i] = card[3]
		var here: Vector2i = card[2] - lo
		var shows := 0
		for square in stamp:
			shows += 1 - covered[(here.y + square.y) * wide + here.x + square.x]
		if shows <= stamp.size() * SLIVER:
			continue
		for square in stamp:
			covered[(here.y + square.y) * wide + here.x + square.x] = 1
		var first: int = card[1]
		order.append_array(PackedInt32Array([first, first + 1, first + 2, first, first + 2, first + 3]))
	order.append_array(rest)
	_keep(b, order)


## `b` with only the corners that `order` draws, in that order.
static func _keep(b: LeafClumps.Batch, order: PackedInt32Array) -> void:
	var moved := {}
	var was := [b.v, b.n, b.c, b.uv, b.uv2]
	b.v = PackedVector3Array()
	b.n = PackedVector3Array()
	b.c = PackedColorArray()
	b.uv = PackedVector2Array()
	b.uv2 = PackedVector2Array()
	b.i = PackedInt32Array()
	for corner in order:
		if not moved.has(corner):
			moved[corner] = b.v.size()
			b.v.append(was[0][corner])
			b.n.append(was[1][corner])
			b.c.append(was[2][corner])
			b.uv.append(was[3][corner])
			b.uv2.append(was[4][corner])
		b.i.append(moved[corner])


## The grid squares a card's leaves cover round its middle: `beat` is its turn (LeafClumps.card `own`; TreeModel.HANGS
## more on one that hangs), `size` its width against the usual one's.
static func _stamp(beat: float, size: float) -> Array[Vector2i]:
	var hangs := beat >= 1.5
	var turn := 0 if hangs else int(fposmod(beat, 1.0) * TURNS)
	var step := maxi(1, roundi(size / SIZE_STEP))
	var key := Vector3i(turn, step, int(hangs))
	if _stamps.has(key):
		return _stamps[key]
	var span := step * SIZE_STEP * CELLS * (HANG_SHAPE if hangs else Vector2.ONE)
	var reach := ceili(maxf(span.x, span.y) * 0.71)
	var out: Array[Vector2i] = []
	for y in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			var on := Vector2(x, y).rotated(-(turn + 0.5) / TURNS * TAU * float(not hangs)) / span + Vector2(0.5, 0.5)
			var square := Vector2i(floori(on.x * ACROSS), floori(on.y * ACROSS))
			if square == square.clampi(0, ACROSS - 1) and LEAVES[square.y] >> square.x & 1:
				out.append(Vector2i(x, y))
	_stamps[key] = out
	return out
