class_name UpdateCheck
extends Node
## A new build for testers who installed the APK themselves (owner, 28 Nov: "easier to just push an update than ask
## them to install a new version"): at start it reads the "Latest phone build" release's version.json and, when it
## names a newer build than this one (data/build.json, both written by CI from the run's number), the game offers
## "Update": the new APK downloads and Android installs it over this one, the farm kept. Never in a copy Google
## Play installed: Play updates those itself, and its rules forbid an app updating itself any other way. Android
## only; nothing when the build number is unknown (a build made outside CI) or the check fails.

signal newer(url: String)    # a newer build: the APK to open

const BUILD_FILE := "res://data/build.json"
const RELEASE := "https://github.com/aniket-patra-1998/farm-game/releases/download/apk-latest/"   # not-ui (a URL)
const VERSION_FILE := "version.json"   # not-ui (a file name)
const APKS := {"com.example.farmgame.debug": "farm-game-debug.apk",   # not-ui (a package -> its APK)
	"com.aniketpatra.barnlight": "barnlight-player.apk"}   # not-ui (a package -> its APK)
const PLAY := "com.android.vending"   # not-ui (Google Play's installer)
const WAIT_SECONDS := 20.0   # after the start, so the check never adds to the loading
const RUNTIME := "AndroidRuntime"   # not-ui (Godot's Android runtime plugin)
const REDIRECTS := 8         # GitHub's download goes through a redirect or two

var build := 0


## Made once by the game (Android only).
static func begin(game: Node) -> UpdateCheck:
	if OS.get_name() != "Android":   # not-ui
		return null
	var u := UpdateCheck.new()
	u.name = "UpdateCheck"   # not-ui (a node name)
	u.build = int((DataFile.read(BUILD_FILE) as Dictionary).get("build", 0))
	game.add_child(u)
	return u


func _ready() -> void:
	if build <= 0 or installed_by_play() or apk_url() == "":
		return
	await get_tree().create_timer(WAIT_SECONDS).timeout
	var http := HTTPRequest.new()
	http.max_redirects = REDIRECTS
	http.timeout = 15.0
	add_child(http)
	http.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
		http.queue_free()
		if is_newer(build_in(result, code, body), build):
			newer.emit(apk_url()))
	http.request(RELEASE + VERSION_FILE)


## The build number the release's answer names (0: the download failed, or the answer is not what CI writes).
static func build_in(result: int, code: int, body: PackedByteArray) -> int:
	if result != HTTPRequest.RESULT_SUCCESS or code != HTTPClient.RESPONSE_OK:
		return 0
	var json := JSON.new()   # (not parse_string: it logs an error, and a sign-in page's answer is not the game's fault)
	if json.parse(body.get_string_from_utf8()) != OK or not json.data is Dictionary:
		return 0
	var named: Variant = (json.data as Dictionary).get("build", 0)
	return int(named) if named is float or named is int or named is String else 0


## Whether `latest` is a newer build than `mine`.
static func is_newer(latest: int, mine: int) -> bool:
	return mine > 0 and latest > mine


## This app's APK on the release, by its package ("" for one CI doesn't make).
static func apk_url() -> String:
	var file := str(APKS.get(_package(), ""))
	return RELEASE + file if file != "" else ""


static func _package() -> String:
	var runtime: Object = Engine.get_singleton(RUNTIME) if Engine.has_singleton(RUNTIME) else null
	if runtime == null:
		return ""
	var activity: Object = runtime.call("getActivity")   # not-ui (a Java method)
	return str(activity.call("getPackageName")) if activity != null else ""   # not-ui (a Java method)


## Whether Google Play installed this copy (then Play updates it, and this check stays quiet). Unknown counts as
## Play: never an offer that might break Play's rules.
static func installed_by_play() -> bool:
	var runtime: Object = Engine.get_singleton(RUNTIME) if Engine.has_singleton(RUNTIME) else null
	if runtime == null:
		return true
	var activity: Object = runtime.call("getActivity")   # not-ui (a Java method)
	if activity == null:
		return true
	var pm: Object = activity.call("getPackageManager")   # not-ui (a Java method)
	if pm == null:
		return true
	var by: Variant = pm.call("getInstallerPackageName", activity.call("getPackageName"))   # not-ui (Java methods)
	return by != null and str(by) == PLAY
