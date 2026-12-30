class_name GoldVane
extends RefCounted
## The gold weathervane on an animal home's crown tower at its biggest size (owner, 3 Dec: a flat gold vane of the
## home's animal, cut from its Market picture): a thin plate on the tower's rod, showing the animal's own picture
## in gold (ItemIcons), turning with the shared wind and crossed now and then by a band of light
## (shaders/vane3d.gdshader). A building's model has the rod and a mark where the vane stands (a part named
## `vane_cow`, its scale the vane's height: BuildingModel "crown_tower"); a picture is made on the phone, so no
## file can carry it: the game hangs the plate there (`hang`), as it hangs a home's signboard (GateSign). One
## draw a home; every home of an animal shares one material.

const MARK := "vane"              # a model's part that marks where its vane stands (its name carries the animal)
const SHADER := "res://shaders/vane3d.gdshader"

static var _mesh: ArrayMesh
static var _materials := {}       # animal -> the material of its vanes


## The name of the part that marks where `animal`'s vane stands.
static func mark_name(animal: String) -> String:
	return "%s_%s" % [MARK, animal]


## Which animal the mark `n` is for ("" when it is not a vane's mark).
static func animal_of(n: Node) -> String:
	var words := String(n.name).split("_", true, 1)
	return words[1] if words.size() == 2 and words[0] == MARK else ""


## Hangs the vane on each of `model`'s marks: the farm does, for every home it shows (Objects3D). A mark asked
## again keeps its vane.
static func hang(model: Node) -> void:
	for c in model.find_children(MARK + "_*", "Node3D", true, false):   # not-ui (a part's name, a class)
		var mark := c as Node3D
		if mark.get_child_count() > 0:
			continue
		var plate := MeshInstance3D.new()
		plate.mesh = mesh()
		plate.material_override = material(animal_of(mark))
		plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mark.add_child(plate)


## The plate every vane shares: one tile square, standing on its bottom edge's middle (the mark's scale sizes it),
## its UV running over the picture. Seen from both sides.
static func mesh() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners := [Vector3(-0.5, 1, 0), Vector3(0.5, 1, 0), Vector3(0.5, 0, 0), Vector3(-0.5, 0, 0)]
	var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for corner: int in [0, 1, 2, 0, 2, 3]:
		st.set_normal(Vector3(0, 0, 1))
		st.set_uv(uvs[corner])
		st.add_vertex(corners[corner])
	_mesh = st.commit()
	return _mesh


## The material of every vane that shows `animal`: its Market picture (blank until it is made, then there).
static func material(animal: String) -> ShaderMaterial:
	if not _materials.has(animal):
		var m := ShaderMaterial.new()
		m.shader = load(SHADER)
		m.set_shader_parameter("picture", ItemIcons.drawn_of(animal))
		_materials[animal] = m
	return _materials[animal]
