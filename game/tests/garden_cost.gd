extends "res://tests/shot.gd"
## What the fullest garden there can be costs to draw: a home after sixty days with every extra square laid, all of it
## planted. From all round, near and far, standing in two places. Prints each view and the worst.
##   xvfb-run godot --path game --rendering-driver vulkan --rendering-method mobile -s res://tests/garden_cost.gd -- OUT [bare] [things] [pictures] [night] [drawn] [houses] [tall] [tower] [found] [budget] [middle_z34_t288] [only]
## The name of a view lists what it is made of (not with "pictures", for it takes a minute or two), and "only" leaves out the views that aren't named.
## "mm16" is what the camera sees through the wide lens at 16 mm, and so on up to 35.
## "budget" lets the game keep each view within what a phone can draw, as it does when played. Without it, every view is drawn in full.
## "bare" leaves the squares out. "things" puts one of everything there is in the garden in place of what the home has.
## "houses" puts up as many rooms as there can be, in every kind of wall and roof, and "tall" half as many with a floor on each, "tower" makes those ten floors high and stands further back, and "found" makes those of shells and copper. "drawn" covers every tile with ground from the Build tray, in pieces of four, so that animals come. "glass" puts the whole large glasshouse, full of plants, in place of what stood in the front, "inside" stands in those houses and looks round from close by, always with the budget, "bath" the whole bath house, and "boat" the sailing boat beside it.

const TURNS := 10
const ZOOMS := [1.0, 0.6, 0.34]  ## As it opens, nearer, and as near as it goes.
const STANDS := {"front": Vector2i(2, 4), "middle": Vector2i(3, -2)}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	seed(7)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://places.json")
	main.save_file.write(SaveFile.decode(FileAccess.get_file_as_string("res://tests/home_full.json")))
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	main.look.stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	await _set_up(main, "full_night" if "night" in args else "full_day")
	if "things" in args:
		_one_of_each(main)
	if "bare" not in args:
		lay_all(main)
	if "glass" in args:
		_large_glasshouse(main)
	if "bath" in args:
		_bath_house(main)
	if "boat" in args:
		_boat(main)
	if "drawn" in args:
		main.sim.state.bag.materials = {"driftwood": 999, "stone": 999, "fibre": 999}
		for level: String in main.sim.state.home.terraces:
			for tile: Vector2i in main.sim.tiles_of(level):
				for what: String in [["sand", "stone", "moss", "soil", "boards"][posmod(tile.x / 2 + tile.y / 2 * 2 + 20, 5)], "moss"]:
					if Groundwork.change(main.sim, what, tile, main.clock.now() - 9000.0) in ["", "same"]:
						break
		main.home.refresh()
	if "houses" in args or "tall" in args:
		main.sim.state.bag.materials = {"driftwood": 999, "stone": 999, "fibre": 999, "shells": 999, "clay": 999, "glass": 999, "copper": 999}
		var rooms := [[Rect2i(0, 0, 3, 2), "wall_timber+shingle"], [Rect2i(4, 0, 2, 3), "wall_lime+tile"], [Rect2i(0, -4, 3, 2), "wall_stone+turf"], [Rect2i(4, -4, 3, 2), "wall_reed+thatch"]]
		if "tall" in args:
			rooms = [[Rect2i(0, 0, 3, 2), "wall_stone+tile"], [Rect2i(1, -4, 3, 2), "wall_timber+shingle"], [Rect2i(100, 0, 2, 2), "wall_lime+shell"], [Rect2i(102, 0, 1, 2), "wall_open"], [Rect2i(101, -4, 3, 2), "wall_reed+thatch"]]
		if "found" in args:  # The dearest walls to draw, everywhere.
			for room: Array in rooms:
				if room[1] != "wall_open":
					room[1] = "wall_shells+copper"
		for room: Array in rooms:
			for x in range(room[0].position.x, room[0].end.x):
				for y in range(room[0].position.y, room[0].end.y):
					Groundwork.change(main.sim, room[1], Vector2i(x, y), main.clock.now() - 9000.0)
		main.home.refresh()
		if "tower" in args:
			_raise(main)
		print("%d squares of house" % House.map(main.sim).size())
	var began := Time.get_ticks_msec()
	main.home.join_now()
	print("joined in %d ms" % (Time.get_ticks_msec() - began))
	for i in 60:
		await process_frame
	var stage: RID = main.look.stage.get_viewport_rid()
	var worst := [0, 0]
	if "inside" in args:
		await _inside(main, "tall" in args)
		quit()
		return
	for stand: String in STANDS:
		main.walker.enter(STANDS[stand], main.home.tile_middle, main.open_at_home)
		for zoom: float in ZOOMS:
			for i in TURNS:
				var name := "%s_z%d_t%d" % [stand, zoom * 100, i * 360 / TURNS]
				if "only" in args and name not in args:
					continue
				main.hud.hush()
				main._close_for = 0.0  # Nor what the game would have shown by itself.
				main.set_mode(main.Mode.HOME)
				main.view.recentre()
				main.view.turn = i * TAU / TURNS
				main.view.zoom = zoom
				if "tower" in args:
					main.view.zoom *= 2.6
				main.view.cut()
				for arg: String in args:
					if arg.begins_with("mm"):  # As the camera sees it, such as mm16.
						Lenses.of(main.sim).have = ["long", "macro", "wide", "night"]
						main.postcards.close()
						main.postcards.open()
						main.postcards.put_lens("wide")
						main.postcards.slide_to("length", float(arg.substr(2)))
						main.postcards.camera.hush()
						await process_frame
				await process_frame
				main.home.join_now()
				main.look.stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
				main.look.budget.at = 0
				main.look.budget.now = 1.0
				main.look.budget._wait = 0 if "budget" in args else 1000  # Or it does nothing.
				var still := 0
				for k in 400 if "budget" in args else 2:
					await process_frame
					still = still + 1 if main.look.budget._wait < -4 and not main.look.budget.waits else 0
					if still > 20:  # It has looked at this view for a while and left it as it is, and the garden has caught up.
						break
				for k in 10:  # Something at home may have moved meanwhile, and then its strip is drawn in pieces for a second.
					if main.home._batch.is_joined():
						break
					main.home.join_now()
					for j in 2:
						await process_frame
				if "budget" not in args:
					main.home._batch.settle()  # As it is once the eye has rested for a moment.
				await process_frame
				await RenderingServer.frame_post_draw
				var cost := [0, 0]
				var each := ""
				var drawn := 0  # Of the world. What is left of the draws is what lies over it: the satchel, the signs, words.
				for kind: int in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
					var draws := RenderingServer.viewport_get_render_info(stage, kind, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
					var corners := RenderingServer.viewport_get_render_info(stage, kind, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
					drawn += draws
					each += " %3d %6d" % [draws, corners]
				cost = [int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)), int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))]
				print("VIEW %-18s %4d %7d  seen, shadow:%s  lying over: %d  off: %.1f" % [name, cost[0], cost[1], each, cost[0] - drawn, main.look.stage.mesh_lod_threshold])
				worst = [maxi(worst[0], cost[0]), maxi(worst[1], cost[1])]
				if name in args and "pictures" not in args:
					await _who(main)
				if "pictures" in args:
					root.get_texture().get_image().save_png("%s/%s.png" % [args[0], name])
				main.look.stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	print("%d animals" % main.wildlife.at_home.ones.size())
	print("WORST %d draws, %d triangles" % worst)
	quit()


## Standing in the drawn houses, seen close as play/inside_view.gd shows it, from all round.
func _inside(main: Node, tall: bool) -> void:
	var worst := [0, 0]
	main.nipper.set_process(false)
	main.ideas_on = false
	RenderingServer.render_loop_enabled = false  # Needs --fixed-fps.
	for k in 3000:  # A small crab moves house first.
		await process_frame
	for tile: Vector2i in ([Vector2i(1, 0), Vector2i(101, 0), Vector2i(2, -4), Vector2i(102, -4)] if tall else [Vector2i(1, 0), Vector2i(4, 1), Vector2i(1, -4), Vector2i(5, -4)]):
		if not House.is_room(main.sim, tile):
			print("VIEW no room at %s" % tile)
			continue
		main.walker.enter(tile, main.home.tile_middle, main.open_at_home)
		main.set_mode(main.Mode.HOME)
		for i in 8:
			main._close_for = 0.0
			main.look.stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
			var turn := i * TAU / 8.0
			RenderingServer.render_loop_enabled = false
			for k in 150:
				main.person.rotation.y = turn
				if k == 1:
					main.inside.begin()
					main.view.cut()
				await process_frame
			RenderingServer.render_loop_enabled = true
			main.home.join_now()
			main.hud.hush()
			main.look.stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			main.look.budget.at = 0
			main.look.budget.now = 1.0
			main.look.budget._wait = 0
			var still := 0
			for k in 400:
				await process_frame
				still = still + 1 if main.look.budget._wait < -4 and not main.look.budget.waits else 0
				if still > 20:
					break
			await RenderingServer.frame_post_draw
			var cost := [int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)), int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))]
			worst = [maxi(worst[0], cost[0]), maxi(worst[1], cost[1])]
			print("VIEW inside %s %s %3d %s off: %.1f" % [tile, main.view.shot, i * 45, cost, main.look.stage.mesh_lod_threshold])
			if "pictures" in OS.get_cmdline_user_args():
				root.get_texture().get_image().save_png("%s/in_%d_%d_%d.png" % [OS.get_cmdline_user_args()[0], tile.x, tile.y, i])
	print("WORST inside %d draws, %d triangles" % worst)


func _large_glasshouse(main: Node) -> void:
	var now: float = main.clock.now() - 900000.0
	main.sim.state.bag.stored_items.append({"id": UnderGlass.ID, "from_place": "long_sand", "skin": null, "built": 4})
	MakeSpace.clear(main.sim, UnderGlass.ID, Vector2i(1, 1), 0, now)
	var house: Dictionary = main.sim.place_stored(UnderGlass.ID, Vector2i(1, 1), 0, now)
	if house.is_empty():
		printerr("there is no room for the glasshouse")
		return
	var kinds := ["ginger", "lilly_pilly", "taro", "banana", "pigface", "sea_daisy", "moonflower", "nest_fern"]
	for tile: Vector2i in UnderGlass.beds(main.sim, house):
		main.sim.state.bag.seeds[kinds[0]] = 1
		main.sim.plant_seed(kinds.pop_front(), tile, now)
	main.sim.tick(main.clock.now())
	main.home.refresh()


func _bath_house(main: Node) -> void:
	var now: float = main.clock.now() - 900000.0
	main.sim.state.bag.stored_items.append({"id": BathHouse.ID, "from_place": "long_sand", "skin": null, "built": 4})
	MakeSpace.clear(main.sim, BathHouse.ID, Vector2i(1, 1), 0, now)
	if main.sim.place_stored(BathHouse.ID, Vector2i(1, 1), 0, now).is_empty():
		printerr("there is no room for the bath house")
	main.home.refresh()


func _boat(main: Node) -> void:
	var now: float = main.clock.now() - 900000.0
	main.sim.state.bag.stored_items.append({"id": SailBoat.ID, "from_place": "long_sand", "skin": null, "built": 3, "look": {"sail": ["8a5a78", "f6ead0"], "light": ["d9694a", "8a5a78"]}})
	MakeSpace.clear(main.sim, SailBoat.ID, Vector2i(1, 4), 0, now)
	if main.sim.place_stored(SailBoat.ID, Vector2i(1, 4), 0, now).is_empty():
		printerr("there is no room for the boat")
	main.home.refresh()


## Ten floors, which nobody can build yet: to see what a phone would have to draw if they could.
func _raise(main: Node) -> void:
	var view: HouseView = main.home.find_children("*", "HouseView", true, false)[0]
	for g: Dictionary in view._groups.values():
		if g.up:
			g.node.position.y += HouseView.STOREY * 8.0
			continue
		for k in range(1, 9):
			for part: MeshInstance3D in [g.roof, g.shade]:
				var twin: MeshInstance3D = part.duplicate()
				view.add_child(twin)
				twin.visible = true
				twin.position.y = HouseView.STOREY * k


## What one view is made of: how much less there is to draw without each thing, in triangles and in draws.
func _who(main: Node) -> void:
	main.process_mode = Node.PROCESS_MODE_DISABLED  # Or the view goes on settling.
	var whole := await _cost()
	var found := []
	for node: Variant in main.find_children("*", "GeometryInstance3D", true, false):
		if not is_instance_valid(node) or not node.is_visible_in_tree() or node.layers == 0:
			continue
		var was: int = node.layers
		node.layers = 0  # What hangs under it stays.
		var less: Vector2i = whole - await _cost()
		node.layers = was
		if less.x > 700 or less.y > 0:
			var path := []
			var at: Node = node
			while at != main:
				path.push_front(at.get_script().get_global_name() if at.get_script() else (at.name if not at.name.begins_with("@") else StringName("")))
				at = at.get_parent()
			var full := 0
			if node is MeshInstance3D and node.mesh is ArrayMesh:
				var parts: Array = Better.parts_of(node.mesh)[0] if node.mesh.get_surface_count() > 0 else []
				full = 0 if parts.is_empty() else (parts[Mesh.ARRAY_INDEX] if parts[Mesh.ARRAY_INDEX] else parts[Mesh.ARRAY_VERTEX]).size() / 3
			found.append([less.y, less.x, full, "/".join(path.filter(func(p: StringName) -> bool: return p != &"")) + (" (shadow)" if node.has_meta("shade") else "") + (" [%s]" % str(node.mesh.get_meta("from")).get_file() if node is MeshInstance3D and node.mesh and node.mesh.has_meta("from") else "") + _copies(node) + "  %.2f large, %.0f m off" % [node.get_aabb().size.length() * node.global_basis.x.length(), node.global_position.distance_to(main.view.global_position)]])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	print("WHO %d draws, %d triangles in all, what lies over the world included" % [whole.y, whole.x])
	for each: Array in found:
		print("WHO %3d draws %7d of %6d  %s" % each)
	found = []  # What lies over the world. A thing inside another counts for both.
	for item: Variant in main.find_children("*", "CanvasItem", true, false):
		if not is_instance_valid(item) or not item.is_visible_in_tree():
			continue
		item.visible = false
		var less: Vector2i = whole - await _cost()
		item.visible = true
		if less.y > 0:
			found.append([less.y, str(main.get_path_to(item)) + " " + (str(item.get_script().get_global_name()) if item.get_script() else item.get_class())])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for each: Array in found:
		print("OVER %3d draws  %s" % each)
	main.process_mode = Node.PROCESS_MODE_INHERIT


## Its simpler copies: how far off each is, and its triangles.
func _copies(node: GeometryInstance3D) -> String:
	if not node is MeshInstance3D or not node.mesh is ArrayMesh:
		return "  many of one"
	var about := RenderingServer.mesh_get_surface(node.mesh.get_rid(), 0)
	var wide := 6 if about.vertex_count <= 65536 else 12
	var out := "" if node.mesh.has_meta("from") else "  (joined or not improved)"
	for each: Dictionary in about.get("lods", []):
		out += "  %.3f: %d" % [each.edge_length, each.index_data.size() / wide]
	return out


## Triangles and draws.
func _cost() -> Vector2i:
	for k in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	return Vector2i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))


## As many different things as there is room for, and plants on every tile that is left.
func _one_of_each(main: Node) -> void:
	var sim: Sim = main.sim
	var now: float = main.clock.now() - 4000000.0
	sim.state.home.items = []
	sim.state.home.plants = []
	sim.state.bag.stored_items = []
	var ids := sim.content.objects.keys().filter(func(id: String) -> bool: return sim.content.layer_of(id) in [Content.SOLID, Content.GROUND] and id not in ["hut", "cottage"])
	ids.sort()
	var tiles := []
	for level: String in sim.state.home.terraces:
		tiles.append_array(sim.tiles_of(level))
	for id: String in ids:
		for tile: Vector2i in tiles:
			if sim.can_place(id, tile, 0):
				sim.state.bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null})
				sim.place_stored(id, tile, 0, now)
				break
	var kinds := sim.content.plants.keys()
	kinds.sort()
	for i in tiles.size():
		sim.state.bag.seeds[kinds[i % kinds.size()]] = 1
		sim.plant_seed(kinds[i % kinds.size()], tiles[i], now)
	print("THINGS %d, %d plants" % [sim.state.home.items.size(), sim.state.home.plants.size()])
	main.home.refresh()
