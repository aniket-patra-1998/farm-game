class_name FarmPhoto
extends SubViewport
## A photograph of the whole farm as it stands: the farm's own world seen by a second camera for a few frames, then
## kept still. Nothing of the interface is in it and the player's view does not move. A Control shows it by its texture.

const FRAMES := 4          # drawn this many times before it is kept (what comes into view for it is ready by then)
const ROOM := 1.06         # the farm fills all but this much of the picture
const TALLEST := 2.4       # room over the farm's far corner for what stands there (tiles)
const SHARPEST := 1536     # px across, at most

var _left := FRAMES


## Takes the farm of `of` (any node on the screen) in a picture `size` big, in screen px. Add it to the tree.
static func take(of: Node, wanted: Vector2) -> FarmPhoto:
	var from := of.get_viewport()
	var photo := FarmPhoto.new()
	photo.name = "FarmPhoto"   # not-ui
	var shrink := minf(1.0, SHARPEST / maxf(wanted.x, 1.0))
	photo.size = Vector2i((wanted * shrink).ceil())
	photo.world_3d = from.find_world_3d()
	photo.msaa_3d = Viewport.MSAA_4X   # (a few frames only: a clean edge costs little)
	photo.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var eye := Camera3D.new()
	var now := from.get_camera_3d()
	if now != null:
		eye.cull_mask = now.cull_mask
		eye.near = now.near
		eye.far = now.far
		eye.environment = now.environment
		eye.attributes = now.attributes
	photo.add_child(eye)
	frame(eye, wanted.x / maxf(wanted.y, 1.0))
	return photo


## Aims `eye` so the whole farm is in a picture `aspect` wide for its height.
static func frame(eye: Camera3D, aspect: float) -> void:
	var n := float(Game.farm_size)
	var facing := Basis.looking_at(IsoProjection.forward(), Vector3.UP)
	var box := Rect2()
	for k in 5:
		var corner: Vector3 = [Vector3.ZERO, Vector3(n, 0, 0), Vector3(0, 0, n), Vector3(n, 0, n), Vector3(0, TALLEST, 0)][k]
		var at := Vector2(corner.dot(facing.x), corner.dot(facing.y))
		box = Rect2(at, Vector2.ZERO) if k == 0 else box.expand(at)
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.keep_aspect = Camera3D.KEEP_HEIGHT
	eye.size = maxf(box.size.y, box.size.x / aspect) * ROOM
	var middle := box.get_center()
	eye.transform = Transform3D(facing, facing.x * middle.x + facing.y * middle.y
		- IsoProjection.forward() * IsoProjection.CAMERA_DISTANCE)


func _process(_delta: float) -> void:
	_left -= 1
	if _left < 0:
		render_target_update_mode = SubViewport.UPDATE_DISABLED
		set_process(false)
