class_name AdOffers
extends GameSystem
## Rewarded ads the player chooses (docs/ADS.md; owner, 27 Nov; placements 28 Nov: a gift button always on screen,
## a revive on the farm, watch for coins at a buy; 3 Dec: speed-ups, doubling, a full tank, the Farm Pass skips
## the ad). The first three kinds:
## - the gift ladder: three ads each give a common reward, the fourth a guaranteed rare (the ad-chest pattern);
## - a rescue: crops have withered, and an ad revives exactly those plots (counts as a rare);
## - coins: short of coins for something in the Market, an ad gives what is missing (up to ads.coins_most_*).
## Since 3 Dec, three more, each with its own day's cap (ads.<kind>_per_day) inside ads.per_day:
## - speed: a growing crop's bubble, or a crafting building's, takes ads.speed_minutes off every growing crop, or
##   off that building's running crafts (offered while ads.speed_least_left or more is left);
## - double: beside a collected reward (the daily gift, a quest, a collection traded in), its coins and XP again
##   (never its items, gems or materials: rare things stay rare);
## - fuel: out of fuel, a full tank;
## - swap (4 Dec): a daily job swapped for another, once the day's free swap is used (or gems: GoalSystem.buy_swap);
## - build (4 Dec): a share of a build's or an upgrade's time off (BuildTimers.cut_by_ad).
## A farm with the Farm Pass's premium track gets every reward without the ad (`skips_ads`).
## At most Balance ads.rares_per_day rares a day from ads in all, ads.per_day ads, none before ads.min_level.
## Rewards are data/ads.json's prizes, given as the Mystery Box gives them. The ad itself is rewarded_ads.gd.
## Part of the game state: reached as `Game.offers`.

const CONFIG := "res://data/ads.json"
const PLAYER := "res://scripts/systems/rewarded_ads.gd"
const GIFT := "gift"       # not-ui (analytics names)
const RESCUE := "rescue"   # not-ui
const COINS := "coins"     # not-ui (short of coins at a buy: watch for what is missing)
const BOX := "mystery_box"   # not-ui (a prize kind this file adds: a Mystery Box opened)
const SPEED := "speed"     # not-ui (analytics names, and the ads.<kind>_per_day caps)
const DOUBLE := "double"   # not-ui
const FUEL := "fuel"       # not-ui
const SWAP := "swap"       # not-ui (a daily job swapped, after the free swap)
const BUILD := "build"     # not-ui (time off a build or an upgrade: BuildTimers)
const BREED := "breed"     # not-ui (time off a breeding stall's wait: BreedingSystem.hurry)
const POTION := "potion"   # not-ui (a Love Potion for breeding)
const ORDER := "order"     # not-ui (the next order now, not after its wait: OrderSystem)
const MATERIAL := "material"   # not-ui (one material for a landmark being built: LandmarkSystem)
# the placements with a cap of their own
const KINDS := [SPEED, DOUBLE, FUEL, SWAP, BUILD, BREED, POTION, ORDER, MATERIAL]
const FUEL_ASK_EVERY := 600   # seconds: out of fuel again soon after, it is said in a line, not asked again

static var ads_ready := Callable()   # tests: stands in for the player's loaded()
static var player: Node              # the ad player (rewarded_ads.gd), on Android only
static var privacy_needed := Callable()   # tests: stands in for the player's privacy_required()

var day := 0          # the day the counts below are for
var watched := 0      # ads watched today
var step := 0         # gift ads watched since the last rare (the ladder, 0 to ads.ladder - 1)
var rares := 0        # rare rewards given today (ladder and rescues)
var kinds := {}       # today's ads of each capped placement (KINDS)
var _fuel_asked := -1000000   # when the out-of-fuel card last offered a tank (it asks once in FUEL_ASK_EVERY)
var _common: Array = []
var _rare: Array = []


func _init(owner: GameState) -> void:
	super(owner)


## Made once by the game: the ad player, on Android only (elsewhere no offer shows).
static func begin_ads(game: GameState) -> void:
	if OS.get_name() != "Android" or player != null:   # not-ui
		return
	player = (load(PLAYER) as GDScript).new()
	player.name = "RewardedAds"   # not-ui (a node name)
	player.set("config", game.read_json(CONFIG))
	game.add_child(player)
	player.call("ask_consent")   # not-ui


## Whether Settings offers "Privacy choices" (the ad consent's own form, where the law asks for one).
static func privacy_choices_needed() -> bool:
	if privacy_needed.is_valid():
		return bool(privacy_needed.call())
	return player != null and bool(player.call("privacy_required"))   # not-ui


## Opens Google's form to change the ad choices; `done` runs when it closes.
static func show_privacy_choices(done: Callable) -> void:
	if player != null:
		player.call("show_privacy", done)   # not-ui


func load_data() -> void:
	var d := game.read_json(CONFIG)
	_common = d.get("common", [])
	_rare = d.get("rare", [])


func reset() -> void:
	day = game.day_number()
	watched = 0
	step = 0
	rares = 0
	kinds = {}


func shift_clock(seconds: int) -> void:
	day = game.day_moved_back(day, seconds)


func save_to(data: Dictionary) -> void:
	data["ads"] = {"day": day, "watched": watched, "step": step, "rares": rares, "kinds": kinds}


func load_from(data: Dictionary) -> void:
	var d := int_map(data.get("ads", {}))
	day = int(d.get("day", game.day_number()))
	watched = int(d.get("watched", 0))
	step = clampi(int(d.get("step", 0)), 0, maxi(Balance.i("ads.ladder") - 1, 0))
	rares = int(d.get("rares", 0))
	kinds = {}
	var saved: Variant = (data.get("ads", {}) as Dictionary).get("kinds", {}) if data.get("ads") is Dictionary else {}
	if saved is Dictionary:
		for k: String in KINDS:
			if (saved as Dictionary).has(k):
				kinds[k] = maxi(0, int((saved as Dictionary)[k]))


## Whether the next gift ad gives a rare (the ladder's last step, and a rare left today).
func next_is_rare() -> bool:
	_roll_day()
	return step >= Balance.i("ads.ladder") - 1 and rares < Balance.i("ads.rares_per_day")


## Whether the gift ad is offered now.
func gift_shown() -> bool:
	return _can_watch()


## Whether a rescue is offered now: crops withered, and a rare left today.
func rescue_shown() -> bool:
	return _can_watch() and rares < Balance.i("ads.rares_per_day") and int(game.field.trouble()["withered"]) > 0


## The gift button's words: how far up the ladder, or that this one is rare.
func gift_words() -> String:
	if next_is_rare():
		return tr("AD_GIFT_RARE")
	return tr("AD_GIFT") % [step + 1, Balance.i("ads.ladder")]


func rescue_words() -> String:
	return tr("AD_RESCUE") % int(game.field.trouble()["withered"])


## The coins an ad gives a player `short` of coins for a buy: what is missing, rounded up to ads.coins_round;
## 0 when that is more than an ad gives (ads.coins_most_base + ads.coins_most_per_level a level) or no ad is
## offered now.
func coins_offer(short: int) -> int:
	if short <= 0 or not _can_watch():
		return 0
	var step_by := maxi(Balance.i("ads.coins_round"), 1)
	var n := ceili(float(short) / step_by) * step_by
	var most := Balance.i("ads.coins_most_base") + Balance.i("ads.coins_most_per_level") * game.level()
	return n if n <= most else 0


func watch_coins(n: int) -> void:
	if n > 0:
		_watch(COINS, func() -> void: give_coins(n))


## A watched coins ad: the coins it promised.
func give_coins(n: int) -> void:
	_roll_day()
	if watched >= Balance.i("ads.per_day") or n <= 0:
		return
	watched += 1
	game.add_coins(n, false)   # (not earned by farming: no earn goal counts it)
	_done(COINS, tr("AD_COINS_GOT") % UiTheme.number(n))


func watch_gift() -> void:
	_watch(GIFT, give_gift)


func watch_rescue() -> void:
	_watch(RESCUE, give_rescue)


## A watched gift ad: a common reward, or the ladder's rare.
func give_gift() -> void:
	_roll_day()
	if watched >= Balance.i("ads.per_day"):
		return
	watched += 1
	var rare := next_is_rare()
	step = 0 if step >= Balance.i("ads.ladder") - 1 else step + 1
	if rare:
		rares += 1
	var words := _give(_draw(_rare if rare else _common))
	_done(GIFT + ("_rare" if rare else ""), words)


## A watched rescue ad: every withered crop back to ripe.
func give_rescue() -> void:
	_roll_day()
	if watched >= Balance.i("ads.per_day") or rares >= Balance.i("ads.rares_per_day") or game.withered_count() == 0:
		return
	watched += 1
	rares += 1
	game.revive_withered()
	_done(RESCUE, "")


## Whether the farm gets ad rewards without the ad: the Farm Pass's premium track this month (owner, 3 Dec).
func skips_ads() -> bool:
	return game.farm_pass.premium


## Whether a speed-up is offered on `uid` (a crop's plot: -2 - its index; else a crafting building's uid).
func speed_shown(uid: int) -> bool:
	return _can_watch() and _kind_left(SPEED) and speed_left(uid) >= Balance.i("ads.speed_least_left")


## What a speed-up would shorten on `uid`, in seconds: the plot's crop's time to ripe, or the longest of the
## building's running crafts.
func speed_left(uid: int) -> int:
	if uid <= -2:
		var i := -2 - uid
		return game.field.seconds_until_ripe(i) if i < game.plots.size() else 0
	var o := game.object_by_uid(uid)
	var most := 0
	for slot: Dictionary in o.get("slots", []):
		most = maxi(most, int(slot["done"]) - game.now())
	return most


func watch_speed(uid: int) -> void:
	_watch(SPEED, func() -> void: give_speed(uid))


## A watched speed-up: on a plot, every growing crop on the farm ripens ads.speed_minutes sooner; on a crafting
## building, each of its running crafts is done that much sooner. Never past ripe or done.
func give_speed(uid: int) -> void:
	_roll_day()
	if watched >= Balance.i("ads.per_day") or not _kind_left(SPEED) or speed_left(uid) <= 0:
		return
	watched += 1
	kinds[SPEED] = int(kinds.get(SPEED, 0)) + 1
	var cut := Balance.i("ads.speed_minutes") * 60
	if uid <= -2:
		for i in game.plots.size():
			var left := game.field.seconds_until_ripe(i)
			if left > 0:
				game.plots[i]["planted_at"] = int(game.plots[i]["planted_at"]) - mini(cut, left)
		game.plot_changed.emit(-1)
	else:
		for slot: Dictionary in game.object_by_uid(uid).get("slots", []):
			slot["done"] = maxi(game.now(), int(slot["done"]) - cut)
		game.objects_updated(uid)
	_done(SPEED, tr("AD_SPEED_GOT") % Balance.i("ads.speed_minutes"))


## Whether an ad may take time off breeding stall `k` of home `uid` now (its young has not come; one left today).
func breed_shown(uid: int, k: int) -> bool:
	return _can_watch() and _kind_left(BREED) and game.breeding.left(game.object_by_uid(uid), k) > 0


func watch_breed(uid: int, k: int) -> void:
	_watch(BREED, func() -> void: give_breed(uid, k))


## A watched breeding ad: a share of the stall's wait taken off (BreedingSystem.hurry).
func give_breed(uid: int, k: int) -> void:
	_roll_day()
	if watched >= Balance.i("ads.per_day") or not _kind_left(BREED) or game.breeding.left(game.object_by_uid(uid), k) <= 0:
		return
	watched += 1
	kinds[BREED] = int(kinds.get(BREED, 0)) + 1
	game.breeding.hurry(uid, k)
	_done(BREED, tr("AD_BREED_GOT"))


## Whether an ad may give a Love Potion now (ads.potion_per_day: stingy).
func potion_shown() -> bool:
	return _can_watch() and _kind_left(POTION) and not game.breeding.lines().is_empty()


func watch_potion() -> void:
	_watch(POTION, give_potion)


func give_potion() -> void:
	_roll_day()
	if watched >= Balance.i("ads.per_day") or not _kind_left(POTION):
		return
	watched += 1
	kinds[POTION] = int(kinds.get(POTION, 0)) + 1
	game.breeding.add_potions(1)
	_done(POTION, "")


## Whether an ad may give a material for a landmark now (ads.material_per_day; a landmark is still to build).
func material_shown() -> bool:
	return _can_watch() and _kind_left(MATERIAL) and game.landmarks.wanted() != ""


func watch_material() -> void:
	_watch(MATERIAL, give_material)


func give_material() -> void:
	_roll_day()
	var m := game.landmarks.wanted()
	if m == "" or watched >= Balance.i("ads.per_day") or not _kind_left(MATERIAL):
		return
	watched += 1
	kinds[MATERIAL] = int(kinds.get(MATERIAL, 0)) + 1
	game.landmarks.add_material(m, 1)
	_done(MATERIAL, game.name_of(m))


## Whether an ad may bring the next order now (a slot waits for one; one left today).
func order_shown() -> bool:
	return _can_watch() and _kind_left(ORDER) and game.orders.next_in() > 0


func watch_order() -> void:
	_watch(ORDER, give_order)


func give_order() -> void:
	_roll_day()
	if watched >= Balance.i("ads.per_day") or not _kind_left(ORDER) or game.orders.next_in() <= 0:
		return
	watched += 1
	kinds[ORDER] = int(kinds.get(ORDER, 0)) + 1
	game.orders.skip_wait()
	_done(ORDER, "")


## Whether a reward `gains` may be doubled now: it has coins or XP, and a doubling is left today.
func double_shown(gains: Dictionary) -> bool:
	return _can_watch() and _kind_left(DOUBLE) and (int(gains.get("coins", 0)) > 0 or int(gains.get("xp", 0)) > 0)


## A reward card's button for doubling `gains` ({words, do}; HudMoments), or {} when none is offered now.
func double_action(gains: Dictionary) -> Dictionary:
	if not double_shown(gains):
		return {}
	return {"words": tr("AD_DOUBLE"), "do": func() -> void: watch_double(gains), "ad": true}


func watch_double(gains: Dictionary) -> void:
	var g := {"coins": int(gains.get("coins", 0)), "xp": int(gains.get("xp", 0))}
	_watch(DOUBLE, func() -> void: give_double(g))


## A watched doubling: the reward's coins and XP again (not its items: rare things stay rare).
func give_double(gains: Dictionary) -> void:
	_roll_day()
	if watched >= Balance.i("ads.per_day") or not _kind_left(DOUBLE):
		return
	watched += 1
	kinds[DOUBLE] = int(kinds.get(DOUBLE, 0)) + 1
	var parts: PackedStringArray = []
	if int(gains.get("coins", 0)) > 0:
		game.add_coins(int(gains["coins"]), false)   # (not earned by farming: no earn goal counts it)
		parts.append(tr("GOAL_GOT_COINS") % UiTheme.number(int(gains["coins"])))
	if int(gains.get("xp", 0)) > 0:
		game.add_xp(int(gains["xp"]))
		parts.append(tr("GOAL_GOT_XP") % UiTheme.number(int(gains["xp"])))
	_done(DOUBLE, " · ".join(parts))


## Whether a full tank is offered: vehicles in use, the tank not full, a fuel ad left today.
func fuel_shown() -> bool:
	return _can_watch() and _kind_left(FUEL) and game.vehicles.fuel_unlocked \
		and game.vehicles.fuel_now() < Balance.i("vehicles.fuel_tank")


## Out of fuel: a card offering a full tank for an ad (at most once in FUEL_ASK_EVERY), else the line it was.
func out_of_fuel() -> void:
	if fuel_shown() and game.now() - _fuel_asked >= FUEL_ASK_EVERY:
		_fuel_asked = game.now()
		game.tell({"big": true, "title": tr("AD_FUEL_TITLE"), "words": tr("OUT_OF_FUEL_IT_REFILLS_SLOWLY"),
			"action": {"words": tr("AD_FUEL"), "do": watch_fuel, "ad": true}})
		return
	game.message.emit(tr("OUT_OF_FUEL_IT_REFILLS_SLOWLY"))


func watch_fuel() -> void:
	_watch(FUEL, give_fuel)


## A watched fuel ad: the tank filled.
func give_fuel() -> void:
	_roll_day()
	var short := Balance.i("vehicles.fuel_tank") - game.vehicles.fuel_now()
	if watched >= Balance.i("ads.per_day") or not _kind_left(FUEL) or short <= 0:
		return
	watched += 1
	kinds[FUEL] = int(kinds.get(FUEL, 0)) + 1
	game.vehicles.add_fuel(short)
	_done(FUEL, tr("AD_FUEL_GOT"))


## Whether an ad may take time off building `uid`'s build or upgrade now.
func build_shown(uid: int) -> bool:
	return _can_watch() and _kind_left(BUILD) and game.builds.ad_left(game.object_by_uid(uid))


func watch_build(uid: int) -> void:
	_watch(BUILD, func() -> void: give_build(uid))


## A watched build ad: builds.ad_share of the whole time off (BuildTimers).
func give_build(uid: int) -> void:
	_roll_day()
	if watched >= Balance.i("ads.per_day") or not _kind_left(BUILD) or not game.builds.cut_by_ad(uid):
		return
	watched += 1
	kinds[BUILD] = int(kinds.get(BUILD, 0)) + 1
	_done(BUILD, tr("AD_BUILD_GOT") % roundi(Balance.f("builds.ad_share") * 100.0))


## Whether an ad may swap daily job `i` now.
func swap_shown(i: int) -> bool:
	return _can_watch() and _kind_left(SWAP) and game.goals.can_swap(i)


func watch_swap(i: int) -> void:
	_watch(SWAP, func() -> void: give_swap(i))


## A watched swap: today's job `i` swapped for another.
func give_swap(i: int) -> void:
	_roll_day()
	if watched >= Balance.i("ads.per_day") or not _kind_left(SWAP) or not game.goals.swap_daily(i, true):
		return
	watched += 1
	kinds[SWAP] = int(kinds.get(SWAP, 0)) + 1
	_done(SWAP, tr("AD_SWAP_GOT"))


func _kind_left(kind: String) -> bool:
	_roll_day()
	return int(kinds.get(kind, 0)) < _cap(kind)


## A capped placement's ads a day (Balance ads.<kind>_per_day).
func _cap(kind: String) -> int:
	match kind:
		SPEED:
			return Balance.i("ads.speed_per_day")
		DOUBLE:
			return Balance.i("ads.double_per_day")
		SWAP:
			return Balance.i("ads.swap_per_day")
		BUILD:
			return Balance.i("ads.build_per_day")
		BREED:
			return Balance.i("ads.breed_per_day")
		POTION:
			return Balance.i("ads.potion_per_day")
		MATERIAL:
			return Balance.i("ads.material_per_day")
		ORDER:
			return Balance.i("ads.order_per_day")
	return Balance.i("ads.fuel_per_day")


func _can_watch() -> bool:
	_roll_day()
	if game.level() < Balance.i("ads.min_level") or watched >= Balance.i("ads.per_day"):
		return false
	if skips_ads():
		return true   # (no ad to wait for)
	if ads_ready.is_valid():
		return bool(ads_ready.call())
	return player != null and bool(player.call("loaded"))   # not-ui


func _watch(kind: String, reward: Callable) -> void:
	if skips_ads() and _can_watch():
		if Analytics.shared != null:
			Analytics.shared.ad("skip", kind)   # not-ui (the Farm Pass: the reward without the ad)
		reward.call()
		return
	if not _can_watch():
		return
	if Analytics.shared != null:
		Analytics.shared.ad("show", kind)
	if player != null:
		player.call("play", reward, kind == GIFT)   # not-ui (a gift plays the shorter format when there is one)


## One prize from a weighted list ([kind, amount, weight]); one the farm can't use yet (fuel with no
## vehicle) is left out.
func _draw(prizes: Array) -> Array:
	var usable: Array = []
	for p: Array in prizes:
		if str(p[0]) != "fuel" or game.vehicles.fuel_unlocked:
			usable.append(p)
	var weights: Array = []
	for p: Array in usable:
		weights.append(p[2])
	var i := RollSystem.weighted_index(game.rng, weights)
	return usable[i] if i >= 0 else []


func _give(prize: Array) -> String:
	if prize.is_empty():
		return ""
	if str(prize[0]) == BOX:
		return game.mystery.gift_box()   # (it says what came out itself)
	var p := prize.duplicate()
	match str(p[0]):
		"coins":
			p[1] = int(p[1]) + Balance.i("ads.coins_per_level") * game.level()
		"xp":
			p[1] = int(p[1]) + Balance.i("ads.xp_per_level") * game.level()
	return game.mystery.give_prize(p, "goal")


func _done(kind: String, words: String) -> void:
	if Analytics.shared != null:
		Analytics.shared.ad("reward_received", kind)
	if words != "":
		game.message.emit(tr("AD_GOT") % words)
	game.inventory_changed.emit()
	game.queue_save()


func _roll_day() -> void:
	var today := game.day_number()
	if today != day:
		day = today
		watched = 0
		rares = 0   # (the ladder's step carries over: progress is never lost)
		kinds = {}
