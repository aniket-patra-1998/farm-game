class_name BodyBox
extends RefCounted
## The ground an animal (or a wall, a trough) takes: a box turned the way it faces. Two are in each other's way when
## their boxes cross, whichever way each is turned (YardLife: who stands and walks where in a home's yard).

# of an animal's length and width: its muzzle, its tail and its wool may touch another's
const SNUG := Vector2(0.88, 0.9)
# horns and a spread fan reach over a neighbour: no wider than this share of its length
const WIDEST := 0.5

var at := Vector2.ZERO       ## its middle, in tiles
var way := Vector2.RIGHT     ## the way it is turned (a length of 1)
var half := Vector2.ZERO     ## half its length and half its width


## What it is, in words (a key: two boxes that say the same are the same).
func words() -> String:
	return "%s %s %s" % [at, way, half]


## An animal of `size` (its length and width) at `where`, facing `heading` (radians, as Animal3D).
static func of(where: Vector2, heading: float, size: Vector2) -> BodyBox:
	var b := BodyBox.new()
	b.at = where
	b.way = Vector2(cos(heading), -sin(heading))
	b.half = snug(size)
	return b


static func snug(size: Vector2) -> Vector2:
	return Vector2(size.x, minf(size.y, size.x * WIDEST)) * SNUG / 2.0


## The ground one of `size` passes over going from `from` to `to`.
static func path(from: Vector2, to: Vector2, size: Vector2) -> BodyBox:
	var b := BodyBox.new()
	b.at = (from + to) / 2.0
	b.way = from.direction_to(to) if from.distance_to(to) > 0.001 else Vector2.RIGHT
	b.half = snug(size) + Vector2(from.distance_to(to) / 2.0, 0.0)
	return b


static func rect(r: Rect2) -> BodyBox:
	var b := BodyBox.new()
	b.at = r.get_center()
	b.half = r.size / 2.0
	return b


## Whether the two share any ground (no line can be drawn between them along either one's sides).
func crosses(o: BodyBox) -> bool:
	var d := o.at - at
	if d.length() > half.length() + o.half.length():
		return false
	return gap(o) < 0.0


## How far apart the two are (below zero: how deep they cross), by the widest line between them along their sides.
func gap(o: BodyBox) -> float:
	var d := o.at - at
	var c := absf(way.dot(o.way))
	var s := absf(way.cross(o.way))
	return maxf(maxf(absf(d.dot(way)) - half.x - o.half.x * c - o.half.y * s,
		absf(d.cross(way)) - half.y - o.half.x * s - o.half.y * c),
		maxf(absf(d.dot(o.way)) - o.half.x - half.x * c - half.y * s,
		absf(d.cross(o.way)) - o.half.y - half.x * s - half.y * c))


## Whether all of it is inside `room`.
func inside(room: Rect2) -> bool:
	var reach := Vector2(half.x * absf(way.x) + half.y * absf(way.y), half.x * absf(way.y) + half.y * absf(way.x))
	return room.encloses(Rect2(at - reach, reach * 2.0))
