class_name GoalJobs
extends RefCounted
## How the goals' jobs are picked (GoalSystem makes, swaps and claims them; owner, 6 Dec: the biggest files split,
## nothing changed for the player): a job from the daily templates for what this farm can do now, sized by level and
## by what the farm can really do today, and the choices a template's pick (@crop_unlocked...) gives. Reached as
## `Game.goals.jobs`; `begin` looks at the farm once for a batch of picks, `end` lets it go.

var game: GameState   # (the goals are reached through it, `game.goals`: holding them too would be a loop that is
                      # never freed)
var _gives := {}   # what each id gives today, while a batch of jobs is picked (gives_today)


func _init(owner: GameState) -> void:
	game = owner


## A batch of picks begins: the farm is looked at once for all of them.
func begin() -> void:
	_gives = gives_today()


func end() -> void:
	_gives = {}


## A job from the daily templates, not one of `taken`: its size from the template's range by level, times `scale`
## (a tier's, or a week's), never more than the farm can do in `days` days.
func pick(rng: RandomNumberGenerator, taken: Array, scale := 1.0, days := 1.0) -> Dictionary:
	var options := []
	var weights := PackedFloat32Array()
	for t: Dictionary in game.goals.daily_data.get("templates", []):
		if game.level() < int(t.get("level", 1)):
			continue
		if t.has("needs") and game.goals.own_count(str(t["needs"])) == 0:   # a job for bees waits for a beehive
			continue
		for what in pick_candidates(str(t.get("what", GoalSystem.ANY))):
			if taken.any(func(j: Dictionary) -> bool: return j["do"] == t["do"] and j["what"] == what):
				continue
			if t.get("per_owned", false) and per_day_of(str(what)) <= 0:
				continue   # (nothing of it will be ready in today's play: a job it can't be done today)
			options.append([t, what])
			weights.append(float(t.get("weight", 1)))
	if options.is_empty():
		return {}
	var o: Array = options[rng.rand_weighted(weights)]
	var t: Dictionary = o[0]
	var n: Variant = t.get("n", 1)
	var size := int(n) if typeof(n) != TYPE_ARRAY else 1
	if typeof(n) == TYPE_ARRAY:
		var share := clampf(float(game.level()) / maxf(1.0, Balance.f("goals.daily_full_level")), 0.0, 1.0)
		size = roundi(lerpf(float(n[0]), float(n[1]), share))
	size = roundi(size * scale)
	if t.get("per_owned", false):
		size = mini(size, roundi(per_day_of(str(o[1])) * days))
	if str(t["do"]) in ["plant", "harvest"] and game.crops.has(str(o[1])) and days <= 1.0:
		size = mini(size, mini(affordable_plots(str(o[1])), field_plots()))
	return {"do": str(t["do"]), "what": o[1], "n": maxi(1, size)}


## How many plots of crop `id` the farm's coins plow and sow now: a job to plant or harvest a named crop asks no
## more, so today's job can be done today (a new farm with 55 coins was asked to plant 8 Eggplant, 320 coins).
func affordable_plots(id: String) -> int:
	var each := int(game.crops[id].get("seed_cost", 0)) + Balance.i("economy.plow_cost")
	return game.coins / maxi(1, each)


## How many plots the farm has (plowed, growing or withered): a day's job to plant or harvest asks no more, so it
## is the farmer's field and not a field it would have to plow first (coins grew faster than plots, 12 Dec).
func field_plots() -> int:
	var n := 0
	for i in game.plots.size():
		if game.on_farm(i) and str(game.plots[i].get("state", "grass")) != "grass":
			n += 1
	return maxi(1, n)


## How many times the things standing on the farm that `what` names give in a day's play from now (a job to
## collect from them asks no more): each one when it is next ready, then once a cycle, within
## goals.daily_play_hours. A chicken just collected gives nothing more today (the bot was asked for 3 chickens'
## eggs the morning it had collected them all: a job that could not be done that day).
func per_day_of(what: String) -> int:
	if _gives.has(GoalSystem.PER_WHAT + what):
		return int(_gives[GoalSystem.PER_WHAT + what])
	var by_id := _gives if not _gives.is_empty() else gives_today()
	var n := 0
	for id: String in by_id:
		if not id.begins_with(GoalSystem.PER_WHAT) and game.goals.matches(what, id):
			n += int(by_id[id])
	if not _gives.is_empty():
		_gives[GoalSystem.PER_WHAT + what] = n   # (asked again for the next pick: known)
	return n


## What each kind of thing on the farm gives in a day's play from now, by item id (per_day_of adds up the ids a
## job names): the farm looked at once, not once for each job's candidate (a full farm's day turning took 8 s
## on a PC, every item asked of all 614 things).
func gives_today() -> Dictionary:
	var out := {}
	var window := Balance.f("goals.daily_play_hours") * 3600.0
	var visits := maxi(1, Balance.i("goals.daily_visits"))   # (a player comes a few times a day, not at every ripening)
	for o: Dictionary in game.objects:
		var id := str(o["id"])
		var cycle := maxf(float(game.item_data(id).get("cycle_seconds", 86400)), 1.0)
		var wait := float(game.seconds_until_ready(o)) if o.has("t") else 0.0
		if wait <= window:
			out[id] = int(out.get(id, 0)) + 1 + mini(floori((window - wait) / cycle), visits - 1)
	return out


## What a daily template's `what` can be on this farm now: a pick (@crop_unlocked, @crop_quick, @animal_owned,
## @tree_owned, @recipe_known, @building_owned) gives the choices, anything else is itself.
func pick_candidates(what: String) -> Array:
	match what:
		"@crop_unlocked":
			return _unlocked_crops()
		"@crop_quick":   # one that ripens within a day's play (a job to harvest it can be done today)
			var hours := Balance.f("goals.daily_crop_hours") * 3600.0
			return _unlocked_crops().filter(
				func(id: String) -> bool: return float(game.crops[id]["grow_seconds"]) <= hours)
		"@animal_owned":
			return _owned_of_kind("animal")
		"@tree_owned":
			return _owned_of_kind("tree")
		"@building_owned":
			return _owned_of_kind("building")
		"@recipe_known":
			var out := []
			var ids := {}
			for o: Dictionary in game.objects:
				ids[str(o["id"])] = true   # (each kind of building asked once, not each one on the farm)
			for id: String in ids:
				for r: RecipeDef in game.crafting.recipes_of(id):
					if not out.has(r.id) and game.level() >= r.unlock_level:
						out.append(r.id)
			return out
	return [] if what.begins_with(GoalSystem.PICK) else [what]


func _unlocked_crops() -> Array:
	return game.crops.keys().filter(func(id: String) -> bool: return game.is_unlocked(id) and Release.has(id))


func _owned_of_kind(kind: String) -> Array:
	var out := []
	for o: Dictionary in game.objects:
		var id := str(o["id"])
		if not out.has(id) and str(game.item_data(id).get("kind", "")) == kind:
			out.append(id)
	return out
