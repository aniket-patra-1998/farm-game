class_name HudUndo
extends CenterContainer
## The Undo button (DecorEdits; the decorating design, S4): after a free edit (a move, a turn, a piece to the
## Barn or out of it) it rises over the tools at the bottom for a few seconds; a press takes the last step back
## (or says why it can't). It goes when there is nothing to take back (a purchase or a sale walls the journal off)
## or when its time is up. An ordinary button (FarmHud.panel_button), in no new look.

const SHOW_FOR := 8.0   # seconds it stays after the last edit
const LIFT := 14.0      # how far over the tools' bar it stands

var hud: FarmHud
var button: Button
var _left := 0.0


func _init(owner: FarmHud) -> void:
	hud = owner
	name = "Undo"   # not-ui (a node's name)
	set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	offset_bottom = -(FarmHud.bottom_h() + LIFT)
	offset_top = offset_bottom - UiTheme.size("panel_button_height")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	button = hud.panel_button(tr("UNDO"))
	button.pressed.connect(press)
	add_child(button)
	visible = false
	Game.edits.changed.connect(_on_changed)


func _on_changed() -> void:
	if Game.edits.can_undo() and not _holding():
		_left = SHOW_FOR
		if not UiFx.is_open(self):
			UiFx.open_with(self, UiFx.fade_look(self))
	elif visible:
		_hide()


func _process(delta: float) -> void:
	if not visible or UiFx.is_closing(self):
		return
	_left -= delta
	if _left <= 0.0 or _holding():   # (never while something is in hand: Undo would move what the hand holds)
		_hide()


## Whether something is in hand (being placed, moved or taken out of the Barn).
func _holding() -> bool:
	return hud.grid != null and not hud.grid.placing.is_empty()


func _hide() -> void:
	UiFx.close(self)   # (hidden once it has faded: UiFx)


## Takes the last step back.
func press() -> void:
	if _holding():
		return
	var verdict := Game.edits.undo()
	if verdict.ok():
		Feedback.moment("snap")
		hud.show_message(tr("UNDONE"))
	else:
		Feedback.moment("error")
		if verdict.text != "":
			hud.show_message(verdict.text)
	if Game.edits.can_undo():
		_left = SHOW_FOR
	else:
		_hide()
