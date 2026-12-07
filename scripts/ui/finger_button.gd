extends Button
## A plain button whose tap reaches a fingertip across on a phone (UiTheme.touch, data/ui_theme.json
## scale.touch_mm), however small it is drawn: the look kept, the room to tap grown (the owner's pick C, 7 Dec).
## Every plain Button that joins the tree on a phone is given this script (UiKit.fit_finger).


func _has_point(point: Vector2) -> bool:
	return UiKit.touch_rect(self).has_point(point)
