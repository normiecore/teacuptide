extends SceneTree
## Things at home that stand still are joined to be drawn: nothing is lost by it, a full strip is made lighter, and an
## ordinary one is left as fine as it was. What it all costs to draw is in garden_cost.gd.

var failures: Array[String] = []


func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)


func _initialize() -> void:
	var look := Look.new()
	root.add_child(look)
	await process_frame
	var few := _strip(look, 2)
	var g: Dictionary = few.batch._groups[Batch.strip(0.0)]
	check(_shown(g).size() == 1, "a few things are drawn as one")
	check(_corners(_shown(g)) == few.corners, "in all their detail")
	check(g.pieces[0].lod_bias == 1.0, "and as finely as ever from further off")
	var full := _strip(look, 30)
	g = full.batch._groups[Batch.strip(0.0)]
	var pieces := _shown(g)
	check(pieces.size() > 1 and pieces.size() <= Batch.MOST_PIECES, "a full strip is drawn in a few pieces, not %d" % pieces.size())
	check(_corners(pieces) < full.corners * 0.7, "with less of what nobody sees")
	var box: AABB = pieces[0].mesh.get_aabb()
	for piece in pieces:
		box = box.merge(piece.mesh.get_aabb())
	check(box.position.x < -4.0 and box.end.x > 4.0, "from one end to the other")
	check(g.shade.mesh.surface_get_array_index_len(0) < _corners(pieces), "its shadow is thrown by something lighter still")
	check(full.things.values().all(func(t: Node3D) -> bool: return t.get_child(0).layers == 0), "nothing is drawn twice")
	full.batch.disturb(3)
	check(_shown(g).is_empty() and g.shade.mesh == null, "a touch takes it apart")
	check(full.things.values().all(func(t: Node3D) -> bool: return t.get_child(0).layers == 1), "and each thing is there by itself in the same frame")
	print("ok" if failures.is_empty() else "FAILED\n  " + "\n  ".join(failures))
	quit(1 if failures else 0)


## Grown plants side by side from left to right, joined.
func _strip(look: Look, count: int) -> Dictionary:
	var home := Node3D.new()
	root.add_child(home)
	var batch := Batch.new(look)
	home.add_child(batch)
	var things := {}
	var corners := 0
	for i in count:
		var node := Node3D.new()
		home.add_child(node)
		node.position = Vector3(lerpf(-4.5, 4.5, i / float(count - 1)), 0, 0)
		var mesh: Mesh = PlantModels.body("beach_glory", 2, false)
		look.put_mesh(mesh, node)
		corners += Better.parts_of(mesh)[0][Mesh.ARRAY_INDEX].size()
		things[i] = node
	for i in 4000:
		if not batch.step(Batch.CALM + 0.1, things):
			break
		OS.delay_usec(200)
	return {"batch": batch, "things": things, "corners": corners}


func _shown(g: Dictionary) -> Array:
	return g.pieces.filter(func(p: MeshInstance3D) -> bool: return p.visible and p.mesh != null)


func _corners(pieces: Array) -> int:
	return pieces.reduce(func(sum: int, p: MeshInstance3D) -> int: return sum + p.mesh.surface_get_array_index_len(0), 0)
