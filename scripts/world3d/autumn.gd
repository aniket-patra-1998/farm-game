class_name Autumn
extends RefCounted
## Autumn's trees (data/autumn.json; docs/WEATHER.md "Autumn"): which kinds turn and to what colour, and how far the
## season has turned them today. A crown carries which hue it turns to in its leaves' second UV (`mark`), and the leaf
## shaders do the rest from two globals: `autumn` (how far, 0..1) and `autumn_hues` (the colours, a column a hue). So
## a turned farm is the same meshes in the same draws, and outside autumn nothing is worked out.

const DATA := "res://data/autumn.json"
const SEASON := "Autumn"   # not-ui
const MARK := 4.0          # a clump's own beat (under 4: TreeModel.HANGS) carries its hue in steps of this
const DAY := 86400

static var _data := {}
static var _hues: ImageTexture
static var _day := -1
static var _turned := 0.0


static func data() -> Dictionary:
	if _data.is_empty():
		_data = DataFile.read(DATA)
	return _data


## Which hue tree item `it` turns to: its number, 1 up (0: it keeps its leaves). `it` may say itself ("autumn": a
## Zoo's wood). A limited tree's leaves are its own always.
static func hue_of(it: Dictionary) -> int:
	if str(it.get("variety", "")) != "":
		return 0
	var turns: Dictionary = data()["turns"]
	var own := str(turns.get(str(it.get("family", "")), turns.get(str(it.get("id", "")), "")))
	return number_of(str(it.get("autumn", own)))


## Hue `id`'s number (0: none of that name).
static func number_of(id: String) -> int:
	return (data()["hues"] as Dictionary).keys().find(id) + 1


## How far the trees have turned at `unix_time`, 0 (their usual leaves) to 1. Pure (the date and the region), worked
## out once a day.
static func turned(unix_time: int) -> float:
	var day := unix_time / DAY
	if day == _day:
		return _turned
	_day = day
	_turned = 0.0
	if not Season.enabled():
		return _turned
	var bias := DayCycle.device_bias_minutes()
	var into := SurfaceWeather.season_days(unix_time, bias)
	var days: Dictionary = data()["season"]
	if Season.at(unix_time, bias) == SEASON:
		_turned = clampf((into + 1) / float(days["turn_days"]), 0.0, 1.0)
	elif Season.at(unix_time - (into + 1) * DAY, bias) == SEASON:
		_turned = clampf(1.0 - (into + 1) / float(days["return_days"]), 0.0, 1.0)
	return _turned


## Forgets the day's (the season was changed by hand, or a test moved the clock).
static func forget() -> void:
	_day = -1


## Tells the leaf shaders the hues (once, before the first of them is drawn turned).
static func tell_hues() -> void:
	if _hues != null and ShaderGlobals.value(&"autumn_hues", null) == _hues:
		return
	var rows: Array = (data()["hues"] as Dictionary).values()
	var img := Image.create(rows.size() + 1, 2, false, Image.FORMAT_RGBA8)
	for i in rows.size():
		img.set_pixel(i + 1, 0, Color.html(str(rows[i]["leaf"])))
		img.set_pixel(i + 1, 1, Color.html(str(rows[i]["with"])))
	_hues = ImageTexture.create_from_image(img)
	ShaderGlobals.set_value(&"autumn_hues", _hues)
