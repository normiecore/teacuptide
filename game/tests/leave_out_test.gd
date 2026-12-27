extends "res://tests/home_base.gd"
## What nobody can see isn't drawn, and whatever can be seen is: the far side of the island, and the giant crab's face and limbs.
## godot --headless --path game --fixed-fps 160 -s res://tests/leave_out_test.gd


func play() -> void:
	for part: String in OS.get_environment("ONLY").split(",") if OS.has_environment("ONLY") else ["island", "crab", "beside", "sky", "shadows"]:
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
		for part in 1 + c._limbs.pieces.size():
			var rig: Rig = c._face if part == 0 else c._limbs
			if (rig if part == 0 else rig.pieces[part - 1]).layers != 0 or part > 0 and rig.layers != 0:
				continue
			out += 1
			var points := rig.points()
			if part > 0:
				var own := PackedVector3Array()
				for p in rig.triangles(CrabModel.LIMB_PIECES[part - 1]):
					own.append(points[p])
				points = own
			for k in range(0, points.size(), 7):
				var at := rig.global_transform * points[k]
				if points[k] != Vector3.ZERO and sides.all(func(side: Plane) -> bool: return side.distance_to(at) < 0.0):  # What is folded away is at zero.
					wrong += 1
					break
	check(out > 20, "often some of the crab is out of the picture: %d" % out)
	check(wrong == 0, "and nothing that is in it is ever left out: %d" % wrong)
	camera.free()
	c.free()


## A box that is said to be beside the picture has no point in it, and most of those that have none are found.
func beside() -> void:
	seed(5)
	var camera := Camera3D.new()
	main.add_child(camera)
	var wrong := 0
	var found := 0
	var none := 0
	for i in 400:
		camera.position = Vector3(randf_range(-20, 20), randf_range(3, 20), randf_range(-20, 20))
		camera.look_at(Vector3(randf_range(-9, 9), randf_range(0, 9), randf_range(-9, 9)))
		var to := Transform3D(Basis(Vector3.UP, randf() * TAU), Vector3(randf_range(-9, 9), 5, randf_range(-9, 9)))
		var box := AABB(Vector3(-5, 0, -1), Vector3(10, 3, 2))
		var within := false
		for x in 21:
			for y in 7:
				for z in 5:
					within = within or camera.is_position_in_frustum(to * (box.position + box.size * Vector3(x / 20.0, y / 6.0, z / 4.0)))
		var said := OutOfFrame.is_beside(box, to, camera.get_frustum())
		wrong += int(said and within)
		none += int(not within)
		found += int(said)
	check(wrong == 0, "nothing in the picture is said to be beside it: %d" % wrong)
	check(found > none * 0.7, "and most of what is beside it is found: %d of %d" % [found, none])
	camera.free()
	# At home: what is put on the strips later is looked at as well, and a picture from elsewhere has all of it.
	main.set_mode(main.Mode.HOME)
	main.view.cut()
	await wait(0.2)
	check(main.look.beside._parents.has(main.home._batch), "the strips of the garden are looked after")
	main.look.leave_nothing_out(true)
	check(main.look._sky.visible and main.look.beside.is_off(), "for a picture from somewhere else all is drawn")
	main.look.leave_nothing_out(false)
	check(not main.look.beside.is_off(), "and then only what is seen again")


## The sky is drawn whenever any of it could be in the picture.
func sky() -> void:
	seed(6)
	var camera := Camera3D.new()
	main.look.stage.add_child(camera)
	var wrong := 0
	var out := 0
	for i in 300:
		camera.fov = randf_range(38, 60)
		camera.position = Vector3(0, randf_range(3, 40), 0)
		camera.rotation = Vector3(randf_range(-1.35, 0.1), randf() * TAU, 0)
		if Look._looks_below_horizon(camera):
			out += 1
			var size := camera.get_viewport().get_visible_rect().size
			for corner: Vector2 in [Vector2.ZERO, Vector2(size.x * 0.5, 0), Vector2(size.x, 0)]:
				var way := camera.project_ray_normal(corner)
				if way.y >= 0.0 or camera.position.y / -way.y > Look.SEA_WIDE:
					wrong += 1
	check(out > 50 and wrong == 0, "no sky where it is left out: %d wrong of %d" % [wrong, out])
	camera.free()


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
