extends "res://tests/shot.gd"
## Pictures of rooms and of the Build tray's other tabs, for looking at: OUT NAME... where a name is one of SCENES.

const SCENES := ["outside", "inside", "night", "walls", "roof", "doors", "mixed", "each", "back", "above", "above_in", "above_up", "above_walls", "above_doors", "above_night", "castle", "castle_up", "beside", "roofs_up", "shells", "home", "home_up", "home_walls", "found", "found_in", "found_walls", "found_roof", "found_night", "found_bag", "glazed", "glazed_in", "glazed_far", "glazed_night", "glazed_walls"]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	seed(7)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://house_shot.json")
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	main.look.stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	await _set_up(main, "home_day")
	var sim: Sim = main.sim
	var plain: Array = sim.state.home.items.duplicate()
	for name: String in args.slice(1):
		main.build.close()
		sim.state.home.items.assign(plain)
		House.forget()
		sim.state.bag.materials = {"driftwood": 90, "stone": 90, "fibre": 90, "shells": 90, "clay": 90, "glass": 90, "copper": 90, "bricks": 200}
		var rooms := [["wall_timber+shingle", Rect2i(3, 1, 3, 2)]]
		if name == "mixed":
			rooms = [["wall_lime+tile", Rect2i(2, -3, 4, 2)], ["wall_lime+tile", Rect2i(4, -1, 2, 1)], ["wall_stone+thatch", Rect2i(3, 1, 3, 2)]]
		elif name == "each":
			rooms = [["wall_timber+shingle", Rect2i(0, -4, 2, 2)], ["wall_lime+tile", Rect2i(3, -4, 2, 2)], ["wall_stone+turf", Rect2i(4, -1, 2, 1)], ["wall_reed+thatch", Rect2i(3, 1, 3, 2)]]
		elif name in ["outside", "inside", "night", "back"]:
			rooms = [["wall_lime+tile", Rect2i(3, 1, 3, 2)]]
		elif name.begins_with("above"):
			rooms = [["wall_stone+tile", Rect2i(2, 1, 4, 3)], ["wall_lime+tile", Rect2i(102, 1, 2, 2)], ["wall_open", Rect2i(102, 3, 4, 1)], ["wall_open", Rect2i(104, 1, 2, 2)]]
		elif name in ["beside", "roofs_up"]:
			rooms = [["wall_timber+shingle", Rect2i(1, 1, 5, 2)], ["wall_stone+tile", Rect2i(1, 3, 2, 2)], ["wall_lime+thatch", Rect2i(103, 1, 2, 2)]]
		elif name.begins_with("home"):
			rooms = [["wall_stone+shingle", Rect2i(2, 1, 4, 2)], ["wall_lime+shell", Rect2i(102, 1, 2, 2)], ["wall_open", Rect2i(104, 1, 1, 2)], ["wall_reed+thatch", Rect2i(1, -4, 3, 2)]]
		elif name.begins_with("found"):
			rooms = [["wall_clay+copper", Rect2i(0, -4, 3, 2)], ["wall_glass+glass", Rect2i(4, -4, 3, 2)], ["wall_shells+copper", Rect2i(3, 1, 3, 2)], ["wall_glass+shell", Rect2i(103, 1, 1, 2)], ["wall_open", Rect2i(104, 1, 2, 2)]]
		elif name.begins_with("glazed"):
			rooms = [["wall_glazed_longquan+tile", Rect2i(0, -4, 3, 2)], ["wall_glazed_jun+shingle", Rect2i(4, -4, 3, 2)], ["wall_glazed_kashan+tile", Rect2i(3, 1, 3, 2)], ["wall_glazed_nagashi+copper", Rect2i(103, 1, 2, 2)], ["wall_glazed_hares_fur+thatch", Rect2i(0, 1, 2, 2)]]
		elif name == "shells":
			rooms = [["wall_timber+shell", Rect2i(0, -4, 1, 1)], ["wall_timber+shell", Rect2i(2, -4, 2, 2)], ["wall_reed+shell", Rect2i(5, -4, 3, 2)], ["wall_stone+shell", Rect2i(4, 1, 2, 1)]]
		elif name.begins_with("castle"):
			rooms = [["wall_timber+shingle", Rect2i(0, -4, 6, 2)], ["wall_reed+thatch", Rect2i(100, -4, 3, 2)], ["wall_open", Rect2i(103, -4, 2, 2)], ["wall_lime+shell", Rect2i(105, -4, 1, 2)], ["wall_stone+tile", Rect2i(3, 1, 3, 2)], ["wall_lime+shell", Rect2i(104, 1, 2, 2)]]
		for room: Array in rooms:
			for y in range(room[1].position.y, room[1].end.y):
				for x in range(room[1].position.x, room[1].end.x):
					var why := Groundwork.change(sim, room[0], Vector2i(x, y), main.clock.now() - 9000.0)
					if why != "":
						print("%s %s" % [Vector2i(x, y), why])
		sim.state.bag.materials = {"driftwood": 14, "stone": 12, "fibre": 22, "clay": 9, "copper": 4, "glass": 6, "shells": 11}
		main.home.refresh()
		main.light_override = "night" if name.ends_with("night") else "day"
		main.view.recentre()
		main.hud.hush()
		var on := Vector2i(4, 2) if name == "inside" else (Vector2i(5, 5) if name in ["beside", "roofs_up"] else Vector2i(2, 4))
		if name == "glazed_in":
			on = Vector2i(4, 2)
		if name in ["above_in", "above_up", "castle_up", "home_up"]:
			on = {"above_in": Vector2i(4, 2), "above_up": Vector2i(103, 2), "castle_up": Vector2i(101, -3), "home_up": Vector2i(103, 2)}[name]
		main.walker.enter(main.free_tile_near(on), main.home.tile_middle, main.open_at_home)
		if name in ["walls", "roof", "doors", "roofs_up"]:
			main.build.open()
			main.build.show_tab(["", "walls", "roof", "doors"].find(name) if name != "roofs_up" else 2)
		if name == "found_bag":
			main.satchel.open()
		if name in ["found_walls", "found_roof"]:
			main.build.open()
			main.build.show_tab(1 if name == "found_walls" else 2)
			main.build._choose("wall_clay" if name == "found_walls" else "roof_copper")
			main.build._slide = main.build._widest()
		if name == "glazed_walls":
			sim.mark_seen("made:bricks")
			for piece: String in Wares.pieces():
				Tides.of(sim).seen_utc[piece] = 1.0
			sim.state.bag.materials.bricks = 12
			main.build.open()
			main.build.show_tab(1)
			main.build._choose("wall_glazed_kashan")
			main.build._slide = main.build._widest()
		if name in ["above_walls", "above_doors", "home_walls"]:
			main.build.open()
			main.build.show_tab(3 if name == "above_doors" else 1)
			main.build.set_high(true)
		if name == "back":
			main.view.turn_by(2.6) if main.view.has_method("turn_by") else null
		await _wait(70)
		main.hud.hush()
		main.hud._fps.visible = false
		main.look.stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		await _wait(4)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [args[0], name])
		print("DREW %s %d draws %d triangles" % [name, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		main.look.stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	main.save_file.erase()
	quit()


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame
