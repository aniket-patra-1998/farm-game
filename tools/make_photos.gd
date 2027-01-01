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
		if IconFrame.rule_of(id).is_empty() or BuildingSpec.awaits(id):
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


## What the skies behind the portraits are made from, as one word (PictureSky).
static func skies_from() -> String:
	return (FileAccess.get_file_as_string("res://shaders/sky_band.gdshader") + JSON.stringify([PictureSky.LOOKS,
		PictureSky.UNITS, PictureSky.SUN, PictureSky.SCALE, PictureSky.ROUND])).md5_text().left(10)


## Draws each look of the farm's sky (PictureSky) with the panels' own shader, as a round picture.
func _make_skies() -> void:
	var side := ItemIcons.PHOTO_SIDE
	var vp := SubViewport.new()
	vp.size = Vector2i(side, side)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var sky := ColorRect.new()
	sky.size = Vector2(side, side)
	var m := ShaderMaterial.new()
	m.shader = SkyBand.SHADER
	var given := {"line": 0.0, "size": Vector2.ONE * PictureSky.UNITS, "corner": 1.0, "sun": PictureSky.SUN,
		"base_px": PictureSky.SCALE, "drift": 0.0}
	for key: String in given:
		m.set_shader_parameter(key, given[key])
	sky.material = m
	vp.add_child(sky)
	for look: String in PictureSky.LOOKS:
		var l: Array = PictureSky.LOOKS[look]
		ShaderGlobals.set_value(&"dark", l[0])
		ShaderGlobals.set_value(&"rain", l[1])
		m.set_shader_parameter("snowing", l[2])
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		for y in side:
			for x in side:
				var far := Vector2(x + 0.5, y + 0.5).distance_to(Vector2.ONE * side * 0.5)
				var c := img.get_pixel(x, y)
				c.a = clampf(side * PictureSky.ROUND - far + 0.5, 0.0, 1.0)
				img.set_pixel(x, y, c)
		ItemIcons.keep_photo(PictureSky.NAMED % look, img)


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
	await _make_skies()
	var f := FileAccess.open(MADE, FileAccess.WRITE)
	var doc := "Written by tools/make_photos (do not edit): what each picture in art/icons/photos was made from."
	f.store_string(JSON.stringify({"_doc": doc, "made": out, "skies": skies_from()}, " ", true) + "\n")
	f.close()
	print("PHOTOS made=%d of=%d frames=%d" % [ids.size(), all.size(), frames])
	get_tree().quit()
