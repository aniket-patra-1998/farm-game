class_name SocialSystem
extends GameSystem
## Neighbours, single-player (FarmVille's core loop; our own touch: an inbox where FarmVille had the feed).
## Reached as `Game.social`, behind Balance `social.enabled`.
##
## The inbox holds what neighbours send: gifts, requests for help, shares, and answers to your own posts.
## Free things are claimed with a tap (a share mints you a copy; the sharer keeps theirs); helping a request or
## a shared seedling pays a reward and counts against the day's helps. `help_all` does every one of them.
## The outbox holds your own posts: a frame or an empty tank asks for materials or fuel, a young one is shared
## for neighbours to water, a gift goes out free once a day per neighbour. Neighbours answer after a while.
##
## Who the neighbours are and how they behave is a `NeighbourTransport` (single-player: SimulatedNeighbours),
## so real friends can replace them without touching the rules here. Time is caught up in `settle`, never per
## frame: when the inbox opens (HudInbox) and every few minutes for the count on the Neighbours button. Saves
## the inbox, the outbox and the day's limits; nothing else.

const SAVED_INBOX := "social_inbox"
const SAVED_OUTBOX := "social_outbox"

var inbox: Array[Dictionary] = []
var outbox: Array[Dictionary] = []
var next_id := 1
var gift_day := 0                # the day `gifts_today` counts for
var gifts_today := {}            # neighbour index -> gifts sent them on that day
var help_day := 0                # the day `helps_today` counts for
var helps_today := 0
var last_settled := 0            # unix seconds the neighbours were last caught up to
var mail_day := 0                # the day `mail_today` counts for
var mail_today := 0              # neighbours' things arrived today (owner, 19 Nov: 60 waiting on a new farm)
var transport: NeighbourTransport


func _init(owner: GameState) -> void:
	super(owner)
	transport = SimulatedNeighbours.new()


func reset() -> void:
	inbox = []
	outbox = []
	next_id = 1
	gift_day = 0
	gifts_today = {}
	help_day = 0
	helps_today = 0
	last_settled = game.now()
	mail_day = 0
	mail_today = 0


func save_to(data: Dictionary) -> void:
	data[SAVED_INBOX] = inbox
	data[SAVED_OUTBOX] = outbox
	data["social_next_id"] = next_id
	data["social_gift_day"] = gift_day
	data["social_gifts_today"] = gifts_today
	data["social_help_day"] = help_day
	data["social_helps_today"] = helps_today
	data["social_last_settled"] = last_settled
	data["social_mail_day"] = mail_day
	data["social_mail_today"] = mail_today


func load_from(data: Dictionary) -> void:
	inbox = _mended(data.get(SAVED_INBOX, []))
	outbox = _mended(data.get(SAVED_OUTBOX, []))
	next_id = maxi(int(data.get("social_next_id", 1)), _highest_id() + 1)
	gift_day = int(data.get("social_gift_day", 0))
	gifts_today = GameSystem.int_map(data.get("social_gifts_today", {}))
	help_day = int(data.get("social_help_day", 0))
	helps_today = int(data.get("social_helps_today", 0))
	last_settled = int(data.get("social_last_settled", game.now()))   # never moved back: see `settle`
	mail_day = int(data.get("social_mail_day", 0))
	mail_today = int(data.get("social_mail_today", 0))


## A clock set back: neighbours' answers still on their way keep their wait, and a post its age. (`last_settled`
## stays: it only ever moves forward, so a clock set back never brings the neighbours' day round again.)
func shift_clock(seconds: int) -> void:
	gift_day = game.day_moved_back(gift_day, seconds)
	mail_day = game.day_moved_back(mail_day, seconds)
	help_day = game.day_moved_back(help_day, seconds)
	for post: Dictionary in outbox:
		post["t"] = int(post.get("t", 0)) - seconds
		for a: Dictionary in post.get("answers", []):
			a["due"] = int(a.get("due", 0)) - seconds


func enabled() -> bool:
	return Balance.i("social.enabled") == 1


## The neighbours' names, by index.
func roster() -> Array[String]:
	return transport.roster()


## How neighbour `name` looks (their portrait).
func look_of(name: String) -> Dictionary:
	return transport.look_of(name)


## How many of today's helps are left (the count restarts each day).
func helps_left() -> int:
	return Balance.i("social.helps_per_day") - (0 if game.day_turned(help_day) else helps_today)


## Items waiting that a tap would claim for free.
func free_count() -> int:
	return inbox.filter(InboxItem.is_free).size()


# ---------------------------------------------------------------- the inbox

## Claims one inbox item: free things are given, a request or shared seedling is helped for its reward.
## Returns whether it was claimed (a help is refused when none are left today).
## `to_place`: a thing from the farm goes straight into the hand (Place), so a full Barn does not stop it: it is
## held in the Barn's hand slot, one past its space, and goes back to the inbox if the hand is emptied (Placement).
func claim(item_id: int, to_place := false) -> bool:
	var at := _index_of(inbox, item_id)
	if at < 0 or (not enabled() and int(inbox[at].get("from", 0)) != InboxItem.FARM):
		return false
	var item := inbox[at]
	var hand := 1 if to_place else 0
	if str(item["give"].get("what", "")) == InboxItem.ITEM \
			and not game.storage.has_room(int(item["give"].get("n", 1)) - hand):
		game.message.emit(tr("INBOX_NO_ROOM"))   # (a thing to place waits until the Barn has room)
		return false
	if InboxItem.is_help(item):
		if helps_left() <= 0:
			game.message.emit(tr("SOCIAL_NO_HELPS_LEFT"))
			return false
		_count_help()
		game.add_coins(Balance.i("social.help_coins"), true)
		game.add_xp(Balance.i("social.help_xp"))
		game.record("help", str(item.get("from", "")))
		game.tell({"title": tr("SOCIAL_HELPED") % Balance.i("social.help_coins"), "merge": "help",
			"gains": {"coins": Balance.i("social.help_coins"), "xp": Balance.i("social.help_xp")}})
	else:
		var got := grant(item["give"], to_place)
		if got != "":
			game.message.emit(tr("SOCIAL_CLAIMED") % got)
		game.record("claim", str(item["give"].get("id", "")))   # (taken from the mailbox: the guided start's step)
	inbox.remove_at(at)
	_changed()
	return true


## Puts something the farm itself sends into the inbox (the one place gifts wait: FarmVille's Gift Box), free to
## claim, never lost to the inbox's limit. Returns its id.
func deliver(give: Dictionary) -> int:
	var item := InboxItem.make(0, InboxItem.GIFT, InboxItem.FARM, game.now(), give)
	_add_to_inbox(item)
	_changed()
	return int(item["id"])


## The words for a `give` before it is claimed ("2 Bricks", "a Cow").
func words(give: Dictionary) -> String:
	var n := int(give.get("n", 1))
	var id := str(give.get("id", ""))
	match str(give.get("what", "")):
		InboxItem.PART:
			return "%d %s" % [n, GameState.part_names.get(id, id)]
		InboxItem.SUPPLY:
			return "%d %s" % [n, game.nurture.supply_name(id)]
		InboxItem.COINS:
			return tr("SOCIAL_COINS") % n
		InboxItem.FUEL:
			return tr("SOCIAL_FUEL") % n
		InboxItem.YOUNG, InboxItem.ITEM:
			return "%d %s" % [n, game.name_of(id)] if n > 1 else game.name_of(id)
		InboxItem.WATER:
			return tr("SOCIAL_WATERED")
	return ""


## Who sent `item`, in words: a neighbour's name, or your farm.
func sender(item: Dictionary) -> String:
	var from := int(item.get("from", 0))
	if from == InboxItem.FARM:
		return tr("INBOX_FROM_FARM")
	var names := roster()
	return names[from] if from >= 0 and from < names.size() else ""


## One tap: claims every free item, then helps every request and seedling the day allows, oldest first.
## Returns {"claimed", "helped", "left": helps still waiting that the day's limit held back}.
func help_all() -> Dictionary:
	var tally := {"claimed": 0, "helped": 0, "left": 0, "no_room": 0}
	game.hold_updates()
	for item in inbox.duplicate():   # (the farm's own things are claimed with the neighbours switched off too)
		if not InboxItem.is_free(item) or (not enabled() and int(item.get("from", 0)) != InboxItem.FARM):
			continue
		if claim(int(item["id"])):
			tally["claimed"] += 1
		elif str(item["give"].get("what", "")) == InboxItem.ITEM:
			tally["no_room"] += 1   # (waits for room in the Barn: claim said why)
	for item in inbox.duplicate():
		if not enabled() or not InboxItem.is_help(item):
			continue
		if helps_left() <= 0:
			tally["left"] += 1
		elif claim(int(item["id"])):
			tally["helped"] += 1
	game.release_updates()
	game.message.emit(help_all_words(tally))
	return tally


## What Accept all says it did, and why anything is still waiting (the Barn full, no helps left today).
func help_all_words(tally: Dictionary) -> String:
	var said := tr("SOCIAL_HELP_ALL") % [int(tally["claimed"]), int(tally["helped"])]
	if int(tally["no_room"]) > 0:
		said += ". " + tr("SOCIAL_HELP_ALL_NO_ROOM") % int(tally["no_room"])
	if int(tally["left"]) > 0:
		said += (" " if said.ends_with(".") else ". ") + tr("SOCIAL_HELP_ALL_NO_HELPS") % int(tally["left"])
	return said


# ---------------------------------------------------------------- your own posts

## Has this neighbour had a gift from you today?
func gifted_today(neighbour: int) -> bool:
	var limit := Balance.i("social.gifts_per_neighbour_per_day")
	return not game.day_turned(gift_day) and int(gifts_today.get(str(neighbour), 0)) >= limit


## Sends a neighbour a free gift (once a day each). `give` is one of the data's gifts.
func send_gift(neighbour: int, give: Dictionary) -> bool:
	var g := InboxItem.clean_give(give)
	if not enabled() or g.is_empty() or neighbour < 0 or neighbour >= roster().size():
		return false
	if gifted_today(neighbour):
		game.message.emit(tr("SOCIAL_NO_GIFTS_LEFT"))
		return false
	if not _room_to_post():
		return false
	if game.day_turned(gift_day):
		gift_day = game.day_number()
		gifts_today = {}
	gifts_today[str(neighbour)] = int(gifts_today.get(str(neighbour), 0)) + 1
	_post(InboxItem.GIFT, g, {"need": 1, "to": neighbour})
	game.record("gift", str(g.get("id", "")))
	return true


## Asks neighbours for `give` (n of a part, or fuel), once per thing per `ref` (a frame's uid, or 0).
func post_request(give: Dictionary, ref := 0) -> bool:
	var g := InboxItem.clean_give(give)
	if not enabled() or g.is_empty() or has_open(InboxItem.REQUEST, g["id"], ref) or not _room_to_post():
		return false
	_post(InboxItem.REQUEST, g, {"ref": ref, "need": g["n"]})
	game.message.emit(tr("SOCIAL_ASKED"))
	return true


## A frame asks for the materials it still lacks (up to `frame_ask_most` of each). Returns how many asks went out.
func post_frame_request(uid: int) -> int:
	var sent := 0
	var needs := game.land.construction_needs(game.object_by_uid(uid))
	for m: String in needs:
		var n := mini(int(needs[m]), Balance.i("social.frame_ask_most"))
		if post_request({"what": InboxItem.PART, "id": m, "n": n}, uid):
			sent += 1
	return sent


## An empty tank asks one neighbour for fuel; they send `fuel_per_answer`. (Only once a vehicle has been bought.)
func post_fuel_request() -> bool:
	if not game.vehicles.fuel_unlocked:
		return false
	return post_request({"what": InboxItem.FUEL, "id": "", "n": 1})


## Shares a young one on the farm: neighbours water it (each feeding it once) and it is still yours alone.
func post_seedling_share(uid: int) -> bool:
	var o := game.object_by_uid(uid)
	if not enabled() or not game.nurture.is_young(o) or not _room_to_post():
		return false
	if has_open(InboxItem.SHARE, str(o["id"]), uid):
		return false
	_post(InboxItem.SHARE, {"what": InboxItem.YOUNG, "id": str(o["id"]), "n": 1}, {"collab": true, "ref": uid})
	game.record("share", str(o["id"]))
	game.message.emit(tr("SOCIAL_SHARED"))
	return true


## Shares a find to be taken as a copy (coins to say thanks come back); you keep your own.
func post_share(give: Dictionary) -> bool:
	var g := InboxItem.clean_give(give)
	if not enabled() or g.is_empty() or not _room_to_post():
		return false
	_post(InboxItem.SHARE, g, {"collab": false})
	game.record("share", str(g.get("id", "")))
	game.message.emit(tr("SOCIAL_SHARED"))
	return true


## Is a post of this kind for this thing (and frame) still open?
func has_open(kind: String, thing: String, ref := 0) -> bool:
	for p in outbox:
		if p["kind"] == kind and str(p["give"]["id"]) == thing and int(p["ref"]) == ref:
			return true
	return false


# ---------------------------------------------------------------- time

## Catches the neighbours up to now: delivers answers that have come due and the mail that arrived while
## nobody looked (for at most `catchup_hours`). Returns a note about it, or "".
func settle() -> String:
	if not enabled():
		return ""
	var now := game.now()
	var answered := _deliver_answers(now)
	# Mail is seeded by time, so the clock going back and forward again must not deliver a stretch twice:
	# `last_settled` only ever moves forward.
	var from := maxi(last_settled, now - Balance.i("social.catchup_hours") * 3600)
	var arrived := 0
	if game.day_turned(mail_day):
		mail_day = game.day_number()
		mail_today = 0
	if now > from:
		for item in transport.incoming(from, now):
			if inbox.size() >= Balance.i("social.inbox_limit") or mail_today >= Balance.i("social.mail_per_day"):
				break
			if _usable(item):
				_add_to_inbox(item)
				arrived += 1
				mail_today += 1
	last_settled = maxi(last_settled, now)
	if answered + arrived > 0:
		_changed()
		return tr("SOCIAL_AWAY") % [arrived, answered]
	return ""


## Moves answers that have come due from the outbox into the inbox; lapsed posts go. Returns how many arrived.
func _deliver_answers(now: int) -> int:
	var arrived := 0
	var lapse := Balance.i("social.post_hours") * 3600
	for post in outbox.duplicate():
		for a: Dictionary in (post["answers"] as Array).duplicate():
			if int(a["due"]) > now or inbox.size() >= Balance.i("social.inbox_limit"):
				continue
			(post["answers"] as Array).erase(a)
			if _usable({"give": a["give"]}):
				_add_to_inbox(InboxItem.make(0, InboxItem.ANSWER, int(a["by"]), int(a["due"]), a["give"]))
				arrived += 1
		var waiting := (post["answers"] as Array).any(func(a: Dictionary) -> bool: return int(a["due"]) <= now)
		if (post["answers"] as Array).is_empty() or (now - int(post["t"]) > lapse and not waiting):
			outbox.erase(post)   # (answers that came due but found the inbox full are kept until there is room)
	return arrived


## Fuel is only useful once there is a tank, and a watering only while the young one is still growing.
func _usable(item: Dictionary) -> bool:
	var give: Dictionary = item.get("give", {})
	if give.has("id") and not Release.has(str(give["id"])):
		return false   # (not in this release: docs/V1.md)
	match str(give.get("what", "")):
		InboxItem.FUEL:
			return game.vehicles.fuel_unlocked and Release.on("vehicles")
		InboxItem.YOUNG:
			return Release.on("mystery_young")
		InboxItem.WATER:
			var o := game.object_by_uid(int(give.get("uid", 0)))
			return game.nurture.is_young(o) and game.nurture.fed(o) < game.nurture.needs(o)
	return true


# ---------------------------------------------------------------- giving what was claimed

## Hands over a `give` to the farm. Returns the words for it ("2 Bricks").
func grant(give: Dictionary, to_place := false) -> String:
	var n := int(give.get("n", 1))
	var id := str(give.get("id", ""))
	match str(give.get("what", "")):
		InboxItem.PART:
			game.daily.add_part(id, n)
			return "%d %s" % [n, GameState.part_names.get(id, id)]
		InboxItem.SUPPLY:
			game.nurture.add_supply(id, n)
			return "%d %s" % [n, game.nurture.supply_name(id)]
		InboxItem.COINS:
			game.add_coins(n, false)
			return tr("SOCIAL_COINS") % n
		InboxItem.FUEL:
			game.vehicles.add_fuel(n)
			return tr("SOCIAL_FUEL") % n
		InboxItem.YOUNG:
			for i in n:
				game.nurture.give_young(id)
			return "%d %s" % [n, game.item_data(id)["name"]]
		InboxItem.WATER:
			return tr("SOCIAL_WATERED") if game.nurture.help_young(int(give.get("uid", 0))) else ""
		InboxItem.ITEM:
			for i in n:   # (to the Barn: placed from there, Placement; the last one into the hand when placing)
				game.storage.receive(id, give.get("keep", {}), to_place and i == n - 1)
			return words(give)
	return ""


# ---------------------------------------------------------------- inside

func _post(kind: String, give: Dictionary, extra: Dictionary) -> void:
	var post := InboxItem.make(next_id, kind, InboxItem.ME, game.now(), give, extra)
	next_id += 1
	post["answers"] = transport.answers_for(post, game.now())
	outbox.append(post)
	game.queue_save()


func _room_to_post() -> bool:
	return outbox.size() < Balance.i("social.outbox_limit")


func _add_to_inbox(item: Dictionary) -> void:
	item["id"] = next_id
	next_id += 1
	inbox.append(item)


func _count_help() -> void:
	if game.day_turned(help_day):
		help_day = game.day_number()
		helps_today = 0
	helps_today += 1


func _changed() -> void:
	game.inbox_changed.emit()
	game.queue_save()


func _index_of(items: Array[Dictionary], item_id: int) -> int:
	for i in items.size():
		if int(items[i]["id"]) == item_id:
			return i
	return -1


func _highest_id() -> int:
	var top := 0
	for item in inbox + outbox:
		top = maxi(top, int(item["id"]))
	return top


func _mended(saved: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if saved is Array:
		for raw: Variant in saved:
			var item := InboxItem.clean(raw)
			if not item.is_empty():
				out.append(item)
	return out
