class_name FarmPass
extends GameSystem
## The monthly Farm Pass (docs/QUESTS.md; owner's picks 2 Dec, the way Hay Day's and Township's passes work):
## a month-long track of tiers filled with pass points that every quest gives (a story step, each daily task by
## its tier, each weekly task). Each tier has a free reward for everyone and a premium one for a farm that
## unlocked the premium track this month. The month's last tier gives its exclusive thing. A new month starts
## the track again; tiers reached but not claimed are given then, never lost.
## Part of the game state: reached as `Game.farm_pass`. Its numbers are data (data/goals.json `pass`).

const DATA_PATH := "res://data/goals.json"

var month := 0                  # the month the track is for (year * 12 + month - 1; 0: never)
var points := 0                 # pass points this month
var claimed_free: Array[int] = []
var claimed_premium: Array[int] = []
var premium := false            # the premium track unlocked this month
var data := {}                  # data/goals.json `pass`


func _init(owner: GameState) -> void:
	super(owner)
	data = DataFile.read(DATA_PATH).get("pass", {})


func reset() -> void:
	month = 0
	points = 0
	claimed_free = []
	claimed_premium = []
	premium = false


func save_to(d: Dictionary) -> void:
	d["farm_pass"] = {"month": month, "points": points, "free": claimed_free.duplicate(),
		"premium_claimed": claimed_premium.duplicate(), "premium": premium}


func load_from(d: Dictionary) -> void:
	reset()
	var p: Variant = d.get("farm_pass", {})
	if typeof(p) != TYPE_DICTIONARY:
		return
	month = maxi(0, int(p.get("month", 0)))
	points = maxi(0, int(p.get("points", 0)))
	premium = bool(p.get("premium", false))
	for t: Variant in p.get("free", []):
		claimed_free.append(int(t))
	for t: Variant in p.get("premium_claimed", []):
		claimed_premium.append(int(t))


## The showcase: half a month's points in, a few tiers claimed, premium on.
func showcase() -> void:
	month = this_month()
	points = tier_points() * tiers() / 2 + tier_points() / 3
	premium = true
	for t in range(1, 5):
		claimed_free.append(t)
		claimed_premium.append(t)


func open() -> bool:
	return game.level() >= int(data.get("level", 1))


func tiers() -> int:
	return int(data.get("tiers", 30))


func tier_points() -> int:
	return maxi(1, int(data.get("tier_points", 100)))


static func this_month() -> int:
	var d := Time.get_date_dict_from_unix_time(int(Time.get_unix_time_from_system()))
	return int(d["year"]) * 12 + int(d["month"]) - 1


## A new month: the tiers reached last month and not claimed are given, and the track starts again.
func turn() -> void:
	var now := this_month()
	if month == now:
		return
	if month != 0:
		for t in range(1, reached() + 1):
			if not claimed_free.has(t):
				give(reward_of(t, false))
			if premium and not claimed_premium.has(t):
				give(reward_of(t, true))
	month = now
	points = 0
	claimed_free = []
	claimed_premium = []
	premium = false
	game.queue_save()


## Points earned (a quest claimed): the track fills.
func add_points(n: int) -> void:
	if n <= 0 or not open():
		return
	turn()
	points += n
	game.goals_changed.emit()
	game.queue_save()


## The tiers reached this month.
func reached() -> int:
	return mini(points / tier_points(), tiers())


## The month's theme (data `themes`, one a month in turn): its words' key and its last tier's things.
func theme() -> Dictionary:
	var themes: Array = data.get("themes", [{}])
	return themes[posmod(this_month(), themes.size())] if not themes.is_empty() else {}


## What tier `t` gives on a track: the track's pattern in turn, growing each lap (data `free`, `premium`,
## `grow`); the last tier gives the month's thing (its theme's `free_item`, `premium_item`).
func reward_of(t: int, on_premium: bool) -> Dictionary:
	if t == tiers():
		var item := str(theme().get("premium_item" if on_premium else "free_item", ""))
		if item != "":
			return {"item": item}
	var pattern: Array = data.get("premium" if on_premium else "free", [])
	if pattern.is_empty():
		return {}
	var base: Dictionary = pattern[(t - 1) % pattern.size()]
	var lap := (t - 1) / pattern.size()
	var grow := pow(float(data.get("grow", 1.0)), lap)
	var out := {}
	for k: String in base:
		out[k] = base[k] if typeof(base[k]) == TYPE_DICTIONARY or typeof(base[k]) == TYPE_STRING \
			else maxi(1, roundi(float(base[k]) * grow))
	return out


func can_claim(t: int, on_premium: bool) -> bool:
	if t < 1 or t > reached() or (on_premium and not premium):
		return false
	return not (claimed_premium if on_premium else claimed_free).has(t)


func claim(t: int, on_premium: bool) -> Dictionary:
	turn()
	if not can_claim(t, on_premium):
		return {}
	(claimed_premium if on_premium else claimed_free).append(t)
	var r := reward_of(t, on_premium)
	give(r)
	game.goals_changed.emit()
	game.queue_save()
	return r


## Tiers waiting to be claimed (the board's badge).
func waiting() -> int:
	var n := 0
	for t in range(1, reached() + 1):
		if not claimed_free.has(t):
			n += 1
		if premium and not claimed_premium.has(t):
			n += 1
	return n


## The premium track for this month, for its gems (data `premium_gems`; a store purchase later: docs/QUESTS.md).
func buy_premium() -> bool:
	turn()
	if premium or not game.spend_gems(int(data.get("premium_gems", 0))):
		return false
	premium = true
	game.goals_changed.emit()
	game.queue_save()
	return true


## Days left in the month (today counted).
static func days_left() -> int:
	var d := Time.get_date_dict_from_unix_time(int(Time.get_unix_time_from_system()))
	var days := [31, 29 if int(d["year"]) % 4 == 0 else 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
	return int(days[int(d["month"]) - 1]) - int(d["day"]) + 1


func give(r: Dictionary) -> void:
	var rest := r.duplicate()
	if rest.has("parts"):
		for m: String in rest["parts"]:
			game.daily.add_part(m, int(rest["parts"][m]))
		rest.erase("parts")
	if rest.has("fertilizer"):
		game.fertilizer_bags += int(rest["fertilizer"])
		rest.erase("fertilizer")
	if rest.has("unwither"):
		game.add_unwithers(int(rest["unwither"]))
		rest.erase("unwither")
	game.goals.give(rest)
