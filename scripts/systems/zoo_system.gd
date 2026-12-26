class_name ZooSystem
extends GameSystem
## The animals that are never sold, of the homes of wild ones (data/zoo.json, by building): the Zoo (owner, 24 Dec)
## and the Winter and Savanna Habitats (owner, 25 Dec). A harvest now and then brings a wolf, a moose or a bear, on the
## ice a walrus or a polar bear, on the savanna a hippo or an elephant (the FarmVille Zoo's own chance of a new
## animal), and each size the home grows to brings more, once a farm. They arrive in the Barn as a baby does
## (RewardRules), to be put in their home. Reached as `Game.zoo`.

const DATA := "res://data/zoo.json"
const SOURCE := "zoo"     # not-ui (its row in data/rewards.json)
const SPECIAL := "zoo"    # not-ui (the catalog's `special` of such a home)

const SAYS := ["came", "odds", "more", "all"]   # not-ui (what a home has `words` for)

var data := {}
var grown := {}   # a home's id -> the biggest size whose animals have come


func _init(owner: GameState) -> void:
	super(owner)
	game.building_upgraded.connect(func(uid: int, _level: int) -> void: _grew(game.object_by_uid(uid)))


func load_data() -> void:
	data = DataFile.read(DATA)


func reset() -> void:
	grown.clear()


func save_to(save: Dictionary) -> void:
	for home in homes():
		save[str(of(home)["saved"])] = int(grown.get(home, 0))


func load_from(save: Dictionary) -> void:
	for home in homes():
		grown[home] = int(save.get(str(of(home)["saved"]), 0))


## The homes of wild animals, by id.
func homes() -> Array:
	return data.keys().filter(func(id: String) -> bool: return data[id] is Dictionary)


## The families of the animals that live in them (AnimalRig's): the tests hold every wild animal to its rules by it.
func families() -> Array[String]:
	var out: Array[String] = []
	for home: String in homes():
		for id: String in game.item_data(home).get("holds", []):
			var family := str(game.item_data(id).get("family", ""))
			if not family in out:
				out.append(family)
	return out


## Home `id`'s rules ({} for any other building).
func of(id: String) -> Dictionary:
	return data.get(id, {}) as Dictionary


## What home `id` says (`which` of its `words`): a key of locale/strings.csv.
func words(id: String, which: String) -> String:
	assert(which in SAYS)
	return str((of(id)["words"] as Dictionary)[which])


## The animals that come when home `id` reaches size `level` ([] for none).
func come_at(id: String, level: int) -> Array:
	return (of(id).get("grown", {}) as Dictionary).get(str(level), [])


## The odds that a harvest of home `id` brings an animal, as they are rolled (VIP counted).
func odds(id: String) -> float:
	return game.rolls.odds(str(of(id)["roll"]), Balance.f("specials.zoo_chance"))


## Home `b` was collected: now and then an animal comes.
func collected(b: Dictionary) -> void:
	var rules := of(str(b["id"]))
	if not game.drops_enabled or not game.rolls.roll(str(rules["roll"]), Balance.f("specials.zoo_chance")):
		return
	var kinds: Dictionary = rules.get("comes", {})
	var k := RollSystem.weighted_index(game.rng, kinds.values())
	if k >= 0:
		_come(b, str(kinds.keys()[k]))


## Home `b` stands at a new size: the animals of every size up to it that have not come yet.
func _grew(b: Dictionary) -> void:
	if game.special_of(b) != SPECIAL:
		return
	var id := str(b["id"])
	while int(grown.get(id, 0)) < game.level_of(b):
		var come := come_at(id, int(grown.get(id, 0)) + 1)
		if not come.all(func(one: String) -> bool: return game.rewards.allowed(one, SOURCE)):
			return   # (one that may not come yet, by the release: not counted as come)
		grown[id] = int(grown.get(id, 0)) + 1
		for one: String in come:
			_come(b, one)


## `id` comes to home `b`: said, and shown on it as a find.
func _come(b: Dictionary, id: String) -> void:
	var went := game.rewards.give(SOURCE, id)
	if went == "":
		return
	game.message.emit(game.storage.welcome_words(words(str(b["id"]), "came"), id, went))
	game.found_on.emit(int(b["uid"]), str(game.item_data(id)["name"]), "rare")
