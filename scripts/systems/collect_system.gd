class_name CollectSystem
extends GameSystem
## Collecting what is ready from an animal, tree, bloom or home (FarmVille's way: coins and mastery, never XP;
## the surprise drops are the crops': RewardRules' "collect" row), with everything a collect sets
## off: mastery for everyone inside, a bloom's bulbs, a home's specials and young growing up, a young one becoming
## an adult, the feed it was given used up, a tree's feed find and a collectible, and its produce for crafting
## (milk, eggs, apples, roses: CraftingSystem.roll_produce). A collectible is said on the thing itself, in its
## rarity's colours (`Game.found_on`). Reached as `Game.collecting`; `Game.collect` asks it.

## The specials of the homes that hold plants (an Orchard's trees, a Bloom Garden's blooms): the weather they
## loved pays for the share of them that had it (WeatherEffects.loved_inside).
const PLANT_HOMES := ["saplings", "blooms"]   # not-ui


## Returns {"coins", "xp", "drop", "drop_text", "name", "part"} or {} if nothing was ready. A home whose baskets hold
## more than one round (a merged home) gives every round that waits, each as a collect of its own for goals, mastery and
## luck alike: three visits saved up are worth three visits. The building parts the later rounds found are said with the
## `extras` (a drop says itself as it is found: Game.found_on).
func collect(uid: int) -> Dictionary:
	var obj := game.object_by_uid(uid)
	if obj.is_empty() or not game.is_ready(obj) or game.wear.stopped(obj):
		return {}   # (worn out: nothing until it is repaired, docs/WEAR.md)
	var waiting := game.rounds_ready(obj)
	var cycle := game.cycle_of(obj)
	var began := int(obj["t"])
	var got := {}
	for k in waiting:
		obj["t"] = began + k * cycle   # (the round that began then: fed by what fed it)
		var more := _round(uid, obj)
		if got.is_empty():
			got = more
			continue
		for key: String in ["coins", "xp", "crated"]:
			got[key] = int(got[key]) + int(more[key])
		var extras: Array = got["extras"]
		extras.append_array(more["extras"])
		if str(more["part"]) != "":
			extras.append("+1 " + GameState.part_names[more["part"]])
	var def := game.building_def(str(obj["id"]))
	if def != null and waiting < def.rounds():
		obj["t"] = began + waiting * cycle   # (the next round goes on)
	else:
		obj["t"] = game.now()   # (full baskets: nothing more came in)
	game.feeds.after_collect(obj)   # a meal lasts FarmVille's cycle: it may still feed the cycles ahead
	game.objects_updated(uid)
	return got


## One round of `obj`, the one that began at its `t`.
func _round(uid: int, obj: Dictionary) -> Dictionary:
	# FarmVille: collecting pays game.coins and game.mastery, never XP (an animal or tree gave its XP once, when bought);
	# only a bonus drop adds XP.
	# Fed or hungry, and touching its own kind.
	var earned := roundi(game.object_payout(obj).x * game.feeds.coin_multiplier(obj) * game.adjacency.coin_multiplier(obj)
		* game.wear.goods_factor(obj))
	var loved := ""
	var loved_share := 1.0
	var kind := game.kind_of(obj)
	if kind == "tree" or kind == "bloom":   # (grown through the weather it loves, it gives more: WeatherEffects)
		loved = game.weather_fx.loved(kind + "s", str(game.item_data(obj["id"]).get("family", "")),
			int(obj.get("t", game.now())), game.now())
	elif game.special_of(obj) in PLANT_HOMES:   # (an Orchard, a Bloom Garden: for the share inside that had it)
		var had := game.weather_fx.loved_inside(obj)
		loved = str(had["state"])
		loved_share = float(had["share"])
	if loved != "":
		earned = roundi(earned * (1.0 + Balance.f("weather.loved_bonus") * loved_share))
	game.feeds.rare_boost = game.feeds.rare_multiplier(obj)
	var gained := 0
	# (The surprise drops are the crops' (RewardRules' "collect": no luck): collecting rolls FarmVille's collectible.)
	var drop := game.drops.roll_drop("", 0) if game.rewards.luck("collect") else {}
	match drop.get("type", ""):
		"golden":
			earned *= Balance.i("economy.golden_coin_multiplier")
			gained += Balance.i("economy.golden_xp")
		"super_harvest":
			earned *= Balance.i("economy.super_harvest_multiplier")
		"bonus_xp":
			gained += Balance.i("economy.bonus_xp")
	if not drop.is_empty():
		game.found_on.emit(uid, str(drop["text"]), str(drop["rarity"]))   # (said on the thing, in its rarity's colours)
	var crated := game.orders.take_collect(obj, earned)   # (what started orders need goes to their crates, not sold)
	earned -= crated
	game.add_coins(earned)
	game.rescued = false   # earned by farming: a later stuck farm may be rescued again
	game.add_xp(gained)
	game.record("collect", str(obj["id"]))
	var part := game.daily.roll_part()
	var extras: Array[String] = []
	var name_before: String = game.item_data(obj["id"])["name"]
	# Every animal, tree or bloom harvested earns its own game.mastery, loose or living in a home.
	if game.is_home(obj):
		var inside: Dictionary = obj.get("inside", {})
		for id in inside:
			game.mastery.add_harvest(id, int(inside[id]))
	else:
		game.mastery.add_harvest(obj["id"], 1)
	var produce := game.crafting.roll_produce(obj)   # (milk, eggs, apples, roses... for crafting)
	for ingredient: String in produce:
		extras.append(tr("PRODUCE_FOUND") % [int(produce[ingredient]), game.name_of(ingredient)])
	if game.kind_of(obj) == "bloom":
		extras.append_array(game.nurture.from_bloom(obj))
	if game.is_home(obj):
		extras.append_array(game.specials.building_specials(obj))
		extras.append_array(game.specials.grow_up_inside(obj))
	else:
		var adult := game.specials.grows_into(obj["id"])
		if adult != "":
			obj["id"] = adult
			game.message.emit(tr("YOUR_GREW_UP_INTO_A") % [name_before.to_lower(), game.item_data(adult)["name"].to_lower()])
			extras.append(tr("GREW_UP"))
	game.feeds.rare_boost = 1.0
	var coll_find := ""
	game.collectibles.last_found = ""
	if game.kind_of(obj) == "tree":
		var fruit := game.feeds.roll_tree()
		if fruit != "":
			extras.append(tr("FOUND_FEED") % game.feeds.feed_name(fruit))
		coll_find = game.collectibles.roll_collectible(
			game.collectibles.tree_collection,
			Balance.f("economy.animal_collectible_chance")
		)
	elif game.kind_of(obj) == "animal" or game.is_home(obj):
		coll_find = game.collectibles.roll_collectible(
			game.collectibles.animal_collection,
			Balance.f("economy.animal_collectible_chance")
		)
	if coll_find != "":
		game.found_on.emit(uid, tr("FOUND") + coll_find, game.collectibles.rarity_of(game.collectibles.last_found))
	if drop.get("type", "") == "golden":
		game.record("golden_find", str(obj["id"]))
		game.tell({"title": tr("GOLDEN_COLLECTION_X_COINS") % Balance.i("economy.golden_coin_multiplier"),
			"picture": str(obj["id"]), "merge": "golden"})
	elif drop.get("type", "") == "bird":
		game.message.emit(tr("A_LANDED_ON_YOUR_FARM_COLLECTION") % [drop["name"].to_lower(), drop["collection"]])
	return {"coins": earned, "xp": gained, "drop": drop.get("type", ""),
		"drop_text": drop.get("text", ""), "name": name_before, "part": part, "extras": extras, "loved": loved,
		"loved_share": loved_share, "crated": crated}
