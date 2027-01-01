extends RefCounted
## What stands about for the third part of the main story. See StoryThings.draw().

const LOG := Color("c4b193")
const DARK := Color("7d6248")
const ROCK := Color("b0705a")
const CARD := Color("f1e3c0")


static func draw(m: MeshKit, what: String, _at: Transform3D, _ground: Callable) -> bool:
	match what:
		"bench_mark": _mark(m)
		"long_bench": _bench(m)
		"step_rocks": _step(m, false)
		"step_firm": _step(m, true)
		_: return false
	return true


## Four flat pebbles where its feet would be.
static func _mark(m: MeshKit) -> void:
	for at: Vector2 in [Vector2(-0.86, -0.14), Vector2(0.86, -0.14), Vector2(-0.86, 0.18), Vector2(0.86, 0.18)]:
		m.ball(Vector3(at.x, 0.02, at.y), Vector3(0.10, 0.035, 0.085), Color("e9ddc4"), 9, 4)


## As the long one at home, and a little shorter, so that somebody can pass.
static func _bench(m: MeshKit) -> void:
	var half := 1.02
	m.tube([Vector3(-half, 0.40, 0.05), Vector3(0, 0.36, 0.02), Vector3(half, 0.42, 0.04)], [0.13, 0.16, 0.12], LOG, 8, 8)
	m.tube([Vector3(0.05 - half, 0.72, -0.24), Vector3(0, 0.68, -0.22), Vector3(half - 0.05, 0.76, -0.26)], [0.06, 0.08, 0.05], LOG, 7, 8)
	for x: float in [-0.80, 0.0, 0.80]:
		m.stick(Vector3(x, 0, 0.1), Vector3(x, 0.36, 0.03), 0.075, DARK)
		m.stick(Vector3(x * 1.05, 0, -0.18), Vector3(x, 0.78, -0.25), 0.05, DARK)


## The third one down, which rocks until a flat stone is under it.
static func _step(m: MeshKit, firm: bool) -> void:
	m.box(Vector3(0, 0.09, 0), Vector3(0.72, 0.10, 0.44), ROCK, Vector3(0, 0.1, 0.0 if firm else 0.11), 0.03)
	if firm:
		m.ball(Vector3(-0.24, 0.02, 0.12), Vector3(0.17, 0.035, 0.13), Color("d9cdb4"), 9, 4)


## Two tickets on one nail, one of them punched. At home they have a post of their own.
static func tickets(m: MeshKit, post: bool) -> void:
	var high := 0.62 if post else 0.0
	if post:
		m.stick(Vector3.ZERO, Vector3(0, 0.74, 0), 0.035, LOG)
	m.stick(Vector3(0, high + 0.05, 0.02), Vector3(0, high + 0.05, 0.07), 0.009, DARK)
	for s: float in [-1.0, 1.0]:
		m.box(Vector3(s * 0.045, high - 0.035, 0.050 + 0.006 * s), Vector3(0.088, 0.16, 0.006), CARD if s < 0.0 else CARD.darkened(0.07), Vector3(0, 0, s * 0.13), 0.004)
		m.box(Vector3(s * 0.048, high - 0.005, 0.0555 + 0.006 * s), Vector3(0.060, 0.014, 0.004), Color("3f6fae"), Vector3(0, 0, s * 0.13))
	m.ball(Vector3(-0.060, high - 0.085, 0.050), Vector3(0.012, 0.012, 0.004), DARK, 7, 4)
