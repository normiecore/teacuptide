extends "res://tests/silly_test.gd"
## Pictures of the silly things animals and crabs do, for looking at. Not a test. Run it as tests/housemates_shot.gd says.
## WHAT=pot,ball for some of them. OF=clay_pot for another thing to do it with.


func _init() -> void:
	OS.set_environment("ONLY", "pictures")


func shoot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].path_join(name + ".png"))


## From close by, a little above and in front, in a window of its own on the same world.
func look_at_it(name: String, at: Vector3, yaw := 0.0) -> void:
	var far := 1.7 if name.get_slice("_", 0) in ["mirror", "statue", "share", "pillow"] else 1.0
	var v := SubViewport.new()
	v.size = Vector2i(640, 640)
	v.world_3d = root.find_world_3d()
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var c := Camera3D.new()
	v.add_child(c)
	c.fov = 30.0
	c.current = true
	for i in 2:
		c.global_position = main.home.to_global(at + Basis(Vector3.UP, yaw + ([0.45, -0.9] if not name.begins_with("mirror") else [2.4, -1.9])[i]) * Vector3(0, 1.0, 2.0) * far)
		c.look_at(main.home.to_global(at + Vector3(0, 0.12, 0)))
		for k in 3:
			await RenderingServer.frame_post_draw
		v.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].path_join("%s_%d.png" % [name, i]))
	v.queue_free()


func case_pictures() -> void:
	await until(func() -> bool: return main.mode == main.Mode.WAKING, "the game opens", 60.0)
	await wait(3.0)
	root.size = Vector2i(780, 1688)
	var which := OS.get_environment("WHAT").split(",") if OS.get_environment("WHAT") else PackedStringArray(THINGS.keys() + ["hat", "share", "pillow"])
	for what in which:
		if what == "share":
			await cottage([["rug", 2, 2]])
		else:
			await yard({"hat": "", "pillow": "rug"}.get(what, OS.get_environment("OF") if OS.get_environment("OF") else THINGS.get(what, "")))
		match what:
			"hat": hat_for(CrabPlay.key(sim.crabs.data.mine[0]), OS.get_environment("HAT") if OS.get_environment("HAT") else "woolly_hat")
			"pillow":
				var one: Critters.One = main.kin.out.ones[0]
				main.kin._send(one, "cosy", thing("rug"))
				await until(func() -> bool: return one.spot == "nest" and one.asleep and one.flight.is_empty(), "asleep", 60.0)
		if OS.get_environment("AGE"):
			sim.crabs.data.mine[0].age = OS.get_environment("AGE")
			sim.crabs.data.mine[1].age = OS.get_environment("AGE")
		await wait(1.0)
		if not await begin(what):
			continue
		await wait(3.0)
		var now: Dictionary = main.silly.now
		if now.is_empty():
			print("over already: ", what)
			continue
		var who: Node3D = now.pal.node if now.has("pal") else now.one.node
		var called := what + ("_" + OS.get_environment("OF") if OS.get_environment("OF") else "") + OS.get_environment("AGE") + OS.get_environment("HAT")
		await shoot(called + "_game")
		await look_at_it(called, who.position, who.rotation.y if what != "pillow" else atan2(now.to.x - now.one.node.position.x, now.to.z - now.one.node.position.z))
		print(what, " ", now.keys(), who.position)
