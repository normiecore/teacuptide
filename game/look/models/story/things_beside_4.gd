extends RefCounted
## What lies about on Long Sand for the old turtle's side story (data/story/jobs_beside_4.json): a line dug in the sand, sticks, the ring of them
## round her eggs, and what is in the way down to the sea.

const SAND := Color("d8c096")
const DARK := Color("b3966a")
const SILVER := Color("b9a98e")
const WEED := Color("6f7a45")
const IRON := Color("4c463f")
const ROUND := 0.80
const STICKS := 15


static func draw(m: MeshKit, what: String, at: Transform3D, ground: Callable) -> bool:
	match what:
		"sand_line": _line(m, ground)
		"ring_stick": _driftwood(m)
		"ring_mark": _ring(m, 0, ground)
		"ring_1", "ring_2", "ring_3": _ring(m, int(what.right(1)), ground)
		"sea_litter": _litter(m, posmod(roundi(at.origin.z * 10.0), 5))
		_: return false
	return true


## A lamp to put down beside one, as those along the sand have. `glow` is 1 as it is carried, and low when it is turned down.
static func lamp(m: MeshKit, by: Vector3, glow: float) -> void:
	m.box(by + Vector3(0, 0.015, 0), Vector3(0.12, 0.03, 0.12), IRON, Vector3.ZERO, 0.01)
	m.box(by + Vector3(0, 0.175, 0), Vector3(0.13, 0.025, 0.13), IRON, Vector3.ZERO, 0.01)
	m.tube([by + Vector3(-0.045, 0.18, 0), by + Vector3(0, 0.25, 0), by + Vector3(0.045, 0.18, 0)], [0.005, 0.005, 0.005], IRON, 4, 8)
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		m.stick(by + Vector3(c.x * 0.05, 0.02, c.y * 0.05), by + Vector3(c.x * 0.05, 0.17, c.y * 0.05), 0.006, IRON, 4)
	m.glow = glow
	m.ball(by + Vector3(0, 0.095, 0), Vector3(0.046, 0.066, 0.046) * lerpf(0.45, 1.0, glow), Color("ffcf86"), 8, 6)
	m.glow = 0.0


## Dug by somebody who means well: a groove with its sand thrown up on one side.
static func _line(m: MeshKit, ground: Callable) -> void:
	for i in 9:
		var x := (i - 4) * 0.19
		var z := 0.10 * sin(i * 1.3)
		m.ball(Vector3(x, ground.call(x, z) + 0.004, z), Vector3(0.13, 0.012, 0.10), DARK, 9, 3)
		m.ball(Vector3(x, ground.call(x, z - 0.17) + 0.01, z - 0.17), Vector3(0.14, 0.055 + 0.015 * sin(i * 2.1), 0.085), SAND, 9, 4)


static func _driftwood(m: MeshKit) -> void:
	m.tube([Vector3(-0.24, 0.025, 0.02), Vector3(0.02, 0.045, -0.03), Vector3(0.25, 0.025, 0.04)], [0.020, 0.024, 0.013], SILVER, 6, 7)
	m.stick(Vector3(0.05, 0.045, -0.03), Vector3(0.14, 0.055, -0.13), 0.011, SILVER, 5)


## A third of the sticks with each time. One or two of them are crooked.
static func _ring(m: MeshKit, thirds: int, ground: Callable) -> void:
	m.ball(Vector3(0, ground.call(0.0, 0.0) + 0.0, 0), Vector3(0.52, 0.05, 0.46), SAND, 14, 4)
	for i in STICKS:
		var a := TAU * i / STICKS
		var x := cos(a) * ROUND
		var z := sin(a) * ROUND
		var y: float = ground.call(x, z)
		if i >= thirds * STICKS / 3:
			if thirds == 0 and i % 3 == 0:  # Where they go.
				m.ball(Vector3(x, y + 0.002, z), Vector3(0.045, 0.008, 0.045), DARK, 7, 3)
			continue
		var lean := 0.13 if i in [3, 8] else 0.02 * sin(i * 3.0)
		m.stick(Vector3(x, y - 0.03, z), Vector3(x + lean, y + 0.30 + 0.05 * sin(i * 2.3), z - lean * 0.6), 0.016, SILVER, 5)


static func _litter(m: MeshKit, which: int) -> void:
	match which:
		0:  # A bottle, with nobody's letter in it.
			m.tube([Vector3(-0.15, 0.05, 0), Vector3(0.03, 0.05, 0.01), Vector3(0.08, 0.05, 0.01), Vector3(0.16, 0.05, 0.015)], [0.048, 0.048, 0.020, 0.018], Color("7fa88f"), 9, 9)
		1:  # One boot.
			m.tube([Vector3(-0.06, 0.20, 0), Vector3(-0.06, 0.07, 0), Vector3(-0.02, 0.045, 0), Vector3(0.13, 0.04, 0)], [0.060, 0.055, 0.055, 0.042], Color("5b6f86"), 9, 10)
			m.ball(Vector3(-0.06, 0.20, 0), Vector3(0.050, 0.008, 0.050), Color("39434f"), 9, 3)
		_:
			for i in 6:
				var a := i * 1.1 + which
				m.tube([Vector3.ZERO + Vector3(0, 0.02, 0), Vector3(cos(a) * 0.14, 0.045, sin(a) * 0.12), Vector3(cos(a + 0.4) * 0.27, 0.014, sin(a + 0.4) * 0.22)], [0.030, 0.026, 0.008], WEED, 5, 6)
