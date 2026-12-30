class_name StarterMends
extends GameSystem
## A new farm (our own touch: FarmVille began on a tidy one) is run down, and every one of Maple's steps brings a
## part of it back (owner, 30 Dec, idea 4: "a run-down farm you bring back"; data/starter_farm.json): the flowers
## by the house, the lane, the hens' yard, at the end the pond and its ducks. A piece is left out where the
## player has put something of their own; it is never in the way and never asked for. `mended` counts the steps
## done; a farm saved before this, or with rule tests' open start, has no more to come. Reached as
## `Game.starter`.

## Step `step`'s part is back: the things that came with it, and the tiles whose long grass went.
signal brought_back(step: int, uids: Array, tiles: Array)

var mended := 0


func reset() -> void:
	mended = 0 if game.starter_scenery else StarterFarm.mends().size()


func save_to(data: Dictionary) -> void:
	data["starter_mended"] = mended


func load_from(data: Dictionary) -> void:
	mended = clampi(int(data.get("starter_mended", StarterFarm.mends().size())), 0, StarterFarm.mends().size())


func showcase() -> void:
	mended = StarterFarm.mends().size()


## Whether part of the farm is still run down.
func run_down() -> bool:
	return mended < StarterFarm.mends().size()


## Step `step` of chain `chain` is done (GoalSystem): its part comes back, and any before it that did not.
func step_done(chain: String, step: int) -> void:
	if chain != str(StarterFarm.data()["chain"]):
		return
	while mended <= step and run_down():
		_bring_back(mended)


func _bring_back(step: int) -> void:
	var part: Dictionary = StarterFarm.mends()[step]
	var tiles := overgrown()
	mended = step + 1   # (first: what is told below asks how far it is)
	var uids := []
	for piece: Array in part.get("add", []):
		if _free(str(piece[0]), int(piece[1]), int(piece[2])):
			uids.append(game.next_uid)
			game.add_starter_piece(piece)
	if part.get("clear", false):
		for at: Array in StarterFarm.data()["dead"]:
			var i := game.index_of(int(at[0]), int(at[1]))
			if game.field.phase(i) == GameState.Phase.WITHERED:
				game.plots[i] = {"state": "grass"}
				game.plot_updated(i)
	if not uids.is_empty():
		game.objects_updated(uids[-1])   # (one word for all that came: Game knows what was added)
	var left := overgrown()
	brought_back.emit(step, uids, tiles.filter(func(i: int) -> bool: return not left.has(i)))


## The plots still under long grass: those not brought back yet, on the farm's bare lawn.
func overgrown() -> Array[int]:
	var out: Array[int] = []
	if run_down():
		for at: Array in StarterFarm.weeds(mended):
			var i := game.index_of(int(at[0]), int(at[1]))
			if not game.is_occupied(i) and game.field.phase(i) == GameState.Phase.GRASS:
				out.append(i)
	return out


## Whether piece `id` can stand at `row`, `col` without touching anything of the player's: a plowed plot is theirs too.
func _free(id: String, row: int, col: int) -> bool:
	if not game.buildings.can_place(id, row, col).ok():
		return false
	var fp := game.footprint(id)
	for r in fp.y:
		for c in fp.x:
			if game.field.phase(game.index_of(row + r, col + c)) != GameState.Phase.GRASS:
				return false
	return true
