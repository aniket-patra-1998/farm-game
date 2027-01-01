class_name PlayerSystem
extends GameSystem
## The player's farmer and the work they do, the FarmVille way.
## Part of the game state: reached as `Game.player`; shared state is on `game`.
##
## Farm work isn't instant: each tap queues a job (plow, plant, harvest, fertilize, collect, or a vehicle's
## pass), and the farmer walks to each in turn, round whatever stands in the way, works at it for a moment,
## and only then does it happen (coins, XP and finds arrive as each job completes). Boxed in with nowhere to
## walk, the farmer does the work from where they stand, as FarmVille's did (players fenced theirs in on
## purpose). A queued job can be cancelled before the farmer gets to it. The queue is saved with the farm: what was
## not done when the game closed is taken up when it opens, each job asked again (`_take_up`).
##
## Also the farmer themselves: their name, the farm's name, and how they look (`look`: read by Farmer3D).

signal action_done(job: Dictionary, result: Dictionary)  # a job's turn came; result is empty if it failed
signal queue_changed
signal look_changed

enum Refused { NONE, FULL, QUEUED, NOTHING_TO_DO, COINS, SUPPLY }

const FERTILIZER := "#fertilizer"   # not-ui (owed_for: the bags among the free seeds)
const WALK_SPEED := 4.5          # tiles a second
const ACTION_SECONDS := 0.75     # the farmer works this long at each job
const REPLANT_SECONDS := 0.25    # and this long to put the next seed in a plot they have just harvested (job `then`)
const STAND_OFF := 0.45          # how far short of a plot's centre the farmer stops (they work at its edge)
## Every kind of job. data/actions.json says, for each, who else can do it (a test keeps the two in step).
const JOB_KINDS := ["plow", "plant", "harvest", "fertilize", "collect", "nurture", "vehicle", "feed"]
const OBJECT_JOBS := ["collect", "nurture", "feed"]   # jobs done beside an object, not on a plot
const STEPS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]   # a step to each of the eight tiles round
const NAME_MAX := 24   # letters in a name (the plaque at the top fits this many of the widest)
const KIND_HAIR := {"a": "short", "b": "ponytail"}   # the hair a boy or a girl starts with (look `body`: a, b)
const DEFAULT_LOOK := {"body": "a", "skin": "#f1c9a5", "hair": "#5a3a1e", "hair_style": "short",
	"shirt": "#d9483b", "overalls": "#3f6fb5", "hat": "none", "shoes": "#5b3b22"}

var farmer_name := ""
var farm_name := ""
var introduced := true   # the first screen was shown (HudIntro); a brand-new farm starts without it
var frame := ""   # the frame round the player's picture (HudHub; "" the first one)
var guide_skipped := false   # the player skipped Maple's guided start (its goals stay, as ordinary goals)
var look := DEFAULT_LOOK.duplicate()
var pos := Vector2.ZERO          # where the farmer stands, in tiles (x: col, y: row; a tile's centre is +0.5)
var facing := Vector2(1, 1)      # the way they face (tiles)
var queue: Array[Dictionary] = []
var progress := 0.0              # seconds worked at the job in hand
var _left_over: Array = []       # a loaded farm's jobs still to take up (_take_up)

var _path: Array[Vector2] = []   # the way to the job in hand (points still to walk to)
var _planned := false            # the job in hand has its path
var _grid: AStarGrid2D
var _grid_stale := true
var _grid_layout := -1            # the farm's layout revision the grid was made for
var _grid_size := -1              # and its size


## How many jobs the farmer takes at once (Balance `player.queue_max`). On purpose: a big field is a vehicle's
## work, as in FarmVille, so a swipe or a run of taps that reaches it is told so (FarmGrid).
static func queue_max() -> int:
	return Balance.i("player.queue_max")


func _init(owner: GameState) -> void:
	super(owner)
	game.objects_changed.connect(_on_farm_changed)
	game.farm_expanded.connect(func(_size: int) -> void: _on_farm_changed())


func reset() -> void:
	frame = ""
	farmer_name = ""
	farm_name = ""
	introduced = false
	guide_skipped = false
	look = DEFAULT_LOOK.duplicate()
	pos = Vector2(game.farm_size / 2.0, game.farm_size / 2.0)
	facing = Vector2(1, 1)
	_left_over = []
	clear_queue()
	_grid_stale = true


## Makes the farmer a boy ("a") or a girl ("b"), with that kind's own hair to start with.
## Names the farm (Settings); saved with the farm.
func set_farm_name(words: String) -> void:
	farm_name = fit_name(words)
	game.queue_save()


## A name as it is kept: trimmed and at most NAME_MAX letters (a longer one, from a hand-edited save, would run
## over the coins and the level star on the plaque).
static func fit_name(words: String) -> String:
	return words.strip_edges().left(NAME_MAX).strip_edges()


func set_kind(kind: String) -> void:
	if not KIND_HAIR.has(kind) or str(look["body"]) == kind:
		return
	look["body"] = kind
	look["hair_style"] = KIND_HAIR[kind]
	look_changed.emit()
	game.queue_save()


func save_to(data: Dictionary) -> void:
	data["farmer_name"] = farmer_name
	data["farm_name"] = farm_name
	data["introduced"] = introduced
	data["guide_skipped"] = guide_skipped
	data["frame"] = frame
	data["farmer_look"] = look
	data["farmer_pos"] = [pos.x, pos.y]
	data["farmer_jobs"] = (_left_over + queue).duplicate(true)


func load_from(data: Dictionary) -> void:
	reset()
	farmer_name = fit_name(str(data.get("farmer_name", "")))
	farm_name = fit_name(str(data.get("farm_name", "")))
	introduced = bool(data.get("introduced", true))   # (a farm saved before the first screen: never shown it)
	guide_skipped = bool(data.get("guide_skipped", false))
	frame = str(data.get("frame", ""))
	var saved: Variant = data.get("farmer_look", {})
	if typeof(saved) == TYPE_DICTIONARY:
		for k in DEFAULT_LOOK:
			look[k] = str(saved.get(k, DEFAULT_LOOK[k]))
	var at: Variant = data.get("farmer_pos", [])
	if typeof(at) == TYPE_ARRAY and at.size() == 2:
		pos = Vector2(clampf(float(at[0]), 0.0, game.farm_size), clampf(float(at[1]), 0.0, game.farm_size))


	var jobs: Variant = data.get("farmer_jobs", [])
	_left_over = jobs if typeof(jobs) == TYPE_ARRAY else []


# ---------------------------------------------------------------- the queue

## The jobs a loaded farm had left, queued again in their order once the whole farm stands (the first moment the
## farmer moves). Each is asked as a new one: what can no longer be done (the crop withered, the cow sold, the coins
## spent) is let go without a word.
func _take_up() -> void:
	var jobs := _left_over
	_left_over = []
	for saved: Variant in jobs:
		if typeof(saved) != TYPE_DICTIONARY or not JOB_KINDS.has(str(saved.get("kind", ""))):
			continue
		var job := {"kind": str(saved["kind"])}
		for key: String in ["plot", "uid", "row", "col"]:   # (a save keeps every number as a decimal)
			if saved.has(key):
				job[key] = int(saved[key])
		for key: String in ["crop", "item", "feed", "then"]:
			if saved.has(key):
				job[key] = str(saved[key])
		if saved.has("rich"):
			job["rich"] = bool(saved["rich"])
		if job["kind"] in OBJECT_JOBS:
			if not job.has("uid"):
				continue   # (a hand-edited save)
		elif job["kind"] == "vehicle":
			if not job.has_all(["item", "row", "col"]):
				continue
		elif not job.has("plot") or not game.on_farm(int(job["plot"])):
			continue
		enqueue(job)


## Queues a job: {"kind": "plow"|"plant"|"harvest"|"fertilize", "plot": index, ("crop": id)},
## a harvest with {"then": crop} (the seed in hand: planted there in the same visit, `_replant`),
## {"kind": "collect"|"nurture", "uid": uid} or {"kind": "vehicle", "item", "row", "col", "crop"}.
## Returns why not, or Refused.NONE.
func enqueue(job: Dictionary) -> Refused:
	if queue.size() >= queue_max():
		return Refused.FULL
	if is_queued(job):
		return Refused.QUEUED
	if job["kind"] == "nurture":
		var young := game.object_by_uid(int(job["uid"]))
		var supply := game.nurture.supply_for(young)
		if supply != "" and game.nurture.free_supply(supply) <= 0:
			return Refused.SUPPLY
	if not can_do(job):
		return Refused.NOTHING_TO_DO
	# Everything queued can be paid for: a job never fails for coins or supplies when its turn comes.
	if not _affords(queue + _alone(job)):
		return Refused.COINS
	queue.append(job)
	queue_changed.emit()
	return Refused.NONE


## Is there already a job queued for this job's plot or object?
func is_queued(job: Dictionary) -> bool:
	return _find(job) >= 0


## Takes a queued job for the same plot or object back out. Returns whether there was one.
func cancel(job: Dictionary) -> bool:
	var k := _find(job)
	if k < 0:
		return false
	if k == 0:
		_drop_job_in_hand()
	else:
		queue.remove_at(k)
	queue_changed.emit()
	return true


func clear_queue() -> void:
	if queue.is_empty():
		return
	queue.clear()
	_path.clear()
	_planned = false
	progress = 0.0
	queue_changed.emit()


## The plots with a job waiting (for highlights): plot index -> kind.
func queued_plots() -> Dictionary:
	var out := {}
	for job in queue:
		if int(job.get("plot", -1)) >= 0:
			out[int(job["plot"])] = job["kind"]
	return out


## Is the farmer at the job in hand and working on it (not walking there)?
func is_working() -> bool:
	return not queue.is_empty() and _planned and _path.is_empty()


func is_walking() -> bool:
	return not queue.is_empty() and _planned and not _path.is_empty()


## Coins the queued jobs will cost when their turns come.
func committed() -> int:
	return owed_for(queue)


## What `jobs` cost done in this order, with what is free used up first as the work itself does (FieldSystem.plant,
## fertilize): a goal's gift seeds and pollinated ones, a bag of fertilizer. Each is free for one job only.
func owed_for(jobs: Array[Dictionary]) -> int:
	var free := {}   # what is left of each free thing: a crop's id, or FERTILIZER -> how many
	var total := 0
	for job in jobs:
		var kind := str(job["kind"])
		if kind in ["plant", "fertilize"]:
			var of := str(job.get("crop", "")) if kind == "plant" else FERTILIZER
			if not free.has(of):
				free[of] = game.fertilizer_bags if of == FERTILIZER else game.goals.seeds_of(of) + game.bees.pollinated_seeds(of)
			if int(free[of]) > 0:
				free[of] -= 1
				continue
		total += cost(job)
	return total


## Whether the queue may become `jobs`: there are coins for all of it, or it costs no more than it did.
func _affords(jobs: Array[Dictionary]) -> bool:
	var owed := owed_for(jobs)
	return game.coins >= owed or owed <= committed()


## `job` as a queue of its own, to be added to another.
static func _alone(job: Dictionary) -> Array[Dictionary]:
	return [job]


## The coins a job takes when nothing free covers it (owed_for).
func cost(job: Dictionary) -> int:
	match str(job["kind"]):
		"plow":
			return Balance.i("economy.plow_cost")
		"plant":
			return int(game.crops.get(str(job.get("crop", "")), {}).get("seed_cost", 0))
		"fertilize":
			return Balance.i("economy.fertilizer_cost")
	return 0


## Is there (still) something for this job to do?
func can_do(job: Dictionary) -> bool:
	var i := int(job.get("plot", -1))
	match str(job["kind"]):
		"plow":
			return i >= 0 and not game.is_occupied(i) \
				and game.field.phase(i) in [GameState.Phase.GRASS, GameState.Phase.WITHERED]
		"plant":
			return i >= 0 and game.field.phase(i) == GameState.Phase.PLOWED and game.crops.has(str(job.get("crop", "")))
		"harvest":
			return i >= 0 and game.field.phase(i) == GameState.Phase.RIPE
		"fertilize":
			return i >= 0 and game.field.phase(i) == GameState.Phase.GROWING and not game.field.is_fertilized(i)
		"collect":
			var obj := game.object_by_uid(int(job.get("uid", -1)))
			return not obj.is_empty() and game.is_ready(obj)
		"nurture":
			return game.nurture.can_feed(game.object_by_uid(int(job.get("uid", -1))))
		"feed":
			return game.feeds.can_feed(game.object_by_uid(int(job.get("uid", -1))), str(job.get("feed", "")),
				bool(job.get("rich", false)))
		"vehicle":
			return game.items.has(str(job.get("item", ""))) and not game.vehicles.is_running(str(job["item"]))
	return false


## Moves time on: the farmer walks to the job in hand, works at it, does it, and goes on to the next.
func advance(delta: float) -> void:
	if not _left_over.is_empty():
		_take_up()
	if _stale():
		_stand_clear()
	while delta > 0.0 and not queue.is_empty():
		var job := queue[0]
		if not _planned:
			_plan(job)
		if not _path.is_empty():
			delta = _walk(delta)
			continue
		var aim := _centre_of(job) - pos
		if aim.length() > 0.01:
			facing = aim.normalized()
		progress += delta
		if progress < ACTION_SECONDS:
			return
		delta = progress - ACTION_SECONDS
		_drop_job_in_hand()
		# What it had to do may have gone while it waited (the crop withered, the animal was sold).
		var result := _perform(job) if can_do(job) else {}
		action_done.emit(job, result)
		if not result.is_empty() and job.has("then"):
			_replant(job)
		queue_changed.emit()


## The seed in hand goes into the plot just harvested, before the farmer moves on (owner's pick A, 22 Dec: harvest and
## replant in one swipe). The coins the rest of the queue needs are not spent on it: short of them the plot is left
## plowed, and that is said.
func _replant(harvested: Dictionary) -> void:
	var job := {"kind": "plant", "plot": int(harvested["plot"]), "crop": str(harvested["then"]), "replant": true}
	if not can_do(job) or not game.can_plant(str(job["crop"])):
		return
	if not _affords(_alone(job) + queue):   # (it goes first, so what is free is its own)
		game.message.emit(tr("NOT_ENOUGH_COINS_FOR_SEEDS") % game.crops[str(job["crop"])]["name"])
		return
	queue.push_front(job)
	_path.clear()
	_planned = true   # (they stand there already)
	progress = ACTION_SECONDS - REPLANT_SECONDS


# ---------------------------------------------------------------- doing a job

func _perform(job: Dictionary) -> Dictionary:
	var i := int(job.get("plot", -1))
	match str(job["kind"]):
		"plow":
			return {"ok": true} if game.field.plow(i) else {}
		"plant":
			return {"ok": true} if game.field.plant(i, str(job["crop"])) else {}
		"fertilize":
			return {"ok": true} if game.field.fertilize(i) else {}
		"harvest":
			# What stood there, for whoever shows the harvest (it's gone once harvested).
			job["crop"] = game.field.crop_at(i)
			job["art"] = game.crop_art_for(i)
			return game.field.harvest(i)
		"collect":
			return game.collect(int(job["uid"]))
		"nurture":
			return game.nurture.feed(int(job["uid"]))
		"feed":
			return game.feeds.feed(int(job["uid"]), str(job["feed"]), bool(job.get("rich", false)))
		"vehicle":
			# The vehicle sets off: it works each plot as it drives over it (VehicleWork), and the farmer goes on.
			var run := game.vehicles.dispatch(str(job["item"]), int(job["row"]), int(job["col"]),
				str(job.get("crop", "")))
			return {"started": true} if run != null else {}
	return {}


func _drop_job_in_hand() -> void:
	queue.pop_front()
	_path.clear()
	_planned = false
	progress = 0.0


func _find(job: Dictionary) -> int:
	var key := _target_key(job)
	for k in queue.size():
		if _target_key(queue[k]) == key:
			return k
	return -1


## What a job is aimed at: one job at a time per plot, object, or vehicle pass.
func _target_key(job: Dictionary) -> String:
	if job["kind"] == "feed":
		return "f%d" % int(job["uid"])   # feeding and collecting the same animal are two jobs
	if job["kind"] in OBJECT_JOBS:
		return "o%d" % int(job["uid"])
	if job["kind"] == "vehicle":
		return "v%d,%d" % [int(job["row"]), int(job["col"])]
	return "p%d" % int(job["plot"])


# ---------------------------------------------------------------- walking there

## Where a job is, in tiles: its plot's centre, its object's centre, or the middle of a vehicle's pass.
func _centre_of(job: Dictionary) -> Vector2:
	match str(job["kind"]):
		"collect", "nurture", "feed":
			var obj := game.object_by_uid(int(job["uid"]))
			if obj.is_empty():
				return pos
			var fp := game.footprint(obj["id"])
			return Vector2(int(obj["col"]) + fp.x / 2.0, int(obj["row"]) + fp.y / 2.0)
		"vehicle":
			var area: Vector2i = game.vehicles.vehicle_area(str(job["item"]))
			return Vector2(clampf(int(job["col"]) + area.x / 2.0, 0.5, game.farm_size - 0.5),
				clampf(int(job["row"]) + area.y / 2.0, 0.5, game.farm_size - 0.5))
	var i := int(job["plot"])
	return Vector2(GameState.col_of(i) + 0.5, GameState.row_of(i) + 0.5)


## Works out the way to a job: to a plot's edge, or to the nearest free tile beside an object. No way
## there (boxed in, or the place is walled off) leaves the path empty: the job is done from here.
func _plan(job: Dictionary) -> void:
	_planned = true
	_path.clear()
	var grid := _walkable()
	var from := _tile()
	if grid.is_point_solid(from):
		return
	var best := _nearest_way(grid, from, _goals(job))
	if best.is_empty():
		return
	for k in range(1, best.size()):
		_path.append(Vector2(best[k]) + Vector2(0.5, 0.5))
	# At a plot the farmer stops at its edge, not on its middle.
	if not job["kind"] in OBJECT_JOBS and not _path.is_empty():
		var before := pos if _path.size() == 1 else _path[-2]
		_path[-1] = _path[-1].lerp(before, STAND_OFF / maxf(_path[-1].distance_to(before), STAND_OFF))


## The shortest way (fewest steps) from `from` to whichever of `goals` is nearest, in one search: a breadth-first
## walk outwards that stops at the first goal it reaches, stepping the way the walking grid allows (diagonals
## only past two free sides). Returns the tiles from `from` to that goal, or nothing when none can be reached.
static func _nearest_way(grid: AStarGrid2D, from: Vector2i, goals: Array[Vector2i]) -> Array[Vector2i]:
	var wanted := {}
	for g in goals:
		if not grid.is_point_solid(g):
			wanted[g] = true
	var came := {from: from}
	var frontier: Array[Vector2i] = [from]
	var head := 0
	while head < frontier.size():
		var at := frontier[head]
		head += 1
		if wanted.has(at):
			var way: Array[Vector2i] = [at]
			while way[0] != from:
				way.push_front(came[way[0]])
			return way
		for step: Vector2i in STEPS:
			var to := at + step
			if came.has(to) or not grid.is_in_boundsv(to) or grid.is_point_solid(to):
				continue
			if step.x != 0 and step.y != 0 and (grid.is_point_solid(Vector2i(at.x + step.x, at.y))
					or grid.is_point_solid(Vector2i(at.x, at.y + step.y))):
				continue
			came[to] = at
			frontier.append(to)
	return []


## The tiles the farmer could stand on to do a job: the plot itself, or the ring round an object.
func _goals(job: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if not job["kind"] in OBJECT_JOBS:
		var c := _centre_of(job)
		out.append(Vector2i(int(c.x), int(c.y)))
		return out
	var obj := game.object_by_uid(int(job["uid"]))
	if obj.is_empty():
		return out
	var fp := game.footprint(obj["id"])
	var r0 := int(obj["row"])
	var c0 := int(obj["col"])
	for r in range(r0 - 1, r0 + fp.y + 1):
		for c in range(c0 - 1, c0 + fp.x + 1):
			var beside := r < r0 or r >= r0 + fp.y or c < c0 or c >= c0 + fp.x
			if beside and game.in_farm(r, c):
				out.append(Vector2i(c, r))
	return out


## Walks along the path for up to `delta` seconds; returns the time left over on arriving.
func _walk(delta: float) -> float:
	while delta > 0.0 and not _path.is_empty():
		var to := _path[0] - pos
		var dist := to.length()
		var step := WALK_SPEED * delta
		if dist > 0.0001:
			facing = to / dist
		if step < dist:
			pos += facing * step
			return 0.0
		pos = _path[0]
		_path.remove_at(0)
		delta -= dist / WALK_SPEED
	return delta


## The farm as somewhere to walk: every tile of it that nothing stands on (plots and crops are walked over, and
## so is a path: a lane across the farm was a wall the farmer went all the way round, 2 Dec).
func _walkable() -> AStarGrid2D:
	if not _stale():
		return _grid
	_grid = AStarGrid2D.new()
	_grid.region = Rect2i(0, 0, GameState.MAX_SIZE, GameState.MAX_SIZE)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	_grid.fill_solid_region(_grid.region, true)
	_grid.fill_solid_region(Rect2i(0, 0, game.farm_size, game.farm_size), false)
	for i: int in game.occupied_tiles():
		if _stands_in_the_way(i):
			_grid.set_point_solid(Vector2i(GameState.col_of(i), GameState.row_of(i)), true)
	_grid_stale = false
	_grid_layout = game.layout_revision
	_grid_size = game.farm_size
	return _grid


## Whether something on tile `i` is walked round (anything but a path).
func _stands_in_the_way(i: int) -> bool:
	if not game.is_occupied(i):
		return false
	var d := game.catalog.get_def(str(game.object_at(i).get("id", "")))
	return not (d is DecorationDef and (d as DecorationDef).walked_on())


## Has the farm changed since the walking grid was made? Its layout revision moves on whenever any tile's cover
## may have changed (an object added, removed or moved, the farm laid back down), and the farm can grow.
func _stale() -> bool:
	return _grid == null or _grid_stale or _grid_layout != game.layout_revision or _grid_size != game.farm_size


func _tile() -> Vector2i:
	return Vector2i(clampi(int(pos.x), 0, GameState.MAX_SIZE - 1), clampi(int(pos.y), 0, GameState.MAX_SIZE - 1))


## Something was put down where the farmer stands (or the farm began with something there): they step
## out to the nearest free tile.
func _stand_clear() -> void:
	var here := _tile()
	if game.in_farm(here.y, here.x) and not _stands_in_the_way(game.index_of(here.y, here.x)):
		return   # (the walking map itself waits for the next path: made for every change, it cost 4 ms a placing)
	var grid := _walkable()
	var best := Vector2i(-1, -1)
	var best_d := INF
	for r in game.farm_size:
		for c in game.farm_size:
			var cell := Vector2i(c, r)
			var d := Vector2(cell - here).length_squared()
			if d < best_d and not grid.is_point_solid(cell):
				best = cell
				best_d = d
	if best.x >= 0:
		pos = Vector2(best) + Vector2(0.5, 0.5)


func _on_farm_changed() -> void:
	_grid_stale = true
