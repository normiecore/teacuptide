class_name FishKit
extends RefCounted
## Fish that can be caught, each drawn from a few numbers, by the functions that draw the small fish of the reef
## (models/animals/reef_fish.gd). All are about 0.2 long from snout to tail, however large they grow: how long one really is
## is under "caught" in data/wildlife.json, and whoever shows one makes it that large (UNIT).
##
## A fish is {hull, back, main, low} as there, and then
##   top, under: fins on the back and below, each {from, to: z, high: heights along it, sweep: how far it leans back, color, tip}
##   tail: {long, wide, fork: 0 is straight, 1 deeply forked, below 0 is round, color, tip}
##   side: the fin behind the gill, and low_fin: the pair under it, each [foot, tip, how broad, color, tip color]
##   marks: laid on both sides, with "glow" for those that shine. See _marks().

const Reef := preload("res://look/models/animals/reef_fish.gd")
const RINGS := 16
const UNIT := 0.2  ## What `long` of 1 is, in the model.


static func build(a: Animal, k: Dictionary) -> void:
	var hull: Array = k.hull
	var m := a.kit
	var tail_at: float = hull[0][0]
	a.joint("body", Vector3(0, 0, 0.03))
	var bends: int = k.get("bends", 3)
	var path := []
	for i in bends + 1:
		path.append(Vector3(0, 0, lerpf(0.012, tail_at - 0.035, float(i) / bends)))
	a.bend("spine", path, "body")
	var behind: Callable = a._hang  # As in the reef: the head keeps still upon the body.
	var body: int = a.names["body"]
	var first: int = a.names["spine_1"]
	a._from_here(func(p: Vector3) -> PackedVector2Array:
		if p.z <= 0.012:
			return behind.call(p)
		var f := smoothstep(0.012, 0.040, p.z)
		return PackedVector2Array([Vector2(body, 0.5 + 0.5 * f), Vector2(first, 0.5 - 0.5 * f)]))
	var back := Color(k.back)
	var main := Color(k.main)
	var low := Color(k.low)
	var line: float = k.get("line", 0.35)  # How far down the darker back comes.
	var rings: int = k.get("rings", RINGS)
	var rows := range(rings).map(func(i: int) -> float: return lerpf(tail_at + 0.001, float(hull[-1][0]) - 0.0005, float(i) / (rings - 1)))
	Reef._hull(m, hull, rows, 12, func(_z: float, _up: float) -> float: return 0.0, func(_band: int, z: float, up: float) -> Color:
		var c := main.lerp(back, smoothstep(line - 0.3, line + 0.35, up)).lerp(low, smoothstep(-0.25, -0.75, up))
		if k.has("head"):
			c = c.lerp(Color(k.head), 0.75 * smoothstep(0.045, 0.085, z))
		return c)
	_marks(m, hull, k.get("marks", []))
	for each: Dictionary in k.get("top", []):
		_ridge(m, hull, each, 1.0)
	for each: Dictionary in k.get("under", []):
		_ridge(m, hull, each, -1.0)
	_tail(m, hull, k.tail)
	if k.has("low_fin"):
		var f: Array = k.low_fin
		Reef._pelvics(a, f[0], f[1], f[2], Color(f[3]), Color(f[4]))
	var s: Array = k.side
	Reef._pectorals(a, s[0], s[1], s[2], Color(s[3]), Color(s[4]))
	Reef._face_of(a, k)


## A fin along the back or the belly.
static func _ridge(m: MeshKit, hull: Array, f: Dictionary, way: float) -> void:
	var foot := []
	var edge := []
	var high: Array = f.high
	for i in high.size():
		var z := lerpf(f.from, f.to, float(i) / (high.size() - 1))
		var r := Reef._at(hull, z)
		var y := r.x if way > 0.0 else r.y
		foot.append(Vector3(0, y - way * minf(0.004, absf(y) * 0.4), z))
		edge.append(Vector3(0, y + way * float(high[i]), z - float(f.get("sweep", 0.01)) * (0.4 + float(high[i]) / 0.03)))
	var color := Color(f.color)
	var tip := Color(f.get("tip", f.color))
	Reef._fin(m, foot, edge, f.get("steps", maxi(5, high.size() * 2)), func(_v: float, h: float) -> Color: return color.lerp(tip, smoothstep(0.55, 0.9, h)))


static func _tail(m: MeshKit, hull: Array, t: Dictionary) -> void:
	var z: float = hull[0][0]
	var r := Reef._at(hull, z)
	var high := maxf(r.x, 0.004) * 0.9
	var long: float = t.long
	var wide: float = t.wide
	var fork: float = t.get("fork", 0.0)
	var edge := []
	if fork < 0.0:
		for i in 7:
			var up := 1.0 - i / 3.0
			edge.append(Vector3(0, wide * (0.72 if absf(up) > 0.99 else 1.0) * signf(up) * pow(absf(up), 0.8), z - long * (0.45 + 0.55 * sqrt(maxf(0.0, 1.0 - up * up)))))
	else:
		for up: float in [1.0, 0.55, 0.0, -0.55, -1.0]:
			edge.append(Vector3(0, wide * up, z - long * (1.0 - fork * 0.72 * (1.0 - pow(absf(up), 1.2)))))
	var color := Color(t.color)
	var tip := Color(t.get("tip", t.color))
	Reef._fin(m, [Vector3(0, high, z + 0.006), Vector3(0, 0, z + 0.008), Vector3(0, -high, z + 0.006)], edge, 8, func(v: float, h: float) -> Color:
		var c := color.lerp(tip, smoothstep(0.55, 0.95, h))
		if t.has("lobe"):  # A blotch on each half.
			c = c.lerp(Color(t.lobe), smoothstep(0.34, 0.42, absf(v - 0.5)) * smoothstep(0.35, 0.6, h) * smoothstep(1.02, 0.86, h))
		return c, 0.0025, Vector3.RIGHT, 2)


## What lies on its sides:
##   {spots: [[z, up, long, tall], ...], color}
##   {stripe: [[z, up], ...], wide: in `up`, color}       a line along it
##   {bar: [z on top, z below], wide: in z, color, from, to: in `up`}   a band across it
##   {rows: [[up, z from, z to, how many]], long, tall, color}          dots in rows
##   {mottle: how many, seed, color, large}                             blotches here and there
static func _marks(m: MeshKit, hull: Array, marks: Array) -> void:
	for i in marks.size():
		var k: Dictionary = marks[i]
		var color := Color(k.color)
		m.glow = float(k.get("glow", 0.0))  # A light of its own.
		var proud: float = 0.0008 + 0.0002 * i
		if k.has("spots"):
			for s: Array in k.spots:
				Reef._dot(m, hull, s[0], s[1], s[2], s[3], color, 8, proud)
		elif k.has("stripe"):
			var path: Array = k.stripe.map(func(p: Array) -> Vector3: return Vector3(p[0], p[1], 0))
			Reef._mark(m, hull, k.get("steps", 12), 1, func(u: float, v: float) -> Vector2:
				var p := Reef._along(path, u)
				return Vector2(p.x, clampf(p.y + (v - 0.5) * float(k.wide) * minf(1.0, 0.25 + 6.0 * minf(u, 1.0 - u)), -1.0, 1.0)), color, proud)
		elif k.has("bar"):
			Reef._mark(m, hull, 2, 7, func(u: float, v: float) -> Vector2:
				var up := sin(lerpf(asin(float(k.get("from", -0.9))), asin(float(k.get("to", 1.0))), v))
				return Vector2(lerpf(k.bar[1], k.bar[0], up * 0.5 + 0.5) + (u - 0.5) * float(k.wide), up), color, proud)
		elif k.has("rows"):
			for row: Array in k.rows:
				for n: int in row[3]:
					Reef._dot(m, hull, lerpf(row[1], row[2], float(n) / maxf(1.0, row[3] - 1)), row[0], k.long, k.tall, color, 5, proud)
		elif k.has("mottle"):
			var r := RandomNumberGenerator.new()
			r.seed = int(k.get("seed", 3))
			for n: int in k.mottle:
				var z := lerpf(float(hull[0][0]) + 0.006, float(hull[-1][0]) - 0.03, (n + r.randf()) / float(k.mottle))
				Reef._dot(m, hull, z, r.randf_range(-0.25, 0.92), float(k.large) * r.randf_range(0.6, 1.3), 0.20 * r.randf_range(0.6, 1.3), color, 6, proud)
	m.glow = 0.0


# --- How it moves -------------------------------------------------------------------------------------------------


static func _swim(a: Animal, much: float, rate: float, fins := 1.0) -> void:
	much *= float(a.about.get("bends", 1.0))
	a.ripple("spine", much, rate, 0.85, false, 0.4)
	a.tilt("body", Vector3(clampf(-a.climb * 0.6, -0.4, 0.4), 0.30 * much * sin(a.clock * TAU * rate + 0.3), 0))
	for s: float in [-1.0, 1.0]:
		var w := sin(a.clock * 7.0 + (1.4 if s > 0.0 else 0.0))
		a.tilt("fin_l" if s < 0.0 else "fin_r", Vector3(0.18 * w, s * (-0.15 + 0.34 * w) * fins, 0))


static func act(a: Animal, what: String, t: float) -> void:
	match what:
		"go":
			_swim(a, 0.16, 1.5, 0.6)
		"run":
			_swim(a, 0.24, 3.2, 0.2)
		"held":  # In two hands for a moment. It curls one way and the other, and then it waits.
			var stir := Animal.during(fmod(t, 3.4), 0.2, 1.0, 0.15)
			_swim(a, 0.03 + 0.20 * stir, 0.6 + 2.2 * stir, 0.6)
			a.tilt("jaw", Vector3(0.18 + 0.18 * sin(a.clock * 3.0), 0, 0))
		"habit":  # Once round, unhurried.
			_swim(a, 0.15, 1.6, 0.6)
			var k := smoothstep(0.0, 1.0, clampf(t / 5.0, 0.0, 1.0))
			a.tilt("all", Vector3(0, TAU * k, 0.10 * sin(PI * k)))
		"gentle":  # Comes up and mouths at the surface.
			var k := Animal.during(t, 0.0, 3.6, 0.8)
			_swim(a, 0.08, 1.0)
			a.tilt("all", Vector3(-0.5 * k, 0, 0))
			a.slide("all", Vector3(0, 0.04 * k, 0))
			a.tilt("jaw", Vector3(0.6 * k * maxf(0.0, sin(t * 6.5)), 0, 0))
		"sleep":
			a.shut = true
			_swim(a, 0.02, 0.25, 0.25)
		_:
			_swim(a, 0.07, 0.8)
			a.glance("body", 0.22, 1.9, 0.08)
			a.tilt("jaw", Vector3(0.08 + 0.08 * sin(a.clock * 3.5), 0, 0))
