extends "res://tests/field_shot.gd"
## What a view is made of, thing by thing: draws, triangles, and how many dots of the picture would change if it weren't
## there. Something with many triangles and no dots is hidden and needn't be drawn. Also a picture of each view.
##   -s res://tests/made_of.gd -- OUT middle_z60_t288 long_sand_full home_day [only_count]
## WHOLE=1 draws all that was left out again, and says how many dots of the picture that changes. It should be none.
## LEAST=1500 lists only what has as many triangles, which is quicker.
## Views of the fullest garden are named as in garden_cost.gd, fields as in field_shot.gd, the rest as in places.gd.
## Each line: draws, triangles, dots changed, metres to its box, metres to its nearest point, how much of it is within the frame, triangles in full, what it is.

const PLACES := ["front", "middle"]
const AT := {"front": Vector2i(2, 4), "middle": Vector2i(3, -2)}

var _main: Node
var _still: Image


func _initialize() -> void:
	var args := Array(OS.get_cmdline_user_args())
	var count_only: bool = "only_count" in args
	args.erase("only_count")
	seed(7)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	_main = main
	var gardens: Array = args.slice(1).filter(func(a: String) -> bool: return a.get_slice("_", 0) in PLACES)
	main.save_file = SaveFile.new("user://places.json")
	if gardens.is_empty():
		main.save_file.erase()
	else:
		main.save_file.write(SaveFile.decode(FileAccess.get_file_as_string("res://tests/home_full.json")))
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	var laid := false
	for name: String in args.slice(1):
		seed(7)
		main.look.stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
		if name in gardens:
			if not laid:
				laid = true
				await _garden(main)
			await _aim(main, name)
		else:
			await _set_up(main, name)
			main.hud.hush()
			for i in 70:
				await process_frame
			main.look.budget.at = 0
			main.look.budget._wait = 100000
			main.look.stage.mesh_lod_threshold = 1.0
			main.look.stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			for i in 3:
				await process_frame
		await _list(name, args[0], count_only)
	quit()


func _garden(main: Node) -> void:
	await _set_up(main, "full_day")
	lay_all(main)
	main.home.join_now()
	for i in 60:
		await process_frame


func _aim(main: Node, name: String) -> void:
	main.walker.enter(AT[name.get_slice("_", 0)], main.home.tile_middle, main.open_at_home)
	main.hud.hush()
	main._close_for = 0.0
	main.set_mode(main.Mode.HOME)
	main.view.recentre()
	main.view.turn = deg_to_rad(float(name.get_slice("_t", 1)))
	main.view.zoom = float(name.get_slice("_z", 1).get_slice("_", 0)) / 100.0
	main.view.cut()
	await process_frame
	main.look.budget.at = 0
	main.look.budget._wait = 100000
	main.look.stage.mesh_lod_threshold = 1.0
	main.home.join_now()
	main.look.stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for i in 2:
		await process_frame
	for k in 10:
		if main.home._batch._groups.all(func(g: Dictionary) -> bool: return g.done):
			break
		main.home.join_now()
		for j in 2:
			await process_frame


func _list(name: String, out: String, count_only: bool) -> void:
	var main := _main
	for i in 6:  # What is beside the picture is looked for four times a second.
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	main.process_mode = Node.PROCESS_MODE_DISABLED
	Engine.time_scale = 0.0
	for i in 2:
		await process_frame
	var whole := await _now()
	_still = main.look.stage.get_texture().get_image()
	var kinds := [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW].map(func(k: int) -> String:
		return "%d %d" % [RenderingServer.viewport_get_render_info(main.look.stage.get_viewport_rid(), k, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), RenderingServer.viewport_get_render_info(main.look.stage.get_viewport_rid(), k, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)])
	print("BESIDE %d of the strips" % main.home._batch.get_children().filter(func(n: MeshInstance3D) -> bool: return n.visible and n.mesh and not n.has_meta("shade") and OutOfFrame.is_beside(n.get_aabb(), n.global_transform, main.view.get_frustum())).size())
	print("VIEW %-20s %4d %7d   seen: %s   shadow: %s" % [name, whole.y, whole.x, kinds[0], kinds[1]])
	if OS.has_environment("WHOLE"):
		main.look.leave_nothing_out(true)
		main.crab.leave_nothing_out()
		for node: Node in main.find_children("*", "MeshInstance3D", true, false):
			if node.has_meta("pieces") and node.mesh and node.layers == 0:
				Nature.show_pieces(node, true)
				node.layers = 1
		var all := await _now()
		print("WHOLE %d triangles more, %d dots differ" % [all.x - whole.x, _dots(main.look.stage.get_texture().get_image())])
		if OS.get_environment("WHOLE") != "1":
			main.look.stage.get_texture().get_image().save_png("%s/%s_whole.png" % [out, name])
			_still.save_png("%s/%s_less.png" % [out, name])
		main.look.leave_nothing_out(false)
	elif not count_only:
		var again: Image = main.look.stage.get_texture().get_image()
		print("NOISE %d dots" % _dots(again))
		var eye: Vector3 = main.view.global_position
		var found := []
		for node: Variant in main.find_children("*", "GeometryInstance3D", true, false):
			if not is_instance_valid(node) or not node.is_visible_in_tree() or node.layers == 0 or _full(node) < int(OS.get_environment("LEAST")):
				continue
			var was: int = node.layers
			node.layers = 0
			var less: Vector2i = whole - await _now()
			if less.x > 100 or less.y > 0:
				found.append([less.y, less.x, _dots(main.look.stage.get_texture().get_image()), _to_box(node, eye), _to_point(node, eye), _in_frame(node), _full(node), _called(node)])
			node.layers = was
		found.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
		for each: Array in found:
			print("%3d %6d %6d  %5.1f %5.1f %3d%%  %6d %s" % each)
		for item: Variant in [] if OS.has_environment("LEAST") else main.find_children("*", "CanvasItem", true, false):
			if is_instance_valid(item) and item.is_visible_in_tree():
				item.visible = false
				var less: Vector2i = whole - await _now()
				item.visible = true
				if less.y > 0:
					print("OVER %3d  %s" % [less.y, str(main.get_path_to(item)) + " " + (str(item.get_script().get_global_name()) if item.get_script() else item.get_class())])
	Engine.time_scale = 1.0
	main.process_mode = Node.PROCESS_MODE_INHERIT


func _now() -> Vector2i:
	for k in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	return Vector2i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))


## How many dots differ from the whole view by more than a shade or two.
func _dots(now: Image) -> int:
	var a := _still.get_data()
	var b := now.get_data()
	if a == b:
		return 0
	var each := a.size() / (now.get_width() * now.get_height())
	var one := a.to_int32_array()
	var two := b.to_int32_array()
	var n := 0
	for i in one.size():
		if one[i] != two[i]:
			for k in mini(each, 4):
				if absi(a[i * 4 + k] - b[i * 4 + k]) > 3:
					n += 1
					break
	return n


func _to_box(node: GeometryInstance3D, eye: Vector3) -> float:
	var box: AABB = node.global_transform * node.get_aabb()
	return (eye.clamp(box.position, box.end) - eye).length()


func _to_point(node: GeometryInstance3D, eye: Vector3) -> float:
	if not node is MeshInstance3D or node.mesh == null or node.mesh.get_surface_count() == 0:
		return -1.0
	var here: Vector3 = node.global_transform.affine_inverse() * eye
	var best := INF
	for p: Vector3 in node.points() if node is Rig else Better.parts_of(node.mesh)[0][Mesh.ARRAY_VERTEX]:
		best = minf(best, p.distance_squared_to(here))
	return sqrt(best) * node.global_transform.basis.get_scale().x


## How many of its points are within the frame, in hundredths, seen or not.
func _in_frame(node: GeometryInstance3D) -> int:
	if not node is MeshInstance3D or node.mesh == null or node.mesh.get_surface_count() == 0:
		return -1
	var to := node.global_transform.affine_inverse()
	var sides: Array = _main.view.get_frustum().map(func(side: Plane) -> Plane: return to * side)
	var points: PackedVector3Array = node.points() if node is Rig else Better.parts_of(node.mesh)[0][Mesh.ARRAY_VERTEX]
	var n := 0
	for p in points:
		var within := true
		for side: Plane in sides:
			if side.distance_to(p) > 0.0:
				within = false
				break
		n += int(within)
	return ceili(n * 100.0 / points.size())


func _full(node: GeometryInstance3D) -> int:
	if not node is MeshInstance3D or not node.mesh is ArrayMesh or node.mesh.get_surface_count() == 0:
		return 0
	return (node.mesh as ArrayMesh).surface_get_array_index_len(0) / 3


func _called(node: Node) -> String:
	var path := []
	var at := node
	while at != _main:
		path.push_front(at.get_script().get_global_name() if at.get_script() and at.get_script().get_global_name() != &"" else (at.name if not at.name.begins_with("@") else StringName(at.get_class())))
		at = at.get_parent()
	var say := "/".join(path)
	if node.has_meta("shade"):
		say += " (shadow)"
	if node is Animal or node.get_parent() is Animal:
		say += " " + str(node.get("id"))
	if node is MeshInstance3D and node.mesh:
		if node.mesh.has_meta("from"):
			say += " [%s]" % str(node.mesh.get_meta("from")).get_file()
		var about := RenderingServer.mesh_get_surface(node.mesh.get_rid(), 0) if node.mesh.get_surface_count() > 0 else {}
		for each: Dictionary in about.get("lods", []):
			say += " %.3f:%d" % [each.edge_length, each.index_data.size() / (6 if about.vertex_count <= 65536 else 12)]
	return say

