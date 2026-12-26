extends SceneTree
## Everything that is knitted, on the player and on a line, for looking at: a row for each garment, from the front, the side and
## behind, and hung. Run it as tests/animal_sheet.gd is run, with -- OUT.png [CODE], where CODE is what Knitted.code() gives.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var code := args[1] if args.size() > 1 else "ginger*14,moonflower*8,coast_rosemary*20,moonflower*6,sea_daisy*18,sea_spinach*10,moonflower*6,pigface*18"
	var ids := Wardrobe.garments().keys().filter(Knitted.is_knitted)
	var look := Look.new()
	root.add_child(look)
	look.stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	const CELL := 230
	const COLUMNS := 4
	var pairs := ceili(ids.size() / 3.0)
	var view := SubViewport.new()
	view.size = Vector2i(COLUMNS * 3, pairs) * CELL
	view.msaa_3d = Viewport.MSAA_4X
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var sun := DirectionalLight3D.new()
	view.add_child(sun)
	sun.look_at_from_position(Vector3(-2.2, 4.2, 3.0), Vector3.ZERO)
	const WIDE := 2.0
	var stand := Node3D.new()
	view.add_child(stand)
	stand.position.y = 40.0
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = pairs * WIDE
	view.add_child(camera)
	camera.position = Vector3(COLUMNS * 3 * WIDE * 0.5, 40.0 - pairs * WIDE * 0.5, 12.0)
	camera.environment = Look.environment()
	camera.environment.background_color = Color("9fb6b8")
	look.light_scene(12.0, camera, 6.0, 0.0)
	RenderingServer.global_shader_parameter_set("g_fog", Vector2(900, 0.0))
	RenderingServer.global_shader_parameter_set("g_sun", Vector3(-2.2, 4.2, 3.0).normalized())
	for i in ids.size():
		var at := Vector3((i % 3) * COLUMNS * WIDE, -(i / 3 + 1) * WIDE + 0.12, 0)
		var about := Wardrobe.about(ids[i])
		for k in 3:
			var p := PersonModel.new()
			stand.add_child(p)
			p.build(look)
			p.dress({"body": {"id": "striped_shirt", "dye": ""}}.merged({about.slot: {"id": ids[i], "dye": code}}, true))
			p._glance_t = 99.0
			p.step(0.1, false)
			p.position = at + Vector3((k + 0.5) * WIDE, 0, 0)
			p.rotation.y = deg_to_rad([20.0, 95.0, 180.0][k])
		var hung := look.put_mesh(ClothesModels.hung(ids[i], code), stand, at + Vector3(3.5 * WIDE, 1.4, 0))
		hung.scale = Vector3.ONE * 1.5
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png(args[0])
	print("saved ", args[0])
	quit()
