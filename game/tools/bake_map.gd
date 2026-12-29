extends SceneTree
## Takes the picture on the map (ui/map_view.gd): the whole island from high over it, as it stands in the game, with every beach
## and nobody on it. Run it again after a change to the island or to a new place that should be seen on it, and commit look/tex/island_map.webp:
## scripts/bake_map.sh
## MapView.on() knows how it was taken, so a place is found on it by where it lies in the world.

const FAR_UP := 600.0

var main: Node


func _initialize() -> void:
	seed(7)
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://bake_map.json")
	main.save_file.erase()
	main.light_override = "day"
	root.add_child(main)
	while not main.is_node_ready() or main.sim == null or main.ashore.shores.size() < 5:
		await process_frame
	for i in 60:
		await process_frame
	var shot := SubViewport.new()
	shot.size = Vector2i(MapView.WIDE, MapView.HIGH)
	shot.world_3d = main.view.get_world_3d()
	shot.msaa_3d = Viewport.MSAA_4X
	shot.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	main.add_child(shot)
	var camera := Camera3D.new()
	shot.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.size = MapView.METRES
	camera.near = 1.0
	camera.far = 2000.0
	camera.environment = main.view.environment
	camera.rotation.x = -MapView.TILT
	camera.position = Vector3(0, 0, MapView.MIDDLE) + camera.basis.z * FAR_UP
	main.process_mode = Node.PROCESS_MODE_DISABLED  # It would put the haze and the far side of the island back on every frame.
	for node: Node3D in main.find_children("*", "Node3D", false, false):
		node.visible = node == main.island or node == main.look or node in main.ashore.shores.values() or node is Light3D
	for shore: Shore in main.ashore.shores.values():
		shore.set_far(false)
		for part: Shore in shore.parts():
			if part.place == Burrows.PLACE:
				Burrows.cover(part, true)
			for who: Node3D in part.people.values() + part.animals.values():
				who.visible = false
		for high: VisualInstance3D in shore.find_children("*", "VisualInstance3D", true, false):  # What flies over a beach would be a blot.
			var box := high.global_transform * high.get_aabb()
			if box.end.y > 36.0:
				high.visible = false
	for id: String in Landmarks.nodes:
		Landmarks.raise(id, 1.0)
		Landmarks.nodes[id].visible = true
	main.island._leave_out(-1, 9.0, 9.0)
	main.island._sights.visible = true
	var glitter := "col = mix(col, glint_col, bright * 0.95);"  # The sun on the waves would be a scatter of white in one corner.
	assert(glitter in main.look.water.shader.code)
	main.look.water.shader.code = main.look.water.shader.code.replace(glitter, "")
	main.look.water.set_shader_parameter("feet", PackedVector4Array([Vector4(), Vector4(), Vector4(), Vector4(), Vector4(), Vector4()]))
	main.look.water.set_shader_parameter("crab", Vector2(9000, 9000))
	for i in 12:
		RenderingServer.global_shader_parameter_set("g_fog", Vector2(1.0e5, 0.0))
		await process_frame
	await RenderingServer.frame_post_draw
	var to := OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "res://look/tex/island_map.webp"
	var picture := shot.get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	print("SAVED ", error_string(picture.save_webp(to, true, 0.86) if to.ends_with("webp") else picture.save_png(to)))
	quit()
