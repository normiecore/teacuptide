extends SceneTree
## The tiled table, the captain's chest and the canopy bed one by one, as a player's own would look. For looking at:
##   ... --resolution 900x700 -s res://tests/inlay_sheet.gd -- OUT_WITHOUT_ENDING [HOUR] [WORDS]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var hour := args[1].to_float() if args.size() > 1 else 12.0
	var only := args[2] if args.size() > 2 else ""
	var look := Look.new()
	root.add_child(look)
	var mine := ["pigface", "wattle", "blue_glory", "ginger"].map(func(d: String) -> Dictionary: return {"id": "clay_tile", "look": {"rings": Pottery.form("tiles"), "glaze": d}})
	var all := [
		["table", {"id": "tiled_table"}, -0.5, 0.7, 3.4], ["table_top", {"id": "tiled_table"}, PI * 0.5, 1.12, 3.4], ["table_mine", {"id": "tiled_table", "parts": mine, "look": {"lay": TileLay.ready(1, mine.map(func(m: Dictionary) -> Dictionary: return TileLay.face(m.look)))}}, 0.4, 0.8, 3.4],
		["chest", {"id": "captains_chest"}, -0.5, 0.45, 3.4], ["chest_open", {"id": "captains_chest", "open": true}, 0.0, 1.12, 3.6], ["chest_back", {"id": "captains_chest"}, 2.6, 0.5, 3.4],
		["bed", {"id": "canopy_bed"}, -0.55, 0.45, 5.4], ["bed_mine", {"id": "canopy_bed", "look": {"stripes": ["blue_glory", "wattle", "white"]}, "parts": [{"id": "patchwork", "sewn": SewingModels.SAMPLE}]}, 0.6, 0.6, 5.0], ["bed_bare", {"id": "canopy_bed", "bare": true}, 0.0, 0.5, 5.0]]
	for find: String in ["washed_tin", "clockwork_crab", "sea_globe", "weather_glass", "ship_compass"]:
		all.append(["lid_" + find, {"id": "captains_chest", "parts": [{"id": find}]}, -0.4, 0.5, 3.0])
	var stand := Node3D.new()
	var view := SubViewport.new()
	view.size = Vector2i(900, 720)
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
	camera.fov = 34.0
	view.add_child(camera)
	var env := Look.environment()
	env.background_color = Color("8fb161")
	camera.environment = env
	await process_frame
	look.light_scene(hour, camera, 30.0, 0.0)
	RenderingServer.global_shader_parameter_set("g_fog", Vector2(900, 0.0))
	for one: Array in all:
		if only != "" and not str(one[0]).contains(only):
			continue
		for old in stand.get_children():
			old.free()
		var node := Node3D.new()
		stand.add_child(node)
		var id: String = one[1].id + ("~bare" if one[1].get("bare", false) else "")
		var own := FurnitureModels.dye_of(one[1])
		look.put_mesh(ObjectModels.get_mesh(id, own), node)
		var sum := _tris(ObjectModels.get_mesh(id, own))
		for part: String in FurnitureModels.moves(one[1].id):
			var lid := look.put_mesh(ObjectModels.get_mesh(one[1].id + "__" + part, own), node)
			lid.position = Vector3.ZERO
			var at: Vector3 = FurnitureModels.moves(one[1].id)[part]
			if one[1].get("open", false):
				lid.transform = Transform3D(Basis(Vector3.RIGHT, -1.32), at) * Transform3D(Basis.IDENTITY, -at)
			sum += _tris(ObjectModels.get_mesh(one[1].id + "__" + part, own))
		print("%s: %d triangles, %s" % [one[0], sum, ObjectModels.get_mesh(id, own).get_aabb()])
		var middle := Vector3(0, 1.0 if str(one[0]).begins_with("bed") else 0.45, 0)
		var yaw: float = one[2]
		camera.look_at_from_position(middle + Vector3(sin(yaw) * cos(one[3]), sin(one[3]), cos(yaw) * cos(one[3])) * float(one[4]) * 1.25, middle)
		for i in 5:
			await process_frame
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png("%s-%s.png" % [args[0], one[0]])
	quit()


func _tris(mesh: Mesh) -> int:
	return mesh.surface_get_array_index_len(0) / 3
