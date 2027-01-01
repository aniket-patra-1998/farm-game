class_name IconFrame
extends RefCounted
## From where a thing is seen when it is photographed on the phone itself (IconMaker: a bred animal in its own coat, or
## one whose photo is not in the game): whole, from where the others are (data/photos.json), and where it is then laid
## on the empty corner of the farm (ItemIcons.EMPTY).

const AIR := 1.06         # left round it in the cut-out
const FILLS := 0.72       # how much of its square in the photo a thing fills (tools/photo_stage.gd, `_look_at`)
const TURN := 45.0        # the photos are taken from this way round
const SHADE := Color(0.05, 0.12, 0.02, 0.5)   # its shadow on the grass..
const SHADE_WIDE := Vector2(0.46, 0.07)       # ..half as wide as this much of it, and as deep..
const SHADE_OFF := 0.03                       # ..a little under its feet

var basis := Basis.IDENTITY   # the camera's
var middle := Vector3.ZERO    # what it looks at
var size := 1.0               # how much it sees, in tiles


## The frame of `model` (in the tree), a thing photographed as `kind` is.
static func of(model: Node3D, kind: String) -> IconFrame:
	var rule: Dictionary = DataFile.read(ItemIcons.HOW)["kinds"][kind]
	var out := IconFrame.new()
	var turn := deg_to_rad(TURN - float(rule.get("turn", 0.0)))
	out.basis = Basis.from_euler(Vector3(-deg_to_rad(float(rule["down"])), turn, 0.0))
	var low := Vector2.INF
	var high := -Vector2.INF
	var seen := out.basis.inverse()
	for p in _whole(model):
		var at := seen * p
		low = low.min(Vector2(at.x, at.y))
		high = high.max(Vector2(at.x, at.y))
	var mid := (low + high) / 2.0
	out.middle = out.basis * Vector3(mid.x, mid.y, 0.0)
	out.size = maxf(maxf(high.x - low.x, high.y - low.y), 0.05) * AIR
	return out


## The cut-out `thing` on the empty corner `on`, where `part` ([left, top, side]: ItemIcons.where) says, its shadow
## under it.
static func laid(thing: Image, part: Array, on: String) -> Image:
	var wide := ItemIcons.PHOTO_SIDE
	var out := Image.new()
	if out.load_webp_from_buffer(FileAccess.get_file_as_bytes(ItemIcons.photo_file(on))) != OK:
		out = Image.create(wide, wide, false, Image.FORMAT_RGBA8)
	out.convert(Image.FORMAT_RGBA8)
	var used := thing.get_used_rect()
	if used.size.x <= 0 or used.size.y <= 0:
		return out
	var cut := thing.get_region(used)
	var grown := float(part[2]) * wide * FILLS / maxi(used.size.x, used.size.y)
	var px := Vector2i((Vector2(used.size) * grown).round()).max(Vector2i.ONE)
	cut.resize(px.x, px.y, Image.INTERPOLATE_TRILINEAR if grown < 1.0 else Image.INTERPOLATE_CUBIC)
	var mid := Vector2(float(part[0]) + float(part[2]) * 0.5, float(part[1]) + float(part[2]) * 0.5) * wide
	var corner := Vector2i((mid - Vector2(px) * 0.5).round())
	var foot := Vector2(mid.x, corner.y + px.y - px.x * SHADE_OFF)
	var half := Vector2(px.x, px.x) * SHADE_WIDE
	var shade := Image.create(wide, wide, false, Image.FORMAT_RGBA8)
	for y in range(maxi(int(foot.y - half.y * 2.0), 0), mini(int(foot.y + half.y * 2.0), wide)):
		for x in range(maxi(int(foot.x - half.x * 2.0), 0), mini(int(foot.x + half.x * 2.0), wide)):
			var far := ((Vector2(x, y) - foot) / half).length()
			shade.set_pixel(x, y, Color(SHADE, SHADE.a * smoothstep(1.35, 0.35, far)))
	out.blend_rect(shade, Rect2i(0, 0, wide, wide), Vector2i.ZERO)
	out.blend_rect(cut, Rect2i(Vector2i.ZERO, px), corner)
	out.convert(Image.FORMAT_RGB8)
	return out


static func _whole(model: Node3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	for g: GeometryInstance3D in model.find_children("*", "GeometryInstance3D", true, false):   # not-ui
		if not g.is_visible_in_tree() or ModelKit.is_shade(g):
			continue
		var mi := g as MeshInstance3D
		var box := AnimalBones.box_of(mi) if mi != null and AnimalBones.moves_of(mi) != null else g.get_aabb()
		var to := model.transform * ModelKit.relative(model, g)
		for corner in 8:
			out.append(to * box.get_endpoint(corner))
	return out
