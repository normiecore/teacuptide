extends "res://tests/shot.gd"
## A touch, the camera and the Field Journal, as screens.
##   (as camera_shot.gd) -s res://tests/journal_shot.gd -- OUT_FOLDER PLACE LIGHT ANIMAL KIND [ANIMAL KIND]...

var main: Node
var out := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	Content.early = Places.ALL
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://journal_shot_%d.json" % OS.get_process_id())
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	if OS.has_environment("TEXT"):
		main.sim.state.get_or_add("options", {}).text = float(OS.get_environment("TEXT"))
		main.apply_wishes()
	root.size = Vector2i(390, 844) * 2
	furnish(main)
	var sim: Sim = main.sim
	sim.state.crab.place = args[1]
	sim.state.crab.next_place = sim.content.neighbours(args[1])[0]
	var pose: Array = main.crab_pose()
	main.crab.jump_to(pose[0], pose[1])
	main.cover.visible = false
	main.light_override = args[2]
	main.set_mode(main.Mode.HOME)
	var who := []
	for i in range(3, args.size(), 2):
		var spots: Array = Wildlife.all()[args[i]].where.filter(func(w: Dictionary) -> bool: return w.place == args[1])
		who.append({"id": args[i], "kind": int(args[i + 1]), "spot": spots[0].spot, "count": 1})
	main.wildlife._drawn["%s %d %s" % [args[1], int(sim.state.visit.number), args[2]]] = who
	main.ashore.go_down()
	while main.mode != main.Mode.SHORE:
		await process_frame
	await frames(40)
	main.nipper._queue.clear()
	main.hud.hush()
	main.hud._fps.visible = false
	Lenses.of(sim).have = Glass.LENSES.keys().slice(1)
	print("there: %s" % [main.wildlife.ashore.values().map(func(c: Critters) -> Array: return c.ones.map(func(o: Critters.One) -> String: return "%s %d" % [o.id, o.kind]))], " ", main.wildlife.ashore.keys(), main.wildlife._drawn.keys())
	for each: Dictionary in who:
		for where: Critters in main.wildlife.ashore.values():
			for one: Critters.One in where.ones:
				if one.id == each.id:
					main.wildlife.naming.touch(one, where)
					await frames(20)
					main.wildlife.naming.tap_name(Wildlife.everyday(one.id, one.kind))
					await frames(30)
					await save("touch_" + one.id)
					main.hud.close()
					await frames(40)
					main.wildlife.open_page_of(one.id, one.kind)
					await frames(20)
					await save("met_" + one.id)
					main.crabs.close_book()
					main.postcards.open_at(one.node)
					for i in 2:
						await frames(70)
						if i == 0:
							await save("note_" + one.id)
						main.postcards._take()
						while main.postcards._busy:
							await process_frame
						await frames(45)
						if i == 0:
							await save("taken_" + one.id)
						main.postcards.turned(Vector2(30, 10) * (i + 1))
					main.postcards.close()
					main.wildlife.open_page_of(one.id, one.kind)
					await frames(30)
					await save("page_" + one.id)
					main.crabs.book._slides.scroll_vertical = 9999
					await frames(6)
					await save("page_end_" + one.id)
					main.crabs.close_book()
					break
	AnimalBook.tab = Wildlife.all()[args[3]].tab
	main.wildlife.open_page()
	AnimalBook.tab = Wildlife.all()[args[3]].tab
	main.crabs.book.show_kinds()
	await frames(60)
	await save("journal")
	quit()


func frames(n: int) -> void:
	for i in n:
		await process_frame


func save(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
