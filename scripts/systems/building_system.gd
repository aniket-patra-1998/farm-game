class_name BuildingSystem
extends GameSystem
## The rules a building answers to, in one place, each answered with a Verdict: yes, or no and why.
##   can_buy      its level, its price, and how many one farm may have (FarmVille: 5 Dairy Farms, 3
##                crafting buildings in all, 1 of most others)
##   can_expand   the next size: not past the biggest, not while it's still a frame, materials in hand
##   can_sell     not the Barn, Farmhouse or Mailbox, not with anyone inside (they'd have nowhere to go)
## and the materials a frame or a size still needs can be bought with gems, as FarmVille sold them for
## Farm Cash. Who may move into a home is the housing system's (Game.homes.fit), which answers the same way.
## The UI asks here and shows the reason; it never repeats a rule. Reached as `Game.buildings`; it keeps
## no state of its own.

enum Why { OK, UNKNOWN, LEVEL, COINS, GEMS, LIMIT, GROUP_LIMIT, BIGGEST, FRAME, MATERIALS, SOMEONE_INSIDE, KEPT,
	REQUIRES, OFF_FARM, TAKEN, PLANTED, CROWDED, WRONG_KIND, FULL, NOT_BUILT, HAS_ONE, BARN_BROKEN, BUILD_FIRST,
	CANT_STORE, NOT_A_FRAME, NOT_TURNABLE, AT_WORK, DOWNLOAD, NO_SWAP, BUILDER_BUSY }

## How a home's fit (HousingSystem.Fit, what lights homes up while dragging) reads as a rule's answer.
const FIT_WHY := {
	HousingSystem.Fit.FITS: Why.OK,
	HousingSystem.Fit.WRONG_KIND: Why.WRONG_KIND,
	HousingSystem.Fit.FULL: Why.FULL,
	HousingSystem.Fit.NOT_BUILT: Why.NOT_BUILT,
	HousingSystem.Fit.HAS_ONE: Why.HAS_ONE,
	HousingSystem.Fit.BARN_BROKEN: Why.BARN_BROKEN,
	HousingSystem.Fit.BUILD_FIRST: Why.BUILD_FIRST,
}

## How many of one item a farm may hold, by kind (FarmVille capped these too). Buildings are BuildingDef.limit().
## Buildings that stay where they are: the starter Barn and the Farmhouse.
const KEPT := ["barn", "farmhouse", "mailbox"]   # (the mailbox opens the inbox: sold by mistake, 28 Nov)
const DAY_SECONDS := 86400

var _deal_key := ""   # the day and level today's deal was chosen for
var _deal := ""


## Whether something can be done, and if not, why (with the message to show).
class Verdict:
	var why: BuildingSystem.Why
	var text: String     ## what to tell the player (empty when it's a yes)
	var short: String    ## a word or two for a button ("Level 12", "1 per farm")

	func _init(reason: BuildingSystem.Why, words := "", label := "") -> void:
		why = reason
		text = words
		short = label

	func ok() -> bool:
		return why == BuildingSystem.Why.OK


static func yes() -> Verdict:
	return Verdict.new(Why.OK)


## How many of an item the farm holds in all: standing on the farm (frames included: a frame is one of them,
## half-built), inside a home or Garage, or put away in the barn.
func owned(id: String) -> int:
	var n := 0
	for o in game.objects:
		if o["id"] == id and not o.get(game.WRECK, false):   # (the old Tractor is the farm's, not bought)
			n += 1
		elif o["id"] != id and game.merges.is_a(str(o["id"]), id) and not game.under_construction(o):
			n += 1   # (a merged home is still one of each home it is made from; while its egg warms, they stand)
		n += int((o.get("inside", {}) as Dictionary).get(id, 0))
	for o in game.storage.stored:
		if o["id"] == id:
			n += 1
		n += int((o.get("inside", {}) as Dictionary).get(id, 0))   # (a home put by whole, with who lives in it)
	return n


## How many of an item one farm may have.
func limit_of(id: String) -> int:
	if game.landmarks.has(id):
		return 1   # (one of each landmark a farm)
	if game.is_building_item(id):
		return game.building_def(id).limit()
	match str(game.item_data(id).get("kind", "")):
		"vehicle":
			return Balance.i("buildings.limit_vehicle")
		"decor":
			return Balance.i("buildings.limit_decor")
	return Balance.i("buildings.limit_living")


## How many of a limit group's buildings are on the farm.
func group_owned(group: String) -> int:
	var n := 0
	for o in game.objects:
		var def := game.building_def(str(o["id"]))
		if def != null and def.limit_group() == group:
			n += 1
	return n


## Old saves could hold a vehicle both standing on the farm and in a Garage. Keeps one of each vehicle (the one
## in the Garage first), and gives the coins for the others back. Returns how many were taken away.
func trim_extra_vehicles() -> int:
	var removed := 0
	for id: String in game.item_order:
		if game.item_data(id).get("kind", "") != "vehicle":
			continue
		while owned(id) > Balance.i("buildings.limit_vehicle"):
			var loose: Dictionary = {}
			for o in game.objects:
				if o["id"] == id and not o.get(game.WRECK, false):
					loose = o
					break
			if not loose.is_empty():
				game.remove_object(loose)
			else:
				var found := false
				for o in game.objects:
					var inside: Dictionary = o.get("inside", {})
					if int(inside.get(id, 0)) > 0:
						inside[id] = int(inside[id]) - 1
						if int(inside[id]) <= 0:
							inside.erase(id)
						found = true
						break
				if not found:
					break
			game.coins += int(game.item_data(id).get("cost", 0))
			removed += 1
	return removed


## Can one be bought now? Its level, then how many the farm may have, then its price.
func can_buy(id: String) -> Verdict:
	var it := game.item_data(id)
	if it.is_empty():
		return Verdict.new(Why.UNKNOWN)
	var unlock := int(it.get("unlock_level", 1))
	if game.level() < unlock:
		return Verdict.new(Why.LEVEL, tr("UNLOCKS_AT_LEVEL") % [it["name"], unlock], tr("LEVEL") % unlock)
	var gate := game.landmarks.sale_gate(id)   # (a landmark's theme set: earned by building, or sold from a stage)
	if not gate.is_empty():
		return Verdict.new(Why.REQUIRES, str(gate[0]), str(gate[1]))
	if AssetRegistry.away(id):   # (its file is not here yet: never a stand-in on the farm)
		if AssetPacks.shared.limited(id):
			return Verdict.new(Why.DOWNLOAD, tr("LIMITED_DOWNLOAD_FIRST") % it["name"], tr("DOWNLOAD_SHORT"))
		AssetPacks.shared.want(AssetRegistry.file_of(AssetRegistry.entry(id), {}))   # (fetched now, if not already)
		return Verdict.new(Why.DOWNLOAD, tr("ITEM_DOWNLOADING") % it["name"], tr("DOWNLOAD_SHORT"))
	var unmet := Requirements.first_unmet(game, id)
	if not unmet.is_empty():
		return Verdict.new(Why.REQUIRES, tr("NEEDS_X") % unmet["text"], tr("NEEDS_SHORT"))
	var limit := limit_of(id)
	if owned(id) >= limit:
		return Verdict.new(Why.LIMIT, tr("LIMIT_REACHED") % [limit, it["name"]], tr("LIMIT_SHORT") % limit)
	var def := game.building_def(id)
	if def != null:
		if def.limit_group() != "" and group_owned(def.limit_group()) >= def.group_limit():
			return Verdict.new(Why.GROUP_LIMIT, tr("GROUP_LIMIT_REACHED") % def.group_limit(),
				tr("LIMIT_SHORT") % def.group_limit())
	if BuildTimers.KINDS.has(str(it.get("kind", ""))) and game.builds.busy():   # (one build at a time, owner 4 Dec)
		return Verdict.new(Why.BUILDER_BUSY, game.builds.busy_words(), tr("BUILDER_BUSY_SHORT"))
	var price := price_of(id)
	if price.has("gems") and game.gems < int(price["gems"]):
		return Verdict.new(Why.GEMS, tr("NOT_ENOUGH_GEMS_FOR_A") % it["name"])
	if price.has("coins") and game.coins < int(price["coins"]):
		return Verdict.new(Why.COINS, tr("NOT_ENOUGH_COINS_FOR_A") % it["name"])
	if price.has("coins") and game.level() < Balance.i("economy.keep_coins_until_level") \
			and game.coins - int(price["coins"]) < Balance.i("economy.keep_coins") and not game.goals.asks_to_buy(id):
		return Verdict.new(Why.COINS, tr("KEEP_COINS_FOR_FIELDS") % UiTheme.number(Balance.i("economy.keep_coins")))
	return yes()


## What one costs now: {"coins": n} or {"gems": n} (a crafting building's price rises with each owned).
func price_of(id: String) -> Dictionary:
	var it := game.item_data(id)
	if it.get("kind", "") == "crafting":
		return game.crafting.crafting_price(id)
	if it.has("gem_cost"):
		return {"gems": int(it["gem_cost"])}
	if id == deal_id():
		return {"coins": roundi(int(it.get("cost", 0)) * (1.0 - Balance.f("market.deal_off")))}
	return {"coins": int(it.get("cost", 0))}


## Today's deal (audit 27 Nov: something to want every visit): one Market item a day, market.deal_off cheaper,
## chosen by the date from what this player can buy for coins (market.deal_min_cost and up, not limited). The same
## all day for the same level; "" when none fits.
func deal_id() -> String:
	var key := "%d:%d" % [int(game.now() / DAY_SECONDS), game.level()]
	if key == _deal_key:
		return _deal
	_deal_key = key
	var pool: Array[String] = []
	for id: String in game.item_order:
		var it := game.item_data(id)
		if it.has("gem_cost") or str(it.get("kind", "")) in ["crop", "crafting", "material"] \
				or int(it.get("cost", 0)) < Balance.i("market.deal_min_cost") \
				or int(it.get("unlock_level", 1)) > game.level() or not Release.has(id) or game.limited.is_limited(id):
			continue
		pool.append(id)
	_deal = pool[hash(int(game.now() / DAY_SECONDS)) % pool.size()] if not pool.is_empty() else ""
	return _deal


## Can building `b` grow to its next size now?
func can_expand(b: Dictionary) -> Verdict:
	if not grows_by_size(b):
		return Verdict.new(Why.UNKNOWN)
	if game.under_construction(b):
		return Verdict.new(Why.FRAME, tr("FINISH_IT_FIRST"))
	if game.builds.upgrading(b):
		return Verdict.new(Why.AT_WORK, tr("UPGRADE_UNDER_WAY"))
	if game.building_def(str(b["id"])).grows_with_finds():
		return Verdict.new(Why.BIGGEST)  # it grows by itself, as more are found
	var need := game.land.expansion_needs(b)
	if need.is_empty():
		return Verdict.new(Why.BIGGEST, tr("FULLY_EXPANDED"))
	var unmet := Requirements.first_unmet_of(game, next_size_needs(b))
	if not unmet.is_empty():
		return Verdict.new(Why.REQUIRES, tr("NEEDS_X") % unmet["text"], tr("NEEDS_SHORT"))
	var short := missing(need)
	if not short.is_empty():
		return Verdict.new(Why.MATERIALS, tr("MATERIALS_SHORT") % describe(short))
	if game.coins < game.land.expansion_coins(b):
		return Verdict.new(Why.COINS, tr("NOT_ENOUGH_COINS_TO_EXPAND"))
	if game.builds.busy():
		return Verdict.new(Why.BUILDER_BUSY, game.builds.busy_words(), tr("BUILDER_BUSY_SHORT"))
	return yes()


## Whether `b` grows a size at a time with materials: a home, or a storing building such as the Barn (its Big Barn;
## the Barn was left out when only homes were asked, so its Expand never answered, tester 10 Dec).
func grows_by_size(b: Dictionary) -> bool:
	return not b.is_empty() and (game.is_home(b) or game.building_type(str(b["id"])) == "storing")


## What a building's next size or star asks for beyond its price (its size record's `requires`: a level,
## mastery stars; docs/PROGRESSION.md), {} at full size.
func next_size_needs(b: Dictionary) -> Dictionary:
	var def := game.building_def(str(b.get("id", "")))
	if def == null or game.level_of(b) >= def.sizes().size():
		return {}
	return def.size(game.level_of(b) + 1).get("requires", {})


## Can it be sold? Not the Barn or Farmhouse, nor a home with anyone inside.
func can_sell(o: Dictionary) -> Verdict:
	if o.is_empty() or o.get("stray", false):
		return Verdict.new(Why.UNKNOWN, tr("THAT_CAN_T_BE_SOLD"))
	if KEPT.has(str(o["id"])) or o.get(game.WRECK, false) or game.landmarks.is_landmark(o) \
			or not game.merges.merge_of(str(o["id"])).is_empty():   # (a landmark, a merged home: never sold)
		return Verdict.new(Why.KEPT, tr("THAT_CAN_T_BE_SOLD"))
	if not game.merges.egg_of(int(o.get("uid", -1))).is_empty():
		return Verdict.new(Why.AT_WORK, tr("MERGE_HOME_KEPT"))
	return yes()


## Whether selling `o` asks "Are you sure?" in a box (docs/QOL.md, 3) rather than on the quick second tap: it was
## bought with gems, is limited or a prize the Market doesn't sell, is built from materials (or a frame with some
## in), upgraded, holding animals or things, crafting, or cost market.sell_ask_coins and up.
func sell_asks(o: Dictionary) -> bool:
	var d := game.catalog.get_def(str(o.get("id", "")))
	if o.is_empty() or not d is PlaceableDef or not can_sell(o).ok():
		return false
	var p := d as PlaceableDef
	return p.gem_cost() > 0 or game.limited.is_limited(p.id) or not p.in_market() or p.built_in_place() \
		or (game.under_construction(o) and game.land.construction_progress(o) > 0.0) or game.level_of(o) > 1 \
		or game.inside_total(o) > 0 or not (o.get("slots", []) as Array).is_empty() \
		or p.coin_cost() >= Balance.i("market.sell_ask_coins")


## Can `item_id` stand at row, col (its top-left tile)? On the farm, on grass or empty plowed plots, never on
## crops or other things (`ignore_uid`: the thing being moved). `strict` also keeps a tree and a building off
## each other's edges (a tree's crown overhangs its tile, so it is never planted hard against a wall); laying
## the farm back down after loading is not strict, so no save moves.
func can_place(item_id: String, row: int, col: int, ignore_uid := -1, strict := true) -> Verdict:
	var why := place_why(item_id, row, col, ignore_uid, strict)
	match why:
		Why.OK:
			return yes()
		Why.OFF_FARM:
			return Verdict.new(why, tr("PLACE_OFF_FARM"))
		Why.TAKEN:
			var there := game.object_at(_first_taken(item_id, row, col, ignore_uid))
			return Verdict.new(why, tr("PLACE_TAKEN") % str(game.item_data(str(there.get("id", ""))).get("name",
				tr("SOMETHING"))))
		Why.PLANTED:
			return Verdict.new(why, tr("PLACE_PLANTED"))
		Why.CROWDED:
			return Verdict.new(why, tr("PLACE_CROWDED"))
	assert(false, "can_place: no message for reason %d" % why)   # not-ui
	return Verdict.new(why)


## Whether carried thing `item_id` may be let go at (row, col): as `can_place`, but what is in a merged home's way is
## put away for it (SiteClearing). The drop asks this; the ghost and the ground under it, `would_drop`.
func can_drop(item_id: String, row: int, col: int, ignore_uid := -1) -> Verdict:
	if ignore_uid == -1 and not game.merges.merge_of(item_id).is_empty():
		return game.merges.site.verdict(item_id, row, col)
	return can_place(item_id, row, col, ignore_uid)


## ..and only whether: what is drawn on every frame asks (no words made; a merged home's answer may be a moment old).
func would_drop(item_id: String, row: int, col: int, ignore_uid := -1) -> bool:
	if ignore_uid == -1 and not game.merges.merge_of(item_id).is_empty():
		return game.merges.site.glance(item_id, row, col)["ok"]
	return game.can_place(item_id, row, col, ignore_uid)


## The reason alone (no message): what whole-farm scans and per-frame checks ask (Game.can_place), so they
## build no strings.
func place_why(item_id: String, row: int, col: int, ignore_uid := -1, strict := true) -> Why:
	var fp := game.footprint(item_id)
	var n := game.farm_size
	if row < 0 or col < 0 or row + fp.y > n or col + fp.x > n:
		return Why.OFF_FARM
	for r in range(row, row + fp.y):
		for c in range(col, col + fp.x):
			var i := game.index_of(r, c)
			var holder := game.holder_at(i)
			if holder != -1 and holder != ignore_uid:
				return Why.TAKEN
			if game.plots[i].get("state", "grass") == "planted":
				return Why.PLANTED
	if strict and _crowds_neighbour(item_id, row, col, fp, ignore_uid):
		return Why.CROWDED
	return Why.OK


## Whose ground (row, col) is for `item_id`'s footprint there: the uid standing on its first taken tile, or -1. What
## the placing overlay rings when a spot is refused (the UI asks; it never works out ground itself).
func holder_in(item_id: String, row: int, col: int, ignore_uid := -1) -> int:
	var i := _first_taken(item_id, row, col, ignore_uid)
	return game.holder_at(i) if i != -1 else -1


## The first tile under the footprint that something else stands on (-1 if none).
func _first_taken(item_id: String, row: int, col: int, ignore_uid: int) -> int:
	var fp := game.footprint(item_id)
	for r in range(row, row + fp.y):
		for c in range(col, col + fp.x):
			var holder := game.holder_at(game.index_of(r, c))
			if holder != -1 and holder != ignore_uid:
				return game.index_of(r, c)
	return -1


## Whether a tree here would touch a building, or a building here a tree: something of the other kind on the ring
## of tiles around the footprint (diagonals too).
func _crowds_neighbour(item_id: String, row: int, col: int, fp: Vector2i, ignore_uid: int) -> bool:
	var kind: String = game.item_data(item_id).get("kind", "")
	if kind != "tree" and kind != "building":
		return false
	var other := "building" if kind == "tree" else "tree"
	var n := game.farm_size
	for r in range(row - 1, row + fp.y + 1):
		for c in range(col - 1, col + fp.x + 1):
			if r < 0 or c < 0 or r >= n or c >= n:
				continue
			if r >= row and r < row + fp.y and c >= col and c < col + fp.x:
				continue
			var uid := game.holder_at(game.index_of(r, c))
			if uid == -1 or uid == ignore_uid:
				continue
			if str(game.item_data(game.object_by_uid(uid).get("id", "")).get("kind", "")) == other:
				return true
	return false


## Can building `b` take one more `item_id` from `source` ({"uid"}, {"stored"}, {"buy"}: HousingSystem)?
func can_move_in(b: Dictionary, item_id: String, source := {}) -> Verdict:
	if source.get(game.WRECK, false):   # (the old Tractor stays where it fell till it is rebuilt)
		return Verdict.new(Why.CANT_STORE, tr("WRECK_STAYS"))
	var fit := game.homes.fit(b, item_id, source)
	if fit == HousingSystem.Fit.FITS:
		return yes()
	return Verdict.new(FIT_WHY[fit], game.homes.refusal(b, item_id, fit))


## Can `o` be put away in the Barn? Trees, animals and scenery can, once the Barn is repaired (full: the inbox).
func can_store(o: Dictionary) -> Verdict:
	if o.get(game.WRECK, false):
		return Verdict.new(Why.CANT_STORE, tr("WRECK_STAYS"))
	if not game.storage.storable_kind(o):
		return Verdict.new(Why.CANT_STORE, tr("THAT_CAN_T_GO_IN_THE"))
	if not game.storage.barn_repaired():
		return Verdict.new(Why.BARN_BROKEN, tr("FIX_THE_BARN_FIRST_TO_STORE"))
	return yes()   # (a full Barn sends it on to the inbox: store_object)


## Can frame `b` be finished now: is it a frame, and are all the materials it still needs in hand?
func can_finish(b: Dictionary) -> Verdict:
	if b.is_empty() or not game.under_construction(b):
		return Verdict.new(Why.NOT_A_FRAME, tr("ALREADY_BUILT"))
	var short := missing(game.land.construction_needs(b))
	if not short.is_empty():
		return Verdict.new(Why.MATERIALS, tr("MATERIALS_SHORT") % describe(short))
	return yes()


## Can arch `item_id` (bought, carried, or out of the Barn: `source` as HousingSystem has it) swap in for the
## piece of a run at (row, col)? The piece must be one a run of it meets (Linking.meets), the arch must fit
## there once the piece is gone, a purchase must be one the player can buy, and the piece must go to the Barn
## (a full Barn refuses: it never spills a swapped piece to the gift box). A piece taken out of the Barn makes
## its own room.
func can_swap_in(item_id: String, row: int, col: int, source := {}) -> Verdict:
	var shape := str(game.item_data(item_id).get("shape", ""))
	if not Linking.is_met(shape) or not game.in_farm(row, col):
		return Verdict.new(Why.NO_SWAP)
	var piece := game.object_at(game.index_of(row, col))
	if piece.is_empty() or int(piece.get("uid", -1)) == int(source.get("uid", -2)) \
			or not Linking.meets(game.links.group_of(str(piece["id"])), shape):
		return Verdict.new(Why.NO_SWAP)
	var spot := can_place(item_id, row, col, int(piece["uid"]))
	if not spot.ok():
		return spot
	if source.has("uid"):
		var lifted := can_move(game.object_by_uid(int(source["uid"])))
		if not lifted.ok():
			return lifted
	elif not source.has("stored"):
		var buy := can_buy(item_id)
		if not buy.ok():
			return buy
	var store := can_store(piece)
	if not store.ok():
		return store
	if not source.has("stored") and not game.storage.has_room():
		return Verdict.new(Why.FULL, tr("SWAP_BARN_FULL") % game.item_data(str(piece["id"]))["name"])
	return yes()


## Can `o` be turned? Only square things turn (so nothing changes size), and a building only if its data says so.
func can_rotate(o: Dictionary) -> Verdict:
	if not game.can_rotate(o):
		return Verdict.new(Why.NOT_TURNABLE, tr("BUILDINGS_AND_BIG_PIECES_CAN_T"))
	return yes()


## Can `o` be picked up and moved? Anything can, as in FarmVille (the Barn too), except a Garage while one of
## its vehicles is out at work: it drives from there and comes back there (a farm has one of each vehicle, so
## an id names it: see limit_of).
func can_move(o: Dictionary) -> Verdict:
	if o.is_empty():
		return Verdict.new(Why.UNKNOWN)
	for id: String in (o.get("inside", {}) as Dictionary):
		if game.vehicles.is_running(id):
			return Verdict.new(Why.AT_WORK, tr("WAIT_TILL_IT_FINISHES") % str(game.item_data(id).get("name", "")))
	return yes()


## What's still missing of `need` from the materials held: {material: count}, empty when all are there.
func missing(need: Dictionary) -> Dictionary:
	var out := {}
	for m in need:
		var short := int(need[m]) - int(game.parts.get(m, 0))
		if short > 0:
			out[m] = short
	return out


## Gems to buy what's missing of `need`.
func gems_for(need: Dictionary) -> int:
	var n := 0
	for m in missing(need):
		n += int(missing(need)[m])
	return n * Balance.i("buildings.material_gems")


## Buys what's missing of `need` with gems (FarmVille sold materials for Farm Cash). False, with a
## message, if there's nothing to buy or not enough gems.
func buy_missing(need: Dictionary) -> bool:
	var short := missing(need)
	if short.is_empty():
		return false
	if not game.spend_gems(gems_for(need)):
		game.message.emit(tr("NOT_ENOUGH_GEMS_FOR_MATERIALS"))
		return false
	for m in short:
		game.parts[m] = int(game.parts.get(m, 0)) + int(short[m])
	game.inventory_changed.emit()
	game.queue_save()
	return true


## Materials as words: "3 Bricks, 2 Nails".
static func describe(materials: Dictionary) -> String:
	var parts: Array[String] = []
	for m in materials:
		parts.append("%d %s" % [int(materials[m]), GameState.part_names.get(m, m)])
	return ", ".join(PackedStringArray(parts))
