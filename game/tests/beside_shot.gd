extends "res://tests/shot.gd"
## Pictures of a room drawn against a cottage and round what stood there: OUT NAME..., where a name is one of SCENES.
## BUILT=5 for a cottage with its second floor, WALL=wall_glazed_jun for other walls.

const SCENES := ["before", "drawn", "drawn_side", "closed", "in", "undone", "bed", "in_side"]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	seed(7)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://beside_shot.json")
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	main.look.stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	await _set_up(main, "home_day")
	lay_out(main)
	await _wait(30)
	for name: String in args.slice(1):
		if name == "drawn":
			draw_room(main, Rect2i(4, -4, 4, 3))
			main.build.close()
		elif name == "bed":
			main.sim.state.bag.seeds.pigface = 1
			main.sim.plant_seed("pigface", Vector2i(5, -2), main.clock.now() - 400000.0)
		elif name == "undone":
			main.build.go_back()
		elif name == "in":
			main.stories.go_in(main.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "cottage")[0])
			await _wait(900)
		elif name == "in_side":
			main.view.turn = 1.2
			main.view.zoom = 0.7
		if not name.begins_with("in"):
			main.walker.enter(main.free_tile_near(Vector2i(6, -3) if name != "closed" else Vector2i(3, 2)), main.home.tile_middle, main.open_at_home)
			main.view.recentre()
			main.view.zoom = 0.62
			if name == "drawn_side":
				main.view.turn = 1.35
				main.view.zoom = 0.5
		main.home.refresh()
		await _wait(90)
		main.hud._fps.visible = false
		main.look.stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		await _wait(4)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [args[0], name])
		main.look.stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	quit()


static func lay_out(main: Node) -> void:
	var sim: Sim = main.sim
	var now: float = main.clock.now()
	sim.state.home.terraces = ["terrace_1", "terrace_2"]
	sim.state.home.items = []
	sim.state.home.plants = []
	Land.forget()
	House.forget()
	sim.state.bag.materials = {"driftwood": 300, "stone": 300, "fibre": 300, "planks": 90, "glass": 90, "bricks": 300}
	for y in range(-4, 0):
		for x in [7, 8]:
			print(Groundwork.change(sim, "grass", Vector2i(x, y), now - 900000.0))
	for l: Array in [["cottage", 0, -4, 0], ["rug", 5, 1, 0], ["water_bowl", 5, -3, 0], ["stool", 4, -2, 0], ["bench", 6, 0, 0]]:
		if sim.content.objects.has(l[0]):
			sim.make(l[0])
			if sim.place_stored(l[0], Vector2i(l[1], l[2]), l[3], now).is_empty():
				print("no room for ", l)
	if OS.has_environment("BUILT"):
		var cottage: Dictionary = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "cottage")[0]
		Rooms.number_of(sim, cottage)
		cottage.built = int(OS.get_environment("BUILT"))
		Loft.raise(sim, cottage)
	for p: Array in [["taro", 5, -2], ["sea_spinach", 4, -4], ["pigface", 7, -3]]:
		sim.state.bag.seeds[p[0]] = 1
		sim.plant_seed(p[0], Vector2i(p[1], p[2]), now - 400000.0)
	main.home.refresh()


## As a finger does it.
static func draw_room(main: Node, r: Rect2i, what := OS.get_environment("WALL") if OS.has_environment("WALL") else "wall_timber") -> void:
	main.build.open()
	main.build.show_tab(1)
	main.build.what = what
	main.build.stroke = Groundwork.Stroke.new(main.sim, main.build._brush(), main.clock.now())
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			main.build.stroke.add(Vector2i(x, y))
	main.build._finish()


## Nothing is drawn meanwhile, so this needs --fixed-fps 60.
func _wait(frames: int) -> void:
	RenderingServer.render_loop_enabled = frames < 10
	for i in frames:
		await process_frame
	RenderingServer.render_loop_enabled = true
