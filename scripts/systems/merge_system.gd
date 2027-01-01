class_name MergeSystem
extends GameSystem
## Two (or more) full homes merged into one new one: a full Super Chicken Coop and a full Huge Duck Pond become the
## Poultry Farm (data/merges.json; the owner, 31 Dec 2026 and 1 Jan 2027). Reached as `Game.merges`. The new home is
## placed first, as an egg: it stands on the farm unfinished, with `construction` {merge, homes (the uids it is made
## from), paid, until, total, ads}. It warms on a timer of its own (the builder is free), while the homes work on as
## they were: fed, collected, repaired, moved, but not sold. When its time is up it waits for a tap; hatching takes in
## everyone who lives in the homes, and the homes are gone. Until then it can be called off for its whole price. On a
## farm with no room what is in its way goes to the Barn whole (SiteClearing), its own homes too: they come out of
## there at the hatching. It counts as one of each home it is made from (`is_a`), so every rule that asks for a coop
## finds one. Our own touch: FarmVille had no merging. Behind the release switch `merge_homes`.

const DATA := "res://data/merges.json"
const FEATURE := "merge_homes"   # not-ui
## What an object is, not what lives or happens in it: a home's other fields go with it into the new one.
const OWN := ["uid", "id", "row", "col", "t", "level", "inside", "turn", "flip", "construction", "upgrade"]   # not-ui
const NONE: Array[String] = []

var data := {}
var stays: Array = []    # buildings that are never moved out of one's way (by their `special`)
var site: SiteClearing   # room made for one on a full farm
var _stand_in := {}   # a home's id -> the merged homes that count as it


func _init(owner: GameState) -> void:
	super(owner)
	site = SiteClearing.new(owner)


func load_data() -> void:
	var file := DataFile.read(DATA)
	data = file.get("merges", {})
	stays = file.get("stays", [])
	_stand_in = {}
	for id: String in data:
		for home: String in merge_of(id):
			if not _stand_in.has(home):
				_stand_in[home] = [] as Array[String]
			(_stand_in[home] as Array[String]).append(id)


func on() -> bool:
	return Release.on(FEATURE)


# ---------------------------------------------------------------- what a merged home is


## The homes merged home `id` is made from, and the size each has to be ({} for any other thing).
func merge_of(id: String) -> Dictionary:
	var def := game.building_def(id)
	return def.merge_of() if def != null else {}


## Whether a thing of `id` is a `home`, or a merged home that stands for one.
func is_a(id: String, home: String) -> bool:
	return id == home or (_stand_in.get(home, NONE) as Array[String]).has(id)


## Every building a thing of `id` counts as: itself, and the homes it was made from.
func stands_for(id: String) -> Array[String]:
	var out: Array[String] = [id]
	for home: String in merge_of(id):
		out.append(home)
	return out


## The size `o` is of `home`: a merged home is the last size of each home it was made from.
func size_as(o: Dictionary, home: String) -> int:
	return int(merge_of(str(o["id"])).get(home, game.level_of(o)))


## Who in home `o` a home whose role is `special` would hold: all of them, but in a merged home only that home's own
## (the ducks of a Poultry Farm lay no Mystery Eggs).
func of_role(o: Dictionary, special: String) -> Dictionary:
	var inside: Dictionary = o.get("inside", {})
	var from := merge_of(str(o["id"]))
	if from.is_empty():
		return inside
	var out := {}
	for home: String in from:
		if str(game.item_data(home).get("special", "")) != special:
			continue
		for id: String in inside:
			if game.building_accepts({"id": home}, id):
				out[id] = int(inside[id])
	return out


# ---------------------------------------------------------------- may it be made


## The home on the farm that is ready to go into merged home `id` as its `home`: at its last size, full, working.
## {} when there is none.
func ready_home(id: String, home: String) -> Dictionary:
	for o: Dictionary in game.objects:
		if str(o["id"]) == home and home_lacks(id, o) == "":
			return o
	return {}


## The home on the farm that is nearest to going into merged home `id` as its `home`: a ready one, else the largest and
## fullest. {} when there is none.
func best_home(id: String, home: String) -> Dictionary:
	var best := ready_home(id, home)
	if not best.is_empty():
		return best
	for o: Dictionary in game.objects:
		if str(o["id"]) == home and (best.is_empty() or _along(o) > _along(best)):
			best = o
	return best


func _along(o: Dictionary) -> float:
	return game.level_of(o) + float(game.inside_total(o)) / (game.inside_total(o) + game.capacity(o) + 1.0)


## The merged home that a home of `home` goes into at its last size ("" for none, or not in this release).
func into(home: String) -> String:
	var ids: Array[String] = _stand_in.get(home, NONE)
	return ids[0] if on() and not ids.is_empty() else ""


## Whether merged home `id` is something to go for now: one of its homes stands at its last size (its goal opens).
func in_sight(id: String) -> bool:
	return on() and merge_of(id).keys().any(func(home: String) -> bool:
		var o := best_home(id, home)
		return not o.is_empty() and game.level_of(o) >= int(merge_of(id)[home]))


## The egg of merged home `id` that stands on the farm ({} for none).
func egg(id: String) -> Dictionary:
	for o: Dictionary in game.objects:
		if str(o["id"]) == id and is_egg(o):
			return o
	return {}


## The homes that would go into merged home `id` now (those that are ready).
func ready_homes(id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for home: String in merge_of(id):
		if not ready_home(id, home).is_empty():
			out.append(ready_home(id, home))
	return out


## Where its egg stands best, what is in the way put away (SiteClearing.NOWHERE: nowhere on this farm).
func best_place(id: String) -> Vector2i:
	return site.best(id, ready_homes(id))


## Home `uid`, on the farm or put by in the Barn ({} for none).
func _home(uid: int) -> Dictionary:
	var o := game.object_by_uid(uid)
	var at := game.storage.index_of_uid(uid) if o.is_empty() else -1
	return game.storage.stored[at] if at >= 0 else o


## How long its egg warms.
func seconds_for(id: String) -> int:
	return int((data.get(id, {}) as Dictionary).get("seconds", 0))


## What home `o` still lacks to go into merged home `id`: "size", "animals", "busy" (being built, or warming
## another), "repair", or "" when it is ready.
func home_lacks(id: String, o: Dictionary) -> String:
	if game.under_construction(o) or game.builds.upgrading(o) or not egg_of(int(o["uid"])).is_empty():
		return "busy"   # not-ui
	if game.level_of(o) < int(merge_of(id).get(str(o["id"]), 0)):
		return "size"   # not-ui
	if game.inside_total(o) < game.capacity(o):
		return "animals"   # not-ui
	if game.wear.stopped(o) or game.wear.repairing(int(o["uid"])):
		return "repair"   # not-ui
	return ""


## What merging into `id` costs now: its catalog price, or more on a farm that earns more (wear.income_days of it).
func coins_for(id: String) -> int:
	return game.wear.farm_price(int(game.item_data(id).get("cost", 0)))


## The building parts it takes: flat, as the two homes have taken their climbing share already.
func materials_for(id: String) -> Dictionary:
	return (data.get(id, {}) as Dictionary).get("materials", {})


## Can merged home `id` be started now? Every home it needs, the materials, the coins; one of it a farm.
func can_start(id: String) -> BuildingSystem.Verdict:
	if not on() or not data.has(id):
		return BuildingSystem.Verdict.new(BuildingSystem.Why.UNKNOWN)
	var limit := game.buildings.limit_of(id)
	if game.buildings.owned(id) >= limit:
		return BuildingSystem.Verdict.new(BuildingSystem.Why.LIMIT, tr("LIMIT_REACHED") % [limit, game.name_of(id)],
			tr("LIMIT_SHORT") % limit)
	for home: String in merge_of(id):
		if ready_home(id, home).is_empty():
			return BuildingSystem.Verdict.new(BuildingSystem.Why.REQUIRES, tr("MERGE_NEEDS_FULL")
				% game.building_def(home).size_name(int(merge_of(id)[home])), tr("NEEDS_SHORT"))
	var short := game.buildings.missing(materials_for(id))
	if not short.is_empty():
		return BuildingSystem.Verdict.new(BuildingSystem.Why.MATERIALS,
			tr("MATERIALS_SHORT") % game.buildings.describe(short))
	if game.coins < coins_for(id):
		return BuildingSystem.Verdict.new(BuildingSystem.Why.COINS, tr("NOT_ENOUGH_COINS_FOR_A") % game.name_of(id))
	return BuildingSystem.yes()


# ---------------------------------------------------------------- its egg


## Pays for merged home `id` and puts its egg at (row, col); what is in the way there goes to the Barn. Returns whether
## it did.
func start(id: String, row: int, col: int) -> bool:
	var verdict := can_start(id)
	if verdict.ok():
		verdict = game.buildings.can_drop(id, row, col)
	if not verdict.ok():
		if verdict.text != "":
			game.message.emit(verdict.text)
		return false
	var coins := coins_for(id)
	if not game.spend(coins):
		return false
	var materials := materials_for(id).duplicate()
	for m: String in materials:
		game.parts[m] = int(game.parts[m]) - int(materials[m])
	var homes: Array[int] = []
	for home: String in merge_of(id):
		homes.append(int(ready_home(id, home)["uid"]))
	var stood := site.clear(id, row, col)
	var seconds := seconds_for(id) if BuildTimers.take_time else 0
	var egg := {"uid": game.next_uid, "id": id, "row": row, "col": col, "t": game.now(), "level": 1, "inside": {},
		"construction": {"merge": true, "homes": homes, "stood": stood, "paid": {"coins": coins, "materials": materials},
			"until": game.now() + seconds, "total": seconds, "ads": 0}}
	game.next_uid += 1
	game.grass_over(id, row, col)
	game.add_object(egg)
	game.edits.wall()   # (Undo does not step past it)
	game.record("merge_start", id)
	game.inventory_changed.emit()
	game.objects_updated(int(egg["uid"]))
	game.save_game(true)
	return true


## Whether `o` is an egg: a merged home that has not hatched.
func is_egg(o: Dictionary) -> bool:
	return (o.get("construction", {}) as Dictionary).has("merge")


## Whether egg `o` has warmed long enough and waits for its tap.
func can_hatch(o: Dictionary) -> bool:
	return is_egg(o) and game.builds.left(o) == 0


## The homes egg `o` is made from that are still there, on the farm or in the Barn: one short, and it can
## never hatch (`mend`).
func homes_of_egg(o: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for uid: Variant in (o.get("construction", {}) as Dictionary).get("homes", []):
		var home := _home(int(uid))
		if not home.is_empty():
			out.append(home)
	return out


## The egg home `uid` is going into ({} for none): it is kept until that hatches or is called off.
func egg_of(uid: int) -> Dictionary:
	for o: Dictionary in game.objects:
		if is_egg(o):
			for home: Variant in o["construction"].get("homes", []):
				if int(home) == uid:
					return o
	return {}


## Calls off egg `uid`: what it cost comes back whole, and its ground is free.
func cancel(uid: int) -> bool:
	var o := game.object_by_uid(uid)
	if o.is_empty() or not is_egg(o):
		return false
	_give_back(o)
	game.record("merge_cancel", str(o["id"]))
	game.objects_updated(uid)
	game.save_game(true)
	return true


## What egg `o` cost back to the player, the egg off the farm, and what was put away for it back where it stood.
func _give_back(o: Dictionary) -> void:
	var paid: Dictionary = o["construction"].get("paid", {})
	game.coins += int(paid.get("coins", 0))   # (its own coins back: not earned, so nothing that counts earnings)
	var materials: Dictionary = paid.get("materials", {})
	for m: String in materials:
		game.parts[m] = int(game.parts.get(m, 0)) + int(materials[m])
	game.remove_object(o)
	site.put_back(o["construction"].get("stood", []))
	game.coins_changed.emit(game.coins)
	game.inventory_changed.emit()


## The home of egg `o` that has to be repaired before it can hatch ({} for none): one worn out while the egg warmed
## gives nothing and would bring its old, full round along.
func worn_home(o: Dictionary) -> Dictionary:
	for home in homes_of_egg(o):
		if home.has("row") and (game.wear.stopped(home) or game.wear.repairing(int(home["uid"]))):
			return home
	return {}


## Hatches egg `uid`: what waits in its homes is collected, everyone in them moves in, and the homes are gone.
func hatch(uid: int) -> bool:
	var o := game.object_by_uid(uid)
	if o.is_empty() or not can_hatch(o):
		return false
	var homes := homes_of_egg(o)
	if homes.size() < merge_of(str(o["id"])).size():
		return false   # (never with a home short: `mend` gives its price back)
	var worn := worn_home(o)
	if not worn.is_empty():
		game.message.emit(tr("MERGE_REPAIR_FIRST") % game.building_def(str(worn["id"])).size_name(game.level_of(worn)))
		return false
	var from: Array[int] = []
	for home: Dictionary in homes:
		from.append(int(home["uid"]))
	game.merging.emit(uid, from)
	o.erase("construction")
	o["t"] = game.now()
	var coins := 0   # (from what waited in the two homes)
	for home: Dictionary in homes:
		if home.has("row"):
			coins += int(game.collect(int(home["uid"])).get("coins", 0))
			_move_in(o, home)
			game.remove_object(home)
		else:   # (put by in the Barn, and collected from then)
			_move_in(o, game.storage.take_whole(int(home["uid"])))
	var id := str(o["id"])
	var xp := int(data[id].get("xp", 0))
	game.add_xp(xp)
	game.record("merge", id)
	game.objects_updated(uid)
	game.save_game(true)
	var gains := {"xp": xp}
	if coins > 0:
		gains["coins"] = coins
	game.tell({"big": true, "grew": true, "picture": id, "title": tr("MERGE_HATCHED") % game.name_of(id),
		"words": tr("NOW_HOLDS") % [game.name_of(id), game.capacity(o)], "gains": gains})
	game.building_upgraded.emit(uid, 1)
	return true


## Everyone and everything of `home` into `o`: its animals, its round so far (the one furthest on counts for all), the
## longer meal, and whatever else it keeps (GameSystem.join_homes).
func _move_in(o: Dictionary, home: Dictionary) -> void:
	var inside: Dictionary = o["inside"]
	var lives: Dictionary = home.get("inside", {})
	for id: String in lives:
		inside[id] = 1 if game.is_one_each(o, id) else int(inside.get(id, 0)) + int(lives[id])
	o["t"] = mini(int(o["t"]), int(home["t"]))
	for system in game.systems:
		system.join_homes(o, home)
	for key: String in home:
		if key in OWN:
			continue
		if key == FeedSystem.FED and o.has(key) \
				and int(o[key].get("until", 0)) >= int((home[key] as Dictionary).get("until", 0)):
			continue
		if key == FeedSystem.FED or not o.has(key):
			o[key] = home[key]


## After loading: an egg whose homes are not all there (a damaged save) gives its price back. Returns how many did.
func mend() -> int:
	var n := 0
	for o: Dictionary in game.objects.duplicate():
		if is_egg(o) and homes_of_egg(o).size() < merge_of(str(o["id"])).size():
			_give_back(o)
			n += 1
	return n


# ---------------------------------------------------------------- what lies in it once a day


## Whether merged home `o`'s gift of the day (the golden egg) is there to take.
func gift_ready(o: Dictionary) -> bool:
	var gift: Dictionary = (data.get(str(o.get("id", "")), {}) as Dictionary).get("gift", {})
	return not gift.is_empty() and not game.under_construction(o) and game.inside_total(o) >= int(gift["needs"]) \
		and game.day_turned(int(o.get("gift_day", 0)))


## Takes merged home `uid`'s gift of the day. Returns what was in it ({"kind": "parts", "feed" or "eggs", "id", "n",
## "name"}), {} when there is none to take.
func take_gift(uid: int) -> Dictionary:
	var o := game.object_by_uid(uid)
	if o.is_empty() or not gift_ready(o):
		return {}
	o["gift_day"] = game.day_number()
	var prizes: Array = data[str(o["id"])]["gift"]["prizes"]
	var prize: Dictionary = prizes[RollSystem.weighted_index(game.rng, prizes.map(func(p: Dictionary) -> int:
		return int(p["w"])))]
	var got := {}
	if prize.has("parts"):
		got = {"kind": "parts", "id": game.daily.pick_part(), "n": int(prize["parts"])}
		game.daily.add_part(str(got["id"]), int(got["n"]))
		got["name"] = str(GameState.part_names[got["id"]])
	elif prize.has("feed"):
		got = {"kind": "feed", "id": game.feeds.liked_best(o), "n": int(prize["feed"])}
		for k in int(got["n"]):
			game.feeds.add(str(got["id"]))
		got["name"] = game.feeds.feed_name(str(got["id"]))
	else:
		got = {"kind": "eggs", "id": game.mystery.colour_of(o), "n": int(prize["eggs"])}
		game.mystery.add_eggs(str(got["id"]), int(got["n"]))
		got["name"] = str(game.mystery.egg_data["colours"][got["id"]]["name"])
	game.record("merge_gift", str(o["id"]))
	game.objects_updated(uid)
	game.save_game(true)
	return got


func shift_clock(seconds: int) -> void:
	for o: Dictionary in game.objects:
		if o.has("gift_day"):
			o["gift_day"] = game.day_moved_back(int(o["gift_day"]), seconds)
