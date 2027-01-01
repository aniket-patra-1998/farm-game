class_name BuildingDef
extends PlaceableDef
## A building: what it holds, its sizes, its Market tab and how many one farm may have. Its sizes are
## records (data "sizes"), smallest first: size N (1-based) holds capacity(N), is called size_name(N), and
## reaching it from size N-1 takes size_cost(N) (materials, or a crafting building's coins and stars).


const SPECIALS := [
	"mystery_eggs",
	"calves",
	"foals",
	"lambs",
	"truffles",
	"nursery",
	"beehive",
	"saplings",
	"garage",
	"garden_shed"
]


func sizes() -> Array:
	return data.get("sizes", [])


func max_level() -> int:
	return sizes().size()


## How many looks the building has: one for each size, unless something else decides its look (the Barn's
## follows the VIP level).
func look_levels() -> int:
	return maxi(max_level(), 1)


## The look `obj` wears now, 1 up to look_levels().
func look_level(obj: Dictionary, _game: GameState) -> int:
	return clampi(int(obj.get("level", 1)), 1, look_levels())


## Whether it wears the VIP badge (the Barn).
func shows_vip() -> bool:
	return false


## Whether its growing is an occasion for the whole farm (the Barn, the farm's centre): its fireworks are a show.
func grand() -> bool:
	return false


## Whether it can stand broken, with a look for it (the starter Barn, until it is repaired).
func can_break() -> bool:
	return data.has("repair_parts")


## The record for a size (clamped into range), or {} for a building with no sizes.
func size(level: int) -> Dictionary:
	return sizes()[clampi(level, 1, max_level()) - 1] if max_level() > 0 else {}


func capacity(level: int) -> int:
	return int(size(level).get("capacity", 0))


## Capacities from smallest to biggest.
func capacities() -> Array[int]:
	var out: Array[int] = []
	for s: Dictionary in sizes():
		out.append(int(s["capacity"]))
	return out


func size_name(level: int) -> String:
	return str(size(level).get("name", name)) if level >= 1 and level <= max_level() else name


## Materials to grow from level - 1 to level ({} for the first size, or none needed).
func size_materials(level: int) -> Dictionary:
	if level < 2 or level > max_level():
		return {}
	return size(level).get("materials", {})


## What wear does to it (docs/WEAR.md): "home" (fewer coins a collect), "crafting" (slower crafts), "garage" (less
## rust kept off), "storage" (less room, and spoiling), or "" for a building that never wears (decor). Data
## "wear" may name it outright (false: never).
func wear_kind() -> String:
	var said: Variant = data.get("wear", null)
	if typeof(said) == TYPE_BOOL and not said:
		return ""
	if typeof(said) == TYPE_STRING:
		return str(said)
	match str(data.get("special", "")):
		"garage":
			return "garage"
		"finds_home":
			return "home"   # (the Gopher Garden and Dog House: their finders' homes)
	match str(data.get("tab", "")):
		"animal":
			return "home"
		"crafting":
			return "crafting"
		"storage":
			return "storage"
	return ""


## Its Market section: animal, storage, crafting or decor (required in the catalog; an error when missing).
func tab() -> String:
	if not data.has("tab"):
		push_error("%s has no Market section (tab)" % data.get("id", "?"))   # not-ui
	return str(data.get("tab", ""))


## How many one farm may have.
func limit() -> int:
	return int(data.get("limit", Balance.i("buildings.default_limit")))


## Buildings that share a limit (all crafting buildings), and how many of them one farm may have.
func limit_group() -> String:
	return str(data.get("limit_group", ""))


func group_limit() -> int:
	return int(data.get("group_limit", 0))


## Whether the building counts as one upgrade when it is fully grown, and as a share of one on the way (data
## "one_when_full": the animal homes, whose sizes are FarmVille's finer steps to the same room). Every other
## building counts each size it has grown.
func one_when_full() -> bool:
	return bool(data.get("one_when_full", false))


## How far a building at `level` has grown, as the rules that count upgrades see it (the price climb, wear):
## each size past the first is one, unless it is `one_when_full`: then 0 when new up to 1 at its biggest, so
## more steps to the same room cost and wear no more in all.
func grown(level: int) -> float:
	if not merge_of().is_empty():
		return 1.0   # (it stands and wears as one full home)
	var steps := maxi(0, level - 1)
	if one_when_full() and max_level() > 1:
		return float(steps) / float(max_level() - 1)
	return float(steps)


## How many grown buildings it counts as where upgrades are counted for prices (LandSystem.price_climb): a merged
## home as every full home that went into it, so merging makes nothing cheaper.
func counts_grown(level: int) -> float:
	return grown(level) if merge_of().is_empty() else float(merge_of().size())


## The homes it is made from by merging, and the size each has to be ({} for any other: MergeSystem).
func merge_of() -> Dictionary:
	return data.get("merge_of", {})


## What its animals' coins are multiplied by at a collect.
func pay() -> float:
	return float(data.get("pay", 1.0))


## How many rounds of produce wait in it until it is collected.
func rounds() -> int:
	return maxi(1, int(data.get("rounds", 1)))


## How many of its animals one unit of feed feeds.
func animals_per_feed() -> int:
	var own := int(data.get("animals_per_feed", 0))
	return own if own > 0 else Balance.i("feeds.animals_per_feed")


## A home that grows by itself with what has been found (the Gopher Garden), not by materials.
func grows_with_finds() -> bool:
	return str(data.get("home_of", "")) != ""


## Which of the four types of building it is ("decor", "crafting", "harvesting", "storing"; "" when not said):
## each type has its rules (CLAUDE.md).
func type() -> String:
	return str(data.get("type", ""))


func holds() -> Array:
	return data.get("holds", [])


func one_each() -> Array:
	return data.get("one_each", [])


## Stores anything already on the farm, instead of housing one kind (the Barn).
func stores_anything() -> bool:
	return false


## Whether loose things on the farm move into it by hand (Fill, "Add N"): not a beehive, whose bees join from
## flower harvests.
func fills_by_hand() -> bool:
	return str(data.get("special", "")) != "beehive"


## Babies moved in here grow up (the Nursery Barn).
func grows_young() -> bool:
	return str(data.get("special", "")) == "nursery"


## Whether item item_kind/item_id can move in. A bred animal moves in where its kind does (a bred lamb where the
## sheep or ram it grows into does: BreedId.home_kind_of), and takes a space even where its kind lives free.
func accepts(item_id: String, item_kind: String) -> bool:
	if BreedId.is_bred(item_id):
		var kind := BreedId.home_kind_of(item_id)
		return holds().has(kind) or one_each().has(kind)
	if holds().has(item_id) or one_each().has(item_id):
		return true
	return str(data.get("holds_kind", "")) != "" and str(data["holds_kind"]) == item_kind


func can_rotate() -> bool:
	return false


## Whether its sizes are bought with coins and recipe stars (a crafting building) rather than materials.
func grows_by_stars() -> bool:
	return false


func validate(catalog) -> Array[String]:
	var out := super.validate(catalog)
	if max_level() == 0:
		out.append(_err("needs at least one size"))
	for k in range(2, max_level() + 1):
		if capacity(k) <= capacity(k - 1):
			out.append(_err("each size must hold more than the last"))
		if size_materials(k).is_empty() and not grows_by_stars() and not grows_with_finds():
			out.append(_err("size %d says nothing about the materials to reach it" % k))
	if size(1).has("materials"):
		out.append(_err("the first size can't cost materials (build_materials pays for a frame)"))
	if limit() < 1:
		out.append(_err("limit must be at least 1"))
	if limit_group() != "" and group_limit() < 1:
		out.append(_err("limit_group %s needs a group_limit of at least 1" % limit_group()))
	for home: String in merge_of():
		var from := catalog.get_def(home) as BuildingDef
		if from == null or int(merge_of()[home]) != from.max_level():
			out.append(_err("merge_of %s should name a home and its last size" % home))
	for ref in holds() + one_each():
		if catalog.get_def(str(ref)) == null:
			out.append(_err("holds unknown item %s" % ref))
	for m in data.get("build_materials", {}):
		if not catalog.material_ids().has(m):
			out.append(_err("build_materials uses unknown material %s" % m))
	for k in range(2, max_level() + 1):
		for m in size_materials(k):
			if not catalog.material_ids().has(m):
				out.append(_err("size %d uses unknown material %s" % [k, m]))
	for m in data.get("uses_materials", []):
		if not catalog.material_ids().has(m):
			out.append(_err("uses unknown material %s" % m))
	var grows: Dictionary = data.get("grows_into", {})
	for baby in grows:
		if catalog.get_def(str(baby)) == null or catalog.get_def(str(grows[baby])) == null:
			out.append(_err("grows_into has an unknown animal (%s -> %s)" % [baby, grows[baby]]))
	return out


## A building's stages are its sizes: 1, 2, 3...
func art_stages(_lifecycle: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for n in range(1, max_level() + 1):
		out.append(str(n))
	return out
