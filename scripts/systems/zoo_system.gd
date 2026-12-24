class_name ZooSystem
extends GameSystem
## The Zoo's animals that are never sold (data/zoo.json; owner, 24 Dec): a harvest now and then brings a wolf, a moose
## or a bear (the FarmVille Zoo's own chance of a new animal), and each size the Zoo grows to brings its big cats,
## once a farm. They arrive in the Barn as a baby does (RewardRules), to be put in the Zoo. Reached as `Game.zoo`.

const DATA := "res://data/zoo.json"
const SOURCE := "zoo"     # not-ui (its row in data/rewards.json)
const SPECIAL := "zoo"    # not-ui (the catalog's `special`)
const CHANCE := "specials.zoo_chance"

var data := {}
var grown := 0   # the biggest size whose cats have come


func _init(owner: GameState) -> void:
	super(owner)
	game.building_upgraded.connect(func(uid: int, _level: int) -> void: _grew(game.object_by_uid(uid)))


func load_data() -> void:
	data = DataFile.read(DATA)


func reset() -> void:
	grown = 0


func save_to(save: Dictionary) -> void:
	save["zoo_grown"] = grown


func load_from(save: Dictionary) -> void:
	grown = int(save.get("zoo_grown", 0))


## The cats of a Zoo's size `level` ([] for none).
func cats(level: int) -> Array:
	return (data.get("grown", {}) as Dictionary).get(str(level), [])


## The odds that a harvest brings an animal, as they are rolled (VIP counted).
func odds() -> float:
	return game.rolls.odds("zoo", Balance.f(CHANCE))


## Zoo `b` was collected: now and then an animal comes.
func collected(b: Dictionary) -> void:
	if not game.drops_enabled or not game.rolls.roll("zoo", Balance.f(CHANCE)):
		return
	var kinds: Dictionary = data.get("comes", {})
	var k := RollSystem.weighted_index(game.rng, kinds.values())
	if k >= 0:
		_come(b, str(kinds.keys()[k]))


## Zoo `b` stands at a new size: the cats of every size up to it that have not come yet.
func _grew(b: Dictionary) -> void:
	if game.special_of(b) != SPECIAL:
		return
	while grown < game.level_of(b):
		if not cats(grown + 1).all(func(id: String) -> bool: return game.rewards.allowed(id, SOURCE)):
			return   # (one that may not come yet, by the release: not counted as come)
		grown += 1
		for id: String in cats(grown):
			_come(b, id)


## `id` comes to Zoo `b`: said, and shown on it as a find.
func _come(b: Dictionary, id: String) -> void:
	var went := game.rewards.give(SOURCE, id)
	if went == "":
		return
	game.message.emit(game.storage.welcome_words("CAME_TO_ZOO", id, went))
	game.found_on.emit(int(b["uid"]), str(game.item_data(id)["name"]), "rare")
