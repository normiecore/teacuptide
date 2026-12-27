class_name BeachModels
extends RefCounted
## What belongs to Long Sand: palms that lean out for the light, rock pools, and everything the tide has left lying.
## Small things are kept to a few dozen triangles each, because there are hundreds of them.

const WEED := [Color("5a4a22"), Color("74501f"), Color("4a4a25"), Color("6e3a28")]
const SHELL := [Color("ef9d86"), Color("f6c9ae"), Color("fbeedd"), Color("d9775f"), Color("e9b58f")]


## A palm with its foot at `p` and its crown at `p + lean`. It leans out first and then turns up, as they do on a coast.
## `far` is for those behind the beach, with less than half the triangles.
static func palm(m: MeshKit, p: Vector3, lean: Vector3, s := 1.0, far := false) -> void:
	var top := p + lean
	var flat := lean * Vector3(1, 0, 1)
	m.tube([p - Vector3(0, 0.25, 0), p + flat * 0.10 + Vector3(0, 0.10, 0) * s, p + flat * 0.42 + Vector3(0, lean.y * 0.30, 0), p + flat * 0.78 + Vector3(0, lean.y * 0.66, 0), top],
			[0.25 * s, 0.185 * s, 0.13 * s, 0.105 * s, 0.09 * s], func(_u: float, v: float, _p: Vector3) -> Color:
				return Color("c2a27a").lerp(Color("80613f"), 0.5 + 0.5 * sin(v * 60.0)).lerp(Color("8d7a5a"), 0.35 * v), 5 if far else 7, 6 if far else 13)
	var c := m.vary(Color("4f9440"), 0.04)
	var from := m.rng.randf() * TAU
	for i in 10 if far else 12:
		var low := i % 3  # Three layers: held up, held out, hanging.
		var a := from + i * 2.4
		var out := Vector3(cos(a), 0, sin(a))
		var across := Vector3(-sin(a), 0, cos(a))
		var long: float = [1.55, 1.85, 1.6][low] * s * m.rng.randf_range(0.92, 1.08)
		var rise: float = [0.95, 0.55, 0.16][low] * s
		var drop: float = [0.75, 1.15, 1.35][low] * s
		var leaf := c.lerp(Color("2f6f3c"), 0.25 * low)
		var twist := m.rng.randf_range(-0.25, 0.25)
		var cuts := 7 if far else 9
		m.surf(2, cuts, func(u: float, v: float) -> Vector3:
			var side := (u - 0.5) * 2.0
			var w := 0.30 * s * pow(sin(PI * clampf(v * 0.90 + 0.07, 0, 1)), 0.75) * (1.0 if int(round(v * cuts)) % 2 else 0.60)
			return top + out * long * (v - 0.10 * v * v) + Vector3(0, rise * sin(v * 2.0) - drop * v * v - absf(side) * w * 0.55 + side * w * twist, 0) + across * side * w - out * absf(side) * w * 0.35,
			func(u: float, v: float, _p: Vector3) -> Color: return leaf.lerp(Color("cfdf7a"), 0.12 + 0.42 * v if absf(u - 0.5) < 0.1 else 0.22 * v), false, false,
			func(_u: float, v: float) -> float: return 0.004 + v * v * 0.09)
	for i in 0 if far else 2:  # Last year's leaves, dry and hanging against the trunk.
		var a := from + 1.0 + i * 2.7
		var out := Vector3(cos(a), 0, sin(a))
		m.surf(2, 5, func(u: float, v: float) -> Vector3:
			return top + out * (0.10 + 0.32 * sin(v * 2.4)) * s + Vector3(0, -0.10 - 1.05 * v, 0) * s + out.cross(Vector3.UP) * (u - 0.5) * 0.30 * s * sin(PI * clampf(v * 0.9 + 0.08, 0, 1)),
			Color("b98d4e"), false, false, func(_u: float, v: float) -> float: return 0.002 + v * 0.03)
	for i in 0 if far else 4:
		var a := from + i * 1.7
		m.ball(top + Vector3(cos(a) * 0.17, -0.15 - 0.05 * (i % 2), sin(a) * 0.17) * s, 0.135 * s, Color("b8823f") if i % 2 else Color("8f9a45"), 7, 5)


const PANDANUS_FRUIT := Vector3(0.40, 1.87, 0.42)  ## The middle of it, at size 1.


## Stands on stilts, with tufts of long sharp leaves and an orange fruit.
static func pandanus(m: MeshKit, p: Vector3, s: float) -> void:
	var bark := Color("a58a6c")
	var fork := p + Vector3(0.1, 1.45, 0) * s
	for i in 7:
		var a := i * TAU / 7.0
		m.tube([p + Vector3(0, 0.95, 0) * s, p + Vector3(cos(a) * 0.30, 0.50, sin(a) * 0.30) * s, p + Vector3(cos(a) * 0.52, -0.10, sin(a) * 0.52) * s], [0.065 * s, 0.055 * s, 0.045 * s], bark, 6, 5)
	m.tube([p + Vector3(0, 0.75, 0) * s, fork], [0.13 * s, 0.11 * s], bark, 8, 3)
	for i in 3:
		var a := i * TAU / 3.0 + 0.5
		var head := fork + Vector3(cos(a) * 0.62, 0.62 + 0.22 * (i % 3), sin(a) * 0.62) * s
		m.tube([fork - Vector3(0, 0.08, 0), fork + Vector3(cos(a) * 0.38, 0.22, sin(a) * 0.38) * s, head], [0.09 * s, 0.075 * s, 0.06 * s], bark, 6, 5)
		var c := m.vary(Color("5f8f4a"), 0.04)
		for j in 11:
			var b := j * 2.4
			var out := Vector3(cos(b), 0, sin(b))
			var across := Vector3(-sin(b), 0, cos(b))
			var up := 0.95 - 0.065 * j
			m.surf(2, 4, func(u: float, v: float) -> Vector3:
				return head + out * 0.80 * v * s + Vector3(0, (up * sin(v * 2.1) - 0.62 * v * v) * s - absf(u - 0.5) * 0.06, 0) + across * (u - 0.5) * 0.15 * s * (1.0 - v * 0.8),
				func(_u: float, v: float, _p: Vector3) -> Color: return c.lerp(Color("d3e08e"), 0.5 * v), false, false, func(_u: float, v: float) -> float: return 0.003 + v * v * 0.05)
	m.ball(p + PANDANUS_FRUIT * s, Vector3(0.19, 0.22, 0.19) * s, func(u: float, v: float, _p: Vector3) -> Color:
		return Color("f0923a").lerp(Color("b8522b"), smoothstep(0.2, 0.9, sin(u * TAU * 5.0) * sin(v * PI * 6.0))), 10, 7, 0.02)


## A low rock with a basin of clear water in its top. `half` is how far it reaches each way, `high` the height of its rim.
static func rock_pool(m: MeshKit, p: Vector3, half: Vector2, high: float, turn := 0.0) -> void:
	var o := m.rng.randf() * 20.0
	var spin := Basis(Vector3.UP, turn)
	# How far out and how high the rock is, from its foot in the sea to the bottom of the basin.
	var reach := [1.22, 1.13, 1.06, 0.98, 0.86, 0.74, 0.66, 0.60]
	var height := [-1.0, -0.35, 0.02, high * 0.80, high, high * 0.96, high - 0.10, high - 0.34]
	var wave := func(a: float) -> float: return 1.0 + 0.11 * sin(a * 3.0 + o) + 0.07 * sin(a * 5.0 + o * 1.7) + 0.035 * sin(a * 9.0 + o * 2.3)
	m.surf(26, 14, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var x := v * 7.0
		var i := mini(int(x), 6)
		var r: float = lerpf(reach[i], reach[i + 1], x - i) * wave.call(a)
		var y: float = lerpf(height[i], height[i + 1], x - i)
		y += smoothstep(0.30, 0.55, v) * smoothstep(1.0, 0.85, v) * (0.09 * sin(a * 2.0 + o) + 0.05 * sin(a * 7.0 + o * 3.0)) * minf(1.0, high * 3.0)
		return p + spin * Vector3(cos(a) * r * half.x, y, sin(a) * r * half.y),
		func(u: float, v: float, q: Vector3) -> Color:
			var speckle := 0.5 + 0.5 * sin(u * 71.0 + v * 53.0 + o)
			var c := Color("b9a184").lerp(Color("d9c6a5"), smoothstep(0.35, 0.62, v) * (0.55 + 0.45 * speckle))
			c = c.lerp(Color("5d5148"), smoothstep(0.16, -0.05, q.y))  # Wet below, where the sea reaches.
			c = c.lerp(Color("7d8f4a"), 0.7 * smoothstep(0.10, 0.02, absf(q.y - 0.13)) * speckle)
			return c.lerp(Color("5f8f7d"), smoothstep(0.80, 0.95, v)), true)
	var level := high - 0.13
	m.glow = -0.30
	m.surf(26, 5, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r: float = 0.70 * v * wave.call(a)
		return p + spin * Vector3(cos(a) * r * half.x, level, sin(a) * r * half.y),
		func(_u: float, v: float, _q: Vector3) -> Color: return Color("1c7f93").lerp(Color("8fdccf"), smoothstep(0.25, 0.92, v)), true, false)
	m.glow = 0.0


## A cushion star, lying over whatever is under it. `up` is the way that faces.
static func starfish(m: MeshKit, p: Vector3, r: float, c: Color, turn := 0.0, up := Vector3.UP) -> void:
	var lie := Basis(Quaternion(Vector3.UP, up.normalized())) * Basis(Vector3.UP, turn)
	m.surf(20, 3, func(u: float, v: float) -> Vector3:
		var k := 0.5 + 0.5 * cos(u * TAU * 5.0)
		var arm := lerpf(0.36, 1.0, pow(k, 1.6))
		return p + lie * Vector3(cos(u * TAU) * arm * v, 0.24 * (1.0 - v * v) * lerpf(0.75, 1.0, k) + 0.01, sin(u * TAU) * arm * v) * r,
		func(_u: float, v: float, _q: Vector3) -> Color: return c.lerp(Color("ffe2b8"), 0.45 * float(int(round(v * 3.0)) == 2)), true, false)


static func urchin(m: MeshKit, p: Vector3, r: float, c: Color) -> void:
	m.ball(p + Vector3(0, r * 0.55, 0), Vector3(r, r * 0.75, r) * 0.7, c, 9, 6)
	for i in 30:
		var y := 1.0 - (i + 0.5) / 30.0 * 1.15
		var ring := sqrt(maxf(0.0, 1.0 - y * y))
		var d := Vector3(cos(i * 2.4) * ring, y, sin(i * 2.4) * ring)
		m.blade(p + Vector3(0, r * 0.55, 0) + d * r * 0.55, d * r * 0.85, r * 0.075, c.darkened(0.25), c.lightened(0.35), 0.0, 0.0)


## A sea anemone: a stout foot and a crown of soft arms.
static func anemone(m: MeshKit, p: Vector3, r: float, c: Color) -> void:
	m.tube([p, p + Vector3(0, r * 0.7, 0)], [r * 0.55, r * 0.5], c.darkened(0.15), 8, 1)
	for i in 16:
		var a := i * 2.4
		var lean := 0.35 + 0.65 * float(i % 4) / 3.0
		m.blade(p + Vector3(cos(a) * r * 0.25, r * 0.65, sin(a) * r * 0.25), Vector3(cos(a) * lean, 0.75, sin(a) * lean) * r, r * 0.13, c, c.lightened(0.45), 0.35, 0.012)


## Branching coral, broken off somewhere out at the reef and washed in.
static func coral(m: MeshKit, p: Vector3, s: float, c: Color) -> void:
	var from := m.rng.randf() * TAU
	for i in 5:
		var a := from + i * TAU / 5.0
		var out := Vector3(cos(a), 0, sin(a))
		var bend := p + (out * 0.10 + Vector3(0, 0.10 + 0.03 * (i % 3), 0)) * s
		m.tube([p, bend, p + (out * (0.20 + 0.03 * (i % 2)) + Vector3(0, 0.22 + 0.05 * (i % 3), 0)) * s], [0.046 * s, 0.036 * s, 0.026 * s], m.vary(c, 0.04), 5, 3)
		m.stick(bend, bend + (out.rotated(Vector3.UP, 0.9) * 0.10 + Vector3(0, 0.10, 0)) * s, 0.026 * s, c.lightened(0.12), 5)


static func whelk(m: MeshKit, p: Vector3, r: float, c: Color, turn: float) -> void:
	var d := Vector3(cos(turn), 0, sin(turn)) * r
	m.tube([p - d + Vector3(0, r * 0.32, 0), p - d * 0.35 + Vector3(0, r * 0.42, 0), p + d * 0.4 + Vector3(0, r * 0.30, 0), p + d * 1.2 + Vector3(0, r * 0.12, 0)], [r * 0.16, r * 0.42, r * 0.27, r * 0.03],
			func(_u: float, v: float, _q: Vector3) -> Color: return c.lerp(Color("7f4a35"), 0.55 * float(int(v * 10.0) % 2)), 7, 8)


## A flat round urchin shell with its five-leaved flower.
static func sand_dollar(m: MeshKit, p: Vector3, r: float) -> void:
	m.surf(15, 3, func(u: float, v: float) -> Vector3: return p + Vector3(cos(u * TAU) * v, 0.16 * (1.0 - v * v * v) + 0.03, sin(u * TAU) * v) * r,
		func(u: float, v: float, _q: Vector3) -> Color: return Color("f7efe0").lerp(Color("b59a86"), 0.8 * float(int(round(v * 3.0)) == 2) * smoothstep(0.2, 0.9, cos(u * TAU * 5.0))), true, false)


## A tangle of weed, dropped by the last wave: flat straps, a few pods, and it lies along the line it came in on.
static func weed(m: MeshKit, p: Vector3, s: float, along: float) -> void:
	var c: Color = WEED[m.rng.randi() % WEED.size()]
	m.glow = -1.75  # Dull, or it shines like paper against the sun.
	for i in 6:
		var a := along + m.rng.randf_range(-0.55, 0.55) + PI * float(i % 2)
		var out := Vector3(cos(a), 0, sin(a))
		var across := Vector3(-sin(a), 0, cos(a))
		var long := m.rng.randf_range(0.30, 0.55) * s
		var o := m.rng.randf() * TAU
		var from := p + across * m.rng.randf_range(-0.10, 0.10) * s
		var strap := m.vary(c, 0.05)
		m.surf(1, 6, func(u: float, v: float) -> Vector3:
			return from + out * long * (v - 0.15) + across * (0.07 * sin(v * 6.0 + o) * s + (u - 0.5) * 0.075 * s * sin(PI * clampf(v * 0.85 + 0.12, 0, 1))) + Vector3(0, 0.018 + 0.030 * absf(sin(v * 7.0 + o)) * s, 0),
			func(_u: float, v: float, _q: Vector3) -> Color: return strap.lerp(Color("a8752c"), 0.45 * v), false, false)
	m.glow = 0.0
	for i in 3:
		var a := m.rng.randf() * TAU
		m.ball(p + Vector3(cos(a) * 0.14 * s, 0.035, sin(a) * 0.14 * s), 0.032 * s, c.lerp(Color("c98a3a"), 0.6), 4, 3)


## A clump of dune grass: long, bent over by the wind off the sea, with pale heads standing out of it.
static func dune_grass(m: MeshKit, p: Vector3, high: float, wind := 0.0) -> void:
	var c := m.vary(Color("86a05c"), 0.05)
	var lean := Vector3(sin(wind), 0, cos(wind)) * 0.35
	for i in 10:
		var a := i * 2.4
		var out := Vector3(cos(a), 0, sin(a))
		var d := (Vector3.UP + out * m.rng.randf_range(0.10, 0.62) + lean) * high * m.rng.randf_range(0.6, 1.0)
		m.blade(p + out * high * 0.10 * m.rng.randf(), d, 0.028 + 0.016 * high, c.darkened(0.12), Color("f2dc98"), 0.45, high * 0.16)
	for i in 2 if high > 0.45 else 0:
		var a := i * 2.4 + 1.0
		var d := (Vector3.UP + Vector3(cos(a), 0, sin(a)) * 0.28 + lean) * high * 1.15
		m.blade(p, d, 0.011, Color("c9b06a"), Color("e9cf8a"), 0.4, high * 0.18)
		m.blade(p + d * 0.93 + Vector3(d.x, 0, d.z) * 0.36, Vector3(d.x * 0.35, high * 0.24, d.z * 0.35), 0.030, Color("d9b566"), Color("fff0bf"), 0.3, high * 0.18)


## What a sand bubbler leaves round its hole at low tide: rows of tiny balls of sand, all pointing at the way in.
static func bubbler(m: MeshKit, p: Vector3, r: float, c: Color) -> void:
	var from := m.rng.randf() * TAU
	m.ball(p + Vector3(0, 0.004, 0), Vector3(0.05, 0.006, 0.05), Color("4a3a2c"), 8, 2)
	for row in 7:
		var a := from + row * 0.8
		for i in 3 + row % 3 * 2:
			var d := r * (0.24 + 0.115 * i)
			var b := a + m.rng.randf_range(-0.07, 0.07)
			var at := p + Vector3(cos(b) * d, 0, sin(b) * d)
			m.ball(at + Vector3(0, 0.012, 0), 0.026 + 0.008 * m.rng.randf(), m.vary(c, 0.03), 4, 2)


## A runner of beach glory: a stem along the ground with leaves like hoof prints and pink trumpets. `floor_at` gives the
## ground, so it hangs over a step instead of going through it.
static func runner(m: MeshKit, from: Vector2, way: float, long: float, floor_at: Callable, flowers := 4) -> void:
	var path := []
	var thick := []
	var at := from
	var bend := m.rng.randf_range(-0.35, 0.35)
	var steps := int(long / 0.16)
	for i in steps + 1:
		path.append(Vector3(at.x, maxf(0.0, floor_at.call(at.x, at.y)) + 0.030, at.y))
		thick.append(lerpf(0.020, 0.008, float(i) / steps))
		way += bend * 0.16 + 0.20 * sin(i * 1.1)
		at += Vector2(cos(way), sin(way)) * 0.16
	for i in steps:  # Down a step, it stays on the outside of it.
		if path[i].y - path[i + 1].y > 0.1:
			path[i + 1].y = lerpf(path[i].y, path[i + 1].y, 0.55)
	m.tube(path, thick, Color("8f6a48"), 3, steps)
	for i in range(1, steps + 1):
		for side: float in ([-1.0, 1.0] if i % 2 else [1.0]):
			var d: Vector3 = (path[i] - path[i - 1]).normalized()
			var out := d.cross(Vector3.UP).normalized() * side
			var leaf: Vector3 = path[i] + out * m.rng.randf_range(0.08, 0.13) + Vector3(0, 0.035, 0)
			var c := m.vary(Color("4a9650"), 0.05)
			var r := m.rng.randf_range(0.085, 0.125) * (1.0 - 0.35 * float(i) / steps)
			m.surf(6, 1, func(u: float, v: float) -> Vector3:
				var b := u * TAU
				var notch := 1.0 - 0.45 * smoothstep(0.7, 1.0, cos(b))
				return leaf + (out * cos(b) * notch + d * sin(b)) * r * v + Vector3(0, 0.030 * v * (1.0 + 0.6 * cos(b)), 0), func(_u: float, v: float, _q: Vector3) -> Color: return c.lerp(Color("bfe08a"), 0.35 * v),
				true, false, func(_u: float, v: float) -> float: return 0.0015 + v * 0.004)
	for i in flowers:
		var j := 1 + (i * 2 + 1) * steps / (flowers * 2 + 1)
		var here: Vector3 = path[mini(j, steps)] + Vector3(0, 0.05, 0)
		var a := m.rng.randf() * TAU
		var out := Vector3(cos(a) * 0.45, 0.9, sin(a) * 0.45).normalized()
		var side := out.cross(Vector3.RIGHT).normalized()
		m.surf(10, 2, func(u: float, v: float) -> Vector3:
			var w := (0.016 + 0.105 * v * v) * (1.0 + 0.07 * cos(u * TAU * 5.0))
			return here + out * 0.15 * pow(v, 0.7) + (side * cos(u * TAU) + side.cross(out) * sin(u * TAU)) * w,
			func(_u: float, v: float, _q: Vector3) -> Color: return Color("b8407f").lerp(Color("f59cc4"), v), true, false)


## A whole tree the sea has carried in: a long smooth trunk, with its roots still spread at one end.
static func great_log(m: MeshKit, a: Vector3, b: Vector3, thick: float) -> void:
	var way := (b - a).normalized()
	var up := Vector3.UP
	var side := way.cross(up).normalized()
	var grain := func(u: float, v: float, _q: Vector3) -> Color:
		return Color("e0d3bb").lerp(Color("a99579"), 0.5 + 0.5 * sin(u * TAU * 4.0 + 1.3 * sin(v * 9.0))).lerp(Color("c9b592"), 0.35)
	m.tube([a, a.lerp(b, 0.33) + up * 0.05 + side * 0.09, a.lerp(b, 0.7) + up * 0.02 - side * 0.05, b], [thick * 1.15, thick, thick * 0.86, thick * 0.55], grain, 12, 16)
	for i in 9:  # The root plate.
		var t := i * TAU / 9.0 + 0.2
		var out := side * cos(t) + up * sin(t)
		if out.y < -0.45:
			continue
		var long := (0.44 + 0.16 * sin(i * 2.3)) * (1.0 if out.y > 0.0 else 0.75)
		m.tube([a + way * 0.10 + out * thick * 0.4, a - way * 0.05 + out * (thick + long * 0.45), a - way * (0.16 + 0.05 * (i % 3)) + out * (thick + long)], [thick * 0.42, thick * 0.26, thick * 0.07], grain, 6, 5)
	# Two broken boughs, worn to points.
	m.tube([a.lerp(b, 0.62) + up * thick * 0.6, a.lerp(b, 0.72) + up * (thick + 0.30) + side * 0.12, a.lerp(b, 0.74) + up * (thick + 0.62) + side * 0.20], [thick * 0.42, thick * 0.26, 0.02], grain, 7, 6)
	m.tube([a.lerp(b, 0.42) + up * thick * 0.6, a.lerp(b, 0.36) + up * (thick + 0.16) - side * 0.12, a.lerp(b, 0.33) + up * (thick + 0.32) - side * 0.16], [thick * 0.34, thick * 0.2, 0.02], grain, 6, 5)
