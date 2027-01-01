class_name ShellGrass
extends RefCounted
## Grass that spreads over the bare gardens of a shell at the bay (core/raising.gd). A garden that it has all of looks as any other
## does. On one it is still coming over, the ground is earth, with the green part laid on top, and no long grass hangs over the edge.

const FINE := 4  ## Pieces to a square, each way.
const DONE := 0.1  ## Squares further than a garden's last corner, and all of it is green.
const THICK := 0.05  ## Metres that the green lies over the earth.
const RAGGED := 0.28  ## How uneven its edge is, in squares.


## `grass` takes a point in squares, and says how far inside the grass it is (Raising.grass).
static func grow(home: Home, grass: Callable) -> void:
	var again := {}  ## The first of each lot of gardens that are drawn as one, and have to be put together again.
	for id: String in home._grounds:
		var least := INF
		var most := -INF
		for tile: Vector2i in Content.tiles_in(id):
			for corner: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
				var on: float = grass.call(Vector2(tile) + Vector2(corner) * 0.98 + Vector2(0.01, 0.01))
				least = minf(least, on)
				most = maxf(most, on)
		if _dress(home, id, grass, "all" if least > DONE else "none" if most < -RAGGED else "some"):
			again[home.ground._with(id)[0]] = true
	for first: String in again:
		_lay(home, first)


static func _dress(home: Home, id: String, grass: Callable, how: String) -> bool:
	var lawn: MeshInstance3D = home._grounds[id]
	if how == lawn.get_meta("grass", "all") and how != "some":
		return false
	if not lawn.has_meta("green"):
		lawn.set_meta("green", lawn.mesh)
	lawn.set_meta("grass", how)
	lawn.mesh = lawn.get_meta("green") if how == "all" else _bare(lawn.get_meta("green"))
	var patch: MeshInstance3D = lawn.get_meta("patch") if lawn.has_meta("patch") else null
	if patch:
		lawn.remove_meta("patch")
		patch.queue_free()
	if how == "some":
		patch = home._look.put_mesh(_patch(home, id, grass), home, lawn.position, false)
		lawn.set_meta("patch", patch)
	return true


## As HomeGround._lay does, but without the long grass where it hasn't come yet.
static func _lay(home: Home, first: String) -> void:
	var parts: Array[MeshInstance3D] = []
	var bare: Array[MeshInstance3D] = []
	for id: String in home.ground._with(first):
		if not home._tufts.has(id):
			continue
		var lawn: MeshInstance3D = home._grounds[id]
		parts.append(lawn)
		if lawn.has_meta("patch"):
			parts.append(lawn.get_meta("patch"))
		var long: Array[MeshInstance3D] = [home.ground._fringes[id][0], home._tufts[id][0]]
		if lawn.get_meta("grass", "all") == "all":
			parts.append_array(long)
		else:
			bare.append_array(long)
		for kept: Dictionary in [home.ground._pieces, home.ground._ways]:
			if kept.has(id):
				parts.append(kept[id])
	home._batch.lay(first, parts)
	for part in bare:  # After that, which shows again whatever it had joined.
		part.visible = false


static var _bares := {}  ## Lawn to the same of earth.


static func _bare(lawn: Mesh) -> Mesh:
	if not _bares.has(lawn):
		var arrays := lawn.surface_get_arrays(0)
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var made: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM0]
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in points.size():
			if roundi(made[i * 2]) == Stuffs.number("grass"):
				made[i * 2] = Stuffs.number("soil")
				var earth := HomeKit.EARTH.lightened(0.10 + 0.05 * sin(points[i].x * 1.7 + sin(points[i].z * 1.3) * 2.0))
				colors[i] = Color(earth.r, earth.g, earth.b, colors[i].a)
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_CUSTOM0] = made
		_bares[lawn] = Better.build(arrays, {})
	return _bares[lawn]


## Squares from a point to the nearest side of the garden that it is in.
static func _inside(tiles: Dictionary, p: Vector2) -> float:
	var tile := Vector2i(p.floor())
	var at := p - Vector2(tile)
	var out := 1.0
	for side: Array in [[Vector2i.LEFT, at.x], [Vector2i.RIGHT, 1.0 - at.x], [Vector2i.UP, at.y], [Vector2i.DOWN, 1.0 - at.y]]:
		if not tiles.has(tile + side[0]):
			out = minf(out, side[1] + 0.05)
	return out


## The green so far. Its edge goes down into the earth, and short blades stand along it and here and there on it.
static func _patch(home: Home, id: String, grass: Callable) -> Mesh:
	var m := MeshKit.new(hash(id) % 100 + 3)
	var tiles := {}
	for tile: Vector2i in Content.tiles_in(id):
		tiles[tile] = true
	var on := func(p: Vector2) -> float:
		var uneven := RAGGED * 0.5 * (sin(p.x * 5.1 + sin(p.y * 3.7) * 1.5) + sin(p.y * 6.3 + p.x * 1.9))
		return minf(grass.call(p), _inside(tiles, p)) + uneven  # It doesn't end in a straight line along the side either.
	for tile: Vector2i in tiles:
		var from := Vector2(tile)
		var far: float = grass.call(from + Vector2(0.5, 0.5))
		if far < -1.0 - RAGGED:
			continue
		m.glow = -1.75
		m.stuff = "grass"
		m.ground = -100.0
		var first := m.indices.size()
		m.surf(FINE, FINE, func(u: float, v: float) -> Vector3:
			var p := from + Vector2(u, v)
			return home.ground._place(id, p, THICK - 2.0 * THICK * clampf(on.call(p) * 2.5, 0.0, 1.0)),
			func(_u: float, _v: float, p: Vector3) -> Color: return m.vary(HomeKit.grass_at(p), 0.015), false, false)
		var kept := m.indices.slice(0, first)
		for i in range(first, m.indices.size(), 3):
			var above := false
			for k in 3:
				var at := m.points[m.indices[i + k]]
				above = above or on.call(Vector2(at.x + 3.3, at.z + 6.0 - Home.FRONT)) > 0.0
			if above:
				kept.append_array(m.indices.slice(i, i + 3))
		m.indices = kept
		m.ground = NAN
		m.glow = 0.0
		m.stuff = ""
		for j in 12:
			var p := from + Vector2(m.rng.randf(), m.rng.randf())
			var deep: float = on.call(p)
			var tip := m.vary(Color("b3ca74"))
			var short := m.rng.randf() < 0.12
			if deep > 0.0 and (deep < 0.3 or short):
				m.tuft(home.ground._place(id, p, -THICK * 0.5), 4, 0.15, HomeKit.DEEP, tip, 0.03)
	return m.mesh()
