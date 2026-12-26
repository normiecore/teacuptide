extends RefCounted
## The rest of Grass Shoulder: the flat top of the headland, with nothing between it and the sea. Somebody kept the wind
## off it once, and cut three terraces into the hill behind. What is left is a low wall of loose stones, the logs of a cart
## track, and room for long rows (core/fields.gd).

const SEATS := {"far_shoulder": [["rock", Vector3(21.2, 1.5, 2.4), 0.4], ["flowers", Vector3(10.6, 1.65, -1.0), 0.0]]}
const TRACK := 16.5  ## The middle of the cart track, from side to side.
const STEPS := [15, 14, 13, 10, 9, 8, 5, 4, 3]  ## The rows of Shore.LAYOUTS.terraces where it goes up.
const CORNER := [[Vector3(8.45, 1.5, -8.05), 1, 3.4], [Vector3(9.7, 1.6, -7.8), 0, 1.5], [Vector3(8.9, 1.6, -7.0), 2, 0.9]]  ## Where, which stone, how big.
const TREE := Vector3(22.6, 0, -4.4)


static func dress(shore: Shore, nature: Nature) -> void:
	var rng := nature.rng
	_wall(shore, nature)
	_track(shore, nature)
	for c: Array in CORNER:  # The hill over the burrows ends there in a square corner, and rock stands round it.
		nature.put("lichen_stone_%d" % c[1], c[0], c[0].x * 5.0, c[2])
	for column in 2:  # They are round, and reach over the next tile.
		_solid(shore, Vector2i(Shore.SIZE + column, 0), "rock")
	nature.put("wind_tree_0", TREE, 0.1, 1.05, Nature.SINKS)
	_solid(shore, Shore.tile_under(TREE.x, TREE.z), "wind_tree")
	for s: Array in [[21.4, 2.4, 0, 1.2], [22.3, 1.5, 1, 0.7], [12.4, 5.9, 1, 0.9], [18.6, 5.6, 2, 0.7]]:
		nature.put("lichen_stone_%d" % s[2], Vector3(s[0], 0, s[1]), rng.randf() * TAU, s[3])
		_solid(shore, Shore.tile_under(s[0], s[1]), "rock")
	await Cover.breath()
	if Shore.bare:
		return
	# Tall grass down both sides of the terraces and over the top, where the hill begins.
	for i in 60:
		var side := i % 3
		var p := Vector3(8.55 + rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-23.0, -8.6))
		if side == 1:
			p = Vector3(24.3 + rng.randf_range(0.0, 0.8), 0, rng.randf_range(-23.0, -2.0))
		elif side == 2:
			p = Vector3(rng.randf_range(9.0, 24.0), 0, -23.6 + rng.randf_range(-0.2, 0.2))
		p.y = shore.floor_at(p.x, p.z)
		if p.y > 0.5:
			nature.put("long_grass_%d" % (i % 3), p, rng.randf() * TAU, rng.randf_range(0.8, 1.2), Nature.SMALL)
	for i in 90:
		var p := Vector3(rng.randf_range(9.2, 23.8), 0, rng.randf_range(-22.8, -8.9))
		if absf(p.x - TRACK) < 0.8 or not _is_clear(p, 0.95):
			continue
		p.y = shore.floor_at(p.x, p.z)
		nature.put("turf_%d" % (i % 3), p, rng.randf_range(-0.3, 0.3), rng.randf_range(0.8, 1.25), Nature.SMALL)
	for i in 80:
		var p := Vector3(rng.randf_range(8.3, 23.7), 0, rng.randf_range(-6.0, 4.4))
		if Shore.tile_height("grass_shoulder", Shore.tile_under(p.x, p.z)) < 0.2 or not _is_clear(p, 0.95) or sin(p.x * 1.1 + 0.6) * cos(p.z * 0.9 + 0.4) < -0.15:
			continue
		nature.put("turf_%d" % (i % 3), p, rng.randf_range(-0.3, 0.3), rng.randf_range(0.9, 1.35), Nature.SMALL)
	for f: Array in [[10.6, -1.0, 0.9], [21.3, 0.2, 1.0], [14.2, 4.4, 0.8], [23.3, -11.6, 0.9]]:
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


## Loose stones along the edge of the first terrace, one course and a half, open where the track goes up.
static func _wall(shore: Shore, nature: Nature) -> void:
	var m := nature.kit
	var rng := nature.rng
	m.stuff = "rock"
	m.glow = -1.75  # Dry, as the rest of the headland.
	var x := 9.3
	while x < 23.7:
		var wide := rng.randf_range(0.20, 0.36)
		x += wide
		if absf(x - TRACK) < 1.1:
			x = TRACK + 1.2
			continue
		var high := rng.randf_range(0.14, 0.22)
		var p := Vector3(x, 0, -8.72 + 0.05 * sin(x * 0.9) + rng.randf_range(-0.03, 0.03))
		p.y = shore.floor_at(p.x, p.z) + high * 0.6
		_stone(m, p, Vector3(wide, high, rng.randf_range(0.17, 0.22)))
		if rng.randf() < 0.6:
			_stone(m, p + Vector3(rng.randf_range(-0.15, 0.2), high * 0.9 + 0.08, 0.0), Vector3(rng.randf_range(0.17, 0.28), rng.randf_range(0.08, 0.12), 0.16))
		x += wide * 0.85
	m.stuff = ""
	m.glow = 0.0
	for column in range(Shore.SIZE + 1, Shore.SIZE * 2):
		if column != Shore.tile_under(TRACK, 0.0).x:
			_solid(shore, Vector2i(column, -1), "stone_wall")


## A split log holds each step of the cart track.
static func _track(shore: Shore, nature: Nature) -> void:
	var m := nature.kit
	m.stuff = "wood"
	for row: int in STEPS:
		var z := row - 23.0 + 0.10
		var y := shore.floor_at(TRACK, z - 0.35)
		m.stick(Vector3(TRACK - 0.45, y - 0.02, z), Vector3(TRACK + 0.45, y - 0.02, z), 0.07, m.vary(Color("9a7d60"), 0.05), 7)
	m.stuff = ""


static func _stone(m: MeshKit, p: Vector3, r: Vector3) -> void:
	m.ball(p, r, m.vary([Color("b39c82"), Color("a58a72"), Color("c0aa8c")][m.rng.randi() % 3], 0.05), 8, 6, 0.16)
