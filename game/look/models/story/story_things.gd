class_name StoryThings
extends RefCounted
## What stands where the player has something to do for the main story, before and after (data/story/jobs_N.json, "shows"; play/story_play.gd
## puts it out). All of a place is one drawing, so each is made of as little as it can be.


const SAND := Color("d8c096")
const SHADE := Color("bfa47a")
const SILVER := Color("c3b49a")
const WOOD := Color("a98a64")
const ROPE := Color("cdb684")
const STONE := Color("a7a59a")

const HANGS_ON := {"letterbox": [1, 1]}  ## What is fixed to a house ashore, and the tile that house stands on: it gets out of the way with it.


static var _others := []


static func _own() -> Array:
	if _others.is_empty():
		for which: int in Story.LAST + 1:
			if ResourceLoader.exists("res://look/models/story/things_%d.gd" % which):
				_others.append(load("res://look/models/story/things_%d.gd" % which))
		for which: int in range(1, Story.BESIDES + 1):
			if ResourceLoader.exists("res://look/models/story/things_beside_%d.gd" % which):
				_others.append(load("res://look/models/story/things_beside_%d.gd" % which))
	return _others


## `ground` tells how much higher the ground is so far from the middle of it: (x, z) in metres.
static func draw(m: MeshKit, what: String, at: Transform3D, ground := func(_x: float, _z: float) -> float: return 0.0) -> void:
	m.xf = at
	match what:
		"grass_bed": _grass_bed(m)
		"sand_heap": _heap(m, 0.62, 0.62, ground)
		"sand_slid": _heap(m, 1.25, 0.42, ground)
		"sand_drift": _heap(m, 1.75, 0.66, ground)
		"stakes": _stakes(m, ground)
		"boards": _boards(m, ground)
		"pebbles": _pebbles(m, false, ground)
		"pebbles_whole": _pebbles(m, true, ground)
		"sand_slip": _slip(m, ground)
		"dune_grass": _dune_grass(m, ground)
		"fire_mark": _fire(m, false)
		"fire": _fire(m, true)
		"table_mark": _table_mark(m)
		"table": _table(m, false)
		"table_laid": _table(m, true)
		"post_mark": _post_mark(m)
		"post": _post(m, 0.0)
		"rope": _rope(m, ground)
		_:  # A part may draw its own: look/models/story/things_N.gd has the same draw(), and returns whether it knew what that is.
			for part: Script in _own():
				if part.draw(m, what, at, ground):
					break
	m.xf = Transform3D.IDENTITY


## A round nest of long grass, as wide as somebody small lying curled up.
static func _grass_bed(m: MeshKit) -> void:
	m.ball(Vector3(0, 0.02, 0), Vector3(0.34, 0.035, 0.31), Color("b9b06a"), 16, 4)
	for i in 34:
		var a := i * 2.399963
		var r := 0.24 + 0.05 * sin(i * 3.1)
		var from := Vector3(cos(a) * r, 0.02, sin(a) * r)
		var to := Vector3(cos(a + 0.9) * (r + 0.05), 0.07 + 0.03 * sin(i * 1.7), sin(a + 0.9) * (r + 0.05))
		m.blade(from, to, 0.035, Color("8f9a4e"), Color("d6cb83"), 0.5)


## Sand that has run together: steep on one side, with its edge lying on the ground all round.
static func _heap(m: MeshKit, wide: float, tall: float, ground: Callable) -> void:
	m.surf(18, 7, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r := 1.0 - v
		var x := cos(a) * r * wide * (1.0 + 0.08 * sin(a * 3.0))
		var z := sin(a) * r * 0.62
		return Vector3(x + 0.1 * v, ground.call(x, z) - 0.03 + tall * (1.0 - r * r) * (1.0 + 0.06 * sin(a * 4.0 + v * 5.0)), z), SAND, true)


## Where a side needs something: two sticks stuck in the sand, and the sand lying against them.
static func _stakes(m: MeshKit, ground: Callable) -> void:
	_heap(m, 0.45, 0.34, ground)
	for z: float in [-0.28, 0.3]:
		m.stick(Vector3(0.1, -0.1, z), Vector3(0.13, 0.62, z + 0.04), 0.022, SILVER, 6)


## Two posts and three boards on edge, and the sand leaning on the back of them.
static func _boards(m: MeshKit, ground: Callable) -> void:
	_heap(m, 0.45, 0.5, ground)
	for z: float in [-0.4, 0.4]:
		m.stick(Vector3(0, -0.15, z), Vector3(0, 0.92, z), 0.05, SILVER, 8)
		m.ball(Vector3(0, 0.92, z), Vector3(0.05, 0.02, 0.05), SILVER.lightened(0.15), 8, 4)
	for i in 3:
		HomeKit.plank(m, Vector3(0.05, 0.14 + i * 0.24, -0.5), Vector3(0.05, 0.15 + i * 0.24, 0.5), 0.05, 0.20, m.vary(WOOD, 0.08))


## One large, one small, a space, and the smallest.
static func _pebbles(m: MeshKit, whole: bool, ground: Callable) -> void:
	for each: Array in [[-0.34, 0.115, "b8aa98"], [-0.10, 0.075, "8f979a"], [0.12, 0.085, "c99a7c"], [0.31, 0.050, "d9d2c2"]]:
		if each[1] == 0.085 and not whole:
			m.ball(Vector3(each[0], ground.call(each[0], 0.0) + 0.006, 0), Vector3(0.085, 0.006, 0.075), SHADE, 12, 3)  # Where one lay.
			continue
		m.ball(Vector3(each[0], ground.call(each[0], 0.0) + each[1] * 0.45, 0), Vector3(each[1], each[1] * 0.62, each[1] * 0.85), Color(each[2]), 12, 7)


## Sand on its way down: a darker hollow with little tongues under it.
static func _slip(m: MeshKit, ground: Callable) -> void:
	for i in 3:
		var x := (i - 1) * 0.24
		var long := 0.42 + 0.12 * sin(i * 2.4)
		m.surf(6, 7, func(u: float, v: float) -> Vector3:
			var px := x + (u - 0.5) * 0.24 * (0.45 + 0.55 * sin(v * PI))
			var pz := (v - 0.45) * 2.0 * long
			return Vector3(px, ground.call(px, pz) + 0.012 + 0.03 * sin(u * PI) * sin(v * PI), pz), SHADE if i != 1 else SHADE.darkened(0.08))


static func _dune_grass(m: MeshKit, ground: Callable) -> void:
	for i in 4:
		var x := 0.26 * cos(i * 1.9 + 0.4)
		var z := 0.24 * sin(i * 1.9 + 0.4)
		m.tuft(Vector3(x, ground.call(x, z) - 0.01, z), 7, 0.5 + 0.08 * (i % 2), Color("8f9a4e"), Color("d6cb83"), 0.035, 0.45)


static func _fire(m: MeshKit, burns: bool) -> void:
	for i in (9 if burns else 5):
		var a := i * TAU / 9.0 * (1.0 if burns else 1.7)
		m.ball(Vector3(cos(a) * 0.34, 0.05, sin(a) * 0.34), Vector3(0.10, 0.075, 0.085), m.vary(STONE, 0.08), 9, 6)
	m.ball(Vector3(0, 0.0, 0), Vector3(0.27, 0.025, 0.27), Color("6b5a4a") if burns else SHADE, 14, 3)
	if burns:
		for i in 4:
			var a := i * TAU / 4.0 + 0.4
			m.stick(Vector3(cos(a) * 0.22, 0.04, sin(a) * 0.22), Vector3(-cos(a) * 0.05, 0.22, -sin(a) * 0.05), 0.035, WOOD.darkened(0.25), 7)
		HomeKit.flame(m, Vector3(0, 0.06, 0), 0.42)


## The corner of an old table still shows over the sand.
static func _table_mark(m: MeshKit) -> void:
	_heap(m, 0.55, 0.24, func(_x: float, _z: float) -> float: return 0.0)
	HomeKit.plank(m, Vector3(-0.3, 0.10, 0.1), Vector3(0.34, 0.36, 0.0), 0.16, 0.045, SILVER)
	m.stick(Vector3(0.30, 0.0, 0.2), Vector3(0.34, 0.5, 0.18), 0.035, SILVER, 7)


static func _table(m: MeshKit, laid: bool) -> void:
	for x: float in [-0.26, 0.26]:
		for z: float in [-0.5, 0.5]:
			m.stick(Vector3(x * 1.05, 0, z), Vector3(x, 0.44, z), 0.04, WOOD.darkened(0.12), 7)
	HomeKit.boards(m, Vector3(0, 0.47, 0), Vector2(0.72, 1.3), 4, 0.05, WOOD)
	for x: float in [-0.66, 0.66]:  # A log on each side to sit on.
		m.tube([Vector3(x, 0.13, -0.55), Vector3(x, 0.13, 0.55)], [0.13, 0.13], WOOD.darkened(0.2), 10, 2)
		for z: float in [-0.55, 0.55]:
			m.ball(Vector3(x, 0.13, z), Vector3(0.13, 0.13, 0.012), WOOD.lightened(0.18), 10, 5)
	if laid:
		for i in 4:
			var at := Vector3(-0.2 if i % 2 else 0.2, 0.5, -0.45 + i * 0.28)
			HomeKit.turned(m, at, [[0.0, 0.05], [0.03, 0.09], [0.07, 0.11], [0.06, 0.10], [0.025, 0.06], [0.025, 0.0]], Color("7fa9b0") if i % 2 else Color("e7d6b4"), 12)
		m.ball(Vector3(0.0, 0.52, 0.5), Vector3(0.05, 0.03, 0.04), Color("e0a24a"), 8, 5)  # The last piece.


static func _post_mark(m: MeshKit) -> void:
	m.ball(Vector3(0, 0.01, 0), Vector3(0.13, 0.015, 0.13), SHADE, 12, 3)
	m.stick(Vector3(0, -0.05, 0), Vector3(0.03, 0.3, 0.0), 0.018, SILVER, 6)


static func _post(m: MeshKit, high: float, at := Vector3.ZERO) -> void:
	m.stick(at + Vector3(0, -0.2 + high, 0), at + Vector3(0, 0.78 + high, 0), 0.055, SILVER, 9)
	m.ball(at + Vector3(0, 0.78 + high, 0), Vector3(0.055, 0.025, 0.055), SILVER.lightened(0.15), 9, 4)


## Three posts up a hill, two metres from one to the next, and a rope from one to the other, for small paws and large hands.
static func _rope(m: MeshKit, ground: Callable) -> void:
	var tops := []
	for z: float in [-2.0, 0.0, 2.0]:
		_post(m, ground.call(0.0, z), Vector3(0, 0, z))
		tops.append(Vector3(0, ground.call(0.0, z) + 0.66, z))
		HomeKit.binding(m, tops[-1], 0.06, 0.07, 3, ROPE)
	for i in 2:
		var from: Vector3 = tops[i]
		var to: Vector3 = tops[i + 1]
		var path := range(7).map(func(k: int) -> Vector3: return from.lerp(to, k / 6.0) - Vector3(0, 0.14 * sin(k / 6.0 * PI), 0))
		m.tube(path, path.map(func(_p: Vector3) -> float: return 0.022), ROPE, 6, 12)
