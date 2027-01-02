class_name CampfireModels
extends RefCounted
## What stands round the fire in the Middle: the ring of stones with its wood, which is always there, what lies in the coals, and
## the three instruments, which are the same as at home (models/home/play.gd) and only there while somebody plays.

const Play := preload("res://look/models/home/play.gd")
const LEAF := Color("6f8f4a")
const STRING := Color("e2cfa4")

static var _made := {}


## Cold, as it is by day. The flames are drawn over it.
static func ring(m: MeshKit, at: Vector3) -> void:
	m.stuff = ""
	m.ball(at + Vector3(0, 0.0, 0), Vector3(0.50, 0.045, 0.50), Color("4a4340"), 14, 5, 0.05)
	m.stuff = "stone"
	for i in 11:
		var a := i * TAU / 11.0
		m.ball(at + Vector3(cos(a) * 0.62, 0.07, sin(a) * 0.62), Vector3(0.155, 0.115 + 0.02 * sin(i * 2.3), 0.135), m.vary(Color("8d9298"), 0.06), 9, 6, 0.06)
	m.stuff = "wood"
	for i in 6:
		var a := i * TAU / 6.0 + 0.4
		m.stick(at + Vector3(cos(a) * 0.40, 0.05, sin(a) * 0.40), at + Vector3(-cos(a) * 0.05, 0.46, -sin(a) * 0.05), 0.055, m.vary(Color("6b4d38"), 0.05), 7)
	m.stuff = ""


static func _keep(key: String, draw: Callable) -> Mesh:
	if not _made.has(key):
		var m := MeshKit.new(61)
		draw.call(m)
		_made[key] = m.mesh()
	return _made[key]


## A flat stone for whoever is small.
static func perch() -> Mesh:
	return _keep("perch", func(m: MeshKit) -> void:
		m.stuff = "stone"
		m.ball(Vector3(0, 0.10, 0), Vector3(0.36, 0.23, 0.31), Color("858b90"), 12, 7, 0.05))


## Three parcels of leaf, tied with string.
static func parcels() -> Mesh:
	return _keep("parcels", func(m: MeshKit) -> void:
		for p: Vector3 in [Vector3(-0.15, 0.09, 0.0), Vector3(0.05, 0.10, 0.06), Vector3(0.20, 0.08, -0.05)]:
			m.ball(p, Vector3(0.105, 0.068, 0.085), m.vary(LEAF, 0.05), 10, 6)
			m.tube([p + Vector3(0, 0.0, 0.088), p + Vector3(0, 0.071, 0), p + Vector3(0, 0.0, -0.088)], [0.009, 0.009, 0.009], STRING, 5, 8)
			m.ball(p + Vector3(0, 0.078, 0), 0.018, STRING, 6, 4))


## One of FireBand.INSTRUMENTS, all in one piece.
static func instrument(n: int) -> Mesh:
	return _keep("whole%d" % n, func(m: MeshKit) -> void:
		frame(m, n)
		if n == FireBand.MARIMBA:
			for i in HomeTune.BARS:
				Play._a_bar(m, i)
		elif n == FireBand.HARP:
			Play._wind_harp__strings(m))


## The same without what moves, for the one the player has before them, and a bar or a string of it.
static func bare(n: int) -> Mesh:
	return _keep("bare%d" % n, func(m: MeshKit) -> void: frame(m, n))


static func frame(m: MeshKit, n: int) -> void:
	match n:
		FireBand.MARIMBA: Play._marimba(m)
		FireBand.DRUM: Play._drum(m)
		FireBand.HARP: Play._wind_harp(m)


static func piece(n: int, i: int) -> Mesh:
	return _keep("piece%d_%d" % [n, i], func(m: MeshKit) -> void:
		if n == FireBand.MARIMBA:
			Play._a_bar(m, i)
		else:
			var x := (i - 3.0) / 3.0
			m.stick(Vector3(x * 0.155, 0.46 - 0.035 * x * x, 0.055), Vector3(x * 0.235, 1.345 - 0.012 * x * x, 0.030), 0.0125, [HomeKit.GOLD, HomeKit.CREAM][i % 2], 5))


## Where a hand comes down on a note, in the instrument's own space. Whoever plays sits on its +z side.
static func struck(n: int, b: int) -> Vector3:
	match n:
		FireBand.MARIMBA: return Play.bar_at(b) + Vector3(0, 0.05, 0.16)
		FireBand.DRUM: return Vector3([0.02, 0.20][b], Play.SKIN + 0.02, [0.08, 0.14][b])
	return Vector3((b - 3.0) / 3.0 * 0.195, 0.90, 0.06)


static func color_of(n: int, b: int) -> Color:
	match n:
		FireBand.MARIMBA: return Color(Play.BAR_COLORS[b]).lightened(0.25)
		FireBand.DRUM: return Color("ffb35c")
	return Color("ffe6a0")
