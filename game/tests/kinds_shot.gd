extends SceneTree
## All kinds of some animals on one picture each, by daylight, to hold beside what is known of the real ones: from the side,
## from in front and from behind, and on the wing for those that fly. The same size for all, so that they can be compared.
## VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a godot --path game --rendering-driver vulkan --rendering-method mobile
##   -s res://tests/kinds_shot.gd -- OUT_FOLDER ID... [fresh]     `fresh` draws them anew instead of taking the stored ones.

const CELL := Vector2i(420, 360)
const UP := 40.0  ## Clear of the sea.

var look: Look


func _initialize() -> void:
	look = Look.new()
	root.add_child(look)
	await process_frame
	var args := Array(OS.get_cmdline_user_args())
	var out: String = args.pop_front()
	var fresh := "fresh" in args
	args.erase("fresh")
	DirAccess.make_dir_recursive_absolute(out)
	for id: String in args:
		var image := await _sheet(id, fresh)
		image.save_png(out.path_join(id + ".png"))
		print(id)
	quit()


func _sheet(id: String, fresh: bool) -> Image:
	var count := Animal.kinds(id).size()
	var flies: bool = Animal.code(id).ABOUT.has("flap")
	var rows := 4 if flies else 3
	var port := SubViewport.new()
	port.size = Vector2i(CELL.x * count, CELL.y * rows)
	port.own_world_3d = true
	port.msaa_3d = Viewport.MSAA_4X
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(port)
	var sun := DirectionalLight3D.new()
	port.add_child(sun)
	sun.look_at_from_position(Vector3(-2, 4, 5), Vector3.ZERO)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = rows
	camera.position = Vector3(0, UP, 20)
	camera.far = 60.0
	camera.environment = Look.environment()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color("9fb0b0")
	port.add_child(camera)
	camera.make_current()
	look.light_scene(12.0, camera, 30.0, 0.0)
	var wide := float(CELL.x) / CELL.y
	var most := [0.0, 0.0]  # Standing and flying, over all kinds.
	var all := []
	for kind in count:
		for row in rows:
			var a := Animal.make(look, id, kind, fresh)
			a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			a.clock = 1.0
			a._blink = 99.0
			a.play("fly" if row == 3 else AnimalBook._still(a))
			for i in 12:
				a.step(0.05)
			a.basis = [Basis(Vector3.UP, PI / 2), Basis(Vector3.RIGHT, 0.15) * Basis(Vector3.UP, 0.5), Basis(Vector3.RIGHT, 0.3) * Basis(Vector3.UP, PI * 0.8), Basis(Vector3.RIGHT, 1.0) * Basis(Vector3.UP, 0.4)][row]
			port.add_child(a)
			var box := a.box_now()
			most[row / 3] = maxf(most[row / 3], box.size.length())
			all.append([a, box, kind, row])
	for each: Array in all:
		var a: Animal = each[0]
		var by: float = 1.05 / most[each[3] / 3]
		a.basis = a.basis.scaled_local(Vector3.ONE * by)
		a.position = Vector3((each[2] - (count - 1) * 0.5) * wide, UP + (rows - 1) * 0.5 - each[3], 0) - a.basis * (each[1] as AABB).get_center()
		var words := Label3D.new()
		words.text = Animal.kinds(id)[each[2]].name
		words.font_size = 40
		words.pixel_size = 0.0018
		words.modulate = Color.BLACK
		words.outline_size = 0
		words.position = Vector3((each[2] - (count - 1) * 0.5) * wide, UP + (rows - 1) * 0.5 + 0.44, 5)
		if each[3] == 0:
			port.add_child(words)
	for i in 6:
		await process_frame
	var image := port.get_texture().get_image()
	port.queue_free()
	return image
