class_name Placement
extends RefCounted
## Putting things on the farm: a new purchase, something carried back out of the barn, or a thing lifted to be
## moved. Holds what is in hand (`state`: item, uid, row, col, the homes that would take it, the home under the
## finger) and turns presses and drags into "where it would go" and, on letting go, into the move itself.
## Fences, hedges, walls and paths are laid as a line: press where it starts, drag along the ground, let go.
## The FarmGrid owns one (`grid.placement`) and draws the ghost from `state`.

const LINE_MAX := 40   # the longest line laid in one drag, in tiles
const RING_MAX := 80   # the most pieces round one ring of fence, hedge, wall or path
const ROW_GAPS: Array[int] = [0, 1, 2]   # the free tiles a row of decorations may leave between its pieces
## How a purchase is laid: one at a time, or by dragging. Line items (fences, hedges, walls, paths) go as a
## straight LINE or a RING round a rectangle; any other decoration as ONE or a ROW of copies.
const LINE := "line"   # not-ui
const RING := "ring"   # not-ui
const ONE := "one"     # not-ui
const ROW := "row"     # not-ui

var grid: FarmGrid
## What is in hand: {"item": id, "uid": -1 (a purchase) or the uid being moved, "stored": barn index, "row", "col",
## "homes": {home uid: fit} (every home of the right kind, ready or not), "home": the home under the finger that
## would take it now or -1, "refused": the home of the right kind under the finger that can't take it yet or -1,
## "turn": the quarter turns it will land with (held here, never on the lifted object, until it lands),
## "shape": LINE/RING/ONE/ROW for a purchase, "gap": a row's gap, "swap": the run piece under the finger that an
## arch would swap in for (-1: none), "swap_turn": the turn it would take there}.
var state := {}
## What the hand remembers between purchases (not saved): the last bought item's turn, so the next of the same
## lands facing the same way, and the shape and gap last chosen, so a second row or ring is laid the same way.
var _kept_item := ""
var _kept_turn := 0
var _kept_ring := false
var _kept_row := false
var _kept_gap := 0

func _init(owner: FarmGrid) -> void:
	grid = owner


## `held`: the finger that started it is still down (holding to lift), so its release puts the thing down.
func start(item_id: String, uid := -1, held := false) -> void:
	state = {"item": item_id, "uid": uid, "row": -1, "col": -1, "turn": 0, "swap": -1}
	if held:
		state["down"] = true
	if uid != -1:
		var o := Game.object_by_uid(uid)
		state["row"] = int(o["row"])
		state["col"] = int(o["col"])
		state["turn"] = GameState.turn_of(o)
	else:
		if item_id == _kept_item and Game.can_rotate({"id": item_id}):
			state["turn"] = _kept_turn
		if not Game.merges.merge_of(item_id).is_empty():
			_stand_at_best(item_id)
		state["shape"] = _first_shape(item_id)
		state["gap"] = _kept_gap
	refresh_homes()
	grid.placing_changed.emit(hint())
	grid.queue_redraw()


## A merged home starts out where the least is in its way, and the view goes there (SiteClearing).
func _stand_at_best(id: String) -> void:
	var best := Game.merges.best_place(id)
	if best == SiteClearing.NOWHERE:
		return
	state["row"] = best.x
	state["col"] = best.y
	var fp := Game.footprint(id)
	var g := grid.corners_of(best.x, best.y, fp.x, fp.y)
	grid.seen_wanted.emit((g[0] + g[2]) / 2.0)


## The next purchase of `o`'s kind starts out facing as `o` does (the bubble's Another).
func hold_like(o: Dictionary) -> void:
	_kept_item = str(o["id"])
	_kept_turn = GameState.turn_of(o)


## The words the placing bar shows before anything is dragged.
func hint() -> String:
	if state.is_empty():
		return ""
	var thing := str(Game.item_data(str(state["item"])).get("name", ""))
	if int(state.get("uid", -1)) == -1 and not Game.merges.merge_of(str(state["item"])).is_empty():
		return tr("MERGE_PLACE_HINT")
	match str(state.get("shape", "")):
		LINE:
			return tr("DRAG_ALONG_THE_GROUND_TO_LAY")
		RING:
			return tr("SHAPE_RING_HINT")
		ROW:
			return tr("SHAPE_ROW_HINT") % thing
	return (tr("DRAG_TO_MOVE_THE_THEN_LET") if int(state.get("uid", -1)) != -1
		else tr("DRAG_TO_PLACE_THE_THEN_LET")) % thing


## How a new purchase of `item` starts out: as the shape last chosen for its sort (a line item, or a
## decoration that can go in a row), else one at a time.
func _first_shape(item: String) -> String:
	if not Game.links.group_of(item).is_empty():
		return RING if _kept_ring else LINE
	if goes_in_rows(item):
		return ROW if _kept_row else ONE
	return ONE


## Whether a purchase of `item` can be laid as a row of copies: a decoration that isn't a piece of a run.
static func goes_in_rows(item: String) -> bool:
	return str(Game.item_data(item).get("kind", "")) == "decor" and Game.links.group_of(item).is_empty()


## The shapes the bar offers for what is in hand, in order ([] when there is no choice: a move, a piece from
## the Barn, a building).
func shapes() -> Array[String]:
	if state.is_empty() or int(state.get("uid", -1)) != -1 or int(state.get("stored", -1)) >= 0:
		return []
	var item := str(state["item"])
	if not Game.links.group_of(item).is_empty():
		return [LINE, RING]
	if goes_in_rows(item):
		return [ONE, ROW]
	return []


## Lays the next purchases as `shape` (one of `shapes()`), and remembers it for the next purchase of its sort.
func set_shape(shape: String) -> void:
	if not shape in shapes() or str(state.get("shape", "")) == shape:
		return
	state["shape"] = shape
	if shape == LINE or shape == RING:
		_kept_ring = shape == RING
	else:
		_kept_row = shape == ROW
	_forget_line()
	_refresh()


## The next gap for a row (0, 1, 2, then 0 again), remembered for the next row.
func next_gap() -> void:
	var at := ROW_GAPS.find(int(state.get("gap", 0)))
	state["gap"] = ROW_GAPS[(at + 1) % ROW_GAPS.size()]
	_kept_gap = int(state["gap"])
	_forget_line()
	_refresh()


## Whether what is in hand can be turned before it lands: something whose turn shows on the farm (a square
## decoration or tree; never a building, a piece of a run, or an animal, which turns itself as it wanders).
func can_turn_in_hand() -> bool:
	if state.is_empty():
		return false
	var item := str(state["item"])
	return Game.can_rotate({"id": item}) and str(Game.item_data(item).get("kind", "")) != "animal"


## A quarter turn of what is in hand. Only the hand turns: a lifted piece keeps its own turn until it lands, so
## letting it go back (a refusal, Cancel) leaves it as it was.
func turn_in_hand() -> bool:
	if not can_turn_in_hand():
		return false
	state["turn"] = (int(state.get("turn", 0)) + 1) % GameState.TURNS
	if int(state.get("swap", -1)) != -1:
		state["swap_turn"] = _swap_turn(Game.object_by_uid(int(state["swap"])))
	Feedback.moment("snap")
	_refresh()
	return true


## Tells the bar and the farm that the hand changed (its words, its buttons, its ghost).
func _refresh() -> void:
	if grid == null:
		return
	grid.placing_changed.emit(hint())
	grid.queue_redraw()


## Drops a line being dragged (a new shape or gap starts afresh at the next press).
func _forget_line() -> void:
	state.erase("anchor")
	state.erase("line")
	state.erase("line_ok")
	state.erase("blockers")


## Why the first piece of a line that won't go down won't (BuildingSystem's own words: whose ground it is, a crop,
## the farm's edge, or the coins), or "" when every piece goes down.
func why_not(line: Array, ok: Array) -> String:
	var item := str(state["item"])
	for i in line.size():
		if i < ok.size() and ok[i]:
			continue
		var t: Vector2i = line[i]
		var spot := Game.buildings.can_place(item, t.x, t.y)
		return spot.text if not spot.ok() else Game.buildings.can_buy(item).text
	return ""


## Whose ground the pieces of a line that won't go down are on: their uids, each once (the overlay rings each
## one's whole plot, so open-looking grass that is a building's shows as its).
func blockers(line: Array, ok: Array) -> Array:
	var out := []
	for i in line.size():
		if i < ok.size() and ok[i]:
			continue
		var t: Vector2i = line[i]
		var uid := Game.buildings.holder_in(str(state["item"]), t.x, t.y)
		if uid != -1 and not out.has(uid):
			out.append(uid)
	return out




## Whether what's in hand is bought piece by piece by dragging: a purchase of something that joins its
## neighbours (a line or a ring), or of a decoration laid as a row.
func _lays_a_line() -> bool:
	if int(state.get("uid", -1)) != -1 or int(state.get("stored", -1)) >= 0:
		return false
	return not Game.links.group_of(str(state.get("item", ""))).is_empty() or str(state.get("shape", "")) == ROW


## Where the pieces of a drag from the press to `tile` go, by the shape in hand: tiles of a line or a ring
## (each tile once, in the order they're walked), or the top-left corners of the copies of a row.
func _line_to(tile: Vector2i) -> Array:
	match str(state.get("shape", LINE)):
		RING:
			return _ring_to(tile)
		ROW:
			return _row_to(tile)
	return _straight_to(tile)


## The tiles from where the press began to `tile`, along whichever way the finger has gone further.
func _straight_to(tile: Vector2i) -> Array:
	var a: Vector2i = state["anchor"]
	var d := tile - a
	var along_rows := absi(d.x) > absi(d.y)
	var steps := mini(maxi(absi(d.x), absi(d.y)), LINE_MAX - 1)
	var out: Array = []
	for k in steps + 1:
		var t := a + (Vector2i(signi(d.x) * k, 0) if along_rows else Vector2i(0, signi(d.y) * k))
		if Game.in_farm(t.x, t.y):
			out.append(t)
	return out


## The border of the rectangle from where the press began to `tile`: walked from the press along the columns,
## down the far side, back along the rows and up again, each tile once. A rectangle one tile thick is a line;
## a big one is cut down (its longer side first) to RING_MAX pieces.
func _ring_to(tile: Vector2i) -> Array:
	var a: Vector2i = state["anchor"]
	var d := tile - a
	var h := absi(d.x) + 1
	var w := absi(d.y) + 1
	if h == 1 or w == 1:
		return _straight_to(tile)
	while 2 * (h + w) - 4 > RING_MAX:
		if h >= w:
			h -= 1
		else:
			w -= 1
	var sr := 1 if d.x >= 0 else -1
	var sc := 1 if d.y >= 0 else -1
	var out: Array = []
	for k in w:   # along the near row
		out.append(Vector2i(a.x, a.y + sc * k))
	for k in range(1, h):   # down the far side
		out.append(Vector2i(a.x + sr * k, a.y + sc * (w - 1)))
	for k in range(w - 2, -1, -1):   # back along the far row
		out.append(Vector2i(a.x + sr * (h - 1), a.y + sc * k))
	for k in range(h - 2, 0, -1):   # up the near side, short of where it began
		out.append(Vector2i(a.x + sr * k, a.y))
	return out.filter(func(t: Vector2i) -> bool: return Game.in_farm(t.x, t.y))


## The copies of a row from the press toward `tile`, along whichever way the finger has gone further: each
## footprint and the gap in hand apart, the first centred where the press began, as a single one would be. Only
## copies that stand wholly on the farm; at most as many as fit in LINE_MAX tiles.
func _row_to(tile: Vector2i) -> Array:
	var a: Vector2i = state["anchor"]
	var fp := Game.footprint(str(state["item"]))
	var gap := int(state.get("gap", 0))
	var d := tile - a
	var along_rows := absi(d.x) > absi(d.y)
	var step := (fp.y if along_rows else fp.x) + gap
	var reach := absi(d.x) if along_rows else absi(d.y)
	var count := mini(reach / step + 1, maxi(1, LINE_MAX / step))
	var first := a - Vector2i(int(fp.y / 2.0), int(fp.x / 2.0))
	var dir := Vector2i(signi(d.x), 0) if along_rows else Vector2i(0, signi(d.y))
	var out: Array = []
	for k in count:
		var t := first + dir * step * k
		if Game.in_farm(t.x, t.y) and Game.in_farm(t.x + fp.y - 1, t.y + fp.x - 1):
			out.append(t)
	return out


## Which tiles of a line will be laid: free and unplanted, and as many as the coins reach.
func _line_ok(line: Array) -> Array:
	var cost := int(Game.item_data(state["item"]).get("cost", 0))
	var afford := Game.coins / cost if cost > 0 else line.size()
	var out: Array = []
	var laid := 0
	for t: Vector2i in line:
		var good := laid < afford and Game.can_place(state["item"], t.x, t.y)
		out.append(good)
		if good:
			laid += 1
	return out


## A press or drag of a line: it follows the finger; letting go lays it.
func _line_input(event: InputEvent, tile: Vector2i, released: bool) -> void:
	if not state.has("anchor") or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed):
		state["anchor"] = tile
	var line := _line_to(tile)
	var ok := _line_ok(line)
	if line != state.get("line", []) or ok != state.get("line_ok", []):
		state["line"] = line
		state["line_ok"] = ok
		state["blockers"] = blockers(line, ok)
		var laid := ok.count(true)
		var cost := int(Game.item_data(state["item"]).get("cost", 0))
		var what := str(Game.item_data(state["item"])["name"])
		# (nothing of it would go down: the bar says why, as the finger moves, not only once it lets go)
		grid.placing_changed.emit(why_not(line, ok) if laid == 0 and not line.is_empty()
			else tr("LAY_PIECES_FOR_COINS") % [laid, what, laid * cost])
		grid.queue_redraw()
	state["row"] = tile.x
	state["col"] = tile.y
	if released:
		_lay(line, ok)


## Buys and places the pieces of a line, in order, stopping if the coins run out.
func _lay(line: Array, ok: Array) -> void:
	var item := str(state["item"])
	var cost := int(Game.item_data(item).get("cost", 0))
	var turn := int(state.get("turn", 0))
	var row := str(state.get("shape", "")) == ROW
	var laid := 0
	var last := Vector2i(-1, -1)
	for i in line.size():
		if not ok[i]:
			continue
		var t: Vector2i = line[i]
		if not Game.buy_and_place(item, t.x, t.y, turn):
			break
		laid += 1
		last = t
	var reason := why_not(line, ok)
	_forget_line()
	if laid == 0:
		Feedback.moment("error")
		if grid != null:
			grid.info.emit(reason if reason != "" else tr("IT_DOESN_T_FIT_THERE_TRY"))
		return
	_kept_item = item
	_kept_turn = turn
	# A purchase stays in hand for more, as one bought by the tap does (keeps_placing: a decoration, coins for one
	# more), whether laid one at a time, in a row, a line or a ring; each is paid as it lands (owner, 16 Dec).
	var keep := keeps_placing(item)
	if not keep:
		cancel()
	if grid == null:
		return
	if not grid.pieces.three_d:
		Feedback.moment("place")
	var fp := Game.footprint(item)
	grid.float_words(grid.corners_of(last.x, last.y, fp.x, fp.y)[2], "-%d" % (laid * cost), "cost")
	if laid < line.size():
		grid.info.emit(tr("LAID_OF_THE_REST_WERE_BLOCKED") % [laid, line.size()])
	if keep:
		grid.placing_changed.emit((tr("PLACE_ANOTHER") if row else tr("LAY_ANOTHER")) % Game.name_of(item))
		grid.queue_redraw()


## Where the thing being placed comes from, as HousingSystem expects it.
func _source() -> Dictionary:
	if int(state.get("uid", -1)) != -1:
		return {"uid": int(state["uid"])}
	if int(state.get("stored", -1)) >= 0:
		return {"stored": int(state["stored"])}
	return {"buy": true}


## The homes that take what's being placed, with how each fits: worked out when state starts and when
## the farm changes, so drawing them every frame costs nothing.
func refresh_homes() -> void:
	if state.is_empty():
		return
	var fits := {}
	for pair in Game.homes.homes_for(state["item"], _source()):
		fits[int(pair[0]["uid"])] = pair[1]
	state["homes"] = fits
	if not fits.has(int(state.get("home", -1))):
		state["home"] = -1
	if not fits.has(int(state.get("refused", -1))):
		state["refused"] = -1


## Under the finger, a home that takes what's being placed? Remembers it and says what a drop would do.
func _hover_home(tile: Vector2i) -> void:
	var home := -1     # a home that takes it now: lit, and a drop goes in
	var refused := -1  # a home of the right kind that can't yet (unbuilt, broken, full): not lit, a drop goes back
	var homes: Dictionary = state.get("homes", {})
	if tile.x >= 0 and tile.x < Game.farm_size and tile.y >= 0 and tile.y < Game.farm_size:
		var b := Game.object_at(Game.index_of(tile.x, tile.y))
		if not b.is_empty() and homes.has(int(b["uid"])):
			if homes[int(b["uid"])] == HousingSystem.Fit.FITS:
				home = int(b["uid"])
			else:
				refused = int(b["uid"])
	if home == int(state.get("home", -1)) and refused == int(state.get("refused", -1)):
		return
	state["home"] = home
	state["refused"] = refused
	var thing := str(Game.item_data(state["item"])["name"])
	if refused != -1:
		var rb := Game.object_by_uid(refused)
		grid.placing_changed.emit(Game.buildings.can_move_in(rb, state["item"], _source()).text)
	elif home == -1:
		grid.placing_changed.emit((tr("DRAG_TO_MOVE_THE_THEN_LET") if int(state["uid"]) != -1
			else tr("DRAG_TO_PLACE_THE_THEN_LET")) % thing)
	else:
		grid.placing_changed.emit(tr("DROP_TO_MOVE_INTO") % [thing, Game.item_data(Game.object_by_uid(home)["id"])["name"]])


## Placing something taken back out of the barn (free; it keeps its timers reset).
func start_stored(index: int) -> void:
	var o: Dictionary = Game.storage.stored[index]
	state = {"item": o["id"], "uid": -1, "stored": index, "row": -1, "col": -1, "turn": GameState.turn_of(o),
		"swap": -1}
	refresh_homes()
	grid.placing_changed.emit(hint())
	grid.queue_redraw()




func cancel() -> void:
	var from_storage := int(state.get("stored", -1)) >= 0
	state = {}
	if from_storage:   # (a thing placed from the inbox past a full Barn goes back to the inbox: SocialSystem.claim)
		if Game.storage.spill_over() > 0:
			Game.inventory_changed.emit()
	if grid != null:
		grid.placing_changed.emit("")
		grid.queue_redraw()




## Press or drag shows where the object will go; letting go places it if it fits.
func input(event: InputEvent) -> void:
	var pos := Vector2.ZERO
	var released := false
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.index != 0:
			return
		pos = t.position
		released = not t.pressed
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index != 0:
			return
		pos = d.position
	else:
		return
	# A finger lifted that went down before the hand filled is the tap that filled it (the inbox's Place, the
	# Market's Buy: its release reaches the farm too) and drops nothing: the chicken went straight back, 28 Nov.
	if event is InputEventScreenTouch and not released:
		state["down"] = true
	elif not state.get("down", false):
		return
	if not grid.on_farm_area(pos):
		return
	var fp := Game.footprint(state["item"])
	var tile := grid.tile_at_screen(pos)
	if _lays_a_line():
		_line_input(event, tile, released)
		return
	# Centre the footprint under the finger.
	var was_row: int = state.get("row", -1)
	var was_col: int = state.get("col", -1)
	state["row"] = tile.x - int(fp.y / 2.0)
	state["col"] = tile.y - int(fp.x / 2.0)
	_hover_home(tile)
	if state["row"] != was_row or state["col"] != was_col:
		_hover_swap()
		grid.queue_redraw()  # only when it moved to another tile, not on every touch event
	if not released:
		return
	if int(state.get("refused", -1)) != -1:
		_refuse(Game.buildings.can_move_in(Game.object_by_uid(int(state["refused"])), state["item"], _source()).text)
		return
	if int(state.get("home", -1)) != -1:
		# Dropped on a home that takes it: in it goes.
		var home := Game.object_by_uid(int(state["home"]))
		var source := _source()
		if Game.homes.put_in_home(int(state["home"]), state["item"], source):
			Feedback.moment("place")
			if source.has("buy"):
				var hfp := Game.footprint(home["id"])
				grid.float_words(grid.corners_of(int(home["row"]), int(home["col"]), hfp.x, hfp.y)[2],
					"-%d" % int(Game.buildings.price_of(state["item"]).get("coins", 0)), "cost")
			cancel()
		else:
			_refuse("")
		return
	var row := int(state["row"])
	var col := int(state["col"])
	var uid := int(state["uid"])
	var from_storage := int(state.get("stored", -1))
	var turn := int(state.get("turn", 0))
	if int(state.get("swap", -1)) != -1:
		_drop_swapping(row, col)
		return
	var merges := uid == -1 and from_storage < 0 and not Game.merges.merge_of(str(state["item"])).is_empty()
	var spot := Game.buildings.can_drop(state["item"], row, col, uid if from_storage < 0 else -1)
	if not spot.ok():
		# Why it doesn't fit, and (for something lifted or stored) that it went back.
		_refuse(spot.text + ("" if not _has_origin() else " " + tr("SO_IT_WENT_BACK")))
		return
	if merges:   # (asked first, in a box: it stays in hand till then)
		grid.merge_asked.emit(str(state["item"]), row, col)
		return
	var ok: bool
	if from_storage >= 0:
		ok = Game.edits.take_out(from_storage, row, col, turn)
	elif uid != -1:
		ok = Game.edits.move(uid, row, col, turn)
	else:
		ok = Game.buy_and_place(state["item"], row, col, turn)
		if ok:
			_kept_item = str(state["item"])
			_kept_turn = turn
	if ok:
		# Something new drops onto the 3D farm, and thuds when it lands (Farm3D); a move settles at once.
		if uid != -1 or not grid.pieces.three_d:
			Feedback.moment("place")
		if uid == -1 and from_storage < 0:
			grid.float_words(
				grid.corners_of(row, col, fp.x, fp.y)[2],
				"-%d" % int(Game.item_data(state["item"])["cost"]),
				"cost"
			)
		if uid == -1 and from_storage < 0 and keeps_placing(str(state["item"])):
			# Another stays in hand (owner's pick, 2 Dec, FarmVille's way: hay bales, flowers, lamps one after
			# another); each is paid as it lands, and Done or a tap on the bar's cancel puts it away.
			grid.placing_changed.emit(tr("PLACE_ANOTHER") % Game.name_of(str(state["item"])))
			grid.queue_redraw()
		else:
			cancel()
	else:
		_refuse("")


## Under the finger, a piece of a run that what's in hand (an arch) would swap in for? Remembers it, the turn
## the arch would take there, and says so on the bar; a plain fit, or no arch, clears it.
func _hover_swap() -> void:
	var was := int(state.get("swap", -1))
	var swap := -1
	var row := int(state["row"])
	var col := int(state["col"])
	var item := str(state["item"])
	if int(state.get("home", -1)) == -1 and Linking.is_met(str(Game.item_data(item).get("shape", ""))) \
			and not Game.can_place(item, row, col, int(state["uid"])):
		var there := Game.object_at(Game.index_of(row, col)) if Game.in_farm(row, col) else {}
		if not there.is_empty() and Game.buildings.can_swap_in(item, row, col, _source()).ok():
			swap = int(there["uid"])
	state["swap"] = swap
	if swap != -1:
		var piece := Game.object_by_uid(swap)
		state["swap_turn"] = _swap_turn(piece)
		if swap != was:
			grid.placing_changed.emit(tr("SWAP_IN") % Game.name_of(str(piece["id"])))
	elif was != -1:
		grid.placing_changed.emit(hint())


## The turn an arch takes when it swaps in for run piece `piece`: its posts where the run comes in (a run
## going north-south meets an arch that is not turned across; east-west, one that is), facing as near the hand's
## turn as that allows. A piece that runs both ways, or neither, takes the hand's turn.
func _swap_turn(piece: Dictionary) -> int:
	var hand := int(state.get("turn", 0))
	var mask := Game.links.mask(piece)
	var north_south := mask & (LinkShape.N | LinkShape.S) != 0
	var east_west := mask & (LinkShape.E | LinkShape.W) != 0
	if north_south == east_west:
		return hand
	var across := east_west
	if (hand % 2 == 1) == across:
		return hand
	return (hand + 1) % GameState.TURNS


## Lets go of an arch over a piece of a run: the piece goes to the Barn and the arch stands there, facing
## along the run. All or nothing (Game.swap_in).
func _drop_swapping(row: int, col: int) -> void:
	var piece := Game.object_by_uid(int(state["swap"]))
	var bought := int(state["uid"]) == -1 and int(state.get("stored", -1)) < 0
	if piece.is_empty() or not Game.swap_in(str(state["item"]), row, col, int(state.get("swap_turn", 0)),
			_source()):
		_refuse("" if piece.is_empty() else Game.buildings.can_swap_in(str(state["item"]), row, col, _source()).text)
		return
	Feedback.moment("place")
	grid.info.emit(tr("SWAPPED_IN") % [Game.name_of(str(state["item"])), Game.name_of(str(piece["id"]))])
	if bought:
		_kept_item = str(state["item"])
		_kept_turn = int(state.get("turn", 0))
		var fp := Game.footprint(str(state["item"]))
		grid.float_words(grid.corners_of(row, col, fp.x, fp.y)[2],
			"-%d" % int(Game.buildings.price_of(str(state["item"])).get("coins", 0)), "cost")
		if keeps_placing(str(state["item"])):
			state["swap"] = -1
			grid.placing_changed.emit(tr("PLACE_ANOTHER") % Game.name_of(str(state["item"])))
			grid.queue_redraw()
			return
	cancel()


## Whether a bought `item` stays in hand after it lands: a decoration that can still be bought (coins, limits).
static func keeps_placing(item: String) -> bool:
	return str(Game.item_data(item).get("kind", "")) == "decor" and Game.buildings.can_buy(item).ok()


## Something lifted off the farm, or taken out of the Barn, has somewhere to go back to; a purchase doesn't (it
## stays in hand to try again, or is cancelled).
func _has_origin() -> bool:
	return int(state.get("uid", -1)) != -1 or int(state.get("stored", -1)) >= 0


## A drop that can't happen. What was lifted goes back where it came from (it never left: the hand is just
## emptied); a purchase stays in hand. `message` says why (a refusal may already have said it).
func _refuse(message: String) -> void:
	Feedback.moment("error")
	if message != "":
		grid.info.emit(message)
	if _has_origin():
		cancel()
