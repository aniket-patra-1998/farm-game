class_name DecorEdits
extends GameSystem
## Undo for rearranging the farm (the decorating design, S4; project doc claude/decorating-systems-design.md).
## Only free edits are taken back: a move, a turn, a piece put in the Barn, a piece taken out of it. Each is free
## and could be done again by hand, so taking one back gives nothing that could not be had anyway. Buying and
## selling are never taken back: a purchase or a sale anywhere (Game.did "buy"/"sell") is a wall in the journal,
## and Undo stops at it, so no quest, ribbon or pass point can be had by buying and undoing.
## Free edits go through here (move, turn, store, take_out); a group (begin_group/end_group) is one step. The
## journal is never saved: a load, a new farm, another farm opened, or the farm grown empties it.

signal changed   ## the journal changed (the Undo button shows or hides)

const STEPS := 20        # the most steps kept to take back
const WALL := "wall"     # not-ui (a purchase or a sale: nothing before it is taken back)
const MOVE := "move"     # not-ui
const TURN := "turn"     # not-ui
const STORE := "store"   # not-ui
const TAKE_OUT := "take_out"   # not-ui
const GROUP := "group"   # not-ui

var journal: Array = []   # steps, oldest first: {kind, uid, ...what puts it back} or {kind: GROUP, steps: [...]}
var _group: Array = []
var _grouping := 0
var _undoing := false
var _wall_waits := false   # a purchase or a sale came in the middle of a group: the group ends as a wall


func _init(owner: GameState) -> void:
	super(owner)
	game.did.connect(func(verb: String, _subject: String, _n: int) -> void:
		if verb == "buy" or verb == "sell":
			_wall())
	game.farm_opened.connect(clear)
	game.farm_expanded.connect(func(_size: int) -> void: clear())


func reset() -> void:
	clear()


func load_from(_data: Dictionary) -> void:
	clear()


func clear() -> void:
	journal.clear()
	_group.clear()
	_grouping = 0
	changed.emit()


## Whether Undo has a step to take back (the last step is not a purchase or a sale).
func can_undo() -> bool:
	return not journal.is_empty() and str((journal[-1] as Dictionary)["kind"]) != WALL


# ---------------------------------------------------------------- the free edits


## Moves `uid` to (row, col), turned to `turn` (-1 keeps its turn) as it lands: Game.move_object, remembered.
func move(uid: int, row: int, col: int, turn := -1) -> bool:
	var o := game.object_by_uid(uid)
	if o.is_empty():
		return false
	var before := {"kind": MOVE, "uid": uid, "row": int(o["row"]), "col": int(o["col"]), "turn": GameState.turn_of(o)}
	if not game.move_object(uid, row, col, turn):
		return false
	_push(before)
	return true


## A quarter turn of `uid` where it stands: Game.rotate_object, remembered.
func turn(uid: int) -> bool:
	var o := game.object_by_uid(uid)
	var before := {"kind": TURN, "uid": uid, "turn": GameState.turn_of(o)}
	if o.is_empty() or not game.rotate_object(uid):
		return false
	_push(before)
	return true


## Puts `uid` in the Barn: BarnStorage.store_object, remembered (unless it went on to the gift box, a full
## Barn's: that is not a place a piece is put back from by Undo).
func store(uid: int) -> bool:
	var o := game.object_by_uid(uid)
	if o.is_empty():
		return false
	var before := {"kind": STORE, "uid": uid, "row": int(o["row"]), "col": int(o["col"]), "turn": GameState.turn_of(o)}
	if not game.storage.store_object(uid):
		return false
	if game.storage.index_of_uid(uid) >= 0:
		_push(before)
	return true


## Takes the Barn's piece `index` out to (row, col), turned to `turn` (-1 keeps its own): remembered.
func take_out(index: int, row: int, col: int, turn := -1) -> bool:
	if index < 0 or index >= game.storage.stored.size():
		return false
	var kept: Dictionary = (game.storage.stored[index] as Dictionary).duplicate(true)   # (as it lay in the Barn:
	var uid := int(kept.get("uid", -1))   # coming out restarts its clock, uses a gift's ready harvest, starts a bunch's)
	if not game.storage.place_from_storage(index, row, col, turn):
		return false
	if uid >= 0:
		_push({"kind": TAKE_OUT, "uid": uid, "kept": kept})
	return true


## Several edits as one step (a group moved together, a layout laid out): undone together, last first, each that
## still can be (a group's pieces may make room for each other as they go back).
func begin_group() -> void:
	_grouping += 1


func end_group() -> void:
	_grouping = maxi(0, _grouping - 1)
	if _grouping == 0 and _wall_waits:   # (a purchase or a sale in it: none of it, nor before it, comes back)
		_wall_waits = false
		_group.clear()
		_wall()
		return
	if _grouping == 0 and not _group.is_empty():
		var steps := _group.duplicate()
		_group.clear()
		_push({"kind": GROUP, "steps": steps})


# ---------------------------------------------------------------- taking back


## Takes back the last step. What it says: done, or why it can't be (the place is taken now, the Barn is full);
## a step that can't be taken back is let go of, so the one before it is next.
func undo() -> BuildingSystem.Verdict:
	if not can_undo():
		return BuildingSystem.Verdict.new(BuildingSystem.Why.UNKNOWN)
	var step: Dictionary = journal.pop_back()
	var verdict := _check(step)
	if verdict.ok():
		_undoing = true
		_back(step)
		_undoing = false
	changed.emit()
	return verdict


## Whether `step` can be taken back now, as the game's own rules say.
func _check(step: Dictionary) -> BuildingSystem.Verdict:
	var yes := BuildingSystem.Verdict.new(BuildingSystem.Why.OK)
	match str(step["kind"]):
		GROUP:   # (each step that still can: a group's moves may make room for each other as they go back)
			for s: Dictionary in step["steps"]:
				var v := _check(s)
				if not v.ok() and str(s["kind"]) != MOVE:   # (a group's moves may make room for each other)
					return v
			return yes
		MOVE:
			var o := game.object_by_uid(int(step["uid"]))
			if o.is_empty():
				return BuildingSystem.Verdict.new(BuildingSystem.Why.UNKNOWN, tr("CANT_UNDO_GONE"))
			return game.buildings.can_place(str(o["id"]), int(step["row"]), int(step["col"]), int(step["uid"]))
		TURN:
			if game.object_by_uid(int(step["uid"])).is_empty():
				return BuildingSystem.Verdict.new(BuildingSystem.Why.UNKNOWN, tr("CANT_UNDO_GONE"))
			return yes
		STORE:
			var at := game.storage.index_of_uid(int(step["uid"]))
			if at < 0:
				return BuildingSystem.Verdict.new(BuildingSystem.Why.UNKNOWN, tr("CANT_UNDO_GONE"))
			var id := str((game.storage.stored[at] as Dictionary)["id"])
			return game.buildings.can_place(id, int(step["row"]), int(step["col"]))
		TAKE_OUT:
			var o := game.object_by_uid(int(step["uid"]))
			if o.is_empty():
				return BuildingSystem.Verdict.new(BuildingSystem.Why.UNKNOWN, tr("CANT_UNDO_GONE"))
			if not game.storage.has_room():
				return BuildingSystem.Verdict.new(BuildingSystem.Why.FULL, tr("CANT_UNDO_BARN_FULL"))
			return game.buildings.can_store(o)
	return BuildingSystem.Verdict.new(BuildingSystem.Why.UNKNOWN)


## Puts things back as `step` found them (already checked).
func _back(step: Dictionary) -> void:
	match str(step["kind"]):
		GROUP:
			var steps: Array = step["steps"]
			for k in range(steps.size() - 1, -1, -1):
				if _check(steps[k]).ok():
					_back(steps[k])
		MOVE:
			game.move_object(int(step["uid"]), int(step["row"]), int(step["col"]), int(step["turn"]))
		TURN:
			var o := game.object_by_uid(int(step["uid"]))
			game.set_turn(o, int(step["turn"]))
			game.objects_updated(int(step["uid"]))
		STORE:   # (out again as it was: no take-out counted, its timers as they were)
			game.storage.place_from_storage(game.storage.index_of_uid(int(step["uid"])), int(step["row"]),
				int(step["col"]), int(step["turn"]), true)
		TAKE_OUT:   # (back in the Barn exactly as it lay there)
			game.storage.put_back(int(step["uid"]), step["kept"])


func _push(step: Dictionary) -> void:
	if _undoing:
		return
	if _grouping > 0:
		_group.append(step)
		return
	journal.append(step)
	while journal.size() > STEPS:
		journal.pop_front()
	changed.emit()


## Something Undo does not take back but that changes what stands where (an arch swapped into a run, a thing
## dropped into a home): nothing before it is taken back either, so Undo never steps past what the player saw.
func wall() -> void:
	_wall()


## A purchase or a sale: nothing before it is taken back (only the last wall is kept: one is enough).
func _wall() -> void:
	if _undoing:
		return
	if _grouping > 0:
		_wall_waits = true
		return
	journal.clear()
	journal.append({"kind": WALL})
	changed.emit()
