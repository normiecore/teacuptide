extends SceneTree
## Things at home that stand still are joined to be drawn: nothing is lost by it, each is as fine as its distance asks and
## rough only while it is out of the picture, and it works however much land there is. What it all costs to draw is in
## garden_cost.gd.

const FAR := 0.001  ## How large a dot of the picture is a metre away, about.

var failures: Array[String] = []


func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)


func _initialize() -> void:
	var look := Look.new()
	root.add_child(look)
	await process_frame
	var few := _home(look, _row(2))
	check(_pieces(few.batch).size() == 2 and _corners(few.batch) == few.corners, "with nobody to look, a few things are drawn in all their detail")
	var full := _home(look, _row(30))
	check(_pieces(full.batch).size() == 3, "a row from end to end is drawn in three patches, not %d" % _pieces(full.batch).size())
	check(_corners(full.batch) < full.corners * 0.7, "a full patch goes without what nobody sees")
	var g: Dictionary = full.batch._groups[Batch.patch_of(Vector3.ZERO)]
	check(_len(g.shade) < _len(g.piece), "its shadow is thrown by something lighter still")
	check(full.things.values().all(func(t: Node3D) -> bool: return t.get_child(0).layers == 0), "nothing is drawn twice")

	var other: Dictionary = full.batch._groups[Batch.patch_of(full.things[0].position)]
	full.batch.disturb(15)
	check(g.piece.mesh == null and g.shade.mesh == null and not g.done, "a touch takes its patch apart")
	check(other.done and other.piece.mesh != null, "and only that one")
	check(range(12, 18).all(func(i: int) -> bool: return full.things[i].get_child(0).layers == 1), "and each thing in it is there by itself in the same frame")
	for i in 2000:  # What was touched still moves, and the rest needn't wait for it.
		full.batch.step(0.0 if i else Batch.SOON + 0.01, full.things)
		if g.done:
			break
		OS.delay_usec(200)
	check(g.piece.mesh != null and full.things[15].get_child(0).layers == 1 and full.things[14].get_child(0).layers == 0, "a moment later only what was touched is there by itself")
	var without := _len(g.piece)
	full.batch.disturb(15)
	check(g.done and g.piece.mesh != null, "and as long as it goes on moving the rest stays joined")
	full.batch.step(Batch.CALM + 0.1, full.things)
	check(g.piece.mesh != null and full.things[15].get_child(0).layers == 1, "nothing is taken apart to take it in again")
	_join(full)
	check(full.batch.is_joined() and _len(g.piece) > without and full.things[15].get_child(0).layers == 0, "and then it is joined again")

	# Land can be anywhere, and nothing about it is counted beforehand.
	var wide: Array[Vector3] = []
	for x in range(-20, 21, 5):
		for z in range(-30, 11, 5):
			wide.append(Vector3(x, 0, z))
	var large := _home(look, wide)
	check(_corners(large.batch) == large.corners, "a home of any size is drawn whole")
	check(large.batch._groups.size() <= 81, "in no more patches than there are places")

	var lawn := look.put_mesh(PlantModels.body("beach_glory", 2, false), large.batch.get_parent())
	Look.lighten_shadow(lawn)
	large.batch.lay("lawn", [lawn] as Array[MeshInstance3D])
	check(not large.batch.is_joined() and lawn.layers == 1, "ground is there by itself at first")
	_join(large)
	check(large.batch.is_joined() and lawn.layers == 0 and not Look.shade_of(lawn).visible and large.batch._groups.lawn.piece.mesh != null, "and then joined like things are, its shadow too")

	_shadows(large)
	_as_seen(look)
	_by_parts()
	_eye_moves(look)
	_ground_hides_nothing(look)
	print("ok" if failures.is_empty() else "FAILED\n  " + "\n  ".join(failures))
	quit(1 if failures else 0)


## Shadows are drawn in fewer pieces than what throws them, with nothing lost and nothing thrown twice.
func _shadows(home: Dictionary) -> void:
	var batch: Batch = home.batch
	var all := func(only_seen: bool) -> Array:
		var out := []
		for g: Dictionary in batch._groups.values():
			if g.shade.mesh and (g.shade.visible or not only_seen):
				out.append(g.shade)
		for w: Dictionary in batch._wide.values() if only_seen else []:
			if w.node.visible:
				out.append(w.node)
		return out
	var sum := func(of: Array) -> int: return of.reduce(func(so_far: int, p: MeshInstance3D) -> int: return so_far + _len(p), 0)
	var apart: Array = all.call(false)
	var thrown: Array = all.call(true)
	check(thrown.size() < apart.size() * 0.5, "%d shadows for %d patches" % [thrown.size(), apart.size()])
	check(sum.call(thrown) == sum.call(apart), "which is all of them, once")
	var g: Dictionary = batch._groups[Batch.patch_of(home.things[0].position)]
	batch.disturb(0)
	check(sum.call(all.call(true)) == sum.call(all.call(false)) and g.shade.mesh == null, "a touch gives its neighbours their own again at once")
	_join(home)
	check(sum.call(all.call(true)) == sum.call(apart) and all.call(true).size() == thrown.size(), "and then they are joined as before")
	var other: Dictionary = batch._groups.values()[0]
	other.dark = false
	batch._cast(other)
	check(sum.call(all.call(true)) == sum.call(apart) - _len(other.shade), "and what can't fall in the picture isn't drawn")


## What is drawn of things by where they are in the picture.
func _as_seen(look: Look) -> void:
	var mesh: Mesh = PlantModels.body("beach_glory", 2, false)
	var parts := []
	for at: Vector3 in [Vector3(0, 0, 2), Vector3(0, 0, -2), Vector3(0, 0, -20), Vector3(9, 0, -2)]:
		parts.append([Better.parts_of(mesh), Transform3D(Basis(), at), true, mesh.get_aabb(), StillPatch.SHADE_OFF])
	var patch := StillPatch.new(parts)
	var see := _sight(Vector3(0, 0, 6))
	var out := patch.pick(see, PackedByteArray())
	var levels: PackedByteArray = out.levels
	check(levels[0] < levels[1] and levels[1] < levels[2], "what is further off is drawn more simply, in one mesh: %s" % [levels])
	check(levels[3] == patch.offs[3].size() - 1, "and what is out of the picture as simply as it goes")
	for i in 3:
		var near := absf(patch.middles[i].z - 6.0) - patch.halves[i].z
		check(patch.offs[i][levels[i]] <= near * FAR / patch._ease(near), "never rougher than its distance allows")
	check(patch.pick(see, levels).mesh == null, "nothing is made again when nothing changes")
	check(out.slack > 0.0 and out.slack < INF, "it knows how far the eye may go")
	var there := _sight(Vector3(0, 0, 6) + Vector3(0, 0, -out.slack * 0.99))
	levels = patch.pick(there, PackedByteArray()).levels
	for i in 3:
		var near := absf(patch.middles[i].z - there.eye.z) - patch.halves[i].z
		check(patch.offs[i][out.levels[i]] <= near * FAR * StillPatch.LATE / patch._ease(near) + 0.0001, "and up to there nothing is much too rough")
	patch.full = StillPatch.FULL + 1
	for away: float in [2.0, 7.9, 8.5, 10.0, 11.0, 15.0, 30.0]:
		check(is_equal_approx(patch._from(away / patch._ease(away)), away), "how fine and from where agree at %.1f m" % away)
	see.sun = Vector3(0, -1, 0)
	see.eye = Vector3(60, 0, 6)
	see.sides = _sight(see.eye).sides
	check(not patch.pick(see, PackedByteArray()).dark, "a shadow that can't fall in the picture isn't drawn")
	see.sun = Vector3(1, -0.2, 0).normalized()  # A long one, into the picture.
	see.high = 10.0
	check(patch.pick(see, PackedByteArray()).dark, "one that falls into it from outside is")


## More changes than can melt at one time: it goes in several steps, and none of them is too large to melt.
func _by_parts() -> void:
	var mesh: Mesh = PlantModels.body("beach_glory", 2, false)
	var parts := []
	for i in 60:
		parts.append([Better.parts_of(mesh), Transform3D(Basis(), Vector3(i % 10 * 0.4 - 1.8, 0, i / 10 * -0.3)), true, mesh.get_aabb(), StillPatch.SHADE_OFF])
	var patch := StillPatch.new(parts)
	var see := _sight(Vector3(0, 0, 6))
	var fine := PackedByteArray()
	fine.resize(patch.offs.size())
	see.dot *= 8.0
	var goal: PackedByteArray = patch.pick(see, fine).levels
	var now := fine
	var steps := 0
	while steps < 20:
		var out := patch.pick(see, now, true, true, true)
		check(out.left != null and out.left_many <= Melt.ALONE, "each step can melt")
		now = out.levels
		steps += 1
		if not out.part:
			break
	check(steps > 1 and now == goal, "after %d steps all of it is where it would be at once" % steps)


## In a home, as somebody walks up to it.
func _eye_moves(look: Look) -> void:
	var eye := Camera3D.new()
	look.stage.size = Vector2i(390, 844)  # Without a screen it is tiny.
	look.stage.add_child(eye)
	eye.fov = 45.0
	eye.position = Vector3(0, 0, 30)
	eye.make_current()
	var home := _home(look, _row(30))
	var far := _corners(home.batch)
	var middle: MeshInstance3D = home.batch._groups[Batch.patch_of(Vector3.ZERO)].piece
	var simple := _len(middle)
	check(far < home.corners * 0.4, "a home far away is drawn simply")
	eye.position.z = 7.0
	home.batch._process(0.016)
	check(_len(middle) > simple, "a leap towards it is answered in the same frame")
	eye.position.z = 30.0
	home.batch._process(0.016)
	for i in 100:
		home.batch._process(0.016)
		OS.delay_usec(200)
	check(_corners(home.batch) == far, "back where it was it is as simple again: %d and %d" % [_corners(home.batch), far])
	home.batch.suit(FAR / 20.0)
	check(_corners(home.batch) > far, "a sharper picture gets more")
	home.batch.suit(0.0)
	check(_corners(home.batch) == far, "and then it is as before")
	var made: Array = _pieces(home.batch).map(func(p: MeshInstance3D) -> Mesh: return p.mesh)
	for i in 100:
		home.batch._process(0.016)
	check(_pieces(home.batch).map(func(p: MeshInstance3D) -> Mesh: return p.mesh) == made, "and nothing is made while the eye rests")
	eye.queue_free()


## What melts lies a little in front, and ground that did so would cover what stands on it.
func _ground_hides_nothing(look: Look) -> void:
	check(Melt.nearer(1.0) == Melt.DOT and Melt.nearer(16.0) * 15.0 < 0.03, "however simply things are drawn, what melts comes no more than a finger's width nearer")
	var eye := Camera3D.new()
	look.stage.add_child(eye)
	eye.fov = 45.0
	eye.position = Vector3(0, 0, 12)
	eye.make_current()
	var home := _home(look, _row(4))
	var lawn := look.put_mesh(PlantModels.body("beach_glory", 2, false), home.batch.get_parent())
	home.batch.lay("lawn", [lawn] as Array[MeshInstance3D])
	_join(home)
	for i in 100:
		home.batch._process(0.016)
		OS.delay_usec(200)
	look.stage.mesh_lod_threshold = 6.0
	var fronts := {}
	for i in 300:
		home.batch._process(0.016)
		for at: Variant in home.batch._groups:
			for one in home.batch._groups[at].piece.get_children():
				if one is Melt:
					fronts[at is String] = one._is.get_instance_shader_parameter("front")
		OS.delay_usec(200)
	look.stage.mesh_lod_threshold = 1.0
	check(fronts.has(true) and fronts[true] == 0.0, "ground melts exactly where it lies: %s" % fronts)
	check(fronts.has(false) and fronts[false] == null, "and things just in front of what takes their place")
	eye.queue_free()


func _sight(eye: Vector3) -> StillPatch.Sight:
	var out := StillPatch.Sight.new()
	out.eye = eye
	out.seen = Transform3D(Basis(), -eye)
	out.dot = FAR
	out.room = Batch.ROOM
	for side: Vector3 in [Vector3(1, 0, 0.4), Vector3(-1, 0, 0.4), Vector3(0, 1, 0.8), Vector3(0, -1, 0.8), Vector3(0, 0, 1)]:
		out.sides.append(Plane(side.normalized(), eye))
	return out


## Places side by side from left to right.
func _row(count: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in count:
		out.append(Vector3(lerpf(-4.5, 4.5, i / float(count - 1)), 0, 0))
	return out


## Grown plants in these places, joined.
func _home(look: Look, places: Array[Vector3]) -> Dictionary:
	var home := Node3D.new()
	root.add_child(home)
	var batch := Batch.new(look)
	home.add_child(batch)
	var things := {}
	var corners := 0
	for i in places.size():
		var node := Node3D.new()
		home.add_child(node)
		node.position = places[i]
		var mesh: Mesh = PlantModels.body("beach_glory", 2, false)
		look.put_mesh(mesh, node)
		corners += Better.parts_of(mesh)[0][Mesh.ARRAY_INDEX].size()
		things[i] = node
	var out := {"batch": batch, "things": things, "corners": corners}
	_join(out)
	return out


func _join(home: Dictionary) -> void:
	for i in 20000:
		if not home.batch.step(Batch.CALM + 0.1, home.things):
			break
		OS.delay_usec(200)


func _pieces(batch: Batch) -> Array:
	return batch._groups.values().map(func(g: Dictionary) -> MeshInstance3D: return g.piece).filter(func(p: MeshInstance3D) -> bool: return p.visible and p.mesh != null)


func _len(piece: MeshInstance3D) -> int:
	return piece.mesh.surface_get_array_index_len(0)


func _corners(batch: Batch) -> int:
	return _pieces(batch).reduce(func(sum: int, p: MeshInstance3D) -> int: return sum + _len(p), 0)
