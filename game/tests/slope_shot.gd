extends SceneTree
## Pictures of a home with ground that slopes (core/slope.gd), which no player has, and what each view costs to draw.
##   ... -s res://tests/slope_shot.gd -- OUT_FOLDER KIND [NAME:yaw:zoom:x:y[:tilt] ...]
## KIND is "flat", "shell3" (the home on Long horn, or on another by its number), "one" (one hillside), "both" (a hillside, and a level garden with a ledge behind it), "gentle" or "steep". BARE=1 leaves out everything that stands there, LAID=1 lays boards and lawn beside it.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	seed(7)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://slope_shot_%d.json" % OS.get_process_id())
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	main.look.stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	(load("res://tests/shot.gd") as Script).furnish(main)
	lay_out(main, args[1], OS.has_environment("BARE"))
	main.home.refresh()
	main.home.show_animals()
	main.hands.cancel()
	main.set_mode(main.Mode.HOME)
	main.cover.visible = false
	main.person.action = ""
	main.light_override = "day"
	main.nipper.body.visible = false
	main.nipper.set_process(false)
	main.ideas_on = false
	for shot: String in args.slice(2):
		var p := shot.split(":")
		main.walker.enter(Vector2i(int(p[3]), int(p[4])), main.home.tile_middle, main.open_at_home)
		main.view.recentre()
		main.view.turn = float(p[1])
		main.view.zoom = float(p[2])
		main.view.tilt = deg_to_rad(float(p[5])) if p.size() > 5 else main.view.tilt
		main.view.cut()
		for i in 50:
			main._close_for = 0.0
			await process_frame
		main.hud.hush()
		main.hud.visible = false
		main.home.join_now()
		main.look.stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s_%s.png" % [args[0], args[1], p[0]])
		print("COST %s %s %d %d" % [args[1], p[0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		main.look.stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	main.save_file.erase()
	quit()


## The middle garden leans up to the back one, and that goes low to high to low from left to right.
static func lay_out(main: Node, kind: String, empty := false) -> void:
	var sim: Sim = main.sim
	var now: float = main.clock.now()
	sim.state.home.items = []
	sim.state.home.plants = []
	sim.state.creatures = {}
	for id: String in ["terrace_2", "terrace_3"]:
		if id not in sim.state.home.terraces:
			sim.state.home.terraces.append(id)
			main.home.open_terrace(id)
	if kind.begins_with("shell"):
		var which := kind.trim_prefix("shell").split("_")  # shell3_1 is its smallest size.
		if which.size() > 1:
			sim.state.home.terraces = [Shell.FIXED]
		Moving._across(sim, now, which[0].to_int(), which[1].to_int() if which.size() > 1 else 0)
		main._build_home()
	elif kind == "one":
		sim.state.shell.slopes = {"all": "one"}
	elif kind == "both":
		sim.state.shell.slopes = {"terrace_1": "one", "terrace_2": "one"}
	elif kind != "flat":
		sim.state.shell.slopes = {"terrace_2": "lean", "terrace_3": "hill"} if kind == "gentle" else {"terrace_2": "steep", "terrace_3": "steep_hill"}
	if empty:
		return
	for each: Array in [["hut", -2, -10, 0], ["table", 2, -9, 0], ["bench", 1, -6, 0], ["lantern", 3, -6, 0],
			["path", -2, -7, 0], ["path", -1, -7, 0], ["path", 0, -7, 0], ["path", 1, -7, 0], ["path", 2, -7, 0], ["path", 3, -7, 0],
			["fence", -2, -5, 0], ["fence", -1, -5, 0], ["fence", 0, -5, 0], ["fence", 1, -5, 0], ["fence", 2, -5, 0],
			["path", 3, -5, 0], ["path", 3, -4, 0], ["path", 3, -3, 0], ["path", 3, -2, 0], ["path", 3, -1, 0],
			["fence", 6, -4, 0], ["fence", 6, -3, 0], ["fence", 6, -2, 0], ["fence", 6, -1, 0], ["rug", 4, -3, 0], ["water_bowl", 0, -4, 0]]:
		sim.state.bag.stored_items.append({"id": each[0], "from_place": "long_sand", "skin": null})
		if sim.place_stored(each[0], Vector2i(each[1], each[2]), each[3], now).is_empty():
			printerr("no room for %s" % [each])
	for p: Array in [["moonflower", 0, -3], ["sea_daisy", 1, -3], ["pigface", 2, -3], ["taro", 0, -2], ["moonflower", 1, -2], ["sea_daisy", 2, -2], ["taro", 0, -1], ["taro", 1, -1], ["pigface", 2, -1],
			["lilly_pilly", -2, -6], ["sea_daisy", -1, -6], ["moonflower", 0, -6], ["banana", 3, -10]]:
		sim.state.bag.seeds[p[0]] = 1
		sim.plant_seed(p[0], Vector2i(p[1], p[2]), now - 900000.0)
	if OS.has_environment("LAID"):  # Lawn beside two gardens, and bare boards.
		for t: Vector2i in [Vector2i(-1, -4), Vector2i(-1, -3), Vector2i(-1, -2), Vector2i(-1, -1), Vector2i(-2, -3), Vector2i(-2, -2), Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(-2, 0), Vector2i(6, 0), Vector2i(6, 1), Vector2i(6, 2), Vector2i(7, 1), Vector2i(-2, 1), Vector2i(-3, 0), Vector2i(-3, 1)]:
			sim.state.home.items.append({"id": "boards" if t.x < -1 and t.y >= 0 else "lawn", "tile": [t.x, t.y], "turn": 0, "uid": 90000 + sim.state.home.items.size(), "placed_utc": now - 90000.0})
		Land.forget()
	sim.tick(now)
