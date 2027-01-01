class_name BuildTimers
extends GameSystem
## Build and upgrade times (owner, 4 Dec: "building time, upgrade time; refer other games"; the times are Township's
## factories' and Hay Day's buildings', docs/BUILD_TIMES.md):
## - a new building (an animal home, a crafting building), once its materials are in, or at once when it needs
##   none, stands as a frame for its build time and works only when it is done;
## - a bigger size or a crafting star is paid at once and comes after its upgrade time; the building works on
##   meanwhile at the size it has (owner: yes);
## - one build at a time, the farm's one builder (owner): a frame finished while another is under way waits its turn,
##   and no other size or star is started meanwhile;
## - gems finish one now, priced by the time left (Township's table); an ad takes builds.ad_share of the whole off,
##   builds.ads_per_build times a build at most, and ads.build_per_day a day (AdOffers).
## The time is the band of the building's unlock level (builds.bands: [up to level, seconds]); each size up or star
## counts one band on (owner: upgrades take time as Clash of Clans' do). Its state lives on the object:
## `construction` {until, total, ads} while it is built (`queued` while it waits for the builder), `upgrade`
## {until, total, ads, to} while it grows. Part of the game state: reached as `Game.builds`.

const KINDS := ["building", "crafting"]   # what takes time to build (vehicles and decorations do not)

## Off, everything builds at once (the rule tests: a test of the times turns it on; the game always has it on).
static var take_time := true


## Whether `o` is a thing that takes time to build.
func timed(o: Dictionary) -> bool:
	return KINDS.has(game.kind_of(o))


## Seconds to build `id`, `step` bands past its unlock level's (an upgrade's step: the size or star it grows to,
## less one).
func seconds_for(id: String, step := 0) -> int:
	var bands: Array = Balance.a("builds.bands")
	var unlock := int(game.item_data(id).get("unlock_level", 1))
	var at := bands.size() - 1
	for k in bands.size():
		if unlock <= int(bands[k][0]):
			at = k
			break
	return int(bands[mini(at + step, bands.size() - 1)][1])


## Whether the builder is at work: a building being built or a size or star on its way.
func busy() -> bool:
	for o in game.objects:
		if at_work(o):
			return true
	return false


## Why nothing else can be built now, in words: what the builder is on, and how long it still takes.
func busy_words() -> String:
	for o in game.objects:
		if at_work(o):
			return tr("BUILDER_BUSY") % [game.name_of(str(o["id"])), FarmGrid.format_duration(left(o))]
	return ""


## Whether the farm's one builder is on `o` (not an egg warming: it needs nobody, MergeSystem).
func at_work(o: Dictionary) -> bool:
	return (building(o) or upgrading(o)) and not game.merges.is_egg(o)


## Whether `o` is being built now (its time running; not one waiting for the builder).
func building(o: Dictionary) -> bool:
	return (o.get("construction", {}) as Dictionary).has("until")


func upgrading(o: Dictionary) -> bool:
	return o.has("upgrade")


## Whether `o` is waiting on its timer, built or grown (the sheet's line, the bubble's).
func timing(o: Dictionary) -> bool:
	return building(o) or upgrading(o) or waiting(o)


## Whether `o` has its materials in and waits for the builder to be free.
func waiting(o: Dictionary) -> bool:
	return bool((o.get("construction", {}) as Dictionary).get("queued", false))


## The timer `o` runs ({until, total, ads}), or {}.
func timer_of(o: Dictionary) -> Dictionary:
	if upgrading(o):
		return o["upgrade"]
	return o["construction"] if building(o) else {}


func left(o: Dictionary) -> int:
	var t := timer_of(o)
	return maxi(0, int(t.get("until", 0)) - game.now()) if not t.is_empty() else 0


## How far its timer has got, 0..1.
func share(o: Dictionary) -> float:
	var t := timer_of(o)
	if t.is_empty():
		return 0.0
	return clampf(1.0 - float(left(o)) / maxf(1.0, float(t["total"])), 0.0, 1.0)


## A frame's materials are all in (or it needed none): its build time starts, or it waits for the builder.
func start_build(o: Dictionary) -> void:
	var c: Dictionary = o.get("construction", {})
	o["construction"] = c
	if busy():
		c["queued"] = true
		game.message.emit(tr("BUILD_WAITS") % game.name_of(str(o["id"])))
		return
	c.erase("queued")
	var s := seconds_for(str(o["id"])) if take_time else 0
	c["until"] = game.now() + s
	c["total"] = s
	c["ads"] = 0
	if s <= 0:
		if not game.object_by_uid(int(o["uid"])).is_empty():   # (on the farm already: done now)
			finish_due()
		return
	game.message.emit(tr("BUILD_STARTED") % [game.name_of(str(o["id"])), FarmGrid.format_duration(s)])


## A size or a star paid for: it comes after its upgrade time (the building works on as it is). `to` is the level
## it grows to.
func start_upgrade(o: Dictionary, to: int) -> void:
	var s := seconds_for(str(o["id"]), to - 1) if take_time else 0
	o["upgrade"] = {"until": game.now() + s, "total": s, "ads": 0, "to": to}
	if s <= 0:
		finish_due()
		return
	game.message.emit(tr("UPGRADE_STARTED") % [game.name_of(str(o["id"])), FarmGrid.format_duration(s)])


## Ends every timer that has run out, and starts the next waiting frame when the builder is free (the game's
## half-minute check, a sheet opened, a catch-up after the farm was away). Returns the uids finished.
func finish_due() -> Array[int]:
	var done: Array[int] = []
	for o in game.objects.duplicate():
		if at_work(o) and left(o) <= 0:   # (an egg waits for its tap)
			_finish(o)
			done.append(int(o["uid"]))
	if not busy():
		for o in game.objects:
			if waiting(o):
				start_build(o)
				game.objects_updated(int(o["uid"]))
				break
	return done


func _finish(o: Dictionary) -> void:
	var uid := int(o["uid"])
	if upgrading(o):
		var to := int(o["upgrade"]["to"])
		o.erase("upgrade")
		if game.buildings.grows_by_size(o):   # (a home or the Barn grows a size; a crafting building a star)
			game.land.finish_upgrade(uid, to)
		else:
			game.crafting.finish_star(uid, to)
		return
	game.land.finish_frame(uid)


## Gems to finish `o` now: Township's price for the time left (builds.gems: [up to seconds, gems]), and one more
## each builds.gems_beyond seconds past its last row.
func gems_to_finish(o: Dictionary) -> int:
	return gems_for(left(o))


## Gems to finish anything with `s` seconds left (builds.gems; a breeding stall's young too).
func gems_for(s: int) -> int:
	if s <= 0:
		return 0
	var table: Array = Balance.a("builds.gems")
	for row: Array in table:
		if s <= int(row[0]):
			return int(row[1])
	var last: Array = table[table.size() - 1]
	return int(last[1]) + ceili(float(s - int(last[0])) / Balance.i("builds.gems_beyond"))


## Finishes `o`'s build or upgrade now for gems. Returns whether it did.
func finish_now(uid: int) -> bool:
	var o := game.object_by_uid(uid)
	if o.is_empty() or not (building(o) or upgrading(o)):
		return false
	if not game.spend_gems(gems_to_finish(o)):
		game.message.emit(tr("NOT_ENOUGH_GEMS"))
		return false
	timer_of(o)["until"] = game.now()
	finish_due()
	return true


## Whether an ad may take time off `o`'s build now (its own cap; the day's is AdOffers').
func ad_left(o: Dictionary) -> bool:
	var t := timer_of(o)
	return not t.is_empty() and int(t.get("ads", 0)) < Balance.i("builds.ads_per_build") and left(o) > 0


## A watched ad: builds.ad_share of the whole time off `o`'s build (AdOffers.give_build).
func cut_by_ad(uid: int) -> bool:
	var o := game.object_by_uid(uid)
	if o.is_empty() or not ad_left(o):
		return false
	var t := timer_of(o)
	t["until"] = int(t["until"]) - roundi(float(t["total"]) * Balance.f("builds.ad_share"))
	t["ads"] = int(t.get("ads", 0)) + 1
	finish_due()
	game.objects_updated(uid)
	return true


## The showcase: an animal home halfway through growing a size (working on meanwhile).
func showcase() -> void:
	for o in game.objects:
		if game.is_home(o) and not game.under_construction(o) and game.level_of(o) < game.max_level(str(o["id"])):
			var s := seconds_for(str(o["id"]), game.level_of(o))
			o["upgrade"] = {"until": game.now() + s / 2, "total": s, "ads": 1, "to": game.level_of(o) + 1}
			return


func shift_clock(seconds: int) -> void:
	for o in game.objects:
		var t := timer_of(o)
		if not t.is_empty():
			t["until"] = int(t["until"]) - seconds
