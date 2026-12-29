class_name RiverSide
extends RefCounted
## What stands in the river and along it (world/river.gd): stones, tufts and flowers on the banks, and the landing with the
## kayaks. Only somebody on the way up or down comes near enough to see any of it, so it is made then and goes again after.

const GREY := Color("85897f")
const WET := Color("4d5650")
const MOSS := Color("5f7a3c")
const PLANK := Color("b98a5c")
const PART := 24.0  ## Metres of river in one mesh, so that what is behind or far ahead isn't drawn.


## Where lanterns stand: how far down the river, and on which side.
const LIT := [[8.0, 1.0], [20.5, -1.0], [34.0, 1.0], [47.0, 1.0], [60.0, -1.0], [74.0, 1.0], [97.5, -1.0], [111.0, 1.0], [124.0, -1.0]]
static var _lit: Array[Vector3] = []


## The light in each of them.
static func lanterns() -> Array[Vector3]:
	if _lit.is_empty():
		for l: Array in LIT:
			var foot := _foot(l)
			_lit.append(foot + Vector3(0, 1.75, 0) - River.across(l[0]) * float(l[1]) * 0.42)
	return _lit


static func _foot(l: Array) -> Vector3:
	var p := River.at(l[0]) + River.across(l[0]) * float(l[1]) * (River.wide(l[0]) + 0.55)
	p.y = _ground(p)
	return p


## All of it, in River Mouth's space. Each child has its `reach` as meta: from and to, in metres down the river.
static func build(look: Look) -> Node3D:
	var root := Node3D.new()
	root.name = "river_side"
	root.transform = Island.landing(River.PLACE)
	var from := 0.0
	while from < River.long():
		var to := minf(from + PART, River.long())
		var m := MeshKit.new(70 + int(from))
		_stones(m, from, to)
		_banks(m, from, to)
		for i in LIT.size():
			if LIT[i][0] >= from and LIT[i][0] < to:
				_lantern(m, _foot(LIT[i]), lanterns()[i])
		_node(m, look, root, Vector2(from, to))
		from = to
	var m := MeshKit.new(51)
	_landing(m)
	_node(m, look, root, Vector2(-9.0, 12.0))
	return root


static func _node(m: MeshKit, look: Look, root: Node3D, reach: Vector2) -> void:
	if m.points.is_empty():
		return
	m.keep_shape = true
	var node := look.put(m, root, Vector3.ZERO, false)
	node.set_meta("reach", reach)


static func _stones(m: MeshKit, from: float, to: float) -> void:
	m.stuff = "rock"
	for r: Array in River.STONES:
		if r[0] < from or r[0] >= to:
			continue
		var on := River.at(r[0]) + River.across(r[0]) * float(r[1])
		m.ball(on + Vector3(0, -0.12, 0), Vector3(r[2], r[3] * 0.85, r[2]), func(_u: float, v: float, _p: Vector3) -> Color:
			return GREY.lerp(MOSS, smoothstep(0.34, 0.12, v)).lerp(WET, smoothstep(0.40, 0.50, v)), 13, 9, 0.16)
	m.stuff = ""


## A bent stick with a paper lantern on it. It is lit after dark.
static func _lantern(m: MeshKit, foot: Vector3, light: Vector3) -> void:
	m.stuff = "wood"
	m.tube([foot - Vector3(0, 0.4, 0), foot + Vector3(0, 1.3, 0), foot.lerp(light, 0.4) + Vector3(0, 1.28, 0), light + Vector3(0, 0.26, 0)], [0.05, 0.042, 0.035, 0.022], Color("7a5a40"), 6, 9)
	m.stuff = "smooth"
	for side: float in [-1.0, 1.0]:
		m.tube([light + Vector3(0, side * 0.17, 0), light + Vector3(0, side * 0.20, 0)], [0.10, 0.09], Color("8f3f34"), 9, 1)
	m.glow = 1.0
	m.ball(light, Vector3(0.17, 0.18, 0.17), Color("f3d79a"), 11, 8)
	m.glow = 0.0
	m.stuff = ""


static func _ground(p: Vector3) -> float:
	var on := Island.landing(River.PLACE) * p
	return Island.ground(on.x, on.z)


static func _banks(m: MeshKit, from: float, to: float) -> void:
	var s := maxf(from, 3.0)
	while s < minf(to, River.long() - 5.0):
		for side: float in [-1.0, 1.0]:
			var out := River.wide(s) + m.rng.randf_range(0.25, 0.8)
			var p := River.at(s) + River.across(s) * side * out
			if Vector2(p.x - River.landing.x, p.z - River.landing.z).length() < 4.4:
				continue
			p.y = _ground(p)
			match m.rng.randi() % 5:
				0:
					var big := m.rng.randf_range(0.28, 0.75)
					m.stuff = "rock"
					m.ball(p + Vector3(0, big * 0.15, 0), Vector3(big, big * 0.75, big * 1.1), GREY.lerp(MOSS, m.rng.randf_range(0.0, 0.7)), 10, 7, 0.18)
					m.stuff = ""
				1, 2:
					m.tuft(p, 7, m.rng.randf_range(0.45, 0.9), Color("3f7d3a"), Color("a5c45a"), 0.07, 0.6)
				3:
					m.tuft(p, 6, m.rng.randf_range(0.35, 0.6), Color("4c8a3f"), Color("b7cf62"), 0.07, 0.5)
					m.daisy(p + Vector3(0.15, 0.5, 0.1), 0.13, [Color("f6efe0"), Color("e86f8f"), Color("f4c84e")][m.rng.randi() % 3], Color("f0b93f"), 7)
		s += m.rng.randf_range(1.0, 1.7)


## Planks from the level ground out to the water, a rack with two more kayaks, and a pole with a lamp.
static func _landing(m: MeshKit) -> void:
	var c := River.landing
	var to_water := _to_water()
	var along := Vector3(-to_water.z, 0, to_water.x)
	var turn := Vector3(0, atan2(to_water.x, to_water.z), 0)
	m.stuff = "wood"
	for k in 11:
		m.box(c + to_water * (0.2 + k * 0.41) + Vector3(0, 0.03, 0), Vector3(2.9, 0.09, 0.38), m.vary(PLANK, 0.06), turn)
	for k: float in [0.3, 4.2]:
		for side: float in [-1.3, 1.3]:
			var foot := c + to_water * k + along * side
			m.stick(foot - Vector3(0, 1.3, 0), foot + Vector3(0, 0.55 if k < 1.0 else 0.35, 0), 0.075, Color("7a5a40"), 8)
	for side: float in [-1.0, 1.0]:
		m.stick(rack() + along * side * 0.95 - Vector3(0, 0.3, 0), rack() + along * side * 0.95 + Vector3(0, 1.35, 0), 0.06, Color("8a6547"), 7)
	m.stuff = ""


static func rack() -> Vector3:
	return River.landing - _to_water() * 1.7


## Level, from the middle of the landing to the still pool.
static func _to_water() -> Vector3:
	var d := River.at(1.0) - River.landing
	return Vector3(d.x, 0, d.z).normalized()
