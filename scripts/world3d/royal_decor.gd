class_name RoyalDecor
extends RefCounted
## The castle's decorations (claude/castle-project-design.md, "Royal decorations"), third concept (9 Dec): the game's
## own decorations where one fits (lamp post, stone arch, clipped trees), and a wall, tower, throne, coach and
## fountain in the castle's coursed honey stone, with crimson cloth, a thin line of gold and a small crown.
## The owner's pick, 9 Dec. In the catalog's Royal family; DecorModel draws them through `build`.
## `c` is the middle of a piece's foot; a piece is built in its tile (the fountain 2x2, the arch 1x3, the carriage
## 2x1), as DecorModel's are.

const IDS := ["royal_banner_post", "royal_lamp_post", "royal_topiary", "castle_wall", "castle_wall_tower",   # not-ui
	"royal_throne", "royal_carriage", "golden_fountain", "royal_arch"]   # not-ui
const STONE := Color("#d8c598")        # the castle's honey stone, as pale as the game's garden stone
const CLOTH := Color("#98182e")        # the royal outfit's crimson
const GOLD := DecorModel.PLINTH_GOLD   # the statues' gold band
const IVORY := Color("#f6efe2")
const ROOF := Color("#b4452f")         # the castle's cone roofs
const LEAF := DecorModel.LEAF
const THRONE := Color("#bda578")       # the throne's pale frame (ivory burns out to white in the sun)
const IRON := Color("#2c2f36")         # the lamp post
const HEDGE_TALL := 0.52               # the arch's hedges
const LOFT_SIDES := 20                # round a lofted body
const LOFT_ROUND := 0.62               # how soft its corners are in plan (1 is an oval, near 0 a box)
const MASON := Color("#a88c5c")         # a built stone's paint: plain paint shows far paler in the sun than it is named
const STONE_TONES := [0.0, 0.06, 0.12, 0.18]   # how much darker a stone may be than the next
const COURSE := 0.095                  # a course of stones, tall
const JOINT := 0.006                   # half the gap between two stones
const JOINT_DEEP := 0.014              # how far back the joints sit from the stones' faces
const WALL_TALL := 0.72                # a wall section, to its walk (drawn at its tile's size, so a run joins)
const WALL_STYLE := "royal"             # a castle wall's `style` in the catalog ("royal_tower": its tower)
const WALL_HALF := 0.13                # half the wall's thickness, and how far its foot and walk stand out past it
const WALL_WALK := 0.04
const WALL_FOOT := 0.06                # its dark foot, tall
const WALL_CAP := 0.05                 # the slab of its walk
const MERLON := Vector3(0.08, 0.1, 0.14)   # a merlon: thick, half long, tall
const TOWER_R := 0.25                  # a wall runs into its tower from this far out
const SHORT_AO := 0.1                  # the foot shade of the set's stone (the castle's: PrestigeModel.CASTLE_AO)
const LAMP_TOP := 0.9                  # over the lamp post's lantern roof
# The golden fountain's water: over its top bowl's lip into the one below, and over that one's into the basin (radius,
# height, as DecorMotion.spill asks). They follow the bowls' turned outlines in `_fountain` and end on the water there.
const BASIN_WATER := 0.75              # how far out the basin's water reaches, and the middle bowl's..
const BOWL_WATER := 0.37
const RINGS_IN := 0.01                 # ..and how far inside it the rings end
const TOP_FALL := [Vector2(0.21, 1.027), Vector2(0.252, 1.024), Vector2(0.272, 0.995), Vector2(0.283, 0.92),
	Vector2(0.292, 0.83), Vector2(0.3, 0.738)]
const BOWL_FALL := [Vector2(0.4, 0.747), Vector2(0.447, 0.744), Vector2(0.467, 0.715), Vector2(0.478, 0.62),
	Vector2(0.488, 0.48), Vector2(0.498, 0.34), Vector2(0.505, 0.234)]


## Builds piece `id` on `root`, whose origin is the back corner of its tiles `fp` (DecorModel sizes and bakes it).
static func build(id: String, root: Node3D, fp: Vector2i) -> void:
	var c := Vector3(fp.x / 2.0, 0, fp.y / 2.0)
	match id:
		"royal_banner_post": _banner_post(root, c, id)
		"royal_lamp_post": _lamp(root, c)
		"royal_topiary": _topiary(root, c, id)
		"castle_wall_tower": _tower(root, c)
		"royal_throne": _throne(root, c, id)
		"royal_carriage": _carriage(root, c)
		"golden_fountain": _fountain(root, fp, c)
		"royal_arch": _arch(root, c, id)


static func _gold() -> Material:
	return ModelKit.gold(GOLD)


static func _rng(id: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	return rng


## A small crown: a gold band, five rounded points with a pearl each, a crimson cap inside.
static func _crown(root: Node3D, at: Vector3, r: float) -> void:
	ModelKit.cylinder(root, at, r, r * 0.55, _gold(), r * 1.1, 12)
	ModelKit.ball(root, at + Vector3(0, r * 0.6, 0), r * 0.85, ModelKit.paint(CLOTH), Vector3(1, 0.75, 1), true)
	for k in 5:
		var a := TAU * k / 5.0
		var p := at + Vector3(cos(a) * r * 1.02, r * 0.55, sin(a) * r * 1.02)
		ModelKit.ball(root, p + Vector3(0, r * 0.2, 0), r * 0.27, _gold(), Vector3(1, 1.7, 1), true)
		ModelKit.ball(root, p + Vector3(0, r * 0.7, 0), r * 0.17, ModelKit.paint(IVORY, 0.5), Vector3.ONE, true)


## A ring of gold round `c` at height `y` (a rim's line), from `inner` out to `outer`.
static func _gold_ring(root: Node3D, c: Vector3, y: float, inner: float, outer: float, sides: int) -> void:
	DecorModel.lathe(root, c, [Vector2(inner, y), Vector2(outer, y), Vector2(outer, y + 0.014), Vector2(inner, y + 0.014)],
		sides, _gold())


## The castle's own stone (its look, owner's pick A, 17 Dec): the set is built in it, so it stands with the castle.
## (Lighter at the foot than the castle's: these pieces stand no higher than the castle's foot shade reaches.)
static func _castle_stone() -> Material:
	return ModelKit.surface(PrestigeModel.CASTLE_STONE, "fine_stone", SHORT_AO)


## Its colour as plain paint, for the small blocks (a post's base, the dais): too small to show the stones, and a
## patterned surface would be a draw of its own on them.
static func _castle_plain() -> Material:
	return ModelKit.paint(PrestigeModel.CASTLE_STONE.darkened(0.12))


## Its darker course: feet, plinths, the dais's step (plain paint, merged with the rest: one stone material a piece
## keeps the phone's draws in budget).
static func _castle_dark() -> Material:
	return ModelKit.paint(PrestigeModel.CASTLE_DARK.darkened(0.25))


## A merlon's paint: the light stone of the castle's caps.
static func _stone(_rng: RandomNumberGenerator) -> Material:
	return ModelKit.paint(MASON.lightened(0.12))


## A straight wall of real stones between `lo` and `hi` (long in x; owner, 9 Dec: painted-on bricks read flat):
## courses of blocks, each its own tone and standing proud of the dark joints between them. `tone` is the stone
## (the castle's by default), `course` how tall a course stands: a brick wall is this with small red blocks.
static func _masonry(root: Node3D, lo: Vector3, hi: Vector3, rng: RandomNumberGenerator, length := 0.17,
		tone := MASON, course := COURSE) -> void:
	if tone == MASON:   # (the castle's stone: one block, its surface draws the stones)
		ModelKit.box(root, lo, hi, _castle_stone())
		return
	var inset := Vector3(JOINT_DEEP, 0, JOINT_DEEP)
	ModelKit.box(root, lo + inset, hi - inset, ModelKit.paint(tone.darkened(0.55)))
	var rows := maxi(1, roundi((hi.y - lo.y) / course))
	var h := (hi.y - lo.y) / rows
	for r in rows:
		var x := lo.x - (length / 2.0 if r % 2 else 0.0)
		while x < hi.x - 0.001:
			var to := minf(x + length * rng.randf_range(0.85, 1.15), hi.x)
			if hi.x - to < 0.06:
				to = hi.x
			ModelKit.box(root, Vector3(maxf(x, lo.x) + JOINT, lo.y + r * h + JOINT, lo.z),
				Vector3(to - JOINT, lo.y + (r + 1) * h - JOINT, hi.z),
				ModelKit.paint(tone.darkened(float(STONE_TONES[rng.randi() % STONE_TONES.size()]))))
			x = to


## A round wall of the castle's stone round `c` at radius `r`, from height `y0` to `y1` (`n`: how round it is drawn).
static func _round_masonry(root: Node3D, c: Vector3, r: float, y0: float, y1: float, n: int,
		_rng: RandomNumberGenerator) -> void:
	ModelKit.cylinder(root, c + Vector3(0, y0, 0), r, y1 - y0, _castle_stone(), -1.0, maxi(18, n + 8))


## A banner on its post: a short block of the castle's stone with ivy at it, a stout wooden pole with a gold ball,
## and a long crimson banner hung from a gold cross-arm: gold bands, a small crown worked on it, a forked tail.
static func _banner_post(root: Node3D, c: Vector3, id: String) -> void:
	var rng := _rng(id)
	var cloth := ModelKit.paint(CLOTH)
	ModelKit.box(root, c + Vector3(-0.17, 0, -0.17), c + Vector3(0.17, 0.06, 0.17), _castle_dark())
	ModelKit.box(root, c + Vector3(-0.13, 0.06, -0.13), c + Vector3(0.13, 0.2, 0.13), _castle_plain())
	ModelKit.box(root, c + Vector3(-0.16, 0.2, -0.16), c + Vector3(0.16, 0.25, 0.16),
		ModelKit.paint(MASON.lightened(0.12)))
	for k in 8:
		var a := rng.randf() * TAU
		ModelKit.ball(root, c + Vector3(cos(a) * 0.16, rng.randf_range(0.03, 0.16), sin(a) * 0.16),
			rng.randf_range(0.025, 0.04), ModelKit.paint(LEAF.darkened(rng.randf() * 0.2)), Vector3(1.2, 0.8, 1.2))
	DecorModel.rod(root, c + Vector3(0, 0.25, 0), c + Vector3(0, 1.12, 0), 0.022, ModelKit.paint(DecorModel.WOOD))
	ModelKit.ball(root, c + Vector3(0, 1.15, 0), 0.045, _gold(), Vector3.ONE, true)
	DecorModel.rod(root, c + Vector3(0, 1.04, -0.17), c + Vector3(0, 1.04, 0.17), 0.014, _gold())
	for z: float in [-0.17, 0.17]:
		ModelKit.ball(root, c + Vector3(0, 1.04, z), 0.024, _gold(), Vector3.ONE, true)
	ModelKit.box(root, c + Vector3(0.024, 0.5, -0.13), c + Vector3(0.036, 1.03, 0.13), cloth)
	for z: float in [-0.13, 0.02]:   # the forked tail
		ModelKit.box(root, c + Vector3(0.024, 0.38, z), c + Vector3(0.036, 0.5, z + 0.11), cloth)
	for y: float in [0.6, 0.93]:
		ModelKit.box(root, c + Vector3(0.02, y, -0.132), c + Vector3(0.04, y + 0.025, 0.132), _gold())
	ModelKit.box(root, c + Vector3(0.02, 0.73, -0.06), c + Vector3(0.04, 0.755, 0.06), _gold())   # the crown worked on it
	for z: float in [-0.05, 0.0, 0.05]:
		ModelKit.ball(root, c + Vector3(0.03, 0.785, z), 0.02, _gold(), Vector3(0.4, 1.6, 1.0), true)


## The game's lamp post in dark iron: a gold ring round its shaft, a crown on its lantern and a small crimson
## pennant from its arm.
static func _lamp(root: Node3D, c: Vector3) -> void:
	DecorModel._lamp_post(root, c, IRON, Color("#ffd36a"))
	ModelKit.cylinder(root, c + Vector3(0, 0.218, 0), 0.034, 0.012, _gold(), -1.0, 10)
	ModelKit.box(root, c + Vector3(0.06, 0.45, -0.004), c + Vector3(0.11, 0.585, 0.004), ModelKit.paint(CLOTH))
	ModelKit.box(root, c + Vector3(0.058, 0.45, -0.006), c + Vector3(0.112, 0.465, 0.006), _gold())
	_crown(root, c + Vector3(0, LAMP_TOP, 0), 0.035)


## A clipped tree in a stone urn: three balls of leaf, each smaller than the one below, a gold band on the urn and a
## small crown at the top.
static func _topiary(root: Node3D, c: Vector3, id: String) -> void:
	var rng := _rng(id)
	DecorModel.lathe(root, c, [Vector2(0.0, 0.0), Vector2(0.11, 0.0), Vector2(0.1, 0.03), Vector2(0.13, 0.15),
		Vector2(0.15, 0.17), Vector2(0.15, 0.2), Vector2(0.12, 0.2), Vector2(0.0, 0.18)], 12, ModelKit.paint(STONE))
	ModelKit.cylinder(root, c + Vector3(0, 0.145, 0), 0.136, 0.014, _gold(), 0.14, 12)
	ModelKit.cylinder(root, c + Vector3(0, 0.19, 0), 0.118, 0.012, ModelKit.paint(Color("#5e4128")), -1.0, 10)
	# (its leaves: the farm's clipped leaf, soft clumps over each ball, as the hedges and the other topiaries wear)
	var leaf := ModelKit.paint(LinkModels.HEDGE_LEAF.darkened(0.28))
	var clumps := LeafClumps.begin()
	ModelKit.cylinder(root, c + Vector3(0, 0.2, 0), 0.022, 0.72, ModelKit.paint(DecorModel.DARK_WOOD), -1.0, 5)
	for tier: Array in [[0.42, 0.19], [0.7, 0.14], [0.9, 0.095]]:
		var at := c + Vector3(0, float(tier[0]), 0)
		var r := float(tier[1])
		ModelKit.ball(root, at, r, leaf, Vector3(1, 0.92, 1), true)
		LeafClumps.over_ball(clumps, at, Vector3(r, r * 0.92, r), DecorModel.TOPIARY_CLUMP,
			ModelKit.scaled(int(r * DecorModel.TOPIARY_CLUMPS), 12), LinkModels.HEDGE_LEAF, rng)
	LeafClumps.end(root, clumps)
	_crown(root, c + Vector3(0, 0.985, 0), 0.05)


## A piece of castle wall as the walls join (LinkModels: `reach` is how far it runs to each side, an arm along
## its own -z), in the tower's coursed stone: a dark foot, a wall-walk and merlons along both edges; where it runs
## straight, a crimson banner with a gold bar between two arrow slits on each face. `tower`: the wall's round
## tower stands where the arms meet (a run's corner or end), the walls running into it.
static func wall_piece(root: Node3D, kind: int, reach: Array[float], rng: RandomNumberGenerator,
		tower := false) -> void:
	var cap := ModelKit.paint(MASON.lightened(0.12))
	var foot := _castle_dark()
	var half := WALL_HALF
	var walk := half + WALL_WALK
	if tower:
		_tower(root, Vector3.ZERO)
	else:
		ModelKit.box(root, Vector3(-walk, 0, -walk), Vector3(walk, WALL_FOOT, walk), foot, false)
		_masonry(root, Vector3(-half, WALL_FOOT, -half), Vector3(half, WALL_TALL, half), rng)
		ModelKit.box(root, Vector3(-walk, WALL_TALL, -walk), Vector3(walk, WALL_TALL + WALL_CAP, walk), cap)
	var from := TOWER_R if tower else half
	for d in 4:
		var len := reach[d]
		if len <= from:
			continue
		var a := Node3D.new()
		a.rotation.y = LinkShape.yaw(d)
		root.add_child(a)
		ModelKit.box(a, Vector3(-walk, 0, -len), Vector3(walk, WALL_FOOT, -from), foot, false)
		_masonry(a, Vector3(-half, WALL_FOOT, -len), Vector3(half, WALL_TALL, -from), rng)
		ModelKit.box(a, Vector3(-walk, WALL_TALL, -len), Vector3(walk, WALL_TALL + WALL_CAP, -from), cap)
		var mid := -(from + len) / 2.0
		for side: float in [-1.0, 1.0]:   # a merlon on each edge of the walk
			ModelKit.box(a, Vector3(minf(side * walk, side * (walk - MERLON.x)), WALL_TALL + WALL_CAP, mid - MERLON.y),
				Vector3(maxf(side * walk, side * (walk - MERLON.x)), WALL_TALL + WALL_CAP + MERLON.z, mid + MERLON.y),
				_stone(rng))
	if tower or kind != LinkShape.Kind.STRAIGHT:
		return
	var along := Node3D.new()   # (a straight piece runs north and south: its faces look east and west)
	along.rotation.y = LinkShape.yaw(0)
	root.add_child(along)
	for face: float in [-1.0, 1.0]:
		var x := face * (half + 0.004)
		ModelKit.box(along, Vector3(x - 0.005, 0.15, -0.09), Vector3(x + 0.005, 0.42, 0.09), ModelKit.paint(CLOTH))
		ModelKit.box(along, Vector3(x - 0.01, 0.41, -0.11), Vector3(x + 0.01, 0.435, 0.11), _gold())
		ModelKit.ball(along, Vector3(x, 0.3, 0), 0.035, _gold(), Vector3(0.3, 1, 1), true)
		for z: float in [-0.3, 0.3]:
			ModelKit.box(along, Vector3(x - 0.003, 0.2, z - 0.012), Vector3(x + 0.003, 0.37, z + 0.012),
				ModelKit.paint(Color("#3a2f27")))


## The wall's round tower (a run's corner or end): coursed stone on a dark foot, a ring of merlons, the castle's
## red cone roof with a gold ball, and a dark arrow slit.
static func _tower(root: Node3D, c: Vector3) -> void:
	ModelKit.cylinder(root, c, 0.34, 0.06, _castle_dark(), 0.3, 14)
	var rng := _rng("castle_wall_tower")   # not-ui
	_round_masonry(root, c, 0.27, 0.06, 0.74, 10, rng)
	var cap := ModelKit.paint(MASON.lightened(0.12))
	ModelKit.cylinder(root, c + Vector3(0, 0.74, 0), 0.27, 0.05, cap, 0.33, 14)
	for k in 8:
		var a := TAU * k / 8.0
		var m := ModelKit.box(root, Vector3(-0.06, 0, -0.035), Vector3(0.06, 0.1, 0.035), cap)
		m.position = c + Vector3(cos(a) * 0.3, 0.79, sin(a) * 0.3)
		m.rotation.y = -a + PI / 2.0
	ModelKit.cylinder(root, c + Vector3(0, 0.79, 0), 0.31, 0.46, ModelKit.surface(ROOF, "shingles", 0.1), 0.0, 14)
	ModelKit.ball(root, c + Vector3(0, 1.26, 0), 0.035, _gold(), Vector3.ONE, true)
	ModelKit.box(root, c + Vector3(0.262, 0.36, -0.025), c + Vector3(0.275, 0.56, 0.025), ModelKit.paint(Color("#3a2f27")))


## A throne on a stepped stone dais: an ivory seat with a tall arched back, crimson cushions, gold on its arms and
## corners, a crown over the back and a crimson carpet down the steps.
static func _throne(root: Node3D, c: Vector3, _id: String) -> void:
	var ivory := ModelKit.paint(THRONE)
	var cloth := ModelKit.paint(CLOTH)
	ModelKit.box(root, c + Vector3(-0.44, 0, -0.44), c + Vector3(0.44, 0.07, 0.44), _castle_plain())
	ModelKit.box(root, c + Vector3(-0.36, 0.07, -0.34), c + Vector3(0.24, 0.14, 0.34), _castle_plain())
	ModelKit.box(root, c + Vector3(0.0, 0.14, -0.12), c + Vector3(0.245, 0.15, 0.12), cloth)
	ModelKit.box(root, c + Vector3(0.24, 0.07, -0.12), c + Vector3(0.445, 0.08, 0.12), cloth)
	ModelKit.box(root, c + Vector3(0.24, 0.07, -0.12), c + Vector3(0.25, 0.15, 0.12), cloth)
	var t := c + Vector3(-0.12, 0.14, 0)
	ModelKit.box(root, t + Vector3(-0.15, 0, -0.18), t + Vector3(0.14, 0.18, 0.18), ivory)
	ModelKit.box(root, t + Vector3(0.14, 0, -0.18), t + Vector3(0.148, 0.035, 0.18), _gold())
	ModelKit.ball(root, t + Vector3(0.01, 0.19, 0), 0.13, cloth, Vector3(1.0, 0.3, 1.0), true)
	ModelKit.box(root, t + Vector3(-0.17, 0, -0.18), t + Vector3(-0.1, 0.6, 0.18), ivory)
	ModelKit.ball(root, t + Vector3(-0.135, 0.6, 0), 0.18, ivory, Vector3(0.2, 0.62, 1.0), true)
	ModelKit.box(root, t + Vector3(-0.1, 0.22, -0.12), t + Vector3(-0.088, 0.6, 0.12), cloth)
	ModelKit.ball(root, t + Vector3(-0.094, 0.6, 0), 0.12, cloth, Vector3(0.06, 0.6, 1.0), true)
	for z: float in [-1.0, 1.0]:
		ModelKit.box(root, t + Vector3(-0.1, 0.18, z * 0.12), t + Vector3(0.13, 0.31, z * 0.18), ivory)
		ModelKit.ball(root, t + Vector3(0.13, 0.32, z * 0.15), 0.04, _gold(), Vector3.ONE, true)
		ModelKit.ball(root, t + Vector3(-0.135, 0.62, z * 0.18), 0.035, _gold(), Vector3.ONE, true)
		DecorModel.rod(root, c + Vector3(0.36, 0.07, z * 0.36), c + Vector3(0.36, 0.36, z * 0.36), 0.018, ivory)
		ModelKit.ball(root, c + Vector3(0.36, 0.38, z * 0.36), 0.035, _gold(), Vector3.ONE, true)
	_crown(root, t + Vector3(-0.135, 0.715, 0), 0.055)


## A rounded body lofted through `rings` (each a Vector3: height, half length, half width), closed at both ends: in
## plan a soft-cornered oblong, so a coach's body curves every way and has no flat box in it.
static func _loft(root: Node3D, at: Vector3, rings: Array, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for ring: Vector3 in rings:
		for k in LOFT_SIDES:
			var t := TAU * k / LOFT_SIDES
			st.add_vertex(at + Vector3(ring.y * signf(cos(t)) * pow(absf(cos(t)), LOFT_ROUND), ring.x,
				ring.z * signf(sin(t)) * pow(absf(sin(t)), LOFT_ROUND)))
	var ends := rings.size() * LOFT_SIDES
	st.add_vertex(at + Vector3(0, (rings[0] as Vector3).x, 0))
	st.add_vertex(at + Vector3(0, (rings[-1] as Vector3).x, 0))
	for k in LOFT_SIDES:
		var next := (k + 1) % LOFT_SIDES
		for r in rings.size() - 1:
			var a := r * LOFT_SIDES + k
			var b := r * LOFT_SIDES + next
			for v: int in [a, b, a + LOFT_SIDES, b, b + LOFT_SIDES, a + LOFT_SIDES]:
				st.add_index(v)
		var top := ends - LOFT_SIDES
		for v: int in [ends, next, k, ends + 1, top + k, top + next]:
			st.add_index(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	root.add_child(mi)
	return mi


## A coach wheel standing at `hub`, open between its spokes: a wooden rim with a gold tyre line, ten gold spokes
## and a gold hub.
static func _wheel(root: Node3D, hub: Vector3, r: float) -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	holder.position = hub
	holder.rotation.x = PI / 2.0
	DecorModel.lathe(holder, Vector3.ZERO, [Vector2(r - 0.04, -0.022), Vector2(r, -0.022), Vector2(r, 0.022),
		Vector2(r - 0.04, 0.022), Vector2(r - 0.04, -0.022)], 20, ModelKit.paint(CLOTH.darkened(0.35)))
	DecorModel.lathe(holder, Vector3.ZERO, [Vector2(r - 0.004, -0.026), Vector2(r + 0.008, -0.026),
		Vector2(r + 0.008, 0.026), Vector2(r - 0.004, 0.026), Vector2(r - 0.004, -0.026)], 20, _gold())
	for k in 10:
		var a := TAU * k / 10.0
		DecorModel.rod(holder, Vector3.ZERO, Vector3(cos(a), 0, sin(a)) * (r - 0.03), 0.011, _gold())
	ModelKit.cylinder(holder, Vector3(0, -0.035, 0), 0.04, 0.07, _gold(), 0.03, 10)


## A state coach (9 Dec, after the owner's "blocky, squares and circles"): a crimson body that sweeps up from a
## narrow keel to a gold belt and leans in to a domed roof, arched windows in gold frames, a crest on the door, the
## body hung between four gold C-springs over a slim perch, open spoked wheels (tall behind, smaller in front), the
## driver's box under a fringed cloth, lamps, corner finials, a crown and the pole.
static func _carriage(root: Node3D, c: Vector3) -> void:
	var wood := ModelKit.paint(DecorModel.DARK_WOOD)
	var cloth := ModelKit.paint(CLOTH, 0.35)
	for z: float in [-0.31, 0.31]:
		_wheel(root, c + Vector3(-0.44, 0.27, z), 0.27)
		_wheel(root, c + Vector3(0.46, 0.19, z), 0.19)
	DecorModel.rod(root, c + Vector3(-0.44, 0.27, -0.31), c + Vector3(-0.44, 0.27, 0.31), 0.02, wood)
	DecorModel.rod(root, c + Vector3(0.46, 0.19, -0.31), c + Vector3(0.46, 0.19, 0.31), 0.02, wood)
	DecorModel.rod(root, c + Vector3(-0.44, 0.27, 0), c + Vector3(0.0, 0.16, 0), 0.022, wood)   # the perch, dipping
	DecorModel.rod(root, c + Vector3(0.0, 0.16, 0), c + Vector3(0.46, 0.19, 0), 0.022, wood)
	var b := c + Vector3(-0.04, 0.2, 0)
	_loft(root, b, [Vector3(0.0, 0.1, 0.08), Vector3(0.025, 0.2, 0.14), Vector3(0.08, 0.285, 0.2),
		Vector3(0.16, 0.325, 0.23), Vector3(0.22, 0.335, 0.238), Vector3(0.3, 0.325, 0.232), Vector3(0.44, 0.305, 0.22),
		Vector3(0.5, 0.3, 0.215)], cloth)
	_loft(root, b, [Vector3(0.205, 0.343, 0.246), Vector3(0.235, 0.343, 0.246)], _gold())   # the belt
	_loft(root, b, [Vector3(0.495, 0.325, 0.24), Vector3(0.525, 0.325, 0.24)], _gold())   # the eave
	_loft(root, b, [Vector3(0.52, 0.31, 0.225), Vector3(0.56, 0.28, 0.2), Vector3(0.6, 0.2, 0.14),
		Vector3(0.625, 0.09, 0.06)], ModelKit.paint(CLOTH.darkened(0.3), 0.3))
	ModelKit.ball(root, b + Vector3(0, 0.63, 0), 0.06, cloth, Vector3(1.3, 0.5, 1.3), true)   # the crown's cushion
	_crown(root, b + Vector3(0, 0.65, 0), 0.06)
	for x: float in [-0.25, 0.25]:
		for z: float in [-0.17, 0.17]:
			ModelKit.ball(root, b + Vector3(x, 0.55, z), 0.028, _gold(), Vector3(1, 1.5, 1), true)
	var glass := ModelKit.paint(Color("#3b5876"), 0.6)
	for z: float in [-1.0, 1.0]:
		for pane: Array in [[0.0, 0.085, 0.228], [-0.2, 0.06, 0.2], [0.2, 0.06, 0.2]]:   # (along, half width, out)
			var at := b + Vector3(float(pane[0]), 0.37, z * float(pane[2]))
			var wide := float(pane[1])
			ModelKit.ball(root, at, wide + 0.016, _gold(), Vector3(1.0, 1.25, 0.22), true)
			ModelKit.ball(root, at + Vector3(0, 0, z * 0.006), wide, glass, Vector3(1.0, 1.25, 0.22), true)
		ModelKit.ball(root, b + Vector3(0, 0.13, z * 0.222), 0.05, _gold(), Vector3(1.0, 1.2, 0.25), true)   # the crest
		ModelKit.ball(root, b + Vector3(0, 0.135, z * 0.232), 0.03, ModelKit.paint(CLOTH), Vector3(1.0, 1.2, 0.25), true)
		ModelKit.ball(root, b + Vector3(0.1, 0.25, z * 0.24), 0.014, _gold())   # the door's handle
		DecorModel.rod(root, b + Vector3(0.3, 0.4, z * 0.2), b + Vector3(0.36, 0.44, z * 0.23), 0.008, _gold())
		ModelKit.cylinder(root, b + Vector3(0.36, 0.43, z * 0.23), 0.02, 0.02, _gold(), 0.028, 8)
		ModelKit.ball(root, b + Vector3(0.36, 0.485, z * 0.23), 0.032, DecorModel.lamp_glass(Color("#ffd36a")),
			Vector3(1, 1.3, 1), true)
		ModelKit.cylinder(root, b + Vector3(0.36, 0.52, z * 0.23), 0.03, 0.03, _gold(), 0.004, 8)
		for end: Array in [[-0.44, 0.27, -1.0], [0.42, 0.19, 1.0]]:   # a C-spring at each corner
			var foot := c + Vector3(float(end[0]), float(end[1]) + 0.02, z * 0.17)
			var turn := float(end[2])
			var from := foot
			for k in 7:
				var a := -PI / 2.0 + (k + 1) * 0.5
				var to := foot + Vector3(turn * 0.085 * cos(a), 0.085 + 0.085 * sin(a) + k * 0.012, 0)
				DecorModel.rod(root, from, to, 0.013, _gold())
				from = to
	var box := c + Vector3(0.44, 0.36, 0)   # the driver's box under its cloth
	DecorModel.rod(root, c + Vector3(0.46, 0.19, 0), box, 0.022, wood)
	_loft(root, box, [Vector3(0.0, 0.11, 0.17), Vector3(0.1, 0.1, 0.16), Vector3(0.135, 0.085, 0.14)], cloth)
	_loft(root, box, [Vector3(-0.012, 0.115, 0.175), Vector3(0.012, 0.115, 0.175)], _gold())
	ModelKit.box(root, box + Vector3(0.1, -0.1, -0.13), box + Vector3(0.17, -0.08, 0.13), wood)   # the footboard
	DecorModel.rod(root, box + Vector3(0.1, 0.0, 0), box + Vector3(0.15, -0.09, 0), 0.014, wood)
	ModelKit.box(root, c + Vector3(-0.56, 0.3, -0.14), c + Vector3(-0.43, 0.32, 0.14), wood)   # the footmen's step
	DecorModel.rod(root, c + Vector3(0.46, 0.19, 0), c + Vector3(0.98, 0.12, 0), 0.018, ModelKit.paint(DecorModel.WOOD))
	ModelKit.ball(root, c + Vector3(0.98, 0.12, 0), 0.028, _gold(), Vector3.ONE, true)


## A tiered fountain in the castle's stone: a wide walled basin, a turned pedestal, two bowls one over the other,
## each spilling into the one below, a line of gold on every rim and a crown at the top with its jet.
static func _fountain(root: Node3D, _fp: Vector2i, c: Vector3) -> void:
	var smooth := ModelKit.paint(MASON.lightened(0.15))
	var rim := ModelKit.paint(MASON.lightened(0.12))
	DecorModel.lathe(root, c, [Vector2(0.92, 0.0), Vector2(0.92, 0.04), Vector2(0.86, 0.05)], 24, rim)
	_round_masonry(root, c, 0.86, 0.04, 0.22, 20, _rng("golden_fountain"))   # not-ui
	DecorModel.lathe(root, c, [Vector2(0.9, 0.22), Vector2(0.9, 0.26), Vector2(0.74, 0.26), Vector2(0.74, 0.1)], 24, rim)
	ModelKit.cylinder(root, c + Vector3(0, 0.1, 0), BASIN_WATER, 0.13, ModelKit.water(), -1.0, 24)
	_gold_ring(root, c, 0.262, 0.855, 0.885, 24)
	DecorModel.lathe(root, c, [Vector2(0.17, 0.1), Vector2(0.17, 0.3), Vector2(0.1, 0.34), Vector2(0.07, 0.5),
		Vector2(0.1, 0.6), Vector2(0.4, 0.68), Vector2(0.44, 0.74), Vector2(0.4, 0.74), Vector2(0.36, 0.7),
		Vector2(0.0, 0.69)], 16, smooth)
	ModelKit.cylinder(root, c + Vector3(0, 0.7, 0), BOWL_WATER, 0.03, ModelKit.water(), -1.0, 16)
	_gold_ring(root, c, 0.742, 0.4, 0.445, 16)
	DecorModel.lathe(root, c, [Vector2(0.07, 0.7), Vector2(0.05, 0.86), Vector2(0.08, 0.92), Vector2(0.22, 0.97),
		Vector2(0.25, 1.02), Vector2(0.22, 1.02), Vector2(0.2, 0.99), Vector2(0.0, 0.98)], 14, smooth)
	ModelKit.cylinder(root, c + Vector3(0, 0.99, 0), 0.2, 0.025, ModelKit.water(), -1.0, 14)
	_gold_ring(root, c, 1.022, 0.22, 0.255, 14)
	ModelKit.cylinder(root, c + Vector3(0, 0.99, 0), 0.035, 0.1, smooth, 0.025, 8)
	_crown(root, c + Vector3(0, 1.09, 0), 0.055)
	DecorMotion.spray(root, c + Vector3(0, 1.17, 0), DecorMotion.JET)
	DecorMotion.spill(root, c, [[TOP_FALL, BOWL_WATER - RINGS_IN], [BOWL_FALL, BASIN_WATER - 2.0 * RINGS_IN]])


## The stone arch (its rounded stones, pale keystone and ivy) in the castle's stone, a gold crest and a crown over
## its keystone, a crimson banner on each post, and a clipped hedge running out a tile each way, a ball at its end.
static func _arch(root: Node3D, c: Vector3, id: String) -> void:
	var rng := _rng(id)
	DecorModel._arch(root, c, "stone_arch", STONE, LEAF)
	var top := DecorModel.ARCH_SPRING + 0.035 + 0.5
	ModelKit.ball(root, c + Vector3(0, top - 0.1, 0), 0.085, _gold(), Vector3(1.7, 1.0, 1.0), true)   # the crest
	_crown(root, c + Vector3(0, top + 0.02, 0), 0.07)
	var body := ModelKit.paint(LEAF.darkened(0.28))
	var thick := LinkModels.HEDGE_HALF
	for side: float in [-1.0, 1.0]:
		ModelKit.box(root, c + Vector3(0.088, 0.36, side * 0.36), c + Vector3(0.098, 0.74, side * 0.5),
			ModelKit.paint(CLOTH))
		ModelKit.box(root, c + Vector3(0.086, 0.7, side * 0.355), c + Vector3(0.1, 0.725, side * 0.505), _gold())
		var from := side * 0.5
		var to := side * 1.42
		ModelKit.box(root, c + Vector3(-thick, 0, minf(from, to)), c + Vector3(thick, HEDGE_TALL, maxf(from, to)), body)
		ModelKit.box(root, c + Vector3(-thick + 0.04, HEDGE_TALL, minf(from, to)), c + Vector3(thick - 0.04,
			HEDGE_TALL + 0.045, maxf(from, to)), ModelKit.paint(LEAF.darkened(0.08)))
		ModelKit.box(root, c + Vector3(-thick - 0.01, 0, minf(from, to)), c + Vector3(thick + 0.01, 0.07, maxf(from, to)),
			ModelKit.paint(LEAF.darkened(0.3)), false)
		ModelKit.ball(root, c + Vector3(0, HEDGE_TALL + 0.1, side * 1.36), 0.15, ModelKit.paint(LEAF.darkened(0.2)),
			Vector3.ONE, true)
		for k in 12:   # tufts and a flower here and there, as along a hedge
			var at := c + Vector3((1.0 if k % 2 else -1.0) * thick, rng.randf_range(0.12, HEDGE_TALL - 0.06),
				side * rng.randf_range(0.56, 1.34))
			ModelKit.facet_ball(root, at, rng.randf_range(0.035, 0.05), ModelKit.paint(LEAF.darkened(0.12 + rng.randf() *
				0.14)), Vector3(0.45, 1.0, 1.2))
			if k % 4 == 1:
				ModelKit.ball(root, at + Vector3(signf(at.x - c.x) * 0.015, 0.03, 0.02), 0.024,
					ModelKit.paint(Color("#f0e08a") if k % 8 == 1 else Color("#e8708a")))
