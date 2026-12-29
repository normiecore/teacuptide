extends "res://tests/shot.gd"
## A picture of each place and what it costs to draw, the same every time as long as the code is. scripts/places.py runs
## this in the iPhone's renderer and compares two sets. In a name, "sixty" gives the home after sixty days, "grown" the
## larger shell with all its ground, and "settled" waits until look/budget.gd has done its part, as it has in play.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	seed(7)
	if Array(args).slice(1).any(func(shot: String) -> bool: return shot.get_slice("_", 0) == "burrows"):
		Content.early = ["burrows"]  # Whatever the story still has to open.
		Ways.early = Ways.ALL.keys()
	if Array(args).slice(1).any(func(shot: String) -> bool: return shot.get_slice("_", 0) == "hill"):
		Content.early = Places.ALL
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://places.json")
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	for shot: String in args.slice(1):
		seed(7)
		main.look.stage.render_target_update_mode = SubViewport.UPDATE_DISABLED  # Drawing is slow without a graphics chip.
		if ("sixty" in shot or shot.begins_with("full_")) and main.homes < 2:  # A home after sixty days, with nearly everything in it.
			main.save_file.write(SaveFile.decode(FileAccess.get_file_as_string("res://tests/home_full.json")))
			main.swap_home(0.0)
			while main.mode == main.Mode.LOADING:
				await process_frame
		await _set_up(main, shot)
		if shot.get_slice("_", 0) not in ["talk", "first"]:
			if "touched" not in shot and "panels_eat" not in shot:
				main.hud.hush()
		for i in 130 if shot.begins_with("full_") else 66:  # Nearly five seconds. Things standing still get joined into one, and the view comes to rest.
			await process_frame
		main.look.stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		for i in 260 if "settled" in shot else 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [args[0], shot])
		print("PLACE %s %d %d" % [shot, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	quit()
