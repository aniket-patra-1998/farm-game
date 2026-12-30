extends Node
## Pictures the farm's items from their own 3D models for the cards (ItemIcons.PHOTOS; data/icon_frames.json says
## how) and notes what each was made from (data/icon_photos.json), so only what has changed is made again. Needs a
## renderer, the phone's own (gl_compatibility draws the trees' leaves otherwise):
##   xvfb-run godot --rendering-method mobile --rendering-driver vulkan --path . res://tools/make_photos.tscn
##     -- [--only=cow,barn] [--all] [--most=100]
## Test 1028 says which are missing or out of date.

const MADE := "res://data/icon_photos.json"
const MOST_FRAMES := 20000


## Every picture there is to make: each photographed item, and a building at each of its sizes.
static func wanted() -> Array[String]:
	var out: Array[String] = []
	for id: String in Game.item_order:
		if IconFrame.rule_of(id).is_empty():
			continue
		out.append(id)
		if Game.is_building_item(id):
			for level in range(2, Game.max_level(id) + 1):
				out.append("%s%s%d" % [id, ItemIcons.SIZED, level])
	return out


## What picture `id` is made from, as one word: its file (or its record), and how it is framed.
static func made_from(id: String) -> String:
	var base := ItemIcons.base_of(id)
	var level := int(id.get_slice(ItemIcons.SIZED, 1)) if id.contains(ItemIcons.SIZED) else 1
	var file := ArtVersion.file_of(base)
	var of: Array = [file if file != "" else JSON.stringify(Game.item_data(base)), IconFrame.rule_of(base), level]
	return JSON.stringify(of).md5_text().left(10)


static func made() -> Dictionary:
	return DataFile.read(MADE)["made"] if FileAccess.file_exists(MADE) else {}


func _ready() -> void:
	var only := PackedStringArray()
	var most := 1 << 20
	var again := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
		elif a.begins_with("--most="):
			most = int(a.trim_prefix("--most="))
		again = again or a == "--all"
	Quality.use("high")
	ItemIcons._side = ItemIcons.PHOTO_SIDE
	ItemIcons.shipping = true
	ItemIcons.start(self)
	var notes := made()
	var all := wanted()
	var ids := all.filter(func(id: String) -> bool:
		if not only.is_empty():
			return only.has(id)
		return again or str(notes.get(id, "")) != made_from(id) or not FileAccess.file_exists(ItemIcons.photo_file(id)))
	ids = ids.slice(0, most)
	for id: String in ids:
		if FileAccess.file_exists(ItemIcons.photo_file(id)):
			DirAccess.remove_absolute(ItemIcons.photo_file(id))
		ItemIcons.of(id)
	var frames := 0
	while frames < MOST_FRAMES and not ids.all(func(id: String) -> bool: return ItemIcons.is_made(id)):
		frames += 1
		await get_tree().process_frame
	var out := {}
	for id in all:
		if FileAccess.file_exists(ItemIcons.photo_file(id)):
			out[id] = made_from(id) if ids.has(id) else str(notes.get(id, ""))
	var f := FileAccess.open(MADE, FileAccess.WRITE)
	var doc := "Written by tools/make_photos (do not edit): what each picture in art/icons/photos was made from."
	f.store_string(JSON.stringify({"_doc": doc, "made": out}, " ", true) + "\n")
	f.close()
	print("PHOTOS made=%d of=%d frames=%d" % [ids.size(), all.size(), frames])
	get_tree().quit()
