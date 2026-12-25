extends Node
## Runs every rule test: each file in tests/suites/ is a TestSuite, and each of its test_ methods a test.
##
## In Godot: open tests/run_tests.tscn and press F6 (Run Current Scene). Results print in the Output panel.
## From a terminal or CI: godot --headless --path . res://tests/run_tests.tscn   (exit code 1 if anything fails)
##
## Every test builds its own throwaway farm with saving turned off, so your real save is never touched.
## A test that needs real frames (input, rendering) is a coroutine; the runner waits for it to finish.
##
## The run in pieces (tools/run_tests.sh puts them side by side; owner, 25 Dec): `-- --slow=skip` leaves the few
## tests of `SLOW` out and `--slow=only` runs just them; `--part=1/2` runs the first of two even shares of what is
## left, whole suites, always the same ones.

const SETTLE_FRAMES := 30   # frames given to work under way before quitting
const SUITES_DIR := "res://tests/suites"

## The tests that take more than half of the whole run (8 of 879, 25 Dec) -> about how many seconds each: sweeps
## of every screen, a played start, every save field. CI runs them on every pull request; the check before a push
## leaves them out (`tools/dev.sh slow` runs them here, before a push that changes what they hold).
const SLOW := {
	"test_775_on_every_screen_shape_no_panel_runs_off_is_cut_overlaps_or_is_too_small_to_touch": 138,
	"test_669_a_player_who_only_follows_the_arrow_finishes_the_guided_start": 96,
	"test_532_a_field_of_the_wrong_kind_never_loses_the_farm": 66,
	"test_735_every_menu_reads_whole_at_the_largest_text": 38,
	"test_380_every_menu_reads_whole_on_every_screen": 36,
	"test_691_every_menu_reads_whole_with_a_phones_text": 35,
	"test_443_no_loop_of_farm_actions_pays_coins_without_a_wait": 25,
	"test_827_a_list_made_again_by_a_tap_keeps_its_place": 11,
}


func _ready() -> void:
	Release.whole = true   # every system tested, whatever the release switches off (docs/V1.md)
	Season.active = false   # (the same in any month: season tests turn it on)
	Game.starter_scenery = false   # (an open farm for rule tests; the guided start's tests turn the layout on)
	BuildTimers.take_time = false   # (buildings built at once for rule tests; the build times' own test turns them on)
	Balance.remote_on = false   # (the file's numbers, whatever a phone or desktop fetched: Balance.REMOTE)
	Balance.reload()
	var tests := 0
	var checks := 0
	var failed := 0
	var failures: Array[String] = []
	var only := ""   # `-- --only=saving` runs just the suites whose file name contains it
	var slow := ""   # "skip", "only" or every test
	var paths := suite_paths()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
		elif arg.begins_with("--slow="):
			slow = arg.trim_prefix("--slow=")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--part="):
			var of := arg.trim_prefix("--part=").split("/")
			paths = share(int(of[0]), int(of[1]), slow)
	for path in paths:
		if only != "" and not _wanted(path, only):
			continue
		var script := load(path) as GDScript
		if script == null or not script.can_instantiate():
			failed += 1   # a suite that does not even parse is a failure, not a silent hang
			failures.append("%s: the suite could not be loaded" % path.get_file())
			print("FAIL  %s could not be loaded" % path.get_file())
			continue
		var suite := script.new() as TestSuite
		suite.name = path.get_file().get_basename()
		add_child(suite)
		for n in test_names(suite):
			if not in_run(n, slow):
				continue
			suite.current = n
			var before := suite.failures.size()
			# (each begins dry, by day, at noon: a test that runs the whole game leaves its weather of that moment, and a
			# duck that shelters from the rain then failed now and then)
			AnimalBehaviour.night = false
			AnimalBehaviour.rain = 0.0
			AnimalBehaviour.hour = 12.0
			await suite.call(n)
			var ok := suite.failures.size() == before
			tests += 1
			if not ok:
				failed += 1
			print("%s  %s/%s" % ["PASS" if ok else "FAIL", suite.name, n])
		checks += suite.checks
		failures.append_array(suite.failures)
		suite.queue_free()
	print("")
	for f in failures:
		print("  - " + f)
	print("%d tests, %d checks, %d failed" % [tests, checks, failed])
	if DisplayServer.get_name() == "headless":
		# Work still under way (a picture being read back from the GPU or styled) is let finish, so nothing it holds
		# is still in use when the engine shuts down (the log gate fails on that).
		Sound.silence()   # every sound let go while there are frames left for the audio thread to drop them
		for k in SETTLE_FRAMES:
			await get_tree().process_frame
		get_tree().quit(1 if failed > 0 else 0)


## Whether a suite file is named by `--only` (a few names, separated by commas, each part of a file name).
static func _wanted(path: String, only: String) -> bool:
	for part in only.split(","):
		if part != "" and path.contains(part):
			return true
	return false


## Whether test `n` is in a run with `--slow=` `slow`.
static func in_run(n: String, slow: String) -> bool:
	return slow == "" or SLOW.has(n) == (slow == "only")


## The suites of share `k` (from 1) of `n` even shares of a run, in name order: the heaviest suite first, each to
## the share with least in it so far. Every suite is in exactly one share.
static func share(k: int, n: int, slow: String) -> Array[String]:
	var weights := {}
	for path in suite_paths():
		weights[path] = _weight(path, slow)
	var by_weight := suite_paths()
	by_weight.sort_custom(func(a: String, b: String) -> bool:
		return a < b if weights[a] == weights[b] else weights[a] > weights[b])
	var load_of: Array[int] = []
	load_of.resize(n)
	var out: Array[String] = []
	for path in by_weight:
		var least := load_of.find(load_of.min())
		load_of[least] += int(weights[path])
		if least == k - 1:
			out.append(path)
	out.sort()
	return out


## About how long a suite takes beside the others: its slow tests' seconds, or (without them) how often it waits
## for a frame, which is what the rest of the time goes to.
static func _weight(path: String, slow: String) -> int:
	var text := FileAccess.get_file_as_string(path)
	if slow != "only":
		return 1 + text.count("await ")
	var seconds := 0
	for n: String in SLOW:
		if text.contains("func %s(" % n):
			seconds += int(SLOW[n])
	return seconds


## Every suite file, in name order.
static func suite_paths() -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(SUITES_DIR):
		if f.ends_with("_test.gd"):
			out.append(SUITES_DIR + "/" + f)
	out.sort()
	return out


static func test_names(suite: Object) -> Array[String]:
	var names: Array[String] = []
	for m in suite.get_method_list():
		var n: String = m["name"]
		if n.begins_with("test_"):
			names.append(n)
	names.sort()
	return names
