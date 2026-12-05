class_name RewardRules
extends GameSystem
## Where rewards come from, and the rules each source obeys (owner, 5 Dec: "a global system and rules will be a
## lot cleaner"): one table (data/rewards.json) and one door. Every thing handed to the player passes through
## `give(source, id)`; nothing else calls BarnStorage.welcome. A source's gates (in the release, unlocked, an
## ordinary coin thing) are checked here once, not in each system, and a thing that fails them is skipped or paid
## as its price, as its source says. Whether a source's harvests roll the surprise drops, and the cap that limits it,
## are its row too. Reached as `Game.rewards`. (The rules sweep, tools/rules_sweep.gd, checks the table.)

const DATA := "res://data/rewards.json"
const PAID := "paid"          # give(): the thing failed its gates and its price was paid instead
const GATES := ["release", "unlocked", "coin_bought"]   # not-ui: what a source's `gates` may name
const ELSE := ["skip", "price"]                        # not-ui: what its `else` may be

var sources := {}


func load_data() -> void:
	sources = DataFile.read(DATA).get("sources", {})


## Source `source`'s row ({} and an error for one the table does not have: every source must be listed).
func rule(source: String) -> Dictionary:
	if not sources.has(source):
		push_error("RewardRules: no source %s in %s" % [source, DATA])
		return {}
	return sources[source]


## Whether thing `id` may be given by `source`: every gate of its row passed.
func allowed(id: String, source: String) -> bool:
	var it := game.item_data(id)
	for gate: String in rule(source).get("gates", []):
		match gate:
			"release":
				if not Release.has(id):
					return false
			"unlocked":
				if int(it.get("unlock_level", 1)) > game.level():
					return false
			"coin_bought":
				if it.get("limited", false) or int(it.get("gem_cost", 0)) > 0:
					return false
	return true


## Gives thing `id` from `source` (with `keep`, its own fields): to the Barn, or the inbox when the Barn is full
## (BarnStorage.BARN / INBOX). A thing its source may not give is skipped ("") or paid as its price (PAID), as the
## source's `else` says.
func give(source: String, id: String, keep := {}) -> String:
	if not allowed(id, source):
		if str(rule(source).get("else", "skip")) != "price":
			return ""
		var price := instead(id)
		if price[0] == "gems":
			game.add_gems(int(price[1]))
		else:
			game.add_coins(int(price[1]))
		return PAID
	return game.storage.welcome(id, keep)


## Thing `id`'s price as a prize: gems for a gem thing, coins for a coin one.
func instead(id: String) -> Array:
	var it := game.item_data(id)
	if int(it.get("gem_cost", 0)) > 0:
		return ["gems", int(it["gem_cost"])]
	return ["coins", maxi(int(it.get("cost", 0)), 1)]


## Whether `source`'s harvests roll the surprise drops (golden and super harvests, bonus XP, a bird).
func luck(source: String) -> bool:
	return bool(rule(source).get("luck", false))


## The Balance number that caps `source` (0 when it has none).
func cap(source: String) -> int:
	var key := str(rule(source).get("cap", ""))
	return Balance.i(key) if key != "" else 0
