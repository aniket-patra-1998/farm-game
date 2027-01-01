class_name OrderSystem
extends GameSystem
## Orders (docs/ORDERS.md; owner, 5 Dec: delivery requests, rarity by level, a rank that grows like a bounty). The
## neighbours ask for goods the farm makes now: crops it grows, its animals' and trees' produce, from level 25 its
## crafted goods. An order the player starts fills its crate from the farm: each requested crop harvested and each
## product collected goes in instead of being sold (`take`, called where harvests and collections pay). Goods
## already held (bushels, crafted goods) can be put in at once (`put_held`). Sent when full, it pays by its rarity,
## the game's own four: coins and XP; a building part; a young animal of a kind the farm keeps; a prize. Rarer
## orders come more often as the level and the delivery rank rise. Every number is data/orders.json. Reached as
## `Game.orders`.
##
## An order: {"who", "rarity", "goods" (id -> need), "crate" (id -> have), "on" (started), "worth" (what its goods
## would have sold for), "unit" (id -> coins a good would have sold for), "pay" ({"coins", "xp", "points", "give",
## "potions", "part"})}. A slot with no order is {"next": when one comes}.

const DATA := "res://data/orders.json"
const SOURCE := "orders"        # not-ui (the rewards table's row: data/rewards.json)
const RARITIES := ["common", "uncommon", "rare", "legendary"]   # not-ui (data/feedback.json's, least to most)
const NEXT := "next"            # not-ui (an empty slot's field)
const CROPS := "@crop_unlocked"     # not-ui (GoalSystem's picks: every crop unlocked..)
const QUICK_CROPS := "@crop_quick"  # not-ui (..and those that ripen within a day's play)

var data := {}
var slots: Array = []           # each an order, or {"next": time}
var points := 0                 # delivery points, ever


func load_data() -> void:
	data = DataFile.read(DATA)


func reset() -> void:
	slots = []
	points = 0


func save_to(d: Dictionary) -> void:
	d["orders"] = {"slots": slots.duplicate(true), "points": points}


func load_from(d: Dictionary) -> void:
	reset()
	var o: Variant = d.get("orders", {})
	if typeof(o) != TYPE_DICTIONARY:
		return
	var held: Variant = SaveCheck.whole(o.get("points", 0))
	points = maxi(0, int(held)) if held != null else 0
	if typeof(o.get("slots")) == TYPE_ARRAY:
		for s: Variant in o["slots"]:
			if typeof(s) == TYPE_DICTIONARY and (s.has(NEXT) or _sound(s)):
				slots.append(s)


## An order from a save whose goods the game still knows (an item since removed drops the order).
func _sound(s: Dictionary) -> bool:
	if typeof(s.get("goods")) != TYPE_DICTIONARY or not RARITIES.has(str(s.get("rarity", ""))):
		return false
	for id: String in s["goods"]:
		if not _known(id):
			return false
	return true


func shift_clock(seconds: int) -> void:
	for s: Dictionary in slots:
		if s.has(NEXT):
			s[NEXT] = int(s[NEXT]) - seconds


## The showcase farm: a full board, one order started and half filled, one full and ready to send.
func showcase() -> void:
	if not open():
		return
	points = int(data["ranks"][3])
	refresh(true)
	for k in mini(2, slots.size()):
		var s: Dictionary = slots[k]
		if s.has(NEXT):
			continue
		s["on"] = true
		for id: String in s["goods"]:
			s["crate"][id] = int(s["goods"][id]) if k == 1 else int(s["goods"][id]) / 2


# ---------------------------------------------------------------- the board


## Whether orders are open on this farm now (the release has them; the level is reached).
func open() -> bool:
	return Release.on("orders") and game.level() >= int(data.get("level", 1))


## Delivery rank (1 to the table's last).
func rank() -> int:
	var r := 0
	for need in data["ranks"]:
		if points >= int(need):
			r += 1
	return maxi(r, 1)


## Points into the rank in hand and the points it needs to the next: [have, need] ([0, 0] at the top).
func rank_progress() -> Array:
	var r := rank()
	var table: Array = data["ranks"]
	if r >= table.size():
		return [0, 0]
	return [points - int(table[r - 1]), int(table[r]) - int(table[r - 1])]


## How many orders the board holds at the rank in hand.
func slot_count() -> int:
	var n := 0
	for row: Array in data["slots"]:
		if rank() >= int(row[0]):
			n = int(row[1])
	return n


## The orders on the board now (filled slots), and how many slots wait for one.
func orders() -> Array:
	return slots.filter(func(s: Dictionary) -> bool: return not s.has(NEXT))


## Fills the board: a slot whose wait is over gets a new order; a rank-up's new slots open at once. `now`: every
## empty slot gets one now (a new board, the showcase).
func refresh(now := false) -> void:
	if not open():
		return
	while slots.size() < slot_count():
		slots.append({NEXT: game.now()})
	var changed := false
	for k in slots.size():
		var s: Dictionary = slots[k]
		if s.has(NEXT) and (now or int(s[NEXT]) <= game.now()):
			var made := make()
			if not made.is_empty():
				slots[k] = made
				changed = true
	if changed:
		game.inventory_changed.emit()


## Seconds until the soonest empty slot gets an order (-1 when none waits).
func next_in() -> int:
	var best := -1
	for s: Dictionary in slots:
		if s.has(NEXT):
			var left := maxi(0, int(s[NEXT]) - game.now())
			if best < 0 or left < best:
				best = left
	return best


## How many started orders have a full crate (the board's count on the HUD).
func ready_count() -> int:
	return orders().filter(func(o: Dictionary) -> bool: return is_full(o)).size()


func is_full(o: Dictionary) -> bool:
	if o.has(NEXT):
		return false
	for id: String in o["goods"]:
		if int(o["crate"].get(id, 0)) < int(o["goods"][id]):
			return false
	return true


# ---------------------------------------------------------------- making an order


## A new order for this farm now ({} when it makes nothing an order could ask for).
func make() -> Dictionary:
	var rarity := pick_rarity()
	var goods := _goods_for(rarity)
	while goods.is_empty() and rarity != "common":   # (nothing for a rarer one yet: a plainer one)
		rarity = RARITIES[RARITIES.find(rarity) - 1]
		goods = _goods_for(rarity)
	if goods.is_empty():
		return {}
	var unit := {}
	var worth := 0
	for id: String in goods:
		unit[id] = unit_value(id)
		worth += int(unit[id]) * int(goods[id])
	var neighbours: Array = game.social.roster()
	var who := str(neighbours[_any(neighbours)]) if not neighbours.is_empty() else ""
	var made := {"who": who, "rarity": rarity, "goods": goods, "crate": {}, "on": false, "worth": worth, "unit": unit,
		"pay": _pay(rarity, worth)}
	return made


## A rarity for a new order: by the level's chances (data `chances`, in a line between rows), raised by the
## delivery rank, only those open at the level; a rare or legendary one only while its week's cap has room.
func pick_rarity() -> String:
	var odds := chances()
	var k := RollSystem.weighted_index(game.rng, RARITIES.map(func(r: String) -> float: return float(odds.get(r, 0.0))))
	var rarity: String = RARITIES[maxi(k, 0)]
	var capped := false   # (its week's most already came: RollSystem's capped rolls)
	if rarity == "rare":
		capped = not game.rolls.roll("order_rare", 1.0)
	elif rarity == "legendary":
		capped = not game.rolls.roll("order_legendary", 1.0)
	if capped:
		rarity = "uncommon"
	return rarity


## Each rarity's chance (percent) at the level in hand and rank, those not yet open at 0.
func chances() -> Dictionary:
	var lv := game.level()
	var rows: Array = data["chances"]
	var lo: Array = rows[0]
	var hi: Array = rows[rows.size() - 1]
	for k in rows.size() - 1:
		if lv >= int(rows[k][0]) and lv <= int(rows[k + 1][0]):
			lo = rows[k]
			hi = rows[k + 1]
	var t := 0.0 if int(hi[0]) == int(lo[0]) else clampf(float(lv - int(lo[0])) / float(int(hi[0]) - int(lo[0])), 0.0, 1.0)
	var out := {}
	for r: String in RARITIES:
		out[r] = lerpf(float(lo[1][r]), float(hi[1][r]), t) if lv >= int(lo[0]) else float(lo[1][r])
	for r: String in data["rank_boost"]:
		var more := float(data["rank_boost"][r]) * (rank() - 1)
		out[r] = float(out[r]) + more
		out["common"] = maxf(0.0, float(out["common"]) - more)
	for r: String in RARITIES:
		if lv < int(data["rarities"][r]["from"]):
			out[r] = 0.0
	return out


## The goods an order of `rarity` asks: id -> how many ({} when the farm makes too little for it).
func _goods_for(rarity: String) -> Dictionary:
	var row: Dictionary = data["rarities"][rarity]
	var pool := _pool(rarity)
	if pool.is_empty():
		return {}
	var kinds := clampi(_between(row["kinds"]), 1, pool.size())
	var out := {}
	if bool(row.get("needs_produce", false)):
		var produce := pool.filter(func(id: String) -> bool: return not game.crops.has(id))
		if produce.is_empty():
			return {}
		var first: String = produce[_any(produce)]
		out[first] = _amount(first, row)
	while out.size() < kinds:
		var left := pool.filter(func(id: String) -> bool: return not out.has(id))
		if left.is_empty():
			break
		var id: String = left[_any(left)]
		out[id] = _amount(id, row)
	return out


## What an order of `rarity` may ask for on this farm now: crops unlocked (a common one only quick ones), the
## produce of the animals and trees it keeps; a legendary one a crafted good it knows or a crop it has mastered.
func _pool(rarity: String) -> Array:
	if bool(data["rarities"][rarity].get("special", false)):
		var special := _crafted()
		for id: String in game.goals.pick_candidates(CROPS):
			if game.mastery.stars(id) >= 1:
				special.append(id)
		return special.filter(func(id: String) -> bool: return Release.has(id))
	var crops: Array = game.goals.pick_candidates(QUICK_CROPS if rarity == "common" else CROPS).filter(
		func(id: String) -> bool: return not bool(game.crops[id].get("starter", false)))   # (not the first lesson's)
	var goods := _crafted() if bool(data["rarities"][rarity].get("goods", false)) else []
	return crops + _givers().keys() + goods


## The crafted goods the farm can make now (its buildings' recipes open at its level and star) or holds
## (owner, 5 Dec: crafted goods go to orders first).
func _crafted() -> Array:
	var out := []
	for rid: String in game.crafting.goods:
		out.append(rid)
	for o: Dictionary in game.objects:
		if not game.crafting.is_crafting(o) or game.under_construction(o):
			continue
		for r: RecipeDef in game.crafting.recipes_of(str(o["id"])):
			if not out.has(r.id) and not r.makes_feed() and game.crafting.recipe_unlocked(o, r.id):
				out.append(r.id)
	return out


## The produce the farm's animals and trees give, and how many give each: ingredient id -> givers.
func _givers() -> Dictionary:
	var out := {}
	for o: Dictionary in game.objects:
		var ids := {str(o["id"]): 1}
		if game.is_home(o):
			ids = o.get("inside", {})
		for id: String in ids:
			var p := game.crafting.produce_of(id)
			if p != "" and Release.has(p):
				out[p] = int(out.get(p, 0)) + int(ids[id])
	return out


## How many of `id` an order asks: its rarity's visits of what the farm makes of it in one.
func _amount(id: String, row: Dictionary) -> int:
	var visits := lerpf(float(row["visits"][0]), float(row["visits"][1]), game.rng.randf())
	var per_visit := 1.0
	if game.crops.has(id):
		per_visit = float(_plots()) * float(data["visit_plots"])
	elif game.crafting.goods.has(id) or game.catalog.get_def(id) is RecipeDef:
		per_visit = 1.0
	else:
		per_visit = float(_givers().get(id, 1))
	var least := int(data["least"]) if not game.catalog.get_def(id) is RecipeDef else 1
	return clampi(roundi(per_visit * visits), least, maxi(least, int(data["most"])))


func _plots() -> int:
	var n := 0
	for i in game.plots.size():
		if game.on_farm(i) and str(game.plots[i].get("state", "")) != "grass":
			n += 1
	return maxi(n, 4)


## One of `list`, each as likely (RollSystem's one rule for a pick).
func _any(list: Array) -> int:
	return maxi(0, RollSystem.weighted_index(game.rng, list.map(func(_x: Variant) -> float: return 1.0)))


func _between(pair: Array) -> int:
	return int(pair[0]) if int(pair[0]) >= int(pair[1]) else game.rng.randi_range(int(pair[0]), int(pair[1]))


## What one of `id` would have sold for: a crop's coins a harvest, a produce's coins a collect of what gives it,
## a crafted good's Market value.
func unit_value(id: String) -> int:
	if game.crops.has(id):
		return game.field.sells_for(id, false)
	if game.catalog.get_def(id) is RecipeDef:
		return maxi(1, (game.catalog.get_def(id) as RecipeDef).sell_price(game.catalog, 0))
	var best := 0
	for o: Dictionary in game.objects:   # (what the cheapest of the farm's givers of it pays a collect)
		var ids := {str(o["id"]): 1}
		if game.is_home(o):
			ids = o.get("inside", {})
		for g: String in ids:
			if game.crafting.produce_of(g) == id:
				var pays := int(game.item_data(g).get("payout", 0))
				if pays > 0 and (best == 0 or pays < best):
					best = pays
	return maxi(best, game.crafting.value_of(id))


func _known(id: String) -> bool:
	return game.crops.has(id) or game.catalog.get_def(id) != null


## What an order of `rarity` worth `worth` pays.
func _pay(rarity: String, worth: int) -> Dictionary:
	var row: Dictionary = data["rarities"][rarity]
	var need := game.xp_for_level(game.level() + 1) - game.xp_for_level(game.level())
	var pay := {"xp": maxi(1, roundi(float(need) * float(data["xp_share"]) * float(row["xp"]))),
		"points": int(row["points"]), "pass": int(row.get("pass", 0))}
	if bool(row.get("coins", false)):
		pay["coins"] = roundi(float(worth) * _coins_share())
	if bool(row.get("part", false)):
		var parts: Array = data["parts"]
		var landmark := game.landmarks.order_part()   # (a landmark being built: some orders pay its material)
		pay["part"] = landmark if landmark != "" else parts[_any(parts)]
	if bool(row.get("young", false)):
		pay["give"] = _young()
	if bool(row.get("prize", false)):
		_prize(pay)
	return pay


func _coins_share() -> float:
	for row: Array in data["coins_by_level"]:
		if game.level() <= int(row[0]):
			return float(row[1])
	return 1.0


## A young animal of a kind the farm keeps (a home it owns), "" for none.
func _young() -> String:
	var kinds := []
	for o: Dictionary in game.objects:
		for id in game.merges.stands_for(str(o["id"])):
			var y := str(data["young_of_home"].get(id, ""))
			if y != "" and not kinds.has(y) and game.rewards.allowed(y, SOURCE):
				kinds.append(y)
	if kinds.is_empty():
		return ""
	return kinds[_any(kinds)]


## A legendary order's prize, into `pay`: a breed of a kept family the farm does not own yet, a bred young with a
## pattern, or Love Potions (data `prizes`, by weight; one that can't be had here is passed over).
func _prize(pay: Dictionary) -> void:
	var rows: Array = data["prizes"]
	var weights := rows.map(func(r: Array) -> float: return float(r[1]))
	while true:
		var k := RollSystem.weighted_index(game.rng, weights)
		if k < 0:
			break
		var give := _breed() if rows[k][0] == "breed" else (_bred() if rows[k][0] == "bred" else "")
		if give != "":
			pay["give"] = give
			return
		if rows[k][0] == "potions" and not game.breeding.lines().is_empty():
			pay["potions"] = int(data["prize_potions"])
			return
		weights[k] = 0.0
	pay["coins"] = roundi(float(pay.get("xp", 0)) * 10.0)   # (nothing to give here: some coins instead)


## A breed the farm does not own yet, of a family whose home it keeps, unlocked and sold for coins ("" for none).
func _breed() -> String:
	var owned := {}
	var homes := {}
	for o: Dictionary in game.objects:
		owned[str(o["id"])] = true
		homes[str(o["id"])] = true
		for id: String in o.get("inside", {}):
			owned[id] = true
	var out := []
	for id: String in game.item_order:
		var it: Dictionary = game.items[id]
		if str(it.get("kind", "")) != "animal" or owned.has(id) or int(it.get("cost", 0)) <= 0 \
				or not game.rewards.allowed(id, SOURCE):
			continue
		for h: String in game.catalog.homes_of(id):
			if homes.has(h):
				out.append(id)
				break
	return out[_any(out)] if not out.is_empty() else ""


## A bred young with a pattern, of a breeding line whose home the farm keeps ("" for none).
func _bred() -> String:
	var homes := {}
	for o: Dictionary in game.objects:
		for id in game.merges.stands_for(str(o["id"])):
			homes[id] = true
	var lines := game.breeding.lines().filter(func(n: String) -> bool:
		return homes.has(str(game.breeding.line(n)["home"])))
	if lines.is_empty():
		return ""
	var name: String = lines[_any(lines)]
	var offers := game.breeding.father_offers(name).filter(func(o: Dictionary) -> bool: return o.has("coins"))
	if offers.is_empty():
		return ""
	var father: String = offers[_any(offers)]["id"]
	var l := game.breeding.line(name)
	var look := BreedId.look_of(father)
	var colours: Array = l["colours"]
	look["coat"] = colours[_any(colours)]
	var young := BreedId.make(str(l["young"]), look, str(l["mother"]))
	return young if game.breeding.know(young) else ""


# ---------------------------------------------------------------- the crate


## Starts (or stops) order `k`: started, it takes its goods from the farm's harvests and collections.
func start(k: int, on := true) -> bool:
	var o := _order(k)
	if o.is_empty():
		return false
	o["on"] = on
	game.inventory_changed.emit()
	return true


## The slots whose order has not been started (`start_all`).
func to_start() -> Array[int]:
	var out: Array[int] = []
	for k in slots.size():
		var o := _order(k)
		if not o.is_empty() and not bool(o.get("on", false)) and not is_full(o):
			out.append(k)
	return out


## Starts every order on the board not started yet. Returns how many.
func start_all() -> int:
	var waiting := to_start()
	for k in waiting:
		start(k)
	return waiting.size()


## Sends every order whose crate is full, each paid as if sent alone (`send`). Returns how many.
func send_all() -> int:
	var sent := 0
	for k in slots.size():
		if not send(k).is_empty():
			sent += 1
	return sent


func _order(k: int) -> Dictionary:
	return slots[k] if k >= 0 and k < slots.size() and not (slots[k] as Dictionary).has(NEXT) else {}


## Up to `n` of good `id` just made on the farm, taken into started orders' crates (the oldest first). Returns how
## many were taken: those are not sold.
func take(id: String, n: int) -> int:
	if n <= 0 or not open():
		return 0
	var taken := 0
	for o: Dictionary in orders():
		if not bool(o.get("on", false)) or not o["goods"].has(id):
			continue
		var room := int(o["goods"][id]) - int(o["crate"].get(id, 0))
		var put := mini(room, n - taken)
		if put > 0:
			o["crate"][id] = int(o["crate"].get(id, 0)) + put
			taken += put
		if taken >= n:
			break
	if taken > 0:
		game.inventory_changed.emit()
	return taken


## The coins of a collection of `obj` (`earned` in all) that went into crates instead: each animal or tree in it
## whose produce a started order still needs gives its share to the crate.
func take_collect(obj: Dictionary, earned: int) -> int:
	if earned <= 0 or not open():
		return 0
	var ids := {str(obj["id"]): 1}
	if game.is_home(obj):
		ids = obj.get("inside", {})
	var all := 0
	var kept := 0
	for id: String in ids:
		var pays := int(game.item_data(id).get("payout", 0)) * int(ids[id])
		all += pays
		var p := game.crafting.produce_of(id)
		if p != "":
			var taken := take(p, int(ids[id]))
			kept += int(game.item_data(id).get("payout", 0)) * taken
	return roundi(float(earned) * float(kept) / float(all)) if all > 0 else 0


## Who a harvest of `id` would go to now: the started order with room for it ("" for none: it is sold).
func taker_of(id: String) -> String:
	for o: Dictionary in orders():
		if bool(o.get("on", false)) and o["goods"].has(id) and int(o["crate"].get(id, 0)) < int(o["goods"][id]):
			return str(o["who"])
	return ""


## Puts what the farm already holds of order `k`'s goods (bushels, crafted goods) into its crate. Returns how
## many went in.
func put_held(k: int) -> int:
	var o := _order(k)
	if o.is_empty():
		return 0
	var put := 0
	for id: String in o["goods"]:
		var room := int(o["goods"][id]) - int(o["crate"].get(id, 0))
		var store: Dictionary = game.crafting.goods if game.crafting.goods.has(id) else game.crafting.bushels
		var n := mini(room, int(store.get(id, 0)))
		if n > 0:
			store[id] = int(store[id]) - n
			if int(store[id]) <= 0:
				store.erase(id)
			o["crate"][id] = int(o["crate"].get(id, 0)) + n
			put += n
	if put > 0:
		game.inventory_changed.emit()
	return put


## How many of order `k`'s goods are still missing.
func missing(k: int) -> int:
	var o := _order(k)
	var n := 0
	for id: String in o.get("goods", {}):
		n += maxi(0, int(o["goods"][id]) - int(o["crate"].get(id, 0)))
	return n


## Gems to fill order `k`'s crate: each missing good at its worth or what an order pays for it, the more
## (Game.gems_for_coins), at least `gems_each`: gems never buy an order's coins for less than a gem is worth.
func gems_to_fill(k: int) -> int:
	var o := _order(k)
	var gems := 0
	for id: String in o.get("goods", {}):
		var n := maxi(0, int(o["goods"][id]) - int(o["crate"].get(id, 0)))
		if n > 0:
			var each := maxi(unit_value(id), pays_for(id))
			gems += n * game.gems_for_coins(each, int(data["gems_each"]))
	return gems


## The coins an order pays for one of `id` now (0 before orders open): the Farmers Market sells no cheaper.
func pays_for(id: String) -> int:
	return roundi(float(unit_value(id)) * _coins_share()) if open() else 0


## Fills order `k`'s crate for gems. Returns whether it did.
func fill_for_gems(k: int) -> bool:
	var o := _order(k)
	var cost := gems_to_fill(k)
	if o.is_empty() or cost <= 0 or not game.spend_gems(cost):
		return false
	for id: String in o["goods"]:
		o["crate"][id] = int(o["goods"][id])
	game.inventory_changed.emit()
	return true


# ---------------------------------------------------------------- sending and throwing away


## Sends order `k` (its crate full): its pay, its points, and the slot waits for the next. Returns its pay ({} when
## it could not be sent).
func send(k: int) -> Dictionary:
	var o := _order(k)
	if o.is_empty() or not is_full(o):
		return {}
	var pay: Dictionary = o["pay"]
	var before := rank()
	game.add_coins(int(pay.get("coins", 0)))
	game.add_xp(int(pay.get("xp", 0)))
	if str(pay.get("part", "")) != "":
		game.daily.add_part(str(pay["part"]), 1)
	if str(pay.get("give", "")) != "":
		if BreedId.is_bred(str(pay["give"])):
			game.breeding.know(str(pay["give"]))
		game.rewards.give(SOURCE, str(pay["give"]))
	if int(pay.get("potions", 0)) > 0:
		game.breeding.add_potions(int(pay["potions"]))
	points += int(pay.get("points", 0))
	game.farm_pass.add_points(int(pay.get("pass", 0)))   # (orders count for the Farm Pass: owner, 6 Dec)
	game.record("deliver", str(o["rarity"]))
	slots[k] = {NEXT: game.now() + _wait("wait_send")}
	for r in range(before + 1, rank() + 1):
		game.message.emit(tr("ORDERS_RANK_UP") % r)
		if r % int(data["rank_potion_every"]) == 0 and not game.breeding.lines().is_empty():
			game.breeding.add_potions(1)
	refresh()
	game.inventory_changed.emit()
	game.queue_save()
	return pay


## Throws order `k` away: a new one after a wait (what was in its crate is lost, as the order is). Returns whether
## it did.
func throw_away(k: int) -> bool:
	if _order(k).is_empty():
		return false
	slots[k] = {NEXT: game.now() + _wait("wait_throw")}
	game.inventory_changed.emit()
	game.queue_save()
	return true


## A watched ad: the soonest empty slot's wait is over now (AdOffers caps it a day).
func skip_wait() -> void:
	for s: Dictionary in slots:
		if s.has(NEXT) and int(s[NEXT]) > game.now():
			s[NEXT] = game.now()
			break
	refresh()


func _wait(key: String) -> int:
	for row: Array in data[key]:
		if game.level() <= int(row[0]):
			return int(row[1])
	return int(data[key][data[key].size() - 1][1])
