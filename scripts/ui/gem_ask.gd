class_name GemAsk
extends RefCounted
## Asking before gems are spent (docs/QOL.md, 1): every control that spends gems takes two taps, the first arms
## it ("Confirm", the gem meter showing what would be left), the second spends while it is still armed. One
## control is armed at a time; it disarms when its time is up, when another is armed, or when it leaves the
## screen. Which spends ask: `asks`. Buttons ask through `on_press`; anything else (a card in a list) through
## `tap` with a key of its own and its own look.

const SETTINGS := "gems"            # not-ui (the player's settings section)
const ASK_KEY := "ask"              # not-ui
const GUARDED := &"gem_ask"         # not-ui (meta: this button asks before it spends)
const WORDS := &"gem_ask_words"     # not-ui (meta: the words an armed button had)
const PRICE_ROW := "Price"          # not-ui (UiKit.priced's row of words, gem and number)

static var _key := ""               # the armed control's key ("" when none is)
static var _gen := 0                # which arming the running timer belongs to
static var _hide := Callable()      # puts the armed control's look back


## Whether the player wants every gem spend asked (Settings, Farm; on from the start).
static func wanted() -> bool:
	return bool(PlayerSettings.value(SETTINGS, ASK_KEY, true))


static func set_wanted(on: bool) -> void:
	PlayerSettings.keep(SETTINGS, {ASK_KEY: on})


## Whether a spend of `gems` asks for a second tap: at least gems.ask_from, and either the player wants it or it
## is at least gems.ask_always_from (a big spend always asks).
static func asks(gems: int) -> bool:
	if gems < maxi(1, Balance.i("gems.ask_from")):
		return false
	return wanted() or gems >= Balance.i("gems.ask_always_from")


## Whether the control known as `key` is armed now.
static func is_armed(key: String) -> bool:
	return _key != "" and _key == key


## A tap on the control known as `key` that would spend `gems`: true when the spend goes ahead now (it doesn't
## ask, or `key` was armed), false when this tap armed it (`show` gives it its armed look, `hide` takes it away).
static func tap(key: String, gems: int, show := Callable(), hide := Callable()) -> bool:
	if not asks(gems) or is_armed(key):
		disarm()
		return true
	disarm()
	_key = key
	_gen += 1
	_hide = hide
	if show.is_valid():
		show.call()
	Feedback.moment("gem_ask")
	Game.gem_ask.emit(gems)
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		var gen := _gen
		tree.create_timer(Balance.f("gems.ask_seconds")).timeout.connect(func() -> void:
			if _gen == gen:
				disarm())
	return false


## Puts the armed control back as it was; nothing is armed after.
static func disarm() -> void:
	if _key == "":
		return
	_key = ""
	_gen += 1
	var hide := _hide
	_hide = Callable()
	if hide.is_valid():
		hide.call()
	Game.gem_ask.emit(0)


## Button `b` spends `gems` (a number, a Callable giving what this press would spend now, 0 for none, or by
## default the price UiKit.priced put on it):
## `do` runs on a press that asks no more. A UiKit.priced button shows "Confirm" in its words; any other its
## words become "Confirm: N gems". Returns `b`.
static func on_press(b: BaseButton, do: Callable, gems: Variant = null) -> BaseButton:
	b.set_meta(GUARDED, true)
	var key := "button:%d" % b.get_instance_id()   # not-ui (a key)
	b.pressed.connect(func() -> void:
		var n := int(gems.call()) if gems is Callable else int(b.get_meta(&"price", 0)) if gems == null else int(gems)
		if tap(key, n, func() -> void: _look(b, n, true), func() -> void: _look(b, n, false)):
			do.call())
	b.tree_exiting.connect(func() -> void:
		if is_armed(key):
			disarm())
	return b


## An armed button's look, or its own again.
static func _look(b: BaseButton, gems: int, armed: bool) -> void:
	if not is_instance_valid(b):
		return
	var row := b.get_node_or_null(PRICE_ROW)
	var said: Label = row.get_child(0) as Label if row != null and row.get_child_count() > 0 else null
	if armed:
		if said != null:
			b.set_meta(WORDS, [said.text, said.visible])
			said.text = UiTheme.tidy(TranslationServer.translate("GEM_CONFIRM"))
			said.visible = true
		elif b is Button:
			b.set_meta(WORDS, (b as Button).text)
			(b as Button).text = UiTheme.tidy(TranslationServer.translate("GEM_CONFIRM_PRICE") % UiTheme.number(gems))
		UiFx.pulse(b)
	elif b.has_meta(WORDS):
		var was: Variant = b.get_meta(WORDS)
		b.remove_meta(WORDS)
		if said != null and was is Array:
			said.text = str(was[0])
			said.visible = bool(was[1])
		elif b is Button:
			(b as Button).text = str(was)
