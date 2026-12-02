class_name Requirements
extends RefCounted
## What something needs beyond its price: declared in the data as `requires`, one entry per kind of need, so
## an item, a building's next size or a land step can ask for anything the game tracks:
##   {"level": 20}                 reach a farm level (for a size or a land step; an item has unlock_level)
##   {"finds": {"gopher": 1}}      own at least one of a family found while farming (Game.finds)
##   {"owned": {"beehive": 1}}     have a building on the farm
##   {"mastery": {"wheat": 2}}     earn stars on a crop, tree, animal or flower
##   {"stars": {"chicken_coop": 4}} earn stars in all on a group: crops, flowers, trees, animals, all, or a
##                                 home's own animals (MasterySystem.in_group)
## needs() gives every need with its progress (for checklists); the first unmet one is what a purchase or an
## upgrade is refused with. A new kind of need is one branch in _progress and a string.
## docs/PROGRESSION.md: which upgrade asks for what, and why.


const SENTENCES := {"level": "REQ_LEVEL", "finds": "REQ_FINDS", "owned": "REQ_OWNED", "mastery": "REQ_MASTERY",
	"stars": "REQ_STARS"}
const HINTS := {"level": "REQ_HINT_LEVEL", "finds": "REQ_HINT_FINDS", "owned": "REQ_HINT_OWNED",
	"mastery": "REQ_HINT_MASTERY", "stars": "REQ_HINT_STARS"}
const GROUPS := {"all": "STARS_ALL", "crops": "STARS_CROPS", "flowers": "STARS_FLOWERS", "trees": "STARS_TREES",
	"animals": "STARS_ANIMALS"}


## Every need of the item `id`: [{text, ok, hint}] (empty when it needs nothing).
static func list(game: GameState, id: String) -> Array[Dictionary]:
	return needs(game, game.item_data(id).get("requires", {}))


## Every need in a `requires` record: [{text, ok, hint}].
static func needs(game: GameState, req: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for kind: String in req:
		if not SENTENCES.has(kind):
			continue
		var wants: Dictionary = req[kind] if req[kind] is Dictionary else {"": req[kind]}
		for what: String in wants:
			var need := int(wants[what])
			var have := _progress(game, kind, what)
			out.append({
				"ok": have >= need,
				"text": TranslationServer.translate(SENTENCES[kind]) % _words(
					kind,
					need,
					_name_of(game, kind, what),
					have
				),
				"hint": TranslationServer.translate(HINTS[kind]),
				"kind": kind,
				"what": what,   # (the thing it names, "" for a level: a Go can take the player there)
			})
	return out


## The first need of the item `id` not yet met ({} if all are).
static func first_unmet(game: GameState, id: String) -> Dictionary:
	return first_unmet_of(game, game.item_data(id).get("requires", {}))


## The first need in a `requires` record not yet met ({} if all are).
static func first_unmet_of(game: GameState, req: Dictionary) -> Dictionary:
	for r in needs(game, req):
		if not r["ok"]:
			return r
	return {}


## The values a need's sentence is filled with (see strings REQ_*).
static func _words(kind: String, need: int, name: String, have: int) -> Array:
	match kind:
		"finds", "stars":
			return [need, name, mini(have, need), need]
		"mastery":
			return [need, name]
		"level":
			return [need]
	return [name]


static func _progress(game: GameState, kind: String, what: String) -> int:
	match kind:
		"level":
			return game.level()
		"finds":
			return game.finds.total(what)
		"owned":
			return game.buildings.owned(what)
		"mastery":
			return game.mastery.stars(what)
		"stars":
			return game.mastery.stars_in(what)
	return 0


static func _name_of(game: GameState, kind: String, what: String) -> String:
	match kind:
		"finds":
			return str(game.finds.families.get(what, {}).get("name", what)).to_lower()
		"level":
			return ""
		"stars":
			if GROUPS.has(what):
				return TranslationServer.translate(GROUPS[what])
			return TranslationServer.translate("STARS_HOME") % str(game.item_data(what).get("name", what))
	return str(game.item_data(what).get("name", what))
