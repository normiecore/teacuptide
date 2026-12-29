extends "res://tests/shot.gd"
## Pictures from inside a house, as play/inside_view.gd shows it: OUT NAME..., where a name is what it is and, after dots,
## where they stand, which way they look (radians), and the hour: hut, cottage0, cottage3, cottage5, loft3, loft4, loft5, or a drawn house of ROOFS or SHAPES.
## Needs --fixed-fps 60.

const THINGS := [["bookcase", 0, 2, 0], ["stove", 0, 0, 0], ["floor_lamp", 0, 5, 0], ["round_rug", 0, 3, 2], ["armchair", 3, 5, 1], ["log_stool", 0, 4, 1], ["bed", 1, 0, 3]]
const SHAPES := {"ell": [Rect2i(1, 0, 5, 3), Rect2i(1, 3, 3, 2)], "tee": [Rect2i(0, 0, 5, 2), Rect2i(1, 2, 2, 1)], "small": [Rect2i(2, 1, 2, 2)], "house": [Rect2i(1, 0, 5, 4)]}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	seed(7)
	for name: String in args.slice(1):
		var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
		main.save_file = SaveFile.new("user://inside_shot_%d.json" % OS.get_process_id())
		main.save_file.erase()
		root.add_child(main)
		while main.mode == main.Mode.LOADING:
			await process_frame
		RenderingServer.render_loop_enabled = false  # Nothing is drawn while it waits, so this needs --fixed-fps 60.
		var parts := name.split("-")
		await set_up_inside(main, parts[0])
		for part in parts.slice(1):
			if part.begins_with("at"):
				var at := part.substr(2).split(",")
				var corner: Vector2i = main.home.sim.tiles_of(main.rooms.room.level)[0] if main.rooms.on() else Vector2i.ZERO
				main.walker.enter(corner + Vector2i(int(at[0]), int(at[1])), main.home.tile_middle, main.open_at_home)
			elif part.begins_with("up"):
				var at := part.substr(2).split(",")
				main.walker.enter(House.up(Vector2i(int(at[0]), int(at[1]))), main.home.tile_middle, main.open_at_home)
			elif part.begins_with("look"):
				main.person.rotation.y = float(part.substr(4))
			elif part in ["dawn", "day", "dusk", "night"]:
				main.light_override = part
		var turn: float = main.person.rotation.y
		main.inside.begin()
		main.view.cut()
		for i in 60:
			main.person.rotation.y = turn
			await process_frame
		if "long" in parts:
			for i in 240:
				main.person.rotation.y = turn
				await process_frame
		if OS.has_environment("WHO"):
			var box: AABB = main.home.global_transform * AABB(Home.at(Vector2i(1, 0), Shell.ELSEWHERE) + Vector3(-0.4, 0.4, -0.40), Vector3(4.8, 1.8, 0.15))
			for node: Node in main.find_children("*", "GeometryInstance3D", true, false):
				if node.is_visible_in_tree() and node is MeshInstance3D and node.mesh and (node.global_transform * node.get_aabb()).intersects(box):
					var n := 0
					for v: Vector3 in node.mesh.get_faces():
						n += int(box.has_point(node.global_transform * v))
					if n:
						print("SHOT who ", node.get_path(), " ", n, " ", node.get_meta_list())
				elif node.is_visible_in_tree() and node is MultiMeshInstance3D and (node.global_transform * node.get_aabb()).intersects(box):
					print("SHOT many ", node.get_path(), " ", node.multimesh.instance_count, " ", node.get_parent().get_script().resource_path if node.get_parent().get_script() else "")
		if "wide" in parts:
			main.inside.wide = true
			for i in 90:
				await process_frame
		if "camera" in parts:  # The camera out of the satchel, held up indoors, the picture it takes, and that picture drawn again.
			main.postcards.open()
			for i in 60:
				await process_frame
			RenderingServer.render_loop_enabled = true
			for i in 4:
				await process_frame
			var lens: Dictionary = main.postcards.lens_of(main.postcards.camera.window())
			(await main.postcards.photograph(lens) as Image).save_png("%s/%s_taken.png" % [args[0], name])
			var again: Image = await DrawnAgain.draw(main, DrawnAgain.line(main, lens))
			if again:
				again.save_png("%s/%s_again.png" % [args[0], name])
			for i in 4:
				await process_frame
		main.hud._fps.visible = false
		RenderingServer.render_loop_enabled = true
		for i in 6:
			main.person.rotation.y = turn
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [args[0], name])
		RenderingServer.render_loop_enabled = true  # Opening waits for pictures of its own.
		var drew := [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)]
		print("SHOT ", name, " near ", main.view.near, " eye ", main.home.to_local(main.view.global_position), " ", main.view.shot, " turn ", snappedf(main.view.turn, 0.01), " drew ", drew, " gone ", main.inside._gone.keys().map(func(uid: int) -> String: return main.home.sim.by_uid(uid).get("id", "?")))
		if OS.has_environment("WHO"):
			var ask: PackedStringArray = OS.get_environment("WHO").split(",")
			if ask.size() == 2:  # What is drawn at that point of the picture, nearest first.
				await RenderingServer.frame_post_draw
				var was := root.get_texture().get_image().get_pixel(int(ask[0]), int(ask[1]))
				main.process_mode = Node.PROCESS_MODE_DISABLED
				for node: Node in main.find_children("*", "GeometryInstance3D", true, false):
					if node.is_visible_in_tree():
						node.layers = 0
						await process_frame
						await RenderingServer.frame_post_draw
						var now := root.get_texture().get_image().get_pixel(int(ask[0]), int(ask[1]))
						node.layers = 1
						if absf(now.r - was.r) + absf(now.g - was.g) + absf(now.b - was.b) > 0.1:
							print("SHOT hides ", str(node.get_path()).right(90), " ", node.global_transform.basis.get_scale(), " ", node.get_aabb(), " in home ", main.home.to_local(node.global_position), node.get_meta_list())
				main.process_mode = Node.PROCESS_MODE_INHERIT
			for g: Dictionary in main.home.houses._groups.values():
				print("SHOT full ", g.full.map(func(n: Node3D) -> bool: return n.visible), g.lines, " they ", main.home.to_local(main.person.global_position))
				for part: Dictionary in g.cover:
					if part.has("with"):
						print("SHOT part ", part.past, part.with, " ", part.node.visible, " ", part.node.is_visible_in_tree(), " ", part.node.position, part.mesh.get_aabb())
		main.queue_free()
		for i in 5:
			await process_frame
	quit()


## Puts the person in the middle of it, with some furniture.
static func set_up_inside(main: Node, what: String) -> void:
	furnish(main)
	var tree: SceneTree = main.get_tree()
	var sim: Sim = main.sim
	var now: float = main.clock.now()
	sim.state.home.items = []
	sim.state.home.plants = []
	sim.state.creatures = {}
	sim.mark_seen("told:walls")
	sim.mark_seen("told:deck")
	sim.mark_seen("told:loft")
	main.cover.visible = false
	main.light_override = "day"
	main.nipper.body.visible = false
	main.nipper.set_process(false)
	main.ideas_on = false
	if what == "hut" or what.begins_with("cottage") or what.begins_with("loft"):
		var id := "hut" if what == "hut" else "cottage"
		sim.state.bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null})
		var house := sim.place_stored(id, Vector2i(1, 1), 0, now)
		var n := Rooms.number_of(sim, house)
		Rooms.all(sim)[str(n)].items = []
		var built := int(what.substr(id.length())) if id == "cottage" and what.begins_with("cottage") else int(what.substr(4)) if what.begins_with("loft") else 0
		if built > 0:
			house.built = built
			Loft.raise(sim, house)
		main.home.refresh()
		if what.begins_with("loft"):
			n = Loft.above(n)
		main.rooms._put_up(int(house.uid), n)
		var r := Content.rect_of(main.rooms.room.level)
		put_in(main, r.position, r.size)
		main.set_mode(main.Mode.HOME)
		main.walker.enter(main.free_tile_near(r.position + r.size / 2), main.home.tile_middle, main.open_at_home)
	else:
		var bits := what.split("+")  # house+thatch, ell+tile+up
		sim.state.bag.materials = {"driftwood": 900, "stone": 900, "fibre": 900, "planks": 90, "glass": 90, "bricks": 300, "clay": 900, "shells": 900, "copper": 90}
		for id: String in ["terrace_1", "terrace_2"]:
			if id not in sim.state.home.terraces:
				sim.state.home.terraces.append(id)
		Land.forget()
		House.forget()
		for up: bool in ([false, true] if "up" in bits or "balcony" in bits else [false]):
			for r: Rect2i in SHAPES[bits[0]]:
				for x in range(r.position.x, r.end.x):
					for y in range(r.position.y, r.end.y):
						var t := Vector2i(x, y)
						Groundwork.change(sim, "wall_open" if up and "balcony" in bits and x < 3 else "wall_timber+" + bits[1], House.up(t) if up else t, now - 900000.0)
		main.home.refresh()
		if bits[0] != "small":
			put_in(main, SHAPES[bits[0]][0].position, SHAPES[bits[0]][0].size)
		main.set_mode(main.Mode.HOME)
		main.walker.enter(main.free_tile_near(SHAPES[bits[0]][0].position + (Vector2i(2, 2) if bits[0] != "small" else Vector2i.ONE)), main.home.tile_middle, main.open_at_home)
	main.home.refresh()
	main.hud.hush()
	main.hud.set_goal("")
	await tree.process_frame


static func put_in(main: Node, corner: Vector2i, size: Vector2i) -> void:
	for p: Array in THINGS:
		if p[2] >= size.x or p[3] >= size.y or size.x < 5 and p[0] in ["bed", "armchair"]:
			continue
		main.sim.state.bag.stored_items.append({"id": p[0], "from_place": "long_sand", "skin": null})
		if main.sim.place_stored(p[0], corner + Vector2i(p[2], p[3]), p[1], main.clock.now()).is_empty():
			main.sim.state.bag.stored_items.pop_back()
	for i: Dictionary in main.sim.state.home.items:
		if i.id in ["stove", "floor_lamp"] and not main.sim.is_on(i):
			main.sim.switch(i)
