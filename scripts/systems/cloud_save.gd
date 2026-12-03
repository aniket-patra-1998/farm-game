class_name CloudSave
extends Node
## The farm kept in the player's Google Play Games account (owner, 3 Dec: a new or lost phone keeps the farm), as
## one Saved Game ("snapshot") through the Play Games Services plugin (addons/GodotPlayGameServices, MIT; only in
## a build whose export sets its game id: docs/CLOUD_SAVE.md). Android only; elsewhere nothing is made.
##
## The save file's own text goes up, gzipped and in base64 (the plugin passes bytes through JSON).
## - At the start, once Play Games says who the player is, the cloud's farm is read and compared (`decide`):
##   none, or older than this phone's: this phone's goes up; newer (played on another phone): the player is asked,
##   "Use that farm" or "Keep this one". Nothing goes up before that answer, so a new phone never overwrites the
##   farm it should have brought back; a farm saved by a newer app is never loaded (the player is asked to update).
## - Then it goes up when the app leaves the screen and every UPLOAD_EVERY seconds when the save has changed.
## - "Use that farm": this phone's save is kept beside it (BEFORE_CLOUD) and the cloud's is opened in its place.
## Part of the game: `Game.cloud` (null without the plugin).

signal state_changed   # signed in or out, or a save went up (Settings shows it)

enum Choice { UPLOAD, SAME, ASK, TOO_NEW, BAD }

const SINGLETON := "GodotPlayGameServices"   # not-ui (the plugin's Android singleton)
const SNAPSHOT := "farm"                     # not-ui (the Saved Game's name)
const UPLOAD_EVERY := 300.0
const SAME_WITHIN := 60                      # seconds: saves this close together are the same save
const BEFORE_CLOUD := ".before_cloud"        # not-ui (this phone's save kept when the cloud's is opened)
static var base64_rx := RegEx.create_from_string("^[A-Za-z0-9+/]+={0,2}$")   # not-ui (what pack's text is made of)

var signed_in := false
var uploaded_at := 0          # the save time (saved_at) of the last save that went up
var decided := false          # the start's comparison is done (uploads wait for it)
var _plugin: Object
var _game: GameState
var _sent_mtime := 0          # the save file's time when it last went up
var _offer := {}              # the cloud's save while the player is asked
var _offer_text := ""         # ..and its text, written as it came


## Made by the game on a phone whose build has the plugin; null otherwise.
static func begin(game: GameState) -> CloudSave:
	if not Engine.has_singleton(SINGLETON):
		return null
	var c := CloudSave.new()
	c.name = "CloudSave"   # not-ui (a node's name)
	c._game = game
	c._plugin = Engine.get_singleton(SINGLETON)
	game.add_child(c)
	c._start()
	return c


func _start() -> void:
	_plugin.call("initialize")
	_plugin.connect("userAuthenticated", _on_signed_in)   # not-ui (the plugin's own name)
	_plugin.connect("gameLoaded", _on_loaded)   # not-ui (the plugin's own name)
	_plugin.connect("gameSaved", func(ok: bool, _n: String, _d: String) -> void:   # not-ui (the plugin's own name)
		if ok:
			state_changed.emit())
	var timer := Timer.new()
	timer.wait_time = UPLOAD_EVERY
	timer.autostart = true
	timer.timeout.connect(upload)
	add_child(timer)
	_plugin.call("isAuthenticated")   # not-ui (the plugin's own name)


## Settings' "Sign in" (Play Games usually signs in by itself).
func sign_in() -> void:
	_plugin.call("signIn")   # not-ui (the plugin's own name)


func _on_signed_in(ok: bool) -> void:
	signed_in = ok
	state_changed.emit()
	if ok and not decided:
		_plugin.call("loadGame", SNAPSHOT, false)   # not-ui (the plugin's own name)


func _on_loaded(json: String) -> void:
	var snap: Variant = JSON.parse_string(json)
	var text := ""
	if snap is Dictionary and (snap as Dictionary).has("content"):
		text = unpack((snap as Dictionary)["content"])
	var parsed: Variant = JSON.parse_string(text) if text != "" else {}
	var cloud: Dictionary = parsed if parsed is Dictionary else {}
	var local := _local_save()
	match decide(local, cloud, GameState.SAVE_VERSION):
		Choice.UPLOAD, Choice.BAD:
			decided = true
			upload()
		Choice.SAME:
			decided = true
			uploaded_at = int(local.get("saved_at", 0))
		Choice.TOO_NEW:
			decided = true   # (kept as it is; this phone's farm does not go up over a newer app's)
			_game.message.emit(tr("CLOUD_TOO_NEW"))
		Choice.ASK:
			_offer = cloud
			_offer_text = text
			_ask(cloud)


## What to do with the cloud's save `cloud` against this phone's `local` (both a save's dictionary; {} for none),
## for an app whose saves are version `mine`.
static func decide(local: Dictionary, cloud: Dictionary, mine: int) -> Choice:
	if cloud.is_empty():
		return Choice.UPLOAD
	if not cloud.has("saved_at") or not cloud.has("objects"):
		return Choice.BAD
	if int(cloud.get("version", 0)) > mine:
		return Choice.TOO_NEW
	var c := int(cloud["saved_at"])
	var l := int(local.get("saved_at", 0))
	if absi(c - l) <= SAME_WITHIN and int(cloud.get("xp", 0)) == int(local.get("xp", 0)):
		return Choice.SAME
	return Choice.ASK if c > l + SAME_WITHIN else Choice.UPLOAD


func _ask(cloud: Dictionary) -> void:
	var day := Time.get_date_dict_from_unix_time(int(cloud["saved_at"]))
	_game.tell({"big": true, "title": tr("CLOUD_FOUND_TITLE"),
		"words": tr("CLOUD_FOUND") % [level_of(int(cloud.get("xp", 0))), int(day["day"]), int(day["month"]),
			int(day["year"])],
		"action": {"words": tr("CLOUD_USE"), "do": use_cloud},
		"later": {"words": tr("CLOUD_KEEP"), "do": keep_local}})


## The player chose the cloud's farm: this phone's save is kept beside it, and the cloud's is opened.
func use_cloud() -> void:
	if _offer.is_empty():
		return
	_game.finish_saving()   # (no save still being written over it)
	var path := _game.save_path
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, path + BEFORE_CLOUD)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(_offer_text)
	f.close()
	decided = true
	uploaded_at = int(_offer["saved_at"])
	_offer = {}
	_offer_text = ""
	_game.open_saved_farm()
	_game.message.emit(tr("CLOUD_LOADED"))
	state_changed.emit()


## The player kept this phone's farm: it goes up over the cloud's.
func keep_local() -> void:
	_offer = {}
	_offer_text = ""
	decided = true
	upload()


## Sends this phone's save up when it changed since it last went up (and the start's comparison is done).
func upload() -> void:
	if not signed_in or not decided or _plugin == null or not FileAccess.file_exists(_game.save_path):
		return
	if _game.in_showcase():
		return
	var mtime := FileAccess.get_modified_time(_game.save_path)
	if mtime == _sent_mtime:
		return
	var text := FileAccess.get_file_as_string(_game.save_path)
	var data: Variant = JSON.parse_string(text)
	if not data is Dictionary:
		return
	_sent_mtime = mtime
	uploaded_at = int((data as Dictionary).get("saved_at", 0))
	var words := tr("CLOUD_DESCRIPTION") % _game.level()
	_plugin.call("saveGame", SNAPSHOT, words, pack(text), 0, int((data as Dictionary).get("xp", 0)))   # not-ui


## The save's text as the bytes that go up: gzipped, then base64 (plain ASCII: safe through the plugin's JSON).
static func pack(text: String) -> PackedByteArray:
	var zipped := text.to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP)
	return Marshalls.raw_to_base64(zipped).to_ascii_buffer()


## Bytes that came down (as the plugin hands them over: a list of numbers, maybe signed) back to the save's text;
## "" when they are not one.
static func unpack(content: Variant) -> String:
	var bytes := PackedByteArray()
	if content is PackedByteArray:
		bytes = content
	elif content is Array:
		for v: Variant in content:
			bytes.append((int(v) + 256) % 256)
	var text := bytes.get_string_from_ascii()
	if text.length() < 4 or text.length() % 4 != 0 or not base64_rx.search(text):
		return ""   # (not what pack made: never handed to the decoder, which complains)
	var zipped := Marshalls.base64_to_raw(text)
	if zipped.is_empty():
		return ""
	return zipped.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP).get_string_from_utf8()


## The level `xp` is on today's table.
func level_of(xp: int) -> int:
	var lvl := 1
	while xp >= _game.xp_for_level(lvl + 1):
		lvl += 1
	return lvl


func _local_save() -> Dictionary:
	return DataFile.read_optional(_game.save_path)
