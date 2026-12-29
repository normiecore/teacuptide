extends RefCounted
## The way up behind Washing Cove: a hollow full of long grass and poppies, with two old field walls across it. Each has
## a gap at either side, so the way winds and nobody has far to go round. In the upper wall both have a gate.

const WALLS := [[11, [[0, 1], [11, 12]]], [5, [[3, 4], [12, 13]]]]  ## The row of each, and the columns of its gaps.
const IN := -23.5  ## Row 0 of this place is this far in, in the landing's space.
const TREE := Vector2(-5.5, -11.5)
const STONES := [[-1.6, -20.6, 0, 0.9], [5.7, -9.6, 1, 0.8], [2.6, -14.9, 2, 0.6], [-6.4, -16.6, 0, 1.2], [6.6, -22.4, 1, 1.1]]
const SEATS := {"hill_path": [["post", Vector3(2.75, 4.02, -12.5), 0.2], ["post", Vector3(-2.25, 6.0, -18.5), -0.2]]}


static func dress(shore: Shore, n: Nature) -> void:
	ShoulderModels.learn()
	for w: Array in WALLS:
		_wall(shore, n, w)
	Hill.hang_gate(shore)
	n.put("wind_tree_0", Vector3(TREE.x, 0, TREE.y), 0.2, 1.15, Nature.SINKS)
	_solid(shore, Shore.tile_under(TREE.x, TREE.y), "wind_tree")
	for s: Array in STONES:
		n.put("lichen_stone_%d" % s[2], Vector3(s[0], 0, s[1]), s[0] * 3.0, s[3])
		_solid(shore, Shore.tile_under(s[0], s[1]), "rock")
	await Cover.breath()
	if Shore.bare:
		return
	# Thick at the sides, where nobody walks, and thin beside the way.
	n.scatter(["long_grass_0", "long_grass_1", "long_grass_2"], 84, Rect2(-8.8, -24, 17.6, 15.6), func(p: Vector3) -> bool:
		return is_off_the_way(p, 1.25) and (absf(p.x) > 4.6 or sin(p.x * 0.9 + 0.7) * cos(p.z * 0.8) > 0.05), Vector2(0.8, 1.25), Nature.SMALL, true)
	n.scatter(["turf_0", "turf_1", "turf_2"], 64, Rect2(-7.6, -23.8, 15.2, 15.4), func(p: Vector3) -> bool:
		return is_off_the_way(p, 0.8), Vector2(0.9, 1.35), Nature.SMALL, true)
	await Cover.breath()
	for i in 120:
		var p := Vector3(n.rng.randf_range(-7.6, 7.6), 0, n.rng.randf_range(-23.6, -8.6))
		if not is_off_the_way(p, 0.7) or sin(p.x * 0.8 + 2.0) * cos(p.z * 0.7 + 1.0) < 0.0:
			continue
		p.y = shore.floor_at(p.x, p.z)
		poppy(n.small, p, n.rng)
	for i in 26:
		n.scatter(["wind_daisies"], 1, Rect2(-7.4, -23.6, 14.8, 15.0), func(p: Vector3) -> bool: return is_off_the_way(p, 0.7), Vector2(0.9, 1.3), Nature.SMALL, true)


## Where people walk, as points along the middle of it.
const WAY := [Vector2(-0.3, -7.6), Vector2(1.6, -10.4), Vector2(4.1, -12.5), Vector2(3.0, -14.6), Vector2(-1.4, -16.6), Vector2(-4.0, -18.5), Vector2(-3.0, -20.6), Vector2(-0.4, -23.8)]


static func is_off_the_way(p: Vector3, far: float) -> bool:
	var at := Vector2(p.x, p.z)
	for i in WAY.size() - 1:
		if Geometry2D.get_closest_point_to_segment(at, WAY[i], WAY[i + 1]).distance_to(at) < far:
			return false
	return true


static func poppy(m: MeshKit, p: Vector3, rng: RandomNumberGenerator) -> void:
	var high := rng.randf_range(0.28, 0.46)
	var top := p + Vector3(rng.randf_range(-0.07, 0.07), high, rng.randf_range(-0.05, 0.05))
	m.stick(p, top, 0.008, Color("6f8f45"), 3)
	m.daisy(top, rng.randf_range(0.065, 0.095), [Color("e2503c"), Color("ea6a45"), Color("d8412f"), Color("f3e6cf")][rng.randi() % 4], Color("3a2c2a"), 5)


static func _solid(shore: Shore, tile: Vector2i, what: String) -> void:
	shore.block(tile)
	shore.kinds[tile] = what


## Loose stones, two courses and a cap, with a taller one at each side of the gap.
static func _wall(shore: Shore, n: Nature, about: Array) -> void:
	var z: float = IN + about[0]
	var from := -8.0
	var pieces := []
	var ends := []
	for gap: Array in about[1]:
		if gap[0] > 0:
			pieces.append([from, gap[0] - 8.0])
			ends += [gap[0] - 8.12, gap[1] - 6.88]
		from = gap[1] - 7.0
	pieces.append([from, 8.0])
	for side: Array in pieces:
		var x: float = side[0] + 0.15
		while x < side[1] - 0.1:
			var wide := n.rng.randf_range(0.24, 0.40)
			for course in 3:
				var p := Vector3(x + wide * 0.5 + 0.13 * (course % 2), 0, z + 0.06 * sin(x * 1.3) + n.rng.randf_range(-0.03, 0.03))
				if p.x > side[1] - 0.08:
					continue
				p.y = shore.floor_at(p.x, z) + 0.13 + 0.22 * course
				if course < 2 or sin(x * 0.9 + z) > -0.75:  # Some of the top has come down.
					stone(n.kit, p, Vector3(wide * 0.62, 0.135, 0.21 - 0.03 * course), n.rng)
			x += wide
	for x: float in ends:
		var p := Vector3(x, shore.floor_at(x, z), z)
		stone(n.kit, p + Vector3(0, 0.40, 0), Vector3(0.19, 0.52, 0.20), n.rng)
	for column in Shore.SIZE:
		if not about[1].any(func(gap: Array) -> bool: return column >= gap[0] and column <= gap[1]):
			_solid(shore, Vector2i(column, about[0]) + shore._origin, "field_wall")


static func stone(m: MeshKit, p: Vector3, r: Vector3, rng: RandomNumberGenerator) -> void:
	m.stuff = "rock"
	m.glow = -1.75
	m.ball(p, r, m.vary([Color("b8ab95"), Color("a3947f"), Color("cabda3"), Color("9c9482")][rng.randi() % 4], 0.05), 7, 5, 0.14)
	m.stuff = ""
	m.glow = 0.0
