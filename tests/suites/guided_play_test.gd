extends TestSuite
## A player who only follows the arrow and taps Next (owner, 28 Nov: "check the game the way I play it"): real
## touches from a new farm to the end of the guided start; anything that leaves him with nothing to tap is a gap.
## Run it with a renderer on a phone's shape to see it as he does (it caught the inbox's Place off the panel's
## edge, the chicken dropped back by Place's own tap, the arrow on grass behind the Hay Bale, 28 Nov):
##   GUIDE_SHOTS=/tmp/shots xvfb-run -s "-screen 0 1600x720x24" godot --rendering-method gl_compatibility \
##     --resolution 1600x720 --path . res://tests/run_tests.tscn -- --only=guided_play

const FLAT_TURNS := 8   # turns with nothing moving before the days player waits an hour

var gaps: Array[String] = []
var _was := ""
var _turn := 0
var _flat := 0
var _last_act := ""
var _act_repeats := 0


func _tap(screen_canvas: Vector2, hold := 0.0, drag_to := Vector2.INF) -> void:
	var tf := get_viewport().get_final_transform()
	var e := InputEventScreenTouch.new()
	e.pressed = true
	e.position = tf * screen_canvas
	Input.parse_input_event(e)
	await get_tree().process_frame
	if hold > 0.0:
		await get_tree().create_timer(hold).timeout
	var end := screen_canvas
	if drag_to != Vector2.INF:
		for i in 8:
			var p := screen_canvas.lerp(drag_to, (i + 1) / 8.0)
			var d := InputEventScreenDrag.new()
			d.position = tf * p
			d.relative = tf.basis_xform((drag_to - screen_canvas) / 8.0)
			Input.parse_input_event(d)
			await get_tree().process_frame
		end = drag_to
	e = InputEventScreenTouch.new()
	e.pressed = false
	e.position = tf * end
	Input.parse_input_event(e)
	await get_tree().process_frame
	await get_tree().process_frame


func _gap(s: String) -> void:
	if not gaps.has(s):
		gaps.append(s)
		print("GAP ", s)


func test_669_a_player_who_only_follows_the_arrow_finishes_the_guided_start() -> void:
	Game.saving_enabled = false
	Game.starter_scenery = true   # (the farm a new player really sees: its lane, rail and yard)
	Game.reset_game()
	Game.starter_scenery = false
	Game.player.introduced = true   # (the first screen is its own test, hud_goals_test: here the guide from there)
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	for i in 10:
		await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var grid: FarmGrid = main.get("grid")
	var cam: FarmCamera = main.get("camera")
	var view := get_viewport().get_visible_rect()
	var last_step := -1
	var still := 0
	for it in 500:
		if not HudGuide.guiding():
			break
		var step := int(Game.goals.chain_step.get(HudGuide.CHAIN, -1))
		if step != last_step:
			print("STEP ", step + 1, " ", HudGoals.say_of(HudGuide.KEY), " at iteration ", it, " minute ", Game.skipped / 60)
			last_step = step
			still = 0
		still += 1
		_shot("s%02d_%03d" % [step + 1, it])
		if still > 60:
			_gap("stuck at step %d: %s (tasks %s %s)" % [step + 1, HudGoals.say_of(HudGuide.KEY),
				Game.goals.tasks_of(HudGuide.KEY), Game.goals.progress_of(HudGuide.KEY)])
			break
		var arrows := hud.find_children("*", "GuideArrow", true, false)
		var target := Vector2.INF
		if not arrows.is_empty() and (arrows[0] as GuideArrow).target.is_valid():
			target = (arrows[0] as GuideArrow).target.call()
		var pops := get_tree().root.find_children("*", "LevelUpPopup", true, false)
		pops.append_array(get_tree().root.find_children("*", "RevealCard", true, false))
		pops.append_array(get_tree().root.find_children("*", "FarmPostcard", true, false))
		pops = pops.filter(func(pp: Node) -> bool: return (pp as Control).is_visible_in_tree() and UiFx.is_open(pp))
		for card: Node in _cards():   # (a moment's card or the login board: its button, as a player)
			pops.append(card)
		if not pops.is_empty() or (Game.modal_open and not hud.book.visible and not hud.stall_up()):   # (a card)
			var shut := false
			var btns := []
			for pp in pops:
				if (pp as Control).is_visible_in_tree():
					btns.append_array(pp.find_children("*", "Button", true, false))
			for c in btns:
				var bt := c as Button
				if bt.is_visible_in_tree():
					print("  closing popup via ", bt.text)
					await _tap(bt.get_global_rect().get_center())
					shut = true
					break
			if not shut:
				await _tap(view.get_center())
			await get_tree().create_timer(0.8).timeout
			continue
		if hud.book.visible:
			var next := hud.book.find_child("GuideNext", true, false) as Control
			if next != null:
				await _tap(next.get_global_rect().get_center())
				await get_tree().create_timer(0.5).timeout
				continue
			if target != Vector2.INF and view.has_point(target):
				await _tap(target + Vector2(0, 14))
				await get_tree().create_timer(0.5).timeout
				continue
			await get_tree().create_timer(HudGuide.POINT_EVERY + 0.3).timeout
			if not hud.find_children("*", "GuideArrow", true, false).is_empty():
				continue
			var ids := []
			for c in hud.find_children("*", "CardList", true, false):
				if (c as CardList).is_visible_in_tree():
					ids.append((c as CardList).ids.slice(0, 6))
			_gap("step %d: a panel (%s) is open and nothing points in it (task %s, lists %s)" % [step + 1,
				hud.book.get("_title").text, hud.guide.current_task(), ids])
			hud.book.close_panel()
			await get_tree().create_timer(0.5).timeout
			continue
		if hud.stall_up():   # (the Market: its card, then its Buy)
			await get_tree().create_timer(HudGuide.POINT_EVERY + 0.3).timeout   # (the guide looks again, then points)
			if hud.find_children("*", "GuideArrow", true, false).size() > 0:
				target = (hud.find_children("*", "GuideArrow", true, false)[0] as GuideArrow).target.call()
			if target != Vector2.INF and view.has_point(target):
				await _tap(target + Vector2(0, 14))
				await get_tree().create_timer(0.5).timeout
				continue
			_gap("step %d: the Market is open and nothing points in it (task %s)" % [step + 1,
				hud.guide.current_task()])
			hud.stall().close()
			await get_tree().create_timer(0.5).timeout
			continue
		if hud.sheet != null and hud.sheet.is_open():
			if target != Vector2.INF and view.has_point(target):
				await _tap(target + Vector2(0, 14))
				await get_tree().create_timer(0.5).timeout
				continue
			_gap("step %d: a building's sheet is open and nothing points in it" % (step + 1))
			hud.sheet.call("close")
			await get_tree().create_timer(0.5).timeout
			continue
		if grid.carrying_soon != "":   # (its file being read: the hand fills in a moment)
			await get_tree().create_timer(0.3).timeout
			continue
		if not grid.placing.is_empty():
			var id := str(grid.placing.get("item", ""))
			var placed := false
			for r in range(4, Game.farm_size - 4):
				for c in range(4, Game.farm_size - 4):
					if Game.can_place(id, r, c):
						var fp := Game.footprint(id)
						# (the tile under the finger, as Placement centres the footprint on it)
						var cs := grid.corners_of(r + int(fp.y / 2.0), c + int(fp.x / 2.0), 1, 1)
						var mid: Vector2 = (cs[0] + cs[2]) / 2.0
						cam.snap(grid.to_global(mid), cam.target_zoom)
						await get_tree().process_frame
						await get_tree().process_frame
						await _tap(grid.to_screen(mid))
						placed = true
						break
				if placed:
					break
			await get_tree().create_timer(0.5).timeout
			continue
		if target == Vector2.INF:
			Game.debug_skip(60)   # (waiting: crops grow)
			await get_tree().create_timer(HudGuide.POINT_EVERY + 0.2).timeout
			continue
		if not view.grow(-20).has_point(target):
			var world := grid.get_canvas_transform().affine_inverse() * target
			cam.snap(world, cam.target_zoom)
			await get_tree().process_frame
			await get_tree().process_frame
			continue
		var task := hud.guide.current_task()
		if str(task.get("do", "")) == "move":
			await _tap(target + Vector2(0, 14), 0.7, _open_grass(grid, view, target))   # (dropped where there is room)
		else:
			await _tap(target + Vector2(0, 14))
		await get_tree().create_timer(0.4).timeout
	_check(not HudGuide.guiding(), "a player who only follows the arrow and taps Next finishes the guided start: %s"
		% [gaps])
	print("END guiding ", HudGuide.guiding(), " step ", int(Game.goals.chain_step.get(HudGuide.CHAIN, -1)) + 1,
		" minute ", Game.skipped / 60, " level ", Game.level(), " coins ", Game.coins)
	var days := int(OS.get_environment("PLAY_DAYS"))
	if days > 0 and not HudGuide.guiding():
		await _play_days(days, hud, grid, cam, view)
	var to_level := int(OS.get_environment("PLAY_TO_LEVEL"))
	if to_level > 0 and not HudGuide.guiding():
		await _play_visits(to_level, int(OS.get_environment("PLAY_VISITS")), hud, grid, cam, view)
	for g in gaps:
		print("GAPLIST ", g)
	main.queue_free()
	await get_tree().process_frame


## The middle of the open tile nearest to `from` on the screen that a finger dragging a small thing would let go on.
func _open_grass(grid: FarmGrid, view: Rect2, from: Vector2) -> Vector2:
	var best := from + Vector2(120, 74)
	var least := INF
	for i in Game.plots.size():
		if Game.on_farm(i) and Game.can_place("hay_bale", GameState.row_of(i), GameState.col_of(i)):
			var at: Vector2 = grid.to_screen(grid.center_of(i))
			var far := at.distance_to(from)
			if far > 60.0 and far < least and view.grow(-90).has_point(at):   # (not the tile it is on)
				best = at
				least = far
	return best


## After the guided start (PLAY_DAYS=<n>: too long for every push): a player who opens his goals, taps Show me
## and follows the arrow, collects what is done and waits when there is nothing to do, for n days. Every place
## where Show me or the arrow leaves him with nothing to tap is a gap; each day's level, coins and goals print.
func _play_days(days: int, hud: FarmHud, grid: FarmGrid, cam: FarmCamera, view: Rect2) -> void:
	var start := Game.skipped
	var done_goals := 0
	var tried := {}   # goal key -> times Show me was tried with no arrow
	var day := 0
	for it in 4000:
		if Game.skipped - start >= days * 86400:
			break
		var d := (Game.skipped - start) / 86400
		if d != day:
			day = d
			print("DAY ", day, " level ", Game.level(), " coins ", Game.coins, " goals done ", done_goals,
				" open ", Game.goals.open_keys())
		_shot("d%d_%04d" % [day + 1, it])
		# Nothing moved for a while (pointed at a thing not ready yet, as Show me then says): a player waits.
		var now := "%s %d %d %d" % [Game.goals.open_keys().map(func(k: String) -> Array: return Game.goals.progress_of(k)),
			Game.coins, Game.xp, Game.objects.size()]
		if now == _was:
			_flat += 1
			if _flat >= FLAT_TURNS:
				Game.debug_skip(3600)
				_flat = 0
		else:
			_was = now
			_flat = 0
		if await _close_popups(hud, view):
			continue
		var target := _arrow_target(hud)
		if hud.book.visible or (hud.sheet != null and hud.sheet.is_open()):
			if target != Vector2.INF and view.has_point(target):
				await _tap(target + Vector2(0, 14))
			else:
				if hud.book.visible:
					hud.book.close_panel()
				else:
					hud.sheet.call("close")
			await get_tree().create_timer(0.5).timeout
			continue
		if grid.carrying_soon != "":
			await get_tree().create_timer(0.3).timeout
			continue
		if not grid.placing.is_empty():
			await _place(grid, cam)
			continue
		if bool(cam.get("_going")):   # (the view still on its way to what Show me found: a player waits for it)
			await get_tree().create_timer(0.3).timeout
			continue
		if target != Vector2.INF:
			if not view.grow(-20).has_point(target):
				cam.snap(grid.get_canvas_transform().affine_inverse() * target, cam.target_zoom)
				await get_tree().process_frame
				continue
			_act("arrow %s" % [_top_task(hud)])
			await _tap(target + Vector2(0, 14))
			await get_tree().create_timer(0.4).timeout
			continue
		if not Game.player.queue.is_empty():
			await get_tree().create_timer(0.5).timeout
			continue
		# Nothing pointed at: the goals, as a player opens them.
		var acted := false
		var keys := Game.goals.open_keys()
		_turn += 1   # (each goal in turn, as a player works on all of them, not the first only)
		keys = keys.slice(_turn % maxi(keys.size(), 1)) + keys.slice(0, _turn % maxi(keys.size(), 1))
		for key: String in keys:
			if Game.goals.is_done(key):
				hud.goals.collect(key)   # (the Collect button's own call)
				done_goals += 1
				print("  collected ", key)
				acted = true
				break
			if int(tried.get(key, 0)) >= 3:
				continue
			hud.goals.show_goal(key)
			await get_tree().create_timer(0.6).timeout
			var shows := hud.book.find_children("ShowMe", "Button", true, false).filter(
				func(b: Node) -> bool: return (b as Button).is_visible_in_tree() and not (b as Button).disabled)
			if shows.is_empty():
				hud.book.close_panel()
				tried[key] = int(tried.get(key, 0)) + 1
				continue
			_act("show me %s %s" % [key, Game.goals.progress_of(key)])
			await _tap((shows[0] as Control).get_global_rect().get_center())
			await get_tree().create_timer(HudGuide.POINT_EVERY).timeout
			if _arrow_target(hud) == Vector2.INF and not hud.book.visible and grid.placing.is_empty():
				tried[key] = int(tried.get(key, 0)) + 1
				if tried[key] == 3:
					_gap("day %d: Show me on %s (%s %s) never shows where to go" % [day + 1, key,
						Game.goals.tasks_of(key), Game.goals.progress_of(key)])
				continue
			acted = true
			break
		if not acted:
			tried.clear()   # (time passes: things ripen, money comes; try every goal again)
			Game.debug_skip(1800)
			await get_tree().create_timer(0.3).timeout
	print("DAYS END level ", Game.level(), " coins ", Game.coins, " goals done ", done_goals)




## Prints what the player does, a repeat counted instead of printed.
func _act(what: String) -> void:
	if what == _last_act:
		_act_repeats += 1
		if _act_repeats % 20 == 0:
			print("  ...", what, " x", _act_repeats)
			if _act_repeats >= 200:
				_gap("the same again and again: " + what)
		return
	_last_act = what
	_act_repeats = 0
	print("  ", what)


func _top_task(hud: FarmHud) -> String:
	var keys := Game.goals.open_keys()
	return "%s %s" % [keys.slice(0, 3), "" if keys.is_empty() else str(Game.goals.progress_of(keys[0]))]


## Visits until `to_level` (PLAY_TO_LEVEL, PLAY_VISITS a day: 3 engaged, 1 casual): each visit the player
## plays until nothing moves, then leaves until the next; on day 4 he is away two days. Each visit starts with what
## he finds (RETURN: ripe, withered, hungry, rusted, worn, inbox) and ends with what it took (VISIT: minutes of
## play, level, coins, goals done), so waits and penalties show as numbers.
func _play_visits(to_level: int, visits: int, hud: FarmHud, grid: FarmGrid, cam: FarmCamera, view: Rect2) -> void:
	visits = maxi(visits, 1)
	var start := Game.skipped
	var away_done := false
	var visit := 0
	while Game.level() < to_level and visit < 200:
		visit += 1
		var day := (Game.skipped - start) / 86400
		print("RETURN day %d visit %d: %s" % [day + 1, visit, _what_he_finds()])
		var turns := 0
		var coins_at := Game.coins
		_flat = 0
		_was = ""
		while turns < 400:
			turns += 1
			var moved := await _visit_turn(hud, grid, cam, view)
			if not moved and _flat >= FLAT_TURNS:
				break
		print("VISIT day %d: %d turns, level %d, coins %d (%+d), open goals %s" % [day + 1, turns, Game.level(),
			Game.coins, Game.coins - coins_at, Game.goals.open_keys()])
		var gap := 86400 / visits
		if not away_done and day >= 3:
			gap = 2 * 86400 + gap   # (two days away)
			away_done = true
			print("AWAY two days")
		Game.debug_skip(gap)
		await get_tree().create_timer(0.5).timeout
	print("REACHED level %d on day %d after %d visits" % [Game.level(), (Game.skipped - start) / 86400 + 1, visit])


## What a returning player finds on his farm.
func _what_he_finds() -> String:
	var ripe := 0
	var hungry := 0
	var rusted := 0
	var worn := 0
	for o: Dictionary in Game.objects:
		if Game.has_ready(o):
			ripe += 1
		if Game.feeds.is_hungry(o):
			hungry += 1
		if Game.wear.is_on() and Game.wear.vehicle_needs_repair(str(o["id"])):
			rusted += 1
		if Game.wear.is_on() and Game.wear.wears(o) and Game.wear.level_of(o) > 0:
			worn += 1
	return "ready %d, withered %d, hungry %d, rusted %d, worn %d, inbox %d, coins %d" % [ripe,
		Game.withered_count(), hungry, rusted, worn, Game.social.inbox.size(), Game.coins]


## One turn of a visit: closes a card, puts down what is in hand, follows the arrow, or opens a goal and taps its
## Show me (the days player's own turn). Returns whether something moved (goals, coins, XP, things on the farm).
func _visit_turn(hud: FarmHud, grid: FarmGrid, cam: FarmCamera, view: Rect2) -> bool:
	var before := "%s %d %d %d" % [Game.goals.open_keys().map(func(k: String) -> Array: return Game.goals.progress_of(k)),
		Game.coins, Game.xp, Game.objects.size()]
	if await _close_popups(hud, view):
		return true
	var target := _arrow_target(hud)
	if hud.book.visible or (hud.sheet != null and hud.sheet.is_open()):
		if target != Vector2.INF and view.has_point(target):
			await _tap(target + Vector2(0, 14))
		elif hud.book.visible:
			hud.book.close_panel()
		else:
			hud.sheet.call("close")
		await get_tree().create_timer(0.5).timeout
	elif grid.carrying_soon != "" or not Game.player.queue.is_empty():
		await get_tree().create_timer(0.4).timeout
	elif not grid.placing.is_empty():
		await _place(grid, cam)
	elif target != Vector2.INF:
		if not view.grow(-20).has_point(target):
			cam.snap(grid.get_canvas_transform().affine_inverse() * target, cam.target_zoom)
			await get_tree().process_frame
		else:
			await _tap(target + Vector2(0, 14))
			await get_tree().create_timer(0.4).timeout
	else:
		await _goal_turn(hud, grid)
	var after := "%s %d %d %d" % [Game.goals.open_keys().map(func(k: String) -> Array: return Game.goals.progress_of(k)),
		Game.coins, Game.xp, Game.objects.size()]
	_flat = 0 if after != before else _flat + 1
	return after != before


## Opens the next goal in turn: collects it if done, else taps its Show me.
func _goal_turn(hud: FarmHud, grid: FarmGrid) -> void:
	var keys := Game.goals.open_keys()
	if keys.is_empty():
		return
	_turn += 1
	var key: String = keys[_turn % keys.size()]
	if Game.goals.is_done(key):
		hud.goals.collect(key)
		print("  collected ", key)
		return
	hud.goals.show_goal(key)
	await get_tree().create_timer(0.6).timeout
	var shows := hud.book.find_children("ShowMe", "Button", true, false).filter(
		func(b: Node) -> bool: return (b as Button).is_visible_in_tree() and not (b as Button).disabled)
	if shows.is_empty():
		hud.book.close_panel()
		return
	await _tap((shows[0] as Control).get_global_rect().get_center())
	await get_tree().create_timer(HudGuide.POINT_EVERY).timeout


func _arrow_target(hud: FarmHud) -> Vector2:
	for a in hud.find_children("*", "GuideArrow", true, false):
		if (a as GuideArrow).target.is_valid():
			return (a as GuideArrow).target.call()
	return Vector2.INF


## Every moment card and login board up anywhere (one an earlier suite's interface left would hold the farm).
func _cards() -> Array[Node]:
	var out: Array[Node] = []
	for cls: String in ["HudMoments", "HudLogin"]:   # not-ui (class names)
		for n: Node in get_tree().root.find_children("*", cls, true, false):
			if (n.get_child(0) as Control).visible:
				out.append(n)
	return out


## A level-up card or a reveal up: closed by its own button. Whether one was.
func _close_popups(hud: FarmHud, view: Rect2) -> bool:
	var pops := get_tree().root.find_children("*", "LevelUpPopup", true, false)
	pops.append_array(get_tree().root.find_children("*", "RevealCard", true, false))
	pops.append_array(get_tree().root.find_children("*", "FarmPostcard", true, false))
	pops = pops.filter(func(pp: Node) -> bool: return (pp as Control).is_visible_in_tree() and UiFx.is_open(pp))
	for card: Node in _cards():   # (a moment's card or the login board: its button, as a player)
		pops.append(card)
	if pops.is_empty() and not (Game.modal_open and not hud.book.visible):
		return false
	for pp in pops:
		for c in pp.find_children("*", "Button", true, false):
			if (c as Button).is_visible_in_tree():
				await _tap((c as Button).get_global_rect().get_center())
				await get_tree().create_timer(0.8).timeout
				return true
	await _tap(view.get_center())
	await get_tree().create_timer(0.8).timeout
	return true


## The thing in hand put down on the first free spot (the finger on the tile Placement centres it on).
func _place(grid: FarmGrid, cam: FarmCamera) -> void:
	var id := str(grid.placing.get("item", ""))
	for r in Game.farm_size:
		for c in Game.farm_size:
			if Game.can_place(id, r, c):
				var fp := Game.footprint(id)
				var cs := grid.corners_of(r + int(fp.y / 2.0), c + int(fp.x / 2.0), 1, 1)
				var mid: Vector2 = (cs[0] + cs[2]) / 2.0
				cam.snap(grid.to_global(mid), cam.target_zoom)
				await get_tree().process_frame
				await get_tree().process_frame
				await _tap(grid.to_screen(mid))
				await get_tree().create_timer(0.5).timeout
				return
	_gap("no room on the farm for %s" % id)
	grid.cancel_placing()


## With GUIDE_SHOTS=<dir> set (and a renderer), a picture of every turn: how the guided start looks to a player.
func _shot(tag: String) -> void:
	var dir := OS.get_environment("GUIDE_SHOTS")
	if dir.is_empty() or DisplayServer.get_name() == "headless":
		return
	DirAccess.make_dir_recursive_absolute(dir)
	get_viewport().get_texture().get_image().save_png(dir.path_join(tag + ".png"))
