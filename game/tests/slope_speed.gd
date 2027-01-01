extends SceneTree
## How long a home with a slope takes to work out, beside the same home on level ground. Milliseconds on this computer, and
## so only good for comparing the two.
##   ... --headless -s res://tests/slope_speed.gd


func _initialize() -> void:
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://slope_speed_%d.json" % OS.get_process_id())
	FileAccess.open(main.save_file.path, FileAccess.WRITE).store_string(SaveFile.encode(preload("res://tests/homes.gd").full(Content.new())))
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	var sim: Sim = main.sim
	var bench: Dictionary = {}
	for i: Dictionary in sim.state.home.items:
		if i.has("tile") and sim.terrace_of(Sim.tile_of(i)) == "terrace_2" and sim.content.layer_of(i.id) == Content.SOLID and not House.is_house(i):
			bench = i
	print("SPEED a full home: %d things, %d plants, moved: %s" % [sim.state.home.items.size(), sim.state.home.plants.size(), bench.get("id")])
	for kind: String in ["level", "sloping", "level", "sloping"]:
		sim.state.shell.erase("slopes")
		if kind == "sloping":
			sim.state.shell.slopes = {"terrace_2": "lean", "terrace_3": "hill"}
		main.home.refresh()
		await process_frame
		var high := PackedFloat64Array()
		for i in 21:
			bench.turn = (int(bench.turn) + 2) % 4
			bench.tile = [int(bench.tile[0]) + (1 if i % 2 == 0 else -1), bench.tile[1]]
			var at := Time.get_ticks_usec()
			main.home.refresh()
			high.append((Time.get_ticks_usec() - at) / 1000.0)
		var order := Array(high)
		order.sort()
		bench.tile[0] = int(bench.tile[0]) - 1
		var at := Time.get_ticks_usec()
		for i in 2000:
			main.home.tile_middle(Vector2i(i % 5, -3 - i % 2))
		var middles := (Time.get_ticks_usec() - at) / 2000.0
		at = Time.get_ticks_usec()
		for i in 500:
			main.hands._point_over_ground(Vector2(100 + i % 200, 300 + i % 90))
		print("SPEED %s: something moved %.1f ms (most %.1f), where a square lies %.4f ms, where a carried thing hangs %.3f ms" % [kind, order[10], order[20], middles / 1000.0, (Time.get_ticks_usec() - at) / 500000.0])
	main.save_file.erase()
	quit()
