extends "res://tests/garden_cost.gd"
## How much of the picture changes when things are drawn from simpler copies: the fullest garden stands quite still, and
## only the dial of look/budget.gd turns. Prints, for each turn, how many of a thousand dots changed so that it can be seen.
##   xvfb-run godot --path game --rendering-driver vulkan --rendering-method mobile -s res://tests/detail_pop.gd -- OUT [fine] [pictures] [live [hard]]
## "live" plays it as the game does, 30 pictures a second, from full detail to four times as rough: the most that changes from one picture to the next.
## "hard" is without look/melt.gd and with the steps at once.

const VIEWS := {"middle_z60": ["middle", 0.6, 7], "front_z100": ["front", 1.0, 2]}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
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
	var dials := []
	if "fine" in args:
		var d := 1.0
		while d < 16.0:
			dials.append(d)
			d *= 1.05
	else:
		dials.assign(Budget.STEPS)
	for name: String in VIEWS:
		if VIEWS.keys().any(func(v: String) -> bool: return v in args) and not name in args:
			continue
		main.process_mode = Node.PROCESS_MODE_INHERIT
		main.walker.enter(STANDS[VIEWS[name][0]], main.home.tile_middle, main.open_at_home)
		main.view.recentre()
		main.view.turn = VIEWS[name][2] * TAU / TURNS
		main.view.zoom = VIEWS[name][1]
		main.view.cut()
		main.look.budget._wait = 100000
		main.look.budget.at = 0
		main.look.budget.now = 1.0
		for i in 12:
			await process_frame
		main.home.join_now()
		main.process_mode = Node.PROCESS_MODE_DISABLED
		RenderingServer.global_shader_parameter_set("g_wind", 0.0)
		if "live" in args:
			await _live(main, name, args)
			continue
		var before: Image = null
		for dial: float in [dials[0]] + dials:
			main.look.stage.mesh_lod_threshold = dial
			main.home._batch.settle()
			for i in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			var now: Image = main.look.stage.get_texture().get_image()
			now.convert(Image.FORMAT_RGB8)
			if before:
				var off := _changed(before, now)
				print("POP %-11s to %5.2f  %7d triangles  seen %6.2f  strong %6.2f of a thousand dots" % [name, dial, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), off.x, off.y])
			if "pictures" in args:
				now.save_png("%s/%s_%05.2f.png" % [args[0], name, dial])
			before = now
	quit()


## How many of a thousand dots changed so that it can be seen, and strongly.
func _changed(before: Image, now: Image) -> Vector2:
	var a := before.get_data()
	var b := now.get_data()
	var out := Vector2.ZERO
	for i in range(0, a.size(), 3):
		var off := maxi(absi(a[i] - b[i]), maxi(absi(a[i + 1] - b[i + 1]), absi(a[i + 2] - b[i + 2])))
		out += Vector2(float(off > 20), float(off > 60))
	return out * 3000.0 / a.size()


func _live(main: Node, name: String, args: PackedStringArray) -> void:
	Melt.off = "hard" in args
	var batch: Batch = main.home._batch
	main.look.stage.mesh_lod_threshold = 1.0
	main.look.budget.at = 0
	main.look.budget.now = 1.0
	batch.settle()
	batch.process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 25:
		await process_frame
	var budget: Budget = main.look.budget
	budget.now = 1.0
	var last := Budget.STEPS.find(4.0)
	budget.at = 0 if "hard" in args else last
	var before: Image = null
	var each := []
	for i in 70:
		if "hard" in args:
			budget.at = mini(i / 8, last)
			budget.now = budget.goal()
		budget._calm = 0.0  # It stays there.
		main.look.stage.mesh_lod_threshold = budget.step(1 / 30.0, 1)
		await process_frame
		await RenderingServer.frame_post_draw
		var now: Image = main.look.stage.get_texture().get_image()
		now.convert(Image.FORMAT_RGB8)
		if before:
			each.append(_changed(before, now))
		if "pictures" in args:
			now.save_png("%s/%s_%s_%02d.png" % [args[0], name, "hard" if Melt.off else "soft", i])
		before = now
	print("LIVE %s %s: strongly, most in one picture %.1f of a thousand, seen %.1f. %s" % [name, "hard" if Melt.off else "soft", each.map(func(v: Vector2) -> float: return v.y).max(), each.map(func(v: Vector2) -> float: return v.x).max(), " ".join(each.map(func(v: Vector2) -> String: return "%d" % v.x))])
	batch.process_mode = Node.PROCESS_MODE_INHERIT
	budget.at = 0
	budget.now = 1.0
