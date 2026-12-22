class_name CoopDress
extends RefCounted
## What makes a coop a coop (owner, 22 Dec: it looked "very plain"): a bank of straw nests with eggs in them under a
## propped lid, the hens' own door and windows over the balcony, a round window in its gable. Parts of a building's
## record as any other (BuildingDress.feature hands them on).

const NESTS := "nests"
const LOFT_FRONT := "loft_front"
const GABLE_WINDOW := "gable_window"
const PARTS: Array[String] = [NESTS, LOFT_FRONT, GABLE_WINDOW]

const NEST_OUT := 0.15        # how far the nests stand out from the wall
const NEST_TALL := 0.13       # how high they are inside
const NEST_BOARD := 0.012     # half a board's thickness
const LID_TILT := 0.42        # the lid's slope (radians)
const EGG := Vector3(0.02, 0.026, 0.02)
const EGGS: Array[Color] = [Color("#fbf3e4"), Color("#e2b98f"), Color("#bfd9d6")]   # cream, brown and blue
const STRAW := Color("#e6c25a")
const FRAME := 0.02            # how wide and how deep a frame round an opening is
const LOFT_DOOR := 0.13
const LOFT_TALL := 0.66        # the loft door's height, of the wall over the balcony
const LOFT_PANE := 0.09


static func feature(ctx: Dictionary, f: Dictionary) -> void:
	match str(f["type"]):
		NESTS:
			_nests(ctx, int(f.get("count", 3)))
		LOFT_FRONT:
			_loft_front(ctx)
		GABLE_WINDOW:
			_gable_window(ctx)


static func _roof_of(ctx: Dictionary) -> Material:
	var roof: Dictionary = (ctx["spec"] as Dictionary)["roof"]
	return ModelKit.surface(Color.html(str(roof.get("color", "#c9452f"))), str(roof.get("style", "shingles")), 0.0)


static func _trim_of(ctx: Dictionary) -> Color:
	return Color.html(str((ctx["spec"] as Dictionary).get("trim", "#f3eee2")))


## Nests along the wall you see: a floor, a board between each two, straw heaped in each with its eggs, and one lid
## of the roof's own shingles over them all.
static func _nests(ctx: Dictionary, count: int) -> void:
	var root: Node3D = ctx["root"]
	var lo: Vector3 = ctx["lo"]
	var hi: Vector3 = ctx["hi"]
	var wood := ModelKit.surface(_trim_of(ctx), "boards", 0.1)
	var straw := ModelKit.paint(STRAW)
	var z0 := lo.z + 0.02
	var z1 := hi.z - 0.02
	var y := lo.y + 0.02
	var out := hi.x + NEST_OUT
	ModelKit.box(root, Vector3(hi.x, y - 0.024, z0), Vector3(out + 0.012, y, z1), wood)
	ModelKit.box(root, Vector3(out - 0.006, y, z0), Vector3(out + 0.012, y + NEST_TALL * 0.3, z1), wood)
	var wide := (z1 - z0) / count
	for k in count + 1:
		var z := z0 + wide * k
		ModelKit.box(root, Vector3(hi.x, y, z - NEST_BOARD), Vector3(out, y + NEST_TALL, z + NEST_BOARD), wood)
	for k in count:
		var mid := Vector3(hi.x + NEST_OUT * 0.55, y + 0.02, z0 + wide * (k + 0.5))
		BuildingDress.bead(root, mid, 0.05, straw, Vector3(1.2, 0.7, wide / 0.11))
		for n in 1 + (k + 1) % 3:
			var at := mid + Vector3(0.022 - 0.016 * (n % 2), 0.042, (n - (k + 1) % 3 / 2.0) * 0.036)
			BuildingDress.bead(root, at, EGG.x, ModelKit.paint(EGGS[(k + n) % EGGS.size()]), EGG / EGG.x)
		# (a few straws hanging out over the front)
		for n in 3:
			ModelKit.box(root, Vector3(out + 0.012, y + 0.004, mid.z + (n - 1) * 0.028 - 0.004),
				Vector3(out + 0.017, y + 0.046, mid.z + (n - 1) * 0.028 + 0.004), straw, false)
	var long := (z1 - z0 + 0.05) / 2.0
	var lid := ModelKit.box(root, Vector3(-0.012, 0.0, -long), Vector3(NEST_OUT + 0.055, 0.02, long), _roof_of(ctx))
	if lid != null:
		lid.position = Vector3(hi.x, y + NEST_TALL + NEST_OUT * tan(LID_TILT) + 0.012, (z0 + z1) / 2.0)
		lid.rotation.z = -LID_TILT


## The hens' own little door out onto the balcony of the upper storey, a window each side of it.
static func _loft_front(ctx: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var lo: Vector3 = ctx.get("upper_lo", ctx["lo"])
	var hi: Vector3 = ctx.get("upper_hi", ctx["hi"])
	var mid := (lo.x + hi.x) / 2.0
	var foot := lo.y + 0.125
	var tall := (hi.y - foot) * LOFT_TALL
	var trim := ModelKit.paint(_trim_of(ctx))
	_opening(root, Vector3(mid, foot, hi.z), Vector2(LOFT_DOOR, tall), trim, ModelKit.paint(Color("#3a2618")))
	var side := (hi.x - lo.x) * 0.31
	for x: float in [mid - side, mid + side]:
		var pane := Vector2(LOFT_PANE, LOFT_PANE)
		var at := Vector3(x, foot + tall - LOFT_PANE, hi.z)
		_opening(root, at, pane, trim, ModelKit.glass())
		ModelKit.box(root, at + Vector3(-0.006, 0, FRAME), at + Vector3(0.006, LOFT_PANE, FRAME + 0.008), trim, false)
		ModelKit.box(root, at + Vector3(-pane.x / 2.0, pane.y / 2.0 - 0.006, FRAME), at + Vector3(pane.x / 2.0,
			pane.y / 2.0 + 0.006, FRAME + 0.008), trim, false)


## A framed opening of `size` in a front wall, its foot's middle at `at`, filled with `fill`.
static func _opening(root: Node3D, at: Vector3, size: Vector2, trim: Material, fill: Material) -> void:
	var half := size.x / 2.0
	ModelKit.box(root, at + Vector3(-half - FRAME, -FRAME, 0), at + Vector3(half + FRAME, size.y + FRAME, FRAME * 0.7),
		trim)
	ModelKit.box(root, at + Vector3(-half, 0, FRAME * 0.7), at + Vector3(half, size.y, FRAME), fill, false)


## A round window with a cross of bars high in the gable you see.
static func _gable_window(ctx: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var hi: Vector3 = ctx.get("upper_hi", ctx["hi"])
	var lo: Vector3 = ctx.get("upper_lo", ctx["lo"])
	var top: float = ctx.get("top", hi.y)
	var r := minf((top - hi.y) * 0.24, 0.085)
	var at := Vector3(hi.x, hi.y + (top - hi.y) * 0.34, (lo.z + hi.z) / 2.0)
	var trim := ModelKit.paint(_trim_of(ctx))
	for ring: Array in [[r + 0.02, 0.03, trim], [r, 0.036, ModelKit.glass()]]:
		var disc := ModelKit.cylinder(root, Vector3.ZERO, ring[0], ring[1], ring[2], -1.0, 12)
		disc.rotation.z = -PI / 2.0
		disc.position = at
	ModelKit.box(root, at + Vector3(0.036, -r, -0.007), at + Vector3(0.044, r, 0.007), trim, false)
	ModelKit.box(root, at + Vector3(0.036, -0.007, -r), at + Vector3(0.044, 0.007, r), trim, false)
