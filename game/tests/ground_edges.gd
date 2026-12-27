extends SceneTree
## Writes the heights of every place's ground to a file, for tools/make_island.py, which brings the hills level with them.
## Run: godot --headless --path game -s res://tests/ground_edges.gd -- FILE


func _init() -> void:
	var out := {}
	for place: String in ["long_sand", "far_sand", "far_shoulder", "terraces", "river_mouth", "grass_shoulder", "sounding_caves", "washing_cove", "green_pool", "dunes", "middle", "burrows"]:
		out[place] = Array((load("res://look/ground/%s.res" % place) as Mesh).get_meta("heights"))
	FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE).store_string(JSON.stringify(out))
	quit()
