extends "res://tests/shot.gd"
## A day on the tripod, as the phone would make it: the screen while it goes by, the film, and its page.
##   (as camera_shot.gd) -s res://tests/lapse_shot.gd -- OUT_FOLDER [PLACE]

var main: Node
var out := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	Content.early = Places.ALL
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://lapse_shot_%d.json" % OS.get_process_id())
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	root.size = Vector2i(390, 844) * int(OS.get_environment("SCALE") if OS.has_environment("SCALE") else "2")
	furnish(main)
	var sim: Sim = main.sim
	main.cover.visible = false
	main.light_override = "day"
	main.set_mode(main.Mode.HOME)
	if args.size() > 1:
		sim.state.crab.place = args[1]
		sim.state.crab.next_place = sim.content.neighbours(args[1])[0]
		var pose: Array = main.crab_pose()
		main.crab.jump_to(pose[0], pose[1])
		main.ashore.go_down()
		while main.mode != main.Mode.SHORE:
			await process_frame
	await frames(60)
	main.nipper._queue.clear()
	main.hud.hush()
	Lenses.of(sim).have = ["tripod"]
	main.postcards.open()
	await frames(20)
	main.postcards.put_lens("tripod")
	await frames(40)
	await save("opens")
	main.postcards._do("take")
	for part: float in [0.02, 0.3, 0.72, 0.95]:
		while main.postcards.lapse.is_on() and main.postcards.lapse.done < part:
			await process_frame
		await save("at_%d" % roundi(part * 100.0))
	while main.postcards.lapse.is_on():
		await process_frame
	await frames(60)
	await save("kept")
	var p: Dictionary = main.pictures.all()[0]
	DirAccess.copy_absolute(main.pictures.film_of(p), out + "/day.mov")
	print("film %d bytes, picture %d" % [FileAccess.get_file_as_bytes(main.pictures.film_of(p)).size(), FileAccess.get_file_as_bytes(main.pictures.path_of(p)).size()])
	main.postcards.close()
	main.pictures.open_page(Callable(), p)
	await frames(20)
	await save("page")
	quit()


func save(called: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/lapse_%s.png" % [out, called])


func frames(n: int) -> void:
	for i in n:
		await process_frame
