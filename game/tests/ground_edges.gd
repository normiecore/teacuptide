extends SceneTree
## Writes the heights of every place's ground to a file, for tools/make_island.py, which brings the hills level with them.
## Run: godot --headless --path game -s res://tests/ground_edges.gd -- FILE


func _init() -> void:
	var out := {}
	for place: String in Shore.LAYOUTS:
		out[place] = Array((load("res://look/ground/%s.res" % place) as Mesh).get_meta("heights"))
	FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE).store_string(JSON.stringify(out))
	quit()
