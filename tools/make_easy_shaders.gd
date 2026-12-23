extends SceneTree
## Writes shaders/easy: each lit shader's easy twin (EasyLight, the low level). Run after changing a shader:
##   godot --headless --path . -s tools/make_easy_shaders.gd


func _init() -> void:
	var easy: GDScript = load("res://scripts/world3d/easy_light.gd")
	var twins: Dictionary = easy.twins()
	for path: String in twins:
		if FileAccess.get_file_as_string(path) != str(twins[path]):
			var f := FileAccess.open(path, FileAccess.WRITE)
			f.store_string(str(twins[path]))
			f.close()
			print("wrote ", path)
	quit()
