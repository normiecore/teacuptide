extends "res://tests/shot.gd"
## A trial: the world drawn small and enlarged by MetalFX, beside the plain ways. Needs a Mac. args: OUT


func _initialize() -> void:
	var out := OS.get_cmdline_user_args()[0]
	var rd := RenderingServer.get_rendering_device()
	print("GPU ", RenderingServer.get_video_adapter_name(), " | ", RenderingServer.get_video_adapter_api_version(), " | method ", RenderingServer.get_current_rendering_method(), " | driver ", RenderingServer.get_current_rendering_driver_name())
	print("METALFX spatial ", rd.has_feature(RenderingDevice.SUPPORTS_METALFX_SPATIAL), " temporal ", rd.has_feature(RenderingDevice.SUPPORTS_METALFX_TEMPORAL))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	seed(7)
	Content.early = ["burrows"]
	Ways.early = Ways.ALL.keys()
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://metalfx_%d.json" % OS.get_process_id())
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	for shot: String in ["home_day", "beach_ashore_day"]:
		await _set_up(main, shot)
		main.hud.hush()
		main.cover.visible = false
		for i in 75:
			await process_frame
		main.hud.visible = false
		var stage: SubViewport = main.look.stage
		var rid: RID = stage.get_viewport_rid()
		stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		RenderingServer.viewport_set_measure_render_time(rid, true)
		main.process_mode = Node.PROCESS_MODE_DISABLED
		# Name, size in pixels, how much of it is drawn, and how it is enlarged. An iPhone of 402 x 874 points has 1206 x 2622 pixels.
		for way: Array in [["today_2x", Vector2i(804, 1748), 1.0, 0], ["whole_3x", Vector2i(1206, 2622), 1.0, 0],
				["plain_from_2x", Vector2i(1206, 2622), 0.6667, 0], ["metalfx_from_2x", Vector2i(1206, 2622), 0.6667, Viewport.SCALING_3D_MODE_METALFX_SPATIAL],
				["today_1.5x", Vector2i(603, 1311), 1.0, 0], ["metalfx_from_1.5x", Vector2i(1206, 2622), 0.5, Viewport.SCALING_3D_MODE_METALFX_SPATIAL],
				["today_2x_again", Vector2i(804, 1748), 1.0, 0], ["metalfx_from_2x_again", Vector2i(1206, 2622), 0.6667, Viewport.SCALING_3D_MODE_METALFX_SPATIAL]]:
			stage.size = way[1]
			stage.scaling_3d_mode = way[3]
			stage.scaling_3d_scale = way[2]
			for i in 12:
				await process_frame
			var gpu := []
			var began := Time.get_ticks_usec()
			for i in 90:
				await RenderingServer.frame_post_draw
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
			var frame := (Time.get_ticks_usec() - began) / 90000.0
			gpu.sort()
			print("TOOK ", shot, " ", way[0], " gpu ", snappedf(gpu[22], 0.01), " mid ", snappedf(gpu[45], 0.01), " frame ", snappedf(frame, 0.01))
			if not "again" in way[0]:
				stage.get_texture().get_image().save_png("%s/%s-%s.png" % [out, shot, way[0]])
		main.process_mode = Node.PROCESS_MODE_INHERIT
	quit()
