extends SceneTree
## Clothes of cloth somebody wove (look/models/cloth_models.gd), for looking at: one row for each, from the front, from the side
## and behind, and hung on a line. Run it as tests/things_sheet.gd is run, with -- OUT.png WHAT...
## WHAT is GARMENT+CODE[+NECK], with a code as Tailoring.code() gives, such as winter_coat+=cloth:taro,white;clay;ginger+scarf
## CELL is the pixels of one picture.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var what := args.slice(1)
	var cell := OS.get_environment("CELL").to_int() if OS.has_environment("CELL") else 340
	const WIDE := 1.75
	var look := Look.new()
	root.add_child(look)
	look.stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var view := SubViewport.new()
	view.size = Vector2i(4, what.size()) * cell
	view.msaa_3d = Viewport.MSAA_4X
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	view.add_child(sun)
	sun.look_at_from_position(Vector3(-2.2, 4.2, 3.0), Vector3.ZERO)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = what.size() * WIDE
	view.add_child(camera)
	camera.look_at_from_position(Vector3(0, 42.0, 12), Vector3(0, 40, 0))
	camera.environment = Look.environment()
	camera.environment.background_color = Color("9fb6b8")
	var stand := Node3D.new()
	view.add_child(stand)
	for row in what.size():
		var how: PackedStringArray = what[row].split("+")
		var up := camera.basis * Vector3(0, what.size() * 0.5 - 0.5 - row, 0) * WIDE + Vector3(0, 40, 0)
		for i in 3:
			var p := PersonModel.new()
			view.add_child(p)
			p.build(look)
			var worn := {"body": {"id": "striped_shirt", "dye": ""}}
			worn[Wardrobe.about(how[0]).slot] = {"id": how[0], "dye": how[1]}
			if how.size() > 2:
				worn.neck = {"id": how[2], "dye": ""}
			p.dress(worn)
			p._glance_t = 99.0
			p.step(0.05, false)
			p.rotation.y = deg_to_rad([18.0, 90.0, 180.0][i])
			p.position = up + camera.basis.x * (i - 1.5) * WIDE - Vector3(0, 0.82, 0)
			if row == 0 and i == 0:
				var all := 0
				for part: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
					all += Better.parts_of(part.mesh)[0][Mesh.ARRAY_INDEX].size() / 3
				print("triangles on the person: ", all)
		var hung := look.put_mesh(ClothesModels.hung(how[0], how[1]), stand)
		hung.scale = Vector3.ONE * 1.7
		hung.position = up + camera.basis.x * 1.5 * WIDE + Vector3(0, 0.62, 0)
	look.light_scene(12.0, camera, 6.0, 0.0)
	RenderingServer.global_shader_parameter_set("g_fog", Vector2(900, 0.0))
	RenderingServer.global_shader_parameter_set("g_sun", Vector3(-2.2, 4.2, 3.0).normalized())
	for n in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png(args[0])
	print("saved ", args[0])
	quit()
