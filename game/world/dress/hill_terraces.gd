extends RefCounted
## Five narrow fields cut into the hill, a stone wall between each and the next, and a stair at the far end of every one.
## Somebody planted fruit here a long time ago. The trees have carried on without them.

const Path := preload("res://world/dress/hill_path.gd")
const Pool := preload("res://look/models/pool_models.gd")
const IN := -39.5
## Column, row, size: old quinces, on the lip of each field, so that their crowns hang over the lower one and not over a path.
const TREES := [[2, 12, 1.0], [13, 12, 0.9], [8, 12, 0.95], [5, 9, 1.05], [11, 9, 0.95], [2, 6, 1.0], [8, 6, 1.05], [14, 6, 0.9], [5, 3, 1.0], [11, 3, 1.1], [1, 0, 0.95], [13, 0, 1.0]]
const LADDER := 6  ## The tree somebody left a ladder in.


static func dress(shore: Shore, n: Nature) -> void:
	ShoulderModels.learn()
	for i in TREES.size():
		var t: Array = TREES[i]
		var tile := Vector2i(t[0], t[1]) + shore._origin
		var p := shore.at(tile)
		_quince(n, p, t[2], i)
		shore.bearing(p, p + Vector3(0, 2.15 * t[2], 0), [])
		shore.block(tile)
		shore.kinds[tile] = "old_quince"
		shore.shade(Transform3D(Basis.IDENTITY, p), Vector2(0.9, 0.8), 0.6)
		if i % 4 == 3:
			await Cover.breath()
	for row: int in [12, 9, 6, 3]:
		_edge(shore, n, row)
	await Cover.breath()
	if Shore.bare:
		return
	n.scatter(["turf_0", "turf_1", "turf_2"], 100, Rect2(-7.8, -39.8, 15.6, 15.6), func(p: Vector3) -> bool: return _is_grown(p), Vector2(0.9, 1.4), Nature.SMALL, true)
	n.scatter(["long_grass_0", "long_grass_1"], 46, Rect2(-8.6, -39.8, 17.2, 15.6), func(p: Vector3) -> bool: return absf(p.x) > 6.4, Vector2(0.7, 1.0), Nature.SMALL, true)
	n.scatter(["thrift_0", "wind_daisies", "thrift_1"], 40, Rect2(-7.6, -39.6, 15.2, 15.2), func(p: Vector3) -> bool: return _is_grown(p) and sin(p.x * 1.2) > 0.0, Vector2(0.8, 1.2), Nature.SMALL, true)
	for t: Array in TREES:  # What has dropped.
		var foot := shore.at(Vector2i(t[0], t[1]) + shore._origin)
		for i in 4:
			var a := n.rng.randf() * TAU
			var p := foot + Vector3(cos(a), 0, sin(a)) * n.rng.randf_range(0.55, 1.0)
			p.y = shore.floor_at(p.x, p.z)
			if absf(p.y - foot.y) < 0.2:
				n.small.ball(p + Vector3(0, 0.05, 0), Vector3(0.062, 0.058, 0.062), Color("e6bf3f"), 7, 5)


## Not where feet go: along the middle of each field.
static func _is_grown(p: Vector3) -> bool:
	return fposmod(p.z + 0.5, 3.0) < 0.9 or sin(p.x * 0.9 + p.z) > 0.55


static func _quince(n: Nature, p: Vector3, s: float, which: int) -> void:
	var m := n.tall
	var rng := n.rng
	var bark := Color("7a6452")
	var lean := Vector3(rng.randf_range(-0.16, 0.16), 0, rng.randf_range(-0.10, 0.10))
	var fork := p + (Vector3(0, 1.62, 0) + lean) * s
	m.stuff = "wood"
	m.tube([p - Vector3(0, 0.1, 0), p + (Vector3(0, 0.85, 0) + lean * 0.3) * s, fork], [0.17 * s, 0.12 * s, 0.11 * s], bark, 7, 5)
	var tips := []
	for i in 4:
		var a := i * TAU / 4.0 + which * 0.9
		var tip := fork + Vector3(cos(a) * 0.72, 0.62 + 0.14 * sin(i * 2.0), sin(a) * 0.66) * s
		m.tube([fork, fork.lerp(tip, 0.5) + Vector3(0, 0.05, 0), tip], [0.085 * s, 0.06 * s, 0.04 * s], bark, 6, 4)
		tips.append(tip)
	m.stuff = ""
	var leaf: Color = [Color("6d9a4c"), Color("7ba552"), Color("5f8d49")][which % 3]
	for i in 4:
		Pool.crown(m, tips[i] + Vector3(0, 0.12, 0) * s, Vector3(0.62, 0.42, 0.58) * s, 6, leaf.lightened(0.04 * (i % 2)), 0.45)
	Pool.crown(m, fork + Vector3(0, 1.0, 0) * s, Vector3(0.66, 0.42, 0.62) * s, 6, leaf.lightened(0.09), 0.6)
	for i in 9:
		var a := i * 2.4 + which
		var q := fork + Vector3(cos(a) * (0.62 + 0.5 * fposmod(i * 0.37, 1.0)), 0.34 + 0.16 * fposmod(i * 0.61, 1.0), sin(a) * (0.62 + 0.45 * fposmod(i * 0.37, 1.0))) * s  # Under the leaves, where it can be seen whether there is any.
		m.ball(q, Vector3(0.105, 0.115, 0.105) * s, [Color("f0cc4a"), Color("e6bf3f"), Color("dccb58")][i % 3], 8, 6)
		n.hangs(q, 0.13 * s, 1.03)
	if which == LADDER:
		var foot := p + Vector3(0.75, 0.0, 0.42)
		var top := fork + Vector3(0.30, 0.45, 0.12)
		m.stuff = "wood"
		var side := Vector3(-0.18, 0, 0.26).normalized() * 0.17
		for w: float in [-1.0, 1.0]:
			m.stick(foot + side * w, top + side * w * 0.7, 0.026, Color("b08a5c"), 5)
		for i in 5:
			var at := foot.lerp(top, 0.14 + 0.17 * i)
			m.stick(at - side, at + side, 0.02, Color("c39a68"), 5)
		m.stuff = ""
	n.stands(p)


## A row of flat stones along the lip of each field, where the wall under it ends.
static func _edge(shore: Shore, n: Nature, row: int) -> void:
	var z := IN + row + 0.36
	var x := -7.8
	while x < 7.8:
		var wide := n.rng.randf_range(0.30, 0.52)
		var here := shore.floor_at(x + wide * 0.5, z - 0.3)
		if here - shore.floor_at(x + wide * 0.5, z + 0.75) > 0.7 and n.rng.randf() < 0.9:
			Path.stone(n.kit, Vector3(x + wide * 0.5, here + 0.03, z), Vector3(wide * 0.52, 0.085, 0.17), n.rng)
		x += wide
