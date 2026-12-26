class_name LeafCull
extends RefCounted
## Leaves out the clumps of a crown that nobody can see. The farm's camera never turns, and a crown is some two hundred
## cards one over another, so half of them lay wholly behind nearer ones and two thirds showed next to nothing: a phone
## painted nine to nineteen leaves deep for what the front few show (owner, 24 Dec: "boost the performance"; on a full
## farm leaves were a third of a Galaxy S26's frame). The cards are laid on a small grid, the nearest first, each
## one kept only when enough of it still shows; the nearest are drawn first too, so what they cover is not worked out.
## Of a card that is kept, only the part that can ever be seen is drawn (26 Dec): it is cut into a few strips, each as
## long as what shows of the card there. What is left out had no leaves or lay well inside a nearer card, so the crown
## looks the same, and a phone fills less leaf. Its shadow is still the whole card's: the sun looks from elsewhere.

const CELLS := 12              # squares of the grid across one card
const STRIPS := 5              # a card is trimmed in this many strips..
# ..each this much longer than what shows, of the card: leaves stir. It holds for a clump trembling in a storm
# (crown3d `flutter`, test 957); in the hardest gust a leaf deep in the crown may show its neighbour, never a hole.
const SPARE := 0.12
const EDGE := 1.0 / CELLS       # ..and a clump hides what is behind it only a square of the grid in from its own edge
const ALIKE := 0.1             # two strips become one where that draws no more than this over, of the card
# Added to a first strip's corners (twice on a far side), taken off the others' (leaf_strips.gdshaderinc STRIP_WHOLE).
const WHOLE := Vector2(2.0, 2.0)
const LAP := 0.004             # ..and lapping the next by this, so no crack opens between them
const SLIVER := 0.05           # a card showing this share of its leaves or less is left out (its neighbours fill it)
# ..and one showing no more than this too, where other clumps behind it fill all of its place: never one that makes the
# crown's outline (owner, 26 Dec: "even lighter w/o losing on looks")
const SPARED := 0.3
const TURNS := 24              # directions a card's turn is told apart in
const SIZE_STEP := 0.06        # ..and its width, of the usual card's
const HANG_SHAPE := Vector2(0.6, 1.7)   # a hanging clump, against a round one (crown3d.gdshader `hang_shape`)
# Where the clump of leaves (art/textures/leaf_clump.png) has leaves, in squares across and down it: a row a number, its
# first square the lowest bit (test 903 holds it to the picture).
const LEAVES: Array[int] = [0x0000, 0x0080, 0x0bf8, 0x1ff8, 0x1ffc, 0x7ffc, 0x3ffc, 0x3ffc,
	0x7ffe, 0x3ffe, 0x3ffc, 0x3ffc, 0x0ffc, 0x0fc4, 0x0440, 0x0000]
const ACROSS := 16             # squares of LEAVES each way

static var _inner := {}        # ..and those well inside it: whatever is behind them never shows
static var _stamps := {}       # a card's turn and size -> the squares its leaves cover, from its middle


## The cards of `b` from its vertex `from` on (four corners each, LeafClumps.card) as an eye towards `eye` sees them:
## those that show, the nearest first, and then whatever else `b` holds. `usual`: how wide its usual card is.
static func seen(b: LeafClumps.Batch, eye: Vector3, usual: float) -> void:
	var right := Vector3.UP.cross(eye).normalized()
	var up := eye.cross(right)
	var cell := usual / CELLS
	# [how near, its first index, where it is on the grid, its stamp, how many squares across, the stamp's inner squares]
	var cards: Array = []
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
		var key := _key(fposmod(b.uv2[first].y, Autumn.MARK), size / usual)
		var stamp := _stamp(key)
		cards.append([p.dot(eye), first, at, stamp, size / cell, _inner[key]])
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
	var buried := covered.duplicate()
	var owed := covered.duplicate()   # where one was left out for those behind it: the last that can fill it stays
	var over := PackedInt32Array()    # how many cards still to be drawn have leaves on each square
	over.resize(covered.size())
	for card: Array in cards:
		var here: Vector2i = card[2] - lo
		for square: Vector2i in card[3]:
			over[(here.y + square.y) * wide + here.x + square.x] += 1
	var out := LeafClumps.begin()
	for card: Array in cards:
		var stamp: Array[Vector2i] = card[3]
		var here: Vector2i = card[2] - lo
		var shows := 0
		var alone := 0
		var last := false
		for square in stamp:
			var spot := (here.y + square.y) * wide + here.x + square.x
			if covered[spot] == 0:
				shows += 1
				if over[spot] < 2:
					alone += 1
					last = last or owed[spot] == 1
		if not last and (shows <= stamp.size() * SLIVER or (shows <= stamp.size() * SPARED and alone == 0)):
			for square in stamp:
				var spot := (here.y + square.y) * wide + here.x + square.x
				over[spot] -= 1
				if covered[spot] == 0 and alone == 0:
					owed[spot] = 1
			continue
		_trimmed(b, card, here, wide, buried, out)
		for square in stamp:
			covered[(here.y + square.y) * wide + here.x + square.x] = 1
		for square: Vector2i in card[5]:
			buried[(here.y + square.y) * wide + here.x + square.x] = 1
	var moved := {}
	for corner in rest:
		if not moved.has(corner):
			moved[corner] = _copy(b, corner, b.uv[corner], out)
		out.i.append(moved[corner])
	b.v = out.v
	b.n = out.n
	b.c = out.c
	b.uv = out.uv
	b.uv2 = out.uv2
	b.i = out.i
	b.cards = out.cards


## Card `card` of `b` laid in `out` as strips, each as long as what shows of it there: its squares not `buried`.
static func _trimmed(b: LeafClumps.Batch, card: Array, here: Vector2i, wide: int, buried: PackedByteArray,
		out: LeafClumps.Batch) -> void:
	var first: int = card[1]
	var own := fposmod(b.uv2[first].y, Autumn.MARK)
	var hangs := own >= 1.5
	var back := 0.0 if hangs else -fposmod(own, 1.0) * TAU
	var span: Vector2 = float(card[4]) * (HANG_SHAPE if hangs else Vector2.ONE)
	var from := PackedFloat32Array()
	var to := PackedFloat32Array()
	from.resize(STRIPS)
	to.resize(STRIPS)
	from.fill(1.0)
	to.fill(0.0)
	for square: Vector2i in card[3]:
		if buried[(here.y + square.y) * wide + here.x + square.x]:
			continue
		var on := Vector2(square).rotated(back) / span + Vector2(0.5, 0.5)
		for k in range(clampi(floori((on.y - SPARE) * STRIPS), 0, STRIPS - 1),
				clampi(floori((on.y + SPARE) * STRIPS), 0, STRIPS - 1) + 1):
			from[k] = minf(from[k], on.x - SPARE)
			to[k] = maxf(to[k], on.x + SPARE)
	# (never none: some of it shows past the nearer cards, or it was left out, and only their insides are `buried`)
	out.cards.append(out.v.size())
	out.widest = maxf(out.widest, -b.uv2[first].x)
	# (a strip much like the one before is drawn with it: fewer corners for next to no more leaf)
	var strips: Array[Rect2] = []
	for k in STRIPS:
		if to[k] <= from[k]:
			continue
		var strip := Rect2(maxf(from[k], 0.0), float(k) / STRIPS, minf(to[k], 1.0) - maxf(from[k], 0.0), 1.0 / STRIPS)
		if not strips.is_empty():
			var both: Rect2 = strips[-1].merge(strip)
			if both.get_area() - strips[-1].get_area() - strip.get_area() < ALIKE:
				strips[-1] = both
				continue
		strips.append(strip)
	for s in strips.size():
		var strip := strips[s]
		var lo := Vector2(strip.position.x, maxf(strip.position.y - LAP, 0.0))
		var hi := Vector2(strip.end.x, minf(strip.end.y + LAP, 1.0))
		var at := out.v.size()
		for corner: Vector2 in LeafClumps.CORNERS:
			_copy(b, first, lo + (hi - lo) * corner + (WHOLE * (Vector2.ONE + corner) if s == 0 else -WHOLE), out)
		out.i.append_array(PackedInt32Array([at, at + 1, at + 2, at, at + 2, at + 3]))


## Where on its card a corner of a strip lies, 0..1 each way, from the UV it is kept with (crown3d.gdshader reads it
## so): a card's first strip also says which corner of the whole card each of its own stands for, for the card's shadow.
static func on_card(uv: Vector2) -> Vector2:
	if uv.x > WHOLE.x * 0.75:
		return uv - WHOLE * (Vector2.ONE + Vector2(float(uv.x > WHOLE.x * 1.75), float(uv.y > WHOLE.y * 1.75)))
	return uv + WHOLE if uv.x < -WHOLE.x * 0.25 else uv


## Corner `k` of `b` once more in `out`, at `uv` of its card. Where it is there.
static func _copy(b: LeafClumps.Batch, k: int, uv: Vector2, out: LeafClumps.Batch) -> int:
	out.v.append(b.v[k])
	out.n.append(b.n[k])
	out.c.append(b.c[k])
	out.uv.append(uv)
	out.uv2.append(b.uv2[k])
	return out.v.size() - 1


## What a card's stamp is kept by: its turn by `beat` (LeafClumps.card `own`; TreeModel.HANGS more on one that hangs),
## its width by `size`, against the usual one's, and whether it hangs.
static func _key(beat: float, size: float) -> Vector3i:
	var hangs := beat >= 1.5
	return Vector3i(0 if hangs else int(fposmod(beat, 1.0) * TURNS), maxi(1, roundi(size / SIZE_STEP)), int(hangs))


## The grid squares the leaves of a card of `key` cover round its middle.
static func _stamp(key: Vector3i) -> Array[Vector2i]:
	if _stamps.has(key):
		return _stamps[key]
	var turn := key.x
	var step := key.y
	var hangs := bool(key.z)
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
	var own := {}
	for square in out:
		own[square] = true
	var inner: Array[Vector2i] = []
	for square in out:
		if own.has(square + Vector2i.LEFT) and own.has(square + Vector2i.RIGHT) and own.has(square + Vector2i.UP) \
				and own.has(square + Vector2i.DOWN):
			inner.append(square)
	_inner[key] = inner
	return out
