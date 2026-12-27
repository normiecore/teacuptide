extends "res://tests/home_base.gd"
## What nobody can see isn't drawn, and whatever can be seen is: the far side of the island, and the giant crab's face and limbs.
## godot --headless --path game --fixed-fps 160 -s res://tests/leave_out_test.gd


func play() -> void:
	for part: String in OS.get_environment("ONLY").split(",") if OS.has_environment("ONLY") else ["island", "crab", "shadows"]:
		await call(part)


## How many pieces of land are drawn, and whether the ones at the crab's own landing are among them.
func _drawn() -> Array:
	var here: int = Island.ORDER.find(sim.state.crab.place)
	var many := 0
	var own := 0
	for node: Node3D in main.island._pieces:
		many += int(node.visible)
		own += int(node.visible and main.island._pieces[node] == here)
	return [many, own]


func island() -> void:
	var all: int = main.island._pieces.size()
	main.set_mode(main.Mode.HOME)
	main.view.recentre()
	main.view.cut()
	await wait(0.2)
	var above := _drawn()
	check(above[0] < all * 0.7 and above[1] > 0, "at rest at home the far side is left out: %s of %d" % [above, all])
	main.view.tilt = -0.3
	await wait(1.0)
	var low := _drawn()
	check(low[0] > above[0] and low[0] < all, "looking further out over the hills, more is drawn: %s" % [low])
	main.view.shot = "look"
	await wait(0.1)
	check(_drawn()[0] == all, "all of it in a view that looks round the island")
	main.set_mode(main.Mode.HOME)
	main.view.cut()
	await wait(0.2)
	sim.state.crab.state = "walking"
	sim.state.crab.next_place = "river_mouth"
	sim.state.crab.leaves_utc = main.clock.now()
	main._leave_out_hidden()
	if sim.is_walking():
		check(_drawn()[0] == all, "and all of it while the crab walks")
	sim.state.crab.state = "resting"


func crab() -> void:
	seed(3)
	var c := CrabModel.new()
	main.add_child(c)
	c.build(main.look)
	c.jump_to(Vector3.ZERO, 0.0)
	var camera := Camera3D.new()
	main.add_child(camera)
	camera.fov = 45.0
	var out := 0
	var wrong := 0
	for i in 200:
		c.step(0.05, Vector3.ZERO, 0.0)
		camera.position = Vector3(randf_range(-25, 25), randf_range(3, 25), randf_range(-25, 25))
		camera.look_at(Vector3(randf_range(-14, 14), randf_range(0, 14), randf_range(-14, 14)))
		c.leave_out_unseen(camera)
		var sides := camera.get_frustum()
		for rig: Rig in [c._face, c._limbs]:
			if rig.layers != 0:
				continue
			out += 1
			var points := rig.points()
			for k in range(0, points.size(), 7):
				var at := rig.global_transform * points[k]
				if points[k] != Vector3.ZERO and sides.all(func(side: Plane) -> bool: return side.distance_to(at) < 0.0):  # What is folded away is at zero.
					wrong += 1
					break
	check(out > 20, "often some of the crab is out of the picture: %d" % out)
	check(wrong == 0, "and nothing that is in it is ever left out: %d" % wrong)
	camera.free()
	c.free()


## Every rough copy is lighter than its model and uses its points. One whose model has gone or changed is never used.
func shadows() -> void:
	var bad := []
	for file in ResourceLoader.list_directory(Better.SHADES):
		var from := Better.FOLDER.path_join(file)
		var shade := load(Better.SHADES.path_join(file)) as Resource
		if not ResourceLoader.exists(from) or load(from).get_meta("size") != shade.get_meta("size"):
			continue
		var arrays: Array = Better.read(load(from))[0]
		var corners: PackedInt32Array = shade.get_meta("corners")
		var most := 0
		for i in corners:
			most = maxi(most, i)
		if corners.size() % 3 != 0 or corners.size() >= arrays[Mesh.ARRAY_INDEX].size() or most >= arrays[Mesh.ARRAY_VERTEX].size():
			bad.append(file)
	check(bad.is_empty(), "the shadows fit their models. Run scripts/improve-meshes.sh for: %s" % [bad.slice(0, 5)])
