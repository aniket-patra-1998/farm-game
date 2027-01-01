class_name MysterySystem
extends GameSystem
## Mystery Eggs and the Mystery Box: weighted prize draws.
## Part of the game state: reached as `Game.mystery`; shared state is on `game`.


# A prize is uncommon, rare, legendary when its share of the weights is under these.
const EGG_HOME := "mystery_eggs"   # not-ui (the role of the home whose animals lay them)
const RARE_SHARES: Array[float] = [0.3, 0.12, 0.04]

const RARE_EGG := "rare"           # not-ui (the Rare Mystery Egg's key among data/mystery_eggs.json's colours)
const THINGS := ["chicken", "item"]   # not-ui: the prizes that are a thing to place (RewardRules gives them)

var mystery_eggs := {}             # egg colour -> count
var egg_fates := {}                # egg colour -> the limited animals waiting in eggs of it (item ids, oldest first)
var last_rarity := "common"        # how rare the prize last opened was (the reveal reads it)
var egg_data := {}                 # data/mystery_eggs.json
var box_data := {}                 # data/mystery_box.json


func _init(owner: GameState) -> void:
	super(owner)


func load_data() -> void:
	egg_data = game.read_json("res://data/mystery_eggs.json")
	box_data = game.read_json("res://data/mystery_box.json")


func reset() -> void:
	mystery_eggs = {}
	egg_fates = {}


func save_to(data: Dictionary) -> void:
	data["mystery_eggs"] = mystery_eggs
	data["egg_fates"] = egg_fates


func load_from(data: Dictionary) -> void:
	mystery_eggs = int_map(data.get("mystery_eggs", {}))
	egg_fates = {}
	var kept: Dictionary = data.get("egg_fates", {}) if data.get("egg_fates", {}) is Dictionary else {}
	for colour: String in kept:
		var ids: Array[String] = []
		for id: Variant in kept[colour] if kept[colour] is Array else []:
			if game.items.has(str(id)):
				ids.append(str(id))
		if not ids.is_empty():
			egg_fates[colour] = ids


## The showcase: a Mystery Egg of every colour waiting to be opened.
func showcase() -> void:
	for colour: String in egg_data.get("colours", {}):
		mystery_eggs[colour] = maxi(int(mystery_eggs.get(colour, 0)), 1)


## Mystery Egg chance grows with the chickens inside; colour follows the breeds there.
func roll_mystery_egg(coop: Dictionary) -> String:
	if not game.drops_enabled or egg_data.is_empty():
		return ""
	var chickens := 0
	var inside := game.merges.of_role(coop, EGG_HOME)
	for id: String in inside:
		chickens += 0 if game.is_one_each(coop, id) else int(inside[id])
	var chance := minf(
		float(egg_data.get("max_chance", 0.4)),
		chickens * float(egg_data.get("chance_per_chicken", 0.005))
	)
	if not game.rolls.roll("mystery_egg", chance):
		return ""
	return colour_of(coop)


## The colour of an egg laid in `coop`: by the breeds there, likelier the more of one.
func colour_of(coop: Dictionary) -> String:
	var inside := game.merges.of_role(coop, EGG_HOME)
	var k := RollSystem.weighted_index(game.rng, inside.values())
	return game.item_data(inside.keys()[k]).get("breed", "white") if k >= 0 else "white"


## `n` more Mystery Eggs of `colour` to open.
func add_eggs(colour: String, n: int) -> void:
	mystery_eggs[colour] = int(mystery_eggs.get(colour, 0)) + n
	game.inventory_changed.emit()


## A Coop gave a Mystery Egg (by `roll_mystery_egg`): now and then a rare one, and now and then with one of the
## Coop's limited animals in it (LimitedSystem; decided now, shown when it is opened). Kept; returns its colour,
## "" when the Coop gave none.
func find_egg(coop: Dictionary) -> String:
	var colour := roll_mystery_egg(coop)
	if colour == "":
		return ""
	var rare: bool = egg_data["colours"].has(RARE_EGG) and game.limited.rare_find()
	if rare:
		colour = RARE_EGG
	mystery_eggs[colour] = int(mystery_eggs.get(colour, 0)) + 1
	var limited := game.limited.found_at({"id": coop["id"], "inside": game.merges.of_role(coop, EGG_HOME)}, rare)
	if limited != "":
		var waiting: Array = egg_fates.get(colour, [])
		waiting.append(limited)
		egg_fates[colour] = waiting
	return colour


## Opens one Mystery Egg of a colour. Returns the prize text, or "" if none held.
func open_mystery_egg(colour: String) -> String:
	if int(mystery_eggs.get(colour, 0)) <= 0:
		return ""
	mystery_eggs[colour] = int(mystery_eggs[colour]) - 1
	var won := _weighted_prize(egg_data["colours"][colour]["prizes"], "mystery_egg")
	last_rarity = rarity_of_prize(egg_data["colours"][colour]["prizes"], won)
	var waiting: Array = egg_fates.get(colour, [])
	if not waiting.is_empty():
		won = ["item", str(waiting.pop_front())]   # (a limited animal was in this one)
		last_rarity = "legendary"   # not-ui
		if waiting.is_empty():
			egg_fates.erase(colour)
	var text := give_prize(won, "mystery_egg")
	game.record("open_egg", colour)
	game.message.emit("%s: %s" % [egg_data["colours"][colour]["name"], text])
	game.inventory_changed.emit()
	game.queue_save()
	return text


func give_prize(prize: Array, source: String) -> String:
	if str(prize[0]) in THINGS and not game.rewards.allowed(str(prize[1]), source) \
			and str(game.rewards.rule(source).get("else", "")) == "price":
		prize = game.rewards.instead(str(prize[1]))   # (a thing its source may not give: its price instead)
	var kind: String = prize[0]
	match kind:
		"coins":
			game.add_coins(int(prize[1]))
		"xp":
			game.add_xp(int(prize[1]))
		"gems":
			game.add_gems(int(prize[1]))
		"chicken", "item":
			# (a prize to place arrives as every new thing does: the Barn, or the inbox when it is full)
			var went := game.rewards.give(source, str(prize[1]))
			if went == "":
				return ""
			return tr("PRIZE_IN_BARN" if went == BarnStorage.BARN else "PRIZE_IN_INBOX") % game.item_data(prize[1])["name"]
		"materials":
			var got: Array[String] = []
			for k in int(prize[1]):
				var m := game.daily.pick_part()
				game.daily.add_part(m, 1)
				got.append(GameState.part_names[m])
			return ", ".join(PackedStringArray(got))
		"unwither":
			game.add_unwithers(int(prize[1]))
		"farmhand":
			game.farmhands += int(prize[1])
		"arborist":
			game.arborists += int(prize[1])
		"gardener":
			game.gardeners += int(prize[1])
		"fertilizer":
			game.fertilizer_bags += int(prize[1])
		"fuel":
			game.vehicles.add_fuel(int(prize[1]))
		"fertilize_all":
			game.fertilize_alls += int(prize[1])
		_:
			return ""
	return prize_words(prize)


## A prize ([kind, amount or item]) in words ("3 gems", "a Cow"), for the prize itself and the reward lines.
static func prize_words(prize: Array) -> String:
	var n := int(prize[1]) if str(prize[0]) not in ["chicken", "item"] else 1
	match str(prize[0]):
		"chicken", "item":
			return TranslationServer.translate("A_THING") % str(Game.item_data(str(prize[1])).get("name", prize[1]))
		"coins":
			return TranslationServer.translate("SOCIAL_COINS") % n
		"xp":
			return TranslationServer.translate("XP_3") % n
		"gems":
			return TranslationServer.translate("GEMS_N") % n
		"unwither":
			return TranslationServer.translate("UNWITHER") % n
		"farmhand":
			return TranslationServer.translate("FARMHAND_2") % n
		"arborist":
			return TranslationServer.translate("ARBORIST_2") % n
		"gardener":
			return TranslationServer.translate("GARDENER_N") % n
		"fertilizer":
			return TranslationServer.translate("FERTILIZER_2") % n
		"fuel":
			return TranslationServer.translate("SOCIAL_FUEL") % n
		"fertilize_all":
			return TranslationServer.translate("FERTILIZE_ALL") % n
		"materials":
			return TranslationServer.translate("MATERIALS_N") % n
	return ""


## How rare a prize is among the prizes it was drawn from, by its share of their weights: the reveal's colours.
static func rarity_of_prize(prizes: Array, prize: Array) -> String:
	var total := 0
	for p: Array in prizes:
		total += int(p[2])
	var share := float(prize[2]) / maxi(total, 1)
	if share < RARE_SHARES[2]:
		return "legendary"
	if share < RARE_SHARES[1]:
		return "rare"
	return "uncommon" if share < RARE_SHARES[0] else "common"


## Picks one prize from a weighted list: [kind, amount or item, weight].
func _weighted_prize(prizes: Array, source: String) -> Array:
	# (only what the source may give: a box or an egg never holds what the game does not sell; RewardRules)
	var real := prizes.filter(func(p: Array) -> bool:
		return not (str(p[0]) in THINGS) or game.rewards.allowed(str(p[1]), source))
	if real.is_empty():
		real = prizes
	var k := RollSystem.weighted_index(game.rng, real.map(func(p: Array) -> int: return int(p[2])))
	return real[k] if k >= 0 else real[-1]



## FarmVille's Mystery Box: bought with premium currency, opens into one random prize.
## Some things (the Donkey) come only from here.
func buy_mystery_box() -> String:
	if box_data.is_empty() or not game.spend_gems(
		int(box_data.get("gem_cost", Balance.i("mystery.mystery_box_gem_cost")))
	):
		return ""
	return _open_box()


## A Mystery Box given, not bought (today's jobs' bonus): opens as a bought one does. "" when there is no box.
func gift_box() -> String:
	return "" if box_data.is_empty() else _open_box()


func _open_box() -> String:
	var won := _weighted_prize(box_data["prizes"], "mystery_box")
	last_rarity = rarity_of_prize(box_data["prizes"], won)
	var text := give_prize(won, "mystery_box")
	game.record("open_box", "mystery_box")
	game.message.emit(tr("MYSTERY_BOX_2") % text)
	game.inventory_changed.emit()
	game.objects_updated()
	game.queue_save()
	return text
