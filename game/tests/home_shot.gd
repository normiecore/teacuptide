extends SceneTree
## Puts things from the satchel into the garden and takes a picture of them there, with the person beside them.
## VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a -s "-screen 0 780x1688x24" godot --path game --rendering-driver vulkan
##   --rendering-method mobile --audio-driver Dummy --resolution 390x844 -s res://tests/home_shot.gd -- OUT.png THING...
## THING is an id, or id:turn, or id:turn:x:y, or id:turn:x:y:dye. Without a place it goes where there is room.
## Also: BUILT=2 (what is built in stages has so many), IN=hut or cottage (in its room, STYLE=0 to 2), BARE=1 (no buttons), LIGHT=night, ZOOM=0.5, TILT=60, USE=id (touches it first), WAIT=2 (seconds before the picture), AT=x,y (what the
## view turns about, as a tile), YAW=0.6, FULL=1 (a full satchel), OPEN=making SHOW=lantern KNOW=5 (the cloth laid out, with five new things learnt), FILM=8 (that many pictures, OUT_0.png and on, a fifth of a second apart).


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://home_shot_%d.json" % OS.get_process_id())
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	(load("res://tests/shot.gd") as Script).furnish(main)
	var sim: Sim = main.sim
	var now: float = main.clock.now()
	sim.state.home.items = []
	sim.state.home.plants = []
	sim.state.creatures = {}
	for id: String in ["terrace_2", "terrace_3"]:
		if id not in sim.state.home.terraces:
			sim.state.home.terraces.append(id)
			main.home.open_terrace(id)
	var last := Vector2i(3, 3)
	if OS.has_environment("IN"):
		sim.state.bag.stored_items.append({"id": OS.get_environment("IN"), "from_place": "long_sand", "skin": null})
		var house := sim.place_stored(OS.get_environment("IN"), Vector2i(1, 1), 0, now)
		main.home.refresh()
		var n := Rooms.number_of(sim, house)
		Rooms.all(sim)[str(n)].style = int(OS.get_environment("STYLE")) if OS.has_environment("STYLE") else 0
		Rooms.all(sim)[str(n)].items = []
		main.rooms._put_up(int(house.uid), n)
	for each: String in args.slice(1):
		var p := each.split(":")
		var turn := int(p[1]) if p.size() > 1 else 0
		sim.state.bag.stored_items.append({"id": p[0], "from_place": "long_sand", "skin": p[4] if p.size() > 4 else null})
		var to: Variant = Vector2i(int(p[2]), int(p[3])) if p.size() > 3 else null
		for level: String in sim.state.home.terraces:
			var r := Content.rect_of(level)
			for y in r.size.y:
				for x in r.size.x:
					if to == null and sim.can_place(p[0], r.position + Vector2i(x, y), turn):
						to = r.position + Vector2i(x, y)
		if to == null or sim.place_stored(p[0], to, turn, now).is_empty():
			printerr("no room for " + each)
			continue
		last = to
		if OS.has_environment("BUILT") and Stages.has(main.content, p[0]):
			sim.state.home.items[-1].built = int(OS.get_environment("BUILT"))
	main.home.refresh()
	main.home.show_animals()
	main.hands.cancel()
	main.set_mode(main.Mode.HOME)
	main.cover.visible = false
	main.person.action = ""
	main.light_override = OS.get_environment("LIGHT") if OS.has_environment("LIGHT") else "day"
	main.nipper.body.visible = false
	main.nipper.set_process(false)
	main.ideas_on = false
	if OS.has_environment("AT"):
		var at := OS.get_environment("AT").split(",")
		last = Vector2i(int(at[0]), int(at[1]))
	main.walker.enter(main.free_tile_near(last), main.home.tile_middle, main.open_at_home)
	main.view.zoom = float(OS.get_environment("ZOOM")) if OS.has_environment("ZOOM") else 0.5
	if OS.has_environment("TILT"):
		main.view.tilt = deg_to_rad(float(OS.get_environment("TILT")))
	if OS.has_environment("YAW"):
		main.view.turn = float(OS.get_environment("YAW"))
	main.view.cut()
	for i in 20:
		await process_frame
	if OS.has_environment("USE"):
		for item: Dictionary in sim.state.home.items:
			if item.id == OS.get_environment("USE"):
				main._touch_thing(item)
				break
	if OS.has_environment("OPEN"):
		if OS.has_environment("KNOW"):  # So many of the things that are learnt later.
			for id: String in sim.content.by_day().slice(0, int(OS.get_environment("KNOW"))):
				Patterns.learn(sim, id, now)
		if OS.has_environment("FULL"):  # As it is after some weeks.
			for id: String in sim.content.plants:
				sim.state.bag.seeds[id] = 2
				sim.state.bag.gifts[id] = 1
			for id: String in ["bench", "table", "lantern", "rug", "pot"]:
				sim.state.bag.stored_items.append({"id": id})
			sim.state.bag.keepsakes = ["s_teapot", "k_spoon", "k_key", "k_button"]
			sim.state.kitchen.dishes = {"taro_pudding": 2, "herbed_coconut": 1, "toasted_coconut": 1, "storm_soup": 1}
			sim.state.bag.materials = {"driftwood": 9, "stone": 4, "fibre": 7}
		main.satchel.open(OS.get_environment("OPEN"), OS.get_environment("SHOW"))
	main.hud.hush()
	main.hud.visible = not OS.has_environment("BARE")
	await create_timer(float(OS.get_environment("WAIT")) if OS.has_environment("WAIT") else 1.0).timeout
	for i in int(OS.get_environment("FILM")) if OS.has_environment("FILM") else 1:
		await RenderingServer.frame_post_draw
		var path: String = args[0] if not OS.has_environment("FILM") else args[0].replace(".png", "_%d.png" % i)
		root.get_texture().get_image().save_png(path)
		await create_timer(0.2).timeout
	print("%d draws, %dk triangles" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0])
	quit()
