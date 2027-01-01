class_name PoultryMoments
extends HomeEvents
## The Poultry Farm's moments (owner, 1 Jan 2027: the duck parade and the chicks' walk move here from the two homes,
## over the bridges): now and then a hen takes her chicks over the yard's bridge and back, or a duck her ducklings
## over the other. The grown one is on a round of her own anyway (PoultryLife); the young come out behind her as it
## begins and go as it ends. Chance, pop-in and the line itself are HomeEvents'; the row is data/home_events.json
## `poultry_farm`.

var _walk := {}        # the round they are on (PoultryLife)
var _laps := 0         # ..and the one it was when they came


static func of(yard: BuildingFill, id: String) -> HomeEvents:
	var row: Dictionary = rows().get(id, {})
	if row.is_empty():
		return null
	var e := PoultryMoments.new()
	e._yard = yard
	e._row = row
	e._rng.seed = hash(id) + yard.uid
	e._ask_in = e._between()
	return e


## Starts `moment` now ("" for one picked by their weights), if its leader is at the start of her round.
func start(moment := "") -> bool:
	if _moment != "" or _playing >= MOST_AT_ONCE or _closed():
		return false
	var m := moment if moment != "" else _pick()
	var line: Dictionary = _row["lines"][m]
	_walk = _yard.birds().leader(str(line["family"]))
	if _walk.is_empty():
		return false
	_mother = _walk["a"]
	_laps = _walk["laps"]
	_line_up(line)
	_moment = m
	_playing += 1
	return true


## The round is over once she is back where it began.
func _run_own(_delta: float) -> void:
	if _closed() or not is_instance_valid(_mother) or _walk["home"] \
			or (int(_walk["laps"]) > _laps and PoultryLife.is_at_start(_walk)):
		finish()


func finish(softly := true) -> void:
	if _moment == "":
		return
	for c in _young:
		_leave(c, softly)
	_young.clear()
	_mother = null
	_walk = {}
	_moment = ""
	_playing = maxi(_playing - 1, 0)
