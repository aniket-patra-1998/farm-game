extends Node
## A look at the interface kit: every part on a meadow, written to ci_shots/ui_sheet.png. Needs a renderer:
##   xvfb-run godot --rendering-method gl_compatibility --path . res://tools/ui_sheet.tscn


func _ready() -> void:
	var back := ColorRect.new()
	back.color = Color("#5fa83a")
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var top := HBoxContainer.new()
	top.position = Vector2(20, 20)
	top.add_theme_constant_override("separation", 14)
	add_child(top)
	var coins := UiKit.meter("coin", true)
	coins.custom_minimum_size.x = 230
	(coins.get_meta("value_label") as Label).text = "56,052"
	top.add_child(coins)
	var cash := UiKit.meter("gem", true)
	cash.custom_minimum_size.x = 150
	(cash.get_meta("value_label") as Label).text = "63"
	top.add_child(cash)
	var xp := PlayerBadge.new()
	xp.ratio = 0.62
	xp.level = 24
	xp.numbers = "18267 / 29000"
	top.add_child(xp)
	top.add_child(UiKit.plaque("Wells's Farm"))
	var row := HBoxContainer.new()
	row.position = Vector2(20, 120)
	row.add_theme_constant_override("separation", 10)
	add_child(row)
	for kind in UiIcon.KINDS:
		row.add_child(UiKit.icon_button(kind))
	var mute := UiKit.icon_button("speaker")
	(mute.get_meta("icon") as UiIcon).struck = true
	row.add_child(mute)
	var menu := HBoxContainer.new()   # the menu's pictures, plain and glowing for something new (the icon glow)
	menu.position = Vector2(20, 200)
	menu.add_theme_constant_override("separation", 10)
	add_child(menu)
	for entry: Array in [["market", false], ["market", true], ["inbox", false], ["inbox", true], ["ribbon", false]]:
		var b := UiKit.tool_button(str(entry[0]), "", UiTheme.size("side_width"), UiTheme.size("side_height"), 0.0,
			null, false)
		UiKit.icon_of(b).fresh = bool(entry[1])
		menu.add_child(b)
	for k in 4:
		await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://ci_shots"))
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://ci_shots/ui_sheet.png"))
	get_tree().quit()
