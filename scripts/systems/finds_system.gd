class_name FindsSystem
extends GameSystem
## Things found while farming: gophers, and later every creature or item that turns up as you work (data in
## data/finds.json). One framework: a family is a set of kinds, found by one kind of work, rolled with a
## chance that mastery raises and a pity counter that keeps luck fair. What is owned feeds homes (a Gopher
## Garden needs one, and grows as you find more) and collections (finding every kind pays a reward).
## Reached as `Game.finds`.

## The set of things popped up on the field changed (one came up, was caught or got away).
signal loose_changed

const DATA := "res://data/finds.json"
const RARITIES: Array[String] = ["common", "uncommon", "rare", "legendary"]   # not-ui: least to most rare

var owned := {}           # kind id -> how many found
var pity := {}            # family -> dry rolls since the last find
var claimed := {}         # family -> true once its collection reward is paid
var families := {}        # family id -> its data
## What has popped up on the field and waits to be caught: plot index -> {family, id, crop, until}. Not saved:
## it lasts seconds.
var loose := {}
## Finds that drift down while their weather lasts (the snowflakes), caught today: {"day": day number, "n": count}.
var drifted := {}


func load_data() -> void:
	families = DataFile.read(DATA).get("families", {})


func reset() -> void:
	owned = {}
	pity = {}
	claimed = {}
	loose = {}
	drifted = {}


func save_to(data: Dictionary) -> void:
	data["finds_owned"] = owned
	data["finds_pity"] = pity
	data["finds_claimed"] = claimed
	data["finds_drifted"] = drifted


func load_from(data: Dictionary) -> void:
	owned = int_map(data.get("finds_owned", {}))
	pity = int_map(data.get("finds_pity", {}))
	drifted = int_map(data.get("finds_drifted", {}))
	claimed = {}
	var saved: Variant = data.get("finds_claimed", {})
	if saved is Dictionary:
		for k in saved:
			if saved[k] is bool:
				claimed[str(k)] = saved[k]


## Rolls every family triggered by `work` ("harvest") and gives what turns up: [{family, id, name, rarity}].
func roll(work: String, stars := 0) -> Array[Dictionary]:
	return give(decide(work, stars))


## Decides what `work` will turn up without giving it: [[family, kind id]]. The luck is spent here (the pity
## counters move). A crop's is decided when it is planted and kept with its plot (FieldSystem), so a plot
## holding a find can glint before the harvest; `give` hands it over.
func decide(work: String, stars := 0) -> Array:
	var out: Array = []
	if not game.drops_enabled or not Release.on("finds"):
		return out
	for fid: String in families:
		var trig: Dictionary = families[fid].get("trigger", {})
		if str(trig.get("on", "")) != work or not _holds(str(trig.get("when", ""))):
			continue
		pity[fid] = int(pity.get(fid, 0)) + 1
		var chance := float(trig.get("chance", 0.0)) * (1.0 + float(trig.get("mastery_luck", 0.0)) * stars + help_for(fid))
		if int(pity[fid]) >= int(trig.get("pity", 1000000)) or game.rolls.roll("find", chance):
			pity[fid] = 0
			var kind := pick(fid)
			if not kind.is_empty():
				out.append([fid, str(kind["id"])])
	return out


## The find an open goal guarantees to a harvest that turned up none (GoalSystem.take_sure_find: the broken
## Tractor project's first find), as `decide` gives it: [[family, kind id]], or [] when none is owed. Asked at the
## harvest, not at planting, so a crop already growing when the goal opened brings it too.
func sure() -> Array:
	if not Release.on("finds"):   # (owed by a goal, not luck: given even where random drops are off, as in tests)
		return []
	var kind := _sure_find()
	return [kind] if not kind.is_empty() and game.goals.take_sure_find() else []


## The first family a harvest rolls with no condition, and a kind of it by weight ([] when there is none).
func _sure_find() -> Array:
	for fid: String in families:
		var trig: Dictionary = families[fid].get("trigger", {})
		if str(trig.get("on", "")) == "harvest" and str(trig.get("when", "")) == "":
			var kind := pick(fid)
			if not kind.is_empty():
				return [fid, str(kind["id"])]
	return []


## Gives decided finds ([[family, kind id]], as `decide` made them): each is one more owned. Returns
## [{family, id, name, rarity}]; one whose family or kind is no longer in the data is passed over.
func give(decided: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for pair: Array in decided:
		var kind := kind_of(str(pair[0]), str(pair[1]))
		if not kind.is_empty():
			out.append(add(str(pair[0]), kind))
	return out


# ---------------------------------------------------------------- caught on the field (FarmVille's gophers)


## Whether finds of `family` pop up on the field to be caught, not handed over at the harvest (`catch` in the data).
func is_caught(family: String) -> bool:
	return (families.get(family, {}) as Dictionary).has("catch")


## Lets the decided finds that are caught pop up on `plot` (one at a time on a plot), and returns the rest, which
## are given at once as before. `crop_id` is what was just harvested there: a catch pays its seeds.
func pop_up(plot: int, decided: Array, crop_id: String) -> Array:
	var given: Array = []
	for pair: Array in decided:
		var kind := kind_of(str(pair[0]), str(pair[1]))
		if kind.is_empty() or not is_caught(str(pair[0])) or loose.has(plot):
			given.append(pair)
			continue
		var stays := int(families[str(pair[0])]["catch"].get("stays", 8))
		loose[plot] = {"family": str(pair[0]), "id": str(pair[1]), "crop": crop_id, "until": game.now() + stays}
		game.found.emit(plot, tr("FIND_POPPED") % str(kind["name"]), str(kind.get("rarity", "common")))
		loose_changed.emit()
	return given


## What has popped up on `plot` and is still there ({} when nothing is).
func loose_at(plot: int) -> Dictionary:
	var it: Dictionary = loose.get(plot, {})
	return it if not it.is_empty() and game.now() <= int(it["until"]) else {}


## Lets go of what stayed its time and was not caught: it ducks and is gone. Called on a clock by whoever shows them.
func prune() -> void:
	for plot: int in loose.keys():
		if game.now() > int(loose[plot]["until"]):
			var kind := kind_of(str(loose[plot]["family"]), str(loose[plot]["id"]))
			loose.erase(plot)
			if not kind.is_empty():
				game.found.emit(plot, tr("FIND_GOT_AWAY") % str(kind["name"]), "common")
			loose_changed.emit()


## How many units of feed catching what has popped up on `plot` costs: by its rarity; nothing for the family's
## very first (`first_free`), or where feeding is switched off.
func catch_cost(plot: int) -> int:
	var it := loose_at(plot)
	if it.is_empty() or not game.feeds.enabled():
		return 0
	var rules: Dictionary = families[str(it["family"])]["catch"]
	if bool(rules.get("first_free", false)) and total(str(it["family"])) == 0:
		return 0
	var rarity := str(kind_of(str(it["family"]), str(it["id"])).get("rarity", "common"))
	return int((rules.get("cost", {}) as Dictionary).get(rarity, 1))


## The feed a catch on `plot` would be paid in: of the family's `feeds`, the one the Barn holds most of (the
## pile least missed by the animals; the earlier in the list when two are level), if that is enough ("" if not).
func catch_feed(plot: int) -> String:
	var it := loose_at(plot)
	if it.is_empty():
		return ""
	var best := ""
	for feed: String in families[str(it["family"])]["catch"].get("feeds", []):
		if game.feeds.count(feed) > (game.feeds.count(best) if best != "" else 0):
			best = feed
	return best if best != "" and game.feeds.count(best) >= catch_cost(plot) else ""


## Catches what has popped up on `plot`: {} when nothing is there; {"ok": false, "text"} when the Barn has not
## the feed it wants (it stays until its time is up); else {"ok": true, "found", "seeds", "crop", "feed", "cost"}:
## the feed is taken, the find is one more owned (`add`), and its seeds are given.
func catch(plot: int) -> Dictionary:
	var it := loose_at(plot)
	if it.is_empty():
		return {}
	var kind := kind_of(str(it["family"]), str(it["id"]))
	var cost := catch_cost(plot)
	var feed := catch_feed(plot)
	if cost > 0 and feed == "":
		var text := tr("FIND_WANTS_FEED") % [str(kind["name"]), cost]
		game.message.emit(text)
		return {"ok": false, "text": text}
	if cost > 0:
		game.feeds.spend(feed, cost)
	loose.erase(plot)
	loose_changed.emit()
	var rules: Dictionary = families[str(it["family"])]["catch"]
	var seeds := int((rules.get("seeds", {}) as Dictionary).get(str(kind.get("rarity", "common")), 0))
	var crop := str(it.get("crop", ""))
	var found := add(str(it["family"]), kind)
	if seeds > 0 and game.crops.has(crop):
		game.goals.give_seeds(crop, seeds)
		game.found.emit(plot, tr("FIND_SEEDS") % [seeds, str(game.crops[crop]["name"])], str(found["rarity"]))
	return {"ok": true, "found": found, "seeds": seeds, "crop": crop, "feed": feed, "cost": cost}


## A family's kind by its id ({} when there is none).
func kind_of(family: String, kind_id: String) -> Dictionary:
	for k: Dictionary in families.get(family, {}).get("kinds", []):
		if str(k["id"]) == kind_id:
			return k
	return {}


## The rarest of decided finds ("" for none), for a plot's glint.
func rarest(decided: Array) -> String:
	var best := ""
	for pair: Array in decided:
		var rarity := str(kind_of(str(pair[0]), str(pair[1])).get("rarity", "common"))
		if best == "" or RARITIES.find(rarity) > RARITIES.find(best):
			best = rarity
	return best


## A condition a trigger names in data (`when`): "" always holds.
func _holds(condition: String) -> bool:
	match condition:
		"queen_wanted":
			return game.bees.queen_wanted()
	return true


## What the other families help this one with (our own touch): each find of a helping family adds its share to the
## find chance, up to that family's `help_cap`. Dogs sniff out gophers.
func help_for(target: String) -> float:
	var sum := 0.0
	for fid: String in families:
		var share := float(families[fid].get("helps", {}).get(target, 0.0))
		if share > 0.0:
			sum += minf(share * total(fid), float(families[fid].get("help_cap", 1.0)))
	return sum


## A kind of the family by weight (common ones turn up more).
func pick(family: String) -> Dictionary:
	# (A kind turns up from the tier its `opens` names: the home's levels open new kinds, FarmVille's way.)
	var open_to := tier(family)
	var kinds: Array = (families.get(family, {}).get("kinds", []) as Array).filter(
		func(kind: Dictionary) -> bool: return int(kind.get("opens", 0)) <= open_to)
	var weights := kinds.map(func(kind: Dictionary) -> int: return int(kind.get("weight", 1)))
	var k := RollSystem.weighted_index(game.rng, weights)
	return kinds[k] if k >= 0 else {}


## The item that is this family's home (the Gopher Garden for gophers), "" when it has none.
func home_of(family: String) -> String:
	for id: String in game.items:
		if str(game.items[id].get("home_of", "")) == family:
			return id
	return ""


func _home_on_farm(home: String) -> bool:
	for o: Dictionary in game.objects:
		if str(o["id"]) == home:
			return true
	return false


## One more of `kind` found; pays the collection reward the first time the family is complete.
func add(family: String, kind: Dictionary) -> Dictionary:
	var id := str(kind["id"])
	owned[id] = int(owned.get(id, 0)) + 1
	game.record("find", id)
	game.collections_changed.emit()
	var custom := str(families[family].get("message", ""))
	var said: String = tr(custom) if custom != "" else tr("YOU_FOUND_A_FIND") % [kind["name"], families[family]["name"]]
	var home := home_of(family)
	if home != "" and not _home_on_farm(home):   # (where it is: kept for its home, owner, 28 Nov)
		said += " " + tr("FIND_WAITS_FOR_HOME") % [game.item_data(home)["name"],
			int(game.item_data(home).get("unlock_level", 1))]
	var first := int(owned[id]) == 1   # (a kind never found before: a card of its own, docs/QUESTS.md moments)
	game.tell({"big": first, "picture": id, "title": tr("MOMENT_CONGRATS") if first else str(kind["name"]),
		"name": str(kind["name"]), "count": 1, "words": said, "merge": "find:" + id,
		"sound": "find_" + str(kind.get("rarity", "common")) if first else "collect_soft"})
	if str(families[family].get("grant", "")) == "queen_bee":
		game.bees.receive_queen()
	_claim_if_complete(family)
	grow_homes(family)
	return {"family": family, "id": id, "name": kind["name"], "rarity": kind.get("rarity", "common")}


func count(kind_id: String) -> int:
	return int(owned.get(kind_id, 0))


## How many are owned across the whole family.
func total(family: String) -> int:
	var n := 0
	for k: Dictionary in families.get(family, {}).get("kinds", []):
		n += count(str(k["id"]))
	return n


## How many different kinds of the family have been found.
func distinct(family: String) -> int:
	var n := 0
	for k: Dictionary in families.get(family, {}).get("kinds", []):
		if count(str(k["id"])) > 0:
			n += 1
	return n


## The level the family's home has reached: how many tiers the count owned has passed (0 with none).
func tier(family: String) -> int:
	var have := total(family)
	var level := 0
	for t in families.get(family, {}).get("tiers", []):
		if have >= int(t):
			level += 1
	return level


func is_complete(family: String) -> bool:
	var kinds: Array = families.get(family, {}).get("kinds", [])
	return not kinds.is_empty() and distinct(family) >= kinds.size()


func _claim_if_complete(family: String) -> void:
	if claimed.get(family, false) or not is_complete(family):
		return
	var reward: Dictionary = families[family].get("reward", {})
	if reward.is_empty():
		return   # a family with no collection prize (the Queen Bee)
	claimed[family] = true
	game.add_coins(int(reward.get("coins", 0)))
	game.add_xp(int(reward.get("xp", 0)))
	var kinds: Array = families[family].get("kinds", [])
	game.tell({"big": true, "title": tr("MOMENT_COLLECTION") % families[family]["name"],
		"words": tr("FIND_COLLECTION_COMPLETE") % [families[family]["name"], int(reward.get("coins", 0))],
		"picture": str(kinds[0]["id"]) if not kinds.is_empty() else "ui:album",
		"gains": {"coins": int(reward.get("coins", 0)), "xp": int(reward.get("xp", 0))}})


## Every home of the family is at the level the finds have reached (never lower, never past its biggest size).
func grow_homes(family: String) -> void:
	var level := maxi(tier(family), 1)
	game.hold_updates()   # (the homes that grew are told together, once: release_updates)
	for o in game.objects:
		if str(game.item_data(o["id"]).get("home_of", "")) != family or game.under_construction(o):
			continue
		var to := mini(level, game.max_level(str(o["id"])))
		if to > game.level_of(o):
			o["level"] = to
			game.message.emit(tr("HOME_GREW") % [game.item_data(o["id"])["name"], game.size_name(o)])
			game.objects_updated(int(o["uid"]))   # (only a home that grew is drawn again: a find grows none, mostly)
	game.release_updates()


# ---------------------------------------------------------------- drifting down in their weather (snowflakes)


## The family that drifts down in weather `state` ("snow": the snowflakes; owner, 5 Dec), "" for none.
func drift_family(state: String) -> String:
	for fid: String in families:
		var trig: Dictionary = families[fid].get("trigger", {})
		if str(trig.get("on", "")) == "weather" and str(trig.get("weather", "")) == state:
			return fid
	return ""


## The family find `kind_id` is of ("" for none).
func family_of(kind_id: String) -> String:
	for fid: String in families:
		if not kind_of(fid, kind_id).is_empty():
			return fid
	return ""


## Seconds between two of `family` drifting down, at least and at most.
func drift_every(family: String) -> Vector2:
	var every: Array = families.get(family, {}).get("trigger", {}).get("every", [60, 120])
	return Vector2(float(every[0]), float(every[1]))


## How many of `family` may still be caught today (its `per_day` less today's).
func drift_left(family: String) -> int:
	var per_day := int(families.get(family, {}).get("trigger", {}).get("per_day", 0))
	var today := int(drifted.get("n", 0)) if int(drifted.get("day", -1)) == game.day_number() else 0
	return maxi(per_day - today, 0)


## The kind of `family` that drifts down next ({} when none may: finds off, or today's are all caught).
func drift_next(family: String) -> Dictionary:
	if family == "" or not game.drops_enabled or not Release.on("finds") or drift_left(family) <= 0:
		return {}
	return pick(family)


## `kind_id` of `family` was caught as it drifted down: one more owned, and one more of today's.
func catch_drift(family: String, kind_id: String) -> Dictionary:
	var kind := kind_of(family, kind_id)
	if kind.is_empty() or drift_left(family) <= 0:
		return {}
	var day := game.day_number()
	drifted = {"day": day, "n": (int(drifted.get("n", 0)) if int(drifted.get("day", -1)) == day else 0) + 1}
	return add(family, kind)


## Whether `family` is shown in the collections book though it has no home (`book` in the data).
func in_book(family: String) -> bool:
	return home_of(family) != "" or bool(families.get(family, {}).get("book", false))
