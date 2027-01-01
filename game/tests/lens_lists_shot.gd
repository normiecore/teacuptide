extends "res://tests/shot.gd"
## Mr Dace asking which list, the list among the quests, and the camera opened on one of its animals at home, as screens.
##   (as camera_shot.gd) -s res://tests/lens_lists_shot.gd -- OUT_FOLDER LIST ANIMAL

var main: Node
var out := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	Content.early = Places.ALL
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://lists_shot_%d.json" % OS.get_process_id())
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	if OS.has_environment("TEXT"):
		main.sim.state.get_or_add("options", {}).text = float(OS.get_environment("TEXT"))
		main.apply_wishes()
	root.size = Vector2i(390, 844) * int(OS.get_environment("SCALE") if OS.has_environment("SCALE") else "2")
	furnish(main)
	var sim: Sim = main.sim
	sim.state.crab.place = "long_sand"
	sim.state.crab.next_place = sim.content.neighbours("long_sand")[0]
	var pose: Array = main.crab_pose()
	main.crab.jump_to(pose[0], pose[1])
	main.cover.visible = false
	main.light_override = "day"
	main.set_mode(main.Mode.HOME)
	sim.talk("holiday")
	Folk.of(sim).about = {"long_sand": ["holiday"]}
	main.ashore.go_down()
	while main.mode != main.Mode.SHORE:
		await process_frame
	await frames(40)
	main.nipper._queue.clear()
	main.hud.hush()
	main.islanders._heard("holiday", Folk._lenses(sim), "beach")
	await frames(30)
	await save("which")
	main.hud.close()
	Folk.picks(sim, args[1], main.clock.now())
	Lenses.shot(sim, Lenses.animals(args[1]).slice(1, 3), main.clock.now())
	await frames(20)
	var task: Dictionary = Tasks.all(sim, main.words).filter(func(t: Dictionary) -> bool: return t.id == args[1])[0]
	main.hopes.open_list(task)
	await frames(10)
	main.hopes.page._unrolled = args[1]
	main.hopes.page._lay(false)
	await frames(20)
	await save("list")
	main.crabs.close_book()
	quit()


func save(called: String) -> void:
	root.get_texture().get_image().save_png("%s/lists_%s.png" % [out, called])


func frames(n: int) -> void:
	for i in n:
		await process_frame
