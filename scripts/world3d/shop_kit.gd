class_name ShopKit
extends RefCounted
## The craft of the crafting and decoration buildings (owner, 23 Dec: "we might need a top to bottom revamp"), as
## TimberKit is the homes': what a village shop is made of, each part standing on the building itself and none loose
## beside it. "timbers": dark oak framing over plaster walls, the gable's too; "shopfront": a wide paned window under
## a deep striped awning, with a stepped counter before it that fills with goods as the building does; "hanging_sign":
## its trade on a board under an iron bracket; "provisions": what the trade uses, by the door; "seating": a round
## table and stools for whoever waits; "flags": worn flagstones before the front. Only the faces the camera sees
## (front +z, right +x) are dressed.

const FEATURES: Array[String] = ["timbers", "shopfront", "hanging_sign", "provisions", "seating", "flags",
	"cellar", "stall"]
const BEAM := 0.034            # an oak beam's half width..
const BEAM_OUT := 0.016        # ..and how proud of the plaster it stands
const BEAM_TONE := 0.06        # one beam is this much lighter or darker than the next at most
const STUD_GAP := 0.46         # studs about this far apart
const GLASS_IN := 0.012
const FRAME := 0.035           # the shop window's frame, and its bars
const BAR := 0.011
const AWNING := {"reach": 0.42, "fall": 0.2, "stripe": 0.115, "valance": 0.075, "thick": 0.014}
const COUNTER := {"deep": 0.13, "high": 0.3, "step": 0.11, "gap": 0.23}   # its steps: how deep, the first's height..
const COUNTER_ROOM := Vector2(0.2, 0.15)   # the room each of its goods has: how wide, how tall
const TABLE_ROOM := Vector2(0.14, 0.15)
const TABLE_SPOTS: Array[Vector3] = [Vector3(-0.05, 0, 0.05), Vector3(0.06, 0, -0.05), Vector3(0.07, 0, 0.07)]
const SIGN := {"out": 0.3, "wide": 0.19, "tall": 0.15, "thick": 0.022}
const CASK := Vector2(0.165, 0.34)   # a wine cask on its side: its radius and its length
const STALL := {"wide": 0.62, "tall": 0.98, "post": 0.02}
const IRON := Color("#34363b")
const CLOTH := Color("#f6eedd")
const FLAG := Color("#b9ab93")
const FLAG_THICK := 0.016
const DARK := Color("#2b2019")


## Builds feature `f` when it is one of this kit's; whether it was.
static func feature(ctx: Dictionary, f: Dictionary) -> bool:
	match str(f.get("type", "")):
		"timbers":
			_timbers(ctx)
		"shopfront":
			_shopfront(ctx, f)
		"hanging_sign":
			_hanging_sign(ctx, f)
		"provisions":
			_provisions(ctx, f)
		"seating":
			_seating(ctx, f)
		"flags":
			_flags(ctx, f)
		"cellar":
			_cellar(ctx, f)
		"stall":
			_stall(ctx, f)
		_:
			return false
	return true


static func _oak(ctx: Dictionary, k: int) -> Material:
	var col := Color.html(str((ctx["spec"] as Dictionary).get("trim", "#6b4429")))
	return ModelKit.paint(col.lightened(BEAM_TONE * float(k % 3) / 2.0))


## A beam from `a` to `b` lying on a wall that faces `out`.
static func _beam(root: Node3D, a: Vector3, b: Vector3, out: Vector3, mat: Material, half := BEAM) -> void:
	var along := (b - a).normalized()
	var node := Node3D.new()
	root.add_child(node)
	node.transform = Transform3D(Basis(along, out.cross(along).normalized(), out), a)
	ModelKit.box(node, Vector3(0, -half, 0), Vector3(a.distance_to(b), half, BEAM_OUT), mat)


## The oak frame of each storey: a sill rail, a rail over the openings, studs clear of the door, the shop window and
## the side windows, braces in the end bays, and the gable's king post and struts.
static func _timbers(ctx: Dictionary) -> void:
	_frame_walls(ctx, ctx["lo"], ctx["hi"], _openings(ctx), true)
	if ctx.has("upper_lo"):
		_frame_walls(ctx, ctx["upper_lo"], ctx["upper_hi"], [], false)
	_gable(ctx)


## What the front wall must leave clear, as [from, to] along x: the door and the shop window.
static func _openings(ctx: Dictionary) -> Array:
	var out := [_door_span(ctx, 0.05)]
	for f: Dictionary in (ctx["spec"] as Dictionary).get("features", []):
		if f.get("type") == "shopfront":
			out.append(window_span(ctx, f))
	return out


static func _door_span(ctx: Dictionary, room: float) -> Vector2:
	var door: Dictionary = (ctx["spec"] as Dictionary).get("door", {})
	var bw: float = ctx["bw"]
	var mid: float = (ctx["lo"].x + ctx["hi"].x) / 2.0 + float(door.get("shift", 0.0)) * bw
	var half := float(door.get("w", 0.28)) * bw / 0.7 / 2.0 + room
	return Vector2(mid - half, mid + half)


## Where the shop window is along the front: `along` and `w` are shares of the wall.
static func window_span(ctx: Dictionary, f: Dictionary) -> Vector2:
	var lo: float = ctx["lo"].x
	var wide: float = ctx["bw"]
	var mid := lo + wide * float(f.get("along", 0.68))
	var half := wide * float(f.get("w", 0.46)) / 2.0
	return Vector2(mid - half, mid + half)


static func _frame_walls(ctx: Dictionary, lo: Vector3, hi: Vector3, clear: Array, ground: bool) -> void:
	var root: Node3D = ctx["root"]
	var y0 := lo.y + (BuildingModel.PLINTH if ground else 0.05)
	var y1 := hi.y - 0.04
	var rail := y0 + (y1 - y0) * (0.8 if ground else 0.5)
	var front := Vector3(0, 0, 1)
	var side := Vector3(1, 0, 0)
	var k := 0
	for y: float in [y0 + BEAM, rail]:
		if not ground or y > y0 + 0.2:   # (at the ground the door and the counter are in the way of the front's)
			_beam(root, Vector3(lo.x, y, hi.z), Vector3(hi.x, y, hi.z), front, _oak(ctx, k))
		_beam(root, Vector3(hi.x, y, hi.z), Vector3(hi.x, y, lo.z), side, _oak(ctx, k + 1))
		k += 1
	for face in 2:
		var long := hi.x - lo.x if face == 0 else hi.z - lo.z
		var bays := maxi(2, roundi(long / STUD_GAP))
		for n in range(0, bays + 1):
			var along := long * n / bays
			var at := Vector3(lo.x + along, 0, hi.z) if face == 0 else Vector3(hi.x, 0, hi.z - along)
			if face == 0 and clear.any(func(c: Vector2) -> bool: return at.x > c.x - BEAM and at.x < c.y + BEAM):
				_beam(root, at + Vector3(0, rail, 0), at + Vector3(0, y1, 0), front, _oak(ctx, n))   # (over the opening)
				continue
			if face == 1 and _by_window(ctx, at.z):
				_beam(root, at + Vector3(0, rail, 0), at + Vector3(0, y1, 0), side, _oak(ctx, n))
				continue
			_beam(root, at + Vector3(0, y0, 0), at + Vector3(0, y1, 0), front if face == 0 else side, _oak(ctx, n))
	# Braces: from a corner post's foot in to the rail, on the right wall's far bay and the front's.
	var bay := (hi.z - lo.z) / maxi(2, roundi((hi.z - lo.z) / STUD_GAP))
	_beam(root, Vector3(hi.x, y0 + 0.04, lo.z + 0.02), Vector3(hi.x, rail, lo.z + bay), side, _oak(ctx, 2), BEAM * 0.8)
	if not ground:
		var wide := (hi.x - lo.x) / maxi(2, roundi((hi.x - lo.x) / STUD_GAP))
		_beam(root, Vector3(lo.x + 0.02, y0, hi.z), Vector3(lo.x + wide, rail, hi.z), front, _oak(ctx, 1), BEAM * 0.8)
		_beam(root, Vector3(hi.x - 0.02, y0, hi.z), Vector3(hi.x - wide, rail, hi.z), front, _oak(ctx, 2), BEAM * 0.8)
		_beam(root, Vector3(hi.x, y0, hi.z - 0.02), Vector3(hi.x, rail, hi.z - bay), side, _oak(ctx, 1), BEAM * 0.8)


static func _by_window(ctx: Dictionary, z: float) -> bool:
	return (ctx.get("window_at", []) as Array).any(func(w: Dictionary) -> bool:
		return absf((w["at"] as Vector3).z - z) < float(w["size"]) * 1.05)


## The gable the camera sees (a gabled roof's end on the right, or in front): a king post, a collar and two struts.
static func _gable(ctx: Dictionary) -> void:
	var s: Dictionary = ctx["spec"]
	var roof: Dictionary = s["roof"]
	if str(roof.get("type", "gable")) != "gable":
		return
	var lo: Vector3 = ctx.get("upper_lo", ctx["lo"])
	var hi: Vector3 = ctx.get("upper_hi", ctx["hi"])
	var pitch := float(((s.get("upper", {}) as Dictionary).get("roof", {}) as Dictionary).get("pitch",
		roof.get("pitch", 0.7)))
	var span := minf(hi.x - lo.x, hi.z - lo.z)
	var rise := pitch * span / 2.0
	var on_side := hi.x - lo.x > hi.z - lo.z
	var out := Vector3(1, 0, 0) if on_side else Vector3(0, 0, 1)
	var foot := Vector3(hi.x, hi.y, (lo.z + hi.z) / 2.0) if on_side else Vector3((lo.x + hi.x) / 2.0, hi.y, hi.z)
	var along := Vector3(0, 0, 1) if on_side else Vector3(1, 0, 0)
	var root: Node3D = ctx["root"]
	_beam(root, foot, foot + Vector3(0, rise * 0.9, 0), out, _oak(ctx, 1))
	var half := span / 2.0
	_beam(root, foot - along * half * 0.52 + Vector3(0, rise * 0.4, 0), foot + along * half * 0.52
		+ Vector3(0, rise * 0.4, 0), out, _oak(ctx, 2))
	for way: float in [-1.0, 1.0]:
		_beam(root, foot + along * way * half * 0.12, foot + along * way * half * 0.5 + Vector3(0, rise * 0.4, 0), out,
			_oak(ctx, 0), BEAM * 0.8)


## The shop window, its counter and its awning.
static func _shopfront(ctx: Dictionary, f: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var hi: Vector3 = ctx["hi"]
	var span := window_span(ctx, f)
	var y0 := float(f.get("sill", 0.5))
	var y1 := float(f.get("head", 0.98))
	var oak := _oak(ctx, 0)
	var z := hi.z
	# The window: a frame round it, glass set in, two bars up and one across.
	ModelKit.box(root, Vector3(span.x - FRAME, y0 - FRAME, z), Vector3(span.y + FRAME, y1 + FRAME, z + 0.03), oak)
	ModelKit.box(root, Vector3(span.x, y0, z + 0.03), Vector3(span.y, y1, z + 0.03 + GLASS_IN * 0.4), ModelKit.glass())
	var panes := int(f.get("panes", 4))
	for k in range(1, panes):
		var x := lerpf(span.x, span.y, float(k) / panes)
		ModelKit.box(root, Vector3(x - BAR, y0, z + 0.03), Vector3(x + BAR, y1, z + 0.045), oak, false)
	ModelKit.box(root, Vector3(span.x, lerpf(y0, y1, 0.62) - BAR, z + 0.03), Vector3(span.y, lerpf(y0, y1, 0.62) + BAR,
		z + 0.045), oak, false)
	if bool(f.get("counter", true)):
		_counter(ctx, f, span, z)
	_awning(ctx, f, span, y1 + FRAME + 0.05, z)


## The stepped counter: two steps of oak against the wall, the goods on them a row more as the building fills.
static func _counter(ctx: Dictionary, f: Dictionary, span: Vector2, z: float) -> void:
	var root: Node3D = ctx["root"]
	var wood := ModelKit.surface(BuildingSpec.WOOD.lightened(0.1), "boards", 0.15)
	var deep := float(COUNTER["deep"])
	var step := float(COUNTER["step"])
	var low := float(COUNTER["high"])
	var goods := str(f.get("goods", "loaves"))
	for tier in 2:   # (0 the front one, 1 against the wall)
		var from := z + deep * (1 - tier)
		var top := low + step * tier
		ModelKit.box(root, Vector3(span.x, 0.0 if tier == 0 else low, from), Vector3(span.y, top, from + deep), wood)
		ModelKit.box(root, Vector3(span.x - 0.02, top, from - 0.005), Vector3(span.y + 0.02, top + 0.02, from + deep + 0.012),
			_oak(ctx, 1))
		var many := maxi(3, int((span.y - span.x) / float(COUNTER["gap"])))
		for n in many:
			var at := Vector3(lerpf(span.x, span.y, (n + 0.5) / many), top + 0.02, from + deep * 0.52)
			var held := BuildingDress.FULL if tier == 1 else 1 + n % 2   # (the front fills first, every other one)
			if tier == 1 and n % 2 == 0:   # (always something on the back shelf: a bare counter reads as a shop shut)
				GoodsKit.put(root, at, goods, n + tier, COUNTER_ROOM)
				continue
			for fill in range(held, BuildingDress.FILLS):
				GoodsKit.put(BuildingDress.when(ctx, "fill", fill), at, goods, n + tier, COUNTER_ROOM)


## A striped cloth awning on iron arms: it slopes out from the wall and ends in a scalloped valance.
static func _awning(ctx: Dictionary, f: Dictionary, span: Vector2, y: float, z: float) -> void:
	var root: Node3D = ctx["root"]
	var stripe := ModelKit.paint(Color.html(str(f.get("cloth", "#c0392b"))))
	var plain := ModelKit.paint(CLOTH)
	var iron := ModelKit.paint(IRON, 0.3)
	var from := span.x - 0.09
	var to := span.y + 0.09
	var reach := float(AWNING["reach"])
	var fall := float(AWNING["fall"])
	var many := maxi(5, roundi((to - from) / float(AWNING["stripe"])))
	if many % 2 == 0:
		many += 1   # (a stripe at each end)
	var wide := (to - from) / many
	var long := Vector2(reach, fall).length()
	for k in many:
		var cloth := stripe if k % 2 == 0 else plain
		var x := from + wide * (k + 0.5)
		var strip := Node3D.new()
		root.add_child(strip)
		strip.position = Vector3(x, y, z)
		strip.rotation.x = atan2(fall, reach)
		ModelKit.box(strip, Vector3(-wide / 2.0, 0, 0), Vector3(wide / 2.0, float(AWNING["thick"]), long), cloth)
		var edge := Vector3(x, y - fall, z + reach)
		var drop := float(AWNING["valance"])
		ModelKit.box(root, edge + Vector3(-wide / 2.0, -drop * 0.55, -0.008), edge + Vector3(wide / 2.0, 0.012, 0.006), cloth)
		var lap := ModelKit.cylinder(root, Vector3.ZERO, wide / 2.0, 0.014, cloth, -1.0, 12)   # (its scallop)
		lap.rotation.x = PI / 2.0
		lap.position = edge + Vector3(0, -drop * 0.55, -0.001)
	for x: float in [from + 0.03, to - 0.03]:   # (an arm each end, from the wall out to the edge)
		TimberKit.beam(root, Vector3(x, y - fall - 0.16, z), Vector3(x, y - fall - 0.012, z + reach - 0.02), 0.013, iron)


## Wine casks lying in a cradle along the front, their heads toward you: one, two, then a third on top as it fills.
static func _cellar(ctx: Dictionary, f: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var hi: Vector3 = ctx["hi"]
	var lo: Vector3 = ctx["lo"]
	var r := CASK.x
	var mid := Vector3(lerpf(lo.x, hi.x, float(f.get("along", 0.68))), 0.0, hi.z + 0.05 + CASK.y / 2.0)
	var dark := ModelKit.paint(BuildingDress.DARK_WOOD)
	for z: float in [-0.1, 0.1]:
		ModelKit.box(root, mid + Vector3(-r * 2.15, 0, z - 0.025), mid + Vector3(r * 2.15, 0.055, z + 0.025), dark)
		for x: float in [-r * 2.1, 0.0, r * 2.1]:
			ModelKit.plain_box(root, mid + Vector3(x - 0.03, 0.05, z - 0.02), mid + Vector3(x + 0.03, 0.12,
				z + 0.02), dark, false)
	var spots: Array[Vector3] = [Vector3(-r * 1.03, r + 0.05, 0), Vector3(r * 1.03, r + 0.05, 0), Vector3(0,
		r * 2.75 + 0.05, 0)]
	for k in 3:
		for fill in range(k + 1, BuildingDress.FILLS):
			_cask(BuildingDress.when(ctx, "fill", fill), mid + spots[k])


static func _cask(root: Node3D, at: Vector3) -> void:
	var r := CASK.x
	var half := CASK.y / 2.0
	var cask := Node3D.new()
	cask.position = at
	cask.rotation.x = PI / 2.0
	root.add_child(cask)
	ModelKit.lathe(cask, [Vector2(r * 0.82, -half), Vector2(r * 0.98, -half * 0.35), Vector2(r * 0.98, half * 0.35),
		Vector2(r * 0.82, half)], ModelKit.paint(Color("#a4683a")), 12)
	ModelKit.lathe(cask, [Vector2(r * 0.8, half - 0.015), Vector2(0.0, half - 0.014)],
		ModelKit.paint(Color("#cf9a5f")), 12)
	for y: float in [-0.62, 0.62]:
		ModelKit.lathe(cask, [Vector2(r * 0.93, half * (y - 0.1)), Vector2(r * 0.95 + 0.006, half * y), Vector2(r * 0.93, half
			* (y + 0.1))], ModelKit.paint(IRON, 0.4), 12)
	ModelKit.lathe(cask, [Vector2(0.022, half - 0.02), Vector2(0.022, half + 0.03), Vector2(0.0, half + 0.03)],
		ModelKit.paint(BuildingDress.DARK_WOOD), 6)


## A market stall standing on its own by a round building: a stepped counter of goods under a striped cloth.
static func _stall(ctx: Dictionary, f: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var spot := BuildingSpec.yard_spot(f, ctx["fw"], ctx["fd"])
	var half := float(f.get("wide", STALL["wide"])) / 2.0
	var span := Vector2(spot.x - half, spot.x + half)
	var z := spot.y - float(COUNTER["deep"])
	var tall := float(STALL["tall"])
	var p := float(STALL["post"])
	var oak := _oak(ctx, 0)
	for x: float in [span.x, span.y]:
		ModelKit.box(root, Vector3(x - p, 0, z - p * 2.0), Vector3(x + p, tall, z), oak)
	ModelKit.box(root, Vector3(span.x - 0.06, tall - 0.035, z - p * 2.0), Vector3(span.y + 0.06, tall, z), oak)
	_counter(ctx, f, span, z)
	_awning(ctx, f, span, tall, z - p)


## Its trade on a board hung from an iron bracket on the front's left corner, facing along the street and out.
static func _hanging_sign(ctx: Dictionary, f: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var lo: Vector3 = ctx["lo"]
	var hi: Vector3 = ctx["hi"]
	var iron := ModelKit.paint(IRON, 0.3)
	var x := lo.x + (hi.x - lo.x) * float(f.get("along", 0.06))
	var y := float(f.get("h", hi.y - 0.16))
	var out := float(SIGN["out"])
	TimberKit.beam(root, Vector3(x, y, hi.z), Vector3(x, y, hi.z + out + 0.08), 0.013, iron)
	TimberKit.beam(root, Vector3(x, y - 0.17, hi.z), Vector3(x, y, hi.z + out * 0.62), 0.01, iron)
	BuildingDress.bead(root, Vector3(x, y, hi.z + out + 0.09), 0.018, iron)
	var w := float(SIGN["wide"])
	var h := float(SIGN["tall"])
	var t := float(SIGN["thick"])
	var mid := Vector3(x, y - 0.05 - h, hi.z + out * 0.62)
	for way: float in [-1.0, 1.0]:
		TimberKit.beam(root, mid + Vector3(0, h, way * w * 0.6), Vector3(x, y, mid.z + way * w * 0.6), 0.005, iron)
	var board := ModelKit.paint(Color.html(str(f.get("color", "#8a4a2c"))))
	var face := ModelKit.paint(CLOTH)
	ModelKit.box(root, mid - Vector3(t, h, w), mid + Vector3(t, h, w), board)
	ModelKit.box(root, mid - Vector3(-t, h * 0.82, w * 0.86), mid + Vector3(t + 0.006, h * 0.82, w * 0.86), face, false)
	_mark(root, mid + Vector3(t + 0.016, 0, 0), str(f.get("icon", "loaf")), h)


## A trade's mark in low relief on a sign facing +x.
static func _mark(root: Node3D, at: Vector3, icon: String, h: float) -> void:
	match icon:
		"grapes":
			for k in 6:
				var row := 0 if k < 3 else (1 if k < 5 else 2)
				var across := (k - 1.0) if row == 0 else ((k - 3.5) if row == 1 else 0.0)
				BuildingDress.bead(root, at + Vector3(0, h * (0.3 - row * 0.42), across * h * 0.42), h * 0.24,
					ModelKit.paint(BuildingDress.GRAPE), Vector3(0.5, 1, 1))
		"drop":
			BuildingDress.bead(root, at + Vector3(0, -h * 0.12, 0), h * 0.4, ModelKit.paint(Color("#3b9bb8")),
				Vector3(0.35, 1, 1))
			BuildingDress.bead(root, at + Vector3(0, h * 0.34, 0), h * 0.18, ModelKit.paint(Color("#3b9bb8")),
				Vector3(0.4, 1.7, 0.8))
		"wheel":
			for ring: Array in [[0.74, Color("#33363b")], [0.42, Color("#e4e8ea")], [0.16, Color("#c0392b")]]:
				var disc := ModelKit.cylinder(root, Vector3.ZERO, h * float(ring[0]), 0.008, ModelKit.paint(ring[1]), -1.0, 14)
				disc.rotation.z = -PI / 2.0
				disc.position = at + Vector3(0.006 - float(ring[0]) * 0.012, 0, 0)
		"wheat":
			for k in 5:
				BuildingDress.bead(root, at + Vector3(0, h * (k * 0.24 - 0.42), (0.16 if k % 2 == 0 else -0.16) * h), h * 0.17,
					ModelKit.paint(Color("#d9a42e")), Vector3(0.4, 1.5, 0.8))
		_:
			BuildingDress.bead(root, at, h * 0.62, ModelKit.paint(BuildingDress.BAKED), Vector3(0.35, 0.62, 1.0))
			for k in 3:
				var cut := ModelKit.box(root, Vector3(0, -h * 0.2, -0.008), Vector3(0.006, h * 0.2, 0.008),
					ModelKit.paint(CLOTH), false)
				cut.rotation.x = 0.35
				cut.position = at + Vector3(h * 0.2, 0.01, (k - 1) * h * 0.36)


## What the trade uses, standing by the door: sacks leaning on the wall, a basket of its goods.
static func _provisions(ctx: Dictionary, f: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var spot := BuildingSpec.yard_spot(f, ctx["fw"], ctx["fd"])
	var at := Vector3(spot.x, 0, spot.y)
	var burlap := BuildingDress.BURLAP
	for sack: Array in [[Vector3(0, 0, 0), 0.115, 0.0], [Vector3(0.2, 0, 0.03), 0.1, 0.08]]:
		var r: float = sack[1]
		var mat := ModelKit.paint(burlap.lightened(float(sack[2])))
		ModelKit.ball(root, at + (sack[0] as Vector3) + Vector3(0, r * 0.95, 0), r, mat, Vector3(1.0, 1.15, 0.85))
		ModelKit.cylinder(root, at + (sack[0] as Vector3) + Vector3(0, r * 1.9, 0), r * 0.42, r * 0.4, mat, r * 0.62, 10)
		ModelKit.ball(root, at + (sack[0] as Vector3) + Vector3(0, r * 2.26, 0), r * 0.52, ModelKit.paint(Color("#fbf7ec")),
			Vector3(1, 0.4, 1))


## A little round table on one foot, two stools drawn up to it, and something of the trade's on it.
static func _seating(ctx: Dictionary, f: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var spot := BuildingSpec.yard_spot(f, ctx["fw"], ctx["fd"])
	var at := Vector3(spot.x, 0, spot.y)
	var oak := ModelKit.paint(BuildingSpec.WOOD.lightened(0.12))
	var iron := ModelKit.paint(IRON, 0.3)
	ModelKit.cylinder(root, at, 0.075, 0.02, iron, 0.06, 12)
	ModelKit.cylinder(root, at + Vector3(0, 0.02, 0), 0.016, 0.26, iron, -1.0, 8)
	ModelKit.cylinder(root, at + Vector3(0, 0.28, 0), 0.15, 0.024, ModelKit.paint(CLOTH), -1.0, 18)
	for a: float in [2.5, -0.35]:
		var stool := at + Vector3(cos(a), 0, sin(a)) * 0.25
		ModelKit.cylinder(root, stool + Vector3(0, 0.16, 0), 0.068, 0.026, oak, -1.0, 12)
		for leg in 3:
			var out := Vector3(cos(leg * TAU / 3.0), 0, sin(leg * TAU / 3.0))
			TimberKit.beam(root, stool + out * 0.03 + Vector3(0, 0.165, 0), stool + out * 0.06, 0.009, oak)
	# (as a storage part it is laid as the building fills: one, two, three of its goods)
	for k in 3:
		for fill in range(k + 1, BuildingDress.FILLS):
			GoodsKit.put(BuildingDress.when(ctx, "fill", fill), at + Vector3(0, 0.304, 0) + TABLE_SPOTS[k],
				str(f.get("goods", "loaves")), k, TABLE_ROOM)


## Flagstones before the front, from the door across under the awning: flat stones of a few sizes with grass between.
static func _flags(ctx: Dictionary, f: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var lo: Vector3 = ctx["lo"]
	var hi: Vector3 = ctx["hi"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var deep := float(f.get("deep", 0.62))
	var rows := 3
	for row in rows:
		var x := lo.x + rng.randf_range(0.0, 0.08)
		var z := hi.z + 0.09 + deep * (row + 0.5) / rows
		while x < hi.x + 0.05:
			var w := rng.randf_range(0.2, 0.34)
			var half := Vector3(w / 2.0 - 0.014, FLAG_THICK, deep / rows / 2.0 - 0.014)
			if row < rows - 1 or rng.randf() < 0.72:   # (the outer edge is broken, worn into the grass)
				var stone := ModelKit.box(root, Vector3(-half.x, 0, -half.z), half,
					ModelKit.paint(FLAG.darkened(rng.randf_range(0.0, 0.14))), false)
				stone.position += Vector3(x + w / 2.0, 0.002, z + rng.randf_range(-0.012, 0.012))
				stone.rotation.y = rng.randf_range(-0.05, 0.05)
			x += w
