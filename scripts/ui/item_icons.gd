class_name ItemIcons
extends RefCounted
## Pictures of items for the shop and the lists, made from the items' own 3D models (so a new item gets its
## picture with no art to draw): each is rendered off screen, in FarmVille's three-quarter view, into a texture
## that the cards already show, and kept on disk (user://icons), so it is made once per device, not once per
## session. A few are made together (`SLOTS` small viewports drawn in the same frame and read back the next, so
## the GPU waits once for all of them), as many as fit `BUDGET_MS` of building, the cards asked for last (the
## tab on screen) first, so opening the Market never waits. One renderer for the whole game, added by the HUD;
## `of` works before it exists.

const SIDE := 160             # the picture's size in pixels on a screen drawn at the game's own scale..
const SIDE_MOST := 384        # ..and the most on a dense one (`side`: sharp, not wasteful)
const PITCH := deg_to_rad(-35.0)
const YAW := deg_to_rad(45.0)
const CACHE := "user://icons"
const SHIPPED := "res://baked/icons"   # every picture made ahead of time by CI, in the game
const UI := "ui:"             # an interface icon's picture is asked for as "ui:<kind>" (UiModels)
## The global shader values that change how the farm looks (weather, night). A picture made while any is set
## is shown this session but not kept, so a snowy or dark picture is never saved for good.
const MOODS: Array[StringName] = [&"wetness", &"snow_cover", &"dark", &"rain", &"autumn"]
const CALM := 0.01

## The renderer, loaded by path when started (a frame after the first screen), so the start never compiles it.
const MAKER := "res://scripts/ui/icon_maker.gd"
const PICTURED_AS := 2        # (one more when the maker's own look changes: every kept picture is made again)
const SIZED := "#"            # "cow_shed#3": the picture of a building at that size (see `sized`; "@" is a bred
                              # animal's: BreedId)
## A thing of the farm (an animal, a tree, a bloom, a building at each of its sizes, a decoration, a vehicle, and a
## seed's ripe field) is photographed as it stands in the game, on a tidy corner of a farm in the best light (the
## owner's idea, 1 Jan 2027: one fixed picture, no weather behind it): made ahead of time by tools/make_photos.tscn, a
## small WebP each. A large place shows the whole of it (`photo`), a small one the thing itself, close (`of`).
const PHOTOS := "res://art/icons/photos/%s.photo"
const ALONE := "res://art/icons/photos/%s.alone.photo"   # a good with nothing behind it: its small picture
const HOW := "res://data/photos.json"
const PHOTO_SIDE := 400        # each this many pixels wide
const PHOTO_QUALITY := 0.78
const EMPTY := "empty_"       # not-ui (the corner of a farm with nothing on it, before the home named after this: a
                              # bred animal is laid on it)
const WHERE := "res://data/icon_photos.json"   # where in its photo each thing is
const GOOD := "good"          # (the kind of photo a crafted good has: data/photos.json)
const PHOTO := "photo:"       # "photo:cow": the whole of its photo (`photo`)
const CARD := "card:"         # "card:bread": a good's photo small, for a card that shows it at work (`card`)
const WHOLE := [0.0, 0.0, 1.0]   # (all of a photo, as `where` tells a part)
const ROUND := 0.17           # a small picture's corners, of its side
const MIDDLE := [0.25, 0.3, 0.5]   # where a thing is in its photo, when that is not noted (one made here)
const PEN := "drawn:"         # "drawn:cow": its drawn picture, for what is painted by its colours (`drawn_of`)
const STICKER := "coat:"      # (a key of `_images`: an animal's sticker in its coat, `sticker_of`)
## An item's drawn picture (tools/make_item_icons.py: the look the owner picked 2 Dec, "bold sticker"): a vector
## file, drawn here at the screen's size: a crop's, a good's, a flower's; and what a photo stands in for.
const DRAWN := "res://art/icons/items/%s.svg"
const DRAWN_UNIT := 128.0     # the size a drawn picture's file gives itself: drawn `side() / DRAWN_UNIT` as large
const DRAW_MS := 4            # drawing them stops after this much of a frame (one at least)

static var shipping := false   # making the pictures that go into the game (tools/bake_icons.tscn)
static var _shown: Node        # the maker (scripts/ui/icon_maker.gd), once started
static var _side := 0          # this screen's picture size, worked out once
static var _textures := {}    # item id -> ImageTexture (blank until made)
static var _waiting: Array[String] = []
static var _drawing: Array[String] = []   # items whose drawn picture is still to be drawn (`draw_some`)
static var _saving: Array[int] = []   # pictures being written to disk off the main thread (task ids)
static var _asked := {}       # item id -> the frame it was last asked for
static var _on_disk := {}     # item id -> its files in the cache (listed once a session)
static var _stickers := {}    # animal id -> its sticker in its coat (CoatSticker; `sticker_of`)
static var _images := {}      # item id -> the picture's image as made here (kept: reading a texture back from the
                              # graphics chip stalls it, and a headless run has none to read)
static var _corners: Dictionary[int, int] = {}   # (_corners_of)
static var _where := {}        # picture id -> [left, top, side] (WHERE; read once)
static var _sticker_wait := {}   # kind -> ids whose coat sticker waits on the kind's own picture being drawn


## The picture for `item_id`: from disk when it was made before, else a texture that is blank until its turn
## comes, then shows the item.
static func of(item_id: String) -> Texture2D:
	if not _textures.has(item_id) and _ahead(item_id) != "":
		_textures[item_id] = ImageTexture.create_from_image(Image.create(side(), side(), false, Image.FORMAT_RGBA8))
		_drawing.append(item_id)
	if not _textures.has(item_id) and item_id.begins_with(PHOTO):   # (its photo is made here, with its small picture)
		var id := item_id.trim_prefix(PHOTO)
		of(id)
		_textures[item_id] = ImageTexture.create_from_image(_meanwhile(id))
		if _images.has(PHOTO + id):
			_put(item_id, _images[PHOTO + id])
	if not _textures.has(item_id):
		var kept := Image.load_from_file(_file(item_id)) if FileAccess.file_exists(_file(item_id)) else null
		if kept == null and not shipping and ResourceLoader.exists(_shipped(item_id)):
			kept = load(_shipped(item_id)) as Image   # made by CI, in the game (tools/bake_icons.tscn)
			if kept != null and kept.get_width() != side():
				kept = kept.duplicate() as Image
				kept.resize(side(), side(), Image.INTERPOLATE_LANCZOS)
		if kept != null and kept.get_width() == (PHOTO_SIDE if photographed(base_of(item_id)) else side()):
			_textures[item_id] = ImageTexture.create_from_image(kept)
			_show(item_id, kept)
			return _textures[item_id]
		_textures[item_id] = ImageTexture.create_from_image(_meanwhile(item_id))
		_waiting.append(item_id)
	if _waiting.has(item_id.trim_prefix(PHOTO)):
		_asked[item_id.trim_prefix(PHOTO)] = Engine.get_process_frames()
	return _textures[item_id]


## The whole photo of `id` (an item, or a building at a size: `at`), for a card's top or a page; a thing that is not
## photographed shows its picture.
static func photo(id: String) -> Texture2D:
	return of(PHOTO + id) if photographed(base_of(id)) else of(id)


## The picture of `id` for a large card: a good on its farm table (its other small pictures have nothing behind it),
## anything else as everywhere.
static func card(id: String) -> Texture2D:
	return of(CARD + id) if photo_kind(id) == GOOD else of(id)


## The name of building `id`'s picture at size `level`.
static func at(id: String, level: int) -> String:
	return id if level <= 1 else "%s%s%d" % [id, SIZED, level]


## What a picture shows until it is made: a bred animal its kind's sticker in its own coat (CoatSticker: its photo
## may wait on its kind's pack, and the plain kind made every coat look alike, 14 Dec; a card is never blank, owner
## 10 Dec); anything else nothing.
static func _meanwhile(item_id: String) -> Image:
	var id := base_of(item_id)
	var kind := BreedId.kind_of(id)
	if kind != id and BreedId.is_bred(id):
		sticker_of(id)
		var worn: Image = _images.get(STICKER + id)
		if worn != null and not worn.is_empty() and worn.get_size() == Vector2i(side(), side()):
			return worn
	return Image.create(side(), side(), false, Image.FORMAT_RGBA8)


## Animal `id`'s sticker (its kind's drawn picture) wearing its coat (CoatSticker): what its card shows until its own
## portrait is made. Painted once a look and kept; until its kind's own picture is drawn it shows that, and is
## painted the moment it is (`draw_some`), on the same texture, so the cards showing it change with it.
static func sticker_of(id: String) -> Texture2D:
	if _stickers.has(id):
		return _stickers[id]
	var kind := BreedId.kind_of(id)
	drawn_of(kind)
	var plain: Image = _images.get(PEN + kind)
	var tex := ImageTexture.create_from_image(Image.create(side(), side(), false, Image.FORMAT_RGBA8))
	_stickers[id] = tex
	if plain != null:
		_images[STICKER + id] = CoatSticker.painted(plain, id)
		tex.set_image(_images[STICKER + id])
	else:
		var waiting: Array = _sticker_wait.get(kind, [])
		waiting.append(id)
		_sticker_wait[kind] = waiting
	return tex


## `item_id`'s drawn picture, for what needs its few flat colours: a gate's sign, a vane, a coat's stand-in.
static func drawn_of(item_id: String) -> Texture2D:
	return of(PEN + item_id) if FileAccess.file_exists(DRAWN % base_of(item_id)) else of(item_id)


## The item a picture is of: `id` without its mark or its size ("drawn:cow" and "cow_shed#3" are of "cow" and
## "cow_shed").
static func base_of(id: String) -> String:
	return id.trim_prefix(PEN).trim_prefix(PHOTO).split(SIZED)[0]


## The picture of building `id` at size `level` (made once and kept, like any item's).
static func sized(id: String, level: int) -> Texture2D:
	return of(at(id, level))


## The pictures' size in pixels on this screen: SIDE at the game's own scale, more where the screen draws the
## interface larger (a dense phone), up to SIDE_MOST, so cards stay sharp. Worked out once.
static func side() -> int:
	if _side == 0:
		var tree := Engine.get_main_loop() as SceneTree
		var dense := 1.0
		if tree != null and DisplayServer.get_name() != "headless":
			var view := tree.root.get_visible_rect().size
			dense = Vector2(DisplayServer.window_get_size()).x / maxf(view.x, 1.0)
		_side = clampi(int(SIDE * maxf(dense, 1.0) / 16.0) * 16, SIDE, SIDE_MOST)
	return _side


## The image of `item_id`'s picture as made here (null until it is): read this, never the texture back.
static func image_of(item_id: String) -> Image:
	return _images.get(item_id)


## Whether `item_id`'s picture is drawn (from disk, or made this session): until then it is blank.
static func is_made(item_id: String) -> bool:
	var made := item_id.trim_prefix(PHOTO)
	return _textures.has(item_id) and not _waiting.has(made) and not _drawing.has(item_id) and not _shown_making(made)


## The file `item_id`'s picture is read from, made ahead of time: its photo, or for a thing of no such kind (or by its
## mark) its drawn one; "" when its model is still to be photographed (a bred animal, in its coat).
static func _ahead(item_id: String) -> String:
	if item_id.begins_with(CARD):
		return photo_file(item_id.trim_prefix(CARD))
	var id := item_id.trim_prefix(PHOTO)
	if BreedId.is_bred(id) or item_id.begins_with(UI):
		return ""
	var of_photo := item_id.begins_with(PHOTO) or not Game.crops.has(id)   # (a crop's small picture is drawn)
	if item_id == id and photo_kind(id) == GOOD:
		return ALONE % id
	if not item_id.begins_with(PEN) and of_photo and photographed(base_of(id)):
		return photo_file(id) if FileAccess.file_exists(photo_file(id)) else ""
	var drawn := DRAWN % base_of(item_id)
	return drawn if FileAccess.file_exists(drawn) else ""


## How `id` is photographed: one of the `kinds` of data/photos.json ("": it is not, it has a drawn picture).
static func photo_kind(id: String) -> String:
	if Game.crops.has(id):
		return "crop"
	if Game.is_building_item(id):
		return "home"
	if Game.links.group_of(id) != "":
		return "run"
	if Game.catalog.get_def(id) is RecipeDef:
		return GOOD
	var kind := str(Game.item_data(id).get("kind", ""))
	return kind if kind in ["animal", "tree", "bloom", "decor", "vehicle"] else ""


static func photographed(id: String) -> bool:
	return photo_kind(id) != ""


## How many looks `id` has a photo of: a building's sizes, one of anything else.
static func sizes_of(id: String) -> int:
	return Game.building_def(id).look_levels() if Game.is_building_item(id) else 1


static func photo_file(item_id: String) -> String:
	return PHOTOS % item_id.replace(SIZED, ".")


static func keep_photo(item_id: String, picture: Image, file := photo_file(item_id)) -> void:
	DirAccess.make_dir_recursive_absolute(PHOTOS.get_base_dir())
	var f := FileAccess.open(file, FileAccess.WRITE)
	f.store_buffer(picture.save_webp_to_buffer(true, PHOTO_QUALITY))
	f.close()


## The picture in `file` (a photo whole), a drawn one at the screen's size; null when it can't be read.
static func _read_ahead(file: String) -> Image:
	var img := Image.new()
	if file.ends_with(".svg"):
		var drawn := img.load_svg_from_string(FileAccess.get_file_as_string(file), side() / DRAWN_UNIT)
		return img if drawn == OK else null
	return img if img.load_webp_from_buffer(FileAccess.get_file_as_bytes(file)) == OK else null


## Where the thing is in the photo `id`: [left, top, side], shares of it (data/icon_photos.json; a bred animal where
## its kind is).
static func where(id: String) -> Array:
	var noted := _noted(id)
	return noted[1] if noted.size() > 1 else MIDDLE


## The photo `id` is laid on when it is taken here: the empty corner before the home of its kind.
static func empty_for(id: String) -> String:
	var noted := _noted(id)
	return EMPTY + (str(noted[2]) if noted.size() > 2 else "")


static func _noted(id: String) -> Array:
	if _where.is_empty():
		_where = DataFile.read(WHERE)["made"] if FileAccess.file_exists(WHERE) else {"": []}
	return _where.get(id, _where.get(BreedId.kind_of(base_of(id)), []))


## The small picture out of `photo`: its `part` (`where`: the thing itself, close), with round corners.
static func _close(photo: Image, part: Array) -> Image:
	var wide := photo.get_width()
	var px := int(float(part[2]) * wide)
	var out := photo.get_region(Rect2i(int(float(part[0]) * wide), int(float(part[1]) * wide), px, px))
	out.resize(side(), side(), Image.INTERPOLATE_CUBIC if px < side() else Image.INTERPOLATE_TRILINEAR)
	out.convert(Image.FORMAT_RGBA8)   # (after: a photo has no alpha, and three colours shrink faster than four)
	var bytes := out.get_data()
	if _corners.is_empty():
		_corners = _corners_of(side())
	for at: int in _corners:
		bytes[at] = _corners[at]
	out.set_data(side(), side(), false, Image.FORMAT_RGBA8, bytes)
	return out


## The alphas that round a picture's corners: its byte in a picture `wide` across -> how much of it shows. The same
## for every picture, so they are worked out once.
static func _corners_of(wide: int) -> Dictionary[int, int]:
	var found: Dictionary[int, int] = {}
	var r := int(wide * ROUND)
	for y in r:
		for x in r:
			var far := Vector2(r - x - 0.5, r - y - 0.5).length()
			if far > r - 0.5:
				for corner: Vector2i in [Vector2i(x, y), Vector2i(wide - 1 - x, y), Vector2i(x, wide - 1 - y),
						Vector2i(wide - 1 - x, wide - 1 - y)]:
					found[(corner.y * wide + corner.x) * 4 + 3] = roundi(clampf(r + 0.5 - far, 0.0, 1.0) * 255.0)
	return found


## Reads the pictures made ahead that were asked for, the latest first (the cards on screen), for `DRAW_MS` of this
## frame: the renderer calls it every frame, so opening a shelf never waits on its pictures.
static func draw_some() -> void:
	var started := Time.get_ticks_msec()
	var drawn := 0
	while not _drawing.is_empty() and (drawn == 0 or Time.get_ticks_msec() - started < DRAW_MS):
		var id: String = _drawing.pop_back()
		var img := _read_ahead(_ahead(id))
		if img != null:
			_show(id, img)
			var coats: Array = _sticker_wait.get(id.trim_prefix(PEN), []) if id.begins_with(PEN) else []
			for waiting: String in coats:   # (their coats, now the kind's picture is here)
				_images[STICKER + waiting] = CoatSticker.painted(img, waiting)
				(_stickers[waiting] as ImageTexture).set_image(_images[STICKER + waiting])
			if id.begins_with(PEN):
				_sticker_wait.erase(id.trim_prefix(PEN))
		drawn += 1


## Shows `picture` on `id`'s cards, and keeps it: a photo whole where it is asked for whole, close everywhere else.
static func _show(id: String, picture: Image) -> void:
	if id.begins_with(CARD):
		_put(id, _close(picture, WHOLE))
		return
	var plain := id.trim_prefix(PHOTO)
	if id.begins_with(PEN) or id.begins_with(UI) or not photographed(base_of(id)) \
			or (plain == id and (Game.crops.has(plain) or photo_kind(plain) == GOOD)):
		if picture.get_width() != side():
			picture.resize(side(), side(), Image.INTERPOLATE_TRILINEAR)
		_put(id, picture)
		return
	if id.begins_with(PHOTO) or _textures.has(PHOTO + plain) or _ahead(id) == "":
		_put(PHOTO + plain, picture)
	if plain == id:
		_put(id, _close(picture, where(id)))


static func _put(id: String, picture: Image) -> void:
	_images[id] = picture
	if _textures.has(id):
		var shown := picture.duplicate() as Image
		shown.generate_mipmaps()
		(_textures[id] as ImageTexture).set_image(shown)


static func _shown_making(item_id: String) -> bool:
	if not is_instance_valid(_shown):
		return false
	return bool(_shown.call(&"holds", item_id))


## Puts the renderer under `parent` (once).
static func start(parent: Node) -> void:
	if is_instance_valid(_shown):
		return
	_shown = (load(MAKER) as GDScript).new()
	parent.add_child(_shown)


## Where an item's picture is kept: its key changes with the item's data, its art (ArtVersion: so a picture is
## made again by itself, on every device, when the art changes) and the game's version.
static func _file(item_id: String) -> String:
	return "%s/%s-%x.png" % [CACHE, item_id, _key(item_id)]


## Where CI keeps an item's picture in the game, made at SIDE_MOST (shrunk to the screen's size when loaded).
static func _shipped(item_id: String) -> String:
	return "%s/%s-%x.res" % [SHIPPED, item_id, _key(item_id)]


static func _key(item_id: String) -> int:
	# (a building at one of its sizes, "id@size", is keyed by the building's data and that size's numbers)
	var sized := item_id.trim_prefix(PEN).split(SIZED)
	var data: Variant = Game.item_data(sized[0])
	if sized.size() > 1:
		data = [data, BuildingSpec.spec(sized[0], int(sized[1]))]
	var art := ArtVersion.of(BreedId.kind_of(sized[0]))   # (a bred animal's art is its kind's, with its coat)
	return hash([PICTURED_AS, data, art, ProjectSettings.get_setting("application/config/version", "")])


## The waiting item asked for most recently (the cards on screen), the first of those in order.
static func _next() -> String:
	var best := ""
	var best_frame := -1
	for id in _waiting:
		var f := int(_asked.get(id, 0))
		if f > best_frame:
			best = id
			best_frame = f
	return best


## Whether the farm looks as it does on a dry, clear day (a picture made now may be kept).
static func _calm() -> bool:
	for mood in MOODS:
		if float(ShaderGlobals.value(mood)) > CALM:
			return false
	return true


## Waits on the pictures being saved: those already written (`all` false), or every one (on quit). Every task the
## pool is given must be waited on, or it and the picture it holds are never let go.
static func _finish_saves(all: bool) -> void:
	for t in _saving.duplicate():
		if all or WorkerThreadPool.is_task_completed(t):
			WorkerThreadPool.wait_for_task_completion(t)
			_saving.erase(t)


## Pictures of `id` kept under an older key, to remove (the folder listed once a session, not per picture).
static func _forget_old(id: String) -> PackedStringArray:
	if _on_disk.is_empty():
		_on_disk = {"": true}
		var listed := DirAccess.get_files_at(CACHE) if DirAccess.dir_exists_absolute(CACHE) else PackedStringArray()
		for f in listed:   # (no folder yet: nothing old to forget, and no error said for it)
			var named := f.get_slice("-", 0)   # (an id has no "-": "-" begins its key)
			if not _on_disk.has(named):
				_on_disk[named] = PackedStringArray()
			(_on_disk[named] as PackedStringArray).append(CACHE + "/" + f)
	var old: PackedStringArray = _on_disk.get(id, PackedStringArray())
	_on_disk[id] = PackedStringArray([_file(id)])
	var out := PackedStringArray()
	for f in old:
		if f != _file(id):
			out.append(f)
	return out


## The item as the shop sells it (the maker's model; tests and tools ask for it here).
static func _model(id: String) -> Node3D:
	return (load(MAKER) as GDScript).call(&"model", id)


static func release_statics() -> void:
	_finish_saves(true)
	_drawing.clear()
	_textures.clear()
	_stickers.clear()
	_sticker_wait.clear()
	_images.clear()
	_where = {}
