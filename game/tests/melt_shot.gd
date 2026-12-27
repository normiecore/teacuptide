extends "res://tests/garden_cost.gd"
## Pictures for a clip of how things lose detail: the fullest garden, while the view draws back and turns a little.
##   xvfb-run godot --path game --rendering-driver vulkan --rendering-method mobile --fixed-fps 30 -s res://tests/melt_shot.gd -- OUT [hard] [from=0] [to=180]
## "hard" is how it was: every change at once. "from" and "to" are the pictures that are kept, for several runs side by side.

const LENGTH := 180


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	seed(7)
	var from := 0
	var to := LENGTH
	for each in args:
		if each.begins_with("from="):
			from = int(each.trim_prefix("from="))
		elif each.begins_with("to="):
			to = int(each.trim_prefix("to="))
	Melt.off = "hard" in args
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://places.json")
	main.save_file.write(SaveFile.decode(FileAccess.get_file_as_string("res://tests/home_full.json")))
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	await _set_up(main, "full_day")
	lay_all(main)
	main.walker.enter(STANDS.middle, main.home.tile_middle, main.open_at_home)
	main.hud.hush()
	main.view.recentre()
	_look_from(main, 0.0)
	main.view.cut()
	for i in 30:
		await process_frame
	main.home.join_now()
	for i in 20:
		await process_frame
	if "small" in args:
		main.look.stage.size = Vector2i(390, 844)
	var most := [0, 0, 0]
	for i in to:
		_look_from(main, float(i) / LENGTH)
		main.look.stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		if "hard" in args:
			main.look.budget.now = Budget.STEPS[main.look.budget.at]
		await process_frame
		await RenderingServer.frame_post_draw
		var cost := [int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)), int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)), Melt.going]
		for k in 3:
			most[k] = maxi(most[k], cost[k])
		if i % 10 == 0:
			print("AT %3d %4d draws %7d triangles  melting %d of %d  dial %.2f" % [i, cost[0], cost[1], Melt.going, Melt.drawn, main.look.stage.mesh_lod_threshold])
		if i >= from:
			root.get_texture().get_image().save_jpg("%s/%s_%03d.jpg" % [args[0], "hard" if "hard" in args else "soft", i], 0.92)
	print("MOST %d draws, %d triangles, %d melting" % most)
	quit()


func _look_from(main: Node, k: float) -> void:
	k = smoothstep(0.0, 0.8, k)  # It rests at the end.
	main.view.turn = lerpf(4.2, 4.5, k)
	main.view.zoom = lerpf(0.42, 1.0, k)
