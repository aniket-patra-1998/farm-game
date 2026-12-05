class_name SnowflakeModel
## The snowflakes that drift down the screen while it snows (owner, 5 Dec: the look picked from the winter finds
## sheet; data/finds.json `snowflake`). Each is six arms in a flat star, with more on each arm the rarer it is:
## side branches, beads at the tips, a gold heart, all gold for the rarest. Built here for their pictures
## (IconMaker), which SnowDrift lets fall.

const IDS := ["star_flake", "fern_flake", "frost_bloom", "crystal_star", "golden_flake"]   # not-ui: rarest last
const WHITE := Color("#f4f7fb")
const ICE_BLUE := Color("#bfe3ff")
const SHINE := 0.6
const ARM := 0.26            # an arm's length, from the heart
const ARM_HALF := Vector2(0.018, 0.012)   # an arm's half width and half depth
const TWIG := Vector3(0.012, 0.08, 0.01)  # a side branch's half width, length and half depth
const TWIG_TURN := 0.8       # how far a side branch turns from its arm (radians)
const BEAD := 0.03
const HEART := Vector2(0.05, 0.07)        # the heart's radius, plain and rare


## Kind `id` as a flat star in the plane facing `towards` (its picture's camera); null for an id not a snowflake.
static func build(id: String, towards := Basis.IDENTITY) -> Node3D:
	var kind := IDS.find(id)
	if kind < 0:
		return null
	var root := Node3D.new()
	var flake := Node3D.new()
	flake.basis = towards
	flake.position = Vector3(0, ARM + BEAD, 0)   # (standing on the ground, as a picture frames a thing)
	root.add_child(flake)
	var mat: Material = ModelKit.gold() if kind == 4 else ModelKit.paint(ICE_BLUE if kind >= 2 else WHITE, SHINE)
	for k in 6:
		var arm := Node3D.new()
		arm.rotation.z = TAU * k / 6.0
		flake.add_child(arm)
		ModelKit.box(arm, Vector3(-ARM_HALF.x, 0, -ARM_HALF.y), Vector3(ARM_HALF.x, ARM, ARM_HALF.y), mat)
		if kind >= 1:   # side branches: one pair, then two
			for y: float in ([0.14] if kind == 1 else [0.1, 0.18]):
				for s: float in [-1.0, 1.0]:
					var twig := Node3D.new()
					twig.position = Vector3(0, y, 0)
					twig.rotation.z = s * TWIG_TURN
					arm.add_child(twig)
					ModelKit.box(twig, Vector3(-TWIG.x, 0, -TWIG.z), Vector3(TWIG.x, TWIG.y, TWIG.z), mat)
		if kind >= 2:   # a bead at each tip
			ModelKit.ball(arm, Vector3(0, ARM, 0), BEAD, mat)
	ModelKit.ball(flake, Vector3.ZERO, HEART.x if kind < 3 else HEART.y, ModelKit.gold() if kind >= 3 else mat)
	return root
