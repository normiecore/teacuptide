extends SceneTree
## Where would the shell run into the ground? For each size it grows to, at each landing and all along the way between
## them, both ways round. Prints the highest ground under the shell; below 0 is under water. What it must be is held by
## grown_test.gd, and this is for finding out where and when.
##   godot --headless --path game -s res://tests/grown_room.gd


func _initialize() -> void:
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://room.json")
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	var order: Array = Island.ORDER
	for stage in 4:
		var under := outline(stage)
		for i in order.size():
			for by: int in [0, 1, -1]:
				var to: String = order[posmod(i + by, order.size())] if by != 0 else ""
				var worst := [-INF, 0.0, Vector3.ZERO]
				for step in 101 if by != 0 else 1:
					var pose: Array = Island.crab_pose(order[i], to, step / 100.0, stage)
					var at := Transform3D(Basis(Vector3.UP, pose[1]), pose[0])
					for p in under:
						var here := at * p
						var h: float = main.island.height(here.x, here.z)
						if h > worst[0]:
							worst = [h, step / 100.0, p]
				print("ROOM stage %d %-12s %-12s ground %.1f at %.2f under %s" % [stage, order[i], to, worst[0], worst[1], worst[2].round()])
	quit()


## Points round the shell and the new land at this stage, in metres from the middle of the crab.
static func outline(stage: int) -> PackedVector3Array:
	var points: PackedVector3Array = Better.parts_of(Sculpt.mesh("crab_shell" if stage == 0 else "shell_two_body" if stage == 3 else "crab_shell_%d" % stage))[0][Mesh.ARRAY_VERTEX]
	var flat := PackedVector2Array()
	for p in points:
		flat.append(Vector2(p.x, p.z) * CrabModel.SIZE)
	if stage == 3:
		for id: String in Shell.SECOND:
			for p: Vector3 in Better.parts_of(Sculpt.mesh(HomeGround.piece_of(id)))[0][Mesh.ARRAY_VERTEX]:
				flat.append(Vector2(p.x, p.z))
	elif stage > 0:
		for id: String in Grown.GROUND:
			if stage > 1 or id == Grown.FIRST:
				var r: Rect2i = Content.TERRACE_RECTS[id]
				for x: int in [r.position.x, r.end.x - 1]:
					for y: int in [r.position.y, r.end.y - 1]:
						var p := Home.at(Vector2i(x, y), Shell.FIRST[id])
						flat.append(Vector2(p.x, p.z))
	var out := PackedVector3Array()
	var round_it := Geometry2D.convex_hull(flat)
	for i in round_it.size() - 1:
		for part in 4:
			var p := round_it[i].lerp(round_it[i + 1], part / 4.0)
			out.append(Vector3(p.x, 0, p.y))
	return out
