class_name SiteClearing
extends RefCounted
## Room made for a merged home on a farm with none free (owner, 1 Jan 2027: what is in the way goes to storage, and its
## ground is empty land): what stands on a piece of ground, whether all of it can go to the Barn, where the least is in
## the way, and putting it away and back. Reached as `Game.merges.site`. Whole, buildings with who lives in them
## (BarnStorage.put_by). Ground with crops growing on it is refused, so none is ever lost.

const SMALL_COSTS := 1.0      # how much one thing in the way counts, when the best ground is looked for..
const HOME_COSTS := 4.0       # ..a home that goes into the egg anyway (it only stops working for the while)..
const BUILDING_COSTS := 6.0   # ..and any other building
const FAR_COSTS := 0.01       # ..and a tile further from the homes it is made from
const NEVER := 1.0e6          # a tile nothing can stand on, in the sums: more than any place costs
const NOWHERE := Vector2i(-1, -1)
const GLANCE_LASTS := 250     # ms a `glance` at one place is kept

var game: GameState
var _glance := {}   # the last `glance`: {"key", "until", "ok", "uids"}


func _init(owner: GameState) -> void:
	game = owner


## Whether `o` can't be put away for this: others depend on it (data/merges.json `stays`, by role), or it is at work.
func stays(o: Dictionary) -> bool:
	if o.get("stray", false) or game.kind_of(o) in ["barn", "vehicle"] or BuildingSystem.KEPT.has(str(o["id"])) \
			or o.get(game.WRECK, false) or game.landmarks.is_landmark(o) or game.merges.stays.has(game.special_of(o)):
		return true
	if not game.merges.merge_of(str(o["id"])).is_empty():
		return true
	return game.under_construction(o) or game.builds.upgrading(o) or game.wear.repairing(int(o["uid"]))


## The things in the way of `id` at (row, col): on its ground, and trees standing too close to a building there.
func in_the_way(id: String, row: int, col: int) -> Array[Dictionary]:
	var fp := game.footprint(id)
	var out: Array[Dictionary] = []
	var seen := {}
	for r in range(row - 1, row + fp.y + 1):
		for c in range(col - 1, col + fp.x + 1):
			if not game.in_farm(r, c):
				continue
			var uid := game.holder_at(game.index_of(r, c))
			if uid == -1 or seen.has(uid):
				continue
			var inside := r >= row and r < row + fp.y and c >= col and c < col + fp.x
			if inside or game.kind_of(game.object_by_uid(uid)) == "tree":
				seen[uid] = true
				out.append(game.object_by_uid(uid))
	return out


## Can `id` stand at (row, col) once what is in the way is put away?
func verdict(id: String, row: int, col: int) -> BuildingSystem.Verdict:
	var fp := game.footprint(id)
	if not game.in_farm(row, col) or not game.in_farm(row + fp.y - 1, col + fp.x - 1):
		return BuildingSystem.Verdict.new(BuildingSystem.Why.OFF_FARM, game.tr("PLACE_OFF_FARM"))
	for r in range(row, row + fp.y):
		for c in range(col, col + fp.x):
			if game.plots[game.index_of(r, c)].get("state", "") == "planted":
				return BuildingSystem.Verdict.new(BuildingSystem.Why.PLANTED, game.tr("PLACE_PLANTED"))
	for o in in_the_way(id, row, col):
		if stays(o):
			return BuildingSystem.Verdict.new(BuildingSystem.Why.TAKEN, game.tr("MERGE_STAYS") % game.name_of(str(o["id"])))
	return BuildingSystem.yes()


## `verdict` and what is in the way there, for drawing on every frame ({"ok", "uids"}): worked out again when the place
## or the farm's tiles change, and four times a second (a crop sown, a repair begun).
func glance(id: String, row: int, col: int) -> Dictionary:
	var key := [id, row, col, game.tiles_revision]
	if _glance.get("key") != key or Time.get_ticks_msec() > int(_glance["until"]):
		_glance = {"key": key, "until": Time.get_ticks_msec() + GLANCE_LASTS, "ok": verdict(id, row, col).ok(),
			"uids": in_the_way(id, row, col).map(func(o: Dictionary) -> int: return int(o["uid"]))}
	return _glance


## Where `id` stands best: nothing in the way if there is such a place, else as little as can be, near the homes `from`.
## NOWHERE when there is no place at all. Each place is first weighed by sums over its ground (`_sums`), which is never
## more than it really costs, and looked at tile by tile only when it could still be the best.
func best(id: String, from: Array[Dictionary]) -> Vector2i:
	var fp := game.footprint(id)
	var n := game.farm_size
	var costs := _costs(from)
	var sums := _sums(costs)
	var near := Vector2.ZERO
	for home in from:
		near += Vector2(int(home["row"]), int(home["col"])) / from.size()
	var found := NOWHERE
	var least := INF
	for row in n - fp.y + 1:
		for col in n - fp.x + 1:
			var a := row * (n + 1) + col
			var b := (row + fp.y) * (n + 1) + col
			var cost := FAR_COSTS * near.distance_to(Vector2(row, col))
			if cost + sums[b + fp.x] - sums[b] - sums[a + fp.x] + sums[a] >= least:
				continue
			cost += _cost_at(costs, row, col, fp, least - cost)
			if cost < least:
				least = cost
				found = Vector2i(row, col)
	return found


## What the things in the way at (row, col) cost together, each counted once; anything over `most` may be cut short.
func _cost_at(costs: Dictionary, row: int, col: int, fp: Vector2i, most: float) -> float:
	var cost := 0.0
	var seen := {}
	for r in range(maxi(row - 1, 0), mini(row + fp.y + 1, game.farm_size)):
		for c in range(maxi(col - 1, 0), mini(col + fp.x + 1, game.farm_size)):
			var there: Array = costs.get(game.index_of(r, c), [])
			if there.is_empty() or seen.has(there[0]):
				continue
			if r < row or r >= row + fp.y or c < col or c >= col + fp.x:
				if not bool(there[2]):
					continue
			seen[there[0]] = true
			cost += float(there[1])
		if cost >= most:
			return cost
	return cost


## tile -> [who holds it, what it costs to have in the way (INF: it stays), whether it also counts from beside, the
## tile's own share of that cost].
func _costs(from: Array[Dictionary]) -> Dictionary:
	var out := {}
	for row in game.farm_size:
		for col in game.farm_size:
			var i := game.index_of(row, col)
			if game.plots[i].get("state", "") == "planted":
				out[i] = [-1 - i, INF, false, NEVER]
	for o: Dictionary in game.objects:
		if not o.has("row"):
			continue
		var cost := BUILDING_COSTS if game.is_building_item(str(o["id"])) else SMALL_COSTS
		if stays(o):
			cost = INF
		elif from.any(func(home: Dictionary) -> bool: return is_same(home, o)):
			cost = HOME_COSTS
		var fp := game.footprint(str(o["id"]))
		var tile := [int(o["uid"]), cost, game.kind_of(o) == "tree", NEVER if cost == INF else cost / (fp.x * fp.y)]
		for r in range(int(o["row"]), int(o["row"]) + fp.y):
			for c in range(int(o["col"]), int(o["col"]) + fp.x):
				out[game.index_of(r, c)] = tile
	return out


## The tiles' shares summed from the farm's corner: a place's sum is four reads, however large it is.
func _sums(costs: Dictionary) -> PackedFloat64Array:
	var n := game.farm_size
	var out := PackedFloat64Array()
	out.resize((n + 1) * (n + 1))
	for row in n:
		var line := 0.0
		for col in n:
			var there: Array = costs.get(game.index_of(row, col), [])
			line += float(there[3]) if not there.is_empty() else 0.0
			out[(row + 1) * (n + 1) + col + 1] = out[row * (n + 1) + col + 1] + line
	return out


## Puts what is in the way of `id` at (row, col) into the Barn. Returns where each stood ({uid, row, col}), for
## `put_back`; what waited in them is collected and said.
func clear(id: String, row: int, col: int) -> Array:
	var out := []
	var coins := 0
	for o in in_the_way(id, row, col):
		out.append({"uid": int(o["uid"]), "row": int(o["row"]), "col": int(o["col"])})
		coins += game.storage.put_by(int(o["uid"]))
	if coins > 0:
		game.message.emit(game.tr("MERGE_COLLECTED") % UiTheme.number(coins))
	return out


## Everything of `stood` still in the Barn goes back to where it stood, where that is free: buildings first. What has no
## room there any more stays in the Barn, and that is said.
func put_back(stood: Array) -> void:
	var waits := 0
	for trees: bool in [false, true]:
		for one: Dictionary in stood:
			var at := game.storage.index_of_uid(int(one["uid"]))
			if at >= 0 and (game.kind_of(game.storage.stored[at]) == "tree") == trees:
				if not game.storage.place_from_storage(at, int(one["row"]), int(one["col"]), -1, true):
					waits += 1
	if waits > 0:
		game.message.emit(game.tr("MERGE_SOME_WAIT"))
