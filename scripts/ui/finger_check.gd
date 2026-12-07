extends CheckButton
## A CheckButton whose tap reaches a fingertip across on a phone, as FingerButton's (scripts/ui/finger_button.gd).


func _has_point(point: Vector2) -> bool:
	return UiKit.touch_rect(self).has_point(point)
