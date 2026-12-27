extends "res://tests/tea_guests_test.gd"
## A picture of company for tea in the garden, and what it costs to draw. Not a test. Give it a folder after `--`, and a real
## display, as for housemates_shot.gd.


func _init() -> void:
	OS.set_environment("ONLY", "pictures")


func shoot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].path_join(name + ".png"))
	print("%s: %d draws, %d triangles" % [name, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])


func put(id: String, at: Vector2i, turn := 0, more := {}) -> Dictionary:
	sim.state.bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null}.merged(more))
	return sim.place_stored(id, at, turn, main.clock.now())


func case_pictures() -> void:
	await until(func() -> bool: return main.mode == main.Mode.WAKING, "the game opens", 60.0)
	root.size = Vector2i(1200, 1200)
	await quiet_home([])
	company()
	for id: String in Named.all():
		for c: Dictionary in Named.chapters(id):
			Named._kept(sim, id).told[c.id] = main.clock.now() - 90000.0
	var table := put("dining_table", Vector2i(1, 2))
	for each: Array in [[Vector2i(1, 3), 2], [Vector2i(2, 3), 2], [Vector2i(1, 1), 0], [Vector2i(2, 1), 0]]:
		put("dining_chair", each[0], each[1])
	var cupboard := put(Meals.CUPBOARD, Vector2i(5, 5))
	for glaze: String in ["celadon", "tenmoku", "cobalt"]:
		Holds.on(cupboard)
		sim.state.bag.stored_items.append({"id": "clay_cup", "from_place": "long_sand", "skin": null, "look": {"rings": Pottery.form("cup"), "glaze": glaze}})
		main.furniture.sets.dining.put_ware(cupboard, {"kind": "thing", "id": "clay_cup", "key": Sim.look_key(sim.state.bag.stored_items[-1])})
	put("clay_teapot", Vector2i(4, 3), 0, {"look": {"rings": Pottery.form("teapot"), "glaze": "cobalt"}})
	Tea.put_pot(sim, table, sim.state.home.items[-1])
	for id: String in ["coast_rosemary", "ginger", "lilly_pilly", "sea_daisy", "beach_hibiscus"]:
		main.sim.state.home.plants.append({"id": id, "uid": sim._uid(), "tile": [5, ["coast_rosemary", "ginger", "lilly_pilly", "sea_daisy", "beach_hibiscus"].find(id)], "stage": 3, "from_place": "long_sand", "planted_utc": 0.0, "cared_this_stage": true, "stage_ready_utc": null, "gift_ready_utc": main.clock.now() - 1.0})
	main.home.refresh()
	main.tea_guests._tea = main.tea
	if not main.tea.poured.is_connected(main.tea_guests._on_poured):
		main.tea.poured.connect(main.tea_guests._on_poured)
	main.furniture.sets.dining.touch(Meals.chair_at(sim, table, 3), Vector2.ZERO)
	await wait(6.0)
	main.view.zoom = 0.42
	await wait(3.0)
	await shoot("0_before")
	main.tea.fill(table, [{"id": "ginger", "dry": true}, {"id": "coast_rosemary", "dry": false}])
	await wait(7.0)
	var uid := str(int(Kin.about(sim)[0].uid))
	for who: Array in [["kin", uid, "Pocket"], ["folk", "nell", "Nell"], ["named", "doris", "Doris"]]:
		main.tea_guests.invite({"kind": who[0], "id": who[1], "name": who[2]})
		await wait(14.0)  # Short seconds, with so few frames to one.
		await sits(who[1])
	await wait(4.0)
	main.hud.hush()
	main.set_process(false)
	var middle: Vector3 = main.home.things[int(table.uid)].global_position + Vector3(0, 0.75, 0)
	main.view.global_position = middle + Vector3(3.6, 3.0, 1.4)
	main.view.look_at(middle)
	main.view.fov = 36.0
	main.hud.visible = false
	await shoot("1_garden")
