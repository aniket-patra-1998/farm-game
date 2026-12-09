class_name WildBird
extends Node3D
## One of the farm's wild birds (owner, 9 Dec: every bird on the farm is one of these): a songbird made by the
## animal tool on the template the chickens and ducks come from (tools/animal_art, families/bird.py, `_S`), so it
## has the farm animals' face and outline. It stands with its feet at this node's origin, facing +X, wings folded;
## `open` lifts them (the file's `wing_flap` move), so whoever flies it beats them.
## Who uses it: Perches (birds landing on fences and hedges), the birdhouse and the birdbath (DecorModel), the
## fruit trees' Hummingbird.

const KINDS: Array[String] = ["sparrow", "robin", "bluebird", "cardinal", "goldfinch", "blackbird"]
const WINGS := "wing_flap"   # not-ui (the move's name in the file)

var _mesh: MeshInstance3D
var _bones: AnimalBones
var _wings := -1


## A bird of `kind` (one of KINDS, or "hummingbird"), `long` tiles from beak to tail. Without its file: a bare
## node (nothing to see, nothing to break).
static func make(kind: String, long: float) -> WildBird:
	var bird := WildBird.new()
	var model := AssetRegistry.instance(kind)
	var parts := model.find_children("*", "MeshInstance3D", true, false) if model != null else []   # not-ui (a class)
	if parts.is_empty():
		if model != null:
			model.free()
		return bird
	bird._mesh = parts.front() as MeshInstance3D
	var stands := DecorModel._relative(model, bird._mesh) * AnimalBones.box_of(bird._mesh)
	var fit := long / maxf(stands.size.x, 0.001)
	var middle := stands.get_center() * fit
	model.scale = Vector3.ONE * fit
	model.position = Vector3(-middle.x, -stands.position.y * fit, -middle.z)
	bird.add_child(model)
	bird._bones = AnimalBones.of(bird._mesh)
	bird._wings = bird._bones.index(WINGS) if bird._bones != null else -1
	for part: Node in bird.find_children("*", "", true, false) + [bird]:
		part.set_meta(ModelKit.KEEP, true)   # (a boned model: never merged into another's one mesh)
	ModelKit.no_shadows(bird)
	return bird


## Any one of the songbirds, by `rng`.
static func any(rng: RandomNumberGenerator, long: float) -> WildBird:
	return make(KINDS[rng.randi() % KINDS.size()], long)


## Its wings `share` open: 0 folded along its sides, 1 lifted to the top of a beat.
func open(share: float) -> void:
	if _bones == null or _wings < 0 or not is_instance_valid(_mesh):
		return
	_bones.want(_wings, clampf(share, 0.0, 1.0))
	_bones.pose(_mesh)
