extends "res://tests/shot.gd"
## The camera while something is being done: the screen, the picture it took, and the screen just after.
## VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a godot --path game --rendering-driver vulkan --rendering-method mobile
##   --fixed-fps 40 --resolution 390x844 -s res://tests/busy_shot.gd -- OUT_FOLDER STATE:PASTIME...
## STATE is one from shot.gd: home_day:stars, beach_ashore_day:stones, pool_day:bath.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://busy_shot_%d.json" % OS.get_process_id())
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	if OS.has_environment("SCALE"):  # 2 is twice as sharp.
		root.size = Vector2i(390, 844) * int(OS.get_environment("SCALE"))
	for asked: String in args.slice(1):
		var parts := asked.split(":")
		await _set_up(main, parts[0])
		await frames(30)
		main.sim.mark_seen("postcard")
		main.pastimes.named(parts[1]).start()
		await frames(120)
		await save(args[0], parts[1])
		var touch: Vector2 = main.pastimes._camera.position + Vector2(25, 25)
		for down: bool in [true, false]:
			var event := InputEventScreenTouch.new()
			event.position = touch
			event.pressed = down
			main.pastimes.takes(event)
		await frames(12)
		await save(args[0], parts[1] + "_taken")
		DirAccess.copy_absolute(main.pictures.path_of(main.pictures.all()[0]), "%s/%s_kept.jpg" % [args[0], parts[1]])
		main.pastimes.leave()
		await frames(20)
	print("done")
	quit()


func frames(many: int) -> void:
	for i in many:
		await process_frame


func save(out: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
