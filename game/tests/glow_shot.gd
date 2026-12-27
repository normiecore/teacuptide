extends "res://tests/glow_test.gd"
## Pictures of the glowing and hanging things in a drawn house, by day and at night, and of fruit on the drying rack.
## VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a -s "-screen 0 780x1688x24" godot --path game --rendering-driver vulkan
##   --rendering-method mobile --audio-driver Dummy --fixed-fps 15 --resolution 390x844 -s res://tests/glow_shot.gd -- FOLDER


## As in home_base.gd, but it waits as long as the first drawing takes, which without a graphics card is minutes.
func _initialize() -> void:
	pictures = OS.get_cmdline_user_args()[0]
	await process_frame
	root.size = Vector2i(390, 844)
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://glow_shot_%d.json" % OS.get_process_id())
	main.save_file.erase()
	root.add_child(main)
	sim = main.sim
	while main.mode == main.Mode.LOADING:
		await process_frame
	(load("res://tests/shot.gd") as Script).furnish(main)
	sim.state.home.items = []
	sim.state.home.plants = []
	sim.state.creatures = {}
	main.ideas_on = false
	main.nipper.body.visible = false
	main.nipper.set_process(false)
	main.cover.visible = false
	main.person.action = ""
	main.set_mode(main.Mode.HOME)
	await play()
	for f in failures:
		printerr("FAILED: " + f)
	quit()


func play() -> void:
	sim.state.bag.stored_items.clear()
	sim.state.bag.materials = {}
	own_pot_and_picture()
	draw_house()
	var now: float = main.clock.now()
	var hung := {}
	for each: Array in [["coloured_window", 1, {}], ["fruit_garland", 2, {"dried": ["starfruit", "mango", "fig"]}], ["framed_painting", 3, {}], ["coloured_window", 4, {"design": "shell"}]]:
		var item := {"id": each[0], "from_place": "long_sand", "skin": null, "look": each[2]}
		if each[0] == "framed_painting":
			item.parts = [{"id": "painting", "skin": null, "look": {"painting": painted}}]
		sim.state.bag.stored_items.append(item)
		hung[each[1]] = sim.place_stored(("hung_" if each[0] == "framed_painting" else "") + each[0], Vector2i(each[1], 1), 0, now)
	stand("pot_lamp", Vector2i(4, 3), [pot])
	stand("framed_painting", Vector2i(2, 5), [{"id": "painting", "skin": null, "look": {"painting": painted}}])
	var rack := put("drying_rack", Vector2i(4, 5))
	for i in 4:
		sim.state.bag.gifts[["starfruit", "banana", "papaya", "finger_lime"][i]] = 1
		Holds.put(sim, rack, "gift", ["starfruit", "banana", "papaya", "finger_lime"][i], now - 90000.0 * float(i % 2))
	main.home.refresh()
	main.hud.visible = false
	main.walker.enter(Vector2i(1, 3), main.home.tile_middle, main.open_at_home)
	main.view.zoom = 0.42
	main.light_override = "day"
	main.view.cut()
	await wait(3.0)
	await take_it("glow-room-day")
	main.light_override = "night"
	await wait(3.0)
	await take_it("glow-room-night")
	main.light_override = "day"
	for i: int in [1, 4]:
		if not hung[i].is_empty():
			hung[i].look = {"design": ["flower", "crab"][int(i == 4)]}
	main.home.refresh()
	await wait(3.0)
	await take_it("glow-room-other")
	main.walker.enter(Vector2i(3, 6), main.home.tile_middle, main.open_at_home)
	main.view.cut()
	await wait(3.0)
	await take_it("glow-garden-day")


func own_pot_and_picture() -> void:
	pot = {"id": "clay_teapot", "skin": null, "look": {"rings": Pottery.form("teapot"), "glaze": "coast_rosemary", "bands": [[0.5, "white"]]}}
	painted = Paintings.add(sim, a_view())


func stand(id: String, tile: Vector2i, parts: Array) -> void:
	sim.state.bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null, "parts": parts})
	check(not sim.place_stored(id, tile, 0, main.clock.now()).is_empty(), "there is room for %s" % id)


func take_it(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [pictures, name])
