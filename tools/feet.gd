extends Node
## Writes data/feet.json: where every tree and standing decoration meets the ground (Feet.measure), so the grass, the
## worn earth and the contact shade go round the thing's real foot. Run after a decoration's or a tree's model or size
## changes (`tools/dev.sh regen` does; test 990 says when it was forgotten):
##   godot --headless --path . res://tools/feet.tscn


func _ready() -> void:
	var feet := {}
	var kept: Dictionary = DataFile.read(Feet.FILE).get("feet", {}) if FileAccess.file_exists(Feet.FILE) else {}
	var packs := FileAccess.get_file_as_string("res://data/pack_looks.json")
	for id: String in Feet.kinds():
		if packs.contains('"%s": {"pack"' % id) and not ResourceLoader.exists("res://art/licensed/%s.scn" % id):
			if kept.has(id):   # (its bought model is not here to measure)
				feet[id] = kept[id]
			continue
		var f := Feet.measure(id)
		if f.has_area():
			feet[id] = [snappedf(f.position.x, 0.01), snappedf(f.position.y, 0.01), snappedf(f.size.x, 0.01),
				snappedf(f.size.y, 0.01)]
	var out := {
		"_doc": "Written by tools/feet (do not edit): where each tree and standing decoration meets the ground, in tiles"
			+ " from its middle: left, back, width, depth (Feet). What is not here is grounded by its whole tile.",
		"feet": feet,
	}
	var f := FileAccess.open(Feet.FILE, FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "  ", true, true) + "\n")
	f.close()
	print("feet: %d things" % feet.size())   # not-ui (a tool's log line)
	get_tree().quit()
