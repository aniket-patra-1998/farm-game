class_name LandmarkSystem
extends GameSystem
## Landmarks: showpieces built on the farm in stages (data/landmarks.json; claude/landmarks-system-design.md; the
## owner, 9 Dec 2026: "the start of a global system"). The castle is the first; another is a row of data and its
## looks. Reached as `Game.landmarks`.
## A landmark stands on the farm as its catalog item, with its own fields: `stage` (0 the site; none at all: a
## finished one from before landmarks), `given` (material -> how many are in for the next stage), `build_end`
## (while its own timer runs for the next stage) and `harvested` (when it last paid). A stage is two steps: give its
## three materials (two shared by every landmark, one its own), then build: a timer of its own, nothing on the farm
## waits for it or works on it. It pays once a day at every stage, and every stage built gives a thing of its theme
## set. One of each a farm; never sold.

const DATA := "res://data/landmarks.json"
const SOURCE := "landmark"   # not-ui (its row in data/rewards.json)
const PERCENT := 100.0

var data := {}
var ids := {}   # a landmark's catalog id -> true (asked of every object on the farm, so one cheap look)
var day := 0           # the day `from_orders` counts
var from_orders := 0   # materials the day's orders have promised (data `sources.orders`)
var royal_day := -1    # the day the last royal order came
var title_pick := 0    # which of the titles the finished landmarks give is worn


func load_data() -> void:
	data = DataFile.read(DATA)
	ids = {}
	for id: String in data.get("landmarks", {}):
		ids[id] = true


# ---------------------------------------------------------------- what a landmark is


## Whether catalog item `id` is a landmark.
func has(id: String) -> bool:
	return ids.has(id)


func is_landmark(o: Dictionary) -> bool:
	return ids.has(o.get("id", ""))


## Landmark `id`'s stages, the site first.
func stages(id: String) -> Array:
	return (data["landmarks"][id] as Dictionary).get("stages", []) if has(id) else []


## The last stage of landmark `id`: the finished landmark.
func top(id: String) -> int:
	return maxi(stages(id).size() - 1, 0)


## The stage `o` stands at (an object with none is finished: a landmark from before landmarks, or its picture).
func stage(o: Dictionary) -> int:
	var id := str(o.get("id", ""))
	return clampi(int(o.get("stage", top(id))), 0, top(id))


## What `o` adds to its look's key, so it is built again when its stage changes ("" for anything else).
func look(o: Dictionary) -> String:
	return "|stage%d" % stage(o) if is_landmark(o) else ""


func finished(o: Dictionary) -> bool:
	return stage(o) >= top(str(o["id"]))


## The three materials landmark `id` is built from: the shared two, then its own.
func materials(id: String) -> Array[String]:
	var out: Array[String] = []
	for m: String in data.get("shared", []):
		out.append(m)
	if has(id):
		out.append(str(data["landmarks"][id]["signature"]))
	return out


## The stage `o` is working toward ({} when it is finished).
func next(o: Dictionary) -> Dictionary:
	return {} if finished(o) else stages(str(o["id"]))[stage(o) + 1]


## Why theme-set item `id` cannot be bought now, as [the words, the short word] ([] when a landmark has nothing to
## say of it): a stage's unlock is earned by building, never sold; a piece on `sale` waits for its landmark's stage.
func sale_gate(id: String) -> Array:
	for mark: String in ids:
		var row: Dictionary = data["landmarks"][mark]
		var from := int((row.get("sale", {}) as Dictionary).get(id, -1))
		if from >= 0:
			if best_stage(mark) >= from:
				return []
			var stage_name := tr(str(stages(mark)[from].get("name", "")))
			return [tr("LANDMARK_SOLD_FROM") % [game.name_of(mark), stage_name], tr("LANDMARK_SHORT")]
		var earned: Array = (row.get("earned", []) as Array).duplicate()
		for stage_row: Dictionary in stages(mark):
			earned.append_array(stage_row.get("unlocks", []))
		if earned.has(id):
			return [tr("LANDMARK_EARNED") % [game.name_of(id), game.name_of(mark)], tr("LANDMARK_SHORT")]
	return []


## The highest stage a landmark `id` on the farm stands at (-1 with none placed).
func best_stage(id: String) -> int:
	var best := -1
	for o: Dictionary in game.objects:
		if str(o.get("id", "")) == id:
			best = maxi(best, stage(o))
	return best


## A new landmark bought from the Market starts as its site.
func on_bought(o: Dictionary) -> void:
	if is_landmark(o):
		o["stage"] = 0
		o["given"] = {}
		o["harvested"] = game.now()


# ---------------------------------------------------------------- giving materials


## How many of `material` the next stage of `o` still lacks.
func missing(o: Dictionary, material: String) -> int:
	var want := next(o)
	if want.is_empty() or building(o) or not materials(str(o["id"])).has(material):
		return 0
	return maxi(0, int(want.get("needs", 0)) - int((o.get("given", {}) as Dictionary).get(material, 0)))


## Every material the next stage still lacks, in all.
func missing_all(o: Dictionary) -> int:
	var n := 0
	for m in materials(str(o.get("id", ""))):
		n += missing(o, m)
	return n


## Gives up to `n` of `material` from what the player holds to landmark `uid`'s next stage. Returns how many went
## in. They are spent at once and never come back.
func give(uid: int, material: String, n: int) -> int:
	var o := game.object_by_uid(uid)
	if o.is_empty() or not is_landmark(o):
		return 0
	var went := mini(mini(n, missing(o, material)), int(game.parts.get(material, 0)))
	if went <= 0:
		return 0
	game.parts[material] = int(game.parts[material]) - went
	var given: Dictionary = o.get("given", {})
	given[material] = int(given.get(material, 0)) + went
	o["given"] = given
	game.inventory_changed.emit()
	game.objects_updated(uid)
	game.save_game(true)
	return went


## Gives everything held that the next stage lacks. Returns how many went in.
func give_all(uid: int) -> int:
	var o := game.object_by_uid(uid)
	var went := 0
	for m in materials(str(o.get("id", ""))):
		went += give(uid, m, missing(o, m))
	return went


## Gems to fill what the next stage of `o` still lacks after everything held is given.
func gems_to_fill(o: Dictionary) -> int:
	var short := 0
	for m in materials(str(o.get("id", ""))):
		short += maxi(0, missing(o, m) - int(game.parts.get(m, 0)))
	return short * int(data.get("gems_each", 0))


## Gives everything held, and buys the rest of the stage's materials with gems. Returns whether the stage is full.
func fill_with_gems(uid: int) -> bool:
	var o := game.object_by_uid(uid)
	if o.is_empty() or not is_landmark(o) or missing_all(o) <= 0:
		return false
	var cost := gems_to_fill(o)
	if cost > 0 and not game.spend_gems(cost):
		return false
	give_all(uid)
	var given: Dictionary = o.get("given", {})
	for m in materials(str(o["id"])):
		given[m] = int(next(o).get("needs", 0))
	o["given"] = given
	game.objects_updated(uid)
	game.save_game(true)
	return true


# ---------------------------------------------------------------- building a stage


func building(o: Dictionary) -> bool:
	return o.has("build_end")


## Seconds until the stage being built stands (0 when none is being built or its time is up).
func left(o: Dictionary) -> int:
	return maxi(0, int(o.get("build_end", 0)) - game.now()) if building(o) else 0


## Whether the next stage of `o` can be begun: it has one, nothing is being built, every material is in.
func can_build(o: Dictionary) -> bool:
	return is_landmark(o) and not finished(o) and not building(o) and missing_all(o) == 0


## Starts the timer of the next stage of landmark `uid`. Returns whether it began.
func build(uid: int) -> bool:
	var o := game.object_by_uid(uid)
	if o.is_empty() or not can_build(o):
		return false
	o["build_end"] = game.now() + int(next(o).get("seconds", 0))
	game.objects_updated(uid)
	game.save_game(true)
	finish_due()
	return true


## Gems to finish the stage being built now (the builder's own price for that time).
func gems_now(o: Dictionary) -> int:
	return game.builds.gems_for(left(o))


func finish_now(uid: int) -> bool:
	var o := game.object_by_uid(uid)
	var cost := gems_now(o)
	if o.is_empty() or not building(o) or cost <= 0 or not game.spend_gems(cost):
		return false
	o["build_end"] = game.now()
	finish_due()
	return true


## Every stage whose time is up now stands: its landmark moves up a stage, gives what it unlocks and says so.
func finish_due() -> void:
	for o: Dictionary in game.objects:
		if is_landmark(o) and building(o) and left(o) == 0:
			_finish(o)


func _finish(o: Dictionary) -> void:
	var id := str(o["id"])
	var built: Dictionary = next(o)
	o.erase("build_end")
	o["given"] = {}
	o["stage"] = stage(o) + 1
	var gains := {}
	for thing: String in built.get("unlocks", []):   # (one not in the catalog yet waits for its release)
		if game.items.has(thing) and game.rewards.give(SOURCE, thing) != "":
			gains["item"] = thing
			o["got"] = (o.get("got", []) as Array) + [thing]   # (what building it has given, for its page)
	game.record("landmark_stage", id, int(o["stage"]))
	game.objects_updated(int(o["uid"]))
	game.save_game(true)
	# One simple box (owner, 9 Dec): well done, the stage's name, what was received.
	game.tell({"big": true, "picture": id, "title": tr("LANDMARK_BUILT") % tr(str(built.get("name", ""))),
		"words": tr("LANDMARK_BUILT_WORDS") % game.name_of(id), "gains": gains})


# ---------------------------------------------------------------- its daily harvest


## Whether `o` has something to take or do now: its harvest has come, or its next stage can be begun.
func ready(o: Dictionary) -> bool:
	return is_landmark(o) and (harvest_left(o) == 0 or can_build(o))


## Seconds until landmark `o` pays again.
func harvest_left(o: Dictionary) -> int:
	return maxi(0, int(o.get("harvested", 0)) + int(data.get("harvest_every", 86400)) - game.now())


## What `o` pays a day at its stage, as [coins, xp].
func harvest_of(o: Dictionary) -> Array:
	var row: Dictionary = stages(str(o["id"]))[stage(o)]
	return row.get("harvest", [0, 0])


## Takes landmark `uid`'s daily harvest: its coins and XP, and by chance one material (the one of its three held
## least). Returns what it gave ({} when its harvest has not come).
func harvest(uid: int) -> Dictionary:
	var o := game.object_by_uid(uid)
	if o.is_empty() or not is_landmark(o) or harvest_left(o) > 0:
		return {}
	o["harvested"] = game.now()
	var pay := harvest_of(o)
	var got := {"coins": int(pay[0]), "xp": int(pay[1])}
	game.add_coins(int(pay[0]))
	game.add_xp(int(pay[1]))
	var chance := float(data.get("harvest_material", 0)) / PERCENT
	if not finished(o) and game.rolls.roll("landmark_material", chance):   # not-ui (its row in data/rolls.json)
		var least := ""
		for m in materials(str(o["id"])):
			if least == "" or int(game.parts.get(m, 0)) < int(game.parts.get(least, 0)):
				least = m
		add_material(least, 1)
		got["material"] = least
	game.record("landmark_harvest", str(o["id"]))
	game.objects_updated(uid)
	game.queue_save()
	return got


## Hands the player `n` of landmark material `material` (from any of its sources).
func add_material(material: String, n: int) -> void:
	if n > 0:
		game.daily.add_part(material, n)


# ---------------------------------------------------------------- where materials come from (data `sources`)


## The material the farm's landmarks are shortest of: of an unfinished landmark's three, the one whose next stage
## lacks most beyond what is held ("" with no landmark still to build). Every source gives this one.
func wanted() -> String:
	var best := ""
	var most := 0
	for o: Dictionary in game.objects:
		if not is_landmark(o) or finished(o):
			continue
		for m in materials(str(o["id"])):
			var lack := missing(o, m) - int(game.parts.get(m, 0))
			if best == "" or lack > most:
				best = m
				most = lack
	return best


## How many a day source `source` gives (data `sources`).
func a_day(source: String) -> int:
	return int((data.get("sources", {}) as Dictionary).get(source, 0))


## An order that pays a part: the landmark material it pays in place of a building part ("" for the usual part:
## no landmark to build, or the day's orders have promised theirs).
func order_part() -> String:
	if game.day_number() != day:
		day = game.day_number()
		from_orders = 0
	var m := wanted()
	if m == "" or from_orders >= a_day("orders"):
		return ""
	from_orders += 1
	return m


## Whether landmark `o` may ask the neighbours today (once a day, while it has a stage to build).
func can_ask(o: Dictionary) -> bool:
	return game.social.enabled() and is_landmark(o) and not finished(o) and int(o.get("asked", -1)) != game.day_number()


## Asks the neighbours for the material landmark `uid` is shortest of: up to `sources.neighbours` of them send one.
func ask(uid: int) -> bool:
	var o := game.object_by_uid(uid)
	var m := wanted()
	if o.is_empty() or m == "" or not can_ask(o):
		return false
	if not game.social.post_request({"what": InboxItem.PART, "id": m, "n": a_day("neighbours")}, uid):
		return false
	o["asked"] = game.day_number()
	game.queue_save()
	return true


func save_to(d: Dictionary) -> void:
	d["landmarks"] = {"day": day, "orders": from_orders, "royal": maxi(royal_day, 0), "title": title_pick}


func load_from(d: Dictionary) -> void:
	var saved := int_map(d.get("landmarks", {}))
	day = int(saved.get("day", 0))
	from_orders = int(saved.get("orders", 0))
	royal_day = int(saved.get("royal", 0)) if saved.has("royal") else -1
	title_pick = int(saved.get("title", 0))


func reset() -> void:
	day = 0
	from_orders = 0
	royal_day = -1
	title_pick = 0


# ---------------------------------------------------------------- what a finished landmark gives


## The finished landmarks on the farm, as their rows of data.
func _finished_rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for o: Dictionary in game.objects:
		if is_landmark(o) and finished(o):
			out.append(data["landmarks"][str(o["id"])])
	return out


## The titles the farm's finished landmarks give (string keys), in order.
func titles() -> Array[String]:
	var out: Array[String] = []
	for row in _finished_rows():
		for t: String in row.get("titles", []):
			if not out.has(t):
				out.append(t)
	return out


## The title worn on the player's card ("" with none earned).
func title() -> String:
	var all := titles()
	return "" if all.is_empty() else all[posmod(title_pick, all.size())]


## Wears the next of the titles earned.
func next_title() -> void:
	title_pick += 1
	game.queue_save()


## A finished landmark's own orders (its row's `orders`): {} when none is due (none finished, or today's came).
func royal_order_due() -> Dictionary:
	if royal_day == game.day_number():
		return {}
	for row in _finished_rows():
		if row.has("orders"):
			return row["orders"]
	return {}


## Makes order pay `pay` a royal order's: more XP, and now and then the gift the farm does not own yet (a roll).
func royal_order(pay: Dictionary) -> void:
	var rules := royal_order_due()
	if rules.is_empty():
		return
	royal_day = game.day_number()
	pay["xp"] = roundi(float(pay.get("xp", 0)) * float(rules.get("xp", 1.0)))
	var chance := float(rules.get("gift_chance", 0)) / PERCENT
	for gift: String in rules.get("gifts", []):
		if game.buildings.owned(gift) == 0 and game.rolls.roll("royal_order_gift", chance):   # not-ui (data/rolls.json)
			pay["give"] = gift
			pay.erase("potions")
			break


# ---------------------------------------------------------------- the showcase, the clock


## The showcase farm: its castle half built (the corner towers up), some of the next stage's materials in, a few
## more in hand, and its harvest ready.
func showcase() -> void:
	for o: Dictionary in game.objects:
		if not is_landmark(o):
			continue
		var id := str(o["id"])
		o["stage"] = mini(3, top(id))
		o["given"] = {}
		o["harvested"] = 0
		for m in materials(id):
			o["given"][m] = int(next(o).get("needs", 0)) / 2
			game.parts[m] = maxi(int(game.parts.get(m, 0)), 5)


func shift_clock(seconds: int) -> void:
	for o: Dictionary in game.objects:
		if not is_landmark(o):
			continue
		for key: String in ["build_end", "harvested"]:
			if o.has(key):
				o[key] = int(o[key]) - seconds
