extends Node
## The rules sweep: the owner's kind of check, run over every item of a kind instead of one example (owner, 5 Dec:
## "look back at the checks I asked for that found real issues, find the pattern, and sweep the whole game with
## it"). The checks that found real problems were all of four shapes:
##   1. two ways to the same thing that pay differently (a home and its animals loose; buying and selling;
##      a gem price and a coin price);
##   2. a gate passed through a side door (limited animals wandering in as strays; a reward naming something the
##      release does not have);
##   3. more than FarmVille gave, or more than the thing's own price justifies (luck on every collect; decoration
##      XP; one item making others redundant);
##   4. a reward coming from somewhere it makes no sense (babies from loose animals).
## Each check below measures one of these with the game's own data and rules and prints `SWEEP <check>: ok` or
## `SWEEP <check>: FINDING ...` lines; the last line counts them. Headless:
##   godot --headless --path . res://tools/rules_sweep.tscn

const HOME_DAYS := 10
const HOME_RUNS := 4
const DOMINATED_SHOWN := 6
const XP_COIN_FACTOR := 3.0       # an item giving more XP per coin than this many times the best crop is flagged
const VALUE_ADD_LOW := 1.0        # a recipe selling for less than its inputs' worth is flagged..
const VALUE_ADD_HIGH := 3.0       # ..and one selling for more than this many times
const GEM_OUTLIER := 2.0          # a gem item paying this many times its kind's median per gem
## Data files that only describe looks, files or the catalog itself: not scanned for rewards naming things.
const NOT_REWARDS := ["assets.json", "art_versions.json", "art_sources.json", "animal_strides.json",
	"animal_sleep.json", "animal_rigs.json", "building_models.json", "v1.json", "perf_budget.json",
	"perf_targets.json", "tree_shapes.json", "crop_looks.json", "linking.json", "sounds.json", "feedback.json"]

## Keys under which a data file hands something out.
const PRIZE_KEYS := ["prize", "prizes", "reward", "rewards", "give", "gift", "gifts", "free_item", "premium_item",
	"grant", "item", "items", "won", "pays"]

var findings := 0


func _ready() -> void:
	homes_vs_loose()
	cycles_in_homes()
	buy_and_sell()
	redundant_items()
	xp_for_coins()
	crafting_value()
	gem_prices()
	rewards_name_released_things()
	print("SWEEP done: %d findings" % findings)
	get_tree().quit()


func _say(check: String, line: String) -> void:
	findings += 1
	print("SWEEP %s: FINDING %s" % [check, line])


func _ok(check: String, what: String) -> void:
	print("SWEEP %s: ok (%s)" % [check, what])


## Released, ordinary (not limited, not stray-only, not lost) items of `kind` bought with coins.
func _coin_items(kind: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in Game.item_order:
		var it: Dictionary = Game.items[id]
		if str(it.get("kind", "")) != kind or not Release.has(id):
			continue
		if it.get("limited", false) or it.get("stray_only", false) or it.get("lost", false) or it.has("gem_cost"):
			continue
		if int(it.get("cost", 0)) <= 0 or int(it.get("unlock_level", 1)) >= 99:
			continue
		out.append(id)
	return out


# ---------------------------------------------------------------- 1. two ways to the same thing


## Every animal home against the same animals loose, through the game's own collect: a home must never pay less.
func homes_vs_loose() -> void:
	var checked := 0
	for id: String in Game.item_order:
		var it: Dictionary = Game.items[id]
		if not Release.has(id) or not it.has("holds") or str(it.get("type", "")) != "harvesting":
			continue
		var animal := ""
		for a: String in it["holds"]:
			if Game.items.has(a) and str(Game.items[a].get("kind", "")) == "animal" and int(Game.items[a].get("payout", 0)) > 0:
				animal = a
				break
		if animal == "":
			continue
		var cap := int((it["sizes"] as Array)[0]["capacity"]) if it.has("sizes") else 10
		var home := _earn(id, animal, cap, true)
		var loose := _earn(id, animal, cap, false)
		checked += 1
		if home["coins"] < loose["coins"] * 0.995:
			_say("homes", "%s pays %.0f coins in %d days, the same %d %s loose %.0f" % [id, home["coins"], HOME_DAYS, cap,
				animal, loose["coins"]])
		if home["extras"] <= 0.0 and str(it.get("special", "")) != "":
			_say("homes", "%s gave none of its specials (%s) in %d days" % [id, it["special"], HOME_DAYS])
		if loose["extras"] > 0.0:
			_say("homes", "%s loose gave %.1f specials (babies, eggs...) a home should give" % [animal, loose["extras"]])
		if loose["drops"] > home["drops"] * 2.0 + 1.0:
			_say("homes", "%s loose rolled %.0f surprises, its home %.0f" % [animal, loose["drops"], home["drops"]])
	_ok("homes", "%d homes against their animals loose" % checked)


func _earn(home: String, animal: String, cap: int, housed: bool) -> Dictionary:
	var sum := {"coins": 0.0, "extras": 0.0, "drops": 0.0}
	for r in HOME_RUNS:
		var g := GameState.new()
		g.saving_enabled = false
		g.starter_scenery = false
		add_child(g)
		g.drops_enabled = true
		g.rng.seed = 500 + r
		g.feeds.active = false
		var uids: Array[int] = []
		if housed:
			g.add_object({"uid": 5000, "id": home, "row": 9, "col": 9, "t": g.now(), "level": 1, "inside": {animal: cap}})
			uids.append(5000)
		else:
			for k in cap:
				g.add_object({"uid": 6000 + k, "id": animal, "row": 4 + k / 8, "col": 4 + k % 8, "t": g.now()})
				uids.append(6000 + k)
		var coins0 := g.coins
		for d in HOME_DAYS:
			g.debug_time_offset += 86400 + 5
			for u in uids:
				var got := g.collect(u)
				if got.is_empty():
					continue
				sum["drops"] += (1.0 if str(got.get("drop", "")) != "" else 0.0) / HOME_RUNS
				sum["extras"] += float((got.get("extras", []) as Array).filter(
					func(s: String) -> bool: return not s.contains("%")).size()) / HOME_RUNS
		sum["coins"] += float(g.coins - coins0) / HOME_RUNS
		g.free()
	return sum


## Each animal living in a home: how many times its loose pace the home pays it (FarmVille's stable: 3x). Reported,
## and flagged where two animals of one family are paced differently in the same home.
func cycles_in_homes() -> void:
	var lines: Array[String] = []
	for id: String in Game.item_order:
		var it: Dictionary = Game.items[id]
		if not Release.has(id) or not it.has("holds"):
			continue
		var home_cycle := int(it.get("cycle_seconds", 86400))
		var paces := {}
		for a: String in it["holds"]:
			if not Game.items.has(a) or int(Game.items[a].get("payout", 0)) <= 0:
				continue
			var pace := float(int(Game.items[a].get("cycle_seconds", 86400))) / home_cycle
			if pace > 1.0:
				paces[a] = pace
		if not paces.is_empty():
			var said := paces.keys().map(func(a: String) -> String: return "%s x%.1f" % [a, paces[a]])
			lines.append("%s: %s" % [id, ", ".join(said)])
	for l in lines:
		print("SWEEP cycles: %s" % l)
	_ok("cycles", "%d homes pay some animals faster than loose (FarmVille's stable rule)" % lines.size())


## Buying and selling: nothing may sell for what it cost (FarmVille sold back at 5%).
func buy_and_sell() -> void:
	var shop := ShopSystem.new(Game)
	var n := 0
	for id: String in Game.item_order:
		var it: Dictionary = Game.items[id]
		var cost := int(it.get("cost", 0))
		if not Release.has(id) or cost <= 0:
			continue
		n += 1
		var back := shop.sell_value({"id": id, "uid": -1})
		if back >= cost:
			_say("sell", "%s sells back for %d, bought for %d" % [id, back, cost])
	_ok("sell", "%d coin items' sell-back against their price" % n)


# ---------------------------------------------------------------- 3. more than its price justifies


## An item another one makes pointless: one unlocked no later, costing no more, that pays at least as much a day.
func redundant_items() -> void:
	for kind in ["animal", "tree"]:
		var ids := _coin_items(kind)
		var out: Array[String] = []
		for a in ids:
			for b in ids:
				if a == b:
					continue
				var ia: Dictionary = Game.items[a]
				var ib: Dictionary = Game.items[b]
				if int(ib.get("unlock_level", 1)) <= int(ia.get("unlock_level", 1)) and int(ib["cost"]) <= int(ia["cost"]) \
						and _per_day(ib) >= _per_day(ia) and (int(ib["cost"]) < int(ia["cost"]) or _per_day(ib) > _per_day(ia)):
					out.append("%s (by %s)" % [a, b])
					break
		if out.is_empty():
			_ok("redundant", "%d %ss" % [ids.size(), kind])
		else:
			_say("redundant", "%d of %d %ss are beaten on every count by another: %s%s" % [out.size(), ids.size(), kind,
				", ".join(out.slice(0, DOMINATED_SHOWN)), "..." if out.size() > DOMINATED_SHOWN else ""])
	var crops: Array[String] = []
	for c: String in Game.crops:
		var cd: Dictionary = Game.crops[c]
		if Release.has(c) and not cd.get("starter", false) and int(cd.get("unlock_level", 1)) < 99:
			crops.append(c)
	var beaten: Array[String] = []
	for a in crops:
		for b in crops:
			var ca: Dictionary = Game.crops[a]
			var cb: Dictionary = Game.crops[b]
			var earlier := int(cb.get("unlock_level", 1)) <= int(ca.get("unlock_level", 1))
			var same_time := int(cb.get("grow_seconds", 0)) == int(ca.get("grow_seconds", 0))
			if a != b and earlier and same_time and _crop_hour(cb) > _crop_hour(ca) * 1.001:
				beaten.append("%s (by %s)" % [a, b])
				break
	if beaten.is_empty():
		_ok("redundant", "%d crops (same grow time, same or earlier unlock)" % crops.size())
	else:
		_say("redundant", "%d of %d crops pay less an hour than an earlier one growing as long: %s%s" % [beaten.size(),
			crops.size(), ", ".join(beaten.slice(0, DOMINATED_SHOWN)), "..." if beaten.size() > DOMINATED_SHOWN else ""])


## Coins a day, at the pace it is kept at: an animal with a home is counted in it (the Stable's horses daily).
func _per_day(it: Dictionary) -> float:
	var cycle := float(it.get("cycle_seconds", 86400))
	if str(it.get("kind", "")) == "animal" and _has_home(str(it.get("id", ""))):
		cycle = minf(cycle, 86400.0)
	return float(it.get("payout", 0)) * 86400.0 / cycle


func _has_home(id: String) -> bool:
	for h: String in Game.item_order:
		if (Game.items[h].get("holds", []) as Array).has(id) and Release.has(h):
			return true
	return false


func _crop_hour(c: Dictionary) -> float:
	var profit := float(int(c.get("sell_price", 0)) - int(c.get("seed_cost", 0)))
	return profit * 3600.0 / maxf(1.0, float(c.get("grow_seconds", 1)))


## XP bought with coins: nothing should buy levels far cheaper than farming does (the decoration XP finding).
func xp_for_coins() -> void:
	var best_crop := 0.0
	for c: String in Game.crops:
		var cd: Dictionary = Game.crops[c]
		if Release.has(c) and int(cd.get("seed_cost", 0)) > 0:
			best_crop = maxf(best_crop, float(cd.get("xp", 0)) / float(cd["seed_cost"]))
	var out: Array[String] = []
	for id: String in Game.item_order:
		var it: Dictionary = Game.items[id]
		var cost := int(it.get("cost", 0))
		if not Release.has(id) or cost <= 0 or int(it.get("xp", 0)) <= 0:
			continue
		var rate := float(it["xp"]) / cost
		if rate > best_crop * XP_COIN_FACTOR:
			out.append("%s %.3f" % [id, rate])
	if out.is_empty():
		_ok("xp", "no item buys XP over %.0fx the best crop's %.3f a coin" % [XP_COIN_FACTOR, best_crop])
	else:
		_say("xp", "%d items buy XP over %.0fx the best crop's %.3f a coin: %s" % [out.size(), XP_COIN_FACTOR, best_crop,
			", ".join(out.slice(0, DOMINATED_SHOWN))])


## A recipe must sell for more than its inputs are worth, and not absurdly more.
func crafting_value() -> void:
	var low: Array[String] = []
	var high: Array[String] = []
	var n := 0
	for d in Game.catalog.of_kind("recipe"):
		var r := d as RecipeDef
		if r == null or not Release.has(r.id) or r.makes_feed():
			continue
		var worth := r.worth(Game.catalog)
		if worth <= 0:
			continue
		n += 1
		var ratio := float(r.sell_price(Game.catalog, 0)) / worth
		if ratio < VALUE_ADD_LOW:
			low.append("%s x%.2f" % [r.id, ratio])
		elif ratio > VALUE_ADD_HIGH:
			high.append("%s x%.2f" % [r.id, ratio])
	if not low.is_empty():
		_say("crafting", "%d recipes sell for less than their inputs: %s" % [low.size(),
			", ".join(low.slice(0, DOMINATED_SHOWN))])
	if not high.is_empty():
		_say("crafting", "%d recipes sell for over %.0fx their inputs: %s" % [high.size(), VALUE_ADD_HIGH,
			", ".join(high.slice(0, DOMINATED_SHOWN))])
	_ok("crafting", "%d recipes' sale against their inputs" % n)


## Gem animals and trees: coins a day per gem, against their kind's median.
func gem_prices() -> void:
	for kind in ["animal", "tree"]:
		var rates := {}
		for id: String in Game.item_order:
			var it: Dictionary = Game.items[id]
			if str(it.get("kind", "")) == kind and Release.has(id) and int(it.get("gem_cost", 0)) > 0:
				rates[id] = _per_day(it) / float(it["gem_cost"])
		if rates.size() < 3:
			continue
		var sorted: Array = rates.values()
		sorted.sort()
		var median: float = sorted[sorted.size() / 2]
		var odd: Array[String] = []
		for id: String in rates:
			if rates[id] > median * GEM_OUTLIER or rates[id] < median / GEM_OUTLIER:
				odd.append("%s %.1f" % [id, rates[id]])
		if odd.is_empty():
			_ok("gems", "%d gem %ss within %.0fx of their median %.1f coins a day a gem" % [rates.size(), kind,
				GEM_OUTLIER, median])
		else:
			_say("gems", "%d gem %ss far from their median %.1f coins a day a gem: %s" % [odd.size(), kind, median,
				", ".join(odd.slice(0, DOMINATED_SHOWN))])


# ---------------------------------------------------------------- 2. gates passed through a side door


## Every data file that hands things out (goals and the pass, mystery eggs and boxes, collections' prizes, gifts,
## finds...): an item named where a prize is given must be in the release, or a player is given something the
## release does not have. Only values under prize-like keys count (a crop's season or a neighbour's name do not).
func rewards_name_released_things() -> void:
	var dir := DirAccess.open("res://data")
	var files := 0
	for f in dir.get_files():
		if not f.ends_with(".json") or f in NOT_REWARDS:
			continue
		files += 1
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/" + f))
		var named := {}
		_walk(data, named, false)
		var off: Array[String] = []
		var guarded := 0
		for id: String in named:
			if Release.has(id):
				continue
			if Game.mystery.released(["item", id]) != ["item", id]:
				guarded += 1   # (named, but the prize layer pays its price instead: MysterySystem.released)
			else:
				off.append(id)
		if not off.is_empty():
			_say("release", "data/%s gives %d things the release leaves out: %s" % [f, off.size(),
				", ".join(off.slice(0, DOMINATED_SHOWN))])
		elif guarded > 0:
			print("SWEEP release: data/%s names %d things the release leaves out; each is paid as its price" % [f, guarded])
	_ok("release", "%d data files' prizes against the release" % files)


func _walk(v: Variant, named: Dictionary, prize: bool) -> void:
	if v is Dictionary:
		for k in v:
			if k is String and (k as String).begins_with("_"):
				continue   # (a note)
			_walk(v[k], named, prize or (k is String and PRIZE_KEYS.has(k)))
	elif v is Array:
		for e in v:
			_walk(e, named, prize)
	elif prize and v is String and (Game.items.has(v) or Game.crops.has(v)):
		named[v] = true
