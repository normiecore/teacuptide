extends SceneTree
## Draws what things are made of, for looking at: each stuff on a ball, a block, a post and a sheet, as near as a player
## can bring the camera (300 pixels to the metre), and small beside it as they usually see it (100 to the metre).
## xvfb-run -a godot --path game --rendering-driver vulkan --rendering-method mobile -s res://tests/stuff_sheet.gd -- OUT.png [HOUR] [NAME[:COLOUR]...]
## COLOUR is six figures such as c4a77f. With no names, all of them are drawn.

const NEAR := 300.0
const CELL := Vector2(2.0, 1.55)  ## Metres.
const SHOWN := {"clay": "b8643c", "smooth": "6fa0a8", "thrown": "7fa9b0", "crackle": "a9c4bd", "skin": "d9a07a", "eye": "1d1b26", "iron": "4b5560", "wood": "a98a66", "bark": "7f624c",
	"cloth": "d9694a", "knit": "e9b44c", "wicker": "c99a5b", "rope": "e2cfa4", "hair": "6a4030", "straw": "f0c468", "stone": "b8b2a6", "rock": "b8744a", "shingle": "b9b0a0", "sand": "dcb978",
	"wet_sand": "a98a5c", "soil": "54382a", "grass": "8fb161", "moss": "5f8f4a", "dry_grass": "c9b46a", "leaf": "4c9468", "petal": "e8559a", "leaf_clump": "4f8a58", "frond": "3f8450",
	"spiral_shell": "e6b58c", "crab_shell": "e0714f", "coral": "f0a08a", "ice": "cfe6ee", "fur": "a9835f", "feather": "7f97a8", "scale": "7f9a5a", "wet_skin": "5fae4e", "wing": "e8a33c",
	"thatch": "d8b265", "brick": "b5593c", "glazed_brick": "93bba5", "tiles": "c98a5e", "plaster": "e6d3b0", "boards": "a27a52", "brass": "d3a03c", "cactus": "5f9a6a", "spines": "8a6a4a", "cone_scale": "7a5a42", "turtle_plate": "6f8a4a", "beetle": "2f8a6a"}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var names: Array = Array(args.slice(1))
	var hour := 12.0
	if not names.is_empty() and names[0].is_valid_float():
		hour = names.pop_front().to_float()
	var look := Look.new()
	root.add_child(look)
	await process_frame
	if names.is_empty():
		names = Stuffs.all().map(func(s: Dictionary) -> String: return s.name)
	var columns := mini(4, names.size())
	var rows := ceili(names.size() / float(columns))
	var view := SubViewport.new()
	view.size = Vector2i(Vector2(columns, rows) * CELL * NEAR)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.msaa_3d = Viewport.MSAA_2X
	view.own_world_3d = true
	root.add_child(view)
	var stand := Node3D.new()
	view.add_child(stand)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.shadow_bias = 0.03
	view.add_child(sun)
	sun.look_at_from_position(Vector3(-3, 4, 1.6), Vector3.ZERO)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = rows * CELL.y
	view.add_child(camera)
	camera.look_at_from_position(Vector3(4.0, 12.0, 20.0) + Vector3(0, 40, 0), Vector3(0, 40, 0))
	var env := Look.environment()
	env.background_color = Color("cfd8d0")
	camera.environment = env
	for i in names.size():
		var part: PackedStringArray = names[i].split(":")
		var color := Color(part[1] if part.size() > 1 else SHOWN.get(part[0], "c0a080"))
		var middle := camera.basis * Vector3(((i % columns) - columns * 0.5 + 0.5) * CELL.x, (rows * 0.5 - 0.5 - i / columns) * CELL.y, 0) + Vector3(0, 40, 0)
		var mesh := sample(part[0], color)
		var near := look.put_mesh(mesh, stand)
		near.position = middle + camera.basis * Vector3(-0.22, -0.30, 0)
		var far := look.put_mesh(mesh, stand)
		far.scale = Vector3.ONE / 3.0
		far.position = middle + camera.basis * Vector3(0.74, -0.52, 0)
		var label := Label3D.new()
		label.text = part[0]
		label.font_size = 40
		label.pixel_size = 0.0024
		label.modulate = Color("2b2430")
		label.outline_size = 0
		label.position = middle + camera.basis * Vector3(0.62, 0.66, 3)
		label.basis = camera.basis
		label.no_depth_test = true
		stand.add_child(label)
	look.light_scene(hour, camera, 30.0, 0.0)
	RenderingServer.global_shader_parameter_set("g_fog", Vector2(900, 0.0))
	for n in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png(args[0])
	quit()


## A ground slab, a block, a ball, a post and a hanging sheet, all of one stuff. Leaves and petals are drawn as leaves.
static func sample(id: String, color: Color) -> ArrayMesh:
	var about: Dictionary = Stuffs.at(Stuffs.number(id))
	var m := MeshKit.new(3)
	m.stuff = id
	if about.whole:
		for i in 7:
			var a := i * TAU / 7.0 + 0.3
			var out := Vector3(cos(a), 0, sin(a))
			var across := Vector3(-sin(a), 0, cos(a))
			m.sway = 0.0
			m.surf(8, 10, func(u: float, v: float) -> Vector3:
				var w := 0.20 * sin(PI * pow(clampf(v * 0.93 + 0.05, 0, 1), 0.65))
				return Vector3(0, 0.1, 0) + out * v * 0.72 + across * (u - 0.5) * 2.0 * w + Vector3(0, 0.55 * sin(v * 2.4) - absf(u - 0.5) * 0.10, 0),
				func(_u: float, v: float, _p: Vector3) -> Color: return m.vary(color, 0.0).lerp(color.lightened(0.3), v * 0.5), false, false,
				func(_u: float, v: float) -> float: return 0.0001 if id in ["leaf", "frond"] else 0.0)
		return m.mesh()
	m.ground = 0.0
	m.box(Vector3(0, -0.12, 0), Vector3(1.4, 0.24, 1.1), color, Vector3.ZERO, 0.01)
	m.ground = NAN
	m.ball(Vector3(-0.36, 0.26, 0.16), 0.27, color, 24, 16)
	m.box(Vector3(0.12, 0.17, -0.25), Vector3(0.42, 0.34, 0.30), color, Vector3(0, 0.3, 0))
	m.tube([Vector3(0.46, 0.0, 0.1), Vector3(0.48, 0.4, 0.08), Vector3(0.44, 0.78, 0.1)], [0.075, 0.065, 0.055], color, 12, 10)
	m.surf(14, 12, func(u: float, v: float) -> Vector3:
		return Vector3(0.0 + (u - 0.5) * 0.44, 0.02 + 0.14 * v + 0.012 * sin(u * 12.0), 0.50 - 0.26 * v), color, false, false)
	return m.mesh()
