class_name CardList
extends Control
## A list of cards that scales to any number of items (our own engineering): it is as tall as all its items, but
## only the ones in view (and a row either side) exist, reused as the list scrolls. Two shapes:
## - a grid of item cards (`make`): light CardFaces, one node each that draws itself; a face is worked out only for
##   a card on screen (`face_of`), and so is its picture (`picture_of`, ItemIcons.of: loaded when first seen);
## - rows (`rows`): one full-width row per item, flat, a thin line between them (no box round each), made by
##   `row_make` once per row on screen and filled for whichever item it shows (`row_fill`); or the same as roomy cards,
##   a few across, with a gap between them and no line (`tiles`: the inbox, Collections, Ribbons).
## `refresh` fills what is on screen again in place (coins changed, an item was bought); `set_ids` when the list
## itself changes (the inbox).
## Search (docs/SEARCH.md): once it holds `from_items` things (data/search.json) a list puts a `SearchBar` over
## itself; `search_menu` names its chips and recent searches ("" turns it off), `search_pool` is searched
## instead of its own ids (the Market: every shelf), `search_words` how a row is found (cards are found by their
## item's words, ItemSearch.words_of, or their card's name).
## Every menu of cards or lines is one: the Market, seeds, the Barn, Collections, Ribbons, the inbox, a building's
## recipes.

const SPARE_ROWS := 1     # rows kept ready above and below the view
const ROW_GUESS := 64.0   # a row's height until the first row on screen is measured
const OPENING_FRAMES := 2  # laid out again this soon after its cards began to pop in, they begin again
const DIVIDER := 1.0      # the line between rows, px
const TILES_A_FRAME := 2  # cards with parts of their own made in one frame: the rest follow, a frame each two

var ids: Array[String] = []        # the ids shown now (all of them, or what a search found)
var all_ids: Array[String] = []    # every id the list holds
var search_menu := "list"          # its chips and recent searches (data/search.json); "" for no search
var search_pool: Array[String] = []   # searched instead of all_ids (the Market's every shelf)
var search_words: Callable         # (id) -> {name, more}: how a thing is found (rows; cards default to their item)
var search_bar: SearchBar
var search_face_of: Callable       # (id) -> face, for what a search found (pool items of other shelves); else face_of
var search_on_tap: Callable        # (id) -> void, the same for a tap; else on_tap
var face_of: Callable      # grid: (id) -> the card's face (CardFace)
var on_tap: Callable       # grid: (id) -> void
var picture_of: Callable   # grid: (id) -> Texture2D
var row_make: Callable     # rows: () -> Control
var row_fill: Callable     # rows: (row, id) -> void

var columns := 1
var tiled := false         # rows that are cards standing apart, `columns` across
var _most_across := 1      # tiles: at most so many across..
var _tile_wide := 0.0      # ..each at least this wide
var _scroll: ScrollContainer
var _shown := {}           # index -> its card or row
var _searching := false    # showing what a search found
var _spare: Array[Control] = []
var _due := false
var _popped_at := -1       # the frame its first cards began to pop in (-1: none did)
var _pop := false          # the panel is opening: the first cards pop in (UiFx)
var _row_high := 0.0       # rows: the tallest row measured so far
var _card_high := 0.0      # cards: the tallest face measured so far (at least the theme's card height)


## A grid of cards for the `list` ids, for a panel on a screen `view_width` wide.
static func make(list: Array[String], face: Callable, tap: Callable, view_width: float,
		picture := Callable(ItemIcons, "of")) -> CardList:
	var cl := _new_list(list)
	cl.face_of = face
	cl.on_tap = tap
	cl.picture_of = picture
	var room := BookPanel.width_for(view_width) - 2.0 * UiTheme.size("book_margin") - UiTheme.size("scroll_bar")
	cl._set_columns(room)
	return cl


## Rows for the `list` ids: `make_row` () -> a row, `fill` (row, id) shows an item on it.
static func rows(list: Array[String], make_row: Callable, fill: Callable) -> CardList:
	var cl := _new_list(list)
	cl.row_make = make_row
	cl.row_fill = fill
	cl._row_high = ROW_GUESS
	cl._size_to_ids()
	return cl


## Cards of any make, at most `most` across and each at least `wide` px: `make_tile` () -> a card, `fill` (card, id).
static func tiles(list: Array[String], make_tile: Callable, fill: Callable, most: int, wide: float) -> CardList:
	var cl := rows(list, make_tile, fill)
	cl.tiled = true
	cl._most_across = most
	cl._tile_wide = wide
	return cl


static func _new_list(list: Array[String]) -> CardList:
	var cl := CardList.new()
	cl.ids = list
	cl.all_ids = list
	cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cl.mouse_filter = Control.MOUSE_FILTER_PASS
	cl._pop = UiFx.pop_next
	return cl


func _ready() -> void:
	# Anything between here and the scroll moving (a page above leaving, a strip opening) moves what is in view.
	var up := get_parent()
	while up != null and not up is ScrollContainer:
		if up is Control:
			(up as Control).item_rect_changed.connect(_later)
		up = up.get_parent()
	_scroll = up as ScrollContainer
	if _scroll != null:
		_scroll.get_v_scroll_bar().value_changed.connect(func(_v: float) -> void: _later())
		_scroll.resized.connect(_later)
	_offer_search.call_deferred()
	resized.connect(func() -> void:
		if size.x > 0.0 and not _is_rows():
			_set_columns(size.x)
		elif tiled:
			_set_tiles()
		elif _is_rows():
			for k: int in _shown:
				(_shown[k] as Control).size.x = size.x
		_later())
	item_rect_changed.connect(_later)
	visibility_changed.connect(_later)
	_later()


## Everything on screen is filled again (faces and pictures read again), in place.
func refresh() -> void:
	for k: int in _shown:
		_fill(_shown[k], k)   # (tiles too: those on screen, a handful)
	queue_redraw()


## The list itself changed (an inbox line taken): the new `list`, laid out again; rows are kept and refilled; a
## search going on looks again.
func set_ids(list: Array[String]) -> void:
	if tiled and list == ids and list == all_ids:
		return   # (the same things: nothing to lay out)
	all_ids = list
	if search_bar != null and search_bar.searching():
		search_bar.reapply()
		return
	show_ids(list)


## Shows `list` (a search's results, `found`, or all again), laid out from the top; the cards are reused.
func show_ids(list: Array[String], found := false) -> void:
	ids = list
	_searching = found
	for k: int in _shown.keys():
		_put_away(k)
	_size_to_ids()
	_later()


## Card `id`'s face: a search's own for what it found, else the list's.
func face(id: String) -> Dictionary:
	return search_face_of.call(id) if _searching and search_face_of.is_valid() else face_of.call(id)


## A tap on card `id`: a search's own for what it found, else the list's.
func tap(id: String) -> void:
	if _searching and search_on_tap.is_valid():
		search_on_tap.call(id)
	elif on_tap.is_valid():
		on_tap.call(id)


## The ids a search looks among: the pool when given, else the list's own.
func searched() -> Array[String]:
	return search_pool if not search_pool.is_empty() else all_ids


## How thing `id` is found: `search_words`, else its item's words, else its card's name and line.
func words_of_card(id: String) -> Dictionary:
	if search_words.is_valid():
		return search_words.call(id)
	var w := ItemSearch.words_of(id)
	if w.is_empty() and (face_of.is_valid() or search_face_of.is_valid()):
		var f: Dictionary = search_face_of.call(id) if search_face_of.is_valid() else face_of.call(id)
		w = {"name": str(f.get("name", "")), "more": str(f.get("line", ""))}
	return w


## Puts a search field over the list when it holds enough to need one (once).
func _offer_search() -> void:
	if search_bar != null or search_menu == "" or searched().size() < ItemSearch.rule("from_items"):
		return
	var page := get_parent()
	if page == null:
		return
	search_bar = SearchBar.new(self, search_menu)
	page.add_child(search_bar)
	page.move_child(search_bar, get_index())


## The same as tapping the card of `id`, whether it is on screen or not (tests, and a list that is searched).
func press(id: String) -> void:
	tap(id)


## The cards (or rows) on screen now.
func shown() -> Array:
	var out: Array = []
	for k: int in _shown:
		out.append(_shown[k])
	return out


## Scrolls the list so the card of `id` is in view (Show me); false when the list does not hold it.
func bring_into_view(id: String) -> bool:
	var k := ids.find(id)
	if k < 0:
		return false
	if _scroll != null:
		_scroll.scroll_vertical = int(floorf(k / float(columns)) * step().y)
	return true


## The card (or row) showing `id` now, or null when it is not on screen.
func card_of(id: String) -> Control:
	for k: int in _shown:
		var c: Control = _shown[k]
		if str(c.get_meta(&"id", "")) == id:
			return c
	return null


## The size of one place in the list with the gap after it.
func step() -> Vector2:
	var gap := UiTheme.size("hud_gap")
	if tiled:
		return Vector2((size.x + gap) / columns, _row_high + gap)
	if _is_rows():
		return Vector2(size.x, _row_high + DIVIDER)
	return Vector2(UiTheme.size("card_width") + gap, maxf(_card_high, UiTheme.size("card_icon")
		+ UiTheme.size("card_words")) + gap)


func _is_rows() -> bool:
	return row_make.is_valid()


func _set_columns(room: float) -> void:
	var cols := maxi(1, floori((room + UiTheme.size("hud_gap")) / step().x))
	if cols == columns and custom_minimum_size.y > 0.0:
		return
	columns = cols
	_size_to_ids()
	for k: int in _shown.keys():
		_put_away(k)


## Tiles take the width there is: as many across as fit, laid out again when it changes.
func _set_tiles() -> void:
	var gap := UiTheme.size("hud_gap")
	var across := clampi(floori((size.x + gap) / (_tile_wide + gap)), 1, _most_across)
	if across != columns:
		columns = across
		for k: int in _shown.keys():
			_put_away(k)
	for k: int in _shown:   # (only a little wider or narrower, a scroll bar come or gone: moved, not made again)
		var card: Control = _shown[k]
		card.size.x = step().x - gap
		card.position.x = (k % columns) * step().x
	_size_to_ids()


## The room after a row: a line's between rows, a gap's between cards.
func _between() -> float:
	return DIVIDER if _is_rows() and not tiled else UiTheme.size("hud_gap")


func _size_to_ids() -> void:
	var count := ceili(ids.size() / float(columns))
	var gap := 0.0 if _is_rows() and not tiled else UiTheme.size("hud_gap")
	custom_minimum_size.y = maxf(0.0, count * step().y - gap)


func _later() -> void:
	if not _due:
		_due = true
		_lay_out.call_deferred()


## The rest of the cards in view, next frame.
func _later_frame() -> void:
	if not get_tree().process_frame.is_connected(_later):
		get_tree().process_frame.connect(_later, CONNECT_ONE_SHOT)


## Puts cards on the rows in view and takes them off the rest.
func _lay_out() -> void:
	_due = false
	if not is_inside_tree() or not is_visible_in_tree():
		return
	var count := ceili(ids.size() / float(columns))
	var first := 0
	var last := count - 1
	if _scroll != null:
		var top := _scroll.scroll_vertical - _top_in_scroll()
		first = maxi(0, floori(top / step().y) - SPARE_ROWS)
		last = mini(count - 1, floori((top + _scroll.size.y) / step().y) + SPARE_ROWS)
	var lo := first * columns
	var hi := mini(ids.size() - 1, (last + 1) * columns - 1)
	for k: int in _shown.keys():
		if k < lo or k > hi:
			_put_away(k)
	var wide := 0.0 if _is_rows() else maxf(0.0, (size.x - (columns * step().x - UiTheme.size("hud_gap"))) / 2.0)
	if _pop:
		_popped_at = Engine.get_process_frames()
	# (laid out again as it opens, its width just known: its cards change places, and pop in anew, first to last)
	var pops := _popped_at >= 0 and Engine.get_process_frames() - _popped_at <= OPENING_FRAMES
	var order := _shown.size() if tiled else 0
	var taller := false
	var made := 0
	for k in range(lo, hi + 1):
		if _shown.has(k):
			continue
		if tiled and made >= TILES_A_FRAME:   # (the rest next frame: a page of them at once was a stutter)
			_later_frame()
			break
		made += 1
		var card: Control = _spare.pop_back() if not _spare.is_empty() else _new_card()
		card.position = Vector2(wide + (k % columns) * step().x, floorf(k / float(columns)) * step().y)
		card.scale = Vector2.ONE
		card.visible = true
		_shown[k] = card
		if _is_rows():
			# (a wrapping line needs its width before it is measured)
			card.size.x = step().x - (UiTheme.size("hud_gap") if tiled else 0.0)
		_fill(card, k)
		if _is_rows():
			var need := card.get_combined_minimum_size().y
			if need > _row_high:
				_row_high = need
				taller = true
			card.size.y = _row_high
		else:   # (a face taller than the cards so far: every card takes its height, as rows do)
			var high := step().y - UiTheme.size("hud_gap")
			var need_card := (card as CardFace).needed_height()
			if need_card > high + 0.5:
				_card_high = need_card
				taller = true
			card.size.y = maxf(high, need_card)
		if pops:
			UiFx.pop_now(card, order)
			order += 1
	_pop = _pop and tiled and _shown.size() <= hi - lo
	if taller:   # (a row was taller than thought: every row takes its height)
		_size_to_ids()
		for k: int in _shown:
			var row: Control = _shown[k]
			row.position.y = floorf(k / float(columns)) * step().y
			row.size.y = step().y - _between()
		_later()
	queue_redraw()


## The thin line between rows.
func _draw() -> void:
	if not _is_rows() or tiled:
		return
	var line := UiTheme.color("divider")
	for k: int in _shown:
		if k < ids.size() - 1:
			var y := (k + 1) * step().y - DIVIDER / 2.0
			draw_line(Vector2(0, y), Vector2(size.x, y), line, DIVIDER)


func _fill(card: Control, k: int) -> void:
	card.set_meta(&"id", ids[k])
	if _is_rows():
		row_fill.call(card, ids[k])
	else:
		(card as CardFace).show_face(ids[k], face(ids[k]), picture_of.call(ids[k]))


func _new_card() -> Control:
	var card: Control
	if _is_rows():
		card = row_make.call()
	else:
		var face := CardFace.new()
		face.pressed.connect(func() -> void: tap(face.id))
		card = face
	add_child(card)
	return card


func _put_away(k: int) -> void:
	var card: Control = _shown[k]
	_shown.erase(k)
	card.visible = false
	_spare.append(card)


## Puts `content` on a reused `row` in place of what it showed (a row filled by building its few parts again: only
## rows on screen are ever filled). Old parts leave at once so the row measures only the new.
static func refill(row: Control, content: Control) -> void:
	for c in row.get_children():
		row.remove_child(c)
		c.queue_free()
	row.add_child(content)


## How far down the scrolling content this list starts.
func _top_in_scroll() -> float:
	var y := 0.0
	var n: Control = self
	while n != null and n.get_parent() != _scroll:
		y += n.position.y
		n = n.get_parent() as Control
	return y
