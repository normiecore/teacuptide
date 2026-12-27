extends SceneTree
## Many plants drawn as batches: each has the copy its own distance allows, none is lost, and nothing flickers.
## godot --headless --path game -s res://tests/crowd_test.gd

const OFFS := [0.0, 0.004, 0.009, 0.026]

var failures: Array[String] = []
var look: Look
var camera := Camera3D.new()


func _initialize() -> void:
	look = Look.new()
	root.add_child(look)
	await process_frame
	look.set_process(false)
	look.stage.add_child(camera)
	look.stage.size = Vector2i(780, 1688)
	camera.fov = 40.0
	camera.make_current()
	for part: String in ["levels", "distance", "turning", "border", "kinds", "changing", "another_eye", "far"]:
		call(part)
	print("CROWD OK" if failures.is_empty() else "FAILED:\n" + "\n".join(failures))
	quit(failures.size())


func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append("  " + what)


func levels() -> void:
	var offs := PackedFloat32Array(OFFS)
	check(Crowd.level(offs, 1000.0, 1.0) == 0, "near by it is the finest")
	check(Crowd.level(offs, 100.0, 1.0) == 1, "further off a simpler one, as soon as nobody can tell")
	check(Crowd.level(offs, 10.0, 1.0) == 3, "and the simplest in the distance")
	check(Crowd.level(offs, 100.0, 4.0) == 3 or Crowd.level(offs, 100.0, 4.0) == 2, "sooner when there is too much in the picture")
	var last := 3
	for metre in range(1, 400):  # Coming nearer.
		var now := Crowd.level(offs, metre, 1.0, last)
		check(now <= last and offs[now] * metre <= 1.0, "coming nearer it only gets finer, and is never more than a dot off")
		last = now


## Six across and many deep, going away from the camera.
func _field(many: int, ids := ["paper_daisy"]) -> Crowd:
	var c := Crowd.new(look)
	root.add_child(c)
	for i in many:
		var id: String = ids[i % ids.size()]
		c.learn(id, func() -> Array: return PlantModels.without_soil(Better.parts_of(PlantModels.body(id, 2)).slice(0, 2)))
		c.put(i, id, Transform3D(Basis(Vector3.UP, i), Vector3(i % 6 - 2.5, 0.0, -(i / 6))))
	return c


func _look_at(from: Vector3, to: Vector3) -> void:
	camera.look_at_from_position(from, to)


## Every plant that can be seen is in some batch, just once.
func _whole(c: Crowd, when: String) -> void:
	var drawn := {}
	for id: String in c._batches:
		var b: Crowd.Batchful = c._batches[id]
		for l in b.nodes.size():
			var many: MultiMesh = b.nodes[l].multimesh
			check(b.nodes[l].visible == (many.visible_instance_count > 0), "an empty batch is not a draw")
			for k in many.visible_instance_count:
				var i := b.slots[l][k]
				check(not drawn.has(i), "%s, none is drawn twice" % when)
				check(c._of[i] == b and l <= c._now[i], "%s, each is as fine as it has to be, or finer" % when)
				drawn[i] = true
	for i in c._names.size():
		if camera.is_position_in_frustum(c._mid[i]):
			check(drawn.has(i), "%s, plant %d can be seen and is drawn" % [when, i])
	check(drawn.size() == c._now.size() - Array(c._now).count(-1), "%s, what is counted is drawn" % when)


func distance() -> void:
	var c := _field(240)
	_look_at(Vector3(0, 3.0, 3.0), Vector3(0, 0, -6))
	c.settle()
	_whole(c, "from the near end")
	check(c.copy_of(0) == 0 or c.copy_of(0) == -1, "at the camera's feet it is the finest")
	var last := 0
	for row in 40:
		var now := c.copy_of(row * 6 + 2)
		if now >= 0:
			check(now >= last, "no row further off is finer than one before it (%d)" % row)
			last = now
	check(last >= 1, "and the far end is drawn much more simply (%d)" % last)
	var before := c.counts("paper_daisy")
	look.stage.mesh_lod_threshold = 4.0
	c.settle()
	_whole(c, "with too much in the picture")
	check(c.counts("paper_daisy")[0] < before[0], "Budget makes them simpler too")
	look.stage.mesh_lod_threshold = 1.0
	c.queue_free()


func turning() -> void:
	var c := _field(120, ["paper_daisy", "taro"])
	for i in 72:
		var a := i * TAU / 72.0
		_look_at(Vector3(0.3, 4.0, -10.0), Vector3(0.3 + sin(a) * 6.0, 0.0, -10.0 + cos(a) * 6.0))
		c.settle()
		_whole(c, "having turned %d" % (i * 5))
	# Too small a move to work anything out again: the margin has to do.
	_look_at(Vector3(0.3, 4.0, 2.0), Vector3(0.3, 0.0, -6.0))
	c.settle()
	var times := c.repicks
	camera.global_position += Vector3(0.06, 0.0, 0.06)
	camera.rotate_y(0.008)
	c.settle()
	check(c.repicks == times, "a small move changes nothing")
	_whole(c, "after a small move")
	for i in 100:
		c.settle()
	check(c.repicks == times, "and standing still costs nothing")
	c.queue_free()


## Going back and forth over the place where one copy gives way to the next.
func border() -> void:
	var c := _field(60)
	var at := func(z: float) -> int:
		_look_at(Vector3(0, 3.0, z), Vector3(0, 0, z - 8.0))
		c._seen_lens = Vector2.ZERO  # Worked out again, however small the step.
		c.settle()
		return c.copy_of(32)
	var z := 3.0
	var was: int = at.call(z)
	while at.call(z) == was and z < 40.0:
		z += 0.05
	check(z < 40.0, "somewhere it gets simpler")
	var changes := 0
	was = at.call(z)
	for i in 40:
		var now: int = at.call(z + (0.15 if i % 2 else -0.15))
		changes += int(now != was)
		was = now
	check(changes <= 1, "swaying there it keeps what it has (%d changes)" % changes)
	c.queue_free()


func kinds() -> void:
	var c := _field(4, ["paper_daisy"])
	for i in 3:
		c.learn("taro", func() -> Array: return PlantModels.without_soil(Better.parts_of(PlantModels.body("taro", 2)).slice(0, 2)))
		c.put("t%d" % i, "taro", Transform3D(Basis.IDENTITY, Vector3(i * 0.3, 0, 1)))
	_look_at(Vector3(0, 6.0, 9.0), Vector3(0, 0, 0))
	c.settle()
	check(c.copy_of("t0") == -2 and c.copy_of(0) >= 0, "a few of a kind are joined, more are a batch")
	var seen := c.get_children().filter(func(n: Node) -> bool: return n.visible)
	check(seen.size() == 3, "one draw for the daisies, one for the few, one for all shadows (%d)" % seen.size())
	c.put("t3", "taro", Transform3D(Basis.IDENTITY, Vector3(0.9, 0, 1)))
	c.settle()
	check(c.copy_of("t0") >= 0 and Array(c.counts("taro")).reduce(func(a: int, b: int) -> int: return a + b) == 4, "a fourth makes them a batch")
	c.clear()
	c.settle()
	check(c._batches.is_empty() and c._joined_was.is_empty(), "and nothing is left when they are all gone")
	c.queue_free()


func changing() -> void:
	var c := _field(60, ["paper_daisy", "taro"])
	_look_at(Vector3(0, 7.0, 9.0), Vector3(0, 0, -4))
	c.settle()
	c.drop(14)
	c.put(16, "paper_daisy", Transform3D(Basis.IDENTITY, Vector3(9, 0, 9)))
	c.put(17, "paper_daisy", c.plants[17][1])
	c.settle()
	_whole(c, "after a change")
	check(c.copy_of(14) == -2 and c.plants.size() == 59, "what was dug up is gone")
	for id: String in c._batches if DisplayServer.get_name() != "headless" else []:  # Without a screen a MultiMesh forgets where things are.
		var b: Crowd.Batchful = c._batches[id]
		for l in b.nodes.size():
			for k in b.nodes[l].multimesh.visible_instance_count:
				check(b.nodes[l].multimesh.get_instance_transform(k).is_equal_approx(c._at[b.slots[l][k]]), "each stands where it was put")
	c.queue_free()


func another_eye() -> void:
	var c := _field(60)
	_look_at(Vector3(0, 2.0, 0.0), Vector3(0, 2.0, 9.0))  # Away from it.
	c.settle()
	check(Array(c._now).count(-1) == 60, "nothing is drawn behind the camera")
	var other := Camera3D.new()
	look.stage.add_child(other)
	other.look_at_from_position(Vector3(0, 6, 8), Vector3.ZERO)
	c.look_from(other, 1600.0)
	check(Array(c._now).count(-1) == 0, "but a postcard has all of them")
	c.look_from(null)
	check(Array(c._now).count(-1) == 60, "and then it is as before")
	other.queue_free()
	c.queue_free()


func far() -> void:
	var c := _field(60)
	c.far = true
	c.settle()
	check(c.get_children().all(func(n: GeometryInstance3D) -> bool: return n.layers == 2 and not (n.has_meta("shade") and n.visible)), "from the crab's back it throws no shadow")
	c.far = false
	check(c.get_children().all(func(n: GeometryInstance3D) -> bool: return n.layers == 1 and not (n.has_meta("shade") and not n.visible)), "ashore it does")
	c.queue_free()
