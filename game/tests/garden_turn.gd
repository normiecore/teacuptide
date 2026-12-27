extends "res://tests/shot.gd"
## What the fullest garden costs while the view is turned, brought near or rests: how often its patches are put together
## again (world/batch.gd), how many points that copies, how long it holds up a frame and what is drawn meanwhile. Nothing
## is drawn here, so it runs without a screen. Times are of this machine. garden_cost.gd counts views that rest.
##   godot --headless --path game --fixed-fps 60 -s res://tests/garden_turn.gd

const FRAMES := 180
const WAYS := [["rests", 0.0, 0.0], ["slow turn", 0.3, 0.0], ["turn", 1.2, 0.0], ["fast turn", 3.0, 0.0], ["comes near", 0.0, 1.0]]  ## Radians a second, and whether it zooms.


func _initialize() -> void:
	seed(7)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://places.json")
	main.save_file.write(SaveFile.decode(FileAccess.get_file_as_string("res://tests/home_full.json")))
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	await _set_up(main, "full_day")
	lay_all(main)
	main.home.join_now()
	main.look.stage.size = Vector2i(390, 844)
	main.walker.enter(Vector2i(3, -2), main.home.tile_middle, main.open_at_home)
	var batch: Batch = main.home._batch
	batch.set_process(false)  # It is called here instead, with a clock beside it.
	_one_by_one(batch)
	for zoom: float in [0.45, 1.0]:
		for way: Array in WAYS:
			if way[2] > 0.0 and zoom < 1.0:
				continue
			main.set_mode(main.Mode.HOME)
			main.view.recentre()
			main.view.zoom = zoom
			main.view.cut()
			for i in 150:
				await _frame(main, batch)
			var made := 0
			var points := 0
			var longest := 0
			var all := 0
			var held := 0
			var drawn := 0
			var most := 0
			for i in FRAMES:
				main.view.turn += way[1] / 60.0
				if way[2] > 0.0:
					main.view.zoom = lerpf(1.0, 0.34, i / float(FRAMES))
				var was := batch._groups.values().map(func(g: Dictionary) -> Mesh: return g.piece.mesh)
				var took: int = await _frame(main, batch)
				longest = maxi(longest, took)
				all += took
				held += int(took > 2000)
				var now := batch._groups.values()
				for k in now.size():
					if k >= was.size() or now[k].patch and now[k].piece.mesh != was[k]:
						made += 1
						points += now[k].patch.arrays[Mesh.ARRAY_VERTEX].size()
				var seen := _seen(batch)
				drawn += seen
				most = maxi(most, seen)
			var second := FRAMES / 60.0
			print("TURN %-10s zoom %.2f  made again %5.1f a second, %4dk points, %4.1f MB  script %.2f ms a frame, longest %4.1f, over 2 ms %3d of %d  drawn %dk, most %dk" % [way[0], zoom, made / second, points / second / 1000, points * 44 / second / 1048576.0, all / 1000.0 / FRAMES, longest / 1000.0, held, FRAMES, drawn / FRAMES / 1000, most / 1000])
	quit()


func _frame(main: Node, batch: Batch) -> int:
	await process_frame
	var began := Time.get_ticks_usec()
	batch._process(1 / 60.0)
	var took := Time.get_ticks_usec() - began
	OS.delay_msec(8)  # As much time as a phone has, for what is done beside the game.
	return took


## Triangles of the patches that are in the picture.
func _seen(batch: Batch) -> int:
	var sight := batch._sight(0.0)
	var out := 0
	for g: Dictionary in batch._groups.values():
		if g.patch and g.piece.mesh and sight.sides.all(func(p: Plane) -> bool: return range(8).any(func(k: int) -> bool: return p.distance_to(g.patch.box.get_endpoint(k)) < 0.0)):
			out += g.piece.mesh.surface_get_array_index_len(0) / 3
	return out


## What asking costs for one patch, and what putting it together costs.
func _one_by_one(batch: Batch) -> void:
	var sight := batch._sight(Batch.ROOM)
	for g: Dictionary in batch._groups.values():
		if g.patch == null:
			continue
		var began := Time.get_ticks_usec()
		var out: Dictionary = g.patch.pick(sight, PackedByteArray())
		var whole := Time.get_ticks_usec() - began
		began = Time.get_ticks_usec()
		g.patch.pick(sight, out.levels)
		print("PATCH %6d points, %3d parts: asking %.2f ms, asking and making %.2f ms, both beside the game" % [g.patch.arrays[Mesh.ARRAY_VERTEX].size(), g.patch.offs.size(), (Time.get_ticks_usec() - began) / 1000.0, whole / 1000.0])
