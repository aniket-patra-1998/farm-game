extends Node
## The corner of a farm where the cards' pictures are taken (data/photos.json says how; tools/make_photos runs it): the
## real farm with one thing on it, a garden fence, flowers and trees behind, its own sun and sky, and a camera of its
## own. What is behind stays from one picture to the next, so only the thing itself is put down each time.

const SKY := preload("res://tools/photo_sky.gdshader")
const SIZE := 30                 # the farm's side, in tiles
const AT := Vector2i(14, 14)     # the thing's corner: column, row
const SUPER := 2                 # the picture is drawn this many times as large, then brought down
const HOUR := 13.5
const FAR := 380.0               # the sky hangs this far off
const BEDS: Array[String] = ["flower_bed", "yellow_flower_bed", "white_flower_bed", "blue_flower_bed"]
## What stands behind, as [tiles past the fence, tiles to the right, what].
const SCENES := {
	"home": [[1, -4, "apple_tree"], [1, 5, "cherry_tree"], [2, 1, "apple_tree"], [3, -8, "cherry_tree"],
		[3, 8, "apple_tree"],
		[4, -2, "cherry_tree"], [4, 4, "apple_tree"]],
	"far": [[9, -7, "apple_tree"], [10, 6, "cherry_tree"], [11, -1, "apple_tree"], [12, -12, "cherry_tree"],
		[9, 11, "apple_tree"]],
	"orchard": [[1, -3, "apple_tree"], [1, 3, "cherry_tree"], [3, 0, "apple_tree"], [4, -5, "cherry_tree"],
		[4, 5, "apple_tree"],
		[2, -7, "apple_tree"], [2, 7, "apple_tree"]],
	"barn": [[3.5, -2.5, "barn"], [1, 4, "apple_tree"], [3, 1, "cherry_tree"]],
	"barn_right": [[3.5, 2.5, "barn"], [1, -4, "cherry_tree"], [3, -1, "apple_tree"]],
}
const WIDE_HOME := 4             # a home this wide has its yard in front and its house at the back
const OLD_DAYS := 30             # the thing has stood this long: a tree is in fruit
const RUN := 4                   # a fence or a path is shown as this many pieces each way, round a corner

var main: Node
var farm: Farm3D
var _data: Dictionary
var _shot: SubViewport
var _eye: Camera3D
var _sky: ShaderMaterial
var _wall: MeshInstance3D
var _behind: Array = []
var _behind_key := ""
var _uid := 1000


func open() -> void:
	_data = DataFile.read(ItemIcons.HOW)
	Game.saving_enabled = false
	Quality.use("high")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(main)
	await get_tree().process_frame
	Season.active = false
	farm = main.get("world_3d")
	Game.reset_game()
	Game.farm_size = SIZE
	_bare()
	var now := int(Time.get_unix_time_from_system()) + DayCycle.device_bias_minutes() * 60
	Game.debug_time_offset = posmod(int(HOUR * 3600) - now, 86400)
	Game.weather_override = "clear"
	Game.farm_expanded.emit(SIZE)
	await _frames(10)
	_quiet()
	_light()
	_hang_camera()


## Nothing of its own moves into the picture: no butterflies, birds, falling leaves or farmer; and the light is ours.
func _quiet() -> void:
	for n: Node in farm.find_children("*", "", true, false):
		var file := str((n.get_script() as Script).resource_path).get_file() if n.get_script() != null else ""
		if n is AmbientLife or n is TreeLife or n is RareSights or n is Farmer3D or n is Overgrowth \
				or file in ["songbirds.gd", "perches.gd", "hummingbird.gd"]:
			n.process_mode = Node.PROCESS_MODE_DISABLED
			if n is Node3D:
				(n as Node3D).visible = false
	farm.set_process(false)
	main.set_process(false)


func _light() -> void:
	var l: Dictionary = _data["light"]
	var arc := float(l["arc"]) * PI
	farm._aim(farm.sun, arc, deg_to_rad(float(l["sun"])))
	farm.sun.light_color = Color(str(l["sun_colour"]))
	farm.sun.light_energy = float(l["energy"])
	farm._aim(farm.fill, arc + 0.55 * PI, deg_to_rad(35.0))
	farm.fill.light_color = Color(str(l["fill_colour"]))
	farm.fill.light_energy = float(l["fills"])
	var air := Color(str(l["air"]))
	EasyLight.tell(farm.sun, farm.fill, air, float(l["ambient"]))
	var env := farm.environment
	env.ambient_light_color = air
	env.ambient_light_energy = float(l["ambient"])
	env.glow_enabled = false
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.adjustment_enabled = true
	env.adjustment_brightness = float(l["brightness"])
	env.adjustment_contrast = float(l["contrast"])
	env.adjustment_saturation = float(l["saturation"])
	env.adjustment_color_correction = null


func _hang_camera() -> void:
	_shot = SubViewport.new()
	_shot.size = Vector2i.ONE * ItemIcons.PHOTO_SIDE * SUPER
	_shot.world_3d = get_viewport().find_world_3d()
	_shot.msaa_3d = Viewport.MSAA_4X
	_shot.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_eye = Camera3D.new()
	_eye.cull_mask = get_viewport().get_camera_3d().cull_mask
	_eye.near = 0.3
	_eye.far = FAR + 20.0
	_eye.attributes = CameraAttributesPractical.new()
	_shot.add_child(_eye)
	_sky = ShaderMaterial.new()
	_sky.shader = SKY
	for part: String in _data["sky"]:
		_sky.set_shader_parameter(part, Color(str(_data["sky"][part])))
	_wall = MeshInstance3D.new()
	_wall.mesh = QuadMesh.new()
	_wall.material_override = _sky
	_wall.position.z = -FAR
	_wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_eye.add_child(_wall)
	add_child(_shot)
	_eye.make_current()
	get_viewport().disable_3d = true   # (only the picture is drawn, not the game's own view as well)


func _frames(n: int) -> void:
	for k in n:
		await get_tree().process_frame


func _bare() -> void:
	for i in Game.plots.size():
		Game.plots[i] = {"state": "grass"}


## The rules for `id`: its kind's, then its own.
func rule_of(id: String) -> Dictionary:
	var out: Dictionary = (_data["kinds"][ItemIcons.photo_kind(id)] as Dictionary).duplicate()
	out.merge((_data["ids"] as Dictionary).get(id, {}), true)
	return out


func _put(list: Array, id: String, col: int, row: int, level := 1) -> int:
	_uid += 1
	var o := {"uid": _uid, "id": id, "row": row, "col": col, "t": Game.now() - OLD_DAYS * 86400}
	if Game.is_building_item(id):
		o["level"] = level
		o["inside"] = {}
	list.append(o)
	return _uid


## The home animal `id` lives in ("": none of its own). Not the nursery (every baby's), nor a merged home.
static func home_of(id: String) -> String:
	for home: String in Game.item_order:
		if Game.is_building_item(home) and str(Game.item_data(home).get("special", "")) != "nursery" \
				and Game.merges.merge_of(home).is_empty() \
				and not Game.building_def(home).stores_anything() and not BuildingSpec.awaits(home):
			var stands := {"uid": -1, "id": home, "level": 1, "inside": {}, "row": 0, "col": 0}
			if Game.homes.fit(stands, id) != HousingSystem.Fit.WRONG_KIND:
				return home
	if bool(Game.item_data(id).get("young", false)):   # (of no home of its own: its family's)
		for kin: String in Game.item_order:
			if kin != id and Game.item_data(kin).get("family") == Game.item_data(id).get("family") \
					and not bool(Game.item_data(kin).get("young", false)):
				return home_of(kin)
	return ""


## Animal `id`'s own home behind it, and trees round that (the owner, 2 Jan 2027: "can the background be their
## respective housing").
func _set_home(home: String, rule: Dictionary) -> void:
	var key := "home " + home
	if key == _behind_key:
		return
	_behind_key = key
	_behind = []
	var fp := Game.footprint(home)
	var back := float(rule["near"]) + (1.0 if fp.x >= WIDE_HOME else 0.0) + fp.x * 0.5
	var side := fp.x * float(rule["aside" if fp.x < WIDE_HOME else "aside_wide"])
	var at := Vector2(AT.x + 0.5 - back + side, AT.y + 0.5 - back - side) - Vector2(fp) * 0.5
	_put(_behind, home, roundi(at.x), roundi(at.y), maxi(Game.max_level(home) - 1, 1))
	var behind := _past(rule, fp)
	for t: Array in SCENES["home"]:
		var far := behind + float(t[0])
		var where := Vector2i(roundi(AT.x - far + float(t[1])), roundi(AT.y - far - float(t[1])))
		if Rect2i(0, 0, SIZE - 3, SIZE - 3).has_point(where):
			_put(_behind, str(t[2]), where.x, where.y)


static func _past(rule: Dictionary, fp: Vector2i) -> float:
	return float(rule["near"]) + fp.x


## What stands behind a thing of `fp` tiles by `rule`; `pick` chooses among its scenes and the flowers' colours.
func _set_behind(rule: Dictionary, fp: Vector2i, pick: int) -> void:
	var near := int(rule["near"]) + (maxi(fp.x, fp.y) / 2 if fp.x > 1 else 0)
	var scenes: Array = rule["scene"]
	var scene := str(scenes[pick % scenes.size()])
	var key := "%s %d %d" % [scene, near, pick % BEDS.size()]
	if key == _behind_key:
		return
	_behind_key = key
	_behind = []
	for k in range(-near * 2 - 8, near * 2 + 12):
		for at: Vector2i in [Vector2i(AT.x + k, AT.y - near), Vector2i(AT.x - near, AT.y + k)]:
			if Rect2i(0, 0, SIZE, SIZE).has_point(at) and (at.y == AT.y - near or k > -near):
				_put(_behind, "white_picket_fence", at.x, at.y)
	for k in 5:
		_put(_behind, BEDS[posmod(k + pick, 4)], AT.x - near + 3 + k * 2, AT.y - near + 1)
		_put(_behind, BEDS[posmod(k + 2 + pick, 4)], AT.x - near + 1, AT.y - near + 3 + k * 2)
	for t: Array in SCENES[scene]:
		var back := near + 1 + float(t[0])
		var at := Vector2i(roundi(AT.x - back + float(t[1])), roundi(AT.y - back - float(t[1])))
		if Rect2i(0, 0, SIZE - 3, SIZE - 3).has_point(at):
			_put(_behind, str(t[2]), at.x, at.y)


## What grows in home `id` in its photo, if trees or blooms do: it is full of two kinds.
func _planted(id: String, level: int) -> Dictionary:
	var holds := str(Game.item_data(id).get("holds_kind", ""))
	if not holds in ["tree", "bloom"]:
		return {}
	var out := {}
	for other: String in (["apple_tree", "cherry_tree"] if holds == "tree" else ["rose_bloom", "tulip_bloom"]):
		if Game.items.has(other):
			out[other] = ceili(Game.building_def(id).capacity(level) / 2.0)
	return out


## Lays `list` down as a farm is when it opens: nothing drops in, all of it just stands there.
func _lay(list: Array) -> void:
	farm.objects._synced_once = false
	farm.objects._links._synced_once = false
	Game.set_objects(list)
	Game.next_uid = _uid + 1
	Game.objects_updated()
	Game.plot_changed.emit(-1)


func _laid() -> void:
	await _frames(2)
	await Objects3D.until_settled(get_tree())
	await _frames(4)


## Takes the picture of `picture` (an item, or a building at a size: "chicken_coop#3"). Returns {"image", "crop": [x, y,
## side], the square round the thing itself, of the picture's side}, or {} when it can't be stood there.
func take(picture: String) -> Dictionary:
	if picture.begins_with(ItemIcons.EMPTY):
		return {"image": await empty(picture.trim_prefix(ItemIcons.EMPTY)), "crop": [0.0, 0.0, 1.0], "home": ""}
	var id := ItemIcons.base_of(picture)
	var level := int(picture.get_slice(ItemIcons.SIZED, 1)) if picture.contains(ItemIcons.SIZED) else 1
	var rule := rule_of(id)
	var kind := ItemIcons.photo_kind(id)
	var fp := Vector2i.ONE if kind == "crop" else Game.footprint(id)
	var lives := home_of(id) if kind == "animal" else ""
	if lives != "":
		_set_home(lives, rule)
	else:
		_set_behind(rule, fp, absi(hash(Game.item_data(id).get("family", id) if kind == "home" else id)))
	var list := _behind.duplicate()
	var me := -1
	_bare()
	if kind == "crop":
		for r in range(-2, 2):
			for c in range(-2, 2):
				Game.plots[Game.index_of(AT.y + r, AT.x + c)] = {"state": "planted", "crop": id,
					"planted_at": Game.now() - int(Game.crops[id]["grow_seconds"]) - 5}
	else:
		me = _put(list, id, AT.x, AT.y, level)
		if kind == "home":   # (an empty orchard is a square of grass and says nothing)
			list[-1]["inside"] = _planted(id, level)
	if kind == "run":
		for k in range(1, RUN):
			_put(list, id, AT.x + k, AT.y)
			_put(list, id, AT.x, AT.y + k)
	# (the Barn's look goes by the VIP level, not by a size of its own; the first has no badge yet)
	Game.vip.points = int((Balance.a("vip.level_points") as Array)[level - 1]) if id == "barn" and level > 1 else 0
	_lay(list)
	await _laid()
	farm.objects._ready_marks.visible = false
	var node: Node3D = farm.objects._views[me]["node"] if farm.objects._views.has(me) else null
	if kind == "bloom":   # (open, as it stands ready)
		for flower: PaintedBloom in node.find_children("*", "PaintedBloom", true, false):
			flower.set_cycle(0.0, PaintedBloom.NEVER)
	var stand: Node3D = null
	if node is Animal3D:
		stand = await _stood(id, node, fp, float(rule["turn"]))
	var box := _box_of(kind, stand if stand != null else node, me)
	var most := 0.0
	if kind == "home":
		most = _tallest(id, rule)
	var crop := _look_at(box, rule, kind, most)
	_shot.render_target_update_mode = SubViewport.UPDATE_ONCE
	await _frames(2)
	await RenderingServer.frame_post_draw
	var img := _shot.get_texture().get_image()
	if stand != null:
		stand.queue_free()
	img.convert(Image.FORMAT_RGB8)
	img.resize(ItemIcons.PHOTO_SIDE, ItemIcons.PHOTO_SIDE, Image.INTERPOLATE_LANCZOS)
	return {"image": img, "crop": crop, "home": lives}


## An animal standing still and looking our way, in place of the farm's own `node` and as large as it.
func _stood(id: String, node: Node3D, fp: Vector2i, turn: float) -> Node3D:
	var stand := ItemIcons._model(id)
	farm.add_child(stand)
	stand.global_position = Vector3(AT.x + fp.x * 0.5, 0.0, AT.y + fp.y * 0.5)
	stand.rotation.y = deg_to_rad(turn)
	await _frames(2)
	var here := _tight(node).size
	var its := _tight(stand).size
	stand.scale *= (here.x + here.y + here.z) / maxf(its.x + its.y + its.z, 0.01)
	node.visible = false
	await _frames(1)
	return stand


func _box_of(kind: String, node: Node3D, uid: int) -> AABB:
	if kind == "crop":
		return AABB(Vector3(AT.x - 0.5, 0.0, AT.y - 0.5), Vector3(1.5, 0.75, 1.5))
	if kind == "run":   # (its corner, near enough to tell one fence from the next)
		return AABB(Vector3(AT.x, 0.0, AT.y), Vector3(1.7, 0.6, 1.7))
	if node == null:
		return AABB(Vector3(AT.x, 0.0, AT.y), Vector3.ONE)
	var tight := _tight(node)
	return tight if kind != "home" and tight.size.length() > 0.05 else farm.objects._views[uid]["box"]


func _tight(node: Node3D) -> AABB:
	var out := AABB()
	var any := false
	for g: GeometryInstance3D in node.find_children("*", "GeometryInstance3D", true, false):
		if not g.is_visible_in_tree() or ModelKit.is_shade(g) \
				or g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			continue
		var b := g.global_transform * g.get_aabb()
		out = out.merge(b) if any else b
		any = true
	return out


## How tall building `id` is at its biggest, in the picture's measure: every size is seen from where that one is.
func _tallest(id: String, rule: Dictionary) -> float:
	var most := 0.0
	for level in range(1, maxi(Game.max_level(id), 1) + 1):
		var look := Objects3D.building_look(id, level)
		if look != null:
			most = maxf(most, ScaleGuide._top(look, Transform3D.IDENTITY) * float(rule["by_height"]))
			look.free()
	return most


## Points the camera at `box` by `rule`; returns the square round it in the picture ([x, y, side], of its side).
func _look_at(box: AABB, rule: Dictionary, kind: String, tallest: float) -> Array:
	_eye.fov = float(rule["fov"])
	var half := tan(deg_to_rad(_eye.fov * 0.5))
	var pitch := deg_to_rad(float(rule["down"]))
	var ahead := Vector3(-cos(pitch) * sqrt(0.5), -sin(pitch), -cos(pitch) * sqrt(0.5))
	var facing := Basis.looking_at(ahead, Vector3.UP)
	var r := Rect2()
	for k in 8:
		var c := box.get_endpoint(k)
		var at := Vector2(c.dot(facing.x), c.dot(facing.y))
		r = Rect2(at, Vector2.ZERO) if k == 0 else r.expand(at)
	var needs := maxf(r.size.x, r.size.y)
	if kind == "home":
		needs = maxf(r.size.y * float(rule["by_height"]), r.size.x * float(rule["by_width"]))
	var most := float(rule.get("most", needs))
	if kind != "animal":   # (an animal larger than that fills more of its picture: a lion, an elephant)
		most = maxf(maxf(float(rule.get("most", 0.0)), tallest), needs)
	var tall := sqrt(needs * most) * float(rule["room"])
	var dist := tall * 0.5 / half
	var middle := box.get_center() + facing.y * tall * float(rule["lift"])
	_eye.transform = Transform3D(facing, middle - ahead * dist)
	var soft := _eye.attributes as CameraAttributesPractical
	soft.dof_blur_far_enabled = true
	soft.dof_blur_far_distance = dist + needs * 0.55
	soft.dof_blur_far_transition = maxf(dist * 0.6, 2.0)
	soft.dof_blur_amount = float(rule["blur"])
	(_wall.mesh as QuadMesh).size = Vector2.ONE * FAR * half * 2.04
	var seen := Rect2()
	for k in 8:
		var p := _eye.unproject_position(box.get_endpoint(k)) / Vector2(_shot.size)
		seen = Rect2(p, Vector2.ZERO) if k == 0 else seen.expand(p)
	var side := clampf(maxf(seen.size.x, seen.size.y) * 1.16, 0.3, 1.0)
	var corner := (seen.get_center() - Vector2.ONE * side * 0.5).clamp(Vector2.ZERO, Vector2.ONE * (1.0 - side))
	return [snappedf(corner.x, 0.001), snappedf(corner.y, 0.001), snappedf(side, 0.001)]


## The corner with nothing on it, before `home` ("": no home): what a picture made on the phone (a bred
## animal in its own coat) is laid on.
func empty(home: String) -> Image:
	if home != "":
		_set_home(home, rule_of("cow"))
	else:
		_set_behind(rule_of("cow"), Vector2i.ONE, 1)
	_bare()
	_lay(_behind.duplicate())
	await _laid()
	_look_at(AABB(Vector3(AT.x - 0.1, 0.0, AT.y - 0.1), Vector3(1.0, 0.8, 1.0)), rule_of("cow"), "animal", 0.0)
	_shot.render_target_update_mode = SubViewport.UPDATE_ONCE
	await _frames(2)
	await RenderingServer.frame_post_draw
	var img := _shot.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.resize(ItemIcons.PHOTO_SIDE, ItemIcons.PHOTO_SIDE, Image.INTERPOLATE_LANCZOS)
	return img
