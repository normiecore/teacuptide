extends "res://tests/shot.gd"
## Films a scene that takes the view (play/scene_view.gd), a picture for every frame at 20 a second, for ffmpeg to join.
##   (as shot.gd) -s res://tests/scene_film.gd -- OUT_FOLDER SCENE [still] [past] [every=N]
## With `every` only each Nth is kept, for a quick look. Set WORDS=0 to leave the words out.

var main: Node


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	Content.early = Places.ALL
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://scene_film_%d.json" % OS.get_process_id())
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	root.size = Vector2i(390, 844) * int(OS.get_environment("SCALE") if OS.has_environment("SCALE") else "1")
	half_way(main)
	var sim: Sim = main.sim
	var s: Dictionary = SceneView.by_id(args[1])
	s["past"] = "past" in args or s.get("past", false)
	main.cover.visible = false
	main.light_override = "day"
	main.set_mode(main.Mode.HOME)
	sim.state.crab.place = "long_sand"
	sim.state.crab.whims = {}
	sim._choose_heading(main.clock.now())
	var pose: Array = main.crab_pose()
	main.crab.jump_to(pose[0], pose[1])
	main.ashore.go_down()
	while main.mode != main.Mode.SHORE:
		await process_frame
	Revive.set_step(sim, s.place, 2, main.clock.now())
	Named.do(sim, "marram", "way", main.clock.now())
	main.whereabouts.begin()
	main.ashore.dress()
	main.walker.enter(Vector2i(7, -6), main.shore.at, main.shore.can_walk)
	for i in 60:
		await process_frame
	if "map" in args:
		for y in 16:
			print(" ".join(range(16).map(func(x: int) -> String: return "%4.1f" % main.ashore.part().floor_at(x - 7.5, y - 16 - 7.5))))
	main.nipper._queue.clear()
	if "still" in args:
		main.view.still = true
	var every := 1
	for a in args:
		if a.begins_with("every="):
			every = int(a.trim_prefix("every="))
	Engine.max_fps = 0
	print("begins: ", main.scene_view.begin(s.id, func() -> void: print("done")))
	var n := 0
	var last := -2
	while main.scene_view.is_on():
		# Most frames of a quick look are never saved, so they aren't drawn. Needs --fixed-fps, and no GPU particles in the game.
		RenderingServer.render_loop_enabled = every == 1 or n % every > every - 4 or n % every == 0 or main.scene_view.clock < 0.3
		await process_frame
		if main.scene_view.shot != last:
			last = main.scene_view.shot
			print("shot %d at frame %d: %d draws, %dk" % [last, n, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0])
		if n % every == 0:
			RenderingServer.render_loop_enabled = true
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%05d.png" % [args[0], n])
		n += 1
	quit()
