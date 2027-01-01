class_name Landmarks
extends RefCounted
## One tall, unmistakable thing at each landing, so the places can be told apart from the crab's back, by day and by night.

const AT := Vector3(-19.0, 0.0, 15.0)  ## Beside each landing, on its own rock at the edge of the water.
const TOP := {"long_sand": 27.0, "river_mouth": 28.0, "grass_shoulder": 25.0, "sounding_caves": 23.0, "washing_cove": 34.0, "bay": 9.0}


const BAY := Vector3(0, 0, -10.0)  ## That of the bay is the bay itself, as it looks from afar.
const DEEP := 36.0  ## How far it has to go down to be out of sight.

static var nodes := {}


static func build(look: Look, parent: Node3D, places: Array) -> void:
	nodes.clear()
	for place: String in places:
		var m := MeshKit.new(hash(place) % 90)
		var grown: Array = Callable(Landmarks, "_" + place).call(m)
		var all := Join.new()
		all.add_parts(Better.parts_of(m.mesh()))
		for each: Array in grown:  # [sculpted model, where]
			var mesh := Sculpt.mesh(each[0])
			if mesh:
				all.add_parts(Growth._simpler(Better.parts_of(mesh), 0.05), each[1])
		var node := look.put_mesh(all.mesh(), parent)
		node.transform = Island.landing(place) * Transform3D(Basis().scaled(Vector3.ONE * (1.28 if place == "washing_cove" else 1.0)), at(place))
		look.set_far(node)
		nodes[place] = node


## 1 is standing there, 0 is down under the sea, where it goes when the crab comes close.
static func raise(place: String, up: float) -> void:
	var node: Node3D = nodes[place]
	node.visible = up > 0.0
	node.position.y = -DEEP * (1.0 - smoothstep(0.0, 1.0, up))


static func point(place: String, up: float) -> Vector3:
	return Island.landing(place) * (at(place) + Vector3(0, up, 0))


static func at(place: String) -> Vector3:
	return BAY if place == Bay.PLACE else AT


## How far out the side of a rock is, as a share of its width, that way round.
static func _bulge(a: float, k: float) -> float:
	return 1.0 + 0.13 * sin(a * 2.0 + k) + 0.08 * sin(a * 3.0 + k * 2.3) + 0.045 * sin(a * 7.0 + k * 4.1)


## Rock in layers, like the cliffs of the island: each a little lighter or darker and further in or out than the next, with
## `cap` on top. `shape` gives the width from 0 (at the water) to 1 (at the top). Shallows and foam lie round the foot.
static func _crag(m: MeshKit, at: Vector3, wide: Vector2, high: float, stone: Color, cap: Color, layers := 6, narrow := 0.72, seed_ := 1.0) -> void:
	var below := 2.0
	m.stuff = "rock"
	for i in layers:
		var y0 := -below + (high + below) * i / layers
		var y1 := -below + (high + below) * (i + 1) / layers
		var last := i == layers - 1
		var out := lerpf(1.0, narrow, float(i) / maxf(layers - 1, 1.0)) * (1.0 + 0.06 * sin(i * 2.7 + seed_ * 3.0))
		var tint := 0.5 + 0.5 * sin(i * 4.3 + seed_)
		var c := stone.lerp(Color("f0dcc0"), 0.28 * tint).darkened(0.20 * (1.0 - tint))
		var ways := [[1.0, y0 - 0.2], [1.02, lerpf(y0, y1, 0.75)], [0.97, y1], [0.60, y1 + (0.35 if last else 0.05)], [0.0, y1 + 0.7]] if last else [[1.0, y0 - 0.2], [1.02, lerpf(y0, y1, 0.75)], [0.95, y1], [0.66, y1 + 0.05]]
		m.surf(22, ways.size() - 1, func(u: float, v: float) -> Vector3:
			var w: Array = ways[roundi(v * (ways.size() - 1))]
			var r: float = w[0] * out * _bulge(u * TAU, seed_ + i * 0.35)
			return at + Vector3(cos(u * TAU) * wide.x * r, w[1], sin(u * TAU) * wide.y * r),
			func(_u: float, v: float, p: Vector3) -> Color:
				if last and v > 0.4:
					return cap
				return c.darkened(0.35 * smoothstep(1.2, 0.0, p.y)), true)
	m.stuff = ""
	_shallows(m, at, wide, seed_)


## One thick slab of rock with worn edges, closed below.
static func _slab(m: MeshKit, at: Vector3, wide: Vector2, high: float, stone: Color, cap: Color, seed_: float) -> void:
	var tint := 0.5 + 0.5 * sin(seed_ * 4.3)
	var c := stone.lerp(Color("f0dcc0"), 0.28 * tint).darkened(0.20 * (1.0 - tint))
	var ways := [[0.0, 0.05], [0.90, 0.0], [1.0, high * 0.22], [1.02, high * 0.78], [0.95, high], [0.6, high + 0.12], [0.0, high + 0.3]]
	m.surf(22, ways.size() - 1, func(u: float, v: float) -> Vector3:
		var w: Array = ways[roundi(v * (ways.size() - 1))]
		var r: float = w[0] * _bulge(u * TAU, seed_)
		return at + Vector3(cos(u * TAU) * wide.x * r, w[1], sin(u * TAU) * wide.y * r),
		func(_u: float, v: float, p: Vector3) -> Color:
			return cap if v > 0.6 and cap != stone else c.darkened(0.35 * smoothstep(1.2, 0.0, p.y)), true)


static func _shallows(m: MeshKit, at: Vector3, wide: Vector2, seed_: float) -> void:
	for ring: Array in [[0.5, 1.15, 0.07, Color("1d7f7c"), 0.09], [0.98, 1.035, 0.13, Color("fdf6e6"), 0.05]]:
		m.surf(44, 1, func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var r: float = lerpf(ring[0], ring[1] + ring[4] * absf(sin(a * 6.5 + seed_)), v) * _bulge(a, seed_ + 0.6)
			return at + Vector3(cos(a) * wide.x * r, ring[2], sin(a) * wide.y * r), ring[3], true, false)


static func _stands(id: String, at: Vector3, size: float, turn := 0.0, lean := 0.0) -> Array:
	return [id, Transform3D(Basis(Vector3.BACK, lean) * Basis(Vector3.UP, turn) * Basis().scaled(Vector3.ONE * size), at)]


static func _long_sand(m: MeshKit) -> Array:
	_crag(m, Vector3.ZERO, Vector2(10.5, 8.0), 1.7, Color("c9a878"), Color("ecd49c"), 3, 0.86, 1.0)
	m.xf = Transform3D(Basis(Vector3.UP, 0.5).scaled(Vector3.ONE * 1.5), Vector3(-6.0, 1.9, 3.6))
	Scenery.boat(m, Vector3.ZERO, 0.6, Color("c8493a"))
	m.xf = Transform3D()
	return [_stands("palm_tall", Vector3(-2.6, 2.0, 0.0), 3.9, 0.4, 0.06), _stands("palm_lean", Vector3(1.6, 2.0, 1.6), 3.6, 2.2), _stands("palm_tall", Vector3(4.2, 1.9, -1.6), 2.7, 4.0, -0.14),
		_stands("shrub_white", Vector3(-5.2, 1.9, -2.2), 2.2), _stands("shrub_white", Vector3(5.8, 1.8, 2.0), 1.7, 2.0)]


static func _river_mouth(m: MeshKit) -> Array:
	_crag(m, Vector3.ZERO, Vector2(9.5, 7.6), 2.6, Color("77756c"), Color("4f8a4a"), 3, 0.84, 2.0)
	var iron := Color("3c4a55")
	m.stuff = "iron"
	m.tube([Vector3(0, 1.5, 0), Vector3(0.3, 10, 0), Vector3(1.0, 19, 0), Vector3(3.4, 23.4, 0), Vector3(6.4, 22.6, 0)], [0.75, 0.5, 0.42, 0.36, 0.3], iron, 8, 20)
	for y: Array in [[2.6, 1.25, 0.9], [4.0, 0.95, 0.75], [18.4, 0.7, 0.6]]:
		m.tube([Vector3(0.05, y[0], 0), Vector3(0.08, y[0] + 0.7, 0)], [y[1], y[2]], iron, 10, 2)
	m.tube([Vector3(1.0, 19.0, 0), Vector3(2.8, 20.0, 0), Vector3(3.6, 22.9, 0)], [0.16, 0.16, 0.16], iron, 6, 8)
	m.tube([Vector3(6.4, 23.6, 0), Vector3(6.4, 21.8, 0)], [0.5, 2.1], iron, 6, 1)
	m.stuff = ""
	m.glow = 1.0
	m.tube([Vector3(6.4, 21.8, 0), Vector3(6.4, 18.9, 0)], [1.7, 1.1], Color("d8c59a"), 6, 1)
	m.glow = 0.0
	m.stuff = "iron"
	m.tube([Vector3(6.4, 19.0, 0), Vector3(6.4, 18.5, 0)], [1.3, 0.5], iron, 6, 1)
	m.stuff = ""
	return [_stands("broadleaf", Vector3(-4.6, 2.8, 0.8), 2.0), _stands("tree_fern", Vector3(4.2, 2.7, -1.8), 2.4, 1.0), _stands("tree_fern", Vector3(2.8, 2.7, 3.0), 1.7, 3.0), _stands("shrub_white", Vector3(-1.6, 2.9, 3.6), 1.8)]


static func _grass_shoulder(m: MeshKit) -> Array:
	var stone := Color("b98a5e")
	_crag(m, Vector3(0, 0, 0), Vector2(9.0, 7.0), 13.0, stone, Color("b9ad58"), 7, 0.70, 3.0)
	_crag(m, Vector3(9.5, 0, 2.0), Vector2(4.2, 3.8), 5.2, stone, Color("b9ad58"), 4, 0.74, 4.4)
	_crag(m, Vector3(-9.6, 0, 1.0), Vector2(2.6, 2.4), 2.8, stone, stone, 3, 0.70, 5.1)
	return [_stands("banksia", Vector3(-0.6, 13.6, 0), 4.0, 0.3, -0.12), _stands("banksia", Vector3(9.4, 5.6, 2.0), 1.7, 1.2), _stands("shrub_white", Vector3(-3.4, 13.4, 1.4), 1.7)]


static func _sounding_caves(m: MeshKit) -> Array:
	# Two legs of stacked slabs that lean in, and long slabs across them, with the sky showing through.
	var stone := Color("c06a3c")
	var grass := Color("b2a24e")
	m.stuff = "rock"
	for side: float in [-1.0, 1.0]:
		var y := -2.0
		for i in 7:
			var thick: float = [2.6, 1.9, 2.4, 1.6, 2.5, 2.0, 2.2][i]
			var wide: float = [4.3, 3.9, 3.7, 3.2, 3.4, 3.1, 4.1][i]
			_slab(m, Vector3(side * [8.9, 8.8, 8.5, 8.3, 7.9, 7.2, 6.2][i], y, 0.25 * sin(i * 2.0 + side)), Vector2(wide, wide * 0.92), thick, stone, stone, i + side * 0.5 + 2.0)
			y += thick - 0.05
	_slab(m, Vector3(0.4, 13.0, 0), Vector2(11.4, 3.7), 2.2, stone, stone, 3.2)
	_slab(m, Vector3(-0.6, 15.1, 0.2), Vector2(9.2, 3.3), 1.5, stone, stone, 5.0)
	_slab(m, Vector3(-1.4, 16.5, 0), Vector2(6.6, 2.8), 1.3, stone, grass, 1.4)
	m.stuff = ""
	_shallows(m, Vector3(-8.6, 0, 0), Vector2(4.6, 4.2), 1.0)
	_shallows(m, Vector3(9.1, 0, 0), Vector2(4.6, 4.2), 2.0)
	_crag(m, Vector3(16.6, 0, 1), Vector2(2.9, 2.7), 9.0, stone, Color("b2a24e"), 6, 0.78, 6.2)
	return [_stands("banksia", Vector3(-2.0, 18.0, 0), 2.1, 1.0), _stands("banksia", Vector3(16.6, 9.6, 1.0), 1.2, 2.0), _stands("shrub_white", Vector3(2.0, 17.8, 0.4), 1.5)]


## Low humps on the water: the shells on their banks.
static func _bay(m: MeshKit) -> Array:
	var out := []
	for i in Bay.BANKS.size():
		var bank: Array = Bay.BANKS[i]
		var middle: Vector3 = bank[0] - BAY + Basis(Vector3.UP, bank[1]) * Vector3(0, 0, -4.5)
		var along := absf(sin(bank[1]))
		_crag(m, middle, Vector2(lerpf(8.8, 16.0, along), lerpf(13.5, 9.6, along)), 0.1, Color("e2b878"), Color("f8d8a4"), 2, 0.9, i + 1.0)
		m.ball(middle, Vector3(lerpf(6.0, 9.5, along), 7.2, lerpf(9.5, 6.0, along)), Color("b58f80"), 14, 8, 0.05)
	return out


static func _washing_cove(m: MeshKit) -> Array:
	_crag(m, Vector3.ZERO, Vector2(10.0, 7.6), 1.7, Color("8f8c84"), Color("6fa04e"), 3, 0.86, 7.0)
	var y := 1.6
	for h: Array in [[0.0, 2.1, 0.1, "f3e3c8", "b8553f"], [-0.9, 1.75, -0.14, "a9c4bd", "4b6470"], [0.7, 1.45, 0.2, "f0c98f", "b8553f"]]:
		m.xf = Transform3D(Basis(Vector3.BACK, h[2] * 0.35).scaled(Vector3.ONE * h[1]), Vector3(h[0], y, 0))
		Scenery.cottage(m, Vector3.ZERO, h[2] * 2.0, Color(h[3]), Color(h[4]), 2.7, 3.0)
		y += 3.55 * h[1]
	m.xf = Transform3D()
	m.stick(Vector3(9.5, 0, 0), Vector3(10.2, 13.5, 0), 0.28, Color("7f624c"))
	m.tube([Vector3(2.6, 14.5, 0), Vector3(6.4, 12.1, 0), Vector3(10.1, 13.2, 0)], [0.09, 0.09, 0.09], Color("e2cfa4"), 4, 8)
	for i in 5:
		var x := 3.6 + i * 1.3
		var top := 13.75 - 0.0 - 1.35 * sin((x - 2.6) / 7.5 * PI)
		m.quad(Vector3(x - 0.5, top, 0), Vector3(x + 0.5, top, 0), Vector3(x + 0.45, top - 1.9, 0.2), Vector3(x - 0.45, top - 1.9, 0.2),
			[Color("fbf6e6"), Color("d9694a"), Color("fbf6e6"), Color("e9b44c"), Color("6fa0a8")][i], Vector3(x, top - 1, -4))
	return [_stands("shrub_white", Vector3(-5.4, 1.9, 2.2), 1.8), _stands("shrub_white", Vector3(6.0, 1.8, -2.0), 1.5, 1.4), _stands("broadleaf", Vector3(-6.2, 1.8, -1.8), 1.3, 2.0)]
