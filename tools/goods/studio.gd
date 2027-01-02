extends Node
## Photographs the crafted goods (owner, 2 Jan 2027: photos on big cards, the good alone in small places): each is
## modelled by its building's file here and stood on a farm table before the photo stage's garden
## (tools/photo_stage.gd), then taken again with nothing behind it. tools/make_photos.gd takes them with the rest; the
## game has only the pictures.

const STAGE := "res://tools/photo_stage.gd"
const FILES := {"bakery": "res://tools/goods/bakery.gd", "spa": "res://tools/goods/spa.gd",
	"winery": "res://tools/goods/winery.gd", "feed_mill": "res://tools/goods/feed_mill.gd"}
const TABLE := Vector3(14.5, 0.9, 14.5)        # the table's top, before the stage's garden
const PLANKS: Array[String] = ["b08a66", "a67f5c", "b8926e"]
const PLANK := 0.24                            # how wide one is
const LOW := 0.03                              # a good's middle is at least this far under the photo's
const ALONE_SIDE := 224                        # how wide the picture of it alone is kept

var _stage: Node
var _farm: Farm3D
var _eye: Camera3D
var _shot: SubViewport
var _hold: Node3D


## Whether good `id` has a model here.
static func makes(id: String) -> bool:
	return Game.catalog.get_def(id) is RecipeDef and file_of(id) != ""


static func file_of(id: String) -> String:
	for file: String in FILES.values():
		if (load(file) as GDScript).new().has_method(id):
			return file
	return ""


## What good `id` is made from, as one text: its own part of its file, and what every good is made with.
static func made_from(id: String) -> String:
	var all := FileAccess.get_file_as_string(file_of(id))
	var at := all.find("func %s()" % id)
	var of := ""
	for with: String in ["kit", "produce", "studio"]:
		of += FileAccess.get_file_as_string("res://tools/goods/%s.gd" % with)
	return (all.substr(at, all.find("\n\n\n", at) - at) + of).md5_text()


## Good `id`, on `stage` (opened): {"image": the whole photo, "crop": where in it the good is, "alone": the good with
## nothing behind it, "home": ""}, as the stage's own `take` gives.
func take(id: String, stage: Node) -> Dictionary:
	if _stage == null:
		_lay(stage)
	var rule: Dictionary = (DataFile.read(ItemIcons.HOW)["kinds"] as Dictionary)[ItemIcons.GOOD]
	_stage.call(&"_set_behind", rule, Vector2i.ONE, 1)
	_stage.call(&"_lay", (_stage.get(&"_behind") as Array).duplicate())
	await _stage.call(&"_laid")
	_hold.visible = true
	var maker: RefCounted = (load(file_of(id)) as GDScript).new()
	var good := Node3D.new()
	_hold.add_child(good)
	maker.set(&"root", good)
	maker.call(id)
	await get_tree().process_frame
	var crop := _frame(good, rule, float(rule["fills"]), float(rule["foot"]))
	var photo := await _shown()
	photo.convert(Image.FORMAT_RGB8)
	photo.resize(ItemIcons.PHOTO_SIDE, ItemIcons.PHOTO_SIDE, Image.INTERPOLATE_LANCZOS)
	var hid: Array[Node] = []
	for n: GeometryInstance3D in _farm.find_children("*", "GeometryInstance3D", true, false):
		if n.is_visible_in_tree() and not good.is_ancestor_of(n):
			n.visible = false
			hid.append(n)
	(_stage.get(&"_wall") as Node3D).visible = false
	_shot.transparent_bg = true
	_frame(good, rule, float(rule["alone"]), 0.0)
	var alone := await _shown()
	alone.resize(ALONE_SIDE, ALONE_SIDE, Image.INTERPOLATE_LANCZOS)
	_shot.transparent_bg = false
	(_stage.get(&"_wall") as Node3D).visible = true
	for n in hid:
		(n as GeometryInstance3D).visible = true
	good.free()
	_hold.visible = false
	return {"image": photo, "crop": crop, "alone": alone, "home": ""}


func _lay(stage: Node) -> void:
	_stage = stage
	_farm = stage.get(&"farm")
	_eye = stage.get(&"_eye")
	_shot = stage.get(&"_shot")
	_hold = Node3D.new()
	_farm.add_child(_hold)
	_hold.position = TABLE
	_hold.rotation.y = PI / 4
	for k in 11:
		ModelKit.soft_box(_hold, Vector3(-3, -0.07, -0.46 + k * PLANK), Vector3(3, 0.0, -0.467 + (k + 1) * PLANK),
			ModelKit.paint(Color(PLANKS[k % 3])), 0.012)


func _shown() -> Image:
	_shot.render_target_update_mode = SubViewport.UPDATE_ONCE
	for k in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return _shot.get_texture().get_image()


## Points the camera at `good` and brings it nearer until the good fills `share` of the picture, its foot `foot` under
## the middle (0: the good itself in the middle). Returns the square round it ([left, top, side], of the picture's
## side).
func _frame(good: Node3D, rule: Dictionary, share: float, foot: float) -> Array:
	var room := AABB(good.global_position - Vector3(0.3, 0, 0.3), Vector3(0.6, 0.6, 0.6))
	_stage.call(&"_look_at", room, rule, "decor", 0.0)
	var half := tan(deg_to_rad(_eye.fov * 0.5))
	var high := 0.0
	var down := 0.0
	for go in 5:
		var lo := Vector2.INF
		var hi := -Vector2.INF
		var inv := _eye.global_transform.affine_inverse()
		for m: MeshInstance3D in good.find_children("*", "MeshInstance3D", true, false):
			var b := m.get_aabb()
			for k in 8:
				var p := inv * (m.global_transform * b.get_endpoint(k))
				var q := Vector2(p.x, p.y) / -p.z / half
				lo = lo.min(q)
				hi = hi.max(q)
		var far := -(inv * good.global_position).z
		var need := maxf(hi.x - lo.x, hi.y - lo.y) / 2.0
		var mid := (lo + hi) / 2.0
		var low := maxf(foot - (hi.y - lo.y) / 2.0 / need * share, LOW) * need / share if foot > 0.0 else 0.0
		high = (hi.y - lo.y) / 2.0 / need * share
		down = low / need * share
		_eye.global_position += _eye.global_basis * Vector3(mid.x * half * far, (mid.y + low) * half * far,
			far * need / share - far)
	(_eye.attributes as CameraAttributesPractical).dof_blur_far_distance = \
		_eye.global_position.distance_to(good.global_position) + 0.7
	var top := clampf((1.0 + down - high) * 0.5, 0.0, 1.0)
	return [snappedf((1.0 - share) * 0.5, 0.001), snappedf(top, 0.001), snappedf(minf(share, 1.0 - top), 0.001)]
