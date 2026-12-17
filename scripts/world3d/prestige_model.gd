class_name PrestigeModel
extends RefCounted
## The prestige decorations (owner, 27 Nov: big showpieces to save coins for; no power, only pride): a hot-air
## balloon, a clock tower and a stone castle, each built in code from ModelKit pieces like the other decorations
## (DecorModel hands them here by id). Sizes are their footprints in tiles; `c` is the middle.
##
## They are the dearest things in the Market, so they are built past a building's finish (owner, 27 Nov: "not up
## to the mark"): stonework in fine courses (a building's stones on a wall this big made a toy of it), real
## openings (a gate with its doors, lit windows, arrow slits), trim where one stone meets another, and one thing
## each that lives: the castle's banner streams, the clock's hands tell the farm's hour, the balloon rides the air.

const IDS := ["hot_air_balloon", "clock_tower", "stone_castle"]   # not-ui (catalog ids)
const STONE := Color("#cfc7b6")
const STONE_DARK := Color("#9a9283")
const CASTLE_STONE := Color("#e8cf9c")   # (warm honey stone, not grey: the castle read bland, owner 7 Dec)
const CASTLE_DARK := Color("#b39a70")
# The castle's look, set once (the 17 Dec look sheet's options set them in turn; the pick stays): its stone, its
# darker courses, how deep and how fine its joints read, its roofs, and whether its island is grass.
static var stone_col := CASTLE_STONE
static var dark_col := CASTLE_DARK
static var mortar := 0.24
static var fine := 0.5
static var roof_col := Color("#b4452f")
static var grass_island := false
const TRIM := Color("#e6dfd0")
const GOLD := Color("#d6a531")
const WOOD := Color("#8a5a32")
const DOOR := Color("#5c3a1e")
const IRON := Color("#3b3a3f")
const HOLLOW := Color("#2a2420")      # the dark of a gateway or an arrow slit
const ROOF_RED := Color("#b4452f")
const SLATE := Color("#4f7186")
const FLAG := Color("#c9443a")
const BRONZE := Color("#b98a3a")
const WICKER := Color("#b78a4c")
const ROPE := Color("#6b5a3e")
const FINE := 0.5            # the stonework's pattern size (ModelKit.surface): half a building's
const BRICK := 0.4           # and the clock tower's bricks
const WEAVE := 0.45          # and the basket's wicker
const GORES := 16            # the balloon's panels round
const GORE_ROWS := 14
const BAND := Vector2(0.44, 0.56)   # where, crown to mouth, the balloon's panels swap colours: a belt round it
# The balloon's outline, crown to mouth: [how far down (0..1), radius (of its widest)].
const ENVELOPE := [[0.0, 0.0], [0.05, 0.42], [0.12, 0.7], [0.22, 0.9], [0.34, 1.0], [0.48, 0.96], [0.62, 0.8],
	[0.76, 0.56], [0.9, 0.3], [1.0, 0.19]]
const HOUR_MARKS := 12
const NAVY := Color("#27405c")       # the clock's panel, marks and hands
# The dial as a lamp's glass: cream by day (a lamp is dim unlit), alight at night.
const DIAL_LIT := Color(1.7, 1.65, 1.52)
const CASTLE_RISE := 1.24     # how much taller the castle stands than it is built
const ISLAND := 1.86         # the castle's island, out from its middle; the moat runs from here
const MOAT := 2.4            # to here, and a stone kerb to the edge of its land
const GATE_FACE := 1.58      # how far out the gatehouse's face stands: where the drawbridge is hinged
const TOWER_SCALE := 1.3     # how much bigger the clock tower stands than it is built
const BALLOON_SCALE := 1.2   # and the balloon and its basket
const SANDBAG := Color("#b3966a")
const LEATHER := Color("#6e3f22")   # the basket's padded rim
const BASKET_HALF := 0.27    # the basket's half width
const BASKET_WALL := 0.035   # how thick its woven sides are
const PLASTER := Color("#ece5d6")
const ISLAND_GRASS := Color("#6f9a45")   # the castle's island as grass (a look option, 17 Dec)
const IVY := Color("#4f7a3a")
const SHUTTER := Color("#4f7186")   # the windows' shutters: slate blue on honey stone
const MORTAR := 0.24         # how deep the castle's joints read (the clock tower's keep the stone's own)
const TOWER_UP := 0.3        # how much taller the round towers stand than the wall's first build
const CONE := Vector2(0.48, 1.0)   # a tower's roof: its radius (past the tower: it overhangs) and its height
const WALL_GRAND := 1.32   # the raised curtain wall of the grand finish (1.0 before)

## The castle's stage (docs: claude/castle-project-design.md): 0 a ruined site, 1 the keep, 2 the curtain wall,
## 3 corner towers, 4 gate and moat, 5 roofs and banners (the decoration as it was), 6 the grand finish. Until the
## castle is a staged project every castle is drawn at STAGE_NOW, and only a scratch tool sets another.
const STAGE_NOW := 6
const TURRET_FROM := 3                     # the stage the keep's turret rises at (with the corner towers)
const CLOCK_SHAFT := [0.92, 1.75]          # the clock tower's shaft: to its string course, and to its top
const CLOCK_STONE := Color("#c8b48c")     # the clock tower's dressings: warm sandstone (its white read badly)
const CLOCK_ROOF := Color("#4a4b50")      # ..its roof: dark slate (blue was odd over red brick)
const CLOCK_BRICK := Vector2(0.2, 0.085)  # ..a brick of its shaft: long, and tall with its joint
const CLOCK_BRICK_DEEP := 0.04            # ..and how thick the skin of bricks is
const CLOCK_LANTERN := Vector2(0.34, 0.46)  # ..its lantern, finished: how wide (a radius) and how tall
const CLOCK_SPIRE := 1.15                 # ..and the spire over it
const HOARDING := Vector3(0.5, 0.12, 0.2)   # a wall's timber gallery: clear of each corner, out from the face, deep
const PENNANT := Vector3(0.34, 0.2, 0.1)    # a new tower's pennant: its pole's height, the flag's length and drop
static var stage := STAGE_NOW

static func build(id: String, root: Node3D, c: Vector3, col: Color, accent: Color) -> void:
	match id:
		"hot_air_balloon":
			_balloon(root, c, col, accent)
		"clock_tower":
			var tower := Node3D.new()   # (built to a 2x2 foot, then grown to stand on its square)
			tower.scale = Vector3.ONE * TOWER_SCALE
			tower.position = c * (1.0 - TOWER_SCALE)
			root.add_child(tower)
			_clock_tower(tower, c, col)
			if stage >= 5:
				_square(root, c)
		"stone_castle":
			var body := Node3D.new()   # (built low and wide, then drawn up: a castle should tower)
			body.scale = Vector3(1.0, CASTLE_RISE, 1.0)
			root.add_child(body)
			_castle(body, c)
			if stage >= 4:
				_moat(root, c)


## A box on one of a square's four sides: `x0`..`x1` along the side, `z0`..`z1` out from the middle `c`, the
## whole turned a quarter turn `side` times (0 faces +z).
static func _side_box(root: Node3D, c: Vector3, side: int, x: Vector2, z: Vector2, y: Vector2,
		mat: Material) -> MeshInstance3D:
	var turn := Basis(Vector3.UP, PI / 2.0 * side)
	var a := turn * Vector3(x.x, 0, z.x)
	var b := turn * Vector3(x.y, 0, z.y)
	return ModelKit.box(root, c + Vector3(minf(a.x, b.x), y.x, minf(a.z, b.z)),
		c + Vector3(maxf(a.x, b.x), y.y, maxf(a.z, b.z)), mat)


## A disc standing on one of the four sides, facing out: its middle `at` (x along the side, y up, z out).
static func _side_disc(root: Node3D, c: Vector3, side: int, at: Vector3, r: float, deep: float, mat: Material,
		sides := 20) -> MeshInstance3D:
	var turn := Basis(Vector3.UP, PI / 2.0 * side)
	var disc := ModelKit.cylinder(root, Vector3.ZERO, r, deep, mat, -1.0, sides)
	disc.position = c + turn * Vector3(at.x, 0, at.z) + Vector3(0, at.y, 0)
	disc.basis = turn * Basis(Vector3.RIGHT, PI / 2.0)
	return disc


## An arched opening on a side: a surround of `frame`, its filling of `fill` (a door, the dark of a gateway,
## glass), `half` wide each way, from `y0` up to where the arch springs at `y1`, on the wall face at `z`.
static func _arch(root: Node3D, c: Vector3, side: int, x: float, half: float, y: Vector2, z: float, frame: Material,
		fill: Material) -> void:
	var edge := half * 0.28
	_side_box(root, c, side, Vector2(x - half - edge, x + half + edge), Vector2(z, z + 0.02), Vector2(y.x, y.y), frame)
	_side_disc(root, c, side, Vector3(x, y.y, z + 0.01), half + edge, 0.02, frame, 16)
	_side_box(root, c, side, Vector2(x - half, x + half), Vector2(z + 0.02, z + 0.032), Vector2(y.x, y.y), fill)
	_side_disc(root, c, side, Vector3(x, y.y, z + 0.026), half, 0.012, fill, 16)


## Merlons along the top of a square's four sides (`half` out from `c`, at height `y`), `n` to a side.
static func _battlements(root: Node3D, c: Vector3, half: float, y: float, n: int, mat: Material) -> void:
	var step := 2.0 * half / n
	for side in 4:
		for k in n:
			var x := -half + (k + 0.5) * step
			_side_box(root, c, side, Vector2(x - step * 0.3, x + step * 0.3), Vector2(half - 0.09, half + 0.025),
				Vector2(y, y + 0.13), mat)


## Blocks standing in a ring of radius `r` round `c` at height `y`: a round tower's merlons.
static func _ring(root: Node3D, c: Vector3, y: float, r: float, n: int, size: Vector3, mat: Material) -> void:
	for k in n:
		var a := TAU * k / n
		var block := ModelKit.box(root, -size / 2.0, size / 2.0, mat)
		block.position = c + Vector3(cos(a) * r, y + size.y / 2.0, sin(a) * r)
		block.rotation.y = PI / 2.0 - a


## A pole with a pennant at its top; `streams` lets the pennant move in the wind (one draw more).
static func _flag(root: Node3D, foot: Vector3, tall: float, size: Vector2, streams := false) -> void:
	ModelKit.cylinder(root, foot, 0.012, tall, ModelKit.paint(WOOD), -1.0, 5)
	ModelKit.ball(root, foot + Vector3(0, tall, 0), 0.025, ModelKit.gold(GOLD))
	var top := foot + Vector3(0, tall - size.y - 0.02, 0)
	if not streams:
		ModelKit.box(root, top + Vector3(0.012, 0, -0.004), top + Vector3(size.x, size.y, 0.004), ModelKit.paint(FLAG))
		return
	var cloth := Node3D.new()
	ModelKit.box(cloth, Vector3(-0.004, 0, 0.0), Vector3(0.004, size.y, -size.x), ModelKit.paint(FLAG))
	ModelKit.box(cloth, Vector3(-0.005, size.y * 0.4, -size.x * 0.15), Vector3(0.005, size.y * 0.6, -size.x * 0.85),
		ModelKit.gold(GOLD))
	DecorMotion.orbit(root, top, cloth, DecorMotion.FLUTTER)


## A stone castle round a courtyard: a curtain wall with a wall-walk and merlons, four round corner towers under
## red cones, a gatehouse with its doors, iron bands and a ramp, banners on the walls, and a tall keep at the back
## with lit windows and a turret flying the castle's banner. Gold lines run along its walls' top and round its towers.
static func _castle(root: Node3D, c: Vector3) -> void:
	var stone := ModelKit.surface(stone_col, "stone", mortar, fine)
	var dark := ModelKit.surface(dark_col, "stone", mortar, fine)
	var roof := ModelKit.surface(roof_col, "shingles", 0.1)
	var hollow := ModelKit.paint(HOLLOW)
	var wall := 1.38
	var wh := WALL_GRAND if stage >= 6 else 1.0   # (at its grandest the walls are raised, as a castle's were)
	ModelKit.box(root, c + Vector3(-1.86, 0, -1.86), c + Vector3(1.86, 0.1, 1.86),
		ModelKit.paint(ISLAND_GRASS) if grass_island else dark)
	if stage <= 3:   # the builders' camp: a tent and the next stage's materials stacked by it
		_camp(root, c + Vector3(1.25, 0.1, 1.55))
	if stage == 0:
		_ruin(root, c, wall, stone, dark)
		return
	ModelKit.box(root, c + Vector3(-wall, 0.1, -wall), c + Vector3(wall, 0.14, wall), dark)   # the courtyard
	_keep(root, c + Vector3(-0.42, 0, -0.42), stone, dark)
	if stage == 1:
		_palisade(root, c, wall)
		_scaffold(root, c + Vector3(-0.42, 0, -0.42), 0.72, 2.1)
		return
	for side in 4:
		_side_box(root, c, side, Vector2(-wall, wall), Vector2(wall - 0.26, wall), Vector2(0.1, wh), stone)
		_side_box(root, c, side, Vector2(-wall, wall), Vector2(wall - 0.02, wall + 0.03), Vector2(0.1, 0.2), dark)
		_side_box(root, c, side, Vector2(-wall, wall), Vector2(wall - 0.29, wall + 0.03), Vector2(wh, wh + 0.05), dark)
		if stage >= 5:   # a gold line along the wall's top course, on its face (owner's pick A, 5 Dec)
			_side_box(root, c, side, Vector2(-wall, wall), Vector2(wall + 0.03, wall + 0.045),
				Vector2(wh - 0.01, wh + 0.05), ModelKit.gold(GOLD))
		for x: float in [-0.85, 0.85]:   # a banner each side of the middle, and a slit beside it
			_side_box(root, c, side, Vector2(x * 0.45 - 0.02, x * 0.45 + 0.02), Vector2(wall, wall + 0.01),
				Vector2(0.5, 0.82), hollow)
			if stage < 5:
				continue
			var low := 0.22 if stage >= 6 else 0.42   # (at its grandest the banners hang longer, a gold crest on each)
			_side_box(root, c, side, Vector2(x - 0.11, x + 0.11), Vector2(wall, wall + 0.012), Vector2(low, wh - 0.08),
				ModelKit.paint(FLAG))
			if stage >= 6:
				_side_disc(root, c, side, Vector3(x, 0.8, wall + 0.016), 0.06, 0.01, ModelKit.gold(GOLD), 6)
			_side_box(root, c, side, Vector2(x - 0.11, x + 0.11), Vector2(wall, wall + 0.014), Vector2(low, low + 0.08),
				ModelKit.gold(GOLD))
		if stage >= 6:   # corbels under the raised parapet: its shadow line
			for i in 13:
				var at := -wall + 0.2 + i * (2.0 * wall - 0.4) / 12.0
				_side_box(root, c, side, Vector2(at - 0.035, at + 0.035), Vector2(wall, wall + 0.06),
					Vector2(wh - 0.1, wh - 0.01), dark)
	_battlements(root, c, wall, wh + 0.05, 9, stone)
	if stage <= 3:   # the wall is new: a timber gallery hangs from its top (hoarding), until the gate and moat guard it
		_hoarding(root, c, wall, wh)
	if stage == 2:
		_scaffold(root, c + Vector3(wall, 0, wall), 0.5, 1.3)   # (where the first tower will rise)
		_wall_gate(root, c, wall, dark)
		return
	var up := TOWER_UP
	for k in 4:   # round corner towers, taller than the wall, under tall red cones that overhang them
		var at := c + Vector3(wall if k % 2 == 0 else -wall, 0, wall if k < 2 else -wall)
		ModelKit.cylinder(root, at + Vector3(0, 0.1, 0), 0.44, 0.22, dark, 0.38, 16)
		ModelKit.cylinder(root, at + Vector3(0, 0.32, 0), 0.38, 1.2 + up, stone, -1.0, 16)
		ModelKit.cylinder(root, at + Vector3(0, 1.52 + up, 0), 0.38, 0.1, ModelKit.gold(GOLD) if stage >= 5 else dark,
			0.46, 16)
		ModelKit.cylinder(root, at + Vector3(0, 1.62 + up, 0), 0.46, 0.1, stone, -1.0, 16)
		var outward := Vector3(signf(at.x - c.x), 0, signf(at.z - c.z))
		var top := 1.72 + up
		_corbels(root, at, 1.62 + up, 0.42, 14, dark)   # (a shadow line under the parapet: the storeys read)
		if stage < 5:   # no roofs yet: the towers stand open-topped behind their merlons
			_ring(root, at, top, 0.42, 8, Vector3(0.15, 0.1, 0.08), stone)
			_flag(root, at + Vector3(0, top, 0), PENNANT.x, Vector2(PENNANT.y, PENNANT.z))   # (a pennant on each new tower)
			var slit := ModelKit.box(root, Vector3(-0.022, 0, -0.01), Vector3(0.022, 0.3, 0.01), hollow)
			slit.position = at + Vector3(outward.x, 0, 0) * 0.375 + Vector3(0, 0.72, 0)
			slit.rotation.y = PI / 2.0
			continue
		if stage >= 6:   # a second storey of its own: a plastered drum set back behind the merlons, the back towers taller
			_ring(root, at, top, 0.42, 8, Vector3(0.15, 0.1, 0.08), stone)
			var storey := 0.7 + (0.28 if at.z < c.z else 0.0)
			var plaster := ModelKit.surface(PLASTER, "plaster", 0.12)
			ModelKit.cylinder(root, at + Vector3(0, top, 0), 0.29, storey, plaster, -1.0, 16)
			ModelKit.cylinder(root, at + Vector3(0, top, 0), 0.31, 0.08, dark, 0.29, 16)
			for out: Vector3 in [Vector3(outward.x, 0, 0), Vector3(0, 0, outward.z)]:
				_window(root, at, _side_of(out), 0.0, 0.08, Vector2(top + storey * 0.3, top + storey * 0.62), 0.29, false)
			_corbels(root, at, top + storey, 0.31, 12, dark)
			ModelKit.cylinder(root, at + Vector3(0, top + storey, 0), 0.34, 0.07, ModelKit.gold(GOLD), -1.0, 16)
			top += storey + 0.07
		ModelKit.cylinder(root, at + Vector3(0, top, 0), CONE.x * (0.82 if stage >= 6 else 1.0), CONE.y, roof, 0.0, 16)
		if stage >= 6:   # gilded eaves
			ModelKit.cylinder(root, at + Vector3(0, top - 0.01, 0), CONE.x * 0.84, 0.05, ModelKit.gold(GOLD),
				CONE.x * 0.78, 16)
		_flag(root, at + Vector3(0, top + CONE.y - 0.04, 0), 0.38, Vector2(0.3, 0.14), true)
		for out: Vector3 in [Vector3(outward.x, 0, 0), Vector3(0, 0, outward.z)]:
			var slit := ModelKit.box(root, Vector3(-0.022, 0, -0.01), Vector3(0.022, 0.3, 0.01), hollow)
			slit.position = at + out * 0.375 + Vector3(0, 0.72, 0)
			slit.rotation.y = 0.0 if absf(out.z) > 0.5 else PI / 2.0
			_window(root, at, _side_of(out), 0.0, 0.07, Vector2(1.1 + up * 0.5, 1.34 + up * 0.5), 0.375, true)
		_ivy(root, at + outward * 0.3, outward)
	if stage == 3:
		_scaffold(root, c + Vector3(0, 0, wall + 0.12), 0.55, 1.5)   # (the gatehouse to come)
		_wall_gate(root, c, wall, dark)
		return
	_gatehouse(root, c, wall, stone, dark)


## A ring of `n` stone corbels hanging under height `y` at radius `r` round `at`: the deep shadow line under a
## parapet or a storey that tells one storey from the next (machicolations).
static func _corbels(root: Node3D, at: Vector3, y: float, r: float, n: int, mat: Material) -> void:
	_ring(root, at, y - 0.09, r, n, Vector3(0.07, 0.09, 0.08), mat)


## Which side (`_side_box`'s quarter turns) faces `out`: 0 is +z, 1 +x, 2 -z, 3 -x.
static func _side_of(out: Vector3) -> int:
	if absf(out.x) > absf(out.z):
		return 1 if out.x > 0.0 else 3
	return 0 if out.z > 0.0 else 2


## A window with some depth to it: the arched opening (`_arch`) in a trim surround, a stone sill standing out under
## it, a keystone over it, a cross of glazing bars, and blue shutters folded back each side (`shutters`). Its glass
## glows warm at night. (The windows read flat, owner 7 Dec: a sill, a keystone and shutters give them their depth.)
static func _window(root: Node3D, c: Vector3, side: int, x: float, half: float, y: Vector2, z: float,
		shutters := true) -> void:
	var trim := ModelKit.paint(TRIM)
	var edge := half * 0.28
	_arch(root, c, side, x, half, y, z, trim, ModelKit.glass())
	_side_box(root, c, side, Vector2(x - half - edge * 1.8, x + half + edge * 1.8), Vector2(z, z + 0.06),
		Vector2(y.x - 0.035, y.x), trim)
	_side_box(root, c, side, Vector2(x - 0.024, x + 0.024), Vector2(z, z + 0.045),
		Vector2(y.y + half + edge - 0.03, y.y + half + edge + 0.035), trim)
	_side_box(root, c, side, Vector2(x - 0.007, x + 0.007), Vector2(z + 0.03, z + 0.04), Vector2(y.x, y.y + half * 0.9),
		trim)
	var bar := lerpf(y.x, y.y, 0.62)
	_side_box(root, c, side, Vector2(x - half, x + half), Vector2(z + 0.03, z + 0.04), Vector2(bar - 0.007, bar + 0.007),
		trim)
	if shutters:
		var leaf := ModelKit.surface(SHUTTER, "planks", 0.15)
		for way: float in [-1.0, 1.0]:
			var x0 := x + way * (half + edge + 0.012)
			_side_box(root, c, side, Vector2(minf(x0, x0 + way * half * 0.95), maxf(x0, x0 + way * half * 0.95)),
				Vector2(z, z + 0.018), Vector2(y.x, y.y + half * 0.55), leaf)


## Ivy climbing a tower's foot on its outer side `out`: a few soft green clumps, the biggest at the ground.
static func _ivy(root: Node3D, foot: Vector3, out: Vector3) -> void:
	var leaf := ModelKit.paint(IVY, 0.0, 0.2)
	var side := Vector3(-out.z, 0, out.x).normalized() * 0.18
	for k in 3:
		var at := foot + out.normalized() * 0.12 + side * (k - 1) + Vector3(0, 0.18 + 0.22 * (1 - absi(k - 1)), 0)
		ModelKit.ball(root, at, 0.17 - 0.03 * absi(k - 1), leaf, Vector3(1.0, 1.4, 0.7))


## The castle's gate, on its +z side: a tower over an open arched gateway, its portcullis drawn up, a crest over
## the arch and a torch each side (its light on the ground at night). The drawbridge is the moat's (`_moat`).
static func _gatehouse(root: Node3D, c: Vector3, wall: float, stone: Material, dark: Material) -> void:
	var trim := ModelKit.paint(TRIM)
	var iron := ModelKit.paint(IRON)
	var lift := WALL_GRAND - 1.0 if stage >= 6 else 0.0
	if stage >= 6:   # a barbican: two round towers stand forward each side of the gate, as a castle grew its gateway
		for x: float in [-0.62, 0.62]:
			var at := c + Vector3(x, 0, GATE_FACE - 0.12)
			ModelKit.cylinder(root, at + Vector3(0, 0.1, 0), 0.3, 0.16, dark, 0.26, 14)
			ModelKit.cylinder(root, at + Vector3(0, 0.26, 0), 0.26, 1.5, stone, -1.0, 14)
			_corbels(root, at, 1.76, 0.29, 10, dark)
			ModelKit.cylinder(root, at + Vector3(0, 1.76, 0), 0.31, 0.08, stone, -1.0, 14)
			_ring(root, at, 1.84, 0.28, 7, Vector3(0.12, 0.1, 0.07), stone)
			ModelKit.cylinder(root, at + Vector3(0, 1.83, 0), 0.32, 0.05, ModelKit.gold(GOLD), 0.3, 14)
			ModelKit.cylinder(root, at + Vector3(0, 1.86, 0), 0.31, 0.72, ModelKit.surface(roof_col, "shingles", 0.1),
				0.0, 14)
			_flag(root, at + Vector3(0, 2.54, 0), 0.3, Vector2(0.22, 0.11), true)
			_window(root, at, 0, 0.0, 0.06, Vector2(1.2, 1.4), 0.26, false)
	_side_box(root, c, 0, Vector2(-0.46, 0.46), Vector2(wall - 0.34, GATE_FACE), Vector2(0.1, 1.42 + lift),
		stone)
	_side_box(root, c, 0, Vector2(-0.5, 0.5), Vector2(wall - 0.38, GATE_FACE + 0.04),
		Vector2(1.42 + lift, 1.48 + lift), trim)
	_side_box(root, c, 0, Vector2(-0.5, 0.5), Vector2(GATE_FACE + 0.04, GATE_FACE + 0.055),
		Vector2(1.41 + lift, 1.48 + lift), ModelKit.gold(GOLD))
	var top := c + Vector3(0, 0, wall - 0.07)
	_battlements(root, top, 0.46, 1.48 + lift, 3, stone)
	var face := GATE_FACE
	_arch(root, c, 0, 0.0, 0.24, Vector2(0.1, 0.66), face, ModelKit.gold(GOLD) if stage >= 6 else dark,
		ModelKit.paint(HOLLOW))   # (at its grandest the gateway is framed in gold)
	_side_box(root, c, 0, Vector2(-0.24, 0.24), Vector2(face + 0.03, face + 0.045), Vector2(0.6, 0.66), iron)
	for k in 6:   # the portcullis, drawn up: its teeth show under the arch
		var x := -0.2 + 0.08 * k
		_side_box(root, c, 0, Vector2(x - 0.012, x + 0.012), Vector2(face + 0.03, face + 0.045), Vector2(0.5, 0.74), iron)
	var crest := 1.5 if stage >= 6 else 1.0
	_side_disc(root, c, 0, Vector3(0, 1.16, face + 0.012), 0.12 * crest, 0.024, ModelKit.gold(GOLD), 6)
	_side_disc(root, c, 0, Vector3(0, 1.16, face + 0.02), 0.075 * crest, 0.024, ModelKit.paint(FLAG), 6)
	if stage >= 6:   # a gold crown over the crest
		for x: float in [-0.08, 0.0, 0.08]:
			_side_box(root, c, 0, Vector2(x - 0.025, x + 0.025), Vector2(face + 0.01, face + 0.04),
				Vector2(1.34, 1.42 + (0.04 if x == 0.0 else 0.0)), ModelKit.gold(GOLD))
	var pools := []
	for x: float in [-0.36, 0.36]:
		var foot := c + Vector3(x, 0.62, face + 0.03)
		DecorModel.rod(root, foot, foot + Vector3(0, 0.16, 0.05), 0.014, iron, 0.022, 5)
		DecorMotion.flame(root, foot + Vector3(0, 0.16, 0.05), 0.03, 0.12, Color("#ff8a2a"), Color("#ffe08a"))
		pools.append([c + Vector3(x, 0, face + 0.45), Vector2(1.3, 1.3)])
	ModelKit.glow_pools(root, pools, true)   # (torches: a fire's wavering light)


## The water round the castle's island, a stone kerb outside it, the drawbridge let down across it from the gate
## on its chains, and a duck paddling in it.
static func _moat(root: Node3D, c: Vector3) -> void:
	var dark := ModelKit.surface(dark_col, "stone", mortar, fine)
	var iron := ModelKit.paint(IRON)
	for side in 4:
		var along := MOAT if side % 2 == 0 else ISLAND   # (two sides run the whole way, two fit between them)
		_side_box(root, c, side, Vector2(-along, along), Vector2(ISLAND, MOAT), Vector2(0.0, 0.04), ModelKit.water()) \
			.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_side_box(root, c, side, Vector2(-MOAT - 0.09, MOAT + 0.09), Vector2(MOAT, MOAT + 0.09), Vector2(0.0, 0.08), dark)
	var deck := 0.1 * CASTLE_RISE
	ModelKit.box(root, c + Vector3(-0.3, deck, GATE_FACE), c + Vector3(0.3, deck + 0.04, MOAT + 0.09),
		ModelKit.surface(WOOD, "planks", 0.2))
	var rail := ModelKit.gold(GOLD) if stage >= 6 else ModelKit.paint(DOOR)
	for x: float in [-0.3, 0.3]:
		ModelKit.box(root, c + Vector3(x - 0.025, deck, GATE_FACE), c + Vector3(x + 0.025, deck + 0.075, MOAT + 0.09), rail)
		_chain(root, c + Vector3(x * 0.9, 1.3, GATE_FACE + 0.03), c + Vector3(x, deck + 0.08, MOAT - 0.05), iron)
	if stage >= 6:   # a red carpet down the bridge and a lantern each side of its foot
		ModelKit.box(root, c + Vector3(-0.17, deck + 0.04, GATE_FACE), c + Vector3(0.17, deck + 0.047, MOAT + 0.09),
			ModelKit.paint(FLAG))
		var pools := []
		for x: float in [-0.48, 0.48]:
			var foot := c + Vector3(x, 0.0, MOAT + 0.28)
			ModelKit.cylinder(root, foot, 0.05, 0.08, dark, 0.035, 8)
			ModelKit.cylinder(root, foot + Vector3(0, 0.08, 0), 0.018, 0.5, iron, -1.0, 6)
			ModelKit.cylinder(root, foot + Vector3(0, 0.58, 0), 0.05, 0.04, ModelKit.gold(GOLD), -1.0, 8)
			DecorMotion.flame(root, foot + Vector3(0, 0.63, 0), 0.03, 0.1, Color("#ff8a2a"), Color("#ffe08a"))
			ModelKit.cylinder(root, foot + Vector3(0, 0.72, 0), 0.06, 0.06, ModelKit.gold(GOLD), 0.0, 8)
			pools.append([foot, Vector2(1.1, 1.1)])
		ModelKit.glow_pools(root, pools, true)
	DecorMotion.orbit(root, c + Vector3(-(ISLAND + MOAT) / 2.0, 0.045, 0.7), DecorMotion.duck(Color("#f4f1ea")),
		DecorMotion.PADDLING)


## A drawbridge's chain from the wall at `a` down to the bridge at `b`: an iron plate where it is fixed, its links
## (beads along a thin core), and a shackle ring where it holds the bridge.
static func _chain(root: Node3D, a: Vector3, b: Vector3, iron: Material) -> void:
	DecorModel.rod(root, a, b, 0.006, iron, -1.0, 4)
	ModelKit.box(root, a + Vector3(-0.04, -0.05, -0.012), a + Vector3(0.04, 0.05, 0.004), iron)
	for k in 9:
		ModelKit.ball(root, a.lerp(b, (k + 0.5) / 9.0), 0.017, iron, Vector3(1.0, 1.5, 1.0))
	var ring := ModelKit.cylinder(root, Vector3.ZERO, 0.035, 0.014, iron, -1.0, 8)
	ring.position = b
	ring.rotation.x = PI / 2.0
	ModelKit.box(root, b + Vector3(-0.035, -0.035, -0.05), b + Vector3(0.035, 0.0, 0.05), iron)


## Stage 0: what is left of an old castle: broken courses of the walls, the keep's footing, fallen stones, and
## scaffolding where the builders have begun.
static func _ruin(root: Node3D, c: Vector3, wall: float, stone: Material, dark: Material) -> void:
	var heights := [0.42, 0.18, 0.6, 0.3, 0.12, 0.5, 0.26, 0.38]
	for side in 4:
		for k in 4:
			var x0 := -wall + k * wall * 0.5
			var h: float = heights[(side * 4 + k) % heights.size()]
			if h > 0.15:
				_side_box(root, c, side, Vector2(x0 + 0.04, x0 + wall * 0.5 - 0.04), Vector2(wall - 0.26, wall),
					Vector2(0.1, 0.1 + h), stone)
	var keep := c + Vector3(-0.42, 0, -0.42)
	ModelKit.box(root, keep + Vector3(-0.69, 0.1, -0.69), keep + Vector3(0.69, 0.34, 0.69), dark)
	for k in 7:   # fallen stones
		var a := TAU * k / 7.0 + 0.4
		ModelKit.box(root, c + Vector3(cos(a) * 0.9 - 0.08, 0.1, sin(a) * 0.9 - 0.06),
			c + Vector3(cos(a) * 0.9 + 0.08, 0.2, sin(a) * 0.9 + 0.06), stone)
	_scaffold(root, keep, 0.72, 0.9)


## A timber fence round the site (stage 1, before the stone wall): stakes with sharpened tops on a rail.
static func _palisade(root: Node3D, c: Vector3, wall: float) -> void:
	var wood := ModelKit.surface(WOOD, "planks", 0.2)
	for side in 4:
		_side_box(root, c, side, Vector2(-wall, wall), Vector2(wall - 0.06, wall), Vector2(0.1, 0.62), wood)
		for k in 12:
			var x := -wall + (k + 0.5) * 2.0 * wall / 12.0
			var turn := Basis(Vector3.UP, PI / 2.0 * side)
			ModelKit.cylinder(root, c + turn * Vector3(x, 0, wall - 0.03) + Vector3(0, 0.62, 0), 0.06, 0.14, wood, 0.0, 4)
	_wall_gate(root, c, wall, ModelKit.paint(DOOR))


## A timber gallery hung from the top of each wall's outer face (stages 2-3): a plank front on brackets under a
## plank roof, set between the corners so the towers rise clear of it.
static func _hoarding(root: Node3D, c: Vector3, wall: float, top: float) -> void:
	var planks := ModelKit.surface(WOOD, "planks", 0.2)
	var run := wall - HOARDING.x
	for side in 4:
		_side_box(root, c, side, Vector2(-run, run), Vector2(wall + 0.02, wall + HOARDING.y),
			Vector2(top - HOARDING.z, top + 0.02), planks)
		_side_box(root, c, side, Vector2(-run - 0.03, run + 0.03), Vector2(wall - 0.02, wall + HOARDING.y + 0.03),
			Vector2(top + 0.16, top + 0.19), planks)
		for k in 6:
			var x := -run + k * 2.0 * run / 5.0
			_side_box(root, c, side, Vector2(x - 0.02, x + 0.02), Vector2(wall, wall + HOARDING.y),
				Vector2(top - HOARDING.z - 0.1, top - HOARDING.z), ModelKit.paint(WOOD))
			_side_box(root, c, side, Vector2(x - 0.015, x + 0.015), Vector2(wall + HOARDING.y - 0.03, wall + HOARDING.y),
				Vector2(top + 0.02, top + 0.16), ModelKit.paint(WOOD))


## A plain gate in the wall's front (before the gatehouse): an arch with its two plank doors.
static func _wall_gate(root: Node3D, c: Vector3, wall: float, frame: Material) -> void:
	_arch(root, c, 0, 0.0, 0.22, Vector2(0.1, 0.5), wall, frame, ModelKit.surface(DOOR, "planks", 0.2))


## Scaffolding round a block `half` out from `foot`, `tall` high: a pole at each corner and two decks of planks.
static func _scaffold(root: Node3D, foot: Vector3, half: float, tall: float) -> void:
	var wood := ModelKit.paint(WOOD)
	var planks := ModelKit.surface(WOOD, "planks", 0.2)
	for k in 4:
		var at := foot + Vector3(half if k % 2 == 0 else -half, 0.1, half if k < 2 else -half)
		ModelKit.cylinder(root, at, 0.022, tall, wood, -1.0, 5)
	for y: float in [tall * 0.45, tall * 0.9]:
		for side in 4:
			_side_box(root, foot, side, Vector2(-half, half), Vector2(half - 0.1, half + 0.02), Vector2(y, y + 0.025),
				planks)


## The builders' camp: a canvas tent on its pole, and the three castle materials stacked by it (cut stone, oak
## beams, a rolled royal banner).
static func _camp(root: Node3D, at: Vector3) -> void:
	var canvas := ModelKit.paint(Color("#e9dcc0"))
	var tent := ModelKit.cylinder(root, at, 0.26, 0.36, canvas, 0.0, 4)
	tent.rotation.y = PI / 4.0
	ModelKit.cylinder(root, at, 0.012, 0.44, ModelKit.paint(WOOD), -1.0, 4)
	var pile := at + Vector3(-0.55, 0, 0.05)
	var stone := ModelKit.surface(stone_col, "stone", mortar, fine)
	for k in 3:
		ModelKit.box(root, pile + Vector3(k * 0.1 - 0.15, 0, -0.06), pile + Vector3(k * 0.1 - 0.06, 0.08, 0.06), stone)
	ModelKit.box(root, pile + Vector3(-0.16, 0.08, -0.05), pile + Vector3(0.14, 0.12, -0.01), ModelKit.paint(WOOD))
	ModelKit.box(root, pile + Vector3(-0.16, 0.08, 0.01), pile + Vector3(0.14, 0.12, 0.05), ModelKit.paint(WOOD))
	var roll := ModelKit.cylinder(root, Vector3.ZERO, 0.035, 0.26, ModelKit.paint(FLAG), -1.0, 8)
	roll.position = pile + Vector3(0.22, 0.035, 0.0)
	roll.rotation.z = PI / 2.0


## The paved square the clock tower stands on: flagstones, a step up to the door, and a stone post with a gold
## ball at each corner.
static func _square(root: Node3D, c: Vector3) -> void:
	var half := 1.36
	ModelKit.box(root, c + Vector3(-half, 0, -half), c + Vector3(half, 0.05, half),
		ModelKit.surface(PLASTER, "stone", 0.2, FINE))
	for k in 4:
		var inset := half - 0.12
		var at := c + Vector3(inset if k % 2 == 0 else -inset, 0.05, inset if k < 2 else -inset)
		ModelKit.cylinder(root, at, 0.07, 0.3, ModelKit.surface(STONE, "stone", 0.35, FINE), 0.055, 8)
		ModelKit.ball(root, at + Vector3(0, 0.34, 0), 0.055, ModelKit.gold(GOLD))


## The castle's keep, its middle at `c`: a tall square tower with a string course, lit windows on every side, its
## own merlons, and a round turret under a slate cone that flies the banner.
static func _keep(root: Node3D, c: Vector3, stone: Material, dark: Material) -> void:
	var trim := ModelKit.paint(TRIM)
	var band: Material = ModelKit.gold(GOLD) if stage >= 5 else dark   # (the castle's gold lines: owner's pick A, 5 Dec)
	var half := 0.64
	ModelKit.box(root, c + Vector3(-half - 0.05, 0.1, -half - 0.05), c + Vector3(half + 0.05, 0.3, half + 0.05), dark)
	ModelKit.box(root, c + Vector3(-half, 0.3, -half), c + Vector3(half, 2.0, half), stone)
	ModelKit.box(root, c + Vector3(-half - 0.03, 1.22, -half - 0.03), c + Vector3(half + 0.03, 1.28, half + 0.03), band)
	ModelKit.box(root, c + Vector3(-half - 0.04, 2.0, -half - 0.04), c + Vector3(half + 0.04, 2.06, half + 0.04), band)
	_battlements(root, c, half + 0.02, 2.06, 5, stone)
	for side in 4:
		for x: float in [-0.3, 0.3]:
			_window(root, c, side, x, 0.09, Vector2(1.45, 1.7), half, stage >= 5)
		_side_box(root, c, side, Vector2(-0.02, 0.02), Vector2(half, half + 0.01), Vector2(0.62, 0.98),
			ModelKit.paint(HOLLOW))
	_arch(root, c, 0, 0.0, 0.14, Vector2(0.14, 0.5), half, dark, ModelKit.surface(DOOR, "planks", 0.2))
	var base := 2.06
	if stage >= 6:   # a storey more: a plastered hall set back behind the merlons, stone corners, corbels under its eaves,
		# windows each side, and a little turret on each corner (bartizans): stacked, each storey its own
		var upper := 0.5
		var plaster := ModelKit.surface(PLASTER, "plaster", 0.12)
		ModelKit.box(root, c + Vector3(-upper, base, -upper), c + Vector3(upper, base + 0.8, upper), plaster)
		for k in 4:
			var corner := Vector3(upper - 0.07 if k % 2 == 0 else -upper + 0.07, 0, upper - 0.07 if k < 2 else -upper + 0.07)
			ModelKit.box(root, c + corner + Vector3(-0.08, base, -0.08), c + corner + Vector3(0.08, base + 0.8, 0.08), stone)
		for side in 4:
			_window(root, c, side, 0.0, 0.11, Vector2(base + 0.2, base + 0.5), upper)
			for i in 5:
				var at := -upper + 0.1 + i * 0.2
				_side_box(root, c, side, Vector2(at - 0.035, at + 0.035), Vector2(upper, upper + 0.07),
					Vector2(base + 0.72, base + 0.8), dark)
		ModelKit.box(root, c + Vector3(-upper - 0.07, base + 0.8, -upper - 0.07),
			c + Vector3(upper + 0.07, base + 0.86, upper + 0.07), band)
		_battlements(root, c, upper + 0.05, base + 0.86, 4, stone)
		for k in 4:   # a bartizan on each corner: a little round turret under a red cone with a gold tip
			var corner := c + Vector3(upper + 0.02 if k % 2 == 0 else -upper - 0.02, base + 0.5,
				upper + 0.02 if k < 2 else -upper - 0.02)
			ModelKit.cylinder(root, corner + Vector3(0, -0.12, 0), 0.04, 0.12, dark, 0.11, 8)
			ModelKit.cylinder(root, corner, 0.11, 0.42, stone, -1.0, 10)
			ModelKit.cylinder(root, corner + Vector3(0, 0.42, 0), 0.14, 0.36, ModelKit.surface(roof_col, "shingles", 0.1),
				0.0, 10)
			ModelKit.ball(root, corner + Vector3(0, 0.8, 0), 0.025, ModelKit.gold(GOLD))
		base += 0.86
	if stage < TURRET_FROM:   # the keep alone, its turret still to come: a banner pole on its roof
		_flag(root, c + Vector3(0, base, 0), 0.5, Vector2(0.3, 0.16), stage >= 2)
		return
	ModelKit.cylinder(root, c + Vector3(0, base, 0), 0.34, 0.56, stone, -1.0, 16)
	ModelKit.cylinder(root, c + Vector3(0, base + 0.56, 0), 0.34, 0.08, dark, 0.41, 16)
	_ring(root, c, base + 0.64, 0.37, 8, Vector3(0.15, 0.1, 0.08), stone)
	if stage < 5:   # no roof yet: a plain banner pole on the turret
		_flag(root, c + Vector3(0, base + 0.72, 0), 0.5, Vector2(0.3, 0.16), stage >= 2)
		return
	ModelKit.cylinder(root, c + Vector3(0, base + 0.6, 0), 0.42, 1.0, ModelKit.surface(SLATE, "shingles", 0.1), 0.0, 16)
	ModelKit.ball(root, c + Vector3(0, base + 1.6, 0), 0.04, ModelKit.gold(GOLD))
	_flag(root, c + Vector3(0, base + 1.56, 0), 0.7 if stage >= 6 else 0.62,
		Vector2(0.56, 0.28) if stage >= 6 else Vector2(0.42, 0.22), true)


## A brick clock tower on a stepped stone foot: stone corners and bands, an arched door and a lit window to each
## side, a stone stage with four faces whose hands tell the farm's hour, an open belfry with its bronze bell, and
## a slate spire with a gold vane.
static func _clock_tower(root: Node3D, c: Vector3, col: Color) -> void:
	# Built in stages as a landmark is (`stage`, as the castle's): 0 its footing among the builders' scaffold,
	# 1 the base and the lower shaft with its door, 2 the whole shaft, 3 the clock's room and the open belfry,
	# 4 the faces and pinnacles, 5 the roof and spire, 6 the bell and the gold at its tip.
	# (the owner, 12 Dec: its white parts read badly, its blue roof was odd and its painted bricks flat. Its
	# dressings are warm sandstone, its roof dark slate, and its shaft real bricks, as the castle's stones are.)
	var stone := ModelKit.surface(CLOCK_STONE, "stone", 0.35, FINE)
	var dark := ModelKit.surface(CLOCK_STONE.darkened(0.3), "stone", 0.35, FINE)
	var brick := ModelKit.paint(col.darkened(0.1))
	var trim := ModelKit.paint(CLOCK_STONE.darkened(0.06))
	var slate := ModelKit.surface(CLOCK_ROOF, "shingles", 0.1)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("clock_tower")   # not-ui
	var half := 0.5
	ModelKit.box(root, c + Vector3(-0.8, 0, -0.8), c + Vector3(0.8, 0.1, 0.8), dark)
	if stage <= 3:
		_camp(root, c + Vector3(1.05, 0, 0.75))
	if stage == 0:
		_scaffold(root, c, 0.62, CLOCK_SHAFT[0])
		return
	var shaft: float = CLOCK_SHAFT[0] if stage == 1 else CLOCK_SHAFT[1]
	ModelKit.box(root, c + Vector3(-0.66, 0.1, -0.66), c + Vector3(0.66, 0.2, 0.66), stone)
	ModelKit.box(root, c + Vector3(-half + CLOCK_BRICK_DEEP, 0.2, -half + CLOCK_BRICK_DEEP),
		c + Vector3(half - CLOCK_BRICK_DEEP, shaft, half - CLOCK_BRICK_DEEP), brick)
	for side in 4:   # a skin of real bricks on each face, between the stone corners
		var face := Node3D.new()
		face.position = c
		face.rotation.y = side * PI / 2.0
		root.add_child(face)
		RoyalDecor._masonry(face, Vector3(-half + 0.1, 0.2, half - CLOCK_BRICK_DEEP), Vector3(half - 0.1, shaft, half), rng,
			CLOCK_BRICK.x, col, CLOCK_BRICK.y)
	for k in 4:   # stone corners the height of the shaft
		var corner := Vector3((half - 0.06) if k % 2 == 0 else -(half - 0.06), 0, (half - 0.06) if k < 2 else -(half - 0.06))
		ModelKit.box(root, c + corner + Vector3(-0.075, 0.2, -0.075), c + corner + Vector3(0.075, shaft, 0.075), stone)
	for y: float in CLOCK_SHAFT:
		if y <= shaft:
			ModelKit.box(root, c + Vector3(-half - 0.03, y, -half - 0.03), c + Vector3(half + 0.03, y + 0.06, half + 0.03),
				trim)
	_arch(root, c, 0, 0.0, 0.15, Vector2(0.2, 0.62), half, trim, ModelKit.surface(DOOR, "planks", 0.2))
	_side_box(root, c, 0, Vector2(-0.24, 0.24), Vector2(0.66, 0.78), Vector2(0.0, 0.1), stone)   # the door's step
	for side in 4:
		if side != 0:
			_arch(root, c, side, 0.0, 0.085, Vector2(0.4, 0.66), half, trim, ModelKit.glass())
	if stage == 1:
		_scaffold(root, c + Vector3(0, shaft, 0), half + 0.1, CLOCK_SHAFT[1] - shaft)
		return
	for side in 4:   # brackets under the clock's room, and the upper windows
		for k in 5:
			var x := -0.4 + 0.2 * k
			_side_box(root, c, side, Vector2(x - 0.03, x + 0.03), Vector2(half, half + 0.07), Vector2(1.66, 1.75), trim)
		_arch(root, c, side, 0.0, 0.085, Vector2(1.2, 1.46), half, trim, ModelKit.glass())
	if stage == 2:
		_scaffold(root, c + Vector3(0, shaft, 0), half + 0.1, 0.9)
		return
	var room := 0.58
	ModelKit.box(root, c + Vector3(-room, 1.81, -room), c + Vector3(room, 2.62, room),
		ModelKit.surface(CLOCK_STONE.lightened(0.04), "plaster", 0.1))
	ModelKit.box(root, c + Vector3(-room - 0.05, 2.62, -room - 0.05), c + Vector3(room + 0.05, 2.69, room + 0.05),
		trim)
	for side in 4:
		if stage >= 4:
			_clock_face(root, c, side, Vector3(0, 2.215, room), 0.35)
		else:   # (the round opening the face will fill, boarded)
			_side_disc(root, c, side, Vector3(0, 2.215, room), 0.33, 0.012, ModelKit.surface(WOOD, "planks", 0.2), 20)
	if stage >= 4:
		for k in 4:
			var top := c + Vector3(0.56 if k % 2 == 0 else -0.56, 2.69, 0.56 if k < 2 else -0.56)
			ModelKit.box(root, top + Vector3(-0.06, 0, -0.06), top + Vector3(0.06, 0.12, 0.06), trim)
			var spike := 0.42 if stage >= 6 else 0.26   # (finished, its pinnacles stand taller, tipped in gold)
			ModelKit.cylinder(root, top + Vector3(0, 0.12, 0), 0.075, spike, slate, 0.0, 4).rotation.y = PI / 4.0
			if stage >= 6:
				ModelKit.ball(root, top + Vector3(0, 0.14 + spike, 0), 0.032, ModelKit.gold(GOLD))
	for k in 4:   # the belfry: corner piers, open between, under a lintel
		var corner := Vector3(0.45 if k % 2 == 0 else -0.45, 0, 0.45 if k < 2 else -0.45)
		ModelKit.box(root, c + corner + Vector3(-0.08, 2.69, -0.08), c + corner + Vector3(0.08, 3.12, 0.08), brick)
	for side in 4:
		_side_box(root, c, side, Vector2(-0.53, 0.53), Vector2(0.4, 0.53), Vector2(3.04, 3.12), stone)
		_side_box(root, c, side, Vector2(-0.37, 0.37), Vector2(0.47, 0.5), Vector2(2.69, 2.8), trim)
	ModelKit.box(root, c + Vector3(-0.45, 3.02, -0.025), c + Vector3(0.45, 3.06, 0.025), ModelKit.paint(WOOD))
	# (until the roof is on, the belfry is closed with the builders' boards, not a slab of stone)
	ModelKit.box(root, c + Vector3(-0.6, 3.12, -0.6), c + Vector3(0.6, 3.18, 0.6),
		trim if stage >= 5 else ModelKit.surface(WOOD, "planks", 0.2))
	if stage >= 6:   # the bell, hung last
		DecorModel.lathe(root, c + Vector3(0, 2.76, 0), [Vector2(0.0, 0.0), Vector2(0.2, 0.0), Vector2(0.17, 0.05),
			Vector2(0.11, 0.2), Vector2(0.07, 0.26), Vector2(0.0, 0.27)], 12, ModelKit.paint(BRONZE, 0.7))
	if stage <= 4:
		if stage == 3:
			_scaffold(root, c + Vector3(0, 1.81, 0), room + 0.1, 0.9)
		return
	ModelKit.cylinder(root, c + Vector3(0, 3.18, 0), 0.82, 0.2, slate, 0.5, 4).rotation.y = PI / 4.0
	if stage <= 5:
		ModelKit.cylinder(root, c + Vector3(0, 3.38, 0), 0.5, 1.02, slate, 0.0, 4).rotation.y = PI / 4.0
		return
	# Finished, it is a grander tower than the one that was building: a parapet round the foot of the clock's
	# room, an eight-sided lantern of stone between the roof and a taller spire, gold at every edge and tip.
	var gold := ModelKit.gold(GOLD)
	_battlements(root, c, 0.66, 1.81, 6, trim)
	for side in 4:
		_side_box(root, c, side, Vector2(-0.62, 0.62), Vector2(0.585, 0.62), Vector2(3.18, 3.215), gold)
	for n in 4:
		_flag(root, c + Vector3(0.56 if n % 2 == 0 else -0.56, 3.2, 0.56 if n < 2 else -0.56), 0.3, Vector2(0.16, 0.09))
	var drum := CLOCK_LANTERN
	ModelKit.cylinder(root, c + Vector3(0, 3.38, 0), drum.x, drum.y, stone, -1.0, 8)
	_ring(root, c, 3.38 + drum.y * 0.22, drum.x * 0.93, 8, Vector3(0.1, drum.y * 0.56, 0.03),
		ModelKit.paint(DOOR.darkened(0.5)))
	ModelKit.cylinder(root, c + Vector3(0, 3.38 + drum.y, 0), drum.x + 0.07, 0.06, trim, -1.0, 8)
	ModelKit.cylinder(root, c + Vector3(0, 3.44 + drum.y, 0), drum.x + 0.04, 0.03, gold, -1.0, 8)
	var foot := 3.47 + drum.y
	ModelKit.cylinder(root, c + Vector3(0, foot, 0), drum.x + 0.03, CLOCK_SPIRE, slate, 0.0, 8)
	var tip := c + Vector3(0, foot + CLOCK_SPIRE - 0.04, 0)
	ModelKit.cylinder(root, tip, 0.014, 0.22, gold, -1.0, 6)
	ModelKit.ball(root, tip + Vector3(0, 0.09, 0), 0.05, gold)
	ModelKit.box(root, tip + Vector3(-0.13, 0.17, -0.006), tip + Vector3(0.13, 0.195, 0.006), gold)
	ModelKit.box(root, tip + Vector3(0.07, 0.15, -0.006), tip + Vector3(0.13, 0.215, 0.006), gold)


## One clock face on a side, its middle `at` (x along, y up, z the wall's face): a deep blue panel framed and
## studded in gold, a gold bezel, a pale dial that glows after dark (a lamp's glass), a gold ring inside twelve
## marks, and two hands with diamond tips that the farm's hour turns (a `clock_*` part: ClockHands, the hour the
## sky and the HUD's clock go by).
static func _clock_face(root: Node3D, c: Vector3, side: int, at: Vector3, r: float) -> void:
	var ink := ModelKit.paint(NAVY)
	var gold := ModelKit.gold(GOLD)
	var panel := r * 1.1
	_side_box(root, c, side, Vector2(at.x - panel, at.x + panel), Vector2(at.z, at.z + 0.012),
		Vector2(at.y - panel, at.y + panel), ink)
	for e: float in [-1.0, 1.0]:   # the panel's gold frame, and a stud in each corner
		_side_box(root, c, side, Vector2(at.x - panel, at.x + panel), Vector2(at.z, at.z + 0.018),
			Vector2(at.y + e * panel - 0.012, at.y + e * panel + 0.012), gold)
		_side_box(root, c, side, Vector2(at.x + e * panel - 0.012, at.x + e * panel + 0.012), Vector2(at.z, at.z + 0.018),
			Vector2(at.y - panel, at.y + panel), gold)
		for f: float in [-1.0, 1.0]:
			_side_disc(root, c, side, at + Vector3(e * panel * 0.86, f * panel * 0.86, 0.016), 0.024, 0.012, gold, 8)
	_side_disc(root, c, side, at + Vector3(0, 0, 0.02), r, 0.02, gold, 28)
	_side_disc(root, c, side, at + Vector3(0, 0, 0.024), r * 0.93, 0.02, ink, 28)
	_side_disc(root, c, side, at + Vector3(0, 0, 0.028), r * 0.89, 0.02, DecorModel.lamp_glass(DIAL_LIT), 28)
	_side_disc(root, c, side, at + Vector3(0, 0, 0.031), r * 0.56, 0.018, gold, 24)
	_side_disc(root, c, side, at + Vector3(0, 0, 0.034), r * 0.53, 0.018, DecorModel.lamp_glass(DIAL_LIT), 24)
	var turn := Basis(Vector3.UP, PI / 2.0 * side)
	var middle := c + turn * Vector3(at.x, 0, at.z + 0.044) + Vector3(0, at.y, 0)
	for k in HOUR_MARKS:
		var big := k % 3 == 0
		var size := Vector3(0.03 if big else 0.016, r * (0.2 if big else 0.13), 0.004)
		var mark := ModelKit.box(root, -size / 2.0, size / 2.0, ink, false)
		mark.basis = turn * Basis(Vector3.BACK, -TAU * k / HOUR_MARKS)
		mark.position = middle + mark.basis * Vector3(0, r * (0.73 if big else 0.76), 0)
	var hands := Node3D.new()
	hands.name = "%s_%d" % [DecorMotion.CLOCK, side]
	hands.position = middle + turn * Vector3(0, 0, 0.004)
	hands.basis = turn
	for h: Array in [[r * 0.46, 0.02, 0.0], [r * 0.74, 0.013, 0.006]]:   # the hour hand, then the minute hand over it
		var hand := Node3D.new()
		var z := float(h[2])
		ModelKit.box(hand, Vector3(-float(h[1]), -r * 0.14, z), Vector3(float(h[1]), float(h[0]), z + 0.006), ink, false)
		var tip := ModelKit.box(hand, Vector3(-0.026, -0.026, z), Vector3(0.026, 0.026, z + 0.006), ink, false)
		tip.position = Vector3(0, float(h[0]) * 0.8, z + 0.003)
		tip.rotation.z = PI / 4.0
		hands.add_child(hand)
	hands.set_meta(ModelKit.KEEP, true)
	root.add_child(hands)
	DecorMotion.start(hands)
	_side_disc(root, c, side, at + Vector3(0, 0, 0.062), 0.032, 0.014, gold, 10)


## A hot-air balloon riding at its moorings: a tall envelope of sixteen panels in two colours with a belt where
## they swap, a gold crown, a burner alight under its mouth, and a wicker basket hung from a load ring with
## sandbags on its rim. All of that floats (a `sway_*` part: Swayer); the pegs and mooring lines stay put.
static func _balloon(root: Node3D, c: Vector3, col: Color, accent: Color) -> void:
	var rope := ModelKit.paint(ROPE)
	var craft := Node3D.new()
	var top := Vector3(0, 4.05, 0)
	var drop := 2.5
	var wide := 1.18
	for part: Array in [[0, col], [1, accent]]:
		var panels := _gores(top, wide, drop, int(part[0]))
		panels.material_override = ModelKit.paint(part[1])
		craft.add_child(panels)
	ModelKit.cylinder(craft, top + Vector3(0, -0.03, 0), 0.2, 0.06, ModelKit.gold(GOLD), 0.1, 12)
	var mouth := top.y - drop
	ModelKit.cylinder(craft, Vector3(0, mouth - 0.1, 0), 0.2, 0.12, ModelKit.paint(accent.darkened(0.3)), 0.225, GORES)
	_burner(craft)
	_basket(craft)
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		DecorModel.rod(craft, Vector3(cos(a) * 0.1, 1.1, sin(a) * 0.1), Vector3(cos(a) * 0.2, mouth - 0.1, sin(a) * 0.2),
			0.005, rope, -1.0, 4)
	var pegs: Array[Vector3] = [Vector3(-1.3, 0, 1.0), Vector3(1.3, 0, 1.0), Vector3(0, 0, -1.4)]
	for p in pegs:
		ModelKit.cylinder(root, c + p, 0.035, 0.13, ModelKit.paint(WOOD), 0.02, 6)
		DecorModel.rod(root, c + p + Vector3(0, 0.1, 0), c + p * 0.24 + Vector3(0, 0.3 * BALLOON_SCALE, 0), 0.006, rope,
			-1.0, 4)
	var floating := ModelKit.bake(craft)
	floating.name = "%s_%d" % [DecorMotion.SWAY, root.get_child_count()]
	floating.position = c
	floating.scale = Vector3.ONE * BALLOON_SCALE
	floating.set_meta(ModelKit.KEEP, true)
	root.add_child(floating)
	DecorMotion.start(floating)


## The balloon's burner over the basket (owner, 3 Dec: its fire should light the night): a steel frame on four
## uprights, twin burner cans with a gold valve between them, and the flame roaring up into the envelope, lit
## from inside at night (its light on the envelope and the basket: the catalog's `light`, LightPools).
static func _burner(craft: Node3D) -> void:
	var steel := ModelKit.paint(IRON, 0.6)
	for side in 4:   # (the open square frame the cans hang in, on the uprights' tops)
		_side_box(craft, Vector3(0, 0, 0), side, Vector2(-0.12, 0.12), Vector2(0.1, 0.12), Vector2(1.02, 1.04), steel)
	for x: float in [-0.055, 0.055]:
		ModelKit.cylinder(craft, Vector3(x, 1.04, 0), 0.045, 0.11, steel, 0.038, 10)
		ModelKit.cylinder(craft, Vector3(x, 1.15, 0), 0.03, 0.02, ModelKit.paint(IRON.darkened(0.3)), 0.03, 10)
	ModelKit.ball(craft, Vector3(0, 1.09, 0.05), 0.022, ModelKit.gold(GOLD))   # (the blast valve)
	ModelKit.ball(craft, Vector3(0, 1.2, 0), 0.06, DecorModel.fire_glow(Color("#ff8a2a")), Vector3(1.4, 1.0, 1.0))
	DecorMotion.flame(craft, Vector3(-0.055, 1.17, 0), 0.045, 0.3, Color("#ff7a1f"), Color("#ffe48a"))
	DecorMotion.flame(craft, Vector3(0.055, 1.17, 0), 0.045, 0.26, Color("#ff7a1f"), Color("#ffe48a"))


## The basket: an open wicker basket, hollow (owner, 3 Dec), its four woven sides thin round a dark floor, a padded
## leather rim on top, a skid under it, the uprights to the burner at its corners and a sandbag hanging from each.
static func _basket(craft: Node3D) -> void:
	var half := BASKET_HALF
	var weave := ModelKit.surface(WICKER, "logs", 0.3, WEAVE)
	var rim := ModelKit.paint(LEATHER, 0.35)
	for side in 4:
		_side_box(craft, Vector3.ZERO, side, Vector2(-half, half), Vector2(half - BASKET_WALL, half),
			Vector2(0.3, 0.66), weave)
		_side_box(craft, Vector3.ZERO, side, Vector2(-half - 0.018, half + 0.018), Vector2(half - BASKET_WALL - 0.012,
			half + 0.018), Vector2(0.66, 0.705), rim)
	ModelKit.box(craft, Vector3(-half + BASKET_WALL, 0.3, -half + BASKET_WALL), Vector3(half - BASKET_WALL, 0.33,
		half - BASKET_WALL), ModelKit.paint(WICKER.darkened(0.55)))   # (its floor, deep inside)
	ModelKit.box(craft, Vector3(-half - 0.01, 0.28, -half - 0.01), Vector3(half + 0.01, 0.31, half + 0.01),
		ModelKit.paint(DOOR))
	for k in 4:
		var corner := Vector3(half if k % 2 == 0 else -half, 0, half if k < 2 else -half)
		DecorModel.rod(craft, corner * 0.93 + Vector3(0, 0.66, 0), corner * 0.4 + Vector3(0, 1.03, 0), 0.01,
			ModelKit.paint(WOOD), -1.0, 4)
		var bag := corner * 1.16 + Vector3(0, 0.47, 0)
		DecorModel.rod(craft, corner * 1.04 + Vector3(0, 0.69, 0), bag + Vector3(0, 0.06, 0), 0.004,
			ModelKit.paint(ROPE), -1.0, 4)
		ModelKit.ball(craft, bag, 0.045, ModelKit.paint(SANDBAG), Vector3(1, 1.35, 1))


## The balloon's panels of one colour (`which` 0 or 1) as one mesh: the envelope hangs `drop` below `top`, `wide`
## at its widest (ENVELOPE), each panel bulging a little between its seams, and the two colours swapping in a
## belt round the middle (BAND).
static func _gores(top: Vector3, wide: float, drop: float, which: int) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in GORES:
		for half in 2:
			var a0 := TAU * (k + half * 0.5) / GORES
			var a1 := TAU * (k + (half + 1) * 0.5) / GORES
			var swell0 := 1.0 if half == 0 else 1.035
			var swell1 := 1.035 if half == 0 else 1.0
			for i in GORE_ROWS:
				var t0 := float(i) / GORE_ROWS
				var t1 := float(i + 1) / GORE_ROWS
				var belt := (t0 + t1) / 2.0 > BAND.x and (t0 + t1) / 2.0 < BAND.y
				if (k + (1 if belt else 0)) % 2 != which:
					continue
				var r0 := _envelope(t0) * wide
				var r1 := _envelope(t1) * wide
				var quad := [Vector3(cos(a0) * r0 * swell0, -drop * t0, sin(a0) * r0 * swell0),
					Vector3(cos(a1) * r0 * swell1, -drop * t0, sin(a1) * r0 * swell1),
					Vector3(cos(a1) * r1 * swell1, -drop * t1, sin(a1) * r1 * swell1),
					Vector3(cos(a0) * r1 * swell0, -drop * t1, sin(a0) * r1 * swell0)]
				var lean := (r0 - r1) / (drop * (t1 - t0))   # how the skin leans: out and up above the widest
				for tri: Array in [[0, 2, 1], [0, 3, 2]]:
					var across: Vector3 = (quad[tri[1]] - quad[tri[0]]).cross(quad[tri[2]] - quad[tri[0]])
					if across.length_squared() < 1e-12:
						continue
					for v: int in tri:
						var q: Vector3 = quad[v]
						st.set_normal(Vector3(q.x, 0, q.z).normalized() + Vector3(0, -lean, 0))
						st.add_vertex(top + q)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	return mi


## The balloon's radius (of its widest) `t` of the way from crown to mouth.
static func _envelope(t: float) -> float:
	for k in ENVELOPE.size() - 1:
		var a: Array = ENVELOPE[k]
		var b: Array = ENVELOPE[k + 1]
		if t <= float(b[0]):
			return lerpf(float(a[1]), float(b[1]), smoothstep(float(a[0]), float(b[0]), t))
	return float((ENVELOPE[-1] as Array)[1])
