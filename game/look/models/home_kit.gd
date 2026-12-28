class_name HomeKit
extends RefCounted
## Colours and small parts shared by the furniture in look/models/home, so that it all looks made by the same hands.

const WOOD := Color("a98a66")
const DARK_WOOD := Color("7f624c")
const PALE_WOOD := Color("c4b193")  ## Driftwood, bleached.
const ROPE := Color("e2cfa4")
const STONE := Color("b8b2a6")
const DARK_STONE := Color("8d8a86")
const IRON := Color("4a4550")
const BRASS := Color("e0a94e")
const CLAY := Color("c9714f")
const CREAM := Color("f2e4c6")
const CANVAS := Color("f6ecd8")
const GLOW := Color("f3dfae")
## The cloths of the island. The first of them is what a thing is made in, and a flower's colour takes its place.
const CORAL := Color("d9694a")
const GOLD := Color("e9b44c")
const SEA := Color("6fa0a8")
const LEAF := Color("7f9a5a")
const PLUM := Color("8a5a78")
## The ground of the garden. Whatever lies in it, runs into it or ends it takes these, so that it is all one ground:
## grass_at() where it lies still, TURF for what can be moved about.
const GRASS := Color("8fb161")
const DEEP := Color("6b9450")
const TURF := Color("7da358")  ## Halfway.
const EARTH := Color("9a6f50")  ## Under the grass,
const SUBSOIL := Color("6a4a3c")  ## and further down.


static func grass_at(p: Vector3) -> Color:
	return GRASS.lerp(DEEP, 0.5 + 0.5 * sin(p.x * 2.1 + sin(p.z * 1.4) * 2.0))


## A plank from one point to another, `wide` across and `thick` through. `up` is the way its face looks.
static func plank(m: MeshKit, from: Vector3, to: Vector3, wide: float, thick: float, color: Color, up := Vector3.UP) -> void:
	var along := (to - from).normalized()
	var side := along.cross(up).normalized()
	var face := side.cross(along).normalized()
	var turn := Basis(along, face, side).get_euler()
	m.box((from + to) * 0.5, Vector3(from.distance_to(to), thick, wide), m.vary(color, 0.04), turn)


## A row of planks side by side, filling `size` (x, z) about `at`, laid along x. Each is a little different.
static func boards(m: MeshKit, at: Vector3, size: Vector2, count: int, thick: float, color: Color) -> void:
	var wide := size.y / count
	for i in count:
		var z := at.z - size.y * 0.5 + (i + 0.5) * wide
		var off := m.rng.randf_range(-0.015, 0.015)
		m.box(Vector3(at.x + off, at.y + m.rng.randf_range(-0.004, 0.004), z), Vector3(size.x, thick, wide * 0.92), m.vary(color, 0.05))


## A stuffed cushion lying flat, `size` across, thick and deep, with a piped edge.
static func cushion(m: MeshKit, at: Vector3, size: Vector3, color: Color, edge: Variant = null, turn := 0.0, nu := 20) -> void:
	var was := m.stuff
	m.stuff = "cloth"
	var spin := Basis(Vector3.UP, turn)
	var half := size * 0.5
	m.surf(nu, 10, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var b := (v - 0.5) * PI
		var c := cos(a)
		var s := sin(a)
		var k := pow(pow(absf(c), 4.0) + pow(absf(s), 4.0), -0.25)  # Square with soft corners.
		var out := pow(cos(b), 0.55)
		return at + spin * Vector3(c * k * out * half.x, half.y * (1.0 + sin(b)) * (0.80 + 0.20 * out), s * k * out * half.z),
		func(_u: float, v: float, _p: Vector3) -> Color:
			return color.darkened(0.16 * (1.0 - smoothstep(0.1, 0.55, v))), true)
	if edge is Color:
		var ring := []
		var thick := []
		for i in 21:
			var a := i * TAU / 20.0
			var k := pow(pow(absf(cos(a)), 4.0) + pow(absf(sin(a)), 4.0), -0.25)
			ring.append(at + spin * Vector3(cos(a) * k * half.x, half.y * 0.95, sin(a) * k * half.z))
			thick.append(0.012)
		m.tube(ring, thick, edge, 4, 20)
	m.stuff = was


## Rope wound round something, `turns` times, from one point to another along the y axis of `at`.
static func binding(m: MeshKit, at: Vector3, radius: float, tall: float, turns := 3, color := ROPE) -> void:
	for i in turns:
		var ring := []
		var thick := []
		for j in 9:
			var a := j * TAU / 8.0
			ring.append(at + Vector3(cos(a) * radius, tall * (i + 0.5) / turns - tall * 0.5, sin(a) * radius))
			thick.append(tall / turns * 0.45)
		m.tube(ring, thick, m.vary(color, 0.03), 4, 8)


## A turned pot, bowl or jar: `shape` is a list of [height, radius] from the foot up, and back down inside if it is open.
static func turned(m: MeshKit, at: Vector3, shape: Array, color: Variant, sides := 16) -> void:
	m.surf(sides, shape.size() - 1, func(u: float, v: float) -> Vector3:
		var k := v * (shape.size() - 1)
		var i := mini(int(k), shape.size() - 2)
		var p: Array = shape[i]
		var q: Array = shape[i + 1]
		return at + Vector3(cos(u * TAU) * lerpf(p[1], q[1], k - i), lerpf(p[0], q[0], k - i), sin(u * TAU) * lerpf(p[1], q[1], k - i)), color, true)


## A small flame, standing at `at`.
static func flame(m: MeshKit, at: Vector3, tall: float) -> void:
	m.glow = 1.0
	m.ball(at + Vector3(0, tall * 0.45, 0), Vector3(tall * 0.24, tall * 0.5, tall * 0.24), Color("ffb84a"), 8, 6)
	m.ball(at + Vector3(0, tall * 0.32, 0), Vector3(tall * 0.15, tall * 0.28, tall * 0.15), Color("fff0b8"), 6, 5)
	m.glow = 0.0


## A cup with a handle.
static func cup(m: MeshKit, at: Vector3, color: Color, size := 1.0) -> void:
	turned(m, at, [[0.0, 0.03 * size], [0.01 * size, 0.045 * size], [0.07 * size, 0.055 * size], [0.105 * size, 0.06 * size], [0.10 * size, 0.05 * size], [0.05 * size, 0.045 * size], [0.05 * size, 0.0]], color, 12)
	m.tube([at + Vector3(0.05, 0.085, 0) * size, at + Vector3(0.10, 0.075, 0) * size, at + Vector3(0.09, 0.035, 0) * size, at + Vector3(0.05, 0.03, 0) * size], [0.010 * size, 0.010 * size, 0.010 * size, 0.010 * size], color, 5, 6)
