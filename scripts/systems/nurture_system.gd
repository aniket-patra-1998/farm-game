class_name NurtureSystem
extends GameSystem
## FarmVille's mystery young (Mystery Seedlings, Babies and Bulbs) and the care of withered Blooms.
## Part of the game state: reached as `Game.nurture`; shared state is on `game`.
##
## A young one is found while harvesting (an Orchard gives a seedling or a Watering Can every time; an animal
## home now and then gives a baby, and Animal Feed). It goes on the farm (or, with no room, into the Barn),
## and the farmer gives it its supply one at a time (a queued job, like any farm work). On the last one it
## grows into what it was all along: a tree of the Orchard's kinds (a rare variety now and then), or an animal
## of the home's kinds. What it becomes is decided when it's found and kept secret until then.
##
## Supplies came from friends in FarmVille; until friends, they're found while harvesting or bought with gems.
## Placed young are objects with two fields of their own: "fed" (supplies given) and "becomes" (an item id).

const SUPPLIES := {
	"watering_can": {"name": "WATERING_CAN"},
	"animal_feed": {"name": "ANIMAL_FEED"},
	"flower_food": {"name": "FLOWER_FOOD"},
}
## FarmVille: every Orchard harvest gave a seedling or a can. The split is our guess (sources don't say).
## Blooms (FarmVille 2012): harvests give Mystery Bulbs, a Full Bloom more often; Flower Food regrows a
## withered Single Bloom. The chances and amounts are ours (sources give none).
const SEEDLING := "mystery_seedling"
const BABY := "mystery_baby"
const RARE_BABY := "rare_mystery_baby"   # a rarer find: likelier to be a limited animal (LimitedSystem)
const RARE_SEEDLING := "rare_mystery_seedling"   # ..and an Orchard's: likelier a rare variety or a limited tree
const BULB := "mystery_bulb"

var supplies := {}                 # supply id -> how many


func _init(owner: GameState) -> void:
	super(owner)


func reset() -> void:
	supplies = {}


func save_to(data: Dictionary) -> void:
	data["supplies"] = supplies


func load_from(data: Dictionary) -> void:
	supplies = GameSystem.int_map(data.get("supplies", {}))


func has_supply(supply: String) -> int:
	return int(supplies.get(supply, 0))


func add_supply(supply: String, n: int) -> void:
	if not SUPPLIES.has(supply) or n <= 0:
		return
	supplies[supply] = has_supply(supply) + n
	game.inventory_changed.emit()


## Takes `n` of a supply (as many as there are). Returns how many were taken.
func take_supply(supply: String, n: int) -> int:
	var took := mini(n, has_supply(supply))
	if took > 0:
		supplies[supply] = has_supply(supply) - took
		game.inventory_changed.emit()
	return took


## Supplies not already promised to queued feeding jobs.
func free_supply(supply: String) -> int:
	var promised := 0
	for job in game.player.queue:
		if job["kind"] == "nurture":
			var o := game.object_by_uid(int(job["uid"]))
			if supply_for(o) == supply:
				promised += 1
	return has_supply(supply) - promised


func supply_name(supply: String) -> String:
	return tr(SUPPLIES[supply]["name"])


## Gems one of a supply costs (data/balance.json nurture.supply_gems).
static func gem_cost(supply: String) -> int:
	return int(Balance.d("nurture.supply_gems").get(supply, 0))


## Buys `n` of a supply with gems. Returns whether it was bought.
func buy_supply(supply: String, n: int) -> bool:
	if not SUPPLIES.has(supply) or n <= 0 or not game.spend_gems(gem_cost(supply) * n):
		return false
	add_supply(supply, n)
	return true


# ---------------------------------------------------------------- the young on the farm

func is_young(o: Dictionary) -> bool:
	return not o.is_empty() and game.kind_of(o) == "young"


func def_of(o: Dictionary) -> YoungDef:
	return game.catalog.defs.get(o["id"]) as YoungDef


func supply_of(o: Dictionary) -> String:
	return def_of(o).supply()


func fed(o: Dictionary) -> int:
	return int(o.get("fed", 0))


func needs(o: Dictionary) -> int:
	return def_of(o).needs()


## How far it has grown, 0 to 1 (for drawing it).
func growth(o: Dictionary) -> float:
	return clampf(float(fed(o)) / needs(o), 0.0, 1.0)


## What can be given to it now: a young one its supply (until grown), a withered Single Bloom Flower Food;
## "" for anything else.
func supply_for(o: Dictionary) -> String:
	if is_young(o):
		return supply_of(o) if fed(o) < needs(o) else ""
	return "flower_food" if not o.is_empty() and game.is_withered(o) else ""


## Can it be given something now?
func can_feed(o: Dictionary) -> bool:
	var supply := supply_for(o)
	return supply != "" and has_supply(supply) > 0


## Gives a young one its supply, or regrows a withered bloom. Returns {"fed", "needs", "grown": the item it
## grew into or "", "regrown": bool}, or {}.
func feed(uid: int) -> Dictionary:
	var o := game.object_by_uid(uid)
	if not can_feed(o):
		return {}
	var supply := supply_for(o)
	supplies[supply] = has_supply(supply) - 1
	if not is_young(o):
		# It starts its cycle again, as if just harvested.
		o["t"] = game.now()
		game.inventory_changed.emit()
		game.objects_updated(uid)
		return {
			"fed": Balance.i("nurture.regrow_food"),
			"needs": Balance.i("nurture.regrow_food"),
			"grown": "",
			"regrown": true
		}
	return _advance(o)


## A neighbour waters a young one that is still growing (FarmVille's shared seedlings): one feeding, no supply
## used. Returns whether it was watered.
func help_young(uid: int) -> bool:
	var o := game.object_by_uid(uid)
	if not is_young(o) or fed(o) >= needs(o):
		return false
	_advance(o)
	return true


## One more feeding of a young one; it grows up on the last. Returns what `feed` returns.
func _advance(o: Dictionary) -> Dictionary:
	o["fed"] = fed(o) + 1
	var out := {"fed": fed(o), "needs": needs(o), "grown": "", "regrown": false}
	if fed(o) >= needs(o):
		# Where it stood, who it was and who it is now: the farm opens it there (FarmGrid's reveal).
		out["row"] = int(o["row"])
		out["col"] = int(o["col"])
		out["young"] = int(o["uid"])
		var before := game.next_uid
		out["grown"] = _grow(o)
		out["grown_uid"] = before if not game.object_by_uid(before).is_empty() else -1
	game.inventory_changed.emit()
	game.objects_updated(int(o["uid"]))
	return out


## A neighbour gives you a young one (a Mystery Baby, Seedling or Bulb), secretly set to become something from
## the usual kinds. Returns whether one arrived.
func give_young(young_id: String) -> bool:
	if not game.catalog.defs.has(young_id):
		return false
	var kind := (game.catalog.defs[young_id] as YoungDef).grows()
	var becomes := ""
	if kind == "bloom":
		becomes = _pick_bloom({})
	else:
		var pool := _rare_free(kind)
		if not pool.is_empty():
			var id: String = pool[game.rng.randi_range(0, pool.size() - 1)]
			becomes = _pick_tree({id: 1}) if kind == "tree" else _pick_animal({id: 1})
	return becomes != "" and _found(young_id, becomes)


## Every grown kind of `kind` (tree, animal) that is not itself a rare find, a limited animal or a young one: what
## a mystery from a neighbour may turn out to be (a tree's rare sapling still comes by its own chance, in
## `_pick_tree`).
func _rare_free(kind: String) -> Array[String]:
	var rares := {}
	for k in game.item_order:
		var rare := str(game.item_data(k).get("rare_sapling", ""))
		if rare != "":
			rares[rare] = true
	var out: Array[String] = []
	for k in game.item_order:
		var it := game.item_data(k)
		if str(it.get("kind", "")) == kind and not bool(it.get("young", false)) and not rares.has(k) \
				and Release.has(k) and not game.limited.is_limited(k):   # (a limited animal comes only its own way)
			out.append(k)
	return out


## Upgrades a Single Bloom on the farm to its Full Bloom with gems (FarmVille's Farm Cash). Returns whether
## it was upgraded.
func upgrade_bloom(uid: int) -> bool:
	var o := game.object_by_uid(uid)
	var d := game.catalog.get_def(str(o.get("id", ""))) if not o.is_empty() else null
	if not d is BloomDef or (d as BloomDef).is_full() or not game.spend_gems((d as BloomDef).upgrade_gems()):
		return false
	o["id"] = (d as BloomDef).full_id()
	game.message.emit(tr("NOW_A_IT_WILL_NEVER_WITHER") % game.item_data(o["id"])["name"])
	game.objects_updated(uid)
	return true


## It becomes what it was all along, where it stands (or the nearest free spot, if that's bigger).
func _grow(o: Dictionary) -> String:
	var into := str(o.get("becomes", ""))
	if not game.items.has(into) or str(game.item_data(into).get("kind", "")) != def_of(o).grows():
		into = first_of(def_of(o).grows())
	var row := int(o["row"])
	var col := int(o["col"])
	game.remove_object(o)
	var grown := {"uid": game.next_uid, "id": into, "row": row, "col": col, "t": game.now()}
	game.next_uid += 1
	if not game.can_place(into, row, col):
		var spot := game.nearest_free_spot(into, row, col)
		if spot.x < 0:
			# Nowhere at all: it arrives like any new thing.
			game.next_uid -= 1
			var went := game.rewards.give("mystery_young", into)
			game.message.emit(tr("GREW_INTO") % [game.item_data(o["id"])["name"], game.item_data(into)["name"]] + " "
				+ tr("ARRIVED_IN_BARN" if went == BarnStorage.BARN else "ARRIVED_IN_INBOX"))
			game.record("grow_up", into)
			return into
		grown["row"] = spot.x
		grown["col"] = spot.y
	game.add_object(grown)
	game.message.emit(tr("YOUR_GREW_INTO_A") % [game.item_data(o["id"])["name"], game.item_data(into)["name"]])
	game.record("grow_up", into)
	return into


## If what it was to become left the catalog: the first of its kind.
func first_of(kind: String) -> String:
	for id in game.item_order:
		var it: Dictionary = game.items[id]
		if str(it.get("kind", "")) == kind and not it.has("rare_of") and not it.has("single_of"):
			return id
	return ""


# ---------------------------------------------------------------- finding them

## An Orchard was harvested: a Mystery Seedling of its trees, or a Watering Can. As a home's Mystery Baby
## (from_home), the seedling is now and then a Rare one, and either may turn out to be a limited tree that
## already stands in the Orchard (LimitedSystem); nothing else brings one. Returns popup texts.
func from_orchard(orchard: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if not game.drops_enabled:
		return out
	var plain := game.limited.ordinary(orchard)   # (a limited tree comes only by its own chance, below)
	var found := false
	if not plain.is_empty() and game.rolls.roll("seedling", Balance.f("nurture.seedling_share")):
		var rare := game.limited.rare_find()
		var limited := game.limited.found_at(orchard, rare)
		found = _found(RARE_SEEDLING if rare else SEEDLING, limited if limited != "" else _pick_tree(plain, rare),
			int(orchard.get("uid", -1)))
	if found:
		pass   # (said on the Orchard as a find: _found)
	else:
		add_supply("watering_can", 1)
		out.append(tr("WATERING_CAN_FOUND"))
	return out


## An animal home was harvested: now and then a Mystery Baby of its animals, and sometimes Animal Feed.
func from_home(home: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if not game.drops_enabled:
		return out
	if game.special_of(home) == "nursery":
		add_supply("animal_feed", Balance.i("nurture.nursery_feed"))
		out.append(tr("ANIMAL_FEED_N") % Balance.i("nurture.nursery_feed"))
		return out
	var becomes := _pick_animal(game.limited.ordinary(home))   # (a limited animal comes only by its own chance, below)
	if becomes == "":
		return out
	if game.rolls.roll("home_feed", Balance.f("nurture.home_feed_chance")):
		add_supply("animal_feed", 1)
		out.append(tr("ANIMAL_FEED_N") % 1)
	if game.special_of(home) == "zoo":
		return out   # (no Mystery Baby: its new animals come their own way, ZooSystem)
	if game.rolls.roll("mystery_baby", Balance.f("nurture.mystery_baby_chance") * game.feeds.rare_boost):
		# Now and then the baby is a rare one, and now and then it is one of the home's limited animals.
		var rare := game.limited.rare_find()
		var limited := game.limited.found_at(home, rare)
		_found(RARE_BABY if rare else BABY, limited if limited != "" else becomes, int(home.get("uid", -1)))
	return out


## A bloom was harvested on the farm: now and then a Mystery Bulb (twice as often from a Full Bloom), and
## sometimes Flower Food.
func from_bloom(bloom: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if not game.drops_enabled:
		return out
	if game.rolls.roll("bloom_food", Balance.f("nurture.bloom_food_chance")):
		add_supply("flower_food", 1)
		out.append(tr("FLOWER_FOOD_N") % 1)
	var d := game.catalog.get_def(bloom["id"]) as BloomDef
	if game.rolls.roll("bulb", Balance.f("nurture.bulb_chance") * d.mastery_points()) \
			and _found(BULB, _pick_bloom({}), int(bloom.get("uid", -1))):
		pass   # (said on the bloom as a find: _found)
	return out


## A Bloom Garden was harvested: Flower Food, and now and then a Mystery Bulb of its flowers.
func from_garden(garden: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if not game.drops_enabled:
		return out
	add_supply("flower_food", Balance.i("nurture.garden_food"))
	out.append(tr("FLOWER_FOOD_N") % Balance.i("nurture.garden_food"))
	if game.rolls.roll("garden_bulb", Balance.f("nurture.garden_bulb_chance")) and _found(
		BULB,
		_pick_bloom(garden.get("inside", {})),
		int(garden.get("uid", -1))
	):
		pass   # (said on the garden as a find: _found)
	return out


## Sends a found young to the Barn (or the inbox when full), secretly set to become `becomes`. Found while
## harvesting the thing `at_uid`, it is said there as a find (rare: a mystery is always worth a look); -1 for one
## that came another way (a neighbour's gift).
func _found(young_id: String, becomes: String, at_uid := -1) -> bool:
	if not Release.on("mystery_young"):
		return false
	if at_uid >= 0:
		game.found_on.emit(at_uid, tr("FOUND") + str(game.item_data(young_id)["name"]), "rare")
	if not game.rewards.allowed(becomes, "mystery_young"):
		return false   # (what it would grow into is not the source's to give)
	var went := game.rewards.give("mystery_young", young_id, {"fed": 0, "becomes": becomes})   # (placed, then fed)
	game.tell({"title": game.storage.welcome_words("YOU_FOUND_A", young_id, went), "picture": young_id, "big": true})
	return true


func needs_of(young_id: String) -> int:
	return (game.catalog.defs[young_id] as YoungDef).needs()


## A tree from an Orchard's: likelier the more of it there are; a rare variety now and then, far likelier from a
## Rare Mystery Seedling (`from_rare`).
func _pick_tree(inside: Dictionary, from_rare := false) -> String:
	var id := _weighted(inside, func(k: String) -> bool: return str(game.item_data(k).get("kind", "")) == "tree")
	if id == "":
		return ""
	var rare := str(game.item_data(id).get("rare_sapling", ""))
	var chance := Balance.f("nurture.rare_seedling_chance") if from_rare else Balance.f("nurture.rare_chance")
	if rare != "" and game.items.has(rare) and game.rolls.roll("rare_sapling", chance):
		return rare
	return id


## A Single Bloom: one of the flowers in `inside` (likelier the more there are; a Full Bloom stands for its
## Single), or with nothing given, any flower at all: the bulb's a mystery.
func _pick_bloom(inside: Dictionary) -> String:
	var id := _weighted(inside, func(k: String) -> bool: return game.catalog.get_def(k) is BloomDef)
	if id != "":
		return (game.catalog.get_def(id) as BloomDef).single_id()
	var singles: Array[String] = []
	for k in game.item_order:
		var d := game.catalog.get_def(k)
		if d is BloomDef and not (d as BloomDef).is_full():
			singles.append(k)
	return singles[game.rng.randi_range(0, singles.size() - 1)] if not singles.is_empty() else ""


## An animal from a home's: likelier the more of it there are; a baby there stands for what it grows into.
func _pick_animal(inside: Dictionary) -> String:
	var id := _weighted(inside, func(k: String) -> bool: return str(game.item_data(k).get("kind", "")) == "animal")
	if id == "":
		return ""
	var adult := game.specials.adult_of(id)
	return adult if adult != "" and game.items.has(adult) else id


func _weighted(inside: Dictionary, keep: Callable) -> String:
	var ids := inside.keys().filter(
		func(k: Variant) -> bool: return game.items.has(k) and keep.call(k) and Release.has(k))
	var n := RollSystem.weighted_index(game.rng, ids.map(func(k: Variant) -> int: return int(inside[k])))
	return str(ids[n]) if n >= 0 else ""
