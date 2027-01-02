extends Node
## Photographs the farm's things for the cards (ItemIcons.PHOTOS): each as it stands in the game, on a corner of a farm
## (tools/photo_stage.gd; data/photos.json says how), and notes what each was made from and where in it the thing is
## (data/icon_photos.json), so only what has changed is made again. Needs a renderer, the phone's own:
##   xvfb-run godot --rendering-method mobile --rendering-driver vulkan --path . --resolution 64x64
##     res://tools/make_photos.tscn -- [--only=cow,barn#3] [--all] [--most=100] [--into=/tmp/look]
## (`--into`: kept there as PNGs to look at, nothing in the game changed.) Test 1028 says which are missing or old.

const MADE := "res://data/icon_photos.json"
const STAGE := "res://tools/photo_stage.gd"
const STUDIO := "res://tools/goods/studio.gd"   # where the crafted goods are made and taken
const SAVE_EVERY := 25


## Every photo there is to take: each thing of the farm, a building at each of its sizes, a seed's ripe field, and the
## empty corner, before each animals' home too (ItemIcons.EMPTY).
static func wanted() -> Array[String]:
	var out: Array[String] = [ItemIcons.EMPTY]
	for id: String in Game.item_order:
		var home := str((load(STAGE) as GDScript).call(&"home_of", id)) if ItemIcons.photo_kind(id) == "animal" else ""
		if home != "" and not out.has(ItemIcons.EMPTY + home):
			out.append(ItemIcons.EMPTY + home)
	for id: String in Game.item_order + Game.crops.keys():
		if not ItemIcons.photographed(id) or BuildingSpec.awaits(id):
			continue
		out.append(id)
		for level in range(2, ItemIcons.sizes_of(id) + 1):
			out.append("%s%s%d" % [id, ItemIcons.SIZED, level])
	for building: String in ["bakery", "spa", "winery", "feed_mill"]:
		for r in Game.catalog.recipes_of(building):
			out.append(r.id)
	return out


## What picture `id` is made from, as one word: its file (or its record), its size and how it is photographed.
static func made_from(id: String) -> String:
	var how: Dictionary = DataFile.read(ItemIcons.HOW)
	var base := ItemIcons.base_of(id)
	if id.begins_with(ItemIcons.EMPTY):
		var corner := [id, how["light"], how["sky"], how["kinds"]["animal"], ItemIcons.PHOTO_SIDE]
		return JSON.stringify(corner).md5_text().left(10)
	if ItemIcons.photo_kind(base) == ItemIcons.GOOD:
		return JSON.stringify([(load(STUDIO) as GDScript).call(&"made_from", id), how["light"], how["sky"],
			how["kinds"][ItemIcons.GOOD], ItemIcons.PHOTO_SIDE]).md5_text().left(10)
	var level := int(id.get_slice(ItemIcons.SIZED, 1)) if id.contains(ItemIcons.SIZED) else 1
	var file := ArtVersion.file_of(base)
	var of: Array = [file if file != "" else JSON.stringify(Game.item_data(base)), level, how["light"], how["sky"],
		how["kinds"].get(ItemIcons.photo_kind(base), {}), how["ids"].get(base, {}), ItemIcons.PHOTO_SIDE]
	if ScaleGuide.has_own_size(base):   # (one whose own size changes is photographed again)
		of.append(ScaleGuide.animal_scale(base))
	return JSON.stringify(of).md5_text().left(10)


static func made() -> Dictionary:
	return DataFile.read(MADE)["made"] if FileAccess.file_exists(MADE) else {}


func _ready() -> void:
	var only := PackedStringArray()
	var most := 1 << 20
	var again := false
	var into := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
		elif a.begins_with("--most="):
			most = int(a.trim_prefix("--most="))
		elif a.begins_with("--into="):
			into = a.trim_prefix("--into=")
		again = again or a == "--all"
	var stage: Node = (load(STAGE) as GDScript).new()
	add_child(stage)
	await stage.call(&"open")
	var studio: Node = (load(STUDIO) as GDScript).new()
	add_child(studio)
	var notes := made()
	var all := wanted()
	var ids := all.filter(func(id: String) -> bool:
		if not only.is_empty():
			return only.has(id)
		return again or str((notes.get(id, [""]) as Array)[0]) != made_from(id) \
			or not FileAccess.file_exists(ItemIcons.photo_file(id)))
	ids = ids.slice(0, most)
	var started := Time.get_ticks_msec()
	var n := 0
	for id: String in ids:
		var good := ItemIcons.photo_kind(id) == ItemIcons.GOOD
		var got: Dictionary = await (studio.call(&"take", id, stage) if good else stage.call(&"take", id))
		n += 1
		if into != "":
			DirAccess.make_dir_recursive_absolute(into)
			(got["image"] as Image).save_png("%s/%s.png" % [into, id.replace(ItemIcons.SIZED, ".")])
			if good:
				(got["alone"] as Image).save_png("%s/%s.alone.png" % [into, id])
			continue
		ItemIcons.keep_photo(id, got["image"])
		if good:
			ItemIcons.keep_photo(id, got["alone"], ItemIcons.ALONE % id)
		notes[id] = [made_from(id), got["crop"]] + ([got["home"]] if got["home"] != "" else [])
		if n % SAVE_EVERY == 0:
			_keep(notes, all)
			print("PHOTOS %d of %d, %.1f s each" % [n, ids.size(), (Time.get_ticks_msec() - started) / 1000.0 / n])
	if into == "":
		_keep(notes, all)
	print("PHOTOS made=%d of=%d in %d s" % [ids.size(), all.size(), (Time.get_ticks_msec() - started) / 1000])
	get_tree().quit()


func _keep(notes: Dictionary, all: Array[String]) -> void:
	var out := {}
	for id in all:
		if notes.has(id) and FileAccess.file_exists(ItemIcons.photo_file(id)):
			out[id] = notes[id]
	var f := FileAccess.open(MADE, FileAccess.WRITE)
	var doc := ("Written by tools/make_photos (do not edit). Each photo in art/icons/photos: what it was made from, the "
		+ "square round the thing in it ([left, top, side], shares of the photo's side), and the home an animal stands "
		+ "before.")
	var lines: Array[String] = []
	for id: String in out:
		lines.append("  %s: %s" % [JSON.stringify(id), JSON.stringify(out[id])])
	lines.sort()
	f.store_string("{\n \"_doc\": %s,\n \"made\": {\n%s\n }\n}\n" % [JSON.stringify(doc), ",\n".join(lines)])
	f.close()
