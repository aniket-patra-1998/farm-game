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
const SHAPES: Array[String] = ["maple", "oval", "slim", "oak"]   # not-ui (as art/textures/fallen_leaves.png has them)

static var _data := {}
static var _hues: ImageTexture
static var _day := -1
static var _turned := 0.0
static var _lies_day := -1
static var _lies := 0.0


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


## Whether item `it` is a tree that lets leaves go in autumn: one that turns, or one that keeps its colour all the
## same (`stays`; owner, 30 Dec: "all trees should shed leaves, they might not change leaf color").
static func sheds(it: Dictionary) -> bool:
	return it.get("kind") == "tree" or hue_of(it) > 0 or str(it.get("id", "")) in data()["stays"]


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


## How much of its carpet of fallen leaves the farm has at `unix_time`, 0 to 1: it builds up through the season, thins
## towards its end and is gone before the snow. Pure, and worked out once a day.
static func carpet(unix_time: int) -> float:
	var day := unix_time / DAY
	if day == _lies_day:
		return _lies
	_lies_day = day
	_lies = 0.0
	if not Season.enabled():
		return _lies
	var bias := DayCycle.device_bias_minutes()
	var into := SurfaceWeather.season_days(unix_time, bias)
	var days: Dictionary = data()["season"]
	var first := float(rule("carpet", "first"))
	var last := float(rule("carpet", "last"))
	if Season.held == SEASON:
		_lies = 1.0
	elif Season.at(unix_time, bias) == SEASON:
		_lies = lerpf(first, 1.0, clampf(into / float(days["carpet_days"]), 0.0, 1.0))
		var ends := 0   # (days left of it)
		while ends < int(days["thin_days"]) and Season.at(unix_time + (ends + 1) * DAY, bias) == SEASON:
			ends += 1
		_lies *= lerpf(last, 1.0, ends / float(days["thin_days"]))
	elif Season.at(unix_time - (into + 1) * DAY, bias) == SEASON:
		_lies = last * clampf(1.0 - (into + 1) / float(days["gone_days"]), 0.0, 1.0)
	return _lies


## The number `key` of `part` ("carpet", "floating", "falling").
static func rule(part: String, key: String) -> Variant:
	return (data()[part] as Dictionary)[key]


## A leaf of hue `hue` once off its tree, as the screen shows it.
static func fallen(hue: int, rng: RandomNumberGenerator) -> Color:
	var all: Array = ((data()["hues"] as Dictionary).values()[hue - 1] as Dictionary)["fallen"]
	var col := Color.html(str(all[rng.randi() % all.size()]))
	return col.lightened(rng.randf() * 0.1) if rng.randf() < 0.5 else col.darkened(rng.randf() * 0.14)


## The shape of tree item `it`'s leaf (its place in SHAPES).
static func shape_of(it: Dictionary) -> int:
	var all: Dictionary = data()["shapes"]
	return SHAPES.find(str(all.get(str(it.get("family", "")), all.get(str(it.get("id", "")), "oval"))))


## Forgets the day's (the season was changed by hand, or a test moved the clock).
static func forget() -> void:
	_day = -1
	_lies_day = -1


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
