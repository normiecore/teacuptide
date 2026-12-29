extends RefCounted
## The kayaks that go down the river, for one, and their paddles. The middle of a kayak is the origin, its bow is towards +z
## and it floats with the water at 0.

const LONG := 1.55  ## Half of it.
const WIDE := 0.41
const SEAT := Vector3(0, 0.02, -0.18)  ## Where whoever is in it has their feet when they stand up.
const BOW := Vector3(0, 0.36, 0.98)  ## Where a small crab sits.
const TRIM := Color("f6e7c4")
const COLORS := [Color("d9563f"), Color("3f8f94"), Color("e3a53c"), Color("8c6bb0")]
const HELD := 0.36  ## From the middle of a paddle to each hand.


static func _side(v: float) -> float:
	return pow(maxf(0.0, 1.0 - pow(absf(v * 2.0 - 1.0), 2.4)), 0.62)


static func _rise(v: float) -> float:
	return 0.20 * pow(absf(v * 2.0 - 1.0), 4.0)


static func kayak(which: int) -> ArrayMesh:
	var c: Color = COLORS[posmod(which, COLORS.size())]
	var m := MeshKit.new(31 + which)
	m.keep_shape = true
	m.stuff = "smooth"
	m.surf(14, 22, func(u: float, v: float) -> Vector3:
		var a := PI + u * PI
		var k := _side(v)
		return Vector3(cos(a) * WIDE * k, 0.21 + sin(a) * 0.30 * (0.35 + 0.65 * k) + _rise(v), lerpf(-LONG, LONG, v)),
		func(u: float, _v: float, _p: Vector3) -> Color: return TRIM if absf(u - 0.5) > 0.41 else c, false, false)
	for part: Array in [[0.0, 0.30], [0.62, 1.0]]:  # The deck, open in the middle.
		m.surf(8, 8, func(u: float, v: float) -> Vector3:
			var w := lerpf(part[0], part[1], v)
			var k := _side(w)
			return Vector3((u * 2.0 - 1.0) * WIDE * k, 0.21 + 0.09 * (1.0 - pow(u * 2.0 - 1.0, 2.0)) * k + _rise(w), lerpf(-LONG, LONG, w)),
			func(u: float, _v: float, _p: Vector3) -> Color: return TRIM if absf(u - 0.5) < 0.09 else c.lightened(0.08))
	for side: float in [-1.0, 1.0]:
		var rim := []
		var thick := []
		for i in 19:
			var v := lerpf(0.02, 0.98, i / 18.0)
			rim.append(Vector3(side * WIDE * _side(v), 0.22 + _rise(v), lerpf(-LONG, LONG, v)))
			thick.append(0.028)
		m.tube(rim, thick, TRIM, 5, 20)
	return m.mesh()


## Along x, with a blade at each end.
static func paddle(which: int) -> ArrayMesh:
	var m := MeshKit.new(41 + which)
	m.stuff = "wood"
	m.stick(Vector3(-0.92, 0, 0), Vector3(0.92, 0, 0), 0.022, Color("d9b07a"), 6)
	m.stuff = "smooth"
	for side: float in [-1.0, 1.0]:
		m.ball(Vector3(side * 1.06, 0, 0), Vector3(0.24, 0.10, 0.020), COLORS[posmod(which + 2, COLORS.size())], 10, 6)
	return m.mesh()


## For tests/collect.gd.
static func make_all() -> void:
	for which in COLORS.size():
		kayak(which)
		paddle(which)
