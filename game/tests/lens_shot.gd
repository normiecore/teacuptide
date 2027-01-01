extends "res://tests/shot.gd"
## The camera's three lenses, a note about an animal, and By hand, as screens and as the pictures it takes.
##   (as camera_shot.gd) -s res://tests/lens_shot.gd -- OUT_FOLDER PLACE ANIMAL KIND LIGHT [cost]
## PLACE is one of Shore's, such as river_mouth, and ANIMAL an id that is seen there. With "cost" it also says what blur costs here.

var main: Node
var out := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	Content.early = Places.ALL
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://lens_shot_%d.json" % OS.get_process_id())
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
	sim.state.crab.place = args[1]
	sim.state.crab.next_place = sim.content.neighbours(args[1])[0]
	var pose: Array = main.crab_pose()
	main.crab.jump_to(pose[0], pose[1])
	main.cover.visible = false
	main.light_override = args[4]
	main.set_mode(main.Mode.HOME)
	var spots: Array = Wildlife.all()[args[2]].where.filter(func(w: Dictionary) -> bool: return w.place == args[1])
	main.wildlife._drawn["%s %d %s" % [args[1], int(sim.state.visit.number), args[4]]] = [{"id": args[2], "kind": int(args[3]), "spot": spots[0].spot, "count": 2}]
	main.ashore.go_down()
	while main.mode != main.Mode.SHORE:
		await process_frame
	await frames(40)
	main.nipper._queue.clear()
	main.hud.hush()
	main.postcards.open()
	await frames(30)
	await save("normal")
	main.postcards._do("wide")
	await frames(30)
	tell_cost("wide")
	await save("wide")
	main.postcards._do("long")
	await frames(40)
	tell_cost("long")
	var who: Array = main.postcards.spotting.everybody().filter(func(w: Dictionary) -> bool: return w.get("id", "") == args[2])
	print("there: %d, on %s" % [who.size(), main.postcards.subject.get("id", "nobody")])
	if not who.is_empty():
		main.postcards.look_at_them(who[0])
		await frames(40)
	await save("long")
	main.postcards.camera.close_note()
	main.view.zoom = main.view.limits()[0] * 1.3
	await frames(30)
	await save("closer")
	await taken("auto")
	main.postcards._set_by_hand("hand", 0)
	await frames(5)
	await save("hand")
	for each: Array in [["f28", 0, Glass.time], ["f16", 5, Glass.time], ["slow", 5, 6]]:
		Glass.stop = each[1]
		Glass.time = each[2]
		await frames(4)
		await save("hand_" + each[0])
		await taken(each[0])
	if args.size() > 5:
		await cost()
	quit()


func taken(name: String) -> void:
	var picture: Image = await main.postcards.photograph(main.postcards.lens_of(main.postcards.camera.window()))
	picture.save_jpg("%s/taken_%s.jpg" % [out, name], 0.92)


func tell_cost(what: String) -> void:
	print("%s: %d draws, %dk triangles" % [what, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0])


## The same view with blur and without, by turns, so that a busy computer spoils both alike.
func cost() -> void:
	var stage: RID = main.look.stage.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(stage, true)
	main.look.rate = func() -> int: return 60  # Or this slow computer would do without it.
	Postcards._spared = false
	Glass.stop = 0
	var took := [0.0, 0.0]
	for i in 6:
		Postcards._spared = i % 2 == 1
		await frames(3)
		for j in 6:
			await process_frame
			took[i % 2] += RenderingServer.viewport_get_measured_render_time_gpu(stage) / 18.0
	print("drawing the world: %.1f ms with blur, %.1f without" % took)


func frames(many: int) -> void:
	for i in many:
		await process_frame


func save(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
