class_name HudTools
extends RefCounted
## The tool panel at the bottom right, FarmVille's way: seven icon tools on a wooden panel, the one in use lit.
## Select is in hand by default (our own touch: FarmVille opened on its arrow too, but kept a Move tool): a tap
## looks at a thing, collects it or opens its panel; a press and hold lifts anything to move it (FarmGrid), so
## there is no Move tool. Plow; Plant asks which seed (HudSeeds); Harvest gathers what is ready and never opens a
## panel; Fertilise; Store puts things in the Barn; Sell sells them (or clears a plot). The boosts
## (Fertilize All, Unwither, helpers) are used from the Barn, and a vehicle by tapping it, as in FarmVille.

## [tool id sent to the farm, icon, label key]
## (Store and Sell are on the thing's own bubble now: owner's pick, 2 Dec, Hay Day's and Township's way.)
## (Seeds last and largest, under the thumb in the corner: the owner's pick, 31 Dec.)
const TOOLS := [["hand", "arrow", "TOOL_SELECT"], ["plow", "hoe", "TOOL_PLOW"],
	["fertilize", "fertilizer", "TOOL_FERTILISE"], ["harvest", "basket", "TOOL_HARVEST"], ["plant", "seeds", "TOOL_PLANT"]]
const LARGEST := "plant"
const FIRST := "hand"            # in hand when the game opens: Select (tap to look and collect, hold to move)
const LEARN_USES := 5            # a tool's name shows under it until it has been picked this many times
const DOES_BOTH_SECONDS := 5.0   # how long the tag saying a seed in hand harvests and replants stays
const LEARNED := "learned"       # the player's settings section counting those picks (kept on the phone)

var hud: FarmHud
var panel: PanelContainer
var buttons := {}                # tool id -> Button
var _group := ButtonGroup.new()
var _both: PanelContainer        # "Harvest and replant", over the seed in hand (show_does_both)


func _init(owner: FarmHud) -> void:
	hud = owner


func build(root: Control) -> void:
	var margin := UiTheme.size("hud_margin")
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())   # (no strip behind: the tools float)
	panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_right = -margin
	panel.offset_bottom = -margin
	root.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	panel.add_child(row)
	for t: Array in TOOLS:
		var tile := UiKit.tile(str(t[1]), tr(str(t[2])), "", str(t[0]) == LARGEST)
		tile.alignment = BoxContainer.ALIGNMENT_END
		var b: Button = tile.get_meta("button")
		# (icons only: the name shows on hover or a long press)
		b.toggle_mode = true
		b.button_group = _group
		var id := str(t[0])
		b.pressed.connect(func() -> void: _pick(id))
		if id == "plant":   # (a tool in hand takes no second press in its group: the seed list opens again anyway)
			b.gui_input.connect(func(e: InputEvent) -> void:
				if b.button_pressed and e is InputEventMouseButton and not e.pressed \
						and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
					_pick(id))
		buttons[id] = b
		row.add_child(tile)
	(buttons[FIRST] as Button).button_pressed = true


## Whether the player knows tool `id` by now (picked LEARN_USES times): then it shows its picture only, and its
## name for a moment when picked (and on a long press). A new player sees every tool's name.
static func learned(id: String) -> bool:
	return int(PlayerSettings.value(LEARNED, id, 0)) >= LEARN_USES


## Counts one pick of tool `id` (up to LEARN_USES, kept on the phone); true once the player knows it.
static func count_pick(id: String) -> bool:
	var uses := int(PlayerSettings.value(LEARNED, id, 0))
	if uses < LEARN_USES:
		PlayerSettings.keep(LEARNED, {id: uses + 1})
	return learned(id)


func _pick(id: String) -> void:
	Feedback.moment("tap")
	var b: Button = buttons[id]
	if count_pick(id):
		(b.get_meta("label") as Label).visible = false
		UiKit.name_bubble(b, (b.get_meta("label") as Label).text)
	if id == "plant":
		hud.show_seeds()     # which seed first; the tool goes in hand once one is chosen
		return
	_hide_both()
	hud.tool_selected.emit(id, "")


## Lights the tool in hand (when it changes without a tap here: a seed chosen, a vehicle tapped).
func show_tool(id: String) -> void:
	if id != "plant":
		_hide_both()
	if buttons.has(id):
		(buttons[id] as Button).button_pressed = true
	else:
		for b: Button in buttons.values():
			b.button_pressed = false


## Says that the seed just picked harvests ripe plots and plants them again (owner's pick A, 22 Dec): a small tag over
## the Plant tool, clear of the buttons above it, for a few seconds, and only while something is ripe.
func show_does_both() -> void:
	if int(Game.field.ripe_census()["count"]) == 0 or not panel.is_visible_in_tree():
		return
	_hide_both()   # (another seed picked while it is up: afresh)
	var plant: Button = buttons["plant"]
	var tag := PanelContainer.new()
	_both = tag
	tag.name = "DoesBoth"   # not-ui (a node's name)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_theme_stylebox_override("panel", UiKit.card_box())
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", int(UiTheme.size("hud_gap") * 0.5))
	for kind: String in ["basket", "seeds"]:
		row.add_child(UiIcon.make(kind, UiTheme.size("tool_icon") * 0.6))
	var words := BookPanel.text(tr("SEED_DOES_BOTH"), UiTheme.BODY)
	words.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(words)
	tag.add_child(row)
	panel.get_parent().add_child(tag)
	tag.reset_size()
	var gap := UiTheme.size("hud_gap")
	var most := panel.get_global_rect().end.x - tag.size.x
	tag.global_position = Vector2(minf(plant.global_position.x + (plant.size.x - tag.size.x) / 2.0, most),
		hud.side.zoom.global_position.y - tag.size.y - gap)
	UiFx.open(tag)
	var stay := tag.create_tween()
	stay.tween_interval(DOES_BOTH_SECONDS)
	stay.tween_callback(_hide_both)


## The tag goes: its time is up, or the seed is out of the hand.
func _hide_both() -> void:
	if not is_instance_valid(_both):
		return
	UiFx.close(_both, _both.queue_free)
	_both = null
