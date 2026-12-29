extends RefCounted
## The town on the hill: a square with a basin in it, and two lanes above, each looking out over the roofs of the one
## below. Most of it is shut up.

const Kit := preload("res://look/models/cove_models.gd")
const Path := preload("res://world/dress/hill_path.gd")
const Middles := preload("res://look/models/middle_models.gd")
const IN := -55.5
## Column, row, turn, wall, roof, trim. Each stands on three tiles by three.
const HOUSES := [
	[2, 13, 0.42, "f2e6cf", "b9603f", "33687c"], [13, 13, -0.42, "9cc3c0", "a2452f", "cf962f"],
	[2, 7, 0.10, "e8b98f", "55707c", "a83f30"], [5, 7, -0.06, "f0d27a", "a5512f", "33687c"], [12, 7, -0.10, "d98f7c", "7d5a50", "f2e6cf"],
	[2, 3, 0.24, "b9cfa0", "a2452f", "a83f30"], [6, 2, 0.05, "e9d9c0", "4d7f86", "cf962f"], [11, 2, -0.05, "8fb0b4", "b9603f", "a83f30"], [14, 3, -0.36, "f2e6cf", "9a7a3c", "33687c"]]
const BASIN := Vector2i(7, 13)


static func dress(shore: Shore, n: Nature) -> void:
	ShoulderModels.learn()
	var fine := Nature.new(shore, 5)  # Boards, tiles and flowers, whose shadows are thrown by what is inside.
	fine.tall.keep_shape = true
	for i in HOUSES.size():
		var h: Array = HOUSES[i]
		var tile := Vector2i(h[0], h[1]) + shore._origin
		var at := shore.at(tile)
		Kit.inside(n.tall, at, h[2], Color(h[3]), Color(h[4]))
		n.stands(at)
		Kit.hut(fine.tall, at, h[2], Color(h[3]), Color(h[4]), Color(h[5]), 0.0)
		var b := Basis(Vector3.UP, h[2])
		if i % 2 == 0:
			var q := at + b * Vector3(0.96, 0, 1.28)
			q.y = shore.floor_at(q.x, q.z)
			Kit.pot(fine.tall, q, 1.0, [Kit.CLAY, Kit.SEA, Kit.MUSTARD][i % 3], Kit.RED if i % 4 == 0 else Kit.PINK)
		fine.stands(at)
		shore.shade(Transform3D(b, at), Vector2(1.75, 1.5), 0.75)
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				shore.block(tile + Vector2i(dx, dy))
				shore.kinds[tile + Vector2i(dx, dy)] = "town_house"
		await Cover.breath()
	shore.block(Vector2i(0, 2) + shore._origin)  # Under the eaves of the house at the end of the lane.
	var node: MeshInstance3D = fine.finish(shore._look)[Nature.SINKS]
	node.set_meta("no_shadow", true)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shore.add_child(node)
	_basin(shore, n)
	shore.block(Vector2i(15, 5) + shore._origin)  # Under the eaves of the last house.
	Hill.hang_lamps(shore, HOUSES)
	Hill.hang_doors(shore, HOUSES)
	await Cover.breath()
	if Shore.bare:
		return
	n.scatter(["turf_0", "turf_1", "wind_daisies", "thrift_0"], 70, Rect2(-7.8, -55.8, 15.6, 15.6), func(p: Vector3) -> bool: return shore.is_blocked(p) or absf(p.x) > 6.9, Vector2(0.7, 1.1), Nature.SMALL, true)


## Water runs into a stone trough in the middle of the square, and over its lip.
static func _basin(shore: Shore, n: Nature) -> void:
	var at := shore.at(BASIN + shore._origin)
	var m := n.kit
	for i in 12:
		var a := i * TAU / 12.0
		Path.stone(m, at + Vector3(cos(a) * 0.52, 0.20, sin(a) * 0.52), Vector3(0.17, 0.24, 0.17), n.rng)
	m.stuff = "rock"
	m.tube([at, at + Vector3(0, 0.6, 0), at + Vector3(0, 1.05, 0)], [0.16, 0.12, 0.13], Color("c2b8a4"), 8, 6)
	m.ball(at + Vector3(0, 1.16, 0), 0.17, Color("cabfa9"), 9, 6)
	m.stuff = ""
	m.ball(at + Vector3(0, 0.26, 0), Vector3(0.46, 0.08, 0.46), Color("6fb3b8"), 12, 4)
	shore.block(BASIN + shore._origin)
	shore.kinds[BASIN + shore._origin] = "town_basin"
	shore.shade(Transform3D(Basis.IDENTITY, at), Vector2(0.85, 0.85), 0.6)
