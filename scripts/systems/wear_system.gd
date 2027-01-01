class_name WearSystem
extends GameSystem
## Upkeep: wear on buildings and vehicles (our own addition, docs/WEAR.md; owner, 19 Nov: "more utilities/upgrades
## should come at the cost of more maintenance"; 6 Dec: building wear and vehicle rust are one upkeep, one rule).
## Everything that wears gathers it with time: a level every Balance `wear.level_days` at its own pace, none in a
## farm's first `wear.grace_days`. A building's pace is faster for each size it has grown (`wear.size_faster`); a
## vehicle's is `wear.vehicle_pace` parked in a Garage and `wear.outside_pace` times that standing outside (a worn
## Garage keeps less off). Each level costs a thing something of its work:
## - a home (animals, trees, bees, helpers) gives fewer coins a collect, and at the last level none at all;
## - a crafting building crafts slower, and at the last level starts nothing;
## - a Garage keeps less wear off its vehicles: fully worn, they wear as fast as those standing outside;
## - storage (the Barn, the Garden Shed) holds less (nothing kept is thrown out: a full one takes nothing new),
##   and from `wear.spoil_from` some of what spoils (the Barn's treats, the Shed's bunches) spoils a day;
## - a vehicle burns more fuel a plot and works fewer plots, and at the last level does not work (it looks rusty).
## A repair takes it all off: coins (and a building's own materials), a share of what the thing is worth
## (`farm_price`), and time. Worked out from the clock: what is kept is the wear gathered when its pace last
## changed, and when. Part of the game state: reached as `Game.wear`. Switch: Release "wear".

const DAY := 86400.0
const KEY := "#"   # not-ui (a building's key among the signs' ids: "#" + its uid)
const VEHICLE := "v:"   # not-ui (a vehicle's key among `worn`: "v:" + its id)

## What wears -> {"w": wear gathered by `t`, in seconds at the size-1 pace, "t": when, "p": the pace it has worn at
## since `t` (a building's: _pace), "out": a vehicle standing outside from `t`, "fix": when its repair is done (0:
## not being repaired), "span": how long that repair takes in all (its sign fills as it goes: repair_share)}.
## Keyed by a building's uid (as a string) or VEHICLE + a vehicle's id.
var worn := {}
var spoil_t := 0          # when spoiling was last worked out
var daily_earned := 0.0   # the farm's coins earned a day, averaged over about a week (farm_price follows it)
var earned_today := 0     # coins earned on `earned_day`
var earned_day := 0
var _spoil_carry := {}    # building uid -> the part of a spoiled thing not yet whole (spoiling is slow)


func _init(owner: GameState) -> void:
	super(owner)
	game.objects_changed.connect(settle)
	game.object_changed.connect(_on_object_changed)   # (a frame finished or a thing placed is told in place)
	game.building_upgraded.connect(func(uid: int, _level: int) -> void: _grew(uid))
	game.did.connect(_on_did)


## Coins earned are counted by the day, and each day that ends joins the week's average (Balance
## wear.income_week days): what upkeep and upgrades are priced from (owner, 20 Nov: prices that follow income).
func _on_did(verb: String, _subject: String, n: int) -> void:
	if verb != "earn":
		return
	_turn_day()
	earned_today += n


func _turn_day() -> void:
	var today := game.day_number()
	if earned_day == today:
		return
	if earned_day > 0:
		var days := maxf(1.0, Balance.f("wear.income_week"))
		var gone := clampi(today - earned_day, 1, int(days))
		for k in gone:   # (a day with nothing earned counts too)
			daily_earned += ((float(earned_today) if k == 0 else 0.0) - daily_earned) / days
	earned_day = today
	earned_today = 0


func reset() -> void:
	worn = {}
	spoil_t = game.now()
	_spoil_carry = {}
	daily_earned = 0.0
	earned_today = 0
	earned_day = 0


func save_to(data: Dictionary) -> void:
	data["wear"] = worn
	data["wear_spoil_t"] = spoil_t
	data["wear_income"] = {"daily": daily_earned, "today": earned_today, "day": earned_day}


## A save from before 6 Dec kept a vehicle's rust apart (data["rust"], counted in seconds parked at its own 14-day
## level): it comes in as that vehicle's wear, at the level it had.
func load_from(data: Dictionary) -> void:
	worn = {}
	_spoil_carry = {}
	spoil_t = int(data.get("wear_spoil_t", game.now()))
	var income: Variant = data.get("wear_income", {})
	if typeof(income) == TYPE_DICTIONARY:
		daily_earned = maxf(0.0, float(income.get("daily", 0.0)))
		earned_today = maxi(0, int(income.get("today", 0)))
		earned_day = int(income.get("day", 0))
	var saved: Variant = data.get("wear", {})
	if typeof(saved) == TYPE_DICTIONARY:
		for key: String in saved:
			var b: Variant = saved[key]
			if typeof(b) == TYPE_DICTIONARY and (not key.begins_with(VEHICLE) or game.items.has(key.trim_prefix(VEHICLE))):
				worn[key] = _record(b, 1.0)
	var rust: Variant = data.get("rust", {})
	if typeof(rust) == TYPE_DICTIONARY:
		for id: String in rust:
			if typeof(rust[id]) == TYPE_DICTIONARY and game.items.has(id) and not worn.has(VEHICLE + id):
				worn[VEHICLE + id] = _record(rust[id], Balance.f("wear.vehicle_pace"))


func _record(b: Dictionary, scale: float) -> Dictionary:
	return {"w": maxf(0.0, float(b.get("w", 0.0))) * scale, "t": int(b.get("t", game.now())),
		"p": maxf(1.0, float(b.get("p", 1.0))), "out": bool(b.get("out", false)), "fix": int(b.get("fix", 0)),
		"span": int(b.get("span", 0))}


func shift_clock(seconds: int) -> void:
	spoil_t -= seconds
	earned_day = game.day_moved_back(earned_day, seconds)
	for key: String in worn:
		var b: Dictionary = worn[key]
		b["t"] = int(b["t"]) - seconds
		if int(b["fix"]) > 0:
			b["fix"] = int(b["fix"]) - seconds


## The showcase's utility buildings and vehicles show every stage of wear between them: like new, the stages
## between, stopped; one building is in for its repair, half done (its sign turns and fills).
func showcase() -> void:
	var keys: Array[String] = []
	for o in game.objects:
		if wears(o):
			keys.append(str(o["uid"]))
	var buildings := keys.size()
	for id: String in game.vehicles.owned_vehicles():
		keys.append(VEHICLE + id)
	for k in keys.size():
		var n := buildings if k < buildings else keys.size() - buildings
		var at := roundi(float(k if k < buildings else k - buildings) * max_level() / maxi(n - 1, 1))
		var b := _new(keys[k])
		b["w"] = (at + 0.3) * Balance.f("wear.level_days") * DAY
		worn[keys[k]] = b
	if buildings > 2:
		var mid: Dictionary = worn[keys[buildings / 2]]
		mid["span"] = int(Balance.a("wear.repair_seconds")[0])
		mid["fix"] = game.now() + int(mid["span"]) / 2


func is_on() -> bool:
	return Release.on("wear")


## The most wear there is: at this level a thing stops working.
func max_level() -> int:
	return Balance.a("wear.repair_share").size()


## Whether `o` is a building that wears (a utility building, built, on the farm).
func wears(o: Dictionary) -> bool:
	return is_on() and not o.is_empty() and game.is_building_item(str(o["id"])) and not game.under_construction(o) \
		and game.building_def(str(o["id"])).wear_kind() != ""


## What wear does to `o`: BuildingDef.wear_kind ("home", "crafting", "garage", "storage" or "").
func kind_of(o: Dictionary) -> String:
	return game.building_def(str(o["id"])).wear_kind() if wears(o) else ""


## Things came, went, were built or changed places: a new building or vehicle starts like new, one gone is
## forgotten, and a vehicle that moved (outside, into a Garage) banks its wear and wears on at its new pace.
func settle() -> void:
	if not is_on():
		return
	if not game.changed_uids.is_empty():   # (the change says what came or went: only those)
		var parked := false
		for uid: int in game.changed_uids:
			_track(uid)
			parked = parked or _parks(game.object_by_uid(uid))
		if not parked:
			return
	else:
		var here := {}
		for o in game.objects:
			if wears(o):
				var key := str(o["uid"])
				here[key] = true
				if not worn.has(key):
					worn[key] = _new(key)
		for key: String in worn.keys():
			if not key.begins_with(VEHICLE) and not here.has(key):
				worn.erase(key)
	_settle_vehicles()


func _settle_vehicles() -> void:
	for id: String in game.vehicles.owned_vehicles():
		var key := VEHICLE + id
		var out := stands_outside(id)
		if not worn.has(key):
			worn[key] = _new(key)
		elif bool(worn[key]["out"]) != out or _repaired(key):
			_bank(key)
		worn[key]["out"] = out


## One thing changed in place (Game.object_changed): a frame that finished building, or a building placed, starts
## wearing like new; one that stopped wearing is forgotten; a Garage or vehicle settles the vehicles. Only `settle`
## heard of the first before, which a change in place never reaches, so from build times (#70, 4 Dec) a finished
## building never wore (the audit's upkeep 0 to 2% of earnings, 10 Dec).
func _on_object_changed(uid: int) -> void:
	if not is_on():
		return
	_track(uid)
	if _parks(game.object_by_uid(uid)):
		_settle_vehicles()


## Whether a change to `o` may move a vehicle out or under a roof: a vehicle, a Garage, or something gone (unknown).
func _parks(o: Dictionary) -> bool:
	return o.is_empty() or game.special_of(o) == "garage" or game.kind_of(o) == "vehicle"


## The one rule for a thing that came, went or changed (both `settle` and a change in place use it): one that
## wears and has no record starts like new, one gone or no longer wearing is forgotten.
func _track(uid: int) -> void:
	var o := game.object_by_uid(uid)
	var key := str(uid)
	if o.is_empty() or not wears(o):
		worn.erase(key)
	elif not worn.has(key):
		worn[key] = _new(key)


## A record for `key` starting like new now.
func _new(key: String) -> Dictionary:
	var out := stands_outside(key.trim_prefix(VEHICLE)) if key.begins_with(VEHICLE) else false
	var o := {} if key.begins_with(VEHICLE) else game.object_by_uid(int(key))
	return {"w": 0.0, "t": game.now(), "p": _pace(o) if not o.is_empty() else 1.0, "out": out, "fix": 0, "span": 0}


## Building `uid` is put by whole (BarnStorage.put_by): its record, its wear so far banked ({} when it has none).
func lift(uid: int) -> Dictionary:
	var key := str(uid)
	if not worn.has(key):
		return {}
	_bank(key)
	return (worn[key] as Dictionary).duplicate()


## ..and comes out again: it wears on from there.
func lay(uid: int, record: Dictionary) -> void:
	record["t"] = game.now()
	worn[str(uid)] = record


## A building grew a size: its wear so far is kept, and it wears faster from here.
func _grew(uid: int) -> void:
	var key := str(uid)
	if worn.has(key):
		_bank(key)
		worn[key]["p"] = _pace(game.object_by_uid(uid))


## How many times as fast building `o` wears as a size-1 building (each size it has grown wears it faster; an
## animal home by how far it has grown, BuildingDef.grown).
func _pace(o: Dictionary) -> float:
	var def := game.building_def(str(o["id"]))
	var grown := def.grown(game.level_of(o)) if def != null else float(maxi(0, game.level_of(o) - 1))
	return 1.0 + Balance.f("wear.size_faster") * grown


## The pace `key` wears at now: a building's, kept since it last changed; a vehicle's, from where it stands
## (outside, `wear.outside_pace` times its parked pace; in a Garage, rising to that as the Garage itself wears).
func _pace_of(key: String) -> float:
	var b: Dictionary = worn[key]
	if not key.begins_with(VEHICLE):
		return float(b.get("p", 1.0))
	var parked := Balance.f("wear.vehicle_pace")
	var outside := parked * Balance.f("wear.outside_pace")
	if bool(b["out"]):
		return outside
	var id := key.trim_prefix(VEHICLE)
	for o in game.objects:
		if game.special_of(o) == "garage" and int((o.get("inside", {}) as Dictionary).get(id, 0)) > 0:
			return lerpf(parked, outside, garage_share(o))
	return parked


## When wear may start on this farm (none in its first weeks): the start of the player's own day that many days
## after the farm's (a day number counts the player's days, Game.day_number, so its start is that many days back
## by the clock's offset; as plain UTC days it ended 5.5 hours late in India and a test failed after midnight).
func _grace_end() -> int:
	if game.born_day < 0:
		return 0
	return int((game.born_day + Balance.i("wear.grace_days")) * DAY) - DayCycle.device_bias_minutes() * 60


## The wear `key` has gathered by now, in seconds at the size-1 pace.
func _gathered(key: String) -> float:
	if not is_on() or not worn.has(key):
		return 0.0
	var b: Dictionary = worn[key]
	if _repaired(key):   # (it came out of its repair like new, and wears on from then)
		return maxf(0.0, float(game.now() - maxi(int(b["fix"]), _grace_end()))) * _pace_of(key)
	if int(b["fix"]) > 0:
		return float(b["w"])   # (being repaired: it gathers none)
	return float(b["w"]) + maxf(0.0, float(game.now() - maxi(int(b["t"]), _grace_end()))) * _pace_of(key)


func _level(key: String) -> int:
	return clampi(floori(_gathered(key) / (Balance.f("wear.level_days") * DAY)), 0, max_level())


func _repair_left(key: String) -> int:
	if not is_on():
		return 0
	return maxi(0, int((worn.get(key, {}) as Dictionary).get("fix", 0)) - game.now())


## Starts `key`'s repair at `cost` (coins paid by the caller): it comes out like new when the time is up.
func _start_repair(key: String, cost: Dictionary) -> void:
	_bank(key)
	worn[key]["fix"] = game.now() + int(cost["seconds"])
	worn[key]["span"] = int(cost["seconds"])


# ---------------------------------------------------------------- everything at once


## Everything a repair could start on now (not in for one, not a vehicle at work), the most worn first and the
## cheaper first of those worn alike: keys as in `worn`.
func to_repair() -> Array[String]:
	var out: Array[String] = []
	if not is_on():
		return out
	var coins := {}
	for key: String in worn:
		if not _wants_repair(key):
			continue
		out.append(key)
		coins[key] = int(_cost_of(key).get("coins", 0))
	out.sort_custom(func(a: String, b: String) -> bool:
		var la := _level(a)
		var lb := _level(b)
		return la > lb or (la == lb and (coins[a] < coins[b] or (coins[a] == coins[b] and a < b))))
	return out


## How many `to_repair` has (a count on a button: nothing priced, nothing sorted).
func repair_count() -> int:
	return worn.keys().filter(_wants_repair).size() if is_on() else 0


func _wants_repair(key: String) -> bool:
	if not key.begins_with(VEHICLE):
		return needs_repair(game.object_by_uid(int(key)))
	var id := key.trim_prefix(VEHICLE)
	return vehicle_needs_repair(id) and not game.vehicles.is_running(id)


func _cost_of(key: String) -> Dictionary:
	return vehicle_repair_cost(key.trim_prefix(VEHICLE)) if key.begins_with(VEHICLE) else repair_cost(int(key))


## Repairing everything (owner's pick B, 22 Dec: one button and its price card): {"keys": what is worn (`to_repair`),
## "coins", "materials", "seconds" (the longest; they are done side by side), "can": those the farm can pay for,
## taken in that order}.
func repair_plan() -> Dictionary:
	var keys := to_repair()
	var out := {"keys": keys, "coins": 0, "materials": {}, "seconds": 0, "can": [] as Array[String]}
	var coins := game.coins
	var parts := game.parts.duplicate()
	for key in keys:
		var cost := _cost_of(key)
		var needs: Dictionary = cost["materials"]
		out["coins"] = int(out["coins"]) + int(cost["coins"])
		out["seconds"] = maxi(int(out["seconds"]), int(cost["seconds"]))
		var enough := coins >= int(cost["coins"])
		for part: String in needs:
			out["materials"][part] = int(out["materials"].get(part, 0)) + int(needs[part])
			enough = enough and int(parts.get(part, 0)) >= int(needs[part])
		if enough:
			coins -= int(cost["coins"])
			for part: String in needs:
				parts[part] = int(parts[part]) - int(needs[part])
			(out["can"] as Array[String]).append(key)
	return out


## Starts every repair the farm can pay for (`repair_plan`), and says how many, and how many are left. Returns how
## many started.
func repair_all() -> int:
	var plan := repair_plan()
	var n := 0
	game.hold_updates()
	for key: String in plan["can"]:
		n += int(_mend_vehicle(key.trim_prefix(VEHICLE)) if key.begins_with(VEHICLE) else _mend(int(key)))
	game.release_updates()
	if n == 0:
		return 0
	var left: int = (plan["keys"] as Array).size() - n
	game.message.emit(tr("REPAIRS_STARTED") % n if left == 0 else tr("REPAIRS_LEFT") % [n, left])
	game.inventory_changed.emit()
	return n


## Repairs that have finished since they were last looked at are closed (the thing is like new, and wears on from
## that moment), each said once with its reward, and the farm's looks are told. Called on the farm's half-minute
## timer; returns the keys it closed (a building's uid as a string, VEHICLE + a vehicle's id).
func finish_repairs() -> Array[String]:
	var done: Array[String] = []
	if not is_on():
		return done
	for key: String in worn:
		if _repaired(key):
			_bank(key)
			done.append(key)
	for key in done:
		var id := key.trim_prefix(VEHICLE) if key.begins_with(VEHICLE) else str(game.object_by_uid(int(key)).get("id", ""))
		if id == "":
			continue
		var xp := Balance.i("fixed.xp")   # (a fix is rewarded, with its card: owner, 2 Dec)
		game.add_xp(xp)
		game.tell({"picture": id, "title": tr("WEAR_REPAIR_DONE") % game.name_of(id), "gains": {"xp": xp},
			"merge": "fixed"})
		if not key.begins_with(VEHICLE):
			game.objects_updated(int(key))
	if not done.is_empty():
		if done.any(func(k: String) -> bool: return k.begins_with(VEHICLE)):
			game.objects_updated()   # (a mended vehicle swells back in: Objects3D._step)
		game.queue_save()
	return done


func _repaired(key: String) -> bool:
	var fix := int((worn.get(key, {}) as Dictionary).get("fix", 0))
	return fix > 0 and game.now() >= fix


## Writes down the wear `key` has gathered up to now, so it can gather on at another pace.
func _bank(key: String) -> void:
	var b: Dictionary = worn[key]
	b["w"] = _gathered(key)
	b["t"] = game.now()
	if _repaired(key):
		b["fix"] = 0
		b["span"] = 0
		if not key.begins_with(VEHICLE):
			b["p"] = _pace(game.object_by_uid(int(key)))


## The price a repair or an upgrade is worked from: the thing's own, but never less than what the farm earns in
## Balance `wear.income_days` days (its week's average), nor than `wear.least_price`. A cheap building on a farm
## that earns a lot costs upkeep and upgrades in step with what that farm earns (owner, 19-20 Nov: repairs were
## under 1% of a late farm's earnings; prices should follow income); a dear one keeps the owner's 40% cap.
func farm_price(price: int) -> int:
	return maxi(price, maxi(Balance.i("wear.least_price"), roundi(daily_earned * Balance.f("wear.income_days"))))


## A repair at level `at` of something worth `worth` ({"coins", "materials"}): its share of both, and its time.
static func _cost_at(at: int, worth: Dictionary) -> Dictionary:
	var share := float(Balance.a("wear.repair_share")[at - 1])
	var materials := {}
	for part: String in worth["materials"]:
		var n := ceili(float(worth["materials"][part]) * share)
		if n > 0:
			materials[part] = n
	return {"coins": roundi(float(worth["coins"]) * share), "materials": materials,
		"seconds": int(Balance.a("wear.repair_seconds")[at - 1])}


# ---------------------------------------------------------------- buildings


func gathered(uid: int) -> float:
	return _gathered(str(uid)) if not game.object_by_uid(uid).is_empty() else 0.0


## A building's level of wear: 0 like new, up to max_level().
func level(uid: int) -> int:
	return _level(str(uid)) if not game.object_by_uid(uid).is_empty() else 0


func level_of(o: Dictionary) -> int:
	return level(int(o["uid"])) if wears(o) else 0


## Seconds until `o` reaches wear level `n` (0 if it has, -1 if it never will now: being repaired, or no wear).
func seconds_until_level(o: Dictionary, n: int) -> int:
	var key := str(o.get("uid", -1))
	if not wears(o) or repairing(int(o["uid"])) or not worn.has(key):
		return -1
	var left := n * Balance.f("wear.level_days") * DAY - gathered(int(o["uid"]))
	if left <= 0.0:
		return 0
	return ceili(left / _pace_of(key)) + maxi(0, _grace_end() - game.now())


## Whether it is too worn to work at all (a home gives nothing, a crafting building starts nothing). A repair does
## not start it again: it works as worn as it is until the repair is done, and worn out is not working (owner,
## 20 Nov).
func stopped(o: Dictionary) -> bool:
	return wears(o) and level_of(o) >= max_level()


## A home's coins a collect, as a share of a like-new one's.
func goods_factor(o: Dictionary) -> float:
	if kind_of(o) != "home":
		return 1.0
	return 0.0 if stopped(o) else maxf(0.0, 1.0 - Balance.f("wear.goods_less") * level_of(o))


## How many times as long a craft takes in this building.
func craft_factor(o: Dictionary) -> float:
	return 1.0 + Balance.f("wear.craft_slower") * level_of(o) if kind_of(o) == "crafting" else 1.0


## A storage building's room, as a share of a like-new one's.
func room_factor(o: Dictionary) -> float:
	return maxf(0.0, 1.0 - Balance.f("wear.room_less") * level_of(o)) if kind_of(o) == "storage" else 1.0


## How much of its vehicles' wear a Garage no longer keeps off: 0 like new, 1 fully worn (they wear as outside).
func garage_share(o: Dictionary) -> float:
	return float(level_of(o)) / max_level() if kind_of(o) == "garage" else 0.0


## Whether it wants a repair: worn, and not in for one now.
func needs_repair(o: Dictionary) -> bool:
	return wears(o) and level_of(o) > 0 and not repairing(int(o["uid"]))


func repairing(uid: int) -> bool:
	return repair_left(uid) > 0


func repair_left(uid: int) -> int:
	return _repair_left(str(uid))


## How far along `uid`'s repair is, 0 just begun to 1 done (0 when it is not in for one): the sign over it fills.
func repair_share(uid: int) -> float:
	var left := repair_left(uid)
	if left <= 0:
		return 0.0
	var span := int((worn[str(uid)] as Dictionary).get("span", 0))
	return clampf(1.0 - float(left) / span, 0.0, 1.0) if span > 0 else 0.0


## What `o` and its sizes cost: its price (at least farm_price), the coins of its sizes so far, and their
## materials (a repair is a share of these: owner, 19 Nov, "not more than 40% of the building cost").
func _worth(o: Dictionary) -> Dictionary:
	var def := game.building_def(str(o["id"]))
	var coins := farm_price(int(game.item_data(str(o["id"])).get("cost", 0)))
	var materials := {}
	for n in range(2, game.level_of(o) + 1):
		var s := def.size(n)
		coins += int(s.get("coins", 0))
		var m: Dictionary = s.get("materials", {})
		for part: String in m:
			materials[part] = int(materials.get(part, 0)) + int(m[part])
	return {"coins": coins, "materials": materials}


## The coins, materials and seconds a repair takes now ({} when there is nothing to repair).
func repair_cost(uid: int) -> Dictionary:
	var o := game.object_by_uid(uid)
	var at := level_of(o) if not o.is_empty() else 0
	return _cost_at(at, _worth(o)) if at > 0 else {}


func can_repair(uid: int) -> bool:
	var cost := repair_cost(uid)
	return not cost.is_empty() and not repairing(uid) and game.coins >= int(cost["coins"]) \
		and game.buildings.missing(cost["materials"]).is_empty()


## Starts the repair: coins and materials are paid now; it comes out like new when the time is up (until then
## it works as worn as it is).
func repair(uid: int) -> bool:
	if not _mend(uid):
		return false
	game.message.emit(tr("WEAR_REPAIR_STARTED") % game.name_of(str(game.object_by_uid(uid)["id"])))
	game.inventory_changed.emit()
	return true


func _mend(uid: int) -> bool:
	if not can_repair(uid):
		return false
	var cost := repair_cost(uid)
	if not game.spend(int(cost["coins"])):
		return false
	for part: String in cost["materials"]:
		game.parts[part] = int(game.parts[part]) - int(cost["materials"][part])
	var id := str(game.object_by_uid(uid)["id"])
	_start_repair(str(uid), cost)
	game.record("repair", id)
	game.objects_updated(uid)
	game.queue_save()
	return true


## What a repair of `uid` would need that the farm hasn't got, said for the player ("" when nothing).
func repair_short(uid: int) -> String:
	var cost := repair_cost(uid)
	if cost.is_empty():
		return ""
	var short := game.buildings.missing(cost["materials"])
	if game.coins < int(cost["coins"]):
		return tr("WEAR_REPAIR_NO_COINS")
	return tr("MATERIALS_SHORT") % BuildingSystem.describe(short) if not short.is_empty() else ""


## A building's key among the signs' ids.
static func key_of(uid: int) -> String:
	return KEY + str(uid)


static func uid_of(key: String) -> int:
	return int(key.substr(KEY.length())) if key.begins_with(KEY) else -1


# ---------------------------------------------------------------- vehicles


## A vehicle was just bought: it starts like new, whatever one of its kind had gathered before.
func vehicle_bought(id: String) -> void:
	if is_on():
		worn[VEHICLE + id] = _new(VEHICLE + id)


## Whether a vehicle of this kind stands outside now (on the farm, not in a Garage).
func stands_outside(id: String) -> bool:
	for o in game.objects:
		if str(o["id"]) == id and game.kind_of(o) == "vehicle":
			return true
	return false


func vehicle_gathered(id: String) -> float:
	return _gathered(VEHICLE + id)


## A vehicle's level of wear: 0 like new, up to max_level() (its paint rusts with it).
func vehicle_level(id: String) -> int:
	return _level(VEHICLE + id)


## Whether it is too worn to work at all.
func vehicle_seized(id: String) -> bool:
	return vehicle_level(id) >= max_level()


func vehicle_repairing(id: String) -> bool:
	return vehicle_repair_left(id) > 0


func vehicle_repair_left(id: String) -> int:
	return _repair_left(VEHICLE + id)


## Whether it wants a repair: worn, and not in for one now.
func vehicle_needs_repair(id: String) -> bool:
	return is_on() and vehicle_level(id) > 0 and not vehicle_repairing(id)


## The most worn of the vehicles `inside` a Garage (id -> how many) that needs a repair ("" if none does).
func worst_vehicle(inside: Dictionary) -> String:
	var worst := ""
	for id: String in inside:
		if int(inside[id]) > 0 and vehicle_needs_repair(id) and (worst == "" or vehicle_level(id) > vehicle_level(worst)):
			worst = id
	return worst


## What each plot's fuel is multiplied by for this vehicle's wear.
func fuel_factor(id: String) -> float:
	return 1.0 + Balance.f("wear.fuel_more") * vehicle_level(id)


## How many of `plots` this vehicle works with its wear: fewer at each level, rounded down, never under one.
func plots_worked(id: String, plots: int) -> int:
	var at := vehicle_level(id)
	if at <= 0 or plots <= 0:
		return plots
	return maxi(1, floori(plots * (1.0 - Balance.f("wear.area_less") * at)))


## The coins and seconds a vehicle's repair takes now: the same share of its worth (its price, at least
## farm_price) as a building's, and the same times ({} when there is nothing to repair).
func vehicle_repair_cost(id: String) -> Dictionary:
	var at := vehicle_level(id)
	if at <= 0:
		return {}
	return _cost_at(at, {"coins": farm_price(int(game.item_data(id).get("cost", 0))), "materials": {}})


## Whether a vehicle's repair can start now: worn, not being repaired or at work, and the coins are there.
func can_repair_vehicle(id: String) -> bool:
	var cost := vehicle_repair_cost(id)
	return not cost.is_empty() and not vehicle_repairing(id) and not game.vehicles.is_running(id) \
		and game.coins >= int(cost["coins"])


## Starts a vehicle's repair: the coins are paid now, and it is out of use until it is done.
func repair_vehicle(id: String) -> bool:
	if not _mend_vehicle(id):
		return false
	game.message.emit(tr("WEAR_REPAIR_STARTED") % game.name_of(id))
	return true


func _mend_vehicle(id: String) -> bool:
	if not can_repair_vehicle(id):
		return false
	var cost := vehicle_repair_cost(id)
	if not game.spend(int(cost["coins"])):
		return false
	_start_repair(VEHICLE + id, cost)
	game.record("repair", id)
	game.objects_updated()
	game.queue_save()
	return true


# ---------------------------------------------------------------- spoiling


## What spoils in worn storage since this was last worked out: from `wear.spoil_from`, `wear.spoil_share` of what
## the Barn holds of treats and the Garden Shed of bunches, a day. Returns how many things spoiled.
func spoil() -> int:
	var days := float(game.now() - spoil_t) / DAY
	spoil_t = game.now()
	if not is_on() or days <= 0.0:
		return 0
	var lost := 0
	for o in game.objects:
		var at := level_of(o)
		if kind_of(o) != "storage" or at < Balance.i("wear.spoil_from") or repairing(int(o["uid"])):
			continue
		var key := str(o["uid"])
		var held := _spoilable(o)
		var due := float(_spoil_carry.get(key, 0.0)) + held * Balance.f("wear.spoil_share") * days
		var n := mini(floori(due), held)
		_spoil_carry[key] = due - n
		if n > 0:
			_take_spoiled(o, n)
			lost += n
	if lost > 0:
		game.message.emit(tr("WEAR_SPOILED") % lost)
		game.inventory_changed.emit()
		game.queue_save()
	return lost


func _spoilable(o: Dictionary) -> int:
	if game.special_of(o) == "garden_shed":
		return game.shed.bunches.size()
	var n := 0
	for feed: String in game.feeds.stock:
		n += int(game.feeds.stock[feed])
	return n


## Takes `n` spoiled things out of storage `o`, from its biggest heaps first.
func _take_spoiled(o: Dictionary, n: int) -> void:
	if game.special_of(o) == "garden_shed":
		for k in mini(n, game.shed.bunches.size()):
			game.shed.bunches.pop_back()
		return
	var stock: Dictionary = game.feeds.stock
	for k in n:
		var most := ""
		for feed: String in stock:
			if most == "" or int(stock[feed]) > int(stock[most]):
				most = feed
		if most == "":
			return
		stock[most] = int(stock[most]) - 1
		if int(stock[most]) <= 0:
			stock.erase(most)
