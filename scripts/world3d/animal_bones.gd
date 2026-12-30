class_name AnimalBones
extends RefCounted
## The bones of an animal made as a file, and its moves (tools/animal_art's export.py `_rigged`). A file used to
## hold every move as a second copy of the whole mesh (17 of them: nine tenths of the file); now each point
## follows up to four bones, and a move says how far each bone goes from where it rests. The game adds the moves
## it wants bone by bone (`want`, `pose`): rest + each move's change x its strength, the very sum the stored
## copies gave point by point, so an animal moves as it did.
##
## A bone's place here is any 3x4 (a sum of moves stretches and leans a bone, which a Skeleton3D's turn-and-size
## poses can't hold), so the bones are the renderer's own (a RenderingServer skeleton this object keeps and
## frees), not a Skeleton3D node's: the one the file comes with is left idle.

const EXTRAS := "extras"        # where a file's node keeps what its exporter wrote beside the mesh
const KEPT := "animal_moves"    # where a mesh keeps its moves once read (every animal of the kind shares them)
const AXES := 4                 # a bone's place: its three axes and where it is
const WALK := "walk_"           # a walk frame's move: walk_00, walk_01..
const AFRESH := 240             # poses after which the sum is made anew (adding changes to it drifts a hair)


var moves: Moves
var shifted := 0.0                  # how far the last pose moved any part of it, at most (its file's units)
var _skeleton := RID()
var _want := PackedFloat64Array()   # how much of each move is wanted now
var _place := Transform3D.IDENTITY  # where the mesh was when its hair last moved
var _swing: HairSwing               # its loose hair's weight (null: it has none)
var _stale := true                  # the bones are not yet where `_want` puts them
var _at := PackedVector3Array()     # where the bones are (`places`), kept from pose to pose..
var _in := PackedFloat64Array()     # ..with how much of each move in it..
var _moved := PackedInt32Array()    # ..and the moves whose strength has changed since
var _touched := PackedByteArray()   # the bones moved in this pose (1 each): only they are told to the renderer
var _poses := AFRESH                # poses since the sum was made anew
var _roots := PackedVector3Array()  # where its hair is rooted (kept, not made anew each pose)


## A kind's moves, as read from its file once: shared by every animal of the kind.
class Moves:
	extends RefCounted
	var rest := PackedVector3Array()            # every bone as the animal stands (AXES vectors each)
	var names: Array[String] = []               # the moves, in the file's order
	var where: Array[PackedInt32Array] = []     # for each move: the bones it carries (each as its place in `rest`)
	var change: Array[PackedVector3Array] = []  # ..and how far it carries each (AXES vectors a bone)
	var hips := {}                              # move -> the point its body tips about in it (Animal3D._hips)
	var hair := PackedInt32Array()              # its loose hair's bones (each as its place in `rest`): HairSwing..
	var hair_of := PackedInt32Array()           # ..the bone each hangs from..
	var hair_at := PackedVector3Array()         # ..and the middle of its hair
	var box := AABB()                           # the animal as it stands (what its sizes are measured by)
	var built := AABB()                         # ..and its mesh's own, before its bones stand it up
	var reaches := PackedFloat64Array()          # how far each move carries anything (`reach`), below 0: not asked yet

	func bones() -> int:
		return rest.size() / AnimalBones.AXES

	## How far move `k` at full strength carries any point of the animal, at most: a bone's change is a straight sum, so
	## no point inside the mesh's box goes further than one of its corners. Worked out when first asked.
	func reach(k: int) -> float:
		if reaches.size() != names.size():   # (none kept with its kind: Animal3D.kept_reach)
			reaches.resize(names.size())
			reaches.fill(-1.0)
		if reaches[k] < 0.0:
			var most := 0.0
			var far := change[k]
			for c in range(0, far.size(), AnimalBones.AXES):
				for corner in 8:
					var p := built.get_endpoint(corner)
					most = maxf(most, (far[c] * p.x + far[c + 1] * p.y + far[c + 2] * p.z + far[c + 3]).length_squared())
			reaches[k] = sqrt(most)
		return reaches[k]

	## Where the point `at`, following `bones` by `weights` (four of each, from `first`), is with move `k` at
	## full strength and no other (k -1: as the animal stands).
	func moved(at: Vector3, bones: PackedInt32Array, weights: PackedFloat32Array, first: int, k: int) -> Vector3:
		var out := Vector3.ZERO
		for j in 4:
			var w := weights[first + j]
			if w <= 0.0:
				continue
			var o := bones[first + j] * AnimalBones.AXES
			var x := rest[o]
			var y := rest[o + 1]
			var z := rest[o + 2]
			var origin := rest[o + 3]
			var mine := where[k].find(o) if k >= 0 else -1
			if mine >= 0:
				var c := change[k]
				x += c[mine * AnimalBones.AXES]
				y += c[mine * AnimalBones.AXES + 1]
				z += c[mine * AnimalBones.AXES + 2]
				origin += c[mine * AnimalBones.AXES + 3]
			out += (x * at.x + y * at.y + z * at.z + origin) * w
		return out


## The bones of the animal file drawn by `mi`, or null when its file has none (a mesh that only stands). The
## Skeleton3D the file came with is left idle: `mi` no longer follows it.
static func of(mi: MeshInstance3D) -> AnimalBones:
	var kind := moves_of(mi)
	if kind == null:
		return null
	mi.skin = null
	mi.skeleton = NodePath()
	var out := AnimalBones.new()
	out.moves = kind
	out._want.resize(kind.names.size())
	out._in.resize(kind.names.size())
	out._swing = HairSwing.new() if not kind.hair.is_empty() else null
	return out


## Another animal's own bones for the same kind (a copy of an animal shares its mesh, never its pose).
func another() -> AnimalBones:
	var out := AnimalBones.new()
	out.moves = moves
	out._want.resize(moves.names.size())
	out._in.resize(moves.names.size())
	out._swing = HairSwing.new() if not moves.hair.is_empty() else null
	return out


## The moves of the file drawn by `mi` (read once a mesh), or null when it has none.
static func moves_of(mi: MeshInstance3D) -> Moves:
	if mi == null or mi.mesh == null:
		return null
	if mi.mesh.has_meta(KEPT):
		return mi.mesh.get_meta(KEPT)
	var wrote: Variant = mi.get_meta(EXTRAS) if mi.has_meta(EXTRAS) else null
	if not wrote is Dictionary or not (wrote as Dictionary).has("rest"):
		return null
	var kind := Moves.new()
	for bone: Array in wrote["rest"]:
		kind.rest.append_array(_axes(bone))
	var by_move: Dictionary = wrote["moves"]
	for move: String in by_move:
		var bones := PackedInt32Array()
		var far := PackedVector3Array()
		var carried: Dictionary = by_move[move]
		for bone: String in carried:
			bones.append(int(bone) * AXES)
			far.append_array(_axes(carried[bone]))
		kind.names.append(move)
		kind.where.append(bones)
		kind.change.append(far)
	var hair: Dictionary = wrote.get("hair", {})
	for k in (hair.get("bone", []) as Array).size():
		kind.hair.append(int(hair["bone"][k]) * AXES)
		kind.hair_of.append(int(hair["of"][k]) * AXES)
		var mid: Array = hair["at"][k]
		kind.hair_at.append(Vector3(float(mid[0]), float(mid[1]), float(mid[2])))
	var box: Array = wrote["box"]
	var low := Vector3(float(box[0][0]), float(box[0][1]), float(box[0][2]))
	kind.box = AABB(low, Vector3(float(box[1][0]), float(box[1][1]), float(box[1][2])) - low)
	kind.built = mi.mesh.get_aabb()
	mi.mesh.set_meta(KEPT, kind)
	return kind


## Lets `mi` go from what its file came with once its moves are read (its mesh keeps those: `moves_of`): the file's own
## list of them, and the Skeleton3D it hangs under, both idle. A copy of an animal copied both: some 180 KB each, 300 MB
## on a farm of fifteen hundred (24 Dec).
static func lighten(mi: MeshInstance3D) -> void:
	if moves_of(mi) == null:
		return
	if mi.has_meta(EXTRAS):
		mi.remove_meta(EXTRAS)
	var idle := mi.get_parent() as Skeleton3D
	if idle == null or idle.get_parent() == null:
		return
	var under := idle.get_parent()
	var stands := idle.transform * mi.transform
	mi.owner = null
	idle.remove_child(mi)
	under.remove_child(idle)
	idle.free()
	under.add_child(mi)
	mi.transform = stands


## The box of the animal drawn by `mi` as it stands: its file's own word when it has bones (a mesh's box is of
## its points as built, before its bones stand it up), else the mesh's.
static func box_of(mi: MeshInstance3D) -> AABB:
	var kind := moves_of(mi)
	return kind.box if kind != null else mi.get_aabb()


## Which move is called `move` (-1: the file has none of that name).
func index(move: String) -> int:
	return moves.names.find(move)


## Asks for `weight` of move `k` (as a blend shape's weight was set).
func want(k: int, weight: float) -> void:
	if _want[k] != weight:
		if _want[k] == _in[k]:
			_moved.append(k)
		_want[k] = weight
		_stale = true


## Whether its hair hangs still (or it has none).
func hair_at_rest() -> bool:
	return _swing == null or _swing.at_rest()


## Puts `mi`'s bones where the wanted moves add up to, its loose hair a little behind them: `place` is where the mesh
## is on the farm, `delta` the seconds since the last; `near` whether it is seen close enough for loose hair to show.
## Nothing to work out when nothing was asked since and it is still, and only what changed is worked out.
func pose(mi: MeshInstance3D, place := Transform3D.IDENTITY, delta := 0.0, near := true) -> void:
	if not _skeleton.is_valid():
		_skeleton = RenderingServer.skeleton_create()
		RenderingServer.skeleton_allocate_data(_skeleton, moves.bones())
	# (A MeshInstance3D lets go of what it draws on each time it enters the tree: asked again, at no cost.)
	RenderingServer.instance_attach_skeleton(mi.get_instance(), _skeleton)
	var hangs := _swing != null and near and HairSwing.on
	var swings := hangs and delta > 0.0 and (_stale or place != _place or not _swing.at_rest())
	if _swing != null and not hangs and _swing.let_go():
		for o in moves.hair:   # (back with the bones they hang from)
			_touched[o / AXES] = 1
		_stale = true
	shifted = 0.0
	if not _stale and not swings:
		return
	_stale = false
	_add_up()
	if swings:
		_place = place
		_let_hang(place, delta)
	for b in _touched.size():
		if _touched[b] == 1:
			var o := b * AXES
			RenderingServer.skeleton_bone_set_transform(_skeleton, b,
				Transform3D(_at[o], _at[o + 1], _at[o + 2], _at[o + 3]))
	_touched.fill(0)


## Brings `_at` to the moves wanted now: the change of each one asked for since, added to what was there.
func _add_up() -> void:
	_poses += 1
	if _poses > AFRESH:
		_poses = 0
		_at = places()
		_in = _want.duplicate()
		_moved.clear()
		_touched.resize(moves.bones())
		_touched.fill(1)
		return
	for k in _moved:
		var w := _want[k] - _in[k]
		if w == 0.0:
			continue
		_in[k] = _want[k]
		shifted += absf(w) * moves.reach(k)
		var bones := moves.where[k]
		var far := moves.change[k]
		var c := 0
		for o in bones:
			_at[o] += far[c] * w
			_at[o + 1] += far[c + 1] * w
			_at[o + 2] += far[c + 2] * w
			_at[o + 3] += far[c + 3] * w
			_touched[o / AXES] = 1
			c += AXES
	_moved.clear()


## Puts the hair's bones where the hair is: behind the bones they hang from, and with them again once it is still.
func _let_hang(place: Transform3D, delta: float) -> void:
	var n := moves.hair.size()
	_roots.resize(n)
	for k in n:
		var o := moves.hair_of[k]
		var p := moves.hair_at[k]
		_roots[k] = place * (_at[o] * p.x + _at[o + 1] * p.y + _at[o + 2] * p.z + _at[o + 3])
	var off := _swing.step(_roots, delta)
	var still := _swing.at_rest()
	var back := place.basis.inverse()
	for k in n:
		var o := moves.hair[k]
		var by := Vector3.ZERO if still else back * off[k]
		RenderingServer.skeleton_bone_set_transform(_skeleton, o / AXES,
			Transform3D(_at[o], _at[o + 1], _at[o + 2], _at[o + 3] + by))
		_touched[o / AXES] = 0


## Every bone's place for the moves wanted now (AXES vectors a bone): where it rests, and each wanted move's
## change by its strength.
func places() -> PackedVector3Array:
	var at := moves.rest.duplicate()
	for k in _want.size():
		var w := _want[k]
		if w == 0.0:
			continue
		var bones := moves.where[k]
		var far := moves.change[k]
		for j in bones.size():
			var o := bones[j]
			var c := j * AXES
			at[o] += far[c] * w
			at[o + 1] += far[c + 1] * w
			at[o + 2] += far[c + 2] * w
			at[o + 3] += far[c + 3] * w
	return at


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _skeleton.is_valid():
		RenderingServer.free_rid(_skeleton)


static func _axes(numbers: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for k in AXES:
		out.append(Vector3(float(numbers[k * 3]), float(numbers[k * 3 + 1]), float(numbers[k * 3 + 2])))
	return out
