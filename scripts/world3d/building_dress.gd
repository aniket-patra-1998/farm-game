class_name BuildingDress
extends RefCounted
## What makes a building a place and says what it is for (the storybook look, data/building_models.json
## `features`): the ground it stands on (a soft shade round its foot and a worn path to its door) and the one
## thing of its trade: a mill's round tower and turning sails, a bakery's brick oven, a winery's great
## cask, a spa's steaming pool, a barn's hay rack and milk cans, a coop's perch and feeder, a house's bench
## and woodpile. One bold thing each, not many small ones. BuildingModel builds the block, roof, door and
## windows and calls this for the rest.

const STONE := Color("#9b958a")
const WOOD := Color("#8a5a36")
const DARK_WOOD := Color("#5a3a24")
const IRON := Color("#2e2e2e")
const HAY := Color("#e2c25a")
const BURLAP := Color("#c9ad78")
const BRICK := Color("#a6533c")
const LEAF := Color("#4a8f36")
const PATH_REACH := 0.55   # the worn earth runs this far from a door at most (the Barn's ran 1.7 tiles: a mud patch)
const PATH_STONE := Color("#b7b0a2")   # the door's step and the stones of its path
const STEP_HIGH := 0.06       # the step at a door: how high, and how far it stands out from the wall
const STEP_DEEP := 0.11
const PATH_STONES := 4        # at most this many stones in a path, and no fewer than..
const PATH_FEWEST := 2        # ..this many, or none..
const PATH_STRIDE := 0.15     # ..one every this far..
const PATH_SLAB := Vector2(0.17, 0.11)   # ..each this wide and deep, and..
const PATH_SLAB_HIGH := 0.022            # ..this proud of the ground
const PATH_SHRINK := 0.07     # each stone this much smaller than the one before
const PATH_OFF := 0.025       # how far a stone sits off the line, and how far it is turned
const PATH_TURN := 0.22
const CREAM := Color("#f3eee2")
const BAKED := Color("#c98b4a")
const SHADE_OUT := 0.3        # the shade round a building's foot reaches this far past its walls..
const SHADE_LIFT := 0.014     # it lies this far above the ground (over a yard's floor)
const GOLDEN := 2.39996
## Every feature this dressing builds (`feature`); BuildingModel builds the rest.
const FEATURES: Array[String] = ["sacks", "crates", "cask", "oven", "emblem", "crown", "sails", "chute",
	"press", "pour", "boiler", "jet", "rack", "hay_rack",
	"milk_cans", "perch", "feeder", "bench", "woodpile"]
const GOLD := Color("#f2c14e")
const SHOE_IRON := Color("#7d8388")   # a horseshoe's worn iron
const SHOE_R := 0.032                 # its toe's half width, and how far back its heels run
const SHOE_HEEL := 0.02
const GRAIN := Color("#e8b93c")
## The features that can be a crafting building's animated part: each is a thing you can see when it stands still.
const MACHINES: Array[String] = ["sails", "chute", "oven", "chimney", "press", "pour", "boiler", "jet"]
const ANIMATED := "animated"  # a feature's `part`: it moves while the building is crafting, and only then
const STORAGE := "storage"    # a feature's `part`: it shows how full the building is, in FILLS looks
const FILLS := 4              # empty, a quarter, half and full
const FULL := 3
const CHUTE_LONG := 0.7       # a grain chute: how long its spout is..
const CHUTE_TILT := 0.55       # ..how steeply it runs down (radians)..
const CHUTE_HIGH := 0.42       # ..and how high its mouth is over the ground
const TABLE := Vector3(0.22, 0.2, 0.11)   # a table of goods: half its length, its height and half its width
const RACK_WIDE := 0.4
const RACK_TALL := 0.52
const GAUGE_WIDE := 0.11
const GRAPE := Color("#6a3a8f")
const STAR_R := 0.24          # a maxed building's star: its radius when its numbers give none
const LOWER_TAPER := 0.86     # a two-storey tower: how wide its lower storey's top is, as a share of its foot..
const UPPER_FOOT := 0.64      # ..and its upper storey's foot..
const UPPER_TOP := 0.5        # ..and top
const LOWER_ROOF := 0.22      # the height of the pent roof between the two
const TOWER_SIDES := 14       # a round tower's sides
const TOWER_TAPER := 0.7      # how wide its top is, as a share of its foot
const CAP_SIDES := 18         # a tower cap's dome: how round it is
const CAP_EAVE := 0.05        # and the dark eave under it
const SAIL_SPEED := 0.55      # how fast a windmill's sails turn (radians a second)
const SAIL_WIDE := 0.27       # a windmill sail's width, as a share of its length



## The ground a building stands on: a soft shade round its foot (it sits on the earth), a worn path from its
## door to the edge of its plot when it has no yard.
static func ground(ctx: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var lo: Vector3 = ctx["lo"]
	var hi: Vector3 = ctx["hi"]
	var fw: float = ctx["fw"]
	var fd: float = ctx["fd"]
	var spec: Dictionary = ctx["spec"]
	if lo.y <= 0.0:
		var a := Vector2(maxf(lo.x - SHADE_OUT, 0.02), maxf(lo.z - SHADE_OUT, 0.02))
		var b := Vector2(minf(hi.x + SHADE_OUT * 1.5, fw - 0.02), minf(hi.z + SHADE_OUT * 1.5, fd - 0.02))
		shade_pool(root, Vector3((a.x + b.x) / 2.0, 0, (a.y + b.y) / 2.0), b - a)
	var yard := false
	for f: Dictionary in spec.get("features", []):
		yard = yard or str(f.get("type", "")) in ["yard", "porch"]
	var door: Dictionary = spec.get("door", {})
	var x := (lo.x + hi.x) / 2.0
	if not yard and str(door.get("style", "barn")) != "none" and fd - hi.z > 0.25:
		# The way in, laid not worn: a stone step at the door and flat stones set one after another out to the
		# plot's edge, each a little off the line and turned, as a hand lays them.
		var reach := minf(fd - hi.z - 0.06, PATH_REACH)
		var w := float(door.get("w", 0.28)) * float(ctx["bw"]) / 0.7 + 0.08
		var stone := ModelKit.surface(PATH_STONE, "stone", 0.3)
		ModelKit.box(root, Vector3(x - w / 2.0, 0, hi.z), Vector3(x + w / 2.0, STEP_HIGH, hi.z + STEP_DEEP), stone)
		var stones := clampi(int((reach - STEP_DEEP) / PATH_STRIDE), 0, PATH_STONES)
		if stones < PATH_FEWEST:   # (one stone alone reads as rubble: a short plot gets the step only)
			stones = 0
		for k in stones:
			var half := Vector3(PATH_SLAB.x, PATH_SLAB_HIGH, PATH_SLAB.y) * (1.0 - PATH_SHRINK * k) / 2.0
			var slab := ModelKit.box(root, -half, half, stone, false)
			if slab != null:
				var side := 1.0 if k % 2 == 0 else -1.0
				slab.position = Vector3(x + side * PATH_OFF, half.y, hi.z + STEP_DEEP + PATH_STRIDE * (k + 0.6))
				slab.rotation.y = side * PATH_TURN


## A small round thing (a berry, a grape, a flower's head): a ball of few faces, since there are many.
static func bead(root: Node3D, at: Vector3, r: float, mat: Material, scale := Vector3.ONE) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = r * 2.0
	mesh.radial_segments = 5
	mesh.rings = 2
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	mi.scale = scale
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # (too small for its shadow to show)
	root.add_child(mi)
	return mi


## A soft dark patch on the ground, `size` across, centred on `at` (x, z): where a building blocks the sky. Left
## out of the bake (it is drawn blended), casts no shadow.
static func shade_pool(parent: Node3D, at: Vector3, size: Vector2) -> MeshInstance3D:
	var mesh := PlaneMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = ModelKit.shade_material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(at.x, SHADE_LIFT, at.z)
	mi.set_meta(ModelKit.KEEP, true)
	parent.add_child(mi)
	return mi


## Builds feature `f` if it is one of the dressing's own, and says whether it was.
static func feature(ctx: Dictionary, f: Dictionary) -> bool:
	if CoopDress.PARTS.has(f.get("type")):
		CoopDress.feature(ctx, f)
		return true
	var root: Node3D = ctx["root"]
	var fw: float = ctx["fw"]
	var fd: float = ctx["fd"]
	var c: Vector3 = ctx["centre"]
	var lo: Vector3 = ctx.get("lo", c)
	var hi: Vector3 = ctx.get("hi", c)
	var spot: Array = f.get("at", [])
	var at := Vector3(float(spot[0]) * fw, 0, float(spot[1]) * fd) if spot.size() == 2 \
		else Vector3(minf(hi.x + 0.3, fw - 0.22), 0, minf(hi.z + 0.25, fd - 0.2))
	match str(f.get("type", "")):
		"sacks":
			# Feed sacks stacked by the wall: two rows and one thrown on top, each a full bag with its tied ears, one
			# with its mark showing.
			var n := int(f.get("count", 5))
			for k in n:
				var layer := 0 if k < 3 else (1 if k < 5 else 2)
				var along: float = (float(k) if k < 3 else (k - 2.5 if k < 5 else 1.0)) - 1.0
				var bag := Node3D.new()
				bag.position = at + Vector3(along * 0.2, 0.115 * layer, 0.02 * (k % 2))
				bag.rotation.y = 0.16 * (k % 3 - 1)
				root.add_child(bag)
				var cloth := ModelKit.paint(Color("#d8bd84").darkened(0.07 * (k % 3)))
				ModelKit.box(bag, Vector3(-0.09, 0, -0.13), Vector3(0.09, 0.105, 0.13), cloth)
				ModelKit.box(bag, Vector3(-0.075, 0.105, -0.11), Vector3(0.075, 0.125, 0.11), cloth, false)
				for ear: float in [-0.07, 0.07]:
					ModelKit.box(bag, Vector3(ear - 0.02, 0.06, 0.13), Vector3(ear + 0.02, 0.1, 0.155), cloth, false)
				if k == n - 1 or k == 1:
					ModelKit.box(bag, Vector3(-0.06, 0.03, 0.131), Vector3(0.06, 0.075, 0.134),
						ModelKit.paint(Color.html(str(f.get("mark", "#c0392b")))), false)
		"crates":
			var fruit := Color.html(str(f.get("color", "#d93b30")))
			for k in int(f.get("count", 2)):
				var p := at + Vector3(0.2 * k, 0.0, 0.05 * (k % 2))
				ModelKit.tub(root, p + Vector3(-0.09, 0, -0.07), p + Vector3(0.09, 0.11, 0.07), 0.015,
					ModelKit.surface(WOOD.lightened(0.1), "boards", 0.2))
				for b in 6:
					bead(root, p + Vector3(-0.05 + 0.05 * (b % 3), 0.11, -0.03 + 0.06 * (b / 3)), 0.03,
						ModelKit.paint(fruit.darkened(0.06 * (b % 2)), 0.3))
		"cask":
			# One great cask on its side beside the building, on a cradle, its head and tap toward you.
			var r := float(f.get("r", 0.36))
			var p := Vector3(minf(hi.x + r + 0.1, fw - r - 0.04), r + 0.05, lerpf(lo.z, hi.z, float(f.get("z", 0.6))))
			var oak := ModelKit.surface(Color("#8a5530"), "boards", 0.2)
			for side: float in [-1.0, 1.0]:
				# (two halves, each widest at the middle: a cask bulges)
				var half := ModelKit.cylinder(root, Vector3.ZERO, r, r * 0.85, oak, r * 0.82, 12)
				half.rotation.x = side * PI / 2.0
				half.position = p + Vector3(0, 0, side * r * 0.425)
				var hoop := ModelKit.cylinder(root, Vector3.ZERO, r * 0.885 + 0.012, 0.04, ModelKit.paint(IRON, 0.4),
					-1.0, 12)
				hoop.rotation.x = PI / 2.0
				hoop.position = p + Vector3(0, 0, side * r * 0.55)
				ModelKit.box(root, Vector3(p.x - r * 0.8, 0, p.z + side * r * 0.5 - 0.04),
					Vector3(p.x + r * 0.8, r * 0.3, p.z + side * r * 0.5 + 0.04), ModelKit.paint(DARK_WOOD))
			var head := ModelKit.cylinder(root, Vector3.ZERO, r * 0.74, 0.02, ModelKit.paint(Color("#b98552")), -1.0,
				12)
			head.rotation.x = PI / 2.0
			head.position = p + Vector3(0, 0, r * 0.85)
			var tap := ModelKit.cylinder(root, Vector3.ZERO, 0.03, 0.1, ModelKit.paint(IRON, 0.4), -1.0, 6)
			tap.rotation.x = PI / 2.0
			tap.position = p + Vector3(0, -r * 0.45, r * 0.85 + 0.05)
			if str(f.get("part", "")) == STORAGE:
				# How full it is shows in the kegs drawn off it, standing before its head: one, then two, then three
				# with a fourth on top and wine pooled under the tap.
				var row := p.z + r * 0.85 + 0.2
				for held in range(1, FILLS):
					for k in mini(held, FULL):
						_keg(when(ctx, "fill", held), Vector3(p.x + (k - 1) * 0.21, 0, row))
				_keg(when(ctx, "fill", FULL), Vector3(p.x - 0.105, 0.2, row))
				ModelKit.cylinder(when(ctx, "fill", FULL), Vector3(p.x + 0.16, 0, row + 0.16), 0.15, 0.012,
					ModelKit.paint(GRAPE), 0.13, 10)
		"emblem":
			# The sign of its trade on a round plaque high on the front gable: a loaf, a bunch of grapes, a bone.
			var up_lo: Vector3 = ctx.get("upper_lo", lo)
			var up_hi: Vector3 = ctx.get("upper_hi", hi)
			var roof_top: float = ctx.get("top", up_hi.y)
			var e := Vector3((up_lo.x + up_hi.x) / 2.0, up_hi.y + (roof_top - up_hi.y) * float(f.get("up", 0.3)),
				up_hi.z)
			var size := float(f.get("r", 0.22))   # (the plaque's radius; a small building gives a smaller one)
			var plaque := ModelKit.cylinder(root, Vector3.ZERO, size, 0.03, ModelKit.paint(CREAM), -1.0, 12)
			plaque.rotation.x = PI / 2.0
			plaque.position = e + Vector3(0, 0, 0.015)
			if str(f.get("icon", "loaf")) == "bone":   # (a Dog House's)
				var bone := ModelKit.paint(CREAM)
				var k := size / 0.22
				var long := ModelKit.box(root, Vector3(-0.1, -0.03, 0) * k, Vector3(0.1, 0.03, 0.05) * k, bone, false)
				long.position = e + Vector3(0, 0, 0.03)
				long.rotation.z = 0.35
				for end in [-1.0, 1.0]:
					for knob in [-1.0, 1.0]:
						var knuckle := Vector3(end * 0.1, knob * 0.035, 0).rotated(Vector3.BACK, 0.35) * k
						bead(root, e + knuckle + Vector3(0, 0, 0.055 * k), 0.045 * k, bone)
				plaque.material_override = ModelKit.paint(Color("#7a4a2e"))   # (a dark board, so the bone shows)
			elif str(f.get("icon", "loaf")) == "grapes":
				for k in 6:
					var row := 0 if k < 3 else (1 if k < 5 else 2)
					var across := (k - 1.0) if row == 0 else ((k - 3.5) if row == 1 else 0.0)
					bead(root, e + Vector3(across * 0.085, 0.03 - row * 0.075, 0.05), 0.05, ModelKit.paint(GRAPE))
				bead(root, e + Vector3(0.03, 0.11, 0.045), 0.05, ModelKit.paint(LEAF), Vector3(1.3, 0.6, 0.5))
			else:
				bead(root, e + Vector3(0, 0, 0.04), 0.15, ModelKit.paint(BAKED), Vector3(1.0, 0.62, 0.42))
				for k in 3:
					var cut := ModelKit.box(root, Vector3(-0.011, -0.05, 0), Vector3(0.011, 0.05, 0.012),
						ModelKit.paint(CREAM), false)
					cut.position = e + Vector3(-0.07 + 0.07 * k, 0.012, 0.094)
					cut.rotation.z = -0.5
		"crown":
			# What a maxed building wears: a band of gold round the top of its walls. Its gold star is not part
			# of its model: one star floats over every such building, drawn for the whole farm at once
			# (CrownStars). The model only marks where: a part named for the star's size at the top of its roof.
			var gold := ModelKit.gold(GOLD)
			var w_lo: Vector3 = ctx.get("upper_lo", lo)
			var w_hi: Vector3 = ctx.get("upper_hi", hi)
			var band := w_hi.y - BuildingModel.FRIEZE - 0.09
			if ctx.has("tower_top"):
				var tr: float = ctx["tower_top"]
				ModelKit.cylinder(root, Vector3(c.x, band - 0.03, c.z), tr + 0.055, 0.09, gold, tr + 0.05, TOWER_SIDES)
			else:
				ModelKit.box(root, Vector3(w_lo.x - 0.022, band, w_lo.z - 0.022), Vector3(w_hi.x + 0.022, band + 0.08,
					w_hi.z + 0.022), gold)
			if f.get("star", true):   # (false: something else stands on its roof, as the Barn's badge does)
				var mark := Node3D.new()
				mark.name = "%s_%d" % [CrownStars.MARK, roundi(float(f.get("r", STAR_R)) * 100.0)]
				mark.position = Vector3((w_lo.x + w_hi.x) / 2.0 + float(f.get("shift", 0.0)),
					float(ctx.get("top", w_hi.y)), (w_lo.z + w_hi.z) / 2.0)
				mark.set_meta(ModelKit.KEEP, true)
				root.add_child(mark)
		"vip_badge":
			VipBadge.build(ctx, lo, hi)
		"boiler":
			# A copper boiler on a stone bed beside the bath, a pipe out of its top. While the building works, the
			# pool it heats steams (`pool`: where, as shares of the plot).
			var copper := ModelKit.paint(Color("#c9793a"), 0.6)
			ModelKit.cylinder(root, at, 0.22, 0.08, ModelKit.surface(STONE, "stone", 0.2), 0.2, 10)
			ModelKit.cylinder(root, at + Vector3(0, 0.08, 0), 0.16, 0.32, copper, -1.0, 10)
			ModelKit.ball(root, at + Vector3(0, 0.4, 0), 0.16, copper, Vector3(1, 0.6, 1), true)
			for band: float in [0.14, 0.32]:
				ModelKit.cylinder(root, at + Vector3(0, band, 0), 0.166, 0.028, ModelKit.paint(IRON, 0.4), -1.0, 10)
			ModelKit.cylinder(root, at + Vector3(0, 0.46, 0), 0.035, 0.22, copper, -1.0, 6)
			ModelKit.box(root, at + Vector3(-0.055, 0.1, 0.15), at + Vector3(0.055, 0.21, 0.168), ModelKit.paint(IRON))
			var pool: Array = f.get("pool", [])
			DecorMotion.effect(when(ctx, "working", true), "steam", Vector3(float(pool[0]) * fw, 0.12,
				float(pool[1]) * fd) if pool.size() == 2 else at + Vector3(0, 0.7, 0))
		"jet":
			# A fountain in the pool: a stone bowl on a stem, and its jet while the building works.
			var marble := ModelKit.surface(STONE.lightened(0.2), "plaster", 0.1)
			ModelKit.cylinder(root, at, 0.05, 0.2, marble, 0.04, 8)
			ModelKit.cylinder(root, at + Vector3(0, 0.2, 0), 0.06, 0.05, marble, 0.14, 10)
			DecorMotion.effect(when(ctx, "working", true), "jet", at + Vector3(0, 0.27, 0))
		"sails":
			# A windmill's sails on its tower's top storey or (`"on": "lower"`) its lower one. One set faces the
			# camera. Two stand on opposite sides: the top one over the door, on the left as you see it, and the
			# lower one on the right. A broken set never turns.
			var hubs: Dictionary = ctx.get("hubs", {})
			if hubs.is_empty():
				return true
			var low := str(f.get("on", "top")) == "lower"
			var twin := false
			for other: Dictionary in (ctx["spec"] as Dictionary).get("features", []):
				twin = twin or (str(other.get("type", "")) == "sails" and str(other.get("on", "top")) == "lower")
			var face := Vector3(1, 0, 0) if low else (Vector3(0, 0, 1) if twin else Vector3(1, 0, 1).normalized())
			var hub: Vector2 = hubs["lower" if low else "top"]
			var hub_at := c + face * hub.x + Vector3(0, hub.y, 0)
			var reach := float(f.get("reach", 0.7))
			var stripe := Color.html(str(f.get("stripe", "#" + CREAM.to_html(false))))
			# (the shaft they hang on stands whatever the state)
			var shaft := ModelKit.cylinder(root, Vector3.ZERO, 0.04, 0.3, ModelKit.paint(DARK_WOOD), -1.0, 8)
			shaft.position = hub_at - face * 0.13
			shaft.rotation = Vector3(PI / 2.0, atan2(face.x, face.z), 0)
			if bool(f.get("broken", false)) or str(f.get("part", "")) != ANIMATED:
				sails(root, hub_at, face, reach, false, bool(f.get("broken", false)), stripe)
			else:
				# (turning while the building works, standing still otherwise: a set for each state)
				sails(when(ctx, "working", true), hub_at, face, reach, true, false, stripe)
				sails(when(ctx, "working", false), hub_at, face, reach, false, false, stripe)
		"chute":
			# A grain chute from the mill down to an open bin; grain runs from it while the building works.
			var boards := ModelKit.surface(WOOD, "boards", 0.2)
			ModelKit.tub(root, at + Vector3(-0.17, 0, -0.17), at + Vector3(0.17, 0.2, 0.17), 0.02, boards,
				ModelKit.paint(GRAIN))
			var toward := Vector3(c.x - at.x, 0, c.z - at.z).normalized()
			# (a trough: a floor and two sides, running down from the mill's wall to over the bin)
			var run := Vector3(0, sin(CHUTE_TILT), 0) + toward * cos(CHUTE_TILT)
			for part: Array in [[-0.08, 0.08, -0.02, 0.02], [-0.1, -0.07, -0.02, 0.07], [0.07, 0.1, -0.02, 0.07]]:
				var board := ModelKit.box(root, Vector3(part[0], part[2], -CHUTE_LONG / 2.0), Vector3(part[1], part[3],
					CHUTE_LONG / 2.0), boards)
				board.rotation = Vector3(-CHUTE_TILT, atan2(toward.x, toward.z), 0)
				board.position = at + Vector3(0, CHUTE_HIGH, 0) + run * CHUTE_LONG / 2.0 + board.basis * Vector3(
					(float(part[0]) + float(part[1])) / 2.0, (float(part[2]) + float(part[3])) / 2.0, 0)
			DecorMotion.effect(when(ctx, "working", true), "grain", at + Vector3(0, CHUTE_HIGH, 0))
		"press":
			# A wine press: a slatted tub on a stone bed, a screw up its middle, and the bar that turns it while
			# the building works.
			ModelKit.cylinder(root, at, 0.27, 0.07, ModelKit.surface(STONE, "stone", 0.2), 0.25, 10)
			ModelKit.cylinder(root, at + Vector3(0, 0.07, 0), 0.2, 0.26, ModelKit.surface(WOOD, "boards", 0.2), 0.22, 10)
			for hoop: float in [0.12, 0.27]:
				ModelKit.cylinder(root, at + Vector3(0, hoop, 0), 0.225, 0.03, ModelKit.paint(IRON, 0.4), -1.0, 10)
			ModelKit.cylinder(root, at + Vector3(0, 0.33, 0), 0.19, 0.02, ModelKit.paint(GRAPE.darkened(0.2)), -1.0, 10)
			ModelKit.cylinder(root, at + Vector3(0, 0.33, 0), 0.03, 0.34, ModelKit.paint(DARK_WOOD), -1.0, 6)
			_turns(when(ctx, "working", true), at + Vector3(0, 0.6, 0), _press_bar(), true, 1.1)
			_turns(when(ctx, "working", false), at + Vector3(0, 0.6, 0), _press_bar(), false, 1.1)
		"pour":
			# A keg on a stand with a pail under its tap; the wine runs while the building works.
			var keg := ModelKit.cylinder(root, Vector3.ZERO, 0.13, 0.3, ModelKit.surface(Color("#8a5530"), "boards", 0.2),
				-1.0, 10)
			keg.rotation.x = PI / 2.0
			keg.position = at + Vector3(0, 0.36, 0)
			for leg: float in [-0.1, 0.1]:
				ModelKit.box(root, at + Vector3(-0.13, 0, leg - 0.025), at + Vector3(0.13, 0.25, leg + 0.025),
					ModelKit.paint(DARK_WOOD))
			ModelKit.box(root, at + Vector3(-0.015, 0.29, 0.15), at + Vector3(0.015, 0.33, 0.22), ModelKit.paint(IRON, 0.4))
			ModelKit.tub(root, at + Vector3(-0.08, 0, 0.13), at + Vector3(0.08, 0.12, 0.29), 0.015,
				ModelKit.surface(WOOD.lightened(0.1), "boards", 0.2), ModelKit.paint(GRAPE.darkened(0.25)))
			DecorMotion.effect(when(ctx, "working", true), "pour", at + Vector3(0, 0.29, 0.21))
		"rack":
			# A stall of goods by the building, facing you, under a little roof in the building's colour: a
			# storage part. Its three shelves fill from the bottom as the building fills, and a full one has a
			# crate more on the ground beside it.
			var goods := str(f.get("goods", "loaves"))
			var boards := ModelKit.surface(WOOD.lightened(0.25), "boards", 0.2)
			if str(f.get("style", "stall")) == "table":
				_table(ctx, at, goods, boards)
				return true
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var leg := at + Vector3(corner.x * RACK_WIDE / 2.0, 0, corner.y * 0.08)
				ModelKit.box(root, leg + Vector3(-0.015, 0, -0.015), leg + Vector3(0.015, RACK_TALL, 0.015), boards)
			var roof := ModelKit.box(root, Vector3(-RACK_WIDE / 2.0 - 0.05, -0.012, -0.15), Vector3(RACK_WIDE / 2.0 + 0.05,
				0.012, 0.15), ModelKit.paint(Color.html(str(f.get("color", "#c0392b")))))
			roof.position = at + Vector3(0, RACK_TALL + 0.03, 0.02)
			roof.rotation.x = 0.3
			for k in 3:
				var shelf := at + Vector3(0, 0.07 + k * RACK_TALL * 0.3, 0)
				ModelKit.box(root, shelf + Vector3(-RACK_WIDE / 2.0, 0, -0.08), shelf + Vector3(RACK_WIDE / 2.0, 0.02,
					0.08), boards)
				for held in range(k + 1, FILLS):
					for n in 3:
						_good(when(ctx, "fill", held), shelf + Vector3((n - 1) * RACK_WIDE * 0.3, 0.02, 0.01), goods, n + k)
			var crate := at + Vector3(RACK_WIDE / 2.0 + 0.16, 0, 0.1)
			ModelKit.box(when(ctx, "fill", FULL), crate + Vector3(-0.11, 0, -0.08), crate + Vector3(0.11, 0.08, 0.08),
				ModelKit.paint(WOOD.lightened(0.1)))
			for n in 4:
				_good(when(ctx, "fill", FULL), crate + Vector3(-0.05 + 0.1 * (n % 2), 0.08, -0.03 + 0.06 * (n / 2)),
					goods, n)
		"oven":
			_oven(ctx, f)
		"hay_rack":
			# A hay rack on crossed legs, full, with what the animals pulled out lying under it.
			for end: float in [-0.2, 0.2]:
				for lean: float in [-1.0, 1.0]:
					var leg := ModelKit.box(root, Vector3(-0.015, 0, -0.015), Vector3(0.015, 0.36, 0.015),
						ModelKit.paint(WOOD))
					leg.position = at + Vector3(end, 0, 0)
					leg.rotation.x = 0.5 * lean
			ModelKit.box(root, at + Vector3(-0.24, 0.2, -0.012), at + Vector3(0.24, 0.225, 0.012),
				ModelKit.paint(WOOD))
			ModelKit.ball(root, at + Vector3(0, 0.3, 0), 0.16, ModelKit.paint(HAY), Vector3(1.5, 0.6, 0.75))
			ModelKit.ball(root, at + Vector3(0.05, 0.34, 0.02), 0.1, ModelKit.paint(HAY.lightened(0.1)), Vector3(1.4,
				0.6, 0.8))
			ModelKit.ball(root, at + Vector3(-0.05, 0.02, 0.12), 0.1, ModelKit.paint(HAY.darkened(0.08)), Vector3(1.3,
				0.25, 0.9))
		"milk_cans":
			for k in int(f.get("count", 3)):
				var p := at + Vector3(0.13 * k, 0, 0.05 * (k % 2))
				var tin := ModelKit.paint(Color("#c5ccd1").darkened(0.06 * (k % 2)), 0.6)
				ModelKit.cylinder(root, p, 0.055, 0.16, tin, 0.055, 10)
				ModelKit.cylinder(root, p + Vector3(0, 0.16, 0), 0.055, 0.04, tin, 0.035, 10)
				ModelKit.cylinder(root, p + Vector3(0, 0.2, 0), 0.04, 0.02, tin, 0.045, 10)
		"perch":
			# A roost: two posts and three rungs, a ladder leaning to it.
			for side: float in [-0.16, 0.16]:
				ModelKit.box(root, at + Vector3(side - 0.015, 0, -0.015), at + Vector3(side + 0.015, 0.36, 0.015),
					ModelKit.paint(WOOD))
			for k in 3:
				ModelKit.box(root, at + Vector3(-0.2, 0.1 + 0.11 * k, -0.012 + 0.05 * k), at + Vector3(0.2,
					0.125 + 0.11 * k,
					0.012 + 0.05 * k), ModelKit.paint(WOOD.lightened(0.12)))
		"feeder":
			ModelKit.cylinder(root, at, 0.1, 0.03, ModelKit.paint(Color("#c0392b"), 0.3), 0.1, 10)
			ModelKit.cylinder(root, at + Vector3(0, 0.03, 0), 0.05, 0.13, ModelKit.paint(Color("#d9dcde"), 0.5), 0.06,
				10)
			ModelKit.cylinder(root, at + Vector3(0, 0.16, 0), 0.075, 0.05, ModelKit.paint(Color("#c0392b"), 0.3),
				0.01, 10)
			for k in 7:
				bead(root, at + Vector3(cos(k * GOLDEN) * 0.16, 0.008, sin(k * GOLDEN) * 0.16), 0.012,
					ModelKit.paint(Color("#e8c96a")))
		"bench":
			var x := (lo.x + hi.x) / 2.0 + float(f.get("shift", 0.3)) * (hi.x - lo.x)
			var z := hi.z + 0.1
			var y := BuildingModel.PLINTH if bool(f.get("on_porch", true)) else 0.0
			var plank := ModelKit.surface(WOOD.lightened(0.12), "boards", 0.0)
			ModelKit.box(root, Vector3(x - 0.16, y + 0.1, z - 0.05), Vector3(x + 0.16, y + 0.125, z + 0.06), plank)
			ModelKit.box(root, Vector3(x - 0.16, y + 0.125, z - 0.05), Vector3(x + 0.16, y + 0.26, z - 0.03), plank)
			for side: float in [-0.14, 0.14]:
				ModelKit.box(root, Vector3(x + side - 0.012, y, z - 0.04), Vector3(x + side + 0.012, y + 0.1,
					z + 0.05),
					ModelKit.paint(DARK_WOOD))
		"woodpile":
			# Split logs stacked against the side wall, an axe in the chopping block beside them.
			var x := minf(hi.x + 0.1, fw - 0.12)
			var z0 := float(f.get("z", 0.25)) * (hi.z - lo.z) + lo.z
			for k in 9:
				var row := 0 if k < 4 else (1 if k < 7 else 2)
				var i := k if k < 4 else (k - 4 if k < 7 else k - 7)
				var p := Vector3(x, 0.045 + 0.08 * row, z0 + 0.09 * i + 0.045 * row)
				var cut := ModelKit.cylinder(root, Vector3.ZERO, 0.042, 0.22, ModelKit.surface(Color("#7a5230"),
					"logs", 0.1), -1.0, 6)
				cut.rotation.z = PI / 2.0
				cut.position = p
				ModelKit.cylinder(root, p + Vector3(0.112, -0.004, 0), 0.036, 0.008, ModelKit.paint(Color("#d9b98a")),
					-1.0, 6) \
					.rotation.z = PI / 2.0
			var block := Vector3(minf(x + 0.26, fw - 0.1), 0, z0 + 0.1)
			ModelKit.cylinder(root, block, 0.08, 0.1, ModelKit.surface(Color("#8a6a45"), "logs", 0.2), 0.075, 8)
		_:
			return false
	return true


## A bakery's brick oven built against its side wall: a broad base with an arched mouth and its glow, a
## shoulder, and a tall chimney stepping in to a cap and a pot above the roof; it smokes when baking.
static func _oven(ctx: Dictionary, f: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var lo: Vector3 = ctx["lo"]
	var hi: Vector3 = ctx["hi"]
	var top: float = ctx.get("top", hi.y)
	var brick := ModelKit.surface(Color.html(str(f.get("color", "#a6533c"))), "stone", 0.25)
	var z := lerpf(lo.z, hi.z, float(f.get("z", 0.3)))
	var x := hi.x
	var deep := 0.3
	ModelKit.box(root, Vector3(x, 0, z - 0.24), Vector3(x + deep, 0.5, z + 0.24), brick)
	ModelKit.box(root, Vector3(x, 0.5, z - 0.19), Vector3(x + deep * 0.8, 0.66, z + 0.19), brick)
	# Its mouth: a dark arch on the face the camera sees, a fire glowing in it (the windows' own glass, warm at night).
	ModelKit.box(root, Vector3(x + deep, 0.12, z - 0.11), Vector3(x + deep + 0.008, 0.3, z + 0.11),
		ModelKit.paint(Color("#2a1a12")))
	var arch := ModelKit.cylinder(root, Vector3.ZERO, 0.11, 0.008, ModelKit.paint(Color("#2a1a12")), -1.0, 12)
	arch.rotation.z = PI / 2.0
	arch.position = Vector3(x + deep + 0.004, 0.3, z)
	ModelKit.ball(root, Vector3(x + deep, 0.17, z), 0.07, ModelKit.paint(Color("#ff9a2e"), 0.2), Vector3(0.3, 0.7,
		1.2))
	ModelKit.box(root, Vector3(x + deep - 0.01, 0.42, z - 0.26), Vector3(x + deep + 0.04, 0.46, z + 0.26),
		ModelKit.surface(STONE, "plaster", 0.0))
	var stack_top := maxf(top + 0.22, 1.2)
	ModelKit.box(root, Vector3(x, 0.66, z - 0.12), Vector3(x + 0.22, stack_top, z + 0.12), brick)
	ModelKit.box(root, Vector3(x - 0.025, stack_top, z - 0.145), Vector3(x + 0.245, stack_top + 0.05, z + 0.145),
		ModelKit.surface(STONE, "plaster", 0.0))
	ModelKit.cylinder(root, Vector3(x + 0.11, stack_top + 0.05, z), 0.055, 0.1, ModelKit.paint(Color("#8a4630")),
		0.045, 8)
	# While the building works, its chimney smokes.
	DecorMotion.effect(when(ctx, "working", true), "smoke", Vector3(x + 0.11, stack_top + 0.17, z))


## A round tower for a body (a windmill; `"shape": "tower"` in data/building_models.json): a stone foot, walls
## that taper under a band of trim, and a pointed dome for a cap. With `lower` (a height) it
## has two storeys: a broad lower one under a pent roof, and a slimmer upper one. Each storey has a window.
## Leaves the tower's bounds in ctx as lo, hi and top (tower_top is its radius there, hubs where its "sails"
## features hang), and returns the flat-fronted case its door stands in, as [lo, hi]: a door cannot hang on a
## round wall.
static func tower(ctx: Dictionary) -> Array:
	var root: Node3D = ctx["root"]
	var s: Dictionary = ctx["spec"]
	var body: Dictionary = s["body"]
	var c: Vector3 = ctx["centre"]
	var bh: float = ctx["bh"]
	var r0 := minf(ctx["bw"], ctx["bd"]) / 2.0
	var trim := ModelKit.paint(Color.html(str(s.get("trim", "#f3eee2"))))
	var r: Dictionary = s["roof"]
	var roof_col := Color.html(str(r.get("color", "#8e3b2c")))
	var roof_mat := ModelKit.paint(roof_col)
	var over := float(r.get("overhang", 0.14))
	var wall := ModelKit.surface(ctx["wall"], str(body.get("walls", "plaster")))
	var foot := BuildingModel.PLINTH * 1.5
	ModelKit.cylinder(root, c, r0 + 0.07, foot, ModelKit.surface(STONE, "stone", 0.3), r0 + 0.03, TOWER_SIDES)
	# Each storey: [from, to, its radius at the foot, and at the top].
	var storeys: Array = [[foot * 0.5, bh, r0, r0 * float(body.get("taper", TOWER_TAPER))]]
	var lower := float(body.get("lower", 0.0))
	var low_top := float(body.get("lower_taper", LOWER_TAPER))
	var up_foot := float(body.get("upper_foot", UPPER_FOOT))
	var up_top := float(body.get("upper_top", UPPER_TOP))
	if lower > 0.0:
		storeys = [[foot * 0.5, lower, r0, r0 * low_top], [lower + LOWER_ROOF, bh, r0 * up_foot, r0 * up_top]]
		ModelKit.cylinder(root, c + Vector3(0, lower, 0), r0 * low_top + over, LOWER_ROOF, roof_mat,
			r0 * up_foot, TOWER_SIDES)
	var windows: Array = []
	var r1 := r0
	for storey: Array in storeys:
		var from: float = storey[0]
		var to: float = storey[1]
		var wide: float = storey[2]
		r1 = storey[3]
		ModelKit.cylinder(root, c + Vector3(0, from, 0), wide, to - from, wall, r1, TOWER_SIDES)
		ModelKit.cylinder(root, c + Vector3(0, to - 0.08, 0), r1 + 0.035, 0.08, trim, r1 + 0.03, TOWER_SIDES)
		# A window, in a frame deep enough to stand out of the round wall.
		var size := 0.24 if windows.is_empty() else 0.2
		var at := Vector3(c.x + lerpf(wide, r1, 0.55), lerpf(from, to, 0.55), c.z)
		ModelKit.box(root, at + Vector3(-0.07, -size / 2 - 0.035, -size / 2 - 0.035),
			at + Vector3(0.04, size / 2 + 0.035, size / 2 + 0.035), trim)
		ModelKit.box(root, at + Vector3(0.04, -size / 2, -size / 2), at + Vector3(0.044, size / 2, size / 2),
			ModelKit.glass())
		windows.append({"at": at + Vector3(0.04, 0, 0), "size": size})
	ctx["window_at"] = windows
	# The cap: a smooth dome a little taller than it is wide, over a dark eave, with a ball on its tip.
	var rise := float(r.get("pitch", 1.5)) * r1
	ModelKit.cylinder(root, c + Vector3(0, bh, 0), r1 + over + 0.02, CAP_EAVE, ModelKit.paint(roof_col.darkened(0.25)),
		-1.0, CAP_SIDES)
	var dome := MeshInstance3D.new()
	var round := SphereMesh.new()
	round.is_hemisphere = true
	round.radius = r1 + over
	round.height = rise
	round.radial_segments = CAP_SIDES
	round.rings = CAP_SIDES / 2
	dome.mesh = round
	dome.position = c + Vector3(0, bh + CAP_EAVE, 0)
	dome.material_override = ModelKit.paint(roof_col)
	root.add_child(dome)
	ModelKit.ball(root, c + Vector3(0, bh + CAP_EAVE + rise + 0.03, 0), 0.05, trim)
	ctx["lo"] = Vector3(c.x - r0, 0, c.z - r0)
	ctx["hi"] = Vector3(c.x + r0, bh, c.z + r0)
	ctx["top"] = bh + CAP_EAVE + rise + 0.08
	ctx["tower_top"] = r1
	# Where sails can hang (the "sails" feature): how far from the middle and how high, on the top storey and on
	# the lower one.
	ctx["hubs"] = {"top": Vector2(r1 + over + 0.03, bh + CAP_EAVE + rise * 0.16),
		"lower": Vector2(r0 * low_top + over + 0.06, lower + 0.05)}
	# The door's case: a stone porch standing out of the foot of the tower, under a slab the roof's colour.
	var door: Dictionary = s.get("door", {})
	var w := float(door.get("w", 0.28)) * float(ctx["bw"]) / 0.7
	var arch := w / 2.0 if str(door.get("style", "barn")) == "arch" else 0.0
	var back: float = (storeys[0] as Array)[3]
	var case_lo := Vector3(c.x - w / 2.0 - 0.08, 0, c.z + back * 0.8)
	var case_hi := Vector3(c.x + w / 2.0 + 0.08, BuildingModel.PLINTH + float(door.get("h", 0.5)) + arch + 0.08,
		c.z + r0 + 0.06)
	ModelKit.box(root, case_lo, case_hi, ModelKit.surface(STONE.lightened(0.14), "stone", 0.3))
	ModelKit.box(root, Vector3(case_lo.x - 0.05, case_hi.y, case_lo.z), Vector3(case_hi.x + 0.05, case_hi.y + 0.06,
		case_hi.z + 0.06), ModelKit.paint(roof_col.darkened(0.1)))
	return [case_lo, case_hi]


## A windmill's four sails at `hub`, facing `out` (level): each a spar, a cloth and a rail along its
## edge; every other cloth is `stripe`. They turn while the mill is `turning` (a `spin` part: DecorMotion.spin) and
## stand still otherwise. A `broken` wheel has one sail snapped off short, its cloth gone.
static func sails(root: Node3D, hub: Vector3, out: Vector3, reach: float, turning: bool, broken := false,
		stripe := CREAM) -> void:
	# Built to turn about its own y (the orbit shader's axis), then laid over so that axis points along `out`.
	var lay := Vector3(PI / 2.0, atan2(out.x, out.z), 0)
	var wheel := Node3D.new()
	ModelKit.cylinder(wheel, Vector3(0, -0.03, 0), 0.07, 0.08, ModelKit.paint(DARK_WOOD.darkened(0.2)), 0.05, 8)
	var wide := reach * SAIL_WIDE
	for k in 4:
		var arm := Node3D.new()
		arm.rotation.y = TAU * k / 4.0
		wheel.add_child(arm)
		if broken and k == 1:
			# (the stump of a spar, splintered at an angle)
			ModelKit.box(arm, Vector3(0.03, -0.014, -0.016), Vector3(reach * 0.34, 0.014, 0.016),
				ModelKit.paint(DARK_WOOD))
			var splinter := ModelKit.box(arm, Vector3(0, -0.012, -0.012), Vector3(reach * 0.14, 0.012, 0.012),
				ModelKit.paint(DARK_WOOD.lightened(0.2)))
			splinter.position = Vector3(reach * 0.32, 0, 0)
			splinter.rotation.y = 0.7
			continue
		ModelKit.box(arm, Vector3(0.03, -0.014, -0.016), Vector3(reach, 0.014, 0.016), ModelKit.paint(DARK_WOOD))
		ModelKit.box(arm, Vector3(reach * 0.22, -0.006, 0.016), Vector3(reach * 0.98, 0.006, 0.016 + wide),
			ModelKit.paint(stripe if k % 2 == 0 else CREAM))
		ModelKit.box(arm, Vector3(reach * 0.22, -0.011, 0.016 + wide - 0.012), Vector3(reach * 0.98, 0.011,
			0.016 + wide + 0.012), ModelKit.paint(DARK_WOOD.lightened(0.12)))
	if turning:
		DecorMotion.spin(root, hub, lay, wheel, SAIL_SPEED)
		return
	var holder := Node3D.new()
	holder.position = hub
	holder.rotation = lay
	holder.add_child(wheel)
	wheel.rotation.y = 0.5
	root.add_child(holder)


## A full silo running over: its lid is off, grain is heaped out of its top and lies in a mound at its foot,
## on the side the camera sees. `base` is the middle of its foot, `r` its radius and `h` its height.
static func overflow(root: Node3D, base: Vector3, r: float, h: float) -> void:
	var grain := ModelKit.paint(GRAIN)
	var out := Vector3(1, 0, 1).normalized()
	ModelKit.cylinder(root, base + Vector3(0, h, 0), r + 0.04, r * 1.2, grain, 0.03, 10)
	ModelKit.cylinder(root, base + out * (r + 0.1), 0.17, 0.1, grain, 0.03, 8)


## A glass up the side of a storage part, showing how full it is: a dark slot `tall` high standing at `foot` and
## facing `out`, filled a third, two thirds or to the top in `col` as `fill` goes from a quarter to full.
static func gauge(root: Node3D, foot: Vector3, out: Vector3, tall: float, fill: int, col: Color) -> void:
	var turn := atan2(out.x, out.z)
	var slot := ModelKit.box(root, Vector3(-GAUGE_WIDE / 2.0, -tall / 2.0, -0.006), Vector3(GAUGE_WIDE / 2.0, tall / 2.0,
		0.006), ModelKit.paint(IRON), false)
	slot.position = foot + Vector3(0, tall / 2.0, 0) + out * 0.006
	slot.rotation.y = turn
	if fill <= 0:
		return
	var high := tall * fill / float(FULL) - 0.02
	var level := ModelKit.box(root, Vector3(-GAUGE_WIDE / 2.0 + 0.014, -high / 2.0, -0.005), Vector3(
		GAUGE_WIDE / 2.0 - 0.014, high / 2.0, 0.005), ModelKit.paint(col), false)
	level.position = foot + Vector3(0, 0.01 + high / 2.0, 0) + out * 0.016
	level.rotation.y = turn


## A small keg standing on end at `at`.
static func _keg(root: Node3D, at: Vector3) -> void:
	ModelKit.cylinder(root, at, 0.09, 0.2, ModelKit.paint(Color("#8a5530")), 0.08, 8)
	ModelKit.cylinder(root, at + Vector3(0, 0.085, 0), 0.094, 0.03, ModelKit.paint(IRON), 0.092, 8)


## A low table of goods by the building (a rack's other style): two a row, a row more as the building fills,
## and one on the ground beside it when it is full.
static func _table(ctx: Dictionary, at: Vector3, goods: String, boards: Material) -> void:
	var root: Node3D = ctx["root"]
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var leg := at + Vector3(corner.x * (TABLE.x - 0.025), 0, corner.y * (TABLE.z - 0.025))
		ModelKit.box(root, leg + Vector3(-0.016, 0, -0.016), leg + Vector3(0.016, TABLE.y, 0.016), boards)
	ModelKit.box(root, at + Vector3(-TABLE.x, TABLE.y, -TABLE.z), at + Vector3(TABLE.x, TABLE.y + 0.022, TABLE.z),
		boards)
	for row in 3:
		for held in range(row + 1, FILLS):
			for n in 2:
				_good(when(ctx, "fill", held), at + Vector3((row - 1) * TABLE.x * 0.62, TABLE.y + 0.022,
					(n - 0.5) * TABLE.z * 0.9), goods, n + row)
	_good(when(ctx, "fill", FULL), at + Vector3(TABLE.x + 0.09, 0, TABLE.z * 0.4), goods, 1)


## One of the goods on a rack: a loaf, a bottle, a tray of eggs, a milk can, a pot of honey, a bundle of wool, a
## basket of truffles, a sack of oats, a crate of fruit, a basket of flowers or a stack of horseshoes.
static func _good(root: Node3D, at: Vector3, kind: String, n: int) -> void:
	if kind == "wool":
		# A bundle of fleece tied round the middle.
		for puff in 3:
			bead(root, at + Vector3((puff - 1) * 0.03, 0.04 + 0.012 * (puff % 2), 0), 0.04, ModelKit.paint(CREAM))
		ModelKit.box(root, at + Vector3(-0.006, 0, -0.045), at + Vector3(0.006, 0.085, 0.045), ModelKit.paint(BURLAP))
	elif kind in ["truffles", "crates", "baskets"]:
		# A little crate or basket, heaped with what was gathered.
		var basket := kind != "crates"
		ModelKit.box(root, at + Vector3(-0.055, 0, -0.045), at + Vector3(0.055, 0.05, 0.045),
			ModelKit.paint(BURLAP.darkened(0.15) if basket else WOOD.lightened(0.15)))
		var heap: Array[Color] = [Color("#4a3426"), Color("#5c4332"), Color("#3a281d")]
		if kind == "crates":
			heap = [Color("#d8402f"), Color("#e8b93c"), Color("#7fb23a")]
		elif kind == "baskets":
			heap = [Color("#ff7aa8"), Color("#ffd23f"), Color("#b388ff")]
		for k in 4:
			bead(root, at + Vector3(-0.026 + 0.052 * (k % 2), 0.066, -0.02 + 0.04 * (k / 2)), 0.026,
				ModelKit.paint(heap[(k + n) % heap.size()]))
	elif kind == "sacks":
		bead(root, at + Vector3(0, 0.055, 0), 0.055, ModelKit.paint(BURLAP.darkened(0.05 * (n % 2))), Vector3(0.9, 1.0,
			0.8))
		bead(root, at + Vector3(0, 0.115, 0), 0.018, ModelKit.paint(BURLAP.darkened(0.2)))
	elif kind == "eggs":
		# A straw tray with three eggs in it.
		ModelKit.box(root, at + Vector3(-0.055, 0, -0.04), at + Vector3(0.055, 0.02, 0.04), ModelKit.paint(HAY))
		for egg in 3:
			bead(root, at + Vector3((egg - 1) * 0.036, 0.04, 0.0), 0.022, ModelKit.paint(
				Color("#fbf3e0") if (egg + n) % 3 != 0 else Color("#d9a877")), Vector3(1.0, 1.3, 1.0))
	elif kind == "cans":
		var tin := ModelKit.paint(Color("#c5ccd1").darkened(0.06 * (n % 2)), 0.6)
		ModelKit.cylinder(root, at, 0.05, 0.13, tin, 0.05, 8)
		ModelKit.cylinder(root, at + Vector3(0, 0.13, 0), 0.05, 0.035, tin, 0.03, 8)
		ModelKit.cylinder(root, at + Vector3(0, 0.165, 0), 0.036, 0.018, tin, 0.04, 8)
	elif kind == "pots":
		ModelKit.cylinder(root, at, 0.042, 0.085, ModelKit.paint(Color("#e9a11b"), 0.7), 0.05, 8)
		ModelKit.cylinder(root, at + Vector3(0, 0.085, 0), 0.054, 0.022, ModelKit.paint(CREAM), 0.054, 8)
	elif kind == "horseshoes":
		# A little stack of horseshoes lying flat, each turned a little on the one under it (owner, 16 Dec: a
		# stable's goods). A shoe: its round toe of three short bars, a heel bar back from each end.
		var iron := ModelKit.paint(SHOE_IRON.lightened(0.08 * (n % 2)), 0.5)
		for k in 3:
			var turn := (k - 1) * 0.4 + n * 0.3
			var y := 0.008 + k * 0.014
			var bend: Array[Vector3] = []
			for p in 4:   # (the toe's curve, from one side round to the other)
				var a := PI * p / 3.0
				bend.append(Vector3(cos(a) * SHOE_R, y, sin(a) * SHOE_R))
			bend.push_front(bend[0] + Vector3(0, 0, -SHOE_HEEL))
			bend.push_back(bend[bend.size() - 1] + Vector3(0, 0, -SHOE_HEEL))
			for p in bend.size() - 1:
				TimberKit.beam(root, at + bend[p].rotated(Vector3.UP, turn), at + bend[p + 1].rotated(Vector3.UP, turn),
					0.012, iron)
	elif kind == "bottles":
		var glass: Color = [Color("#3b9bb8"), Color("#e58fb0"), Color("#f3eee2")][n % 3]
		ModelKit.cylinder(root, at, 0.035, 0.09, ModelKit.paint(glass), 0.03, 6)
		bead(root, at + Vector3(0, 0.105, 0), 0.02, ModelKit.paint(DARK_WOOD))
	else:
		bead(root, at + Vector3(0, 0.04, 0), 0.06, ModelKit.paint(BAKED.darkened(0.08 * (n % 2))), Vector3(1.0, 0.7,
			0.8))


## Puts `part` at `at`, turning about its own upright (a `spin` part) while `moving`, still otherwise.
static func _turns(root: Node3D, at: Vector3, part: Node3D, moving: bool, speed: float) -> void:
	if moving:
		DecorMotion.spin(root, at, Vector3.ZERO, part, speed)
		return
	part.position = at
	part.rotation.y = 0.6
	root.add_child(part)


## The part of the building shown only in one state, as AssetRegistry names states (`when_working_true`,
## `when_fill_2`...): one node for each, shared by every feature. An animated part puts what moves in
## `when("working", true)` and what stands still in its place in `when("working", false)`; a storage part puts
## each of its looks in `when("fill", n)`. `BuildingModel.build` merges each into a mesh or two.
static func when(ctx: Dictionary, key: String, value: Variant) -> Node3D:
	var states: Dictionary = ctx.get("states", {})
	ctx["states"] = states
	var part := "%s%s_%s" % [AssetRegistry.STATE, key, str(value).to_lower()]
	if not states.has(part):
		var node := Node3D.new()
		node.name = part
		(ctx["root"] as Node3D).add_child(node)
		states[part] = node
	return states[part]


## The bar that turns a wine press's screw: a beam with a knob at each end.
static func _press_bar() -> Node3D:
	var bar := Node3D.new()
	ModelKit.box(bar, Vector3(-0.3, -0.02, -0.02), Vector3(0.3, 0.02, 0.02), ModelKit.paint(DARK_WOOD))
	for end: float in [-0.3, 0.3]:
		bead(bar, Vector3(end, 0, 0), 0.04, ModelKit.paint(WOOD.lightened(0.2)))
	return bar
