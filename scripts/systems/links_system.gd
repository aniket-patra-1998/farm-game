class_name LinksSystem
extends GameSystem
## What each fence, hedge, wall or path piece is joined to. Nothing here is saved: how a piece joins is worked
## out from where its neighbours stand (data/linking.json says what joins what), so it can never disagree with
## the farm, old saves join up on load, and nothing needs migrating. Views ask `mask`; LinkShape turns a mask
## into the piece's shape.

## The four sides as (row, col) steps, in LinkShape's bit order: north, east, south, west.
const SIDES: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1)]


## The joining group of an item ("" when it doesn't join).
func group_of(item_id: String) -> String:
	return Linking.group_of_shape(str(game.item_data(item_id).get("shape", "")))


## Whether a change to `o` may join or part fences: it is a piece of one, what one reaches up to (an arch), or gone.
func concerns(o: Dictionary) -> bool:
	var id := str(o.get("id", ""))
	return o.is_empty() or group_of(id) != "" or Linking.is_met(str(game.item_data(id).get("shape", "")))


## Which sides of tile (row, col) hold a piece that a piece of `group` joins. `ignore_uid` is a piece in
## hand: it's not standing there. `planned` is tiles (index -> group) that pieces are about to stand on, as a
## line being laid shows them: they count as neighbours.
func mask_at(group: String, row: int, col: int, ignore_uid := -1, planned := {}) -> int:
	var out := 0
	for d in SIDES.size():
		var r := row + SIDES[d].x
		var c := col + SIDES[d].y
		if not game.in_farm(r, c):
			continue
		var at := game.index_of(r, c)
		if planned.has(at):
			if Linking.joins(group, str(planned[at])):
				out |= 1 << d
			continue
		var n := game.object_at(at)
		if n.is_empty() or int(n.get("uid", -2)) == ignore_uid:
			continue
		if Linking.joins(group, group_of(str(n["id"]))) or _reaches(group, n, d):
			out |= 1 << d
	return out


## Whether a piece of `group` reaches up to `n`, which stands on its side `d`: an arch, at one of its two
## posts. An arch's posts stand north and south of its way through, east and west when it is turned across.
func _reaches(group: String, n: Dictionary, d: int) -> bool:
	if not Linking.meets(group, str(game.item_data(str(n["id"])).get("shape", ""))):
		return false
	return (d % 2 == 0) != GameState.turned_across(n)


## The sides a placed piece is joined on (0 for anything that doesn't join).
func mask(o: Dictionary) -> int:
	var group := group_of(str(o.get("id", "")))
	if group.is_empty() or not o.has("row"):
		return 0
	return mask_at(group, int(o["row"]), int(o["col"]), int(o.get("uid", -1)))
