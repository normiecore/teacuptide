extends SceneTree
## Draws every dish, garment or find of the tide on one sheet, for looking at. In the iPhone's own renderer:
## VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a godot --path game --rendering-driver vulkan --rendering-method mobile
##   --resolution 390x844 -s res://tests/things_sheet.gd -- OUT.png dishes|worn|behind|hung|dyed|tide|together|gestures|SET [HOUR]
## SET is a set of furniture, such as rest or kitchen (data/home). DYE=pigface shows it in a flower's colour, and
## ONLY=bench,table or ONLY=table SIZE=700 shows some of it larger.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var what := args[1]
	var hour := args[2].to_float() if args.size() > 2 else 12.0
	var look := Look.new()
	root.add_child(look)
	var stand := Node3D.new()
	var things := []  # [node, width of its square, middle]
	match what:
		"dishes":
			for id: String in Kitchen.dishes():
				var node := Node3D.new()
				look.put_mesh(FoodModels.bowl(id), node)
				things.append([node, 0.48, 0.11])
		"tide":
			for id: String in TideModels.FINDS + TideModels.OTHERS + ["pelican", "k_sea_glass", "k_kite_bow"]:
				var node := Node3D.new()
				if id == "pelican":
					node = TideModels.pelican(look)
				else:
					look.put_mesh(FoodModels.keepsake(id) if id.begins_with("k_") else TideModels.find(id) if id in TideModels.FINDS else TideModels.other(id), node)
				var wide: float = {"dolphin": 2.9, "fish": 0.8, "boat": 0.9, "wing": 0.3, "pelican": 1.7, "k_sea_glass": 0.5, "k_kite_bow": 0.5}.get(id, TideModels.width(id))
				things.append([node, wide, {"dolphin": 0.0, "fish": 0.0, "boat": 0.1, "wing": 0.0, "pelican": 0.65}.get(id, wide * 0.3)])
		"worn", "behind", "dyed":
			for id: String in Wardrobe.garments():
				var node := PersonModel.new()
				node.build(look)
				var worn := {"body": {"id": "striped_shirt", "dye": ""}}
				worn[Wardrobe.about(id).slot] = {"id": id, "dye": "banksia" if what == "dyed" else ""}
				node.dress(worn)
				things.append([node, 1.9, 0.85])
		"together":
			for id: String in SharedModels.HEIGHT:
				var node := Node3D.new()
				look.put_mesh(ObjectModels.get_mesh(id), node)
				things.append([node, maxf(2.9 if not id.begins_with("small") and id != "parcel" else 1.0, SharedModels.HEIGHT[id] * 1.2), SharedModels.HEIGHT[id] * 0.4])
		"gestures":
			for id: String in PersonModel.GESTURE_FOR:
				var node := PersonModel.new()
				node.build(look)
				things.append([node, 2.3, 0.95])
				node.play(id)
				for i in int(PersonModel.GESTURE_FOR[id] * 0.55 / 0.05):
					node.step(0.05, false)
		"hung":
			for id: String in Wardrobe.garments():
				var node := Node3D.new()
				look.put_mesh(ClothesModels.hung(id), node)
				things.append([node, 1.0, -0.4])
	if FurnitureModels.SETS.has(what) or OS.has_environment("ONLY"):
		var ids: Array = OS.get_environment("ONLY").split(",") if OS.has_environment("ONLY") else FurnitureModels.SETS[what].HEIGHT.keys()
		for each: String in ids:  # "hut@=coat/tile.slate.white.leaf" for one in a colour of its own.
			var id := each.get_slice("@", 0)
			var node := Node3D.new()
			look.put_mesh(ObjectModels.whole(id, each.get_slice("@", 1) if "@" in each else OS.get_environment("DYE")), node)
			var size := Content.new().size_of(id.trim_suffix("_off").get_slice("~", 0), 0)
			var wide := maxf(maxf(size.x, size.y) * 1.15, ObjectModels.whole(id).get_aabb().end.y * 1.15)
			things.append([node, wide, ObjectModels.whole(id).get_aabb().end.y * 0.42])
			print("%s: %d triangles" % [each, ObjectModels.whole(id).surface_get_array_index_len(0) / 3])
	var columns := mini(8, maxi(1, things.size()))
	var rows := ceili(things.size() / float(columns))
	var view := SubViewport.new()
	view.size = Vector2i(columns, rows) * (int(OS.get_environment("SIZE")) if OS.has_environment("SIZE") else 230)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.msaa_3d = Viewport.MSAA_4X
	view.own_world_3d = true
	root.add_child(view)
	view.add_child(stand)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	view.add_child(sun)
	sun.look_at_from_position(Vector3(-2, 4, 3), Vector3.ZERO)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = rows * 1.0
	view.add_child(camera)
	camera.look_at_from_position(Vector3(2.5, 5.5 if what in ["dishes", "tide"] else 2.5, 10.0) * 2.0 + Vector3(0, 40, 0), Vector3(0, 40, 0))
	var env := Look.environment()
	env.background_color = Color("8fb161")
	camera.environment = env
	for i in things.size():
		var node: Node3D = things[i][0]
		stand.add_child(node)
		var big: float = 1.0 / things[i][1]
		node.scale = Vector3.ONE * big
		if what == "behind":
			node.rotation.y = PI
		node.position = camera.basis * Vector3((i % columns) - columns * 0.5 + 0.5, rows * 0.5 - 0.5 - i / columns, 0) + Vector3(0, 40.0 - things[i][2] * big, 0)
	await process_frame
	look.light_scene(hour, camera, 30.0, 0.0)
	RenderingServer.global_shader_parameter_set("g_fog", Vector2(900, 0.0))
	for n in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png(args[0])
	quit()
