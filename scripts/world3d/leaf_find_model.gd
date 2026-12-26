class_name LeafFindModel
## The leaves that drift down the screen in Leaf Fall, to catch (data/finds.json `autumn_leaf`): one flat leaf each, of
## the farm's own fallen ones (art/textures/fallen_leaves.png), in a colour of its own, the rarest gold. Built here for
## their pictures (IconMaker), which SnowDrift lets fall.

const LEAVES := {   # not-ui: id -> [its shape (Autumn.SHAPES), its colour], rarest last
	"oak_leaf": [3, Color("#e8842c")], "willow_leaf": [2, Color("#d9b93a")], "cherry_leaf": [1, Color("#f08fab")],
	"crimson_maple_leaf": [0, Color("#cf2f3a")], "golden_maple_leaf": [0, Color("#ffc933")],
}
const ACROSS := 0.62         # tiles, as a picture frames a thing
const TURNS := 0.35          # it leans, as a leaf held up does (radians)
const CUT := 0.5


## Kind `id` as a flat leaf in the plane facing `towards` (its picture's camera); null for an id not one of these.
static func build(id: String, towards := Basis.IDENTITY) -> Node3D:
	if not LEAVES.has(id):
		return null
	var root := Node3D.new()
	var card := QuadMesh.new()
	card.size = Vector2.ONE * ACROSS
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(FallingLeaves.SHAPES)
	mat.albedo_color = LEAVES[id][1]
	mat.uv1_scale = Vector3(1.0 / Autumn.SHAPES.size(), 1, 1)
	mat.uv1_offset = Vector3(float(LEAVES[id][0]) / Autumn.SHAPES.size(), 0, 0)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = CUT
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.8
	var leaf := MeshInstance3D.new()
	leaf.mesh = card
	leaf.material_override = mat
	leaf.basis = towards * Basis(Vector3.BACK, TURNS)
	leaf.position = Vector3(0, ACROSS * 0.5, 0)
	root.add_child(leaf)
	return root
