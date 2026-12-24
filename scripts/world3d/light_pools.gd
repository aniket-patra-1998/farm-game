class_name LightPools
extends Node3D
## The light every fire, lamp and lit building on the farm gives at night, on the ground and on what stands near it.
## The pools of light every fire and lamp on the farm throws on the ground at night (owner, 3 Dec: "the area
## around the bonfire has to be slightly lit ... true for all the items in the farm which have fire"): a
## bonfire's wide, warm, wavering pool, a lamp post's steady one, a ranch arch's lanterns', a yard's lantern posts'.
## What gives light is data: a catalog item's `light` ({"fire": bool, "pools": [[dx, dz, across], ...]}, from its
## footprint's middle in tiles, turned as the item is), and a building's "lanterns" feature (its spots). Pools are
## drawn here, four batches for the whole farm (lamps; fires; the wide light homes and lamps spill; the glow in
## the air), not in the models, so a model keeps its own size
## (taps, fitting, its footprint) however far its light reaches. On the night's layer: drawn only after dusk;
## their glow follows the hour with every other light (ModelKit.set_window_glow).

const LANTERN_POOL := 1.2   # how far across a yard's lantern post lights the ground, in tiles
const FEATURE := "lanterns"   # not-ui (BuildingModel's feature of lantern posts)
## The light on what stands near (owner, 3 Dec: "the light coming from buildings should have its effects on the
## surrounding objects"): the lights nearest the middle of the view, at most Quality `night_lights` of them
## (NIGHT_MOST in all), go to every painted shader as one small picture (global `night_lights`: a column a light,
## its place and reach above, its colour and whether it is a fire below; `night_light_count` of them), and
## finish.gdshaderinc's `finish_night` warms each surface by how near it is and how squarely it faces the light.
const NIGHT_MOST := 16           # the most lights the shaders take (finish.gdshaderinc NIGHT_LIGHTS_MOST)
const LOOK_EVERY := 0.25         # seconds between choosing the lights nearest the view
const WINDOW_REACH := 2.6        # how far a lit door's or windows' light falls on what is near, in tiles
const WINDOW_HIGH := 0.35        # ..from this high
const WINDOW_LIGHT := Color(1.35, 0.92, 0.42)   # a building's lit windows on what is near (past 1: strong near)
const LAMP_LIGHT := Color(1.35, 1.02, 0.55)    # ..a lamp's
const FIRE_LIGHT := Color(1.8, 0.88, 0.3)     # ..and a fire's (it wavers too)
# a home's light spills this far across, and this much more for each tile of its wall
const SPILL := Vector2(1.3, 1.25)
const LAMP_SPILL := 1.7          # ..and a lamp's, this many times its pool
const HALO := Vector2(1.5, 0.9)  # the glow in the air before a home's door or windows, across, and round a lamp
const HALO_HIGH := Vector2(0.6, 0.85)   # ..and how high each hangs
const HALO_NEAR := 0.5           # it hangs this much nearer the camera than its light, clear of the wall behind it
const LAMP_HIGH := 0.6           # a lamp's light comes from about this high, a fire's from FIRE_HIGH
const FIRE_HIGH := 0.25
const REACH_OF_POOL := 1.0      # a lamp's or a fire's light on what is near reaches this far, of its pool across

static var _lit_kinds := {}       # item id -> whether a thing of it can give light at all (most can't: skipped at once)

var _lamps: MultiMeshInstance3D
var _fires: MultiMeshInstance3D
var _spills: MultiMeshInstance3D   # the wide light round homes and lamps (owner's pick B, 25 Dec)..
var _halos: MultiMeshInstance3D    # ..and the glow in the air before them
var _dirty := true
var _sources: Array = []          # every light on the farm: [where (in the farm's space), reach, colour, a fire's]
var _look_in := 0.0
var _picture: Image
var _texture: ImageTexture
var _kept := {}                   # uid -> [what it was when worked out, its pools, its lights]: a change costs only it
var _laid: Array = []             # the pools laid out last, so a change that moves none lays out nothing


func _ready() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	_lamps = _batch(plane, ModelKit.glow_material())
	_fires = _batch(plane, ModelKit.fire_glow_material())
	_spills = _batch(plane, ModelKit.spill_material())
	_halos = _batch(QuadMesh.new(), ModelKit.halo_material())
	Game.objects_changed.connect(func() -> void: _dirty = true)
	Game.object_changed.connect(func(uid: int) -> void:   # (in place: a building grown a size gains its lanterns)
		if Game.is_building_item(str(Game.object_by_uid(uid).get("id", ""))):
			_dirty = true)
	Game.farm_opened.connect(func() -> void: _dirty = true)
	_picture = Image.create(NIGHT_MOST, 2, false, Image.FORMAT_RGBAF)
	_texture = ImageTexture.create_from_image(_picture)
	ShaderGlobals.set_value(&"night_lights", _texture)
	ShaderGlobals.set_value(&"night_light_count", 0)


func _batch(mesh: Mesh, mat: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.layers = ModelKit.NIGHT_LAYER
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _process(delta: float) -> void:
	if _dirty:
		_dirty = false
		rebuild()
		_look_in = 0.0
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOK_EVERY
		_choose_lights()


## Gives the shaders the lights nearest the middle of the view (none by day, or on a quality level without them).
func _choose_lights() -> void:
	var most := mini(int(Quality.value("night_lights")), NIGHT_MOST)
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if most <= 0 or cam == null or not ModelKit.pools_show(float(ShaderGlobals.value(&"dark", 0.0))) \
			or _sources.is_empty():
		if int(ShaderGlobals.value(&"night_light_count", 0)) != 0:
			ShaderGlobals.set_value(&"night_light_count", 0)
		return
	var focus := _view_middle(cam)
	var near := _sources.duplicate()
	near.sort_custom(func(a: Array, b: Array) -> bool:
		return Vector2(a[0].x - focus.x, a[0].z - focus.z).length_squared() \
			< Vector2(b[0].x - focus.x, b[0].z - focus.z).length_squared())
	var n := mini(most, near.size())
	for k in n:
		var at: Vector3 = global_transform * (near[k][0] as Vector3)
		var col: Color = near[k][2]
		_picture.set_pixel(k, 0, Color(at.x, at.y, at.z, float(near[k][1])))
		_picture.set_pixel(k, 1, Color(col.r, col.g, col.b, 1.0 if near[k][3] else 0.0))
	_texture.update(_picture)
	ShaderGlobals.set_value(&"night_light_count", n)


## Where the middle of the view meets the ground, in the farm's space.
func _view_middle(cam: Camera3D) -> Vector3:
	var from := cam.global_position
	var ahead := -cam.global_transform.basis.z
	var t := -from.y / ahead.y if absf(ahead.y) > 0.01 else 0.0
	return to_local(from + ahead * maxf(t, 0.0))


## Lays every pool out again from what stands on the farm now.
func rebuild() -> void:
	var lamps: Array[Transform3D] = []
	var fires: Array[Transform3D] = []
	var all_pools: Array = []
	var homes: Array = []
	var seen := {}
	_sources.clear()
	for o: Dictionary in Game.objects:
		if not gives_light(str(o.get("id", ""))):
			continue
		var uid := int(o.get("uid", -1))
		seen[uid] = true
		var key := "%s|%s|%s|%s|%d|%s|%s" % [o.get("id"), o.get("row", -1), o.get("col", -1), o.get("level", 1),
			GameState.turn_of(o), Game.under_construction(o), o.get("broken", false)]   # not-ui
		var kept: Array = _kept.get(uid, [])
		if kept.is_empty() or kept[0] != key:
			var pools := pools_of(o)
			kept = [key, pools, lights_of(o, pools), homes_of(o)]
			_kept[uid] = kept
		_sources.append_array(kept[2])
		all_pools.append_array(kept[1])
		homes.append_array(kept[3])
	for uid: int in _kept.keys():
		if not seen.has(uid):
			_kept.erase(uid)
	if [all_pools, homes] == _laid:
		return
	_laid = [all_pools, homes]
	for pool: Array in all_pools:
		if pool.size() > 4 and not pool[4]:   # (its light on what is near only: its pool is the model's own)
			continue
		var across := float(pool[1])
		var xf := Transform3D(Basis.from_scale(Vector3(across, 1.0, across)), pool[0] as Vector3)
		if pool[2]:
			fires.append(xf)
		else:
			lamps.append(xf)
	_fill(_lamps, lamps)
	_fill(_fires, fires)
	_lay_glow(all_pools, homes)


## The wide light homes and lamps spill, and the glow in the air before them. (A fire's own pool is wide already.)
func _lay_glow(all_pools: Array, homes: Array) -> void:
	var spills: Array[Transform3D] = []
	var halos: Array[Transform3D] = []
	var near := PaintedCrops.facing().z * HALO_NEAR
	for spot: Array in homes:
		var at: Vector3 = spot[0]
		spills.append(Transform3D(Basis.from_scale(Vector3(float(spot[1]), 1.0, float(spot[1]))),
			Vector3(at.x, ModelKit.GLOW_LIFT, at.z)))
		halos.append(Transform3D(Basis.from_scale(Vector3.ONE * HALO.x), Vector3(at.x, HALO_HIGH.x, at.z) + near))
	for pool: Array in all_pools:
		if pool[2]:
			continue
		var at: Vector3 = pool[0]
		var across := float(pool[1]) * LAMP_SPILL
		spills.append(Transform3D(Basis.from_scale(Vector3(across, 1.0, across)), at))
		halos.append(Transform3D(Basis.from_scale(Vector3.ONE * HALO.y), Vector3(at.x, HALO_HIGH.y, at.z) + near))
	_fill(_spills, spills)
	_fill(_halos, halos)


## Whether a thing of `id` can give light at all: a catalog `light`, or a building (lit windows, lantern posts).
static func gives_light(id: String) -> bool:
	if not _lit_kinds.has(id):
		_lit_kinds[id] = not (Game.item_data(id).get("light", {}) as Dictionary).is_empty() or Game.is_building_item(id)
	return _lit_kinds[id]


static func _fill(node: MultiMeshInstance3D, at: Array[Transform3D]) -> void:
	var mm := node.multimesh
	mm.instance_count = at.size()
	for k in at.size():
		mm.set_instance_transform(k, at[k])
	node.visible = not at.is_empty()
	if not at.is_empty():
		var box := AABB(at[0].origin, Vector3.ZERO)
		for xf: Transform3D in at:
			box = box.expand(xf.origin)
		mm.custom_aabb = box.grow(LANTERN_POOL * 2.0 + 2.0)


## The lights thing `o` gives what stands near it at night, each [where, reach, colour, a fire's]: a pool's light
## from above its middle, and a lit building's door and windows.
static func lights_of(o: Dictionary, pools: Variant = null) -> Array:
	var out: Array = []
	for pool: Array in (pools if pools != null else pools_of(o)):
		var fire: bool = pool[2]
		var high := float(pool[3]) if pool.size() > 3 and float(pool[3]) >= 0.0 else (FIRE_HIGH if fire else LAMP_HIGH)
		out.append([(pool[0] as Vector3) + Vector3(0, high, 0),
			float(pool[1]) * REACH_OF_POOL, FIRE_LIGHT if fire else LAMP_LIGHT, fire])
	for spot: Array in homes_of(o):
		out.append([spot[0], WINDOW_REACH, WINDOW_LIGHT, false])
	return out


## Where a home's light comes from at night, each [where, how far across it spills on the ground]: before its door and
## before its windows. None for a thing with no house (a pond, a beehive), going up or broken.
static func homes_of(o: Dictionary) -> Array:
	var id := str(o.get("id", ""))
	if not o.has("row") or o.get("stray", false) or Game.under_construction(o) or o.get("broken", false):
		return []
	var corner := Vector3(int(o["col"]), WINDOW_HIGH, int(o["row"]))
	var fp := Vector2(Game.footprint(id))
	var middle := fp / 2.0
	var size := fp * 0.8
	if Game.is_building_item(id):
		var body: Dictionary = BuildingSpec.spec(id, int(o.get("level", 1))).get("body", {})
		var at: Array = body.get("at", [0.5, 0.42])
		middle = Vector2(float(at[0]), float(at[1])) * fp
		size = Vector2(float(body.get("w", 0.7)), float(body.get("d", 0.66))) * fp
	elif not (Game.item_data(id).get("light", {}) as Dictionary).get("home", false):
		return []
	if size.x <= 0.0 or size.y <= 0.0:
		return []
	var out: Array = []
	# (its door's side)
	out.append([corner + Vector3(middle.x, 0, middle.y + size.y / 2.0 + 0.15), SPILL.x + size.x * SPILL.y])
	# (its windows')
	out.append([corner + Vector3(middle.x + size.x / 2.0 + 0.15, 0, middle.y), SPILL.x + size.y * SPILL.y])
	return out


## The pools of light thing `o` throws, each [its middle on the ground (x, lift, z), how far across, a fire's?,
## how high its flame is (-1: as lamps and fires mostly are), whether it lights the ground]: none for most things.
static func pools_of(o: Dictionary) -> Array:
	if o.is_empty() or not o.has("row") or o.get("stray", false):
		return []
	var id := str(o["id"])
	var fp := Game.footprint(id)
	var corner := Vector3(int(o["col"]), ModelKit.GLOW_LIFT, int(o["row"]))
	var middle := corner + Vector3(fp.x / 2.0, 0, fp.y / 2.0)
	var out: Array = []
	var light: Dictionary = Game.item_data(id).get("light", {})
	if not light.is_empty():
		var turn := Basis(Vector3.UP, PI / 2.0 * GameState.turn_of(o))   # (as Objects3D turns the thing itself)
		for p: Array in light.get("pools", []):   # [dx, dz, across, (how high its flame is), ...]
			out.append([middle + turn * Vector3(float(p[0]), 0, float(p[1])), float(p[2]), bool(light.get("fire", false)),
				float(p[3]) if p.size() > 3 else -1.0, bool(light.get("ground", true))])
	if Game.is_building_item(id) and not Game.under_construction(o):
		for f: Dictionary in BuildingSpec.spec(id, int(o.get("level", 1))).get("features", []):
			if str(f.get("type", "")) == FEATURE:
				for at: Array in f.get("spots", BuildingSpec.LAMP_SPOTS):
					out.append([corner + Vector3(float(at[0]) * fp.x, 0, float(at[1]) * fp.y), LANTERN_POOL, false])
	return out
