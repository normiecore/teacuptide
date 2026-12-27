extends RefCounted
## The rest of Grass Shoulder: the flat top of the headland, with nothing between it and the sea. Somebody kept the wind
## off it once. What is left is a low wall of loose stones along the back, and room for long rows (core/fields.gd).

const SEATS := {"far_shoulder": [["rock", Vector3(21.2, 1.5, 2.4), 0.4], ["flowers", Vector3(10.6, 1.65, -1.0), 0.0]]}
const TREE := Vector3(22.6, 0, -4.4)


static func dress(shore: Shore, nature: Nature) -> void:
	var rng := nature.rng
	_wall(shore, nature)
	_corner(shore, nature)
	nature.put("wind_tree_0", TREE, 0.1, 1.05, Nature.SINKS)
	_solid(shore, Shore.tile_under(TREE.x, TREE.z), "wind_tree")
	for s: Array in [[21.4, 2.4, 0, 1.2], [22.3, 1.5, 1, 0.7], [12.4, 5.9, 1, 0.9], [18.6, 5.6, 2, 0.7]]:
		nature.put("lichen_stone_%d" % s[2], Vector3(s[0], 0, s[1]), rng.randf() * TAU, s[3])
		_solid(shore, Shore.tile_under(s[0], s[1]), "rock")
	await Cover.breath()
	if Shore.bare:
		return
	# Tall grass behind the wall and out along the edges, thin enough to see the sea through.
	nature.scatter(["long_grass_0", "long_grass_1", "long_grass_2"], 34, Rect2(8.5, -13, 20, 19), func(p: Vector3) -> bool:
		if p.y < 0.5 or p.z > -6.4 and p.x < 21.0 or not _is_clear(p, 1.2):
			return false
		return sin(p.x * 0.75 + 1.0) * cos(p.z * 0.85) + 0.5 * sin(p.x * 0.31 - p.z * 0.4) > 0.0, Vector2(0.8, 1.25), Nature.SMALL, true)
	for i in 80:
		var p := Vector3(rng.randf_range(8.3, 23.7), 0, rng.randf_range(-6.0, 4.4))
		if Shore.tile_height("grass_shoulder", Shore.tile_under(p.x, p.z)) < 0.2 or not _is_clear(p, 0.95) or sin(p.x * 1.1 + 0.6) * cos(p.z * 0.9 + 0.4) < -0.15:
			continue
		nature.put("turf_%d" % (i % 3), p, rng.randf_range(-0.3, 0.3), rng.randf_range(0.9, 1.35), Nature.SMALL)
	for f: Array in [[10.6, -1.0, 0.9], [21.3, 0.2, 1.0], [14.2, 4.4, 0.8]]:
		for i in 5:
			var a: float = i * 2.4 + f[0]
			var p := Vector3(f[0] + cos(a) * 0.34 * sqrt(i), 0, f[1] + sin(a) * 0.34 * sqrt(i))
			if _is_clear(p, 0.75):
				nature.put(["thrift_0", "thrift_1", "wind_daisies", "thrift_0", "wind_daisies"][i], p, rng.randf() * TAU, rng.randf_range(0.85, 1.2) * f[2], Nature.SMALL)


static func _is_clear(p: Vector3, off: float) -> bool:
	return not Fields.is_near("grass_shoulder", Vector2(p.x, p.z) + Vector2(7.5, 7.5), off)


static func _solid(shore: Shore, tile: Vector2i, what: String) -> void:
	shore.block(tile)
	shore.kinds[tile] = what


## Loose stones, one course and a half, fallen down in two places.
static func _wall(shore: Shore, nature: Nature) -> void:
	var m := nature.kit
	var rng := nature.rng
	m.stuff = "rock"
	m.glow = -1.75  # Dry, as the rest of the headland.
	var x := 9.3
	while x < 21.2:
		var wide := rng.randf_range(0.20, 0.38)
		x += wide
		if x > 12.4 and x < 13.3 or x > 17.2 and x < 17.9:  # Where it has come down.
			x += 0.5
			continue
		var high := rng.randf_range(0.15, 0.25)
		var p := Vector3(x, 0, -6.45 + 0.10 * sin(x * 0.9) + rng.randf_range(-0.05, 0.05))
		p.y = shore.floor_at(p.x, p.z) + high * 0.6
		_stone(m, p, Vector3(wide, high, rng.randf_range(0.22, 0.28)))
		if rng.randf() < 0.7:
			_stone(m, p + Vector3(rng.randf_range(-0.15, 0.2), high * 0.9 + 0.09, 0.02), Vector3(rng.randf_range(0.18, 0.30), rng.randf_range(0.08, 0.13), 0.20))
		x += wide * 0.85
	for q: Array in [[12.7, -5.95, 0.24], [13.2, -5.7, 0.17], [17.7, -5.9, 0.22]]:
		_stone(m, Vector3(q[0], shore.floor_at(q[0], q[1]) + 0.08, q[1]), Vector3(q[2], 0.14, q[2] * 0.85))
	m.stuff = ""
	m.glow = 0.0
	for column in range(17, 29):
		_solid(shore, Vector2i(column, 1), "stone_wall")


static func _stone(m: MeshKit, p: Vector3, r: Vector3) -> void:
	m.ball(p, r, m.vary([Color("b39c82"), Color("a58a72"), Color("c0aa8c")][m.rng.randi() % 3], 0.05), 8, 6, 0.16)


## The hill is cut off short where the burrows end. Rock stands there instead.
static func _corner(shore: Shore, nature: Nature) -> void:
	for c: Array in [[8.7, 1.8, -8.8, 1, 3.3], [10.4, 2.2, -9.2, 0, 2.4], [9.0, 2.6, -10.4, 1, 3.6]]:
		nature.put("lichen_stone_%d" % c[3], Vector3(c[0], c[1], c[2]), c[0] * 5.0, c[4])
	for column in range(16, 19):  # They lean out over the ground right in front of them.
		_solid(shore, Vector2i(column, 0), "rock")
