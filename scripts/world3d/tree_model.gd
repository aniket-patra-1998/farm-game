class_name TreeModel
extends RefCounted
## A tree in 3D, grown to its kind's shape (data/tree_shapes.json): an apple's round dome, a lemon's tight
## glossy ball on a short trunk, a cherry's tall oval in blossom, an olive's wide silvery crown on a thick
## trunk, a willow's drooping curtain, a palm's ringed trunk and fronds, a banana's paddle leaves, a
## pomegranate's many stems. Fruit hangs in its own way too: round, oval, in long bunches, huge on the
## trunk, or as many small nuts. Its fruit comes one piece at a
## time as it ripens, each small and green, then full-coloured.
##
## No two trees are the same: each is varied by its own seed (height, lean, where its clumps sit, their
## shade), so an orchard of one kind still reads as trees and not copies.

const SWAY := TreeSpec.SWAY        # (what the farm names is in TreeSpec: this file loads by path, TreeSpec.builder())
const PATH := TreeSpec.PATH
const BARK := TreeSpec.BARK
const LEAF := Color("#4f9a3a")
const LEAF_TOP := Color("#7cc04e")
const UNSET := TreeSpec.UNSET
const COLOUR_SEED := 4177   # offsets the colour stream from the shape stream
const CROWN_TRIM := 1.0       # every crown is drawn this share of its data's width (0.92 of that in height): lighter
const CROWN_REACH_MAX := 0.68  # no crown reaches further from its trunk than this (of the tree's size): never a blob
const TRUNK_SHARE := 0.34     # bare trunk shows for at least this share of a tree's height, under the lowest leaves
const TRUNK_LENGTH := 0.9     # every trunk is drawn this much of the length the rules above give it
const WILLOW_FALLS := 8       # the hanging masses round a willow's rim
const WILLOW_FALL := 1.0      # how far one hangs below the crown's middle, of the crown's radius
const WILLOW_FALL_VARY_MIN := 0.8   # and each its own length within this..
const WILLOW_FALL_VARY_MAX := 1.1   # ..to this
const WILLOW_RIM := 0.7       # where they hang from, of the crown's radius out from the trunk
const WILLOW_FALL_W := 0.26   # how wide each is, of the crown's radius
const WILLOW_TURN_VARY := 0.2 # radians each is turned off its even spacing
const WILLOW_LIFT := -0.05    # a little darker than the crown above (they hang in its shade)
const TRUNK_STOUT := 0.2       # a trunk's radius, of its crown's
const TRUNK_INTO_CROWN := 1.15  # a trunk runs on this much past its height, up into its crown
const TRUNK_FLARE := 1.5       # its foot is this much wider..
const TRUNK_FLARE_TALL := 0.22 # ..over this much of its height
const TRUNK_BARK := Color("#8f6642")
const TRUNK_TAPER := 0.75     # a trunk is a thin straight pole: its top is this much of its foot
const TRUNK_LEAN := 0.03      # and it leans no more than this (radians)
const META_SHARE := &"trunk_share"   # on a built tree: the share of its height that is bare trunk
const META_REACH := &"crown_reach"   # and how far its crown reaches from the trunk, of the tree's size
const ORCHARD_UNDER := 0.5       # an orchard tree's lowest clumps are this much less lit than its top ones
const HANGS := 2.0               # added to a clump's own beat: it hangs (crown3d draws it long, not turned)
const LEAF_HUE_VARY := 0.04   # how far a tree's leaf colour may drift round its kind's, in hue
const SEEN_FROM := Vector3(0.7071, 0, 0.7071)   # the side of a tree the farm's camera sees
const PALM_RINGS := 11       # rings up a palm's trunk..
const BANANA_RINGS := 6      # ..and sheaths up a banana's stem
const TRUNK_NARROW := 0.64   # a ringed trunk's top, of its foot's width
const TRUNK_FOOT := 1.7      # the swell where it meets the ground, of its width
const RING_LIGHT := 0.07     # every other ring, lighter by this
const BANANA_STEM := Color("#8fb84e")
const FROND_TURN := 0.12     # how far a frond strays from its even place round the crown (radians)
const FROND_LONG := Vector2(0.92, 1.08)   # each its own length, of its kind's
const FROND_SHADE := 0.06    # how far one frond's light may differ from the next's
const FROND_LIFT := 0.04     # all of them a little lighter than a crown's clumps
const FROND_HIGH := 0.8      # how high on its crown a frond counts as (0..1), of its climb
const FROND_LOW := 0.55      # none of the lowest points nearer the farm's eye than this (a cosine): its fruit is there
const PALM_BARK := Color("#9a7350")
const PALM_STOUT := 1.456     # a palm's trunk, this much thicker than its form says
const STARS := 22            # stars on a Galaxy tree's crown..
const STARS_FEWEST := 8      # ..in the thickest crowd
const STAR_R := Vector2(0.026, 0.046)   # a star's radius, of the tree's size
const STAR_REACH := 0.3      # how far round a palm's head its stars stand, of the tree's size
const CROWN_SIDES := 5         # what is set about a crown (its stars) is dealt out over this many sides of it
const FRUIT_SPOTS := 12      # places on a crown where fruit grows (owner, 26 Dec: "too big" at 9 large ones; his pick)
# A fruit's radius, of the tree's size..
const FRUIT_R := {"round": 0.0438, "oval": 0.0438, "small": 0.0284, "long": 0.0438}
const FRUIT_VARY := Vector2(0.92, 1.1)   # ..each its own
const FRUIT_SPREAD := 0.8    # how far out over the crown they go, of its half width
const FRUIT_FROM := 0.6      # (the first a little off the middle)
const FRUIT_LEAF := 0.42     # how far a clump's leaves reach from its middle, of its card..
# Which cards a kind's fruit is (one place in three has two), and how wide each is, of its fruit's radius (as it is
# drawn).
const FRUIT_KINDS := {
	"round": [[FruitClumps.Kind.ONE, 3.51], [FruitClumps.Kind.TWO, 3.74], [FruitClumps.Kind.ONE, 3.51]],
	"oval": [[FruitClumps.Kind.OVAL, 3.51]], "small": [[FruitClumps.Kind.THREE_SMALL, 6.06]],
	"long": [[FruitClumps.Kind.PODS, 5.6]]}
# What hangs under a palm's head or on a trunk: how wide a card is, and where each hangs (across the view, up, towards
# the eye) from the crown's middle at this share of its height; all of the tree's size.
const HANGING := {
	"round": {"kind": FruitClumps.Kind.COCONUTS, "across": 0.27, "high": 1.0, "at": [[-0.03, -0.16, 0.24]]},
	"cluster": {"kind": FruitClumps.Kind.DATES, "across": 0.34, "high": 1.0, "at": [[0.0, -0.17, 0.24]]},
	"long": {"kind": FruitClumps.Kind.BANANAS, "across": 0.36, "high": 1.0, "at": [[0.02, -0.17, 0.15]]},
	"big": {"kind": FruitClumps.Kind.BIG, "across": 0.21, "high": 0.5,
		"at": [[-0.13, 0.06, 0.4], [0.12, 0.1, 0.4], [0.0, -0.06, 0.2]]}}
const HANGING_LIT := 0.6
const TRUNK_TALL := 0.85    # trunks are short: a big full crown on a slim trunk, FarmVille's way
const CROWN_GROW := 1.55    # the crown is well over a tile across: most of the tree
const TRUNK_VARY_MIN := 0.85   # each tree's trunk is its own length, apart from its crown's size
const TRUNK_VARY_MAX := 1.25
const TALL_MIN := 0.85      # each tree is its own height, this much of its kind's..
const TALL_MAX := 1.2       # ..to this much
const STAND_TALL_MAX := 1.1    # a tree stands at least its kind's lowest height times its own tallness, up to this
const MIN_LEAF_SATURATION := 0.5   # no tree washes out to pale grey-green
const WILLOW_SPRAYS_FEWEST := 18   # ..in the thickest crowd
const SPRAYS := 110           # clumps of leaves over a crown's big mass (those the camera never sees are not made)
const SPRAYS_FEWEST := 70    # ..in the thickest crowd
const CLUMP_CARD := 3.4       # a clump of leaves is a card this many leaf lengths across
const CLUMP_ROOT := 0.9      # where a clump's middle is, of the way out to the crown's skin (it reaches past it)
const CLUMP_SUN := Vector3(-0.25, 0.92, 0.30)   # where a crown's painted light comes from: high up, as the farm's sun
const FROND_SUN := Vector3(0.396, 0.788, 0.472)   # ..and a palm's or a banana's: over the camera's shoulder
const CLUMP_TONE := 2         # which of a leaf colour's tones a crown's middle tone is (its shader makes the rest)
const CLUMP_UNDER := 0.8     # the plain shape under the clumps: this much of the way out to their middles
const CLUMP_INSIDE := 0.44    # ..and how lit it is painted (seen only in the gaps)
const CLUMP_PUFFS := 5         # smaller puffs round a crown's big mass..
const CLUMP_PUFF := Vector2(0.48, 0.65)      # ..each this big, of the crown's radius..
const CLUMP_PUFF_OUT := 0.58   # ..this far out from its middle..
const CLUMP_PUFF_UP := Vector2(-0.28, 0.24)  # ..this far under or over it, of the crown's half height..
const CLUMP_PUFF_SHARE := 0.9  # ..with this share of the clumps its size would have on the big mass..
const CLUMP_PUFF_FACING := 1.2  # ..and facing this much as it does itself, to 1 as the crown does (which are not seen)
# How a crown is lit (owner's pick A, 26 Dec: "sunlit, gentle"): as one whole, from its sunny top to its shaded foot.
const LIT_PUFF := 0.12        # its puffs have this much of a say (more: each shone by itself, low in front)
const LIT_HIGH := 0.42        # this much of the light goes by how high a clump is, the rest by how it faces the sun
const LIT_EDGE := 0.1         # the clumps along its upper edge catch this much more..
const LIT_EDGE_WIDE := 1.6    # ..(bigger: a narrower edge)..
const LIT_EDGE_UP := Vector2(0.45, 0.95)   # ..from this high up, to its full
const LIT_FRONT := 0.2        # a puff's front clump, which nothing overlaps, is this much less lit (else a flat star)..
const LIT_FRONT_FROM := 0.72  # ..and those about it, from this far round
const LIT_LIFT := 0.04        # and all of it a little lighter
const CLUMP_FOOT := 0.42      # how far under a crown's middle its light by height starts, of its height
const CLUMP_REACH := 0.4      # how far a clump's leaves reach from its middle, of its card's width
const CLUMP_WIDEST := 1.38    # how far a crown's leaves reach from its middle with its puffs, of its radius
const CLUMP_LOWEST := 0.8     # ..and how far under its middle its lowest puff hangs, of its half height
const SPRAY_LEAF := 0.19      # a leaf's length, of its crown's radius..
const SPRAY_LEAF_VARY := Vector2(0.85, 1.25)   # ..each its own
const SPRAY_DOWN := 1.72      # how far down a mass its clumps go (2: to its very underside)
const SPRAY_UNSEEN := 0.08    # a clump facing the camera less than this (a cosine) is not made: round the back it
							# showed past the outline as a loose ring of leaves (owner, 26 Nov)
const SPRAY_COVERED := 0.1    # on a side a neighbour stands by, clumps lower than this (of the crown's height) are
							# not made: its crown hides them
const SPRAY_WIDE := 1.2       # a crown's radius, of its kind's `crown_r`..
const SPRAY_SQUAT := 0.81    # ..and its half height, of that radius, on a round tree
const SPRAY_ASPECT := 0.52    # the height to width a round tree's numbers come to (a taller kind: a taller crown)..
const SPRAY_TALL := Vector2(0.72, 1.32)   # ..within this much squatter or taller than the round tree's (wide enough
							# that an oval kind stands plainly taller than a round one; no squatter than before: test 131)
const GROVE_SHADE := 0.12      # how much of a grove's shade a crown's paint takes (all of it painted it near black)
const CROWN_SEAT := 0.78      # a crown's middle is this much of its half height above the trunk's top
const UMBRELLA := Vector2(0.2, 0.45)    # an umbrella crown: this much wider above its middle, cut this much below
const COLUMN := Vector2(0.74, 1.2)      # a columnar crown: its sides drawn in to this, its top and foot out to this
const TEARDROP := Vector2(1.08, 0.4)    # a teardrop crown: this wide low down, narrowing by this much to its top
const HANG_BELOW := 0.35      # a willow's clumps lower than this (of the crown's height) hang down..
const HANG_LONGER := 1.5      # ..and are this much longer
const WILLOW_LEAF := 0.55       # a fall's clumps, this much smaller than the crown's, so it hangs as a curtain
const WILLOW_SPRAYS := 36     # clumps on one of a willow's hanging masses
const HUE_PATCHES := 3.0      # a variety's leaf colours lie over its crown in about this many patches round it
# A leaf colour's five tones, deepest shade first (each a share of the colour's value and saturation and a drift
# of its hue). A crown is painted in the middle one (CLUMP_TONE) and its shader makes its sunlit and shaded tones
# (shaders/crown3d.gdshader); the fronds use the others.
const TONE_VALUE: Array[float] = [0.7, 0.86, 1.0, 1.15, 1.3]
const TONE_SATURATION: Array[float] = [1.08, 1.05, 1.0, 0.86, 0.66]
const TONE_HUE: Array[float] = [0.02, 0.01, 0.0, -0.015, -0.03]
const LEAF_SEEN := 0.86                  # a crown's middle tone, of its kind's leaf colour in value..
const LEAF_VALUE := Vector2(0.6, 0.8)    # ..kept within this (none near black: its edge read as black lines)..
const DEEP_SHARE := 0.4                  # how much of a variety's `darken` its crown's paint takes (all of it: black)
const LEAF_SATURATION_MAX := 0.82        # ..and no more saturated than this
const INSIDE_SEGMENTS := 14   # the plain shape under the clumps: its grid round..
const INSIDE_RINGS := 8       # ..and up
const INSIDE_UNSEEN := -0.2    # its faces turned from the camera by more than this (a cosine) are not made
const TILE_FILL := 1.15     # a tree is one tile on the farm and its crown a little wider, so neighbours overlap

## Whether a tree of this kind stands within the tree height range by itself (TreeSpec, kept here for the tools).
static func stands_by_itself(it: Dictionary) -> bool:
	return TreeSpec.stands_by_itself(it)


## The shape for a tree (TreeSpec).
static func shape_of(it: Dictionary) -> Dictionary:
	return TreeSpec.shape_of(it)


## One of a kind's colours, chosen for this tree: the main one (`key` in the shape, or `main` when it has none)
## or one of its alternatives (an array of colours under `alts`), so a row of one kind is not one colour.
static func _pick(sh: Dictionary, key: String, alts: String, fallback: String, rng: RandomNumberGenerator,
		main := "") -> Color:
	var options: Array = [str(sh.get(key, fallback)) if key != "" else (main if main != "" else fallback)]
	options.append_array(sh.get(alts, []))
	return Color.html(str(options[rng.randi() % options.size()]))


## The colours tree `it` of look `seed_value` is painted in, of its kind's own (`sh`: its shape): [its leaves'
## before they are toned, its fruit's]. Chosen on a stream of their own, so choosing colours never moves the
## tree's shape, and so what falls from a tree can be drawn in its colours without building it (TreeLife).
static func picks(it: Dictionary, sh: Dictionary, seed_value: int) -> Array[Color]:
	var colours := RandomNumberGenerator.new()
	colours.seed = seed_value * 7919 + hash(str(it.get("id", ""))) + COLOUR_SEED
	var leaf_col := _pick(sh, "leaf", "leaf_alts", LEAF.to_html(), colours)
	return [leaf_col, _pick(sh, "", "fruit_alts", "#d93b30", colours, str(it.get("color", "")))]


## A leaf colour in the farm's one family (data/tree_shapes.json `leaf_tone`): each kind keeps its own hue, but all
## are mixed a little towards one shared warm green and softened, so a row of pink, teal and orange crowns reads as
## painted from the same palette as the animals and the lawn beside them, not as candy. The hue is always the kind's
## own (the mix only softens and darkens it): a pink crown stays pink, never salmon or grey (owner, 18 Nov).
static func tone(col: Color) -> Color:
	var tn: Dictionary = TreeSpec.data().get("leaf_tone", {})
	if tn.is_empty():
		return col
	var c := col.lerp(Color.html(str(tn.get("tint", "#8c9a52"))), float(tn.get("mix", 0.0)))
	return Color.from_hsv(col.h, clampf(c.s * float(tn.get("saturation", 1.0)), 0.0, 1.0), c.v, col.a)


## Every form the data describes (tests build each one).
static func forms() -> Array:
	return (TreeSpec.data().get("forms", {}) as Dictionary).keys()


## A tree standing on `base` under `parent`; `size` 1 is a full tree on its own tile (crown nearly as wide
## as it). `leaf` overrides the kind's leaf colour when given. `mask` (see Crowding) is which tiles round it hold
## trees: more shade underneath, a taller trunk, a crown that swells to meet its neighbours', and no parts on the
## sides they cover.
static func build_at(parent: Node3D, base: Vector3, it: Dictionary, size := 1.0, ready := false,
		seed_value := 0, fruit := true, leaf := UNSET, mask := 0, stand_tall := false) -> Node3D:
	var crowd := Crowding.share_of(mask)
	var root := Node3D.new()
	root.position = base
	parent.add_child(root)
	var sh := shape_of(it)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 7919 + hash(str(it.get("id", "")))
	var picked := picks(it, sh, seed_value)
	# Its height: its kind's (oaks low and broad, cherries tall), and this tree's own within that.
	var tall := float(sh.get("tall", 1.0)) * rng.randf_range(TALL_MIN, TALL_MAX)
	var upright := str(sh["form"]) not in ["palm", "banana"]
	# (`stand_tall`: an orchard's tree, as tall as a crowded one, but its crown and tones those of a tree alone)
	var lift := 1.0 + Crowding.setting("tree", "lift") * (1.0 if stand_tall else crowd)
	sh["trunk_h"] = float(sh["trunk_h"]) * tall * (TRUNK_TALL if upright else 1.0) * lift \
		* (rng.randf_range(TRUNK_VARY_MIN, TRUNK_VARY_MAX) if upright else 1.0)
	sh["crown_h"] = float(sh["crown_h"]) * tall
	# This tree's own variation: a little taller or shorter, leaning a little, turned its own way.
	var k := size * TILE_FILL * rng.randf_range(0.9, 1.1)
	root.rotation.y = rng.randf() * TAU
	var leaf_col := leaf if leaf.a > 0.0 else picked[0]
	leaf_col = Color.from_hsv(leaf_col.h + rng.randf_range(-LEAF_HUE_VARY, LEAF_HUE_VARY),
		leaf_col.s * rng.randf_range(0.92, 1.05),
		leaf_col.v * rng.randf_range(0.94, 1.04))
	leaf_col = tone(leaf_col)
	sh["crown_r"] = float(sh["crown_r"]) * (1.0 + Crowding.setting("tree", "swell") * crowd) \
		* (CROWN_GROW if upright else 1.0) * CROWN_TRIM
	sh["crown_h"] = float(sh["crown_h"]) * (CROWN_TRIM + 0.04)
	# A limited variety (data/varieties.json): its own colours through the crown, deeper if it says so.
	var variety := Varieties.of(str(it.get("variety", "")))
	var hues := Varieties.leaves(str(it.get("variety", "")))
	if not hues.is_empty() and leaf.a <= 0.0:
		leaf_col = hues[0]
	var t := {"root": root, "rng": rng, "k": k, "sh": sh, "crowd": crowd, "mask": mask, "leaf": leaf_col, "tall": tall,
		"under": ORCHARD_UNDER if stand_tall else 0.0,
		"hues": hues, "hue": 0, "turns": Autumn.hue_of(it), "deep": float(variety.get("darken", 0.0)),
		"pale": float(it.get("pale", variety.get("pale", MIN_LEAF_SATURATION))),
		"drift": float(it.get("hue_drift", 1.0)),
		"shine": float(sh.get("shine", 0.0)),
		"lean": Vector3(rng.randf_range(-TRUNK_LEAN, TRUNK_LEAN), 0, rng.randf_range(-TRUNK_LEAN, TRUNK_LEAN)),
		"blobs": [], "low": INF, "high": -INF, "reach": 0.0,
		"stand": ScaleGuide.lowest("tree") * size * clampf(tall, 1.0, STAND_TALL_MAX) * lift}
	var crown: Vector3
	match str(sh["form"]):
		"palm":
			crown = _palm(t)
		"banana":
			crown = _banana(t)
		_:
			crown = _crown_on_trunk(t)
	if sh.has("blossom"):
		_blossom(t, crown, Color.html(str(sh["blossom"])))
	if fruit:
		_fruit(t, crown, picked[1])
	if variety.has("stars"):
		_stars(t, crown, Color.html(str(variety["stars"])))
	ModelKit.sway_all(root, SWAY, false)   # (its leaves and fruit: the trunk stands still)
	ModelKit.touch_all(root, str(it.get("touch", "")))
	return root


# ---------------------------------------------------------------- trunks


## The crown, then the trunk that carries it. The crown is built first, over a trunk top at the origin, and
## measured as it really is (every mass, not a formula): it is brought in if it reaches past CROWN_REACH_MAX (and
## grown towards it when the tree would stand too short), and the trunk is then made long enough that TRUNK_SHARE of
## the whole height is bare trunk under the lowest leaves,
## and that the tree stands at least the lowest height of a tree (ScaleGuide), so nothing scales a crown up.
## Everything of the crown is then lifted onto the trunk's top. Returns the crown's centre.
static func _crown_on_trunk(t: Dictionary) -> Vector3:
	var root: Node3D = t["root"]
	var k: float = t["k"]
	var sh: Dictionary = t["sh"]
	var first := root.get_child_count()
	var centre := _crown(t, Vector3.ZERO)
	if str(sh["form"]) == "weeping":
		_droop(t, centre)   # (measured with the crown, so the reach cap and the trunk rules take it in)
	# The crown is drawn bigger or smaller about the trunk's top, never reaching past the cap: smaller when too
	# wide; bigger when the tree would stand too short, up to the cap, the trunk making up whatever is left.
	var cap := CROWN_REACH_MAX * k / maxf(float(t["reach"]), 0.001)
	var shrink := minf(1.0, cap)
	var total := _trunk_for(sh, k, t, shrink) + float(t["high"]) * shrink
	if total < float(t["stand"]):
		shrink = minf(cap, shrink * float(t["stand"]) / maxf(total, 0.001))
	var low: float = float(t["low"]) * shrink
	var high: float = float(t["high"]) * shrink
	var h := maxf(_trunk_for(sh, k, t, shrink), float(t["stand"]) - high)
	# A little shorter, never under the share.
	h = maxf(h * TRUNK_LENGTH, (TRUNK_SHARE * high - low) / (1.0 - TRUNK_SHARE))
	var lean: Vector3 = t["lean"]
	var top := Vector3(lean.x * h, h, lean.z * h)
	for i in range(first, root.get_child_count()):
		var part := root.get_child(i) as Node3D
		part.position = part.position * shrink + top
		part.scale *= shrink
	for blob: Array in t["blobs"]:
		blob[0] = (blob[0] as Vector3) * shrink + top
		blob[1] = float(blob[1]) * shrink
	sh["crown_r"] = float(sh["crown_r"]) * shrink
	sh["crown_h"] = float(sh["crown_h"]) * shrink
	sh["trunk_h"] = h / k
	_trunk(t)
	root.set_meta(META_SHARE, (h + low) / (h + high))
	root.set_meta(META_REACH, float(t["reach"]) * shrink / k)
	return centre * shrink + top


## The trunk a crown drawn `shrink` times its size needs: its kind's own length, or longer so that TRUNK_SHARE of
## the height is bare trunk under the lowest leaves.
static func _trunk_for(sh: Dictionary, k: float, t: Dictionary, shrink: float) -> float:
	var low := float(t["low"]) * shrink
	var high := float(t["high"]) * shrink
	return maxf(float(sh["trunk_h"]) * k, (TRUNK_SHARE * high - low) / (1.0 - TRUNK_SHARE))


## A stout trunk, a third as thick as before against its crown, flared where it meets the ground and narrowing
## a little to the leaves; it leans very little.
static func _trunk(t: Dictionary) -> void:
	var root: Node3D = t["root"]
	var k: float = t["k"]
	var sh: Dictionary = t["sh"]
	var h := float(sh["trunk_h"]) * k
	var r := float(sh["crown_r"]) * k * TRUNK_STOUT
	var lean: Vector3 = t["lean"]
	var bark := ModelKit.paint(TRUNK_BARK.darkened(Crowding.setting("tree", "shade") * float(t["crowd"])))
	var trunk := ModelKit.cylinder(root, Vector3.ZERO, r, h * TRUNK_INTO_CROWN, bark, r * TRUNK_TAPER, 8)
	trunk.rotation = Vector3(lean.z, 0, -lean.x)
	ModelKit.cylinder(root, Vector3.ZERO, r * TRUNK_FLARE, h * TRUNK_FLARE_TALL, bark, r, 8)


# ---------------------------------------------------------------- crowns


## How far out a crown's skin is along `d` (1: its plain ellipsoid), by its kind's shape. One crown with an uneven
## outline (its puffs), never separate balls (owner, 26 Nov).
static func _swell(d: Vector3, sh: Dictionary) -> float:
	var r := 1.0
	match str(sh.get("shape", "round")):
		"teardrop":
			r *= TEARDROP.x - TEARDROP.y * smoothstep(-0.2, 1.0, d.y)
		"umbrella":   # a broad dome over a flat underside (cherry, fig, olive)
			r *= 1.0 + UMBRELLA.x * smoothstep(-0.3, 0.4, d.y) - UMBRELLA.y * smoothstep(-0.2, -1.0, d.y)
		"columnar":   # tall and narrow (avocado, jackfruit)
			r *= lerpf(COLUMN.x, COLUMN.y, absf(d.y))
		"layers":
			r *= 1.0 + 0.1 * sin(d.y * 8.0 + 1.0)
	match str(sh.get("form", "round")):
		"weeping":
			r *= 1.0 + 0.22 * smoothstep(0.1, -0.8, d.y)
		"spreading":
			r *= 1.0 - 0.25 * smoothstep(0.0, -1.0, d.y)
	return r


## The flat tones a crown of leaf colour `leaf` is painted in, deepest shade first (TONE_VALUE). `deep` darkens
## them all (a variety's `darken`); `pale`: the least saturation it is painted with (a pastel variety asks for less);
## `drift`: how much of the tones' drift of hue it takes (TONE_HUE; a wood's `hue_drift`: blossom stays one pink).
static func tones(leaf: Color, deep := 0.0, pale := MIN_LEAF_SATURATION, drift := 1.0) -> Array[Color]:
	var s := minf(maxf(leaf.s, pale), LEAF_SATURATION_MAX)
	var v := clampf(leaf.v * LEAF_SEEN, LEAF_VALUE.x, LEAF_VALUE.y)
	var out: Array[Color] = []
	for i in TONE_VALUE.size():
		out.append(Color.from_hsv(fposmod(leaf.h + TONE_HUE[i] * drift, 1.0), minf(s * TONE_SATURATION[i], 1.0),
			minf(v * TONE_VALUE[i], 1.0)).darkened(deep * DEEP_SHARE))
	return out



## The leafy crown: one rounded mass of its kind's width and height with smaller puffs round it, covered in
## clumps of leaves (`_sprayed`). Returns its middle (over a trunk top at the origin).
static func _crown(t: Dictionary, centre: Vector3) -> Vector3:
	var k: float = t["k"]
	var sh: Dictionary = t["sh"]
	var cr := float(sh["crown_r"]) * k
	# (its kind's shape, not this tree's own tallness: one tree stands taller than the next by its trunk)
	var slim := sqrt(maxf(float(sh["crown_h"]) * k / float(t["tall"]) / cr, 0.01) / SPRAY_ASPECT)
	var wide := cr * SPRAY_WIDE * clampf(SPRAY_TALL.y / slim, SPRAY_TALL.x, 1.0)
	var high := cr * SPRAY_WIDE * SPRAY_SQUAT * clampf(slim, SPRAY_TALL.x, SPRAY_TALL.y)
	var radii := Vector3(wide, high, wide)
	var mid := Vector3(centre.x, high * CROWN_SEAT, centre.z)
	# In a grove the crown is in its neighbours' shade.
	var shaded := float(t["crowd"]) * Crowding.setting("tree", "shade")
	t["leafy"] = true   # (its fruit sits in the leaves' skin: `_fruit`)
	_sprayed(t, mid, radii, ModelKit.scaled(SPRAYS, SPRAYS_FEWEST), wide * SPRAY_LEAF, -shaded * GROVE_SHADE,
		str(sh["form"]) == "weeping")
	# (its swells push its sides out; its top may sit a little under its plain shape's, and is counted so)
	var leaves := wide * SPRAY_LEAF * CLUMP_CARD * CLUMP_REACH
	t["low"] = minf(float(t["low"]), mid.y - high * CLUMP_LOWEST - leaves * 0.5)
	t["high"] = maxf(float(t["high"]), mid.y + high * CLUMP_ROOT + leaves)
	t["reach"] = maxf(float(t["reach"]), Vector2(mid.x, mid.z).length() + wide * CLUMP_WIDEST)
	for i in CROWN_SIDES:
		(t["blobs"] as Array).append([mid, wide, TAU * i / CROWN_SIDES, high / wide])
	return mid


## Counts one leafy mass (centre and half-sizes) into the crown's real extent: its lowest and highest leaves and
## how far it reaches from the trunk's line.
static func _measure(t: Dictionary, at: Vector3, radii: Vector3) -> void:
	t["low"] = minf(float(t["low"]), at.y - radii.y)
	t["high"] = maxf(float(t["high"]), at.y + radii.y)
	t["reach"] = maxf(float(t["reach"]), Vector2(at.x, at.z).length() + maxf(radii.x, radii.z))


## How lit a crown's clump is (0..1): `out` is the way to it from the crown's middle, `own` from its puff's, `high`
## (0..1) how far up the crown it is; `sun` and `seen` are the ways to the light and to the eye.
static func _sunlit(out: Vector3, own: Vector3, sun: Vector3, seen: Vector3, high: float) -> float:
	var lies := (out + own * LIT_PUFF).normalized()
	var lit := (lies.dot(sun) * 0.5 + 0.5) * (1.0 - LIT_HIGH) + high * LIT_HIGH + LIT_LIFT
	var edge := 1.0 - clampf(lies.dot(seen) * LIT_EDGE_WIDE, 0.0, 1.0)
	lit += edge * smoothstep(LIT_EDGE_UP.x, LIT_EDGE_UP.y, high) * LIT_EDGE
	return lit - smoothstep(LIT_FRONT_FROM, 1.0, own.dot(seen)) * LIT_FRONT


## One leafy mass (11 Dec, the owner's pick of the trial looks): a plain shape underneath, seen only in the gaps,
## a big rounded mass and smaller puffs round it, all covered in clumps of leaves. Each clump is a cut-out card
## (art/textures/leaf_clump.png) the shader turns to the eye, carrying its leaf colour and how lit it is
## (0..1, by how its puff and the crown face the light and how high it is): the shader makes the three tones.
## One mesh and one draw. `leaf_len`: a leaf's length (a clump is CLUMP_CARD of them across); `lift` brightens it
## all; `hang`: its lower clumps are longer (a willow). Clumps round the back, which the farm's camera never
## sees, and low on a side a neighbour hides are not made.
static func _sprayed(t: Dictionary, at: Vector3, radii: Vector3, count: int, leaf_len: float, lift: float,
		hang := false) -> void:
	var root: Node3D = t["root"]
	var rng: RandomNumberGenerator = t["rng"]
	var sh: Dictionary = t["sh"]
	var turn := float(root.rotation.y)   # (the tree is turned at random, the sun and the camera are not)
	var sun := CLUMP_SUN.rotated(Vector3.UP, -turn)
	var seen := (SEEN_FROM * cos(IsoProjection.PITCH) + Vector3.UP * sin(IsoProjection.PITCH)).rotated(Vector3.UP, -turn)
	var ph := Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU
	var paints: Array = []
	for hue: Color in t["hues"]:
		paints.append(tones(hue, float(t["deep"]), float(t["pale"]), float(t["drift"])))
	if paints.is_empty():
		paints.append(tones(t["leaf"], float(t["deep"]), float(t["pale"]), float(t["drift"])))
	var b := LeafClumps.begin()   # (the plain shape under the clumps first, in the same mesh)
	b.turns = int(t["turns"])
	var seg := ModelKit.scaled(INSIDE_SEGMENTS, 8)
	var rings := ModelKit.scaled(INSIDE_RINGS, 5)
	for j in rings + 1:
		var phi := PI * float(j) / rings
		for i in seg + 1:
			var th := TAU * float(i) / seg
			var d := Vector3(sin(phi) * cos(th), cos(phi), sin(phi) * sin(th))
			b.v.append(d * radii * _swell(d, sh) * CLUMP_ROOT * CLUMP_UNDER)
			b.n.append((d / radii).normalized())
			var inside: Color = paints[0][CLUMP_TONE]
			b.c.append(Color(inside.r, inside.g, inside.b, CLUMP_INSIDE))
			b.uv.append(Vector2(0.5, 0.5))
			b.uv2.append(Vector2(0, b.turns * Autumn.MARK))   # (no card: the plain shape)
	for j in rings:
		for i in seg:
			var a := j * (seg + 1) + i
			var below := a + seg + 1
			if b.n[a].dot(seen) > INSIDE_UNSEEN or b.n[below + 1].dot(seen) > INSIDE_UNSEEN:   # (its back never shows)
				b.i.append_array(PackedInt32Array([a, a + 1, below, a + 1, below + 1, below]))
	# The crown's big mass, and smaller puffs round its middle: each is covered in clumps, lit as much by the puff
	# they are on as by the crown as a whole, so the crown reads as soft round puffs.
	var masses: Array = [[Vector3.ZERO, Vector3.ONE, 1.0]]
	for i in (0 if hang else CLUMP_PUFFS):
		var turn_at := TAU * i / CLUMP_PUFFS + rng.randf()
		var out := Vector3(cos(turn_at), 0, sin(turn_at))
		var size_of := rng.randf_range(CLUMP_PUFF.x, CLUMP_PUFF.y)
		var at_puff := out * radii.x * CLUMP_PUFF_OUT * _swell(out, sh)
		at_puff.y = radii.y * rng.randf_range(CLUMP_PUFF_UP.x, CLUMP_PUFF_UP.y)
		masses.append([at_puff, Vector3.ONE * radii.x * size_of / radii, size_of])
	for mass: Array in masses:
		var c: Vector3 = mass[0]
		var own_r: Vector3 = radii * (mass[1] as Vector3)
		var whole: bool = c == Vector3.ZERO
		var n_cards := int(count * float(mass[2]) * (1.0 if whole else CLUMP_PUFF_SHARE))
		for k in n_cards:
			var y := 1.0 - SPRAY_DOWN * (k + 0.5) / n_cards
			var r := sqrt(1.0 - y * y)
			var ang := k * LeafClumps.GOLDEN_TURN + rng.randf() * 0.3
			var d := Vector3(cos(ang) * r, y, sin(ang) * r)
			var p := c + d * own_r * (_swell(d, sh) if whole else 1.0) * CLUMP_ROOT
			var n := ((p / radii).normalized() + (d / own_r).normalized() * CLUMP_PUFF_FACING).normalized()
			if n.dot(seen) < SPRAY_UNSEEN \
					or (p.y < SPRAY_COVERED * radii.y and Crowding.covered(int(t["mask"]), ang - turn)):
				continue
			var hanging := hang and y < HANG_BELOW
			var paint: Array = paints[posmod(floori(ang / TAU * HUE_PATCHES + y * 1.5 + ph.x), paints.size())]
			var high := clampf((p.y / radii.y * 0.5 + CLUMP_FOOT) / (CLUMP_FOOT + 0.5), 0.0, 1.0)
			# (in an orchard a crown's lower clumps are in shade, so each crown stands off the one behind it)
			var light := clampf(_sunlit((p / radii).normalized(), (d / own_r).normalized(), sun, seen, high) + lift
				- float(t["under"]) * (1.0 - high), 0.0, 1.0)
			var mid: Color = paint[CLUMP_TONE]
			# One soft clump of leaves: a card the shader turns to the eye (all four corners here, its size in UV2).
			var size := leaf_len * CLUMP_CARD * rng.randf_range(SPRAY_LEAF_VARY.x, SPRAY_LEAF_VARY.y) \
				* (HANG_LONGER if hanging else 1.0)
			# (the shader spreads its corners, facing the eye; a hanging one, marked by 2 more, long and unturned)
			LeafClumps.card(b, p, n, size, rng.randf() + (HANGS if hanging else 0.0), mid, light)
	# The mesh's own box is only its clumps' middles: a flat (undrawn) triangle at each end of what its leaves
	# reach makes it as big as the crown looks, for what is cut from view and what measures a tree.
	var leaves := leaf_len * CLUMP_CARD * CLUMP_REACH
	for end: Vector3 in [Vector3(0, radii.y * CLUMP_ROOT + leaves, 0), Vector3(radii.x * CLUMP_WIDEST, 0, 0),
			Vector3(-radii.x * CLUMP_WIDEST, 0, 0), Vector3(0, 0, radii.z * CLUMP_WIDEST),
			Vector3(0, 0, -radii.z * CLUMP_WIDEST)]:
		LeafClumps.reach_to(b, end)
	LeafCull.seen(b, seen, leaf_len * CLUMP_CARD)
	var mesh := LeafClumps.mesh_of(b)
	var mi := MeshInstance3D.new()
	if not t.has("skin"):
		t["skin"] = [b, mi]   # (its fruit sits on these: `_in_leaves`)
	mi.mesh = mesh
	mi.position = at
	mi.material_override = ModelKit.sprays()   # (painted: a glossy kind's shine washed its tones out)
	root.add_child(mi)


## The colour of the next mass of leaves (or frond) of tree `t`: its one leaf colour, or for a limited variety
## the variety's colours in turn (data/varieties.json `leaves`), so a Rainbow crown is many colours.
static func _leaf_of(t: Dictionary) -> Color:
	var hues: Array[Color] = t["hues"]
	if hues.is_empty():
		return t["leaf"]
	t["hue"] = int(t["hue"]) + 1
	return hues[(int(t["hue"]) - 1) % hues.size()]


## A Galaxy tree's stars: small pale lights dotted over the upper faces of its crown (or round a palm's head),
## each blinking on its own beat (star3d.gdshader).
static func _stars(t: Dictionary, centre: Vector3, col: Color) -> void:
	var root: Node3D = t["root"]
	var k: float = t["k"]
	var rng: RandomNumberGenerator = t["rng"]
	var blobs: Array = t["blobs"]
	var mat := ModelKit.star_paint(col)
	for i in ModelKit.scaled(STARS, STARS_FEWEST):
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.1, 1), rng.randf_range(-1, 1)).normalized()
		var p := centre + dir * STAR_REACH * k
		if not blobs.is_empty():
			var blob: Array = blobs[i % blobs.size()]
			dir.y *= float(blob[3])   # (a clump is flatter than it is wide)
			p = (blob[0] as Vector3) + dir * float(blob[1])
		var r := Vector3.ONE * rng.randf_range(STAR_R.x, STAR_R.y) * k
		ModelKit.front_ball(root, p, r, mat, ModelKit.STAR_SIDES, rng.randf(), true)


## A willow's droop: soft leafy masses hanging round the crown's rim, longer than wide, so the crown falls in a
## curtain over the trunk without any stick-like strands. Built in the crown's own space, before it is fitted onto
## its trunk; in a grove the sides a neighbour covers get none, and their shade is the crown's.
static func _droop(t: Dictionary, centre: Vector3) -> void:
	var root: Node3D = t["root"]
	var k: float = t["k"]
	var sh: Dictionary = t["sh"]
	var rng: RandomNumberGenerator = t["rng"]
	var cr := float(sh["crown_r"]) * k
	var shaded := float(t["crowd"]) * Crowding.setting("tree", "shade")
	var n := ModelKit.scaled(WILLOW_FALLS, 5)
	for i in n:
		var a := TAU * i / n + rng.randf_range(-WILLOW_TURN_VARY, WILLOW_TURN_VARY)
		if Crowding.covered(int(t["mask"]), a - root.rotation.y):
			continue
		var long := cr * WILLOW_FALL * rng.randf_range(WILLOW_FALL_VARY_MIN, WILLOW_FALL_VARY_MAX)
		var at := centre + Vector3(cos(a) * cr * WILLOW_RIM, -long * 0.5, sin(a) * cr * WILLOW_RIM)
		var radii := Vector3(cr * WILLOW_FALL_W, long * 0.5, cr * WILLOW_FALL_W)
		_sprayed(t, at, radii, ModelKit.scaled(WILLOW_SPRAYS, WILLOW_SPRAYS_FEWEST),
			cr * SPRAY_WIDE * SPRAY_LEAF * WILLOW_LEAF,
			WILLOW_LIFT - shaded * GROVE_SHADE, true)
		_measure(t, at, radii)


## A palm: a trunk curving up in rings from a swollen foot, narrowing as it goes, and a crown of feather fronds
## in tiers, the top ones reaching up and the lowest hanging (its form's `tiers`, `leaflets` and `lean`: a date
## palm's stand stiffer and more upright than a coconut palm's).
static func _palm(t: Dictionary) -> Vector3:
	var root: Node3D = t["root"]
	var k: float = t["k"]
	var sh: Dictionary = t["sh"]
	var rng: RandomNumberGenerator = t["rng"]
	var top := _ringed_trunk(t, PALM_BARK, float(sh.get("lean", 0.0)), PALM_RINGS, PALM_STOUT)
	_fronds(t, top, FrondMesh.FEATHER)
	return top


## A banana: a soft green stem in sheaths, and a fan of broad paddle leaves arching out of its top.
static func _banana(t: Dictionary) -> Vector3:
	var root: Node3D = t["root"]
	var k: float = t["k"]
	var sh: Dictionary = t["sh"]
	var rng: RandomNumberGenerator = t["rng"]
	var top := _ringed_trunk(t, BANANA_STEM, float(sh.get("lean", 0.0)), BANANA_RINGS, 1.0)
	_fronds(t, top, FrondMesh.PADDLE)
	return top + Vector3(0, 0.05 * k, 0)


## The leaves of a palm or a banana round its trunk's `top`, by its form's `clumps`, `tiers` and `leaflet`: each in
## its leaf colour, lit (LeafClumps.light, from FROND_SUN) by where it points and how far it climbs. None
## hangs before its fruit, on the side the farm is seen from.
static func _fronds(t: Dictionary, top: Vector3, kind: Dictionary) -> void:
	var sh: Dictionary = t["sh"]
	var rng: RandomNumberGenerator = t["rng"]
	var turn := (t["root"] as Node3D).rotation.y
	var tiers: Array = sh["tiers"]
	var n := int(sh["clumps"])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var tier := i % tiers.size()
		var rise := float(tiers[tier][0])
		var at := Transform3D(Basis(Vector3.UP, -(TAU * i / n + rng.randf_range(-FROND_TURN, FROND_TURN))), top)
		var length := float(sh["crown_r"]) * float(t["k"]) * rng.randf_range(FROND_LONG.x, FROND_LONG.y)
		var out := at.basis.x
		var before := out.dot(SEEN_FROM.rotated(Vector3.UP, -turn))
		if tier > 0 and before > (FROND_LOW if tier == tiers.size() - 1 else float(kind["clear"])):
			continue
		var lit := LeafClumps.light(Vector3(out.x, rise, out.z).normalized().dot(FROND_SUN.rotated(Vector3.UP, -turn)),
			rise * FROND_HIGH) + FROND_LIFT + rng.randf_range(-FROND_SHADE, FROND_SHADE)
		var paint: Color = tones(_leaf_of(t), float(t["deep"]), float(t["pale"]), float(t["drift"]))[CLUMP_TONE]
		FrondMesh.leaf(st, at, length, rise, float(tiers[tier][1]), float(sh["leaflet"]) * length, kind, paint, lit,
			rng.randf())
	_leaves_of(t["root"], st)


## A palm's or a banana's trunk: `rings` rings from a swollen foot up to its form's `trunk_h`, narrowing to
## TRUNK_NARROW of its foot's width and leaning `lean` of its height off its foot, further the higher it goes
## (a curve). Returns its top.
static func _ringed_trunk(t: Dictionary, col: Color, lean: float, rings: int, stout: float) -> Vector3:
	var root: Node3D = t["root"]
	var k: float = t["k"]
	var sh: Dictionary = t["sh"]
	var rng: RandomNumberGenerator = t["rng"]
	var h := float(sh["trunk_h"]) * k
	var r := float(sh["trunk_r"]) * k * stout
	var way := rng.randf() * TAU
	var off := Vector3(cos(way), 0, sin(way)) * lean * h
	ModelKit.ball(root, Vector3(0, r * 0.3, 0), r * TRUNK_FOOT, ModelKit.paint(col.darkened(0.12)), Vector3(1, 0.5, 1))
	for i in rings:
		var u := float(i) / rings
		var wide := r * lerpf(1.0, TRUNK_NARROW, u)
		ModelKit.cylinder(root, off * (u * u) + Vector3(0, u * h, 0), wide * 1.1, h / rings * 1.04,
			ModelKit.paint(col.lightened(RING_LIGHT if i % 2 == 0 else 0.0)), wide * 0.9, 8)
	return off + Vector3(0, h, 0)


## The leaves FrondMesh laid into `st`, as one part of the tree.
static func _leaves_of(root: Node3D, st: SurfaceTool) -> void:
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = ModelKit.fronds()
	root.add_child(mi)


# ---------------------------------------------------------------- blossom and fruit


## Blossom through the crown: little five-petal flowers on the outside of the clumps.
static func _blossom(t: Dictionary, centre: Vector3, col: Color) -> void:
	var root: Node3D = t["root"]
	var k: float = t["k"]
	var sh: Dictionary = t["sh"]
	var rng: RandomNumberGenerator = t["rng"]
	var cr := float(sh["crown_r"]) * k
	var ch := maxf(float(sh["crown_h"]) * k, cr * 0.5)
	for i in 14:
		var a := rng.randf() * TAU
		var y := rng.randf_range(-0.2, 0.9)
		var p := centre + Vector3(cos(a) * cr * 0.95 * sqrt(1.0 - y * y * 0.6), y * ch * 0.85,
			sin(a) * cr * 0.95 * sqrt(1.0 - y * y * 0.6))
		ModelKit.ball(root, p, 0.022 * k, ModelKit.paint(col.lightened(rng.randf_range(0.0, 0.15))), Vector3(1, 0.6, 1))


## Fruit, hung the kind's way (FruitClumps): in the leaves of a crown, under a palm's or a banana's head, or straight
## off the trunk. The model always holds them all; the shader shows each one come in its turn, small and green, swell
## and take its colour as the tree's cycle goes (shaders/fruit3d.gdshader), so a tree ripens piece by piece instead of
## changing picture when it comes ready.
static func _fruit(t: Dictionary, centre: Vector3, col: Color) -> void:
	var root: Node3D = t["root"]
	var k: float = t["k"]
	var sh: Dictionary = t["sh"]
	var shape := str(sh.get("fruit_shape", "round"))
	var b := LeafClumps.begin()
	if t.has("skin") and shape != "big":
		_in_leaves(t, b, shape, k * float(sh.get("fruit_size", 1.0)), col)
	else:
		var see := SEEN_FROM.rotated(Vector3.UP, -root.rotation.y)
		var side := see.cross(Vector3.UP)
		var hung: Dictionary = _borne(HANGING, shape)
		for one: Array in hung["at"]:
			FruitClumps.card(b, Vector3(centre.x, centre.y * float(hung["high"]), centre.z)
				+ (side * float(one[0]) + Vector3.UP * float(one[1]) + see * float(one[2])) * k,
				float(hung["across"]) * k, hung["kind"], b.v.size() / 4, col, t["leaf"], HANGING_LIT)
	FruitClumps.stand(root, b)


## What `table` has for fruit of `shape`: a round one's, for a shape this form of tree has no place for.
static func _borne(table: Dictionary, shape: String) -> Variant:
	return table.get(shape, table["round"])


## Fruit spread evenly over the side of the crown the farm sees, each just before the clump of leaves nearest the eye
## there, so all of it shows (owner, 26 Dec; before, two in three were buried), in the colour and light of those
## leaves.
static func _in_leaves(t: Dictionary, b: LeafClumps.Batch, shape: String, k: float, col: Color) -> void:
	var rng: RandomNumberGenerator = t["rng"]
	var skin: LeafClumps.Batch = t["skin"][0]
	var part: MeshInstance3D = t["skin"][1]
	var eye := (SEEN_FROM * cos(IsoProjection.PITCH) + Vector3.UP * sin(IsoProjection.PITCH)).rotated(Vector3.UP,
		-(t["root"] as Node3D).rotation.y)
	var right := Vector3.UP.cross(eye).normalized()
	var up := eye.cross(right)
	var clumps: Array = []   # [where it is in the view, how near, how far its leaves reach, its first corner]
	var lo := Vector2.INF
	var hi := -Vector2.INF
	for i in skin.cards:
		var p := part.position + skin.v[i] * part.scale.x
		var at := Vector2(p.dot(right), p.dot(up))
		var reach := -skin.uv2[i].x * FRUIT_LEAF   # (its card keeps its size when a crown is drawn in and merged)
		clumps.append([at, p.dot(eye), reach, i])
		lo = lo.min(at - Vector2.ONE * reach)
		hi = hi.max(at + Vector2.ONE * reach)
	var kinds: Array = _borne(FRUIT_KINDS, shape)
	var size: float = _borne(FRUIT_R, shape)
	var spin := rng.randf() * TAU
	for i in FRUIT_SPOTS:
		var r := size * k * rng.randf_range(FRUIT_VARY.x, FRUIT_VARY.y)
		var out := sqrt((i + FRUIT_FROM) / FRUIT_SPOTS) * FRUIT_SPREAD
		var at := (lo + hi) * 0.5 + Vector2.from_angle(i * LeafClumps.GOLDEN_TURN + spin) * out * (hi - lo) * 0.5 \
			+ Vector2(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5)) * r
		var near: Array = []
		for clump: Array in clumps:
			if at.distance_to(clump[0]) < float(clump[2]) and (near.is_empty() or clump[1] > near[1]):
				near = clump
		if near.is_empty():
			continue   # (no leaves there: a gap at the crown's edge)
		var kind: Array = kinds[i % kinds.size()]
		var leaves := skin.c[near[3]]
		FruitClumps.card(b, right * at.x + up * at.y + eye * (float(near[1]) + r * 0.5), r * float(kind[1]), kind[0], i, col,
			leaves, leaves.a, skin.turns)
