class_name BarnStorage
extends GameSystem
## The barn: repairing it, and storing objects away.
## Part of the game state: reached as `Game.storage`; shared state is on `game`.

const BARN := "barn"     # not-ui (welcome: where a new thing went)
const INBOX := "inbox"   # not-ui

## On a stored thing: it was put by whole (`put_by`), with its time standing still, and takes none of the Barn's space.
const WHOLE := "whole"   # not-ui
## How many of each kind the showcase farm's Barn holds.
const SHOWCASE_PER_KIND := 3
var stored: Array = []             # objects put away in the barn (no row or col)


func _init(owner: GameState) -> void:
	super(owner)


func reset() -> void:
	stored = []


func save_to(data: Dictionary) -> void:
	data["stored"] = stored


func load_from(data: Dictionary) -> void:
	stored = []
	for o in data.get("stored", []):
		if game.items.has(o.get("id", "")):
			o["uid"] = int(o["uid"])
			o["t"] = int(o.get("t", 0))
			stored.append(o)


func barn() -> Dictionary:
	for o in game.objects:
		if is_barn(o):
			return o
	return {}


## Whether `o` is the Barn: by its catalog class (a BarnDef), never by its id.
func is_barn(o: Dictionary) -> bool:
	return not o.is_empty() and game.catalog.get_def(str(o["id"])) is BarnDef


func barn_repaired() -> bool:
	var b := barn()
	return not b.is_empty() and not b.get("broken", false)


func repair_needs() -> Dictionary:
	return game.item_data("barn").get("repair_parts", {})


func can_repair_barn() -> bool:
	var b := barn()
	if b.is_empty() or not b.get("broken", false):
		return false
	var need := repair_needs()
	for p in need:
		if int(game.parts.get(p, 0)) < int(need[p]):
			return false
	return true


func repair_barn() -> bool:
	if not can_repair_barn():
		return false
	var need := repair_needs()
	for p in need:
		game.parts[p] = int(game.parts[p]) - int(need[p])
	var b := barn()
	b.erase("broken")
	var it := game.item_data("barn")
	game.add_coins(int(it.get("repair_coins", 0)))
	game.add_xp(int(it.get("repair_xp", 0)))
	game.tell({"big": true, "picture": "barn", "title": tr("MOMENT_FIXED") % game.name_of("barn"),
		"words": tr("THE_BARN_IS_FIXED_USE_THE"),
		"gains": {"coins": int(it.get("repair_coins", 0)), "xp": int(it.get("repair_xp", 0))}})
	game.record("repair", "barn")
	game.inventory_changed.emit()
	game.objects_updated(int(b["uid"]))
	return true


func barn_capacity() -> int:
	var b := barn()
	if b.is_empty():
		return game.building_def("barn").capacity(1)
	return floori(game.capacity(b) * game.wear.room_factor(b))   # (worn: less room, docs/WEAR.md)


## Trees, animals and scenery can be stored; shelters, the barn and strays can't.
func storable_kind(obj: Dictionary) -> bool:
	if obj.is_empty() or obj.get("stray", false):
		return false
	var k := game.kind_of(obj)
	return k == "tree" or k == "animal" or k == "decor"


## The showcase: the Barn, the farm's hero, holding a few of each kind it keeps, half its space taken.
func showcase() -> void:
	var per_kind := {}
	for id: String in game.item_order:
		if held() >= barn_capacity() / 2:
			return
		var kind := game.kind_of({"id": id})
		if Release.has(id) and storable_kind({"id": id}) and int(per_kind.get(kind, 0)) < SHOWCASE_PER_KIND:
			receive(id)
			per_kind[kind] = int(per_kind.get(kind, 0)) + 1


## `quiet`: says nothing (a swap says what happened as one thing: Game.swap_in). The caller that needs the Barn
## and not the gift box checks `has_room` first.
func store_object(uid: int, quiet := false) -> bool:
	var o := game.object_by_uid(uid)
	var verdict := game.buildings.can_store(o)
	if not verdict.ok():
		game.message.emit(verdict.text)
		return false
	game.remove_object(o)
	o.erase("row")
	o.erase("col")
	if has_room():
		stored.append(o)
		if not quiet:
			game.message.emit(tr("STORED_IN_THE_BARN") % game.item_data(o["id"])["name"])
	else:   # (the Barn full: it waits in the inbox, FarmVille's Gift Box, as it was)
		_send_on(o)
		if not quiet:
			game.message.emit(tr("SENT_TO_THE_GIFT_BOX") % game.item_data(o["id"])["name"])
	game.inventory_changed.emit()
	game.objects_updated(int(o["uid"]))   # (only it went: only it and its neighbours are looked at)
	return true


## Where a new thing arrives (a baby born, a prize won, a breed traded for): the Barn while it is repaired and its
## own space has room, else the inbox (FarmVille's Gift Box, from the farm), never dropped on the farm or into a
## home. `keep`: its own fields, kept on the way (a young one's "becomes"). Returns where it went: BARN or INBOX.
func welcome(item_id: String, keep := {}) -> String:
	if barn_repaired() and receive(item_id, keep):
		return BARN
	game.social.deliver({"what": InboxItem.ITEM, "id": item_id, "n": 1, "keep": keep})
	return INBOX


## Sends a thing on to the inbox with its own fields (what isn't its place or its uid).
func _send_on(o: Dictionary) -> void:
	var keep := o.duplicate(true)
	for f in ["uid", "id", "t", "row", "col"]:
		keep.erase(f)
	game.social.deliver({"what": InboxItem.ITEM, "id": str(o["id"]), "n": 1, "keep": keep})


## After a load: what an older save kept past the Barn's space (it once had an overflow of its own) goes to the
## inbox, the one Gift Box, newest first out. Returns how many moved.
func spill_over() -> int:
	var moved := 0
	for k in range(stored.size() - 1, -1, -1):
		if held() <= barn_capacity():
			break
		if not stored[k].has(WHOLE):
			_send_on(stored.pop_at(k))
			moved += 1
	return moved


## The message for `item_id` arriving at `went` (welcome): "A calf was born! It's in the Barn." with `key` the
## news ("A_WAS_BORN") and the place after it.
func welcome_words(key: String, item_id: String, went: String) -> String:
	return tr(key) % str(game.item_data(item_id)["name"]) + " " + tr("ARRIVED_IN_BARN" if went == BARN
		else "ARRIVED_IN_INBOX")


## How many things lie in the Barn's own space: all but those put by whole.
func held() -> int:
	var n := stored.size()
	for o: Dictionary in stored:
		if o.has(WHOLE):
			n -= 1
	return n


## Puts thing `uid` away as it is, a building with everyone in it (SiteClearing): what waits in it is collected first,
## then its time stands still until it comes out again. It takes none of the Barn's space, so there is always room.
## Returns the coins that collecting gave.
func put_by(uid: int) -> int:
	var o := game.object_by_uid(uid)
	if o.is_empty():
		return 0
	var coins := int(game.collect(uid).get("coins", 0)) if game.is_ready(o) else 0
	var worn := game.wear.lift(uid)
	if not worn.is_empty():
		o["worn"] = worn
	game.remove_object(o)
	o.erase("row")
	o.erase("col")
	o[WHOLE] = true
	_shift(o, game.now())   # (its moments, counted from now while it lies there)
	stored.append(o)
	game.inventory_changed.emit()
	game.objects_updated(uid)
	return coins


## Takes the thing put by whole as `uid` out of the Barn for good, its time running again ({} when it is not there): it
## goes into another (MergeSystem.hatch), so its own wear is over.
func take_whole(uid: int) -> Dictionary:
	var at := index_of_uid(uid)
	if at < 0 or not stored[at].has(WHOLE):
		return {}
	var o: Dictionary = stored[at]
	stored.remove_at(at)
	o.erase("worn")
	_wake(o)
	game.inventory_changed.emit()
	return o


func _wake(o: Dictionary) -> void:
	o.erase(WHOLE)
	_shift(o, -game.now())
	if o.has("worn"):
		game.wear.lay(int(o["uid"]), o["worn"])
		o.erase("worn")


func _shift(o: Dictionary, seconds: int) -> void:
	game.persistence.shift_thing(o, seconds)
	for system in game.systems:
		system.shift_thing(o, seconds)


## Whether `n` more things fit in the Barn's own space (past it, things wait in the inbox).
func has_room(n := 1) -> bool:
	return held() + n <= barn_capacity()


## Takes in a new `item_id` straight to the Barn (a grown baby, a gift), with its own fields `keep`. Returns false
## when the Barn is full. `to_hand`: it is taken out at once to be placed, so it may go one past the space (the
## hand slot; given back by `spill_over` if the hand is emptied).
func receive(item_id: String, keep := {}, to_hand := false) -> bool:
	if not has_room(0 if to_hand else 1):
		return false
	var o := keep.duplicate(true)
	o.merge({"uid": game.next_uid, "id": item_id, "t": game.now()}, true)
	stored.append(o)
	game.next_uid += 1
	game.inventory_changed.emit()
	return true


## Takes one stored thing out of the Barn to go straight into a home (it must be the item expected).
func take_out(index: int, item_id: String) -> bool:
	if index < 0 or index >= stored.size() or stored[index]["id"] != item_id:
		return false
	stored.remove_at(index)
	return true


## Undoes a take-out (DecorEdits): thing `uid` leaves the farm and lies in the Barn again as `kept` (how it lay
## there before it came out: its clock, a gift's ready harvest, a bunch's), saying nothing.
func put_back(uid: int, kept: Dictionary) -> void:
	var o := game.object_by_uid(uid)
	if o.is_empty():
		return
	game.remove_object(o)
	stored.append(kept.duplicate(true))
	game.inventory_changed.emit()
	game.objects_updated(uid)


## Where the stored thing with `uid` is in `stored` (-1: not there).
func index_of_uid(uid: int) -> int:
	for i in stored.size():
		if int((stored[i] as Dictionary).get("uid", -1)) == uid:
			return i
	return -1


## `turn`: the quarter turns it lands with (-1 keeps its own). `putting_back`: undoing a swap that couldn't
## finish, so not a take-out the player made (nothing is recorded).
func place_from_storage(index: int, row: int, col: int, turn := -1, putting_back := false) -> bool:
	if index < 0 or index >= stored.size():
		return false
	var o: Dictionary = stored[index]
	if not game.can_place(o["id"], row, col):
		return false
	stored.remove_at(index)
	o["row"] = row
	o["col"] = col
	game.set_turn(o, turn)
	if o.has(WHOLE):
		_wake(o)
	elif not putting_back:
		o["t"] = game.now() # production restarts when it comes back out
	if o.get("ready", false):   # (a goal's gift that comes ready: its first harvest at once)
		o.erase("ready")
		o.merge(game.ready_now(str(o["id"])), true)
	if o.get("bunch", false) and not o.has("expires"):
		o["expires"] = game.now() + Balance.i("barn.bunch_days") * 86400
	game.grass_over(o["id"], row, col)
	game.add_object(o)
	game.inventory_changed.emit()
	game.objects_updated(int(o["uid"]))   # (only it came out)
	if not putting_back:
		game.record("take_out", str(o["id"]))
	if game.kind_of(o) == "vehicle":   # (a vehicle given, not bought: the rebuilt Tractor, fuel and all)
		game.vehicles.on_vehicle_bought()
	return true
