extends "res://tests/shot.gd"
## What the large field at Grass Shoulder costs to draw, from where somebody stands and from above, with Budget's dial off
## and on. OUT_FOLDER, then any of: beds to plant (0, 48, 76, 104, 128, or `bare`), near, up, high, sea, terrace, off, on, pictures,
## who (what each thing costs), dusk. Read the VIEW lines.

const STAND := Vector2i(23, 7)
const UP_THERE := Vector2i(24, -5)
const MIX := ["paper_daisy", "sea_daisy", "coast_rosemary", "pigface", "sea_spinach", "finger_lime", "beach_glory", "silver_grass", "taro", "sea_daisy", "pigface", "lilly_pilly"]  ## A row of each, and the other half of it the next one.


## So many beds, grown, most of them ripe.
func _plant(main: Node, n: int) -> void:
	var sim: Sim = main.sim
	var now: float = main.clock.now()
	sim.state.fields = {"plough": true, "at": {}}
	while Fields.ploughed(sim, "grass_shoulder").size() < n:
		Fields.plough(sim, "grass_shoulder")
	for b: String in Fields.ploughed(sim, "grass_shoulder"):
		var row := Fields.row_of(b)
		var id: String = MIX[(row + int(int(b.get_slice("_", 1)) >= Fields.ROWS.grass_shoulder[row] / 2)) % MIX.size()]
		var luck := posmod(hash(b + "x"), 100)
		sim.state.fields.at.grass_shoulder.beds[b] = {"id": id, "t": now - (9.0e6 if luck > 7 else 0.75 * 3600.0), "from": "grass_shoulder", "gift_utc": now + (9.0e6 if luck > 85 else -60.0), "cared": 1}
	sim.state.fields.at.get_or_add("grass_shoulder", {"rows": 0, "beds": {}}).wind_utc = now
	main.field.lay_out(main.shore)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	seed(7)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://shot.json")
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	furnish(main)
	await super._set_up(main, "grass_ashore_" + ("dusk" if "dusk" in args else "day"))
	main.nipper.body.hide()
	var other := Camera3D.new()
	var cam: Camera3D = main.view
	cam.get_parent().add_child(other)
	for what: String in ["near", "far", "cull_mask", "environment", "attributes"]:
		other.set(what, cam.get(what))
	for n: int in [0, 48, 76, 104, 128]:
		if str(n) not in args:
			continue
		_plant(main, n)
		await _each(main, args, n, other)
	quit()


func _each(main: Node, args: Array, n: int, other: Camera3D) -> void:
	var at := {"high": [Vector3(24.0, 27.0, 22.5), Vector3(16.4, 0.6, -9.0), 54.0], "sea": [Vector3(20.5, 15.0, -33.0), Vector3(17.4, 3.0, -12.0), 50.0]}
	var land: Transform3D = (main.shore as Node3D).global_transform
	for view: String in ["near", "up", "terrace", "high", "sea"]:
		if view not in args:
			continue
		if at.has(view):
			other.fov = at[view][2]
			other.look_at_from_position(land * (at[view][0] as Vector3), land * (at[view][1] as Vector3))
			other.make_current()
		else:
			(main.view as Camera3D).make_current()
		main.walker.enter(UP_THERE if view in ["terrace", "sea"] else STAND, main.shore.at, main.shore.can_walk)
		main.hud.hush()
		main.hud.visible = not at.has(view)
		main.view.turn = -0.62 if view == "up" else 0.0  # As somebody would who turns to look up the hill.
		main.view.cut()
		for dial: String in ["off", "on"]:
			if dial in args:
				await _count(main, args, "%d_%s%s%s" % [n, view, "_dusk" if "dusk" in args else "", "" if dial == "off" else "_dial"], dial == "on")


func _count(main: Node, args: Array, name: String, dial: bool) -> void:
	var stage: RID = main.look.stage.get_viewport_rid()
	main.look.budget.at = 0
	main.look.budget._wait = 0 if dial else 100000
	main.look.stage.mesh_lod_threshold = 1.0
	for k in 60 if dial else 14:
		await process_frame
		if dial and k > 8 and (main.look.budget.at == 0 or main.look.budget._wait < -8):  # It leaves this view as it is.
			break
	await RenderingServer.frame_post_draw
	var parts := []
	for kind: int in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
		for what: int in [RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME]:
			parts.append(RenderingServer.viewport_get_render_info(stage, kind, what))
	print("VIEW %-18s %4d %7d  seen %d %d shadow %d %d  off %.1f" % [name, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), parts[0], parts[1], parts[2], parts[3], main.look.stage.mesh_lod_threshold])
	if "pictures" in args:
		root.get_texture().get_image().save_png("%s/%s.png" % [args[0], name])
	if "who" in args:
		await _who(main, stage)


## What the view is made of: how much less there is to draw without each thing.
func _who(main: Node, stage: RID) -> void:
	main.process_mode = Node.PROCESS_MODE_DISABLED
	var whole := await _cost(stage)
	var found := []
	for node: Node in main.find_children("*", "GeometryInstance3D", true, false):
		if not node.is_visible_in_tree() or node.layers == 0:
			continue
		var was: int = node.layers
		node.layers = 0
		var less: Vector2i = whole - await _cost(stage)
		node.layers = was
		if less.x > 0:
			found.append([less.y, less.x, str(main.get_path_to(node))])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for f: Array in found.slice(0, 60):
		print("WHO %7d %3d %s" % f)
	main.process_mode = Node.PROCESS_MODE_INHERIT


func _cost(stage: RID) -> Vector2i:
	await process_frame
	await RenderingServer.frame_post_draw
	var out := Vector2i.ZERO
	for kind: int in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
		out += Vector2i(RenderingServer.viewport_get_render_info(stage, kind, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), RenderingServer.viewport_get_render_info(stage, kind, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))
	return out
