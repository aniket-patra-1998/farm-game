class_name CropDef
extends ItemDef
## A crop. FarmVille's ripe window: as long as it takes to grow, at least 4 hours, at most 2 days. Starter Seeds
## (`starter`: a Welcome gift, one plot, never sold) never wither: a new player who leaves before they ripen finds
## them waiting, and the Welcome step that harvests them can always be done.

const STARTER_WINDOW := 100 * 365 * 86400   # (seconds: a ripe window that never ends)


func grow_seconds() -> int:
	return int(data["grow_seconds"])


func ripe_window() -> int:
	if data.get("starter", false):
		return STARTER_WINDOW
	# (twice as long as before, 4 hours to 4 days: a return is a harvest, owner's pick 2B, 29 Nov. It goes by
	# FarmVille's growing time: a crop we made quicker, 12 Dec, still waits as long for its farmer.)
	return clampi(int(data.get("farmville_seconds", grow_seconds())), Balance.i("crops.min_ripe_window"),
		Balance.i("crops.max_ripe_window")) \
		* Balance.i("crops.ripe_window_mult")


func validate(_catalog) -> Array[String]:
	var out: Array[String] = []
	if int(data["sell_price"]) <= int(data["seed_cost"]):
		out.append(_err("sells for no more than its seeds cost"))
	if grow_seconds() <= 0:
		out.append(_err("grow_seconds must be positive"))
	return out
