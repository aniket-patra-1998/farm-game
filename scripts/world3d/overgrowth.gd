class_name Overgrowth
extends Node3D
## The long dry grass of a new farm that has been left alone (StarterMends; owner, 30 Dec: "a run-down farm you
## bring back"): the lawn's own tufts, tall, in gold and in green, on the tiles data/starter_farm.json says.
## They go, shrinking into the ground, as Maple's steps are done, or where the player plows or puts something.
## Two draws while the farm is run down, and nothing after.

const GOLD := Vector2(5, 1.7)      # tufts a tile, and their size (of a lawn tuft)
const GREEN := Vector2(9, 2.0)
const INSET := 0.1                 # tiles: how far from a tile's edge they stand
const LIFT := 0.01
const GOES := 0.4                  # seconds for pulled grass to be gone

var tiles := {}                    # the tiles it stands on: plot index -> true
var _stands: Array[MeshInstance3D] = []
var _asked := false


func _ready() -> void:
	Game.objects_changed.connect(queue_look)
	Game.plot_changed.connect(queue_look.unbind(1))
	Game.farm_opened.connect(queue_look)
	look()


func queue_look() -> void:
	if _asked or (tiles.is_empty() and not Game.starter.run_down()):
		return
	_asked = true
	look.call_deferred()


## Stands on the tiles still overgrown now; what has gone since the last look shrinks away.
func look() -> void:
	_asked = false
	var now := wanted()
	if now.hash() == tiles.hash():
		return
	var gone := tiles.keys().filter(func(i: int) -> bool: return not now.has(i))
	tiles = now
	for mi in _stands:
		mi.queue_free()
	_stands = _grass(tiles.keys())
	if not gone.is_empty():
		_pull(gone)


## The tiles overgrown on the player's farm now: those not brought back yet and still bare grass.
static func wanted() -> Dictionary:
	var out := {}
	if not Game.starter.run_down():
		return out
	for at: Array in StarterFarm.weeds(Game.starter.mended):
		var i := Game.index_of(int(at[0]), int(at[1]))
		if not Game.is_occupied(i) and Game.field.phase(i) == GameState.Phase.GRASS:
			out[i] = true
	return out


func _grass(on: Array) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for mi: MeshInstance3D in [SavannaKit.grass(self, _feet(on, GOLD.x, 1), GOLD.y),
			Tufts.grass(self, _feet(on, GREEN.x, 2), GREEN.y)]:
		if mi != null:
			out.append(mi)
	return out


## The same feet for a tile every time, whatever else is overgrown.
func _feet(on: Array, many: float, salt: int) -> Array:
	var out := []
	var rng := RandomNumberGenerator.new()
	for i: int in on:
		rng.seed = hash([i, salt])
		for k in int(many):
			out.append(Vector3(GameState.col_of(i) + rng.randf_range(INSET, 1.0 - INSET), LIFT,
				GameState.row_of(i) + rng.randf_range(INSET, 1.0 - INSET)))
	return out


func _pull(gone: Array) -> void:
	for mi in _grass(gone):
		var own := mi.material_override.duplicate() as ShaderMaterial   # (its own size: the rest stand)
		mi.material_override = own
		var tw := mi.create_tween()
		tw.tween_method(func(f: float) -> void: own.set_shader_parameter("unpulled", f), 1.0, 0.0, GOES) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_callback(mi.queue_free)
