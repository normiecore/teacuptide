extends SceneTree
## What grows at a place, taken apart into pieces: nothing is lost, each piece holds together, and none is large.
##   -s res://tests/cut_up_test.gd

var failures: Array[String] = []


func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)


func _initialize() -> void:
	var m := MeshKit.new(3)
	for i in 160:
		m.ball(Vector3(m.rng.randf_range(-12, 12), 0, m.rng.randf_range(-9, 9)), m.rng.randf_range(0.1, 0.4), Color(m.rng.randf(), 0.5, 0.5), 8, 6)
	m.tuft(Vector3(2, 0, 2), 40, 0.4, Color.GREEN, Color.YELLOW)
	var parts := Better.parts_of(m.mesh()).slice(0, 2)
	parts[1] = {0.1: (parts[0][Mesh.ARRAY_INDEX] as PackedInt32Array).slice(0, 3000)}
	var other := MeshKit.new(4)
	other.ball(Vector3.ZERO, 0.5, Color.RED)
	var small := Better.parts_of(other.mesh()).slice(0, 2)
	var things := [[parts, Transform3D.IDENTITY, Color.WHITE]]
	for i in 20:
		things.append([small, Transform3D(Basis.from_scale(Vector3.ONE * 2.0), Vector3(i - 10, 0, 5)), Color.WHITE])
	var whole := Nature._joined(things, false)
	var began := Time.get_ticks_usec()
	var pieces := CutUp.share(things).map(func(piece: Array) -> Join: return Nature._joined(piece, false))
	print("%d triangles in %d pieces, %.1f ms" % [whole.corners.size() / 3, pieces.size(), (Time.get_ticks_usec() - began) / 1000.0])
	check(pieces.size() > 3, "it is taken apart")
	check(pieces.all(func(j: Join) -> bool: return j.corners.size() / 3 < CutUp.PIECE * 1.5), "into small pieces")
	check(_triangles([whole], -1) == _triangles(pieces, -1), "every triangle is there once, with its colours and where the light falls")
	check(_triangles([whole], 7) == _triangles(pieces, 7), "and so it is in the simpler copies")
	# Two balls that touch nobody are apart, and one ball never is.
	var one := MeshKit.new(5)
	one.ball(Vector3(CutUp.CELL, 0, 0), 1.0, Color.RED)  # Right across the edge between two cells.
	check(CutUp.islands(Better.parts_of(one.mesh())).size() == 1, "what hangs together stays together")
	print("ok" if failures.is_empty() else "FAILED\n  " + "\n  ".join(failures))
	quit(1 if failures else 0)


## How often each triangle is there: the full shape, or one of the simpler copies.
func _triangles(joins: Array, step: int) -> Dictionary:
	var out := {}
	for j: Join in joins:
		var list := j.corners if step < 0 else j.simpler[step]
		var a := j.arrays()
		for t in range(0, list.size(), 3):
			var say := ""
			for k in 3:
				var p := list[t + k]
				say += "%s %s %s %s|" % [a[Mesh.ARRAY_VERTEX][p].snappedf(0.001), a[Mesh.ARRAY_NORMAL][p].snappedf(0.01), a[Mesh.ARRAY_COLOR][p], a[Mesh.ARRAY_TEX_UV2][p]]
			out[say] = out.get(say, 0) + 1
	return out
