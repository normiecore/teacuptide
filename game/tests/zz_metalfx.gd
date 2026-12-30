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
		var fx := Viewport.SCALING_3D_MODE_METALFX_SPATIAL
		var full := Vector2i(1206, 2622)
		var ways := {"today_2x": [Vector2i(804, 1748), 1.0, 0], "whole_3x": [full, 1.0, 0], "plain_from_2x": [full, 0.6667, 0], "metalfx_from_2x": [full, 0.6667, fx],
			"plain_from_1.5x": [full, 0.5, 0], "metalfx_from_1.5x": [full, 0.5, fx], "today_1.5x": [Vector2i(603, 1311), 1.0, 0]}
		var took := {}
		var seen := {}
		for go in 7:  # In turn, again and again, because a shared machine is faster one moment and slower the next.
			for way: String in ways:
				stage.size = ways[way][0]
				stage.scaling_3d_mode = ways[way][2]
				stage.scaling_3d_scale = ways[way][1]
				for i in 10:
					await process_frame
				var began := Time.get_ticks_usec()
				for i in 60:
					await RenderingServer.frame_post_draw
				took.get_or_add(way, []).append((Time.get_ticks_usec() - began) / 60000.0)
				if go == 0:
					seen[way] = stage.get_texture().get_image()
					seen[way].convert(Image.FORMAT_RGB8)
					seen[way].save_png("%s/%s-%s.png" % [out, shot, way])
		for way: String in ways:
			took[way].sort()
			var big: Image = seen[way].duplicate()
			big.resize(full.x, full.y, Image.INTERPOLATE_BILINEAR)
			print("TOOK ", shot, " ", way, " least ", snappedf(took[way][0], 0.01), " middle ", snappedf(took[way][3], 0.01), " most ", snappedf(took[way][6], 0.01), " like_whole_3x ", snappedf(big.compute_image_metrics(seen["whole_3x"], false).peak_snr, 0.1))
		var strip := Image.create(4 * 330, 420, false, Image.FORMAT_RGB8)  # The same bit of each, side by side, small enough to print.
		var n := 0
		for way: String in ["today_2x", "metalfx_from_2x", "metalfx_from_1.5x", "whole_3x"]:
			var big: Image = seen[way].duplicate()
			big.resize(full.x, full.y, Image.INTERPOLATE_BILINEAR)
			strip.blit_rect(big, Rect2i(Vector2i(440, 1420), Vector2i(326, 420)), Vector2i(330 * n, 0))
			n += 1
		var text := Marshalls.raw_to_base64(strip.save_jpg_to_buffer(0.88))
		for i in range(0, text.length(), 4000):
			print("STRIP ", shot, " ", text.substr(i, 4000))
		main.process_mode = Node.PROCESS_MODE_INHERIT
	quit()
