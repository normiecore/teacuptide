extends SceneTree
## Draws animals on one sheet, for looking at. Quick, because the rest of the game isn't loaded. In the iPhone's own renderer:
## VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a godot --path game --rendering-driver vulkan --rendering-method mobile
##   --resolution 64x64 -s res://tests/animal_sheet.gd -- OUT.png [hour=12] [cell=300] [cols=5] [zoom=1.0] [ground=sand|grass|water|none]
##   [stored=yes, for the finished ones with soft light in look/skins] WHAT...
## WHAT is one picture each: id, or id:kind, then any of
##   +garment or +garment.dye   what it wears, as often as you like
##   @act or @act=1.5   what it is doing and for how many seconds (@go=2.0 also moves its feet)
##   !glad              its mood, for those with a face, or !talk for saying something
##   /side /front /back /top /low /far or /30 (degrees round from the front), three-quarter view if left out
## "id:all" is every colouring, "id:turn" is one animal from all sides, and "id@act=0..3" is eight moments of one act.


func _initialize() -> void:
	var args := Array(OS.get_cmdline_user_args())
	var out: String = args.pop_front()
	var opt: Dictionary = {"hour": "12", "cell": "300", "cols": "5", "zoom": "1.0", "ground": "sand", "stored": "no"}
	var cells := []
	for arg: String in args:
		if "=" in arg and "@" not in arg:
			opt[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
			continue
		var view := arg.get_slice("/", 1) if "/" in arg else "35"
		var what := arg.get_slice("/", 0)
		var mood := what.get_slice("!", 1) if "!" in what else ""
		what = what.get_slice("!", 0)
		var act := what.get_slice("@", 1) if "@" in what else "rest=1.0"
		what = what.get_slice("@", 0)
		var worn := {}
		for on: String in what.split("+").slice(1):
			worn[Wardrobe.about(on.get_slice(".", 0)).slot] = {"id": on.get_slice(".", 0), "dye": on.substr(on.find(".") + 1) if "." in on else ""}
		what = what.get_slice("+", 0)
		var id := what.get_slice(":", 0)
		var kind := what.get_slice(":", 1) if ":" in what else "0"
		if ".." in act:
			var from := act.get_slice("=", 1).get_slice("..", 0).to_float()
			var to := act.get_slice("..", 1).to_float()
			for i in 8:
				cells.append([id, kind.to_int(), "%s=%s" % [act.get_slice("=", 0), lerpf(from, to, i / 7.0)], view, worn, mood])
		elif kind == "all":
			for k in Animal.kinds(id).size():
				cells.append([id, k, act, view, worn, mood])
		elif kind == "turn":
			for v: String in ["front", "35", "side", "back", "top"]:
				cells.append([id, 0, act, v, worn, mood])
		else:
			cells.append([id, kind.to_int(), act, view, worn, mood])
	var look := Look.new()
	root.add_child(look)
	await process_frame
	var size: int = opt.cell.to_int()
	var cols: int = mini(opt.cols.to_int(), cells.size())
	var rows := ceili(cells.size() / float(cols))
	var sheet := Image.create(cols * size, rows * size, false, Image.FORMAT_RGB8)
	var view := SubViewport.new()
	view.size = Vector2i(size, size)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.msaa_3d = Viewport.MSAA_4X
	view.own_world_3d = true
	root.add_child(view)
	var stand := Node3D.new()
	view.add_child(stand)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 1.0
	sun.directional_shadow_max_distance = 30.0
	view.add_child(sun)
	var camera := Camera3D.new()
	camera.fov = 22.0
	view.add_child(camera)
	var env := Look.environment()
	env.background_color = {"sand": Color("e6d3a4"), "grass": Color("8fae62"), "water": Color("3f6fa0"), "none": Color("cfd8d8")}[opt.ground]
	camera.environment = env
	var floor_ := MeshKit.new(2)
	floor_.glow = -1.75
	if opt.ground != "none":
		for x in range(-4, 4):
			for z in range(-4, 4):
				var c := env.background_color.darkened(0.05 * ((x + z) & 1))
				floor_.quad(Vector3(x, 0, z), Vector3(x + 1, 0, z), Vector3(x + 1, 0, z + 1), Vector3(x, 0, z + 1), c, Vector3(x + 0.5, -1, z + 0.5))
		look.put(floor_, stand)
	RenderingServer.global_shader_parameter_set("g_fog", Vector2(900, 0.0))
	for i in cells.size():
		var c: Array = cells[i]
		var a := Animal.make(look, c[0], c[1], opt.stored != "yes")
		a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		stand.add_child(a)
		if not c[4].is_empty():
			Outfit.put_on(a, c[4])
		var act: String = c[2].get_slice("=", 0)
		var t: float = c[2].get_slice("=", 1).to_float() if "=" in c[2] else 1.0
		a.clock = 1.0 + a.kind * 0.7
		a._blink = 99.0
		a.near = Vector3(0.6, 0.8, 2.0) if c[3] not in ["20", "front"] else Vector3(0.7, 0.9, 1.9)
		a.mood = c[5] if c[5] != "talk" else ""
		a.talking = 9.0 if c[5] == "talk" else 0.0
		a.play(act)
		var pace: float = a.about.get("speed", 1.0) if act in ["go", "run", "swim", "fly", "climb"] else 0.0
		for n in maxi(int(t / 0.02), 1):
			a.step(0.02, pace * 0.02)
		var box := a.box_now()  # As it stands now, without the wings that are put away.
		var across: float = maxf(box.size.length() * 0.62, 0.1) * float(a.about.get("room", 1.0)) / opt.zoom.to_float()
		var middle := box.get_center()
		var yaw := deg_to_rad(35.0)
		var pitch := 0.42
		match c[3]:
			"side": yaw = PI / 2.0
			"front": yaw = 0.0
			"back": yaw = PI
			"top": pitch = 1.5
			"low": pitch = 0.05
			"far": across *= 3.0
			_: yaw = deg_to_rad(c[3].to_float())
		if c[3] in ["side", "front", "back"]:
			pitch = 0.12
		var away := across / tan(deg_to_rad(11.0))
		var eye := middle + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * away
		camera.look_at_from_position(eye, middle, Vector3.UP if pitch < 1.4 else Vector3.FORWARD)
		look.light_scene(opt.hour.to_float(), camera, 30.0, yaw)
		sun.basis = look._sun.basis
		for n in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		sheet.blit_rect(_plain(view.get_texture().get_image()), Rect2i(0, 0, size, size), Vector2i(i % cols, i / cols) * size)
		var tris: int = a.mesh.surface_get_array_index_len(0) / 3
		print("%d: %s:%d %s /%s  %d triangles, %d joints, %.2f wide %.2f high %.2f long%s" % [i, c[0], c[1], c[2], c[3], tris, a._parent.size(), box.size.x, box.size.y, box.size.z, "  TOO MANY TRIANGLES" if tris > (4600 if a.names.has("lid_l") else 3000) else ""])
		a.free()
	sheet.save_png(out)
	print("saved ", out, " ", sheet.get_size())
	quit()


static func _plain(image: Image) -> Image:
	image.convert(Image.FORMAT_RGB8)
	return image
