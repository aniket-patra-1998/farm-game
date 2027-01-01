class_name BreedingSystem
extends GameSystem
## Breeding (docs/BREEDING.md; owner, 5 Dec: "a cheap way to add variety"): one farm-wide system, each animal's
## breeding a line of it, all of it data (data/breeding.json; the coats from data/coats.json). A home of a line
## has stalls; a mother and a father in a stall give a young after a wait, every time. The young wears its
## mother's coat; its father's pattern and mark pass only by chance (stingy: owner, 5 Dec), more with Love Potions,
## twice as likely in a weather pattern's weather or a seasonal one's season. The young lives in the home, grows up
## after its first collection, and is new in its line's book or not. Breeder levels sell fathers of new patterns.
##
## A bred animal is an id of its own (BreedId: `sheep@dots@mint@plum`) made known to the catalog as its kind's
## animal with that coat (`know`); every bred id in a save is made known before the farm comes back.
## A home's stalls and its resting animals are its own fields (`stalls`, `resting`); the potions, breeder XP and
## books are this system's. Reached as `Game.breeding`.

const DATA := "res://data/breeding.json"
const SOURCE := "breeding"         # not-ui (the rewards table's row: data/rewards.json)
const COAT_WORD := "COAT_"         # not-ui (a colour's name: COAT_MINT)
const PATTERN_WORD := "PATTERN_"   # not-ui (a pattern's name: PATTERN_DOTS)
const PER_CENT := 100.0

var data := {}
var potions := 0          # Love Potions held (one kind for every line)
var xp := {}              # line -> breeder XP
var misses := {}          # line -> how many young since the last with something new in it (`luck`)
var book := {}            # line -> {book key: true}: every coat the player has bred (kept after selling)


func load_data() -> void:
	data = DataFile.read(DATA)


func reset() -> void:
	potions = 0
	xp = {}
	misses = {}
	book = {}


func save_to(d: Dictionary) -> void:
	var books := {}
	for line in book:
		books[line] = (book[line] as Dictionary).keys()
	d["breeding"] = {"potions": potions, "xp": xp.duplicate(), "misses": misses.duplicate(), "book": books}


func load_from(d: Dictionary) -> void:
	reset()
	var b: Variant = d.get("breeding", {})
	if typeof(b) == TYPE_DICTIONARY:
		var held: Variant = SaveCheck.whole(b.get("potions", 0))
		potions = maxi(0, int(held)) if held != null else 0
		xp = int_map(b.get("xp", {}))
		misses = int_map(b.get("misses", {}))
		var books: Variant = b.get("book", {})
		if typeof(books) == TYPE_DICTIONARY:
			for line in books:
				if typeof(books[line]) == TYPE_ARRAY and lines().has(str(line)):
					book[str(line)] = {}
					for key in books[line]:
						book[str(line)][str(key)] = true
	know_all(d)


## The device clock went back `seconds`: every stall's end and every rest move back with it.
func shift_clock(seconds: int) -> void:
	for o: Dictionary in game.objects:
		shift_thing(o, seconds)


func shift_thing(o: Dictionary, seconds: int) -> void:
	for s: Dictionary in o.get("stalls", []):
		if s.has("end"):
			s["end"] = int(s["end"]) - seconds
	var resting: Dictionary = o.get("resting", {})
	for id in resting:
		resting[id] = (resting[id] as Array).map(func(t: Variant) -> int: return int(t) - seconds)


## The showcase farm: in each line's first home (full, as the showcase's homes are), its plain father, who lives
## there without taking a space, at work in a stall with a mother; and potions to use.
func showcase() -> void:
	if lines().is_empty():
		return
	potions = 3
	for name: String in lines():
		var l := line(name)
		var father := str(l["father"])
		for o: Dictionary in game.objects:
			if not game.merges.is_a(str(o["id"]), str(l["home"])) or game.under_construction(o):
				continue
			o["inside"][father] = maxi(1, int(o["inside"].get(father, 0)))
			var mother := _first_mother(o, name)
			if mother != "":
				start(int(o["uid"]), 0, mother, father, 0)
			break


# ---------------------------------------------------------------- lines


## The lines in this release: their names in data/breeding.json ("sheep", "pig", "horse").
func lines() -> Array:
	if not Release.on("breeding"):
		return []
	return (data.get("lines", {}) as Dictionary).keys()


func line(name: String) -> Dictionary:
	return data.get("lines", {}).get(name, {})


## The line whose home is building `home_id` ("" for none).
func line_of_home(home_id: String) -> String:
	for name: String in lines():
		if game.merges.is_a(home_id, str(line(name)["home"])):
			return name
	return ""


## The line an animal belongs to as a mother, father or young ("" for none).
func line_of(id: String) -> String:
	var kind := BreedId.kind_of(id)
	for name: String in lines():
		var l := line(name)
		if kind in [str(l["mother"]), str(l["father"]), str(l["young"])]:
			return name
	return ""


func is_mother(name: String, id: String) -> bool:
	return BreedId.kind_of(id) == str(line(name).get("mother", "")) and not _is_young(id)


func is_father(name: String, id: String) -> bool:
	return BreedId.kind_of(id) == str(line(name).get("father", "")) and not _is_young(id)


func _is_young(id: String) -> bool:
	return bool(game.item_data(id).get("young", false))


## The coat an animal of line `name` wears: a bred one's own, a plain one's from its line ({} for one outside it).
func look(name: String, id: String) -> Dictionary:
	if BreedId.is_bred(id):
		return BreedId.look_of(id)
	var plain: Dictionary = line(name).get("plain", {}).get(id, {})
	if plain.is_empty():
		return {}
	var out := {"pattern": BreedId.PLAIN, "coat": str(plain.get("coat", "")), "mark": ""}
	out["second"] = str(plain.get("second", ""))
	return out


# ---------------------------------------------------------------- stalls


## How many stalls home `o` has: one from its first size and one more every `stall_every` sizes, at most
## `stalls_most`; none for a home of no line.
func stalls(o: Dictionary) -> int:
	var name := line_of_home(str(o["id"]))
	if name == "" or game.under_construction(o):
		return 0
	var size := game.merges.size_as(o, str(line(name)["home"]))
	return mini(1 + (size - 1) / maxi(int(data["stall_every"]), 1), int(data["stalls_most"]))


## Stall `k` of home `o`: {} when it is empty, else {"mother", "father", "end", "wait", "young", "potions"}.
func stall(o: Dictionary, k: int) -> Dictionary:
	var all: Array = o.get("stalls", [])
	return all[k] if k < all.size() and typeof(all[k]) == TYPE_DICTIONARY else {}


## Seconds until stall `k`'s young comes (0 when it has come or the stall is empty).
func left(o: Dictionary, k: int) -> int:
	var s := stall(o, k)
	return maxi(0, int(s["end"]) - game.now()) if s.has("end") else 0


func ready(o: Dictionary, k: int) -> bool:
	return stall(o, k).has("end") and left(o, k) == 0


## Whether a young has come in any stall of home `o` and waits to be taken in (the farm's ready sign, the page).
func born(o: Dictionary) -> bool:
	if not o.has("stalls"):
		return false
	for k in (o["stalls"] as Array).size():
		if ready(o, k):
			return true
	return false


## Seconds until one of home `o`'s animals `id` can go into a stall again (0 when one can now).
func back_in(o: Dictionary, id: String) -> int:
	if free_count(o, id) > 0:
		return 0
	var soonest := -1
	for t in (o.get("resting", {}) as Dictionary).get(id, []):
		if int(t) > game.now() and (soonest < 0 or int(t) < soonest):
			soonest = int(t)
	return maxi(0, soonest - game.now())


## The home's mothers (or fathers) that cannot go into a stall now (in one, or resting after one), as ids.
func resting_parents(o: Dictionary, fathers: bool) -> Array[String]:
	var name := line_of_home(str(o["id"]))
	var out: Array[String] = []
	for id: String in o.get("inside", {}):
		if (is_father(name, id) if fathers else is_mother(name, id)) and free_count(o, id) <= 0:
			out.append(id)
	return out


## Line `name`'s breeder XP as [into this level, this level's length] (the last level: [0, 0]).
func level_progress(name: String, more := 0) -> Array[int]:
	var have := int(xp.get(name, 0)) + more
	var levels: Array = data["levels"]
	for i in levels.size():
		if have < int(levels[i]):
			var from := int(levels[i - 1]) if i > 0 else 0
			return [have - from, int(levels[i]) - from]
	return [0, 0]


## How many animals of `id` in home `o` are in a stall or resting now.
func busy(o: Dictionary, id: String) -> int:
	var n := 0
	for t in (o.get("resting", {}) as Dictionary).get(id, []):
		if int(t) > game.now():
			n += 1
	return n


## How many animals of `id` in home `o` can go into a stall now.
func free_count(o: Dictionary, id: String) -> int:
	return maxi(0, int((o.get("inside", {}) as Dictionary).get(id, 0)) - busy(o, id))


## The mothers (or fathers) in home `o` that can go into a stall now, as ids.
func ready_parents(o: Dictionary, fathers: bool) -> Array[String]:
	var name := line_of_home(str(o["id"]))
	var out: Array[String] = []
	for id: String in o.get("inside", {}):
		if (is_father(name, id) if fathers else is_mother(name, id)) and free_count(o, id) > 0:
			out.append(id)
	return out


func _first_mother(o: Dictionary, name: String) -> String:
	for id: String in o.get("inside", {}):
		if is_mother(name, id) and free_count(o, id) > 0:
			return id
	return ""


## Why `mother` and `father` can't go into stall `k` of home `o` with `n` potions now ("" when they can).
func why_not(o: Dictionary, k: int, mother: String, father: String, n: int) -> String:
	var name := line_of_home(str(o["id"]))
	if name == "" or k < 0 or k >= stalls(o):
		return tr("BREED_NO_STALL")
	if not stall(o, k).is_empty():
		return tr("BREED_STALL_BUSY")
	if not is_mother(name, mother) or free_count(o, mother) <= 0:
		return tr("BREED_PICK_MOTHER")
	if not is_father(name, father) or free_count(o, father) <= 0:
		return tr("BREED_PICK_FATHER")
	if n < 0 or n > mini(potions, int(data["potion"]["most"])):
		return tr("BREED_NO_POTIONS")
	return ""


## Puts `mother` and `father` of home `uid` into stall `k`, with `n` Love Potions. The young is chosen now
## (stingy and fair: no retrying by waiting); both parents are busy until it comes, then rest. Returns whether it
## started.
func start(uid: int, k: int, mother: String, father: String, n: int) -> bool:
	var o := game.object_by_uid(uid)
	if o.is_empty() or why_not(o, k, mother, father, n) != "":
		return false
	var name := line_of_home(str(o["id"]))
	potions -= n
	var wait := int(int(data["wait"]) / pow(2.0, n))
	var young := _young(name, mother, father, n)
	var end := game.now() + wait
	var all: Array = o.get("stalls", [])
	while all.size() <= k:
		all.append({})
	all[k] = {"mother": mother, "father": father, "end": end, "wait": wait, "young": young, "potions": n}
	o["stalls"] = all
	var resting: Dictionary = o.get("resting", {})
	for pair in [[mother, "mother"], [father, "father"]]:
		var times: Array = resting.get(pair[0], [])
		times.append(end + int(data["rest"][pair[1]]))
		resting[pair[0]] = times
	o["resting"] = resting
	game.objects_updated(uid)
	game.save_game(true)   # (written at once: the young is chosen, and no quick quit may choose it again; 9 Dec)
	return true


## Takes stall `k`'s young out of home `uid`: into the home when it has room, else to the Barn (or the inbox).
## The young is counted in its line's book, earns breeder XP, and the stall is free. Returns the young's id ("" for
## a stall whose young has not come).
func collect(uid: int, k: int) -> String:
	var o := game.object_by_uid(uid)
	if o.is_empty() or not ready(o, k):
		return ""
	var s := stall(o, k)
	var young := str(s["young"])
	var name := line_of_home(str(o["id"]))
	know(young)
	if game.capacity(o) > game.inside_total(o):
		o["inside"][young] = int(o["inside"].get(young, 0)) + 1
	elif game.rewards.give(SOURCE, young) == "":
		game.message.emit(tr("BREED_NO_ROOM"))   # (nowhere to put it: it waits in its stall, never lost; 9 Dec)
		return ""
	(o["stalls"] as Array)[k] = {}
	_tidy_resting(o)
	var fresh := _add_to_book(name, BreedId.look_of(young))
	misses[name] = 0 if fresh else int(misses.get(name, 0)) + 1
	_add_xp(name, int(tier(str(BreedId.look_of(young)["pattern"])).get("xp", 0)))
	game.record("breed", name)   # (goals and analytics: a young born)
	game.objects_updated(uid)
	if fresh:
		game.message.emit(tr("BREED_NEW_IN_BOOK") % name_of(young))
	return young


## The stalls in use and the resting parents of `home` go on in `into` (GameSystem.join_homes): a young on its way is
## never lost, even where the new home has fewer stalls than the two had (it comes, and then the stall is gone).
func join_homes(into: Dictionary, home: Dictionary) -> void:
	var busy: Array = (into.get("stalls", []) as Array).filter(func(s: Dictionary) -> bool: return not s.is_empty())
	busy.append_array((home.get("stalls", []) as Array).filter(func(s: Dictionary) -> bool: return not s.is_empty()))
	if not busy.is_empty():
		into["stalls"] = busy
	var resting: Dictionary = into.get("resting", {})
	for id: String in home.get("resting", {}):
		resting[id] = (resting.get(id, []) as Array) + (home["resting"][id] as Array)
	if not resting.is_empty():
		into["resting"] = resting
	home.erase("stalls")
	home.erase("resting")


func _tidy_resting(o: Dictionary) -> void:
	var resting: Dictionary = o.get("resting", {})
	for id in resting.keys():
		resting[id] = (resting[id] as Array).filter(func(t: Variant) -> bool: return int(t) > game.now())
		if (resting[id] as Array).is_empty():
			resting.erase(id)


## Gems to bring stall `k`'s young now (the same price as finishing a build with that time left).
func gems_now(o: Dictionary, k: int) -> int:
	return game.builds.gems_for(left(o, k))


func finish_now(uid: int, k: int) -> bool:
	var o := game.object_by_uid(uid)
	var cost := gems_now(o, k)
	if o.is_empty() or cost <= 0 or not game.spend_gems(cost):
		return false
	o["stalls"][k]["end"] = game.now()
	game.objects_updated(uid)
	return true


## A watched ad: `hurry_ad` of stall `k`'s whole wait taken off (never past its end).
func hurry(uid: int, k: int) -> void:
	var o := game.object_by_uid(uid)
	var s := stall(o, k)
	if s.has("end"):
		s["end"] = maxi(game.now(), int(s["end"]) - int(float(s["wait"]) * float(data["hurry_ad"])))
		game.objects_updated(uid)


# ---------------------------------------------------------------- what the young can be


## A pattern's tier row (data/breeding.json tiers, by the coat library's tier).
func tier(pattern: String) -> Dictionary:
	return data["tiers"].get(str(CoatLook.pattern(pattern).get("tier", "plain")), data["tiers"]["plain"])


## The percent chance a father wearing `pattern` passes it to his young, with `n` potions now.
func pass_chance(pattern: String, n: int) -> int:
	if pattern == BreedId.PLAIN:
		return 0
	var chance := int(tier(pattern)["pass"]) + n * int(data["potion"]["adds"])
	var p := CoatLook.pattern(pattern)
	if str(p.get("weather", "")) == str(game.weather().get("state", "")) \
			or str(p.get("season", "")) == game.season().to_lower():
		chance *= int(data["boost"])
	return mini(chance, int(PER_CENT))


## The points line `name`'s luck adds to the chance of something new (data/breeding.json `luck`): it grows with each
## young that had nothing new in it, and fades as the book fills, so those who breed for years are left with the plain
## odds.
func luck(name: String) -> int:
	var rule: Dictionary = data["luck"]
	var dry := int(misses.get(name, 0)) - int(rule["after"]) + 1
	var grown := mini(maxi(dry, 0) * int(rule["step"]), int(rule["most"]))
	return int(grown * maxf(0.0, 1.0 - float(found(name)) / float(rule["gone_at"])))


## The pair for home `o` with the best chance of a young that is new to its book, of those ready: ["mother", "father"]
## ("" where none is ready). One already chosen (`mother`, `father`) stays, and the other is found for it.
func suggest(o: Dictionary, mother := "", father := "") -> Array[String]:
	var name := line_of_home(str(o["id"]))
	var mothers: Array[String] = ready_parents(o, false)
	var fathers: Array[String] = ready_parents(o, true)
	if mother != "":
		mothers = [mother]
	if father != "":
		fathers = [father]
	var best: Array[String] = [mothers[0] if not mothers.is_empty() else "", fathers[0] if not fathers.is_empty() else ""]
	var most := 0.0
	for m in mothers:
		for f in fathers:
			var fresh := new_chance(name, m, f)
			if fresh > most:
				most = fresh
				best = [m, f]
	return best


## The colour that colours `a` and `b` mix to in line `name`, "" when they do not (data/coats.json `mixes`).
func mix_of(name: String, a: String, b: String) -> String:
	for m: Array in mixes(name):
		if (a == m[0] and b == m[1]) or (a == m[1] and b == m[0]):
			return m[2]
	return ""


## The mixes of line `name`, [one colour, the other, what they make] each: those whose colours are all its own.
func mixes(name: String) -> Array:
	var own: Array = line(name)["colours"]
	return CoatLook.mixes().filter(func(m: Array) -> bool: return m.all(func(c: String) -> bool: return c in own))


## Whether the player has bred colour `coat` in line `name`, in any pattern (its mix is told in the book from then on).
func colour_found(name: String, coat: String) -> bool:
	return (book.get(name, {}) as Dictionary).keys().any(func(key: String) -> bool: return key.get_slice("/", 1) == coat)


## The percent chance that `mother` and `father` give a young new to line `name`'s book (the colour surprise aside).
func new_chance(name: String, mother: String, father: String) -> float:
	var out := 0.0
	for one: Dictionary in outcomes(name, mother, father, 0):
		out += float(one["chance"]) if not in_book(name, one["look"]) else 0.0
	return out


## What a pairing can give, the likeliest first: [{"look", "chance" (percent), "mix" (its coat is the parents' colours
## mixed)}]. The colour surprise is not listed (it is a surprise); a line with a second trait gives either parent's,
## half and half.
func outcomes(name: String, mother: String, father: String, n: int) -> Array:
	var m := look(name, mother)
	var f := look(name, father)
	var passes := pass_chance(str(f.get("pattern", BreedId.PLAIN)), n)
	var seconds := [str(m.get("second", ""))]
	if bool(line(name).get("second", false)) and str(f.get("second", "")) != seconds[0]:
		seconds.append(str(f.get("second", "")))
	var out: Array = []
	if passes > 0 and str(CoatLook.pattern(str(f["pattern"])).get("tier", "")) in (data["luck"]["tiers"] as Array) \
			and seconds.any(func(s: String) -> bool: return not in_book(name, {"pattern": f["pattern"],
				"coat": m.get("coat", ""), "mark": f.get("mark", ""), "second": s})):
		passes = mini(passes + luck(name), int(PER_CENT))
	var coat := str(m.get("coat", ""))
	var mixed := mix_of(name, coat, str(f.get("coat", "")))
	var mixes_in := float(data["mix"]) / PER_CENT if mixed != "" else 0.0
	for second: String in seconds:
		for c: String in ([coat, mixed] if mixed != "" else [coat]):
			var share := (mixes_in if c == mixed else 1.0 - mixes_in) / seconds.size()
			var plain := {"pattern": BreedId.PLAIN, "coat": c, "mark": "", "second": second}
			if passes > 0:
				var marked := {"pattern": f["pattern"], "coat": c, "mark": f.get("mark", ""), "second": second}
				out.append({"look": marked, "chance": passes * share, "mix": c == mixed})
			out.append({"look": plain, "chance": (PER_CENT - passes) * share, "mix": c == mixed})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["chance"]) > float(b["chance"]))
	return out


## The young a pairing gives, chosen now: its coat picked by `outcomes`' chances (RollSystem's one rule for a
## weighted pick), now and then (`surprise`, roll `breed_surprise`) a colour of the line neither parent has; a mother
## or a father to be, half and half.
func _young(name: String, mother: String, father: String, n: int) -> String:
	var l := line(name)
	var all := outcomes(name, mother, father, n)
	var chosen: Dictionary = (all[maxi(0, RollSystem.weighted_index(game.rng, all.map(func(o: Dictionary) -> float:
		return float(o["chance"]))))]["look"] as Dictionary).duplicate()
	var surprise := int(data["surprise"])
	if all.all(func(one: Dictionary) -> bool: return in_book(name, one["look"])):
		surprise += luck(name)   # (this pair has nothing new to give but a colour)
	if game.rolls.roll("breed_surprise", float(surprise) / PER_CENT):
		var others: Array = (l["colours"] as Array).filter(func(c: String) -> bool:
			return c != str(look(name, mother).get("coat", "")) and c != str(look(name, father).get("coat", "")))
		if not others.is_empty():
			chosen["coat"] = others[RollSystem.weighted_index(game.rng, others.map(func(_c: String) -> float: return 1.0))]
	var parents := [str(l["mother"]), str(l["father"])]
	return BreedId.make(str(l["young"]), chosen, parents[RollSystem.weighted_index(game.rng, [1.0, 1.0])])


# ---------------------------------------------------------------- bred animals made known


## Makes bred animal `id` known to the catalog and the game (named, with its sale value), once. Returns whether it
## is known (false for an id whose kind the catalog does not have).
func know(id: String) -> bool:
	if game.items.has(id):
		return true
	var name := line_of(id)
	if name == "":
		return false
	var mother := game.catalog.get_def(str(line(name)["mother"]))
	var sell := 0
	if mother is PlaceableDef:
		sell = int(round((mother as PlaceableDef).sell_value() * float(tier(str(BreedId.look_of(id)["pattern"]))["sell"])))
	var d := game.catalog.add_bred(id, name_of(id), {"sell_coins": sell, "line": name})
	if d == null:
		return false
	game.items[id] = d.data
	if BreedId.grown(id) != "":
		know(BreedId.grown(id))   # (it grows up after its first collection: BuildingSpecials)
	return true


## Every bred id the save holds (in homes, stalls, the Barn, the inbox, on the farm), made known before the farm
## comes back.
func know_all(d: Variant) -> void:
	match typeof(d):
		TYPE_DICTIONARY:
			for k in d:
				if typeof(k) == TYPE_STRING and BreedId.is_bred(k):
					know(k)
				know_all(d[k])
		TYPE_ARRAY:
			for v in d:
				know_all(v)
		TYPE_STRING:
			if BreedId.is_bred(d) and not (d as String).contains(" "):
				know(d)


## A bred animal's name: "Mint Sheep, Plum Dots" (the plain ones "Mint Sheep").
func name_of(id: String) -> String:
	var p := BreedId.parse(id)
	if p.is_empty():
		return game.name_of(id)
	var kind := str(game.item_data(str(p["kind"])).get("name", p["kind"]))
	var coat := tr(COAT_WORD + str(p["coat"]).to_upper())
	if str(p["pattern"]) == BreedId.PLAIN:
		return tr("BREED_NAME_PLAIN") % [coat, kind]
	return tr("BREED_NAME") % [coat, kind, tr(COAT_WORD + str(p["mark"]).to_upper()),
		tr(PATTERN_WORD + str(p["pattern"]).to_upper())]


# ---------------------------------------------------------------- the book and breeder levels


## A coat's place in its line's book: pattern, coat and mark (and second); a young and a grown one are the same.
static func book_key(l: Dictionary) -> String:
	var key := "%s/%s" % [l.get("pattern", BreedId.PLAIN), l.get("coat", "")]
	if str(l.get("pattern", BreedId.PLAIN)) != BreedId.PLAIN:
		key += "/" + str(l.get("mark", ""))
	if str(l.get("second", "")) != "":
		key += "/" + str(l["second"])
	return key


func in_book(name: String, l: Dictionary) -> bool:
	return (book.get(name, {}) as Dictionary).has(book_key(l))


func found(name: String) -> int:
	return (book.get(name, {}) as Dictionary).size()


## Counts coat `l` in line `name`'s book; a milestone reached gives its potions. Returns whether it was new.
func _add_to_book(name: String, l: Dictionary) -> bool:
	if in_book(name, l):
		return false
	if not book.has(name):
		book[name] = {}
	book[name][book_key(l)] = true
	for row: Array in data["book"]:
		if found(name) == int(row[0]):
			_give_potions(int(row[1]))
	return true


## Line `name`'s breeder level (1 at the start).
func level(name: String) -> int:
	var lv := 0
	for need in data["levels"]:
		if int(xp.get(name, 0)) >= int(need):
			lv += 1
	return maxi(lv, 1)


func _add_xp(name: String, n: int) -> void:
	var before := level(name)
	xp[name] = int(xp.get(name, 0)) + n
	for lv in range(before + 1, level(name) + 1):
		game.message.emit(tr("BREED_LEVEL_UP") % [tr(str(line(name)["words"]["line"])), lv])
		if lv % int(data["level_potion_every"]) == 0:
			_give_potions(1)


# ---------------------------------------------------------------- fathers for sale and potions


## The fathers line `name` sells now: [{"id", "coins"} or {"id", "gems"}]: one in each pattern its breeder level has
## reached, for coins; a weather pattern's for gems, and a seasonal one's in its season.
func father_offers(name: String) -> Array:
	var l := line(name)
	var out: Array = []
	var mother := game.catalog.get_def(str(l["mother"]))
	var base := (mother as PlaceableDef).coin_cost() if mother is PlaceableDef else 0
	for pattern: String in l["patterns"]:
		var from := int(l["patterns"][pattern])
		var p := CoatLook.pattern(pattern)
		var tier_name := str(p.get("tier", "common"))
		var row: Variant = l["fathers"].get(pattern, "")
		var coat := str(row[0]) if row is Array else str(l["colours"][0])
		var mark := str(row[1]) if row is Array else str(row)
		var id := BreedId.make(str(l["father"]), {"pattern": pattern, "coat": coat, "mark": mark,
			"second": str(look(name, str(l["father"])).get("second", ""))})
		if from > 0:
			if from <= level(name):
				out.append({"id": id, "coins": base * int(data["father_price"].get(tier_name, 3))})
		elif tier_name == "weather" or str(p.get("season", "")) == game.season().to_lower():
			out.append({"id": id, "gems": int(data["father_gems"])})
	return out


## Buys father `id` of line `name` (one of its offers) into its home with room, else the Barn. Returns whether it
## was bought.
func buy_father(name: String, id: String) -> bool:
	for offer: Dictionary in father_offers(name):
		if str(offer["id"]) != id:
			continue
		if offer.has("gems") and not game.spend_gems(int(offer["gems"])):
			return false
		if offer.has("coins") and not game.spend(int(offer["coins"])):
			return false
		know(id)
		for o: Dictionary in game.objects:
			if game.merges.is_a(str(o["id"]), str(line(name)["home"])) and not game.under_construction(o) \
					and game.capacity(o) > game.inside_total(o):
				o["inside"][id] = int(o["inside"].get(id, 0)) + 1
				game.objects_updated(int(o["uid"]))
				return true
		game.rewards.give(SOURCE, id)
		return true
	return false


func _give_potions(n: int) -> void:
	potions += n
	game.message.emit(tr("BREED_POTIONS_GOT") % n)


## Love Potions from a watched ad (AdOffers caps it a day) or another of their sources.
func add_potions(n: int) -> void:
	if n > 0:
		_give_potions(n)


## Buys `potion_gems` Love Potions with gems. Returns whether it did.
func buy_potions() -> bool:
	var row: Array = data["potion_gems"]
	if not game.spend_gems(int(row[1])):
		return false
	_give_potions(int(row[0]))
	return true


## The soonest young of any stall on the farm, in seconds (-1 for none waiting): the phone's notice.
func soonest() -> int:
	var best := -1
	for o: Dictionary in game.objects:
		for k in stalls(o):
			var s := left(o, k)
			if s > 0 and (best < 0 or s < best):
				best = s
	return best
