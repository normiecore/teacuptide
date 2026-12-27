extends "res://tests/grown_cost.gd"
## Pictures of a ledge growing out of the shell and of garden being laid on it, for a clip. Needs a display.
##   godot --path game --fixed-fps 60 --resolution 780x1688 -s res://tests/ledge_shot.gd -- OUT [terrace_5] [FRAMES]
## Growing takes over a minute in the game. Here the first two thirds of the pictures go through that quickly, and the
## rest are the laying as it is.

const TIMES := 0.62  ## The part of the pictures in which it grows.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var id: String = args[1] if args.size() > 1 else Grown.FIRST
	var count := int(args[2]) if args.size() > 2 else 90
	var main: Node = await _open(Grown.GROUND.find(id))
	var sim: Sim = main.sim
	sim.state.ledge = Ledge.fresh(0)
	sim.state.ledge.merge({"id": id, "since_utc": main.clock.now(), "seen": true}, true)
	await _see(main, [Vector2i(2, 4), 0.0, 1.0, {"yaw": -1.05, "pitch": 0.55, "distance": 46.0, "fov": 40.0, "lift": -1.0}, 9.0], false)
	main.ideas_on = false
	main.hud.visible = false
	var eye := Camera3D.new()  # The game's own goes back to where the player is.
	main.look.stage.add_child(eye)
	eye.fov = main.view.fov
	eye.far = main.view.far
	eye.global_transform = main.view.global_transform
	eye.make_current()
	process_frame.connect(eye.make_current)
	for i in count:
		var part := i / (count * TIMES)
		RenderingServer.render_loop_enabled = false  # Needs --fixed-fps. Only what is saved is drawn.
		if part < 1.0:
			sim.state.ledge.since_utc = main.clock.now() - part * Ledge.GROWS
			for k in 5:  # The shell is put together beside the game.
				OS.delay_msec(6)
				await process_frame
		else:
			if Ledge.at(sim.state) == id:
				sim.state.bag.materials.merge(sim.content.terraces[id].opens.wants, true)
				Ledge.give(sim, main.clock.now())
			for k in 5:
				await process_frame
		RenderingServer.render_loop_enabled = true
		for k in 2:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%03d.png" % [args[0], i])
	quit()
