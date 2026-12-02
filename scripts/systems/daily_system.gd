class_name DailySystem
extends GameSystem
## Building materials found while farming, and the daily login board: a 7-day calendar, each day's gift waiting
## to be claimed on the board (HudLogin, owner's pick A, 2 Dec), with VIP points that grow with the streak.
## Gentle (owner's pick): a missed day pauses the calendar where it was, never back to day 1 (docs/QUESTS.md).
## Part of the game state: reached as `Game.daily`; shared state is on `game`.


const CALENDAR := 7                # days on the login board

var last_daily_day := 0            # day number of the last daily gift
var daily_streak := 0              # days the daily gift was claimed (gentle: a missed day doesn't reset it)
var login_day := 1                 # the calendar's day the next gift is (1..7; after the 7th, 1 again)
var gift_waiting := false          # today's gift is on the board, not yet claimed


func _init(owner: GameState) -> void:
	super(owner)


func reset() -> void:
	last_daily_day = game.day_number()
	daily_streak = 0
	login_day = 1
	gift_waiting = false


func shift_clock(seconds: int) -> void:
	last_daily_day = game.day_moved_back(last_daily_day, seconds)


func save_to(data: Dictionary) -> void:
	data["last_daily_day"] = last_daily_day
	data["daily_streak"] = daily_streak
	data["login_day"] = login_day
	data["gift_waiting"] = gift_waiting


func load_from(data: Dictionary) -> void:
	last_daily_day = int(data.get("last_daily_day", game.day_number()))
	daily_streak = int(data.get("daily_streak", 0))
	login_day = clampi(int(data.get("login_day", posmod(daily_streak, CALENDAR) + 1)), 1, CALENDAR)
	gift_waiting = bool(data.get("gift_waiting", false))


## A part for this harvest or collection, or "" for none. Fewer-held parts are likelier.
func roll_part() -> String:
	if not game.drops_enabled or not game.rolls.roll("daily_part", Balance.f("daily.part_chance")):
		return ""
	var p := pick_part()
	add_part(p, 1)
	return p


## Which materials can drop: the basic three, plus the specific ones of buildings you own.
func wanted_parts() -> Array[String]:
	var out: Array[String] = []
	out.assign(GameState.basic_parts)
	for o in game.objects:
		var it := game.item_data(o["id"])
		var used: Array = (it.get("build_materials", {}) as Dictionary).keys() + it.get("uses_materials", [])
		var def := game.building_def(o["id"])
		if def != null:
			for k in range(2, def.max_level() + 1):
				used.append_array(def.size_materials(k).keys())
		for m in used:
			if not out.has(m):
				out.append(m)
	return out


func pick_part() -> String:
	var pool := wanted_parts()
	var weights: Array[float] = []
	for p in pool:
		var w := 1.0 / (1.0 + int(game.parts.get(p, 0)))
		weights.append(w)
	var k := RollSystem.weighted_index(game.rng, weights)
	return pool[k if k >= 0 else -1]


func add_part(part: String, n: int) -> void:
	game.parts[part] = int(game.parts.get(part, 0)) + n
	game.record("find_part", part, n)
	game.inventory_changed.emit()
	game.queue_save()


## Once per calendar day: today's gift goes on the login board (Game.login_gift, HudLogin). With no board to
## show it (the simulator, rule tests), it is claimed at once.
func check_daily_gift() -> void:
	var today := game.day_number()
	if today <= last_daily_day:
		return
	last_daily_day = today
	gift_waiting = true
	game.queue_save()
	if game.login_gift.get_connections().is_empty():
		claim_daily_gift()
	else:
		game.login_gift.emit()


## Claims today's gift from the board: the calendar day's reward, a couple of building materials and the
## streak's VIP points; the calendar moves on a day. What was given ({coins, gems, fertilizer, unwither, parts,
## vip, box}), {} when nothing waits.
func claim_daily_gift() -> Dictionary:
	if not gift_waiting:
		return {}
	gift_waiting = false
	daily_streak += 1
	var day := login_day
	var got := _give_daily_bonus(day)
	var parts := {}
	for k in Balance.i("daily.daily_parts"):
		var p := pick_part()
		add_part(p, 1)
		parts[p] = int(parts.get(p, 0)) + 1
	got["parts"] = parts
	got["vip"] = game.vip.streak_points(daily_streak) if game.vip.is_on() else 0
	game.vip.add_points(int(got["vip"]))   # (each day of the streak is worth more, to a cap: docs/VIP.md)
	game.record("daily_bonus", "")
	login_day = day % CALENDAR + 1
	game.queue_save()
	return got


## The reward for this day of the streak (FarmVille's daily bonus, data/balance.json daily.streak); the last
## day's repeats for as long as the streak goes on.
func daily_reward(day: int) -> Dictionary:
	var streak := Balance.a("daily.streak")
	if streak.is_empty():
		return {}
	return streak[clampi(day, 1, streak.size()) - 1]


func _give_daily_bonus(day: int) -> Dictionary:
	var reward := daily_reward(day)
	var got := {}
	if reward.has("coins"):
		game.add_coins(int(reward["coins"]), false)
		got["coins"] = int(reward["coins"])
	if reward.has("fertilizer"):
		game.fertilizer_bags += int(reward["fertilizer"])
		got["fertilizer"] = int(reward["fertilizer"])
	if reward.has("unwither"):
		game.add_unwithers(int(reward["unwither"]))
		got["unwither"] = int(reward["unwither"])
	if reward.has("gems"):
		game.add_gems(int(reward["gems"]))
		got["gems"] = int(reward["gems"])
	if reward.has("box"):
		game.goals.give({"box": str(reward["box"])})
		got["box"] = str(reward["box"])
	return got
