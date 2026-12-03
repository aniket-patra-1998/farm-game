class_name CollectiblesSystem
extends GameSystem
## Collections, the FarmVille way: items found while farming, rarity, and 3-level trade-ins.
## Part of the game state: reached as `Game.collectibles`; shared state is on `game`.

var coll_levels := {}              # collection id -> trade-in levels done (3 levels, then it repeats)
var tree_collection := {}          # the collection found while harvesting trees
var animal_collection := {}        # the collection found while collecting animals
var collections: Array = []        # from data/collections.json
var collections_data := {}         # the whole file: levels, rarity weights
var collection_of_crop := {}       # crop id -> collection dictionary
var bird_collection := {}          # the collection whose items are birds
var item_names := {}               # item id -> display name
var item_rarity := {}               # item id -> "common", "uncommon" or "rare"
var item_looks := {}                # item id -> its drawn look (ThingIcon), for its card
var item_collection := {}           # item id -> its collection's name
var last_found := ""                # the item the last roll off a plot found (Game.collect reads it for its burst)
var owned := {}                    # item id -> count held


func _init(owner: GameState) -> void:
	super(owner)


func load_data() -> void:
	var parsed := game.read_json("res://data/collections.json")
	collections_data = parsed
	collections = parsed.get("collections", [])
	for coll in collections:
		if coll.get("birds", false):
			bird_collection = coll
		match str(coll.get("source", "")):
			"trees": tree_collection = coll
			"animals": animal_collection = coll
		for crop_id in coll.get("crops", []):
			collection_of_crop[crop_id] = coll
		for item in coll["items"]:
			item_names[item["id"]] = item["name"]
			item_rarity[item["id"]] = str(item.get("rarity", "common"))
			item_looks[item["id"]] = item.get("look", [])
			item_collection[item["id"]] = str(coll.get("name", ""))


func reset() -> void:
	owned = {}
	coll_levels = {}


func save_to(data: Dictionary) -> void:
	data["owned"] = owned
	data["coll_levels"] = coll_levels


func load_from(data: Dictionary) -> void:
	owned = int_map(data.get("owned", {}))
	coll_levels = int_map(data.get("coll_levels", {}))


## The showcase: the collections in turn complete (ready to trade in), part found and not begun, a few
## already traded in, so the collections sheet shows each state.
func showcase() -> void:
	for k in collections.size():
		var coll: Dictionary = collections[k]
		var items: Array = coll["items"]
		var found := items.size() if k % 3 == 0 else (items.size() / 2 if k % 3 == 1 else 0)
		for n in found:
			owned[items[n]["id"]] = 1 + n % 2
		if k % 4 == 1:
			coll_levels[coll["id"]] = 1


## Items you hold fewer of are more likely, so sets fill up instead of piling duplicates.
func pick_item(coll: Dictionary) -> String:
	var weights: Array[float] = []
	var rarity: Dictionary = collections_data.get("rarity_weight", {})
	var damping := float(collections_data.get("duplicate_damping", 0.0))
	for item in coll["items"]:
		var w := 1.0 / (1.0 + damping * int(owned.get(item["id"], 0)))
		w *= float(rarity.get(item.get("rarity", "common"), 1))
		weights.append(w)
	var k := RollSystem.weighted_index(game.rng, weights)
	return coll["items"][k if k >= 0 else -1]["id"]


## The trade-in level this set is on next, from 0 (after the last of data's levels it repeats from the first).
func coll_level(coll: Dictionary) -> int:
	return int(coll_levels.get(coll["id"], 0)) % (collections_data["levels"] as Array).size()


## Item id -> how many the next trade-in takes (FarmVille: 3/2/1, then 6/4/2, then 12/8/4).
func coll_need(coll: Dictionary) -> Dictionary:
	var need: Dictionary = collections_data["levels"][coll_level(coll)]["need"]
	var out := {}
	for item in coll["items"]:
		out[item["id"]] = int(need.get(item.get("rarity", "common"), 1))
	return out


## {"coins", "xp", "prize"} for the next trade-in.
func coll_reward(coll: Dictionary) -> Dictionary:
	var lvl: Dictionary = collections_data["levels"][coll_level(coll)]
	return {"coins": int(lvl["coins"]), "xp": int(lvl["xp"]), "prize": coll["rewards"][coll_level(coll)]}


func can_trade_in(coll: Dictionary) -> bool:
	var need := coll_need(coll)
	for id in need:
		if int(owned.get(id, 0)) < int(need[id]):
			return false
	return true


func trade_in(coll_id: String) -> bool:
	for coll in collections:
		if coll["id"] != coll_id:
			continue
		if not can_trade_in(coll):
			return false
		var need := coll_need(coll)
		var reward := coll_reward(coll)
		var lvl := coll_level(coll) + 1
		for id in need:
			owned[id] = int(owned[id]) - int(need[id])
		game.add_coins(int(reward["coins"]))
		game.add_xp(int(reward["xp"]))
		var prize := game.mystery.give_prize(reward["prize"])
		coll_levels[coll_id] = int(coll_levels.get(coll_id, 0)) + 1
		var first_item: Array = coll.get("items", [])
		var gains := {"coins": int(reward["coins"]), "xp": int(reward["xp"])}
		var card := {"big": true, "title": tr("MOMENT_CONGRATS"), "name": str(coll["name"]),
			"look": (first_item[0] as Dictionary).get("look", []) if not first_item.is_empty() else [],
			"words": tr("LEVEL_COINS_XP_AND") % [coll["name"], lvl, int(reward["coins"]), int(reward["xp"]), prize],
			"gains": gains}
		var double := game.offers.double_action(gains)   # (watch an ad: its coins and XP again)
		if not double.is_empty():
			card["action"] = double
		game.tell(card)
		game.record("trade_collection", coll_id)
		game.collections_changed.emit()
		game.queue_save()
		return true
	return false


## One roll for a collectible from a set, outside harvests (no pity). Returns the item name or "".
func roll_collectible(coll: Dictionary, chance: float, index := -1) -> String:
	if coll.is_empty() or not game.drops_enabled or not Release.on("collections") \
			or not game.rolls.roll("set_collectible", chance):
		return ""
	var item_id := pick_item(coll)
	owned[item_id] = int(owned.get(item_id, 0)) + 1
	game.collections_changed.emit()
	announce(item_id)
	var text: String = tr("FOUND") + str(item_names[item_id])
	if index >= 0:
		game.found.emit(index, text, rarity_of(item_id))
	else:
		game.message.emit(tr("COLLECTION") % [text, coll["name"]])
		last_found = item_id   # (found on a thing: its collect says where, Game.collect)
	return item_names[item_id]


## A collection's item found (one more held): told as a card (HudMoments). The first ever of it, or a rare one,
## is the congratulations card in the middle; one seen before slides up small, the same ones in a swipe as one
## card with their count. The item is already held: the card only tells it (never gives it again).
func announce(item_id: String) -> void:
	var first := int(owned.get(item_id, 0)) == 1
	var big := first or rarity_of(item_id) == "rare"
	var coll := str(item_collection.get(item_id, ""))
	game.tell({"big": big, "title": tr("MOMENT_CONGRATS") if big else str(item_names.get(item_id, item_id)),
		"name": str(item_names.get(item_id, item_id)), "count": 1, "look": item_looks.get(item_id, []),
		"words": tr("MOMENT_COLLECTION_ITEM") % coll if coll != "" else "", "merge": "coll:" + item_id,
		"sound": "find_" + rarity_of(item_id) if big else "collect_soft"})


## How rare a collection's item is ("common", "uncommon", "rare").
func rarity_of(item_id: String) -> String:
	return str(item_rarity.get(item_id, "common"))


## A collection to roll on a plow: the set of the crop that was there, or one for a crop you can grow.
func plow_collection(old_crop: String) -> Dictionary:
	if collection_of_crop.has(old_crop):
		return collection_of_crop[old_crop]
	var pool: Array = []
	for coll in collections:
		for c in coll.get("crops", []):
			if game.crops.has(c) and int(game.crops[c]["unlock_level"]) <= game.level():
				pool.append(coll)
				break
	return pool[game.rng.randi_range(0, pool.size() - 1)] if not pool.is_empty() else {}
