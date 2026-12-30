class_name Feet
extends RefCounted
## Where a standing thing meets the ground: its foot, a rectangle from its middle, in tiles. The grass is shaded,
## trodden and grown right up to that and not to its whole tile (Ground3D), and its contact shade hugs it
## (GroundShade): a pale worn plate as wide as the tile, with nothing dark where the thing touches it, made everything
## look as if it stood on glass (owner, 30 Dec: "the ground touch and interaction is still bad"). The feet are measured
## from the models by tools/feet (data/feet.json); a thing without one there is grounded by its whole tile, as before.

const FILE := "res://data/feet.json"
const TOUCHES := 0.07          # what of a model is this near the ground is its foot (tiles)
const KINDS: Array[String] = ["decor", "tree"]

static var _read := false
static var _feet: Dictionary = {}   # id -> Rect2, from its middle


## The foot of `id` as it stands unturned, from its middle; an empty one when none is kept.
static func of(id: String) -> Rect2:
	if not _read:
		_read = true
		var kept: Dictionary = DataFile.read(FILE).get("feet", {})
		for k: String in kept:
			var f: Array = kept[k]
			_feet[k] = Rect2(float(f[0]), float(f[1]), float(f[2]), float(f[3]))
	return _feet.get(id, Rect2())


## The ground thing `o` stands on, on the farm (tiles: x a column, y a row), turned as it is; empty when not known.
static func under(o: Dictionary) -> Rect2:
	var foot := of(str(o.get("id", "")))
	if not foot.has_area():
		return foot
	var fp := Vector2(Game.footprint(str(o["id"])))
	for k in GameState.turn_of(o):   # (a quarter turn about its middle, as Objects3D turns it)
		foot = Rect2(foot.position.y, -foot.end.x, foot.size.y, foot.size.x)
	foot.position += Vector2(int(o["col"]), int(o["row"])) + fp / 2.0
	return foot


## The things that have a foot of their own: trees, and the decorations that get a contact shade (GroundShade.fits):
## not the joined ones (a fence, a path) nor flat ones.
static func kinds() -> Array[String]:
	var out: Array[String] = []
	for id: String in Game.items:
		if Game.kind_of({"id": id}) in KINDS and Game.links.group_of(id) == "":
			out.append(id)
	return out


## Foot of `id` measured from its model, from its middle; empty for what is flat, too large, or touches nothing.
static func measure(id: String) -> Rect2:
	var tree := Game.kind_of({"id": id}) == "tree"
	var model: Node3D = AssetRegistry.instance(id) if tree else Objects3D.decor_built(id)
	if model == null:
		return Rect2()
	var holder := Node3D.new()   # (not in the tree: every part's place is worked out from here)
	holder.add_child(model)
	var box := AABB()
	var foot := Rect2()
	var sized := false
	var found := false
	for mi: MeshInstance3D in holder.find_children("*", "MeshInstance3D", true, false):   # not-ui (a class)
		if mi.mesh == null or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			continue
		var at := Transform3D.IDENTITY
		var up: Node = mi
		while up != holder:
			at = (up as Node3D).transform * at
			up = up.get_parent()
		for s in mi.mesh.get_surface_count():
			for v: Vector3 in mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				var p := at * v
				box = box.expand(p) if sized else AABB(p, Vector3.ZERO)
				sized = true
				if p.y > TOUCHES:
					continue
				var on := Vector2(p.x, p.z)
				foot = foot.expand(on) if found else Rect2(on, Vector2.ZERO)
				found = true
	holder.free()
	if not found or not foot.has_area() or (not tree and not GroundShade.fits(box)):
		return Rect2()
	foot.position -= Vector2(Game.footprint(id)) / 2.0
	return foot


## The point `along` the edge of `foot` (0 to its whole way round), `out` past it.
static func on_edge(foot: Rect2, along: float, out: float) -> Vector2:
	if along < foot.size.x:
		return Vector2(foot.position.x + along, foot.end.y + out)
	along -= foot.size.x
	if along < foot.size.y:
		return Vector2(foot.end.x + out, foot.position.y + along)
	along -= foot.size.y
	if along < foot.size.x:
		return Vector2(foot.position.x + along, foot.position.y - out)
	return Vector2(foot.position.x - out, foot.position.y + along - foot.size.x)
