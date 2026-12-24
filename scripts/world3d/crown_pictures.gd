class_name CrownPictures
extends Node
## Trees' crowns as pictures (Quality `crown_pictures`: the low level; owner, 23 Dec, from a before and after sheet).
## A crown is some three hundred leaf cards one over another, and on a weak phone those were the dearest thing on the
## farm (an A05s: 60 of a frame's 163 ms, 122 of 268 on a full farm). The farm's camera never turns, so a crown is
## drawn once, whole and at its best, into a picture (crown3d with CROWN_PICTURE), and from then on one card
## shows it (crown_card3d), as the crops' pictures do. Its trunk, fruit and stars stay as they are, in the same mesh.
## A tree is a part of its own (MeshInstance3D) or a batch of an orchard's (MultiMeshInstance3D): the same mesh, the
## same picture (`_mesh_of`).
##
## `dress` shows a tree so as soon as its picture is taken (its own leaves until then), `undress` gives it its leaves
## back (the player picked a higher level). Its fruit are turned to the camera as discs at the same time (fruit_card3d):
## as balls they were 700 to 1,000 triangles a tree, the most of what a full farm drew more of (23 Dec).
## Pictures are taken together, one for each crown the farm has: trees of a
## look share a mesh (Instancer), and so a picture.

const CELL := 192         # a picture's side in pixels: more than a tree is across on a weak phone's screen
const MOST := 36          # crowns taken together
const ROOM := 1.06        # a picture is this much wider than its crown
const REACH := 0.5        # how far a clump's leaves reach from its middle, of its card's width..
const HANG_REACH := 0.9   # ..and a hanging one's (crown3d `hang_shape`)
const APART := 12.0       # crowns stand this far in front of the picture's camera, which sees twice as far
const BALLS := &"ball_fruit"   # on a tree's mesh: its surfaces of fruit that are balls
const FULL := &"crown_full"   # on a part shown as a picture: its own mesh
const CARD_SHADER := "res://shaders/crown_card3d.gdshader"
const FRUIT_CARD_SHADER := "res://shaders/fruit_card3d.gdshader"
const FRUIT_LOOK: Array[StringName] = [&"albedo", &"unripe", &"edge", &"span", &"small", &"sway", &"swing",
	&"swing_pace"]
const DISC_SIDES := 10       # a fruit's disc: with this many sides and a round shade it is round on a phone's screen..
const DISC_OVER := 1.03      # ..made this much wider, to cover as much as the round it stands for
const BALL_OFF := 0.12       # a fruit's points lie this near a ball's (of its radius), or it is no ball

var _cards := {}      # a tree's mesh (its id) -> [it (WeakRef), its look with a card for a crown or null (none)]
var _waiting := {}    # a tree's mesh whose picture is to come -> the parts to show it on (WeakRef)
var _view: SubViewport
var _taking: Array = []   # what the picture being taken shows: [{mesh, surfaces, middle, half}], cell by cell
var _across := 1          # its cells to a side
var _drawn := false       # it was drawn at the end of the last frame


static func wanted() -> bool:
	return bool(Quality.value("crown_pictures")) and DisplayServer.get_name() != "headless"


## How many crowns are still without their picture (Objects3D.settled).
func pending() -> int:
	return _waiting.size()


## Shows every crown under `tree` as its picture, now or when it is taken.
func dress(tree: Node) -> void:
	for mi in _parts(tree):
		if mi.has_meta(FULL):
			continue
		var mesh := _mesh_of(mi)
		if _has_card(mesh):
			_show(mi, mesh)
		elif not _crown_of(mesh).is_empty():
			if not _waiting.has(mesh):
				_waiting[mesh] = []
			(_waiting[mesh] as Array).append(weakref(mi))
		else:
			_keep(mesh, _with_discs(mesh, mesh))   # (a palm: no crown, but nuts)
			_show(mi, mesh)


## Gives every crown under `tree` its own leaves back.
func undress(tree: Node) -> void:
	for mi in _parts(tree):
		if not mi.has_meta(FULL):
			continue
		var full: Mesh = mi.get_meta(FULL)
		mi.remove_meta(FULL)
		_swap(mi, full, full)


func _has_card(full: Mesh) -> bool:
	return _cards.has(full.get_instance_id())


## Keeps the look of a tree's mesh for as long as a tree has that mesh, and lets go of those no tree has any more: a
## look built again later is a new mesh with a new picture, and the old ones piled up in a phone's memory (23 Dec).
func _keep(full: Mesh, card: Mesh) -> void:
	for id: int in _cards.keys():
		if (_cards[id][0] as WeakRef).get_ref() == null:
			_cards.erase(id)
	_cards[full.get_instance_id()] = [weakref(full), card]


## Forgets the crowns still to be taken (the level went up before they were).
func stop() -> void:
	_waiting.clear()


static func _parts(tree: Node) -> Array[GeometryInstance3D]:
	var out: Array[GeometryInstance3D] = []
	for n: Node in tree.find_children("*", "GeometryInstance3D", true, false) + [tree]:   # not-ui
		if _mesh_of(n) != null:
			out.append(n)
	return out


## The mesh `part` draws, once or in a batch (null: neither, or a plain shape).
static func _mesh_of(part: Node) -> ArrayMesh:
	if part is MeshInstance3D:
		return (part as MeshInstance3D).mesh as ArrayMesh
	var batch := part as MultiMeshInstance3D
	return batch.multimesh.mesh as ArrayMesh if batch != null and batch.multimesh != null else null


## Which surfaces of `mesh` are a crown's leaves.
static func _crown_of(mesh: Mesh) -> Array[int]:
	var out: Array[int] = []
	for k in mesh.get_surface_count():
		var m := mesh.surface_get_material(k) as ShaderMaterial
		if m != null and m.shader != null and m.shader.resource_path == ModelKit.CROWN_SHADER:
			out.append(k)
	return out


## Which surfaces of `mesh` are fruit, each a ball (a bunch or a pod is left as it is). Worked out once a mesh, and
## kept on it: reading a mesh back waits for the graphics chip.
static func _fruit_of(mesh: Mesh) -> Array[int]:
	var out: Array[int] = []
	if mesh.has_meta(BALLS):
		out.assign(mesh.get_meta(BALLS))
		return out
	for k in mesh.get_surface_count():
		var m := mesh.surface_get_material(k) as ShaderMaterial
		if m != null and m.shader != null and m.shader.resource_path == ModelKit.FRUIT_SHADER \
				and not _discs(mesh.surface_get_arrays(k), Basis.IDENTITY).is_empty():
			out.append(k)
	mesh.set_meta(BALLS, out)
	return out


## The fruit in a surface's `arrays` as discs seen the way the camera is turned (`facing`); [] when one is no ball. A
## fruit's points lie together, each with its middle and its turn (ModelKit.fruit_arrays).
static func _discs(arrays: Array, facing: Basis) -> Array:
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var uv2: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var tints: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var made := {"at": PackedVector3Array(), "on": PackedVector3Array(), "tint": PackedColorArray(),
		"turn": PackedVector2Array(), "out": PackedVector2Array(), "faces": PackedInt32Array()}
	var from := 0
	while from < at.size():
		var to := from
		var middle := Vector3(uv[from].x, uv[from].y, uv2[from].x)
		var half := Vector3.ZERO
		var seen := Vector3.ZERO
		while to < at.size() and uv[to] == uv[from] and uv2[to] == uv2[from]:
			half = half.max((at[to] - middle).abs())
			seen = seen.max(((at[to] - middle) * facing).abs())
			to += 1
		if minf(half.x, minf(half.y, half.z)) <= 0.0:
			return []
		for i in range(from, to):
			if absf(((at[i] - middle) / half).length() - 1.0) > BALL_OFF:
				return []
		var first: int = made["at"].size()
		for k in DISC_SIDES:
			var way := Vector2.from_angle(TAU * (k + 0.5) / DISC_SIDES)
			made["at"].append(middle)
			made["on"].append(Vector3(way.x, way.y, 0.0))
			made["tint"].append(tints[from] if not tints.is_empty() else Color.WHITE)
			made["turn"].append(Vector2(uv2[from].y, 0.0))
			made["out"].append(way * Vector2(seen.x, seen.y) * DISC_OVER)
			if k >= 2:
				made["faces"].append_array([first, first + k - 1, first + k])
		from = to
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = made["at"]
	out[Mesh.ARRAY_NORMAL] = made["on"]
	out[Mesh.ARRAY_COLOR] = made["tint"]
	out[Mesh.ARRAY_TEX_UV] = made["turn"]
	out[Mesh.ARRAY_TEX_UV2] = made["out"]
	out[Mesh.ARRAY_INDEX] = made["faces"]
	return out


## `look` (a tree's mesh, or that with its card) with the fruit of `full` as discs; null when `full` has none.
static func _with_discs(look: ArrayMesh, full: ArrayMesh) -> ArrayMesh:
	var fruit := _fruit_of(full)
	if fruit.is_empty():
		return null
	var kept: Array = look.get("_surfaces")   # not-ui
	for k in fruit:
		var of := full.surface_get_material(k) as ShaderMaterial
		var m := ShaderMaterial.new()
		m.shader = load(FRUIT_CARD_SHADER)
		for name in FRUIT_LOOK:
			var v: Variant = of.get_shader_parameter(name)
			if v != null:
				m.set_shader_parameter(name, v)
		var discs := ArrayMesh.new()
		discs.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _discs(full.surface_get_arrays(k), PaintedCrops.facing()))
		discs.surface_set_material(0, m)
		var box: AABB = kept[k]["aabb"]
		kept[k] = (discs.get("_surfaces") as Array)[0].duplicate()   # not-ui
		kept[k]["aabb"] = box   # (as big as its fruit were, to the camera)
	var out := ArrayMesh.new()
	out.set("_surfaces", kept)   # not-ui
	return out


func _show(mi: GeometryInstance3D, full: Mesh) -> void:
	var card: Mesh = _cards[full.get_instance_id()][1]
	if card == null:
		return
	mi.set_meta(FULL, full)
	_swap(mi, full, card)


## `part`, one of the two looks of `full`, shows `to`: its crown's own material there, ripening as it was.
static func _swap(part: GeometryInstance3D, full: Mesh, to: Mesh) -> void:
	if part is MultiMeshInstance3D:
		(part as MultiMeshInstance3D).multimesh.mesh = to   # (a batch has no materials of its own over its mesh's)
		return
	var mi := part as MeshInstance3D
	var kept: Dictionary = mi.get_meta(Objects3D.CLOCKED, {})
	var was := {}
	for k in _crown_of(full) + _fruit_of(full):
		was[k] = mi.get_surface_override_material(k)
	mi.mesh = to
	for k: int in was:
		var m := to.surface_get_material(k) as ShaderMaterial
		var timed := was[k] as ShaderMaterial
		if kept.has(k):
			kept[k] = m
		if timed != null and timed.get_shader_parameter(Objects3D.TIMES[0]) != null:
			mi.set_surface_override_material(k, Objects3D.timed_material(m,
				Objects3D.TIMES.map(func(time: StringName) -> float: return float(timed.get_shader_parameter(time)))))
		else:
			mi.set_surface_override_material(k, null)


func _process(_delta: float) -> void:
	if _drawn:
		_drawn = false
		GpuRead.take(_view, _taken)
	elif _taking.is_empty() and not _waiting.is_empty():
		_begin()


## Sets up the next crowns side by side before the picture's camera, to be drawn at the end of this frame.
func _begin() -> void:
	var facing := PaintedCrops.facing()
	for mesh: Mesh in _waiting.keys():
		if (_waiting[mesh] as Array).all(func(part: WeakRef) -> bool: return part.get_ref() == null):
			_waiting.erase(mesh)   # (sold, or built again, before its turn)
		elif _taking.size() < MOST:
			_taking.append(_measured(mesh as ArrayMesh, facing))
	if _taking.is_empty():
		return
	if _view == null:
		_view = _studio(facing)
	_across = ceili(sqrt(_taking.size()))
	_view.size = Vector2i.ONE * CELL * _across
	(_view.get_child(0) as Camera3D).size = _across
	var stage := _view.get_child(1)
	for old in stage.get_children():
		old.queue_free()
	for i in _taking.size():
		stage.add_child(_posed(_taking[i], i, facing))
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	_drawn = true


## A world of its own with the farm's camera and nothing else in it.
func _studio(facing: Basis) -> SubViewport:
	var vp := SubViewport.new()
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.transform = Transform3D(facing, facing.z * APART)
	camera.far = APART * 2.0
	vp.add_child(camera)
	vp.add_child(Node3D.new())
	add_child(vp)
	return vp


## A crown and how much of the view it fills: where its middle is, and half its picture's side.
static func _measured(mesh: ArrayMesh, facing: Basis) -> Dictionary:
	var lo := Vector3.INF
	var hi := -Vector3.INF
	var surfaces := _crown_of(mesh)
	for k in surfaces:
		var arrays := mesh.surface_get_arrays(k)
		var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var card: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		for i in at.size():
			if card[i].x >= 0.0:
				continue   # (the plain shape, inside the clumps)
			var out := Vector3(1, 1, 0) * -card[i].x * (HANG_REACH if card[i].y >= TreeModel.HANGS else REACH)
			var seen := at[i] * facing   # (across, up, towards the eye)
			lo = lo.min(seen - out)
			hi = hi.max(seen + out)
	var span := hi - lo
	return {"mesh": mesh, "surfaces": surfaces, "middle": facing * ((lo + hi) * 0.5),
		"half": maxf(span.x, span.y) * 0.5 * ROOM}


## The crown alone, in cell `i`, as big as the cell.
func _posed(crown: Dictionary, i: int, facing: Basis) -> MeshInstance3D:
	var mesh: ArrayMesh = crown["mesh"]
	var own := ArrayMesh.new()
	for k: int in crown["surfaces"]:
		own.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(k))
		own.surface_set_material(own.get_surface_count() - 1, _for_picture(mesh.surface_get_material(k)))
	var out := MeshInstance3D.new()
	out.mesh = own
	out.extra_cull_margin = APART
	var size := 0.5 / float(crown["half"])
	var place := Vector3(i % _across + 0.5 - _across * 0.5, _across * 0.5 - i / _across - 0.5, 0.0)
	out.transform = Transform3D(Basis.from_scale(Vector3.ONE * size),
		facing * place - (crown["middle"] as Vector3) * size)
	return out


## A crown's material as its picture is taken with it: still, unlit, and as bright at its foot as anywhere.
static func _for_picture(of: ShaderMaterial) -> ShaderMaterial:
	var m := of.duplicate() as ShaderMaterial
	m.shader = load(EasyLight.TWIN % EasyLight.PICTURE)
	m.set_shader_parameter("sway", 0.0)
	m.set_shader_parameter("ground_ao", 0.0)
	return m


## The picture is taken: each crown in it gets its card, and every tree that waited for one shows it.
func _taken(image: Image) -> void:
	var taken := _taking
	_taking = []
	for c in _view.get_child(1).get_children():
		c.queue_free()
	if image == null or image.is_empty():
		return   # (asked for again next frame)
	image.convert(Image.FORMAT_RGBA8)
	image.generate_mipmaps()
	var m := ShaderMaterial.new()
	m.shader = load(CARD_SHADER)
	m.set_shader_parameter("picture", ImageTexture.create_from_image(image))
	for i in taken.size():
		var mesh: ArrayMesh = taken[i]["mesh"]
		_keep(mesh, _with_card(taken[i], Rect2(Vector2(i % _across, i / _across) / _across, Vector2.ONE / _across), m))
		for part: WeakRef in _waiting.get(mesh, []):
			var mi := part.get_ref() as GeometryInstance3D
			if mi != null and _mesh_of(mi) == mesh:
				_show(mi, mesh)
		_waiting.erase(mesh)


## The tree's mesh with one card in place of its crown, showing the `cell` (0..1) of the picture `m` holds. The other
## surfaces are kept whole, their coarser steps too, each in its place, so a part's own materials still fit.
static func _with_card(crown: Dictionary, cell: Rect2, m: ShaderMaterial) -> ArrayMesh:
	var full: ArrayMesh = crown["mesh"]
	var half: float = crown["half"]
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var corners: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]   # (across, up)
	var middle: Vector3 = crown["middle"]
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([middle, middle, middle, middle])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
	arrays[Mesh.ARRAY_COLOR] = PackedColorArray(corners.map(func(c: Vector2) -> Color: return Color(c.x, c.y, 0)))
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array(corners.map(func(c: Vector2) -> Vector2:
		return cell.position + Vector2(c.x, 1.0 - c.y) * cell.size))
	arrays[Mesh.ARRAY_TEX_UV2] = PackedVector2Array(corners.map(func(c: Vector2) -> Vector2:
		return (c * 2.0 - Vector2.ONE) * half))
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var card := ArrayMesh.new()
	card.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	card.surface_set_material(0, m)
	var kept: Array = full.get("_surfaces")   # not-ui
	var one: Array = card.get("_surfaces")   # not-ui
	for k: int in crown["surfaces"]:
		var box: AABB = kept[k]["aabb"]
		kept[k] = one[0].duplicate()
		kept[k]["aabb"] = box   # (as big as its leaves were, to the camera and to whatever measures a tree)
	var out := ArrayMesh.new()
	out.set("_surfaces", kept)   # not-ui
	var ripe := _with_discs(out, full)
	return ripe if ripe != null else out
