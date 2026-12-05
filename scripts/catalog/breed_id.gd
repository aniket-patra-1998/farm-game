class_name BreedId
extends RefCounted
## A bred animal's id (docs/BREEDING.md): its kind and its coat, `<kind>@<pattern>@<coat>[@<mark>][@<second>]`,
## for example `sheep@dots@mint@plum`, a mint sheep with plum dots. A young one's kind says what it grows into:
## `lamb>ram@dots@mint@plum`. A plain coat has no mark (`sheep@plain@pink`); a family with no second trait has no
## second. The catalog knows a bred animal as its kind's animal with that coat (Catalog.add_bred); homes, the Barn,
## saves and the market keep working on ids.

const SEP := "@"
const GROWS := ">"
const PLAIN := "plain"


static func is_bred(id: String) -> bool:
	return id.contains(SEP)


## The parts of a bred id: kind (the catalog animal it is drawn and paid as), adult (what a young one grows into;
## "" for an adult), pattern, coat, mark, second. {} for an id that is not bred.
static func parse(id: String) -> Dictionary:
	if not is_bred(id):
		return {}
	var p := id.split(SEP)
	var kind := p[0]
	var adult := ""
	if kind.contains(GROWS):
		adult = kind.get_slice(GROWS, 1)
		kind = kind.get_slice(GROWS, 0)
	return {"kind": kind, "adult": adult, "pattern": p[1] if p.size() > 1 else PLAIN,
		"coat": p[2] if p.size() > 2 else "", "mark": p[3] if p.size() > 3 else "",
		"second": p[4] if p.size() > 4 else ""}


## The id of a `kind` animal (a young one growing into `adult`) wearing `look` ({"pattern", "coat", "mark",
## "second"}).
static func make(kind: String, look: Dictionary, adult := "") -> String:
	var pattern := str(look.get("pattern", PLAIN))
	var out: Array[String] = [kind + (GROWS + adult if adult != "" else ""), pattern, str(look.get("coat", ""))]
	var second := str(look.get("second", ""))
	if pattern != PLAIN or second != "":
		out.append(str(look.get("mark", "")) if pattern != PLAIN else "")
	if second != "":
		out.append(second)
	return SEP.join(out)


## The catalog animal a bred id is drawn and paid as (its kind); any other id is itself.
static func kind_of(id: String) -> String:
	return str(parse(id)["kind"]) if is_bred(id) else id


## The kind a bred animal counts as where it lives: a young one as what it grows into (a bred lamb lives in the
## pen, as a sheep or ram does); any other id is itself.
static func home_kind_of(id: String) -> String:
	if not is_bred(id):
		return id
	var p := parse(id)
	return str(p["adult"]) if str(p["adult"]) != "" else str(p["kind"])


## The coat a bred id wears ({"pattern", "coat", "mark", "second"}), or {} for one that is not bred.
static func look_of(id: String) -> Dictionary:
	var p := parse(id)
	if p.is_empty():
		return {}
	return {"pattern": p["pattern"], "coat": p["coat"], "mark": p["mark"], "second": p["second"]}


## The id the same coat has once a young `id` has grown up ("" for one that is not a bred young).
static func grown(id: String) -> String:
	var p := parse(id)
	if p.is_empty() or str(p["adult"]) == "":
		return ""
	return make(str(p["adult"]), look_of(id))
