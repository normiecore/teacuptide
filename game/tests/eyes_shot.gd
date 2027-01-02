extends "res://tests/shot.gd"
## The camera from the player's own eyes: one spot with every stop of the first lens, all round, and with the player in front.
##   (as camera_shot.gd) -s res://tests/eyes_shot.gd -- OUT_FOLDER PLACE LIGHT [X,Y] [TURN]
## PLACE is home, seat (between the crab's eyes), or one of Shore's, such as river_mouth. X,Y is the tile, and TURN how far
## to turn from where it opens, in radians. AROUND=1 takes eight pictures all round as well,
## and QUICK=1 leaves out the other lengths.

var main: Node
var out := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	Content.early = Places.ALL
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://eyes_shot_%d.json" % OS.get_process_id())
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	root.size = Vector2i(390, 844) * int(OS.get_environment("SCALE") if OS.has_environment("SCALE") else "1")
	furnish(main)
	var sim: Sim = main.sim
	var place: String = args[1]
	main.cover.visible = false
	main.light_override = args[2]
	if place in Places.ALL or Shore.landing_of(place) in Island.ORDER:
		sim.state.crab.place = Shore.landing_of(place)
		sim.state.crab.next_place = sim.content.neighbours(sim.state.crab.place)[0]
		var pose: Array = main.crab_pose()
		main.crab.jump_to(pose[0], pose[1])
		main.set_mode(main.Mode.HOME)
		main.ashore.go_down()
		while main.mode != main.Mode.SHORE:
			await process_frame
	else:
		sim.place_stored("tarp_shelter", Vector2i(0, 0), 0, main.clock.now())
		main.home.refresh()
		main.home.show_animals()
		main.set_mode(main.Mode.HOME)
		if place == "seat":
			main.travel._sit()
	if args.size() > 3:
		var at := args[3].split(",")
		main.walker.go([Vector2i(int(at[0]), int(at[1]))] as Array[Vector2i], false)
		while main.walker.is_walking():
			await process_frame
	await frames(40)
	main.person.action = ""
	main.nipper._queue.clear()
	main.hud.close()
	main.hud.hush()
	main.postcards.open()
	await frames(25)
	await save("opens")
	if args.size() > 4:
		main.postcards.eyes._yaw += float(args[4])
	main.postcards.camera.hush()
	for mm: float in [24.0, 35.0, 50.0, 85.0, 105.0] if not OS.has_environment("QUICK") else [35.0]:
		main.postcards.slide_to("length", mm)
		await frames(30)
		print("%d mm: %.1f high, %d draws, %dk triangles" % [mm, Glass.length_of(main.postcards.lens_of(main.postcards.camera.window()).high), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0])
		await save("screen_%d" % mm)
		await taken("%d" % mm)
	if OS.has_environment("AROUND"):
		main.postcards.slide_to("length", 24.0)
		for i in 8:
			main.postcards.eyes._yaw += PI / 4.0
			await frames(25)
			print("round %d: %d draws, %dk triangles" % [i, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0])
			await taken("round_%d" % i)
	main.postcards.slide_to("length", 35.0)
	if main.postcards.camera.can_turn:
		main.postcards.stand_before(true)
		await frames(50)
		await save("before")
	main.postcards.close()
	await frames(40)
	await save("closed")
	quit()


func taken(name: String) -> void:
	var picture: Image = await main.postcards.photograph(main.postcards.lens_of(main.postcards.camera.window()), Vector2i(553, 665))
	picture.save_jpg("%s/taken_%s.jpg" % [out, name], 0.92)


func frames(many: int) -> void:
	for i in many:
		await process_frame


func save(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
