extends "res://tests/shot.gd"
## Takes pictures with the camera in several places and saves the screens: the camera, all pictures, one large, a card.
## VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a godot --path game --rendering-driver vulkan --rendering-method mobile
##   --resolution 390x844 -s res://tests/camera_shot.gd -- OUT_FOLDER STATE...
## STATE is one from shot.gd, such as home_day or beach_ashore_dusk. With SCALE=2 twice as sharp.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://camera_shot_%d.json" % OS.get_process_id())
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	if OS.has_environment("TEXT"):
		main._on_settings("text")
		main.hud.close()
		main.sim.state.options.text = float(OS.get_environment("TEXT"))
		main.apply_wishes()
	if OS.has_environment("SCALE"):
		root.size = Vector2i(390, 844) * int(OS.get_environment("SCALE"))
	var out: String = args[0]
	for state: String in args.slice(1):
		await _set_up(main, state)
		await frames(30)
		if state.begins_with("home"):
			main.satchel.open()
			await frames(40)
			await save(out, state + "_satchel")
			main.hud.close()
		main.postcards.open()
		await frames(25)
		if state.begins_with("home"):
			await save(out, state + "_camera")
			main.view.zoom = 9.0
			main.view.tilt = -9.0
			main.view.pinch(1.0)
			main.view.spin(Vector2.ZERO)
			await frames(60)
			print("%s far and low: zoom %.2f of %s, %d draws, %dk triangles" % [state, main.view.zoom, main.view.limits(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0])
			await save(out, state + "_far_and_low")
			await main.postcards._take()
			main.view.recentre()
			await frames(60)
		await main.postcards._take()
		await frames(8)
		await save(out, state + "_taken")
		await frames(60)
		await save(out, state + "_corner")
		main.postcards.close()
		await frames(5)
	main.postcards.open()
	await frames(20)
	main.postcards._do("all")
	await frames(20)
	await save(out, "all")
	main.crabs.book.show_one(main.pictures.all()[0])
	await frames(20)
	await save(out, "one")
	main.postcards.show_card(main.pictures.all()[0], Callable())
	await frames(30)
	await save(out, "card")
	for p: Dictionary in main.pictures.all():
		print("%s %s %d KB" % [p.under, p.lines, FileAccess.get_file_as_bytes(main.pictures.path_of(p)).size() / 1024])
	quit()


func frames(many: int) -> void:
	for i in many:
		await process_frame


func save(out: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
