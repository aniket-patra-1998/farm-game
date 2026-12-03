class_name GopherPops
extends Node3D
## What pops up on the field to be caught (FarmVille's gophers; `FindsSystem.loose`): a mound of soil on the plot
## and the gopher itself, head and shoulders out of its hole. It comes up when the harvest turns it up, stays its
## few seconds, and goes down again when it is caught or its time is up. A tap on the plot catches it (FarmGrid).
## Little motion by the owner's word: it rises and it ducks, nothing more.
## `figure` is the gopher as it sits in a hole, for the Gopher Garden's burrows too (BuildingStock).

const LONG := 0.5             # a gopher's length on the field, in tiles (bigger than life: it must be seen and tapped)
const TILT := 0.95            # how far its nose is lifted out of the hole, in radians
const SUNK := 0.1             # the share of its length it sits down into the hole
const FACING := -PI / 4.0     # turned toward the camera (a model faces +X)
const RISE := 0.25            # seconds to come up
const DUCK := 0.2             # seconds to go down
const CHECK := 0.5            # seconds between looks at whose time is up
const MOUND := 0.19           # the mound's radius, in tiles
const SOIL := Color("#6e4c33")
const HOLE := Color("#2e1f14")

var _shown := {}              # plot index -> its node


func _ready() -> void:
	Game.finds.loose_changed.connect(_sync)
	var clock := Timer.new()
	clock.wait_time = CHECK
	clock.autostart = true
	clock.timeout.connect(func() -> void:
		Game.finds.prune()
		_sync())
	add_child(clock)
	_sync()


## A gopher of `kind_id` sat in a hole at the returned node's origin: its own model, nose up, its hind half under
## the ground, `long` tiles from nose to tail. Null when its file is not there (the caller draws its stand-in).
static func figure(kind_id: String, long: float) -> Node3D:
	var model := AssetRegistry.instance(kind_id)
	var parts := model.find_children("*", "MeshInstance3D", true, false) if model != null else []   # not-ui (a class)
	var mesh := (parts.front() if not parts.is_empty() else null) as MeshInstance3D
	if mesh == null:
		if model != null:
			model.free()
		return null
	var stands := DecorModel._relative(model, mesh) * AnimalBones.box_of(mesh)
	var fit := long / maxf(stands.size.x, 0.001)
	var holder := Node3D.new()
	var tilted := Node3D.new()
	tilted.rotation.z = TILT
	tilted.position.y = -long * SUNK
	holder.add_child(tilted)
	model.scale = Vector3.ONE * fit
	var middle := stands.get_center() * fit
	model.position = Vector3(-middle.x, -stands.position.y * fit, -middle.z)
	tilted.add_child(model)
	for part: Node in holder.find_children("*", "", true, false) + [holder]:
		part.set_meta(ModelKit.KEEP, true)   # (a boned model: never merged into its building's one mesh)
	return holder


func _sync() -> void:
	for plot: int in _shown.keys():
		if not Game.finds.loose.has(plot):
			_duck(plot)
	for plot: int in Game.finds.loose:
		if not _shown.has(plot):
			_rise(plot, str(Game.finds.loose[plot]["id"]))


func _rise(plot: int, kind_id: String) -> void:
	var node := Node3D.new()
	node.position = Vector3(GameState.col_of(plot) + 0.5, Plots3D.HEIGHT, GameState.row_of(plot) + 0.5)
	ModelKit.ball(node, Vector3.ZERO, MOUND, ModelKit.paint(SOIL), Vector3(1.0, 0.34, 1.0))
	ModelKit.ball(node, Vector3(0, 0.03, 0), MOUND * 0.55, ModelKit.paint(HOLE), Vector3(1.0, 0.25, 1.0))
	var gopher := figure(kind_id, LONG)
	if gopher == null:
		gopher = BuildingStock._gopher(kind_id)
		gopher.scale = Vector3.ONE * (LONG / BuildingStock.STAND_IN_TALL)
	else:
		gopher.rotation.y = FACING
	gopher.name = "gopher"   # not-ui (a node's name)
	gopher.position.y = -LONG
	node.add_child(gopher)
	add_child(node)
	_shown[plot] = node
	create_tween().tween_property(gopher, "position:y", 0.0, RISE).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _duck(plot: int) -> void:
	var node: Node3D = _shown[plot]
	_shown.erase(plot)
	var gopher := node.get_node_or_null("gopher") as Node3D   # not-ui (a node's name)
	if gopher == null:
		node.queue_free()
		return
	var tween := create_tween()
	tween.tween_property(gopher, "position:y", -LONG, DUCK).set_ease(Tween.EASE_IN)
	tween.tween_callback(node.queue_free)
