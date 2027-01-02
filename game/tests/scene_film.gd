extends "res://tests/shot.gd"
## Films a scene that takes the view (play/scene_view.gd), a picture for every frame at 20 a second, for ffmpeg to join.
## `joins` instead keeps what has to be looked at: each change of shot, drawn frame by frame so that a melt is right, and a picture every second and a half.
##   (as shot.gd) -s res://tests/scene_film.gd -- OUT_FOLDER SCENE [still] [past] [loose] [every=N] [shot=N] [to=N]
## `shot` begins with that one, everybody where the shots before it leave them, and `to` ends after that one, so that parts can be filmed side by side.
## `loose` doesn't look whether any two go into each other, which takes long with something as large as the giant crab.
## With `every` only each Nth is kept, for a quick look. Set WORDS=0 to leave the words out, or TEXT=1.45 for the largest.
## KNOWS=baker,r_bartle has those met and told, for a scene whose shots go by it.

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
	print("loaded after %d ms" % Time.get_ticks_msec())
	root.size = Vector2i(Vector2(390, 844) * float(OS.get_environment("SCALE") if OS.has_environment("SCALE") else "1"))
	RenderingServer.render_loop_enabled = false  # Nobody looks until the scene begins. Needs --fixed-fps.
	half_way(main)
	if OS.has_environment("TEXT"):  # Larger words, such as 1.45.
		main.sim.state.get_or_add("options", {})["text"] = float(OS.get_environment("TEXT"))
		main.apply_wishes()
	var sim: Sim = main.sim
	var s: Dictionary = SceneView.by_id(args[1])
	s["past"] = "past" in args or s.get("past", false)
	_grown_for(s.id)
	for who in OS.get_environment("KNOWS").split(",", false):  # KNOWS=baker,r_bartle: people who have been met, and what has been told.
		if "=" in who:  # monty:show=play, something that was chosen.
			Named._kept(sim, who.get_slice(":", 0)).choice[who.get_slice(":", 1).get_slice("=", 0)] = who.get_slice("=", 1)
		elif ":" in who:  # marram:met
			Named._kept(sim, who.get_slice(":", 0)).told[who.get_slice(":", 1)] = 5.0
		elif Folk.people().has(who):
			sim.state.people[who] = {"talks": 3}
		else:
			Favours.of(sim).told[who] = 5.0
	main.cover.visible = false
	main.light_override = "day"
	main.set_mode(main.Mode.HOME)
	if "afar" in args:  # As when it is watched again from home.
		Revive.set_step(sim, "dunes", 2, main.clock.now())
	elif not SceneSets.has(s.place):
		await _go_ashore(sim, s)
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
	print("begins: ", main.scene_view.begin(s.id, func() -> void: print("done")), " in ", main.ashore.part().place if main.shore else "")
	if not main.scene_view.is_on():
		quit(1)
		return
	while main.scene_view.shot < 0:
		await process_frame
	var end := 999
	for a in args:
		if a.begins_with("to="):
			end = int(a.trim_prefix("to="))
		if a.begins_with("shot="):
			while main.scene_view.shot < int(a.trim_prefix("shot=")):
				for act: Dictionary in main.scene_view._acts:
					main.scene_view._act(act)
				main.scene_view._next()
			if main.scene_view.now.shots[main.scene_view.shot].get("join", "cut") == "cut":
				main.view.blink(0.0, 0.01)
	print("there after %d ms" % Time.get_ticks_msec())
	RenderingServer.render_loop_enabled = true
	var n := 0
	var last := -2
	while main.scene_view.is_on() and main.scene_view.shot <= end:
		# Most frames of a quick look are never saved, so they aren't drawn. Needs --fixed-fps, and no GPU particles in the game.
		var v: SceneView = main.scene_view
		var changes: bool = "joins" in args and (v.clock < 1.5 or v.clock > v._left - 0.25 or main.view.is_leaving())
		RenderingServer.render_loop_enabled = every == 1 or n % every > every - 4 or n % every == 0 or v.clock < 0.3 or changes
		await process_frame
		if main.scene_view.shot != last:
			last = main.scene_view.shot
			print("shot %d at frame %d: %d draws, %dk" % [last, n, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0])
		if "loose" not in args and main.scene_view.is_on() and n % 5 == 0 and not main.view.is_leaving():
			for fault in SceneGaps.faults(main.scene_view):
				print("  at %d: %s" % [n, fault])
		if n % every == 0 or changes and n % 4 == 0:
			RenderingServer.render_loop_enabled = true
			await RenderingServer.frame_post_draw
			if "jpg" in args:  # Quicker to save, for a whole film.
				root.get_texture().get_image().save_jpg("%s/%05d.jpg" % [args[0], n], 0.95)
			else:
				root.get_texture().get_image().save_png("%s/%05d.png" % [args[0], n])
		n += 1
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await process_frame
	for p: Dictionary in main.pictures.all():
		if p.get("scene", "") == s.id:
			print("picture: ", ProjectSettings.globalize_path(main.pictures.path_of(p)))
			break
	quit()


## The ground that a growth has brought, for a scene that shows how it came.
func _grown_for(id: String) -> void:
	var sim: Sim = main.sim
	if id == "old_crust":
		sim.state.home.terraces = ["terrace_1", "terrace_2", "terrace_3"]
	elif id in ["ledge_comes_up", "the_slope"]:
		sim.state.home.terraces = ["terrace_1", "terrace_2", "terrace_3"]
		sim.state.ledge.merge({"id": OS.get_environment("SIDE") if OS.has_environment("SIDE") else "terrace_7", "since_utc": main.clock.now(), "given": {}, "seen": false, "buds": false}, true)
	else:
		return
	main._build_home()


func _go_ashore(sim: Sim, s: Dictionary) -> void:
	var on_the_way: bool = s.place in Island.ORDER
	var landing: String = s.place if on_the_way else Shore.landing_of(s.place)
	sim.state.crab.place = landing
	sim.state.crab.whims = {}
	sim._choose_heading(main.clock.now())
	var pose: Array = main.crab_pose()
	main.crab.jump_to(pose[0], pose[1])
	main.ashore.go_down()
	while main.mode != main.Mode.SHORE:
		await process_frame
	if s.place == "dunes":
		Revive.set_step(sim, s.place, 2, main.clock.now())
		Named.do(sim, "marram", "way", main.clock.now())
	main.whereabouts.begin()
	main.ashore.dress()
	if not on_the_way:
		main.walker.enter(Vector2i(7, -6) if landing == "long_sand" else Shore.ORIGIN[s.place] + Vector2i(8, 13), main.shore.at, main.shore.can_walk)
	for i in 60:
		await process_frame
