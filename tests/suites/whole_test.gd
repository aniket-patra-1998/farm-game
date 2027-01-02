extends TestSuite
## What holds for every system of the game alike, asked of all of them at once (docs/TEST_MAP.md: saving, starting over
## and a clock set back were the widest blind spots), so a new system is held to it from its first day.

const BACK := 2 * 86400   # the clock set back this many seconds
# What the showcase farm leaves as a new farm has it is given something to keep here (a save's field: its value).
const STIRRED := {
	"ads": {"day": 20000, "kinds": {"speed": 2}, "rares": 1, "step": 2, "watched": 3}, "queen_bees": 2,
	"craft_restarts": {"rose_water": 2}, "crafted": {"rose_water": 4}, "stall": {"rose_water": 1}, "stall_day": 20000,
	"daily_streak": 3, "gift_waiting": true, "last_daily_day": 20000, "login_day": 4, "feed_stock": {"clover_hay": 2},
	"finds_claimed": {"polar": true}, "finds_drifted": {"snowflake": 1}, "finds_owned": {"snowflake": 2},
	"finds_pity": {"polar": 3}, "bunches": ["lilac"], "goal_projects_done": ["x"], "goal_seeds": {"wheat": 3},
	"goal_sure_spent": ["x"], "goal_unlocked": ["x"], "pity": {"collectible": 3, "golden": 4}, "truffles": 5,
	"egg_fates": {"white": ["cow"]}, "farm_name": "Hill Farm", "farmer_name": "Mira", "frame": "gold",
	"farmer_look": {"body": "b", "hair": "#111111", "hair_style": "long", "hat": "straw", "overalls": "#222222",
		"shirt": "#333333", "shoes": "#444444", "skin": "#555555"},
	"farmer_pos": [3.0, 4.0], "introduced": true, "guide_skipped": true, "social_gift_day": 20000,
	"social_gifts_today": {"ivy": 1}, "social_help_day": 20000, "social_helps_today": 2, "social_mail_day": 20000,
	"social_mail_today": 2, "fuel_found_day": 20000, "polar_grown": 2, "savanna_grown": 1,
	"zoo_grown": 2, "starter_mended": 3, "purchases": {"given": ["t1"], "owned": ["barn_look"]},
	"wear_income": {"daily": 50.0, "day": 20000, "today": 30}, "social_next_id": 50,
	"farmer_jobs": [{"kind": "plow", "plot": 3}]}
const DAY := 10000.0   # ..and one this large in a field called a day is a day
const SHOWN := ["queen", "slots", "stage", "given"]   # (what each system's `showcase` puts on things)
const MOMENT := 1000000000.0   # a saved number past this is a moment (unix seconds)
# Moments that stay where they are when the clock is set back, and why.
const STILL := ["saved_at", "social_last_settled",   # (mail is never given twice: SocialSystem.settle)
	"goal_recent.day", "landmarks.day",   # (held against today itself: any other day starts them anew)
	"stored.t", "social_inbox.t"]   # (a stored thing starts again when it comes out; a letter's age counts for nothing)
# Each fault an item's data can have, and the words its class refuses it with: [a sound item, {what is spoiled}, words].
const FAULTS := [
	["cow", {"baby": "wheat"}, "names unknown animal"], ["cow", {"grows_into": "nobody"}, "names unknown animal"],
	["cow", {"baby": "horse"}, "should be marked young"], ["cow", {"touch": "gold"}, "touch is a limited animal's"],
	["cow", {"stray_only": true, "home": ""}, "a stray needs a home building"],
	["cow", {"cycle_seconds": 0}, "cycle_seconds must be positive"],
	["cow", {"cost": 0, "gem_cost": 0}, "costs nothing"],
	["cow", {"w": 0}, "footprint must be at least 1x1"],
	["chicken_coop", {"sizes": []}, "needs at least one size"],
	["chicken_coop", {"holds": ["nobody"]}, "holds unknown item"],
	["chicken_coop", {"limit": 0}, "limit must be at least 1"],
	["chicken_coop", {"build_materials": {"gold_dust": 1}}, "uses unknown material"],
	["chicken_coop", {"merge_of": {"bakery": 99}}, "should name a home and its last size"],
	["chicken_coop", {"grows_into": {"nobody": "cow"}}, "grows_into has an unknown animal"],
	["wheat", {"sell_price": 0}, "sells for no more than its seeds cost"],
	["wheat", {"grow_seconds": 0}, "grow_seconds must be positive"],
	["pumpkin_bread", {"building": "cow"}, "made in unknown crafting building"],
	["pumpkin_bread", {"star": 99}, "needs star 99"],
	["pumpkin_bread", {"inputs": {"gravel": 1}}, "unknown crop or ingredient"],
	["pumpkin_bread", {"inputs": {"wheat": 0}}, "needs at least one"],
	["pumpkin_bread", {"inputs": {}}, "has no ingredients"],
	["tractor", {"size": 9.0}, "is outside 0.5 to 2"], ["tractor", {"weight": 2.0}, "weight is 0 to 1"],
	["tractor", {"upgrade_parts": [1]}, "need the same length"],
	["barn", {"repair_parts": {"gold_dust": 1}}, "repair needs unknown material"],
	["bakery", {"sizes": [{"capacity": 1}, {"capacity": 2}]}, "star 2 needs coins"],
	["rose_bloom", {"full": "cow"}, "doesn't link back with single_of"],
	["rose_bloom", {"upgrade_gems": 0}, "needs upgrade_gems"],
	["rose_full_bloom", {"single_of": "cow"}, "doesn't name it as its full"],
	["mailbox", {"like": "cow"}, "`like` names a decoration"],
	["mailbox", {"animal": "wheat"}, "a statue's `animal`"],
	["eggs", {"value": 0}, "is worth nothing"], ["eggs", {"items": ["nobody"]}, "comes from unknown nobody"],
	["eggs", {"items": [], "families": [], "products": []}, "comes from nothing"],
	["mystery_seedling", {"supply": "x"}, "supply must be one of"],
	["mystery_seedling", {"needs": 0}, "needs must be at least 1"],
	["mystery_seedling", {"grows": "x"}, "grows must be tree"],
	["apple_tree", {"rare_sapling": "cow"}, "doesn't link back with rare_of"],
	["apple_tree", {"touch": "gold"}, "touch is a limited"],
]

var _moved := 0


## Every system's own part of a save as it reads back from the file: its field -> value.
func _parts(g: GameState) -> Dictionary:
	var out := {}
	for system in g.systems:
		system.save_to(out)
	return JSON.parse_string(JSON.stringify(out))


## A farm with something in every field of every system's save, and a new farm's fields to hold it against.
func _full_farm() -> Array:
	var g := _farm()
	g.reset_game()
	var fresh := _parts(g)
	ShowcaseFarm.build(g)
	var t := g.now()
	var data := _parts(g)
	data.merge(STIRRED, true)
	data["pollinated"] = {"wheat": [3, t + 900]}
	data["next_stray_at"] = t + 700
	data["wear_spoil_t"] = t - 50
	data["social_last_settled"] = t - 60
	data["strays_arrived"] = [t - 300, t - 200]
	var give := {"what": "item", "id": "cow", "n": 1, "uid": 0}
	var post := InboxItem.make(7, InboxItem.GIFT, InboxItem.ME, t - 20, give)
	post["answers"] = [{"by": 1, "due": t + 300, "give": give}]
	data["social_outbox"] = [post]
	return [g, fresh, JSON.parse_string(JSON.stringify(data))]


## Whether the saved value `b` holds all that `a` does (a moment may be a few seconds on: the test's own time).
func _same(a: Variant, b: Variant) -> bool:
	if a is float and b is float:
		return a == b or (a > MOMENT and absf(a - b) <= 5.0)
	if a is Array and b is Array:
		return a.size() == b.size() and range(a.size()).all(func(k: int) -> bool: return _same(a[k], b[k]))
	if a is Dictionary and b is Dictionary:
		return a.is_empty() == b.is_empty() and a.keys().all(func(k: String) -> bool: return b.has(k) and _same(a[k], b[k]))
	return typeof(a) == typeof(b) and a == b


## Every field of every system is kept by a save, and forgotten by a new farm.
func test_1101_every_field_of_every_system_is_kept_and_a_new_farm_starts_without_it() -> void:
	var made := _full_farm()
	var g: GameState = made[0]
	var fresh: Dictionary = made[1]
	var saved: Dictionary = made[2]
	for mark: String in SHOWN:
		var with := g.objects.filter(func(o: Dictionary) -> bool: return o.has(mark))
		_check(with.any(func(o: Dictionary) -> bool: return not (o[mark] is Array and (o[mark] as Array).is_empty())),
			"the showcase farm shows a thing with its %s" % mark)
	_check(g.plots.any(func(p: Dictionary) -> bool: return p.get("fert", false)), "and a fertilized field")
	var h := _farm()   # (another game opens it: what it has came out of the save)
	h.farm_size = g.farm_size
	for system in h.systems:
		system.load_from(saved.duplicate(true))   # (a loaded farm makes the save's own lists its own)
		var mine := {}
		system.save_to(mine)
		var script := system.get_script() as Script
		_eq(mine.is_empty(), not script.source_code.contains("\nfunc save_to("), "%s saves its fields" % script.resource_path)
	var kept := _parts(h)
	_eq(kept.keys().size(), fresh.keys().size(), "the same fields")
	for k: String in kept:
		_check(_same(saved[k], kept[k]), "%s is kept: %s, not %s" % [k, str(saved[k]).left(80), str(kept[k]).left(80)])
		_check(not (_same(kept[k], fresh[k]) and _same(fresh[k], kept[k])),
			"%s holds something here a new farm has not (a new field of a save: give it a value in STIRRED)" % k)
	h.reset_game()
	var again := _parts(h)
	for k: String in again:
		_check(_same(again[k], fresh[k]) and _same(fresh[k], again[k]),
			"a new farm's %s: %s, not %s" % [k, str(fresh[k]).left(80), str(again[k]).left(80)])
	_done(h)
	_done(g)


## A phone's clock set back moves every moment any system keeps, and nothing else.
func test_1102_every_moment_any_system_keeps_moves_with_a_clock_set_back() -> void:
	var made := _full_farm()
	var g: GameState = made[0]
	for system in g.systems:
		system.load_from(made[2])
	var before: Dictionary = JSON.parse_string(JSON.stringify(g.persistence.snapshot()))
	g.persistence.shift_all(BACK)
	_moved = 0
	_hold(before, JSON.parse_string(JSON.stringify(g.persistence.snapshot())), "")
	_check(_moved >= 8, "%d moments looked at" % _moved)
	_done(g)


func _hold(was: Variant, now: Variant, at: String) -> void:
	if was is Dictionary and now is Dictionary:
		for k: String in was:
			_hold(was[k], now.get(k), (at + "." + k).trim_prefix("."))
	elif was is Array and now is Array:
		for k in (was as Array).size():
			_hold(was[k], now[k] if k < now.size() else null, at)
	elif was is float and was > MOMENT and not STILL.has(at):
		_moved += 1
		_check(now is float and was - now == BACK, "%s moves back with the clock" % at)
	elif was is float and at.ends_with("day") and was > DAY and not STILL.has(at):
		_moved += 1
		_check(now is float and was - now == BACK / 86400, "%s, a day, moves back with the clock" % at)
	elif not was is float or was > 0.0 or not now is float or now > 0.0:   # (never yet: as long ago as you like)
		_check(was == now, "%s is no moment and stays" % at)


## The game's data checks itself as it loads (each class's `validate`): every item in the game is sound, and each fault
## put into one is named. A check that says nothing would let a broken item into the Market.
func test_1103_every_fault_in_an_item_s_data_is_named() -> void:
	var catalog := Game.catalog
	for id: String in catalog.defs:
		_eq(catalog.get_def(id).validate(catalog), [] as Array[String], "%s is sound" % id)
	for fault: Array in FAULTS:
		var def := catalog.get_def(fault[0])
		var sound := def.data
		def.data = sound.duplicate(true)
		def.data.merge(fault[1], true)
		var said := " / ".join(def.validate(catalog))
		def.data = sound
		_check(said.contains(fault[2]), "%s with %s: \"%s\", said \"%s\"" % [fault[0], fault[1], fault[2], said])


## Stands in for the phone's ad player (scripts/rewarded_ads.gd): an ad is there, and is watched to its end or closed.
class AdPlayer extends Node:
	var to_the_end := true
	var played := 0

	func loaded() -> bool:
		return true

	func privacy_required() -> bool:
		return false

	func play(reward: Callable, _short := false) -> void:
		played += 1
		if to_the_end:
			reward.call()


## What the farm has, without the day's count of ads.
func _holdings(g: GameState) -> String:
	var all := g.persistence.snapshot()
	all.erase("ads")
	all.erase("saved_at")
	return JSON.stringify(all)


## Every place an ad is offered, from the button to the reward: closed early it gives nothing; watched, it gives its
## reward once; the day's ads spent, it is not offered; with the Farm Pass's premium track the reward comes with no ad.
func test_1104_every_ad_gives_what_it_promised_once_it_is_watched() -> void:
	var g := _farm()
	ShowcaseFarm.build(g)
	g.farm_pass.premium = false
	g.vehicles.fuel_unlocked = true
	g.gems = 1000
	var ads := g.offers
	var home := 0   # (a home, and one with a young on its way: their uids)
	var nest := 0
	for o: Dictionary in g.objects:
		if g.is_home(o) and not g.under_construction(o):
			home = int(o["uid"])
		if g.breeding.left(o, 0) > 0:
			nest = int(o["uid"])
	var places := {
		"gift": [ads.gift_shown, ads.watch_gift],
		"coins": [func() -> bool: return ads.coins_offer(100) > 0, func() -> void: ads.watch_coins(ads.coins_offer(100))],
		"rescue": [ads.rescue_shown, ads.watch_rescue],
		"speed": [func() -> bool: return ads.speed_shown(-2 - _growing(g)),
			func() -> void: ads.watch_speed(-2 - _growing(g))],
		"double": [func() -> bool: return ads.double_shown({"coins": 5}), func() -> void: ads.watch_double({"coins": 5})],
		"fuel": [ads.fuel_shown, ads.watch_fuel], "potion": [ads.potion_shown, ads.watch_potion],
		"material": [ads.material_shown, ads.watch_material], "order": [ads.order_shown, ads.watch_order],
		"build": [func() -> bool: return ads.build_shown(home), func() -> void: ads.watch_build(home)],
		"breed": [func() -> bool: return ads.breed_shown(nest, 0), func() -> void: ads.watch_breed(nest, 0)],
		"swap": [func() -> bool: return ads.swap_shown(1), func() -> void: ads.watch_swap(1)],
	}
	var had := AdOffers.player
	var player := AdPlayer.new()
	add_child(player)
	AdOffers.player = player
	for kind: String in places:
		ads.reset()
		g.object_by_uid(home)["upgrade"] = {"until": g.now() + 9000, "total": 10000, "ads": 0, "to": 2}
		g.vehicles.fuel = 0
		g.vehicles.fuel_t = g.now()
		g.orders.slots[0] = {OrderSystem.NEXT: g.now() + 500}
		_check(bool(places[kind][0].call()), "%s: offered" % kind)
		var before := _holdings(g)
		player.to_the_end = false
		places[kind][1].call()
		_eq(_holdings(g), before, "%s: closed early, nothing" % kind)
		player.to_the_end = true
		places[kind][1].call()
		_check(_holdings(g) != before, "%s: watched, its reward" % kind)
		_eq(ads.watched, 1, "%s: one ad of the day's" % kind)
		_check(kind != "double" or ads.double_action({"coins": 5}).has("do"), "and the reward card's own button")
		ads.watched = Balance.i("ads.per_day")
		before = _holdings(g)
		var shown := player.played
		_check(not bool(places[kind][0].call()), "%s: the day's ads are spent" % kind)
		places[kind][1].call()
		_check(_holdings(g) == before and player.played == shown, "%s: and none is played" % kind)
	g.farm_pass.premium = true
	ads.reset()
	var fuel := g.vehicles.fuel_now()
	var shown := player.played
	ads.watch_coins(ads.coins_offer(100))
	_check(player.played == shown and ads.watched == 1, "the Farm Pass's reward comes with no ad")
	_eq(g.vehicles.fuel_now(), fuel, "and nothing else moves")
	AdOffers.player = had
	player.queue_free()
	_done(g)


func _growing(g: GameState) -> int:
	for i in g.plots.size():
		if g.field.seconds_until_ripe(i) >= Balance.i("ads.speed_least_left"):
			return i
	return 0
