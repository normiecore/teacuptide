extends RefCounted
## What stands about in the second part of the main story: Olive's eleventh towel and its hook, the copper that heats the big bath,
## and a bed low enough for somebody who mustn't fall out of it.

const WOOD := Color("9a7554")
const CREAM := Color("f4ecd9")
const CORAL := Color("d9694a")
const COPPER := Color("b0683f")
const STONE := Color("8d938c")
const TOWELS := [[Color("f4ecd9"), Color("d9694a")], [Color("dfeef0"), Color("3f83a8")], [Color("f6e3a8"), Color("c98a2e")]]  ## The ones on her rail (FrogModels.towels).


static func draw(m: MeshKit, what: String, _at: Transform3D, ground: Callable) -> bool:
	match what:
		"towel_folded": _folded(m, ground)
		"hook_mark": _post(m, ground)
		"hook": _hook(m, ground)
		"copper": _copper(m, false, ground)
		"copper_lit": _copper(m, true, ground)
		"low_bed": _low_bed(m)
		"towels_shelf": _on_shelf(m)
		"towels_line": _on_line(m)
		_: return false
	return true


## Olive's ten, in two piles of five.
static func _on_shelf(m: MeshKit) -> void:
	m.stuff = "cloth"
	for i in 10:
		var hue: Array = TOWELS[i % TOWELS.size()]
		m.box(Vector3(-0.14 + 0.27 * (i % 2), 1.285 + 0.048 * (i >> 1), -0.16), Vector3(0.25, 0.044, 0.30), hue[0], Vector3.ZERO, 0.014)
		m.box(Vector3(-0.14 + 0.27 * (i % 2), 1.285 + 0.048 * (i >> 1), -0.006), Vector3(0.20, 0.022, 0.008), hue[1], Vector3.ZERO, 0.003)
	m.stuff = ""


## The same ten over a line, side by side.
static func _on_line(m: MeshKit) -> void:
	m.stuff = "cloth"
	for i in 10:
		var at := ObjectModels.peg(0).lerp(ObjectModels.peg(3), i / 9.0)
		at.y = lerpf(ObjectModels.peg(0).y, ObjectModels.peg(1).y, 1.0 - absf(i / 4.5 - 1.0))
		var hue: Array = TOWELS[i % TOWELS.size()]
		var long: float = [0.62, 0.74, 0.55][i % 3]
		m.surf(3, 12, func(u: float, v: float) -> Vector3:
			var down := long * (absf(v - 0.45) - 0.03)
			return at + Vector3((u - 0.5) * 0.21, 0.02 - maxf(0.0, down) * 1.1, 0.045 * signf(v - 0.45) * smoothstep(0.0, 0.12, absf(v - 0.45)) + 0.05 * maxf(0.0, down) * sin(i * 1.7) + 0.012 * sin(u * 9.0 + v * 4.0 + i)),
			func(_u: float, v: float, _p: Vector3) -> Color: return hue[1] if roundi(v * 12.0) in [1, 2, 10, 11] else hue[0], false, false)
	m.stuff = ""


## Folded very small, on the ground.
static func _folded(m: MeshKit, ground: Callable) -> void:
	m.stuff = "cloth"
	for i in 3:
		m.box(Vector3(0.01 * i, ground.call(0.0, 0.0) + 0.03 + 0.045 * i, 0), Vector3(0.24 - 0.01 * i, 0.042, 0.19), CREAM if i != 1 else CORAL, Vector3(0, 0.08 * i, 0), 0.012)
	m.stuff = ""


## Beside the rail, and a good deal lower.
static func _post(m: MeshKit, ground: Callable) -> void:
	m.stick(Vector3(0, ground.call(0.0, 0.0) - 0.1, 0), Vector3(0, 0.30, 0), 0.030, WOOD)


static func _hook(m: MeshKit, ground: Callable) -> void:
	m.stick(Vector3(0, ground.call(0.0, 0.0) - 0.1, 0), Vector3(0, 0.70, 0), 0.034, WOOD)
	m.stick(Vector3(0, 0.60, 0), Vector3(0, 0.57, 0.11), 0.016, STONE)
	m.stick(Vector3(0, 0.57, 0.11), Vector3(0, 0.62, 0.13), 0.014, STONE)
	m.stuff = "cloth"
	m.surf(6, 10, func(u: float, v: float) -> Vector3:
		var wide := lerpf(0.03, 0.15, smoothstep(0.0, 0.35, v))
		return Vector3((u - 0.5) * 2.0 * wide, 0.60 - 0.42 * v, 0.11 + 0.025 * sin(u * 12.0) * v), func(_u: float, v: float, _p: Vector3) -> Color: return CORAL if roundi(v * 10.0) in [7, 8] else CREAM, false, false)
	m.stuff = ""


## A big round pot in a ring of stones, with a pipe that goes off under the grass.
static func _copper(m: MeshKit, lit: bool, ground: Callable) -> void:
	var floor: float = ground.call(0.0, 0.0)
	m.stuff = "stone"
	for i in 9:
		var a := PI * 0.5 + 0.42 + (TAU - 0.84) * i / 8.0
		for row in 2:
			m.box(Vector3(cos(a) * 0.36, floor + 0.09 + row * 0.17, sin(a) * 0.36), Vector3(0.24, 0.17, 0.15), m.vary(STONE, 0.06), Vector3(0, PI * 0.5 - a, 0), 0.03)
	m.stuff = "smooth"
	m.surf(20, 8, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r := 0.34 * sin(lerpf(0.25, 1.0, v) * PI * 0.5)
		return Vector3(cos(a) * r, floor + 0.28 + 0.42 * v * v, sin(a) * r), COPPER, true)
	m.ring(Vector3(0, floor + 0.70, 0), 0.34, 0.022, COPPER.lightened(0.2)) if m.has_method("ring") else m.ball(Vector3(0, floor + 0.70, 0), Vector3(0.35, 0.022, 0.35), COPPER.lightened(0.2), 20, 4)
	m.ball(Vector3(0, floor + 0.715, 0), Vector3(0.31, 0.03, 0.31), Color("3b4f4c") if not lit else Color("7fa6a0"), 18, 4)
	m.tube([Vector3(-0.30, floor + 0.52, -0.1), Vector3(-0.52, floor + 0.50, -0.16), Vector3(-0.58, floor - 0.1, -0.18)], [0.035, 0.035, 0.035], COPPER.darkened(0.2), 9, 1)
	m.stuff = ""
	for i in 3:
		m.stick(Vector3(-0.14 + i * 0.13, floor + 0.05, 0.42), Vector3(-0.06 + i * 0.06, floor + 0.09, 0.10), 0.030, WOOD.darkened(0.25) if lit else WOOD.darkened(0.5))
	if lit:
		m.glow = 1.0
		for i in 4:
			var x := -0.12 + i * 0.08
			m.ball(Vector3(x, floor + 0.15 + 0.03 * (i % 2), 0.24), Vector3(0.045, 0.10 + 0.03 * (i % 2), 0.04), Color("ffb04a") if i % 2 else Color("ff8a3c"), 8, 6)
		m.glow = 0.0


## Only a frame, no higher than the towels on it.
static func _low_bed(m: MeshKit) -> void:
	for x: float in [-0.60, 0.60]:
		HomeKit.plank(m, Vector3(x, 0.08, -0.46), Vector3(x, 0.08, 0.46), 0.05, 0.12, m.vary(WOOD, 0.06))
		for z: float in [-0.46, 0.46]:
			m.stick(Vector3(x, -0.04, z), Vector3(x, 0.19 if z > 0.0 else 0.30, z), 0.035, WOOD.darkened(0.1))
	for z: float in [-0.46, 0.46]:
		HomeKit.plank(m, Vector3(-0.60, 0.08 if z > 0.0 else 0.16, z), Vector3(0.60, 0.08 if z > 0.0 else 0.16, z), 0.05, 0.12 if z > 0.0 else 0.22, m.vary(WOOD, 0.06))
