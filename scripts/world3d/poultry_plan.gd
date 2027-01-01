class_name PoultryPlan
extends RefCounted
## The Poultry Farm's ground plan: where its terrace, steps, lake, island, bridges and duck house are, in tiles of the
## six it is drawn on. Its builder (PoultryKit) draws by it and its birds (PoultryLife) walk by it. It names no builder,
## so the birds do not bring one in as the game starts (test 577).

const TERRACE := 0.46  # the coop's stone terrace stands this high..
const YARD := Rect2(0.16, 0.6, 2.28, 2.96)  # the terrace (x and z)
const STAIR := Vector2(1.35, 0.27)  # its steps: their middle (x) and half width..
const STAIR_OUT := 0.62  # ..and how far they come out
const LAKE := Vector3(4.15, 0, 3.95)
const LAKE_AT := [
	[0, 1.5],
	[22, 1.62],
	[45, 1.74],
	[70, 1.62],
	[90, 1.52],
	[112, 1.6],
	[135, 1.7],
	[158, 1.66],
	[180, 1.62],
	[200, 1.5],
	[216, 1.74],
	[230, 1.62],
	[239, 2.1],
	[250, 2.62],
	[268, 2.6],
	[280, 2.2],
	[300, 1.86],
	[320, 1.78],
	[340, 1.58],
	[360, 1.5]
]  # its shore: [degrees round, tiles out]
const ISLE := 0.95
const WELL := 0.4  # the round hole dug out of its middle, to the outside of its kerb
const ISLE_AT := Vector3(4.2, 0, 3.98)
const SHARE := 5.0 / 6.0  # drawn on six tiles, stood on five
const LODGE_AT := Vector3(5.12, 0, 1.76)
const LODGE_BIG := 1.5  # the lodge against the Duck Pond's own
const DECK := BuildingSpec.LODGE_STILTS * LODGE_BIG  # the duck house's floor


static var _ways: Array = []   # `ways`, kept: it never changes


## How far the lake's shore is out, `deg` round it, in tiles.
static func reach(deg: float) -> float:
	deg = fposmod(deg, 360.0)
	for k in LAKE_AT.size() - 1:
		if deg <= float(LAKE_AT[k + 1][0]):
			return lerpf(
				float(LAKE_AT[k][1]),
				float(LAKE_AT[k + 1][1]),
				smoothstep(0.0, 1.0, inverse_lerp(float(LAKE_AT[k][0]), float(LAKE_AT[k + 1][0]), deg))
			)
	return float(LAKE_AT[0][1])


## A place `share` of the way out to the shore, `deg` round the lake.
static func on_shore(deg: float, share := 1.0) -> Vector3:
	return LAKE + Vector3(cos(deg_to_rad(deg)), 0, sin(deg_to_rad(deg))) * reach(deg) * share


## The duck house's deck (x and z), its planks at DECK.
static func deck() -> Rect2:
	var half := Vector2(BuildingSpec.LODGE.x, BuildingSpec.LODGE.z) * LODGE_BIG
	return Rect2(Vector2(LODGE_AT.x, LODGE_AT.z) - half, half * 2.0)


## The middle of the duck house's doorway, on its deck.
static func entrance() -> Vector3:
	var half := BuildingSpec.LODGE
	return Vector3(
		LODGE_AT.x + (DuckLodge.DOOR_BAY / 2.0 - half.x) * LODGE_BIG,
		DECK,
		LODGE_AT.z + (DuckLodge.DEPTH * 2.0 - 1.0) * half.z * LODGE_BIG
	)


## The two bridges, one walk from the coop's yard over the island into the duck house: each [its bank end, its
## island end, its rise].
static func ways() -> Array:
	if _ways.is_empty():   # (asked for every bird on every frame: worked out once)
		_ways = _spans()
	return _ways


static func _spans() -> Array:
	var bank := on_shore(180.0, 1.1) + Vector3(0, BuildingSpec.LANDING_HIGH, 0)
	var door := deck()
	var out: Array = []
	for from: Vector3 in [bank, Vector3(entrance().x, DECK, door.end.y)]:
		var d := Vector3(from.x - ISLE_AT.x, 0, from.z - ISLE_AT.z).normalized()
		var to := ISLE_AT + d * (ISLE - 0.04) + Vector3(0, 0.085, 0)
		out.append([from, to, (0.14 if from == bank else 0.1) * from.distance_to(to)])
	return out


## How high a bird stands at `p` (x and z): on the terrace, its steps, a bridge's arch, the island, the duck house's
## deck, else the ground.
static func stands(p: Vector2) -> float:
	if YARD.has_point(p):
		return TERRACE
	if absf(p.x - STAIR.x) < STAIR.y and p.y < YARD.end.y + STAIR_OUT + 0.02 and p.y >= YARD.end.y:
		return TERRACE * (1.0 - (p.y - YARD.end.y) / STAIR_OUT)
	if deck().grow(0.01).has_point(p):
		return DECK
	for row: Array in ways():
		var a: Vector3 = row[0]
		var b: Vector3 = row[1]
		var way := Vector2(b.x - a.x, b.z - a.z)
		var t := (p - Vector2(a.x, a.z)).dot(way) / way.length_squared()
		var off := absf((p - Vector2(a.x, a.z)).cross(way.normalized()))
		if t > -0.08 and t < 1.0 and off < 0.14:
			t = clampf(t, 0.0, 1.0)
			return lerpf(a.y, b.y, t) + float(row[2]) * 4.0 * t * (1.0 - t)
	var off := p.distance_to(Vector2(ISLE_AT.x, ISLE_AT.z))
	return 0.1 if off < ISLE and off > WELL else 0.0


static func swims(p: Vector2) -> bool:
	var out := p - Vector2(LAKE.x, LAKE.z)
	return out.length() < reach(rad_to_deg(out.angle())) * 0.93 and stands(p) == 0.0
