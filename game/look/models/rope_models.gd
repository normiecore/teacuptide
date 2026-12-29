extends RefCounted
## The rope line between the Green Pool and the Middle: a post at each end with a wheel on it and bits of blue tied on,
## the rope going up out of the picture, and the basket people ride in. The way itself is "rope" in core/ways.gd.

const HIGH := 2.05  ## Where the rope leaves the wheel.
const LONG := 11.0
const HANGS := 0.86  ## From the rope down to the floor of the basket, less than HIGH so that it clears the ground.
const ROPE := Color("d9bf8c")
const WOOD := Color("9a7450")
const BLUES := [Color("2f6fb5"), Color("4aa3c9"), Color("2c4f93")]


## Where the rope is `far` metres from the post at `p`, on its way `way` (level, one long). It sags, then climbs.
static func along(p: Vector3, way: Vector3, far: float) -> Vector3:
	var k := far / LONG
	return p + way * far + Vector3(0, HIGH + 0.62 * far * k + 1.4 * k * k, 0)


## With `line`, the rope goes up out of the picture. The one at the pool has a rope of its own (world/rope_line.gd).
static func post(m: MeshKit, p: Vector3, way: Vector3, line := true) -> void:
	var side := way.cross(Vector3.UP)
	m.stuff = "wood"
	m.tube([p - Vector3(0, 0.30, 0), p + side * 0.03 + Vector3(0, 0.9, 0), p + Vector3(0, HIGH + 0.20, 0)], [0.095, 0.080, 0.070], WOOD, 8, 9)
	m.stick(p - side * 0.85 - Vector3(0, 0.05, 0), p + Vector3(0, HIGH * 0.72, 0), 0.045, WOOD.darkened(0.08), 6)  # What it leans against, to the side, out of the way of whoever pulls.
	m.ball(p + Vector3(0, HIGH + 0.22, 0), Vector3(0.085, 0.05, 0.085), WOOD.lightened(0.12), 8, 5)
	m.stuff = "smooth"
	var hub := p + way * 0.13 + Vector3(0, HIGH, 0)
	m.tube([hub - side * 0.05, hub - side * 0.02, hub + side * 0.02, hub + side * 0.05], [0.135, 0.105, 0.105, 0.135], Color("c9803a"), 14, 3)
	m.stuff = ""
	var up := []
	for i in 7:
		up.append(along(p + way * 0.13, way, LONG * i / 6.0) + Vector3(0, 0.11, 0))
	if line:
		m.tube(up, [0.020, 0.020, 0.020, 0.020, 0.018, 0.016, 0.014], ROPE, 5, 12)
	for i in 3:  # Every blue thing he could spare.
		var at := p + Vector3(0, HIGH - 0.30 - 0.23 * i, 0)
		var a := i * 2.1
		var out := Vector3(cos(a), 0, sin(a))
		m.tube([at - Vector3(0, 0.025, 0), at + Vector3(0, 0.025, 0)], [0.086, 0.086], BLUES[i], 9, 1)
		m.blade(at + out * 0.08, out * 0.10 + Vector3(0, -0.20, 0), 0.040, BLUES[i], BLUES[i].lightened(0.25), 0.2, 0.0)
		m.blade(at + out * 0.08, out * 0.17 + Vector3(0, -0.13, 0), 0.036, BLUES[i], BLUES[i].lightened(0.25), 0.2, 0.0)


## Hanging from where the rope is, which is its middle.
static func basket() -> ArrayMesh:
	var m := MeshKit.new(12)
	var floor_ := Vector3(0, -HANGS - 0.36, 0)
	m.stuff = "smooth"
	m.tube([Vector3(-0.03, 0.11, 0), Vector3(0.03, 0.11, 0)], [0.075, 0.075], Color("c9803a"), 12, 1)
	m.stuff = ""
	for i in 4:
		var a := i * TAU / 4.0 + PI / 4.0
		m.stick(Vector3(0, 0.02, 0), floor_ + Vector3(cos(a) * 0.40, 0.44, sin(a) * 0.40), 0.012, ROPE, 4)
	m.surf(22, 7, func(u: float, v: float) -> Vector3:
		var r := 0.29 + 0.12 * v
		return floor_ + Vector3(cos(u * TAU) * r, 0.44 * v, sin(u * TAU) * r),
		func(u: float, v: float, _p: Vector3) -> Color: return Color("c79a58") if (int(u * 22.0) + int(v * 7.0)) % 2 == 0 else Color("a97b42"), true)
	m.tube([floor_ - Vector3(0, 0.02, 0), floor_ + Vector3(0, 0.02, 0)], [0.28, 0.30], Color("a97b42"), 14, 1)
	for i in 14:  # The rim, bound round and round.
		var a := i * TAU / 14.0
		var b := (i + 1) * TAU / 14.0
		m.stick(floor_ + Vector3(cos(a) * 0.41, 0.45, sin(a) * 0.41), floor_ + Vector3(cos(b) * 0.41, 0.45, sin(b) * 0.41), 0.026, BLUES[i % 3] if i % 4 == 0 else Color("b98a4b"), 5)
	m.ball(floor_ + Vector3(0, 0.07, 0), Vector3(0.27, 0.07, 0.27), Color("7fb6cf"), 12, 6)  # A cushion.
	return m.mesh()


## For tests/collect.gd.
static func make_all() -> void:
	basket()
