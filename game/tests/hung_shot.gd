extends "res://tests/home_base.gd"
## The glass garden and the hanging garden as they stand at home, at the game's own view.
## xvfb-run -a godot --path game --rendering-driver vulkan --rendering-method mobile --resolution 390x844 --fixed-fps 60 -s res://tests/hung_shot.gd -- OUT_FOLDER [HOUR]

const POTS := [{"rings": "pot", "glaze": "white", "bands": [[0.6, "beach_glory"]]}, {"rings": "bowl", "glaze": "pigface", "bands": []}, {"rings": "pot", "glaze": "banksia", "bands": [[0.7, "white"]]}]


func _initialize() -> void:
	pictures = OS.get_cmdline_user_args()[0]
	seed(7)
	root.size = Vector2i(390, 844)
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://hung_shot.json")
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	RenderingServer.render_loop_enabled = false  # Only what is saved is drawn. It needs --fixed-fps.
	sim = main.sim
	(load("res://tests/shot.gd") as Script).furnish(main)
	sim.state.home.items = []
	sim.state.home.plants = []
	main.person.action = ""
	main.crab.drowsy = false
	main.ideas_on = false
	main.nipper.body.visible = false
	main.set_mode(main.Mode.HOME)
	main.home.refresh()
	await play()
	quit()


func play() -> void:
	var args := OS.get_cmdline_user_args()
	var hour := args[1] if args.size() > 1 else "day"
	main.light_override = hour
	var it := put("hanging_garden", Vector2i(1, 2))
	it.parts = []
	for each: Dictionary in POTS:
		it.parts.append({"id": "clay_" + each.rings, "look": {"rings": Pottery.form(each.rings), "glaze": each.glaze, "bands": each.bands}})
	for i in 3:
		plant(["beach_glory", "pigface", "moonflower"][i], Vector2i(1 + i, 2))
	put("path", Vector2i(2, 1))
	put("path", Vector2i(2, 2))
	put("path", Vector2i(2, 3))
	put("table", Vector2i(4, 4))
	jar(Vector2i(0, 4), "nest_fern", true)
	jar(Vector2i(1, 4), "moonflower", false)
	jar(Vector2i(2, 5), "coral_daisy", true)
	put("glass_garden", Vector2i(3, 5))
	main.walker.enter(Vector2i(2, 2), main.home.tile_middle, main.open_at_home)
	main.home.refresh()
	await wait(3.0)
	await shot("hung-garden-" + hour, 0)
	main.view.zoom = 0.45
	await shot("hung-close-" + hour, 0)
	var at: Vector3 = main.home.to_global(main.home.tile_middle(Vector2i(1, 4)))
	main.view.zoom = 0.25
	main.view.slide = at - main.view._focus
	main.furniture.sets.hung._touched = {}
	var first: Dictionary = sim.item_at(Vector2i(1, 4))
	main.furniture.sets.hung._touched[int(first.uid)] = 2
	main.furniture.sets.hung._breathe(first)
	await wait(2.0)
	await shot("hung-jars-" + hour, 0)


func jar(tile: Vector2i, id: String, rich: bool) -> void:
	var it := put("glass_garden", tile)
	sim.state.bag.seeds[id] = 1
	GlassGarden.put(sim, it, "seed", id)
	it.look.rich = rich


func shot(name_of: String, _n: int) -> void:
	for i in 60:
		await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [pictures, name_of])
	RenderingServer.render_loop_enabled = false
	print("%s: %d draws, %dk triangles" % [name_of, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0])
