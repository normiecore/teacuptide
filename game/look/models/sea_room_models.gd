class_name SeaRoomModels
extends RefCounted
## The hollow in the big crab's shell that is full of sea, and the old barnacle outside that is its way in. In the room's
## own space y is up from the dry floor and +z is towards the view. The water stands up by itself behind FACE.

const FACE := -0.6  ## Where the water begins.
const MIDDLE := Vector3(0, 3.62, FACE)  ## Of the opening.
const HALF := Vector2(2.62, 3.55)  ## Half as wide and half as high as the opening.
const DEEP := 6.4  ## How far back the hollow goes.
const BED := 0.42  ## Height of the sand under the water, at the front.
const STONE := Vector3(0.0, 0.0, 1.55)  ## The flat one to sit on.
const SEAT := 0.34
const ROPE := Vector3(-1.42, 0.0, 0.62)
const RIM := 0.40  ## Half as wide as the barnacle's mouth.
const TALL := 0.98  ## And how high its mouth is over where it grows.
const WATER := 0.86
const NACRE := [Color("f6e3d2"), Color("e9cfd2"), Color("cfdedb"), Color("f3ead6")]
const CRUST := [Color("f1e4d0"), Color("dcc0b4"), Color("fff3df")]


# --- Outside ----------------------------------------------------------------------------------------------------------


## The old barnacle, about where it grows. Its foot goes down into the shell, which slopes there.
static func barnacle() -> ArrayMesh:
	return SeaCupModels._keep("sea_barnacle", _barnacle)


static func _barnacle(m: MeshKit) -> void:
	_cone(m, Vector3.ZERO, TALL, RIM, 1.02, 8)
	for each: Array in [[Vector3(0.78, 0.28, 0.42), 0.42, 0.13], [Vector3(0.62, 0.30, -0.62), 0.34, 0.10], [Vector3(-0.55, -0.45, 0.70), 0.36, 0.11]]:
		_cone(m, each[0], each[1], each[2], each[2] * 2.3, 6)
		m.ball(each[0] + Vector3(0, each[1] * 0.80, 0), Vector3(each[2] * 0.86, 0.03, each[2] * 0.86), Color("6b5560"), 10, 5)


## Plates that lean together round an open mouth, and the inside going down.
static func _cone(m: MeshKit, at: Vector3, high: float, mouth: float, foot: float, plates: int) -> void:
	m.surf(plates * 6, 14, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var seam := absf(sin(a * plates * 0.5))
		var out := smoothstep(0.0, 1.0, v / 0.72)  # Up the outside, over the lip and down the inside.
		var r := lerpf(foot, mouth * 1.16, pow(minf(v / 0.72, 1.0), 0.75)) if v < 0.72 else lerpf(mouth * 1.16, mouth * 0.90, minf((v - 0.72) / 0.12, 1.0))
		r *= 1.0 - 0.10 * smoothstep(0.35, 0.0, seam) * (1.0 - 0.6 * out) + 0.02 * sin(a * 3.0 + 1.0)
		var y := lerpf(-0.75 * high, high, pow(minf(v / 0.72, 1.0), 1.1)) + 0.05 * high * sin(a * plates * 0.5) * out
		if v > 0.80:
			y = lerpf(high * 0.98, high * 0.45, (v - 0.80) / 0.20)
		return at + Vector3(cos(a) * r, y, sin(a) * r),
		func(u: float, v: float, p: Vector3) -> Color:
			if v > 0.80:
				return Color("4f8f98").lerp(Color("2d6470"), smoothstep(0.85, 1.0, v))
			var c: Color = CRUST[0].lerp(CRUST[1], 0.5 + 0.5 * sin(p.y * 22.0 + sin(u * TAU * 3.0)))
			c = c.lerp(Color("a5788a"), smoothstep(0.30, 0.05, absf(sin(u * PI * plates))) * smoothstep(0.75, 0.2, v))
			return c.lerp(CRUST[2], smoothstep(0.58, 0.74, v)), true)


# --- Inside -----------------------------------------------------------------------------------------------------------


## The edge of the opening at an angle: a tall egg, not quite even.
static func edge(a: float) -> Vector2:
	var c := cos(a)
	var s := sin(a)
	return Vector2(signf(c) * pow(absf(c), 0.82) * HALF.x, signf(s) * pow(absf(s), 0.90) * HALF.y) * (1.0 + 0.012 * sin(a * 5.0 + 0.7))


## The mouth of the shell: whorls of mother-of-pearl that open towards the view.
static func whorl() -> ArrayMesh:
	return SeaCupModels._keep("sea_whorl", func(m: MeshKit) -> void:
		m.keep_shape = true
		m.surf(72, 30, func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var e := edge(a)
			var out := v * 5.2
			var ridge := 0.10 * absf(sin(v * PI * 7.0 + 0.4 * sin(a))) * smoothstep(0.0, 0.05, v)
			var p := MIDDLE + Vector3(e.x, e.y, 0) + Vector3(cos(a), sin(a), 0) * (out * 0.62 - ridge)
			return p + Vector3(0, 0, pow(v, 0.9) * 8.4 - 0.10 * smoothstep(0.04, 0.0, v)),
			func(u: float, v: float, _p: Vector3) -> Color:
				var band := v * 7.0 + 0.13 * sin(u * TAU) + 0.25 * sin(u * TAU * 2.0)
				var c: Color = NACRE[posmod(floori(band), 4)].lerp(NACRE[posmod(floori(band) + 1, 4)], smoothstep(0.55, 1.0, fposmod(band, 1.0)))
				return c.lerp(Color("d9694a"), 0.55 * smoothstep(0.06, 0.02, absf(fposmod(band, 2.0) - 1.02))), true, false))


## The dry floor, the stone to sit on, small stones and the rope they came down.
static func ground() -> ArrayMesh:
	return SeaCupModels._keep("sea_ground", func(m: MeshKit) -> void:
		m.keep_shape = true
		m.surf(26, 18, func(u: float, v: float) -> Vector3:
			var x := (u - 0.5) * 13.0
			var z := lerpf(FACE - 0.05, 9.0, v)
			return Vector3(x, 0.03 * sin(x * 2.1 + z) * cos(z * 1.7) + 0.07 * smoothstep(0.5, -0.5, z) + 0.22 * smoothstep(1.7, 3.2, absf(x)), z),
			func(_u: float, _v: float, p: Vector3) -> Color: return Color("d8c3a2").lerp(Color("f0dfc0"), 0.5 + 0.5 * sin(p.x * 3.0 + 2.0 * sin(p.z * 2.0))), false, false)
		m.ball(STONE + Vector3(0, 0.10, 0), Vector3(0.62, 0.245, 0.40), Color("8f8791"), 20, 10, 0.03)
		for p: Array in [[1.5, 0.35, 0.20], [1.78, 0.75, 0.12], [-1.75, 0.15, 0.15], [1.35, 2.6, 0.10], [-1.1, 2.9, 0.08], [-0.9, -0.25, 0.09], [0.85, -0.3, 0.07]]:
			m.ball(Vector3(p[0], p[2] * 0.35, p[1]), Vector3(p[2], p[2] * 0.62, p[2] * 0.85), m.vary(Color("9a8f98"), 0.08), 12, 8, 0.05)
		# A spiral shell and a star that the water left.
		for i in 6:
			var t := i / 5.0
			m.ball(Vector3(1.05 + 0.17 * t, 0.10 - 0.02 * t, 0.10 + 0.06 * t), Vector3.ONE * lerpf(0.10, 0.02, t), Color("f3d9b8").lerp(Color("c9603f"), t), 12, 8)
		for i in 5:
			var a := i * TAU / 5.0
			m.tube([Vector3(-0.72, 0.07, 0.55), Vector3(-0.72 + cos(a) * 0.13, 0.05, 0.55 + sin(a) * 0.13)], [0.05, 0.016], Color("e2784e"), 7, 4)
		# The rope, with knots for the feet.
		m.tube([ROPE + Vector3(0, 0.02, 0), ROPE + Vector3(0.03, 2.5, 0.02), ROPE + Vector3(-0.02, 5.5, 0), ROPE + Vector3(0, 14.0, 0)], [0.032, 0.032, 0.032, 0.032], Color("e6d2a4"), 7, 22)
		for i in 15:
			m.ball(ROPE + Vector3(0.02, 0.35 + i * 0.62, 0.01), Vector3(0.068, 0.058, 0.068), Color("d4b983"), 9, 6))


## What closes the hollow behind the water, seen from inside.
static func back() -> ArrayMesh:
	return SeaCupModels._keep("sea_back", func(m: MeshKit) -> void:
		m.keep_shape = true
		m.surf(48, 20, func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var e := edge(a) * 1.16
			var k := cos(v * PI * 0.5)
			var ridge := 1.0 + 0.045 * sin(v * 26.0 + a) * k
			return Vector3(MIDDLE.x + e.x * 1.55 * pow(k, 0.7) * ridge, MIDDLE.y + e.y * pow(k, 0.7) * ridge, FACE - 0.02 - DEEP * sin(v * PI * 0.5)),
			Color("8fc4c0"), true, false))


## The height of the sand at the bottom of the sea in here.
static func bed_at(x: float, z: float) -> float:
	var in_ := FACE - z
	return BED + 0.13 * in_ + 0.06 * sin(x * 2.3 + z) + 0.05 * sin(z * 3.1 - x) + 0.35 * smoothstep(1.8, 3.6, absf(x))


## Sand, stones, coral and weed under the water.
static func garden() -> ArrayMesh:
	return SeaCupModels._keep("sea_garden", func(m: MeshKit) -> void:
		m.keep_shape = true
		m.surf(34, 22, func(u: float, v: float) -> Vector3:
			var x := (u - 0.5) * 9.4
			var z := lerpf(FACE + 0.01, FACE - DEEP, v)
			return Vector3(x, bed_at(x, z), z), func(_u: float, _v: float, p: Vector3) -> Color:
				return Color("e6d3a8").lerp(Color("c9b083"), 0.5 + 0.5 * sin(p.x * 5.0 + 2.0 * sin(p.z * 3.0))), false, false)
		m.surf(30, 3, func(u: float, v: float) -> Vector3:  # Where the glassy front cuts through the sand.
			var x := (u - 0.5) * 9.4
			return Vector3(x, lerpf(-0.2, bed_at(x, FACE), v), FACE), Color("b99c6c"), false, true)
		for s: Array in [[-1.75, -2.3, 0.62], [-1.15, -2.9, 0.40], [1.9, -3.0, 0.72], [1.35, -2.0, 0.28], [0.35, -4.7, 0.60], [2.3, -1.6, 0.34], [-2.35, -1.5, 0.38]]:
			m.ball(Vector3(s[0], bed_at(s[0], s[1]) + s[2] * 0.30, s[1]), Vector3(s[2], s[2] * 0.72, s[2] * 0.8), m.vary(Color("8d7f93"), 0.07), 16, 10, 0.06)
		for c: Array in [[-1.5, -2.05, "ef7f62", 0.62], [1.62, -2.55, "f2a45a", 0.75], [2.1, -2.2, "d9688f", 0.50], [-2.2, -2.7, "b478b8", 0.70], [0.75, -4.4, "ef7f62", 0.65]]:
			_coral(m, Vector3(c[0], bed_at(c[0], c[1]) + 0.05, c[1]), Color(c[2]), c[3])
		for w: Array in [[-2.0, -1.9, 2.3], [-1.75, -2.05, 1.6], [-2.35, -2.2, 2.9], [2.25, -2.6, 2.6], [2.55, -2.3, 1.9], [1.98, -2.9, 1.7], [-0.75, -4.4, 1.9], [-1.0, -4.6, 2.6], [0.95, -1.75, 0.8], [1.08, -1.9, 0.55]]:
			_weed(m, Vector3(w[0], bed_at(w[0], w[1]), w[1]), w[2]))


static func _coral(m: MeshKit, at: Vector3, color: Color, high: float) -> void:
	for i in 7:
		var a := i * 2.4
		var lean := Vector3(cos(a), 0, sin(a) * 0.6) * high * (0.20 + 0.07 * (i % 3))
		var top := at + lean + Vector3(0, high * (0.62 + 0.13 * (i % 4)), 0)
		m.tube([at, at + lean * 0.35 + Vector3(0, high * 0.35, 0), top], [0.075 * high + 0.02, 0.06 * high + 0.015, 0.05 * high + 0.012], color, 8, 6)
		m.ball(top, 0.075 * high + 0.018, color.lerp(Color("fff0dc"), 0.45), 9, 6)


static func _weed(m: MeshKit, at: Vector3, high: float) -> void:
	var lean := sin(at.x * 9.0)
	m.surf(4, 16, func(u: float, v: float) -> Vector3:
		var w := 0.085 * (0.8 + 0.2 * sin(v * 24.0)) * (1.0 - 0.92 * smoothstep(0.72, 1.0, v))
		return at + Vector3(0.12 * sin(v * 5.0 + at.x * 4.0) + lean * 0.10 * v + (u - 0.5) * 2.0 * w, v * high, 0.05 * cos(v * 6.0)),
		func(_u: float, v: float, _p: Vector3) -> Color: return Color("2f7650").lerp(Color("b6c95e"), v), false, false,
		func(_u: float, v: float) -> float: return v * v)


## The water's face, a flat sheet over the opening. Red is how near the edge a point is.
static func face() -> ArrayMesh:
	var points := PackedVector3Array([MIDDLE])
	var colors := PackedColorArray([Color.BLACK])
	var corners := PackedInt32Array()
	var round_ := 64
	for i in round_:
		var e := edge(i * TAU / round_) * 1.04
		for k: float in [0.80, 1.0]:
			points.append(MIDDLE + Vector3(e.x, e.y, 0) * Vector3(k, k, 1))
			points[-1].z = FACE + 0.03
			colors.append(Color(float(k == 1.0), 0, 0))
		var a := 1 + i * 2
		var b := 1 + ((i + 1) % round_) * 2
		corners.append_array([0, b, a, a, b, a + 1, b, b + 1, a + 1])
	points[0].z = FACE + 0.03
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = corners
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


const SPRING := Vector3(1.36, 0.0, 0.06)  ## Where the fresh water stands, on the dry side.
const SPRING_DEEP := 0.24


## A ring of stones on the floor with clear water in it, for whoever came from a river or a pool.
static func spring() -> ArrayMesh:
	return SeaCupModels._keep("sea_spring", func(m: MeshKit) -> void:
		m.surf(20, 3, func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU) * v * 0.52, 0.05, sin(u * TAU) * v * 0.45), Color("8fb0a2"), true, false)
		for i in 13:
			var a := i * TAU / 13.0
			var s := 0.125 + 0.025 * sin(i * 2.7)
			m.ball(Vector3(cos(a) * 0.60, s * 0.95, sin(a) * 0.52), Vector3(s * 1.25, s * 1.15, s), m.vary(Color("b9b1a4"), 0.08), 11, 8, 0.05)
		for i in 5:
			var a := i * TAU / 5.0 + 0.4
			m.tuft(Vector3(cos(a) * 0.74, 0.02, sin(a) * 0.64), 5, 0.20, Color("3f7d55"), Color("b6c95e"), 0.03, 0.4))


static func spring_water() -> ArrayMesh:
	return SeaCupModels._keep("sea_spring_water", func(m: MeshKit) -> void:
		m.surf(28, 5, func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU) * v * 0.55, 0.205, sin(u * TAU) * v * 0.47),
			func(_u: float, v: float, _p: Vector3) -> Color: return Color("3fa9a4").lerp(Color("a5e0d6"), smoothstep(0.75, 1.0, v)), true, false))


## Roots that a mangrove would send down, at the left of the water, once somebody from the river lives in it.
static func roots() -> ArrayMesh:
	return SeaCupModels._keep("sea_roots", func(m: MeshKit) -> void:
		for i in 9:
			var x := -2.55 + 0.17 * i + 0.05 * sin(i * 5.0)
			var z := -2.6 - 0.5 * fposmod(i * 0.37, 1.0)
			var out := 0.35 * sin(i * 2.1)
			m.tube([Vector3(-2.7 + 0.10 * i, 4.6, z - 0.3), Vector3(x - 0.15, 3.0 + 0.2 * sin(i * 1.7), z), Vector3(x + out * 0.5, 1.5, z + 0.1), Vector3(x + out, bed_at(x + out, z) - 0.05, z + 0.2)],
				[0.075, 0.058, 0.044, 0.036], m.vary(Color("b07f5c"), 0.08), 7, 12)
		for i in 10:
			var x := -2.2 + 0.24 * i
			var z := -2.1 - 0.7 * fposmod(i * 0.61, 1.0)
			m.tube([Vector3(x, bed_at(x, z) - 0.05, z), Vector3(x + 0.03, bed_at(x, z) + 0.22 + 0.10 * sin(i * 3.0), z)], [0.030, 0.012], Color("b98d66"), 5, 1))


static func make_all() -> void:
	for each: Callable in [barnacle, whorl, ground, back, garden]:
		each.call()
