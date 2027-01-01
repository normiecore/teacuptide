extends RefCounted
## What is put in front of the stage by the pool for its first evening (data/story/jobs_beside_2.json): three lamps along the front, and a cushion.


static func draw(m: MeshKit, what: String, _at: Transform3D, _ground: Callable) -> bool:
	match what:
		"foot_dark": lamp(m, false)
		"foot_lit": lamp(m, true)
		"cushion": HomeKit.cushion(m, Vector3(0, 0.05, 0), Vector3(0.46, 0.10, 0.44), Color("c9566a"), Color("f1e7d2"))
		_: return false
	return true


## Half a shell with a light in it, its back to the row.
static func lamp(m: MeshKit, lit: bool) -> void:
	m.stuff = "iron"
	HomeKit.turned(m, Vector3.ZERO, [[0.0, 0.0], [0.0, 0.060], [0.012, 0.062], [0.020, 0.030], [0.036, 0.022], [0.040, 0.0]], Color("7a5a3a"), 14)
	m.stuff = "smooth"
	m.glow = 1.0 if lit else 0.0
	m.ball(Vector3(0, 0.085, 0), Vector3(0.040, 0.050, 0.040), Color("ffdf94") if lit else Color("b9b6a4"), 10, 7)
	m.glow = 0.0
	m.ball(Vector3(0, 0.138, 0), Vector3(0.022, 0.012, 0.022), Color("5b3a26"), 7, 4)
	m.stuff = ""
