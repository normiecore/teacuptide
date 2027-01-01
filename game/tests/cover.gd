extends SceneTree
## Makes the picture shown while the game starts, from the game itself, in the layers ui/cover.gd moves: sea.png with a
## clear sky and only the crab's shadow, the clouds, a sixth wider so that they can drift, the crab without its head, the
## head, and that with its lids half down and shut. whole.png is all of it at once, to compare with. tools/make_cover.py
## puts them together and adds the words.
## xvfb-run godot --path game --rendering-driver vulkan --rendering-method mobile --resolution 390x844 --fixed-fps 10 -s res://tests/cover.gd -- FOLDER dawn 2160

var _plain := StandardMaterial3D.new()


func _initialize() -> void:
	seed(7)
	var args := OS.get_cmdline_user_args()
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://cover.json")
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	var shots: Script = load("res://tests/shot.gd")
	shots.furnish(main)
	main.light_override = args[1] if args.size() > 1 else "dawn"
	main.sim.state.crab.place = "long_sand"
	main.sim.state.home.terraces = ["terrace_1", "terrace_2"]
	main._build_home()
	main.home.refresh()
	main.home.show_animals()
	main.set_mode(main.Mode.HOME)
	main.person.action = ""
	main.walker.enter(Vector2i(3, 5), main.home.tile_middle, main.open_at_home)
	main.person.rotation.y = -0.2
	main.nipper._place(Vector2i(4, 5))
	main._page = 0.0
	main.view.cut()
	for i in 20:
		await process_frame
	main.hud.visible = false
	main.set_process(false)
	main.look.set_process(false)  # Or it draws less sharply when this takes long.
	main.crab.drowsy = false
	main.crab.sit = 0.0
	main.crab.stare = 1.0
	main.crab.wander = -1
	main.crab.happy = 0.0
	main.crab.duck = [0.0, 0.0] as Array[float]
	# Nose to tail on a long phone, with sky left for the name.
	var turn := float(args[3]) if args.size() > 3 else 0.35
	var middle: Vector3 = main.crab.to_global(Vector3(0, 5.2, 2.0)) if main.crab.scale.x < 1.5 else main.crab.position + Vector3(0, 7.0, 0)
	var yaw: float = main.crab.yaw() + turn
	main.view.fov = 40.0
	main.view.v_offset = 0.0
	main.view.position = middle + Vector3(sin(yaw), 0.24, cos(yaw)) * (float(args[4]) if args.size() > 4 else 52.0)
	main.view.look_at(middle + Vector3(0, 5.0, 0))
	main.look.leave_nothing_out(true)  # Or the sky, which can't be seen from home, stays away.
	main.crab.leave_nothing_out()
	main.home.process_mode = Node.PROCESS_MODE_DISABLED  # What it joins and parts again would come back into layers it was taken out of.
	for i in 110:
		var pose: Array = main.crab_pose()
		main.crab._blink = 3.0
		main.crab.look_at_point(main.view.position, 1.0)
		main.crab.step(0.05, pose[0], pose[1])
		await process_frame
	for i in 112:  # Until no long crest lies across the front.
		await process_frame
	var wide := int(args[2]) if args.size() > 2 else 390
	main.look.stage.size = Vector2i(wide, wide * 13 / 6)
	main.look.stage.size_2d_override = Vector2i(390, 845)
	main.look._sky._drift = deg_to_rad(225.0)  # Clouds that leave room for the name.
	Engine.time_scale = 0.0  # The wind waits, or grass and feelers would not be in the same place in every layer.
	await _take(main, "whole")
	var all: Array[Node] = main.crab.find_children("*", "GeometryInstance3D", true, false)
	var shadows := {}
	for node: GeometryInstance3D in all:
		shadows[node] = node.cast_shadow
		if node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			node.layers = 0
		else:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	main.look._sky.get_child(1).visible = false
	await _take(main, "sea")
	main.look._sky.get_child(1).visible = true
	# The rest is taken twice, before black and before white, and tools/make_cover.py works out from the two what is
	# see-through. The sea stays, in the same plain colour, because it hides what is under water.
	for node in main.get_children():
		if node is Node3D and node not in [main.crab, main.look]:
			node.visible = false
	main.look._sky.get_child(0).visible = false
	_plain.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	main.look._sea.material_override = _plain
	main.view.environment = main.view.environment.duplicate()
	var usual: Array[Vector2i] = [main.look.stage.size, main.look.stage.size_2d_override]
	main.look.stage.size.x = usual[0].x * 7 / 6
	main.look.stage.size_2d_override.x = usual[1].x * 7 / 6
	await _take_twice(main, "clouds")
	main.look.stage.size = usual[0]
	main.look.stage.size_2d_override = usual[1]
	main.look._sky.visible = false
	var head: Array[Node] = [main.crab._face]
	for node: GeometryInstance3D in all:
		node.cast_shadow = shadows[node] if node not in head or shadows[node] == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		if node.layers == 0 and node not in head:
			node.layers = 1
	await _take_twice(main, "crab")
	for node: GeometryInstance3D in all:
		if node in head:
			node.cast_shadow = shadows[node]
			node.layers = 1
		elif shadows[node] == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			node.layers = 0
		else:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	await _take_twice(main, "head")
	for lid: Array in [["half", 0.5], ["shut", 1.0]]:
		main.crab.wink = [lid[1], lid[1]] as Array[float]
		main.crab.step(0.0, main.crab_pose()[0], main.crab_pose()[1])
		await _take_twice(main, lid[0])
	quit()


func _take_twice(main: Node, what: String) -> void:
	for back: Array in [["_black", Color.BLACK], ["_white", Color.WHITE]]:
		_plain.albedo_color = back[1]
		main.view.environment.background_color = back[1]
		await _take(main, what + back[0])


func _take(main: Node, what: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	main.look.stage.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].path_join(what + ".png"))
