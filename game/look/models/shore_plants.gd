class_name ShorePlants
extends RefCounted
## The plants of the dunes and the dry headland, drawn the same way as those in PlantModels: `g` is the plant, `f` is
## what can be picked, `k` its size. Crowns that spread past their own tile stay above head height.

const LEAF := {"coconut": Color("9fbf58"), "pandanus": Color("7f9f58"), "silver_grass": Color("aab38a"), "banksia": Color("8d9f78"), "coast_rosemary": Color("93a68a"),
	"paper_daisy": Color("a3b27f"), "grass_tree": Color("7f9a52"), "beach_glory": Color("6fa85a"), "sea_daisy": Color("7fae5a"), "fan_flower": Color("6f9f58"), "finger_lime": Color("5f8f4a"), "cotton": Color("7f9f5c")}
const HEIGHT := {"beach_glory": 0.45, "sea_daisy": 0.55, "fan_flower": 0.4, "coconut": 3.0, "pandanus": 2.3, "silver_grass": 0.95, "paper_daisy": 0.6, "coast_rosemary": 1.0,
	"finger_lime": 1.45, "cotton": 0.85, "banksia": 2.4, "grass_tree": 2.3}

const PERCH := {"coast_rosemary": 0.93, "banksia": 2.26, "grass_tree": 1.12, "ginger": 1.02, "boronia": 0.92, "white_boronia": 0.92}  ## Where a small bird would sit.


static func has(id: String) -> bool:
	return LEAF.has(id)


## A runner over the ground, with round notched leaves and purple trumpets.
static func _beach_glory(g: MeshKit, f: MeshKit, k: float) -> void:
	for i in 5:
		var a := i * TAU / 5.0 + 0.3
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a))
		g.tube([Vector3.ZERO, out * 0.20 * k + Vector3(0, 0.07, 0), out * 0.36 * k + side * 0.08 + Vector3(0, 0.03, 0), out * 0.47 * k + side * 0.02 + Vector3(0, 0.05, 0)], [0.020, 0.018, 0.015, 0.008], Color("8a6a4c"), 5, 8)
	for i in int(22 * k):
		var a := i * 2.4
		var r := (0.07 + 0.092 * sqrt(i)) * k
		var at := Vector3(cos(a) * r, 0.08 + 0.07 * (i % 3) * k, sin(a) * r)
		var c := g.vary(Color("4f9a52"), 0.05)
		var tilt := Basis(Vector3(-sin(a), 0, cos(a)), -0.35)
		g.surf(8, 3, func(u: float, v: float) -> Vector3:
			var b := u * TAU
			var notch := 1.0 - 0.45 * smoothstep(0.75, 1.0, cos(b))
			return at + tilt * Vector3(cos(b) * 0.095 * v * notch, 0.022 * v * v, sin(b) * 0.095 * v) * (0.7 + 0.3 * k), func(_u: float, v: float, _p: Vector3) -> Color: return c.lerp(Color("b9dd86"), 0.35 * v), true, false)
	for i in 6:
		var a := i * 2.4 + 0.9
		var r := 0.15 + 0.045 * i
		var at := Vector3(cos(a) * r, 0.19, sin(a) * r)
		var out := Vector3(cos(a) * 0.5, 0.85, sin(a) * 0.5).normalized()
		var side := out.cross(Vector3.RIGHT).normalized()
		f.stick(at - out * 0.12, at, 0.010, Color("6fa85a"), 5)
		f.surf(14, 4, func(u: float, v: float) -> Vector3:
			var w := (0.018 + 0.105 * v * v) * (1.0 + 0.06 * cos(u * TAU * 5.0))
			return at + out * (0.12 * pow(v, 0.7)) + (side * cos(u * TAU) + side.cross(out) * sin(u * TAU)) * w,
			func(_u: float, v: float, _p: Vector3) -> Color: return Color("8f3f9f").lerp(Color("d88fe6"), v), true, false)


## A low cushion of green with yellow flowers held just above it.
static func _sea_daisy(g: MeshKit, f: MeshKit, k: float) -> void:
	for i in int(40 * k):
		var a := i * 2.4
		var r := 0.058 * sqrt(i) * k
		g.blade(Vector3(cos(a) * r, 0.02, sin(a) * r), Vector3(cos(a) * 0.65, 0.85, sin(a) * 0.65) * 0.26 * k, 0.050 * k, g.vary(Color("5f9f4f")), Color("bfdc80"), 0.1, 0.02)
	for i in 9:
		var a := i * 2.4 + 0.5
		var r := 0.115 * sqrt(i)
		var top := Vector3(cos(a) * r * 1.1, 0.36 + 0.05 * (i % 3), sin(a) * r * 1.1)
		f.stick(Vector3(cos(a) * r, 0.12, sin(a) * r), top, 0.010, Color("7fae5a"), 5)
		f.daisy(top, 0.105, Color("fbd23c"), Color("d98a2b"), 11)


## Close to the ground, with flowers like half a wheel: all five petals on one side. It grows wild beside the coast path and nowhere else.
static func _fan_flower(g: MeshKit, f: MeshKit, k: float) -> void:
	for i in int(34 * k):
		var a := i * 2.4
		var r := 0.064 * sqrt(i) * k
		g.blade(Vector3(cos(a) * r, 0.03, sin(a) * r), Vector3(cos(a) * 0.95, 0.55, sin(a) * 0.95) * 0.17 * k, 0.075 * k, g.vary(Color("5b8f4c")), Color("a5cc74"), 0.15, 0.02)
	for i in 10:
		var a := i * 2.4 + 0.5
		var r := 0.105 * sqrt(i + 0.4)
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a))
		var at := out * r * 1.08 + Vector3(0, 0.215 + 0.045 * (i % 3), 0)
		var up := (Vector3.UP + out * 0.45).normalized()
		var down := up.cross(side).normalized()
		f.stick(out * r * 0.9 + Vector3(0, 0.07, 0), at, 0.010, Color("6f9f58"), 5)
		for p in 5:
			var turn := lerpf(-1.15, 1.15, p / 4.0)
			var way := (down * -cos(turn) + side * sin(turn)).normalized()
			if way.dot(out) < 0.0:
				way = (down * cos(turn) + side * sin(turn)).normalized()
			var wide := way.cross(up).normalized()
			f.surf(3, 3, func(u: float, v: float) -> Vector3:
				var w := 0.034 * sin(PI * minf(0.16 + 0.80 * v, 0.95))
				return at + way * 0.125 * v + wide * (u * 2.0 - 1.0) * w + up * (0.020 * sin(v * 2.6) + 0.006 * absf(u * 2.0 - 1.0)),
				func(u: float, v: float, _p: Vector3) -> Color: return Color("fff3c4").lerp(Color("9a7be0") if absf(u - 0.5) > 0.2 else Color("7c5ac8"), smoothstep(0.05, 0.34, v)), false, false)
		f.ball(at + up * 0.012, Vector3(0.018, 0.014, 0.018), Color("f2c94a"), 6, 4)


static func _coconut(g: MeshKit, f: MeshKit, k: float) -> void:
	var top := Vector3(0.22, 2.55, 0.05) * k
	g.tube([Vector3.ZERO, Vector3(-0.02, 0.5, 0) * k, Vector3(0.05, 1.5, 0.02) * k, top], [0.15 * k, 0.10 * k, 0.078 * k, 0.07 * k], func(_u: float, v: float, _p: Vector3) -> Color:
		return Color("b39672").lerp(Color("8f7355"), 0.5 + 0.5 * sin(v * 62.0)), 10, 30)
	for i in 9:
		var a := i * 2.4
		var out := Vector3(cos(a), 0, sin(a))
		var across := Vector3(-sin(a), 0, cos(a))
		var rise := (0.62 - 0.05 * i) * k
		var c := g.vary(Color("5f9f45"), 0.05)
		g.surf(6, 9, func(u: float, v: float) -> Vector3:
			var w := 0.20 * k * pow(sin(PI * clampf(v * 0.86 + 0.11, 0, 1)), 0.7)
			return top + out * (0.02 + 0.88 * v) * k + Vector3(0, rise * sin(v * 2.3) - 0.42 * v * v * k - absf(u - 0.5) * 0.22 * k, 0) + across * (u - 0.5) * 2.0 * w * (1.0 - 0.16 * float(int(v * 9.0) % 2) * absf(u - 0.5) * 2.0),
			func(u: float, v: float, _p: Vector3) -> Color: return c.lerp(Color("cfe07c"), 0.35 * v + 0.35 * float(absf(u - 0.5) < 0.1)).darkened(0.14 * float(int(v * 9.0) % 2) * float(absf(u - 0.5) > 0.2)), false, false,
			func(_u: float, v: float) -> float: return 0.01 + v * v * 0.06)
	for i in 4:
		var a := i * TAU / 4.0 + 0.4
		f.ball(top + Vector3(cos(a) * 0.155, -0.12, sin(a) * 0.155), Vector3(0.095, 0.115, 0.095), Color("a9773f").lerp(Color("9fae4a"), 0.5 * float(i % 2)), 12, 9)


## Stands on stilts, with heads of long leaves that wind round like a screw.
static func _pandanus(g: MeshKit, f: MeshKit, k: float) -> void:
	var fork := Vector3(0, 1.0, 0) * k
	for i in 6:
		var a := i * TAU / 6.0
		g.tube([Vector3(0, 0.62, 0) * k, Vector3(cos(a) * 0.17, 0.34, sin(a) * 0.17) * k, Vector3(cos(a) * 0.31, -0.02, sin(a) * 0.31) * k], [0.042 * k, 0.036 * k, 0.028 * k], Color("a58a6c"), 6, 6)
	g.tube([Vector3(0, 0.45, 0) * k, fork], [0.085 * k, 0.075 * k], Color("a58a6c"), 9, 4)
	for i in 3:
		var a := i * TAU / 3.0 + 0.5
		var head := fork + Vector3(cos(a) * 0.30, 0.55 + 0.17 * i, sin(a) * 0.30) * k
		g.tube([fork - Vector3(0, 0.05, 0), fork + Vector3(cos(a) * 0.2, 0.25, sin(a) * 0.2) * k, head], [0.06 * k, 0.05 * k, 0.045 * k], Color("a58a6c"), 7, 6)
		for j in 13:
			var b := j * 2.4
			var c := g.vary(Color("6f9a4a"), 0.05)
			var out := Vector3(cos(b), 0, sin(b))
			var across := Vector3(-sin(b), 0, cos(b))
			var up := 0.60 - 0.030 * j
			g.surf(2, 6, func(u: float, v: float) -> Vector3:
				return head + out * 0.46 * v * k + Vector3(0, (up * sin(v * 2.2) - 0.30 * v * v) * k - absf(u - 0.5) * -0.03, 0) + across * (u - 0.5) * 0.085 * k * (1.0 - v * 0.85),
				func(_u: float, v: float, _p: Vector3) -> Color: return c.lerp(Color("cfe08a"), 0.45 * v), false, false, func(_u: float, v: float) -> float: return v * v * 0.04)
	for i in 2:
		var a := i * TAU / 3.0 + 0.5
		var at := fork + Vector3(cos(a) * 0.36, 0.40 + 0.17 * i, sin(a) * 0.36)
		f.ball(at, Vector3(0.115, 0.135, 0.115), func(u: float, v: float, _p: Vector3) -> Color:
			return Color("f0923a").lerp(Color("c95a2b"), smoothstep(0.2, 0.9, sin(u * TAU * 7.0) * sin(v * PI * 7.0))), 24, 16, 0.02)


static func _silver_grass(g: MeshKit, f: MeshKit, k: float) -> void:
	for i in int(44 * k):
		var a := i * 2.4
		var r := 0.020 * sqrt(i) * k
		var lean := 0.10 + 0.52 * float(i % 7) / 7.0
		g.blade(Vector3(cos(a) * r, 0.02, sin(a) * r), Vector3(cos(a) * lean, 1.0, sin(a) * lean) * (0.46 + 0.05 * (i % 4)) * k, 0.021, g.vary(Color("9aa57f")), Color("e6e6cf"), 0.45, 0.05)
	for i in 8:
		var a := i * 2.4 + 0.4
		var out := Vector3(cos(a), 0, sin(a))
		var top := out * (0.12 + 0.02 * i) + Vector3(0, 0.80 + 0.03 * (i % 3), 0)
		f.tube([out * 0.04, top * Vector3(0.6, 0.6, 0.6), top], [0.009, 0.008, 0.007], Color("cfc79a"), 5, 5, func(_u: float, v: float) -> float: return v * 0.03)
		f.tube([top, top + out * 0.03 + Vector3(0, 0.10, 0), top + out * 0.09 + Vector3(0, 0.19, 0)], [0.018, 0.030, 0.006], Color("f7f2dc"), 7, 7, func(_u: float, v: float) -> float: return 0.03 + v * 0.02)


## Flowers that are dry while they are still growing. They would rustle if you touched them.
static func _paper_daisy(g: MeshKit, f: MeshKit, k: float) -> void:
	for i in int(24 * k):
		var a := i * 2.4
		var r := 0.050 * sqrt(i) * k
		g.blade(Vector3(cos(a) * r, 0.02, sin(a) * r), Vector3(cos(a) * 0.5, 0.9, sin(a) * 0.5) * 0.30 * k, 0.030 * k, g.vary(Color("93a877")), Color("d0d9a5"), 0.1, 0.02)
	for i in 8:
		var a := i * 2.4 + 0.2
		var r := 0.11 * sqrt(i)
		var top := Vector3(cos(a) * r * 1.15, 0.42 + 0.05 * (i % 3), sin(a) * r * 1.15)
		var c: Color = [Color("f7b7c0"), Color("fbf3e2"), Color("f3cf5a")][i % 3]
		f.stick(Vector3(cos(a) * r, 0.05, sin(a) * r), top, 0.010, Color("93a877"), 5)
		for ring in 3:
			for j in 9:
				var b := j * TAU / 9.0 + ring * 0.35
				var lean := 1.0 - 0.33 * ring
				f.blade(top, Vector3(cos(b) * lean, 0.25 + 0.45 * ring, sin(b) * lean).normalized() * (0.105 - 0.014 * ring), 0.028, c.darkened(0.06 * ring), c.lightened(0.25), 0.0, 0.01)
		f.ball(top + Vector3(0, 0.03, 0), Vector3(0.036, 0.028, 0.036), Color("e2a02e"), 8, 6)


## A round grey bush with pale stars all over it.
static func _coast_rosemary(g: MeshKit, f: MeshKit, k: float) -> void:
	for i in 5:
		var a := i * TAU / 5.0
		g.tube([Vector3.ZERO, Vector3(cos(a) * 0.12, 0.25, sin(a) * 0.12) * k, Vector3(cos(a) * 0.20, 0.5, sin(a) * 0.20) * k], [0.035 * k, 0.028 * k, 0.016 * k], Color("8c7a68"), 6, 5)
	for i in int(80 * k):
		var y := 1.0 - (i + 0.5) / (80 * k) * 1.35
		var ring := sqrt(maxf(0.0, 1.0 - y * y))
		var a := i * 2.4
		var d := Vector3(cos(a) * ring, y, sin(a) * ring)
		g.blade(Vector3(0, 0.50, 0) * k + d * 0.25 * k, d * 0.17 * k + Vector3(0, 0.05, 0), 0.038 * k, g.vary(Color("7f967c"), 0.05), Color("cdd8bd"), 0.0, 0.02)
	g.ball(Vector3(0, 0.49, 0) * k, Vector3(0.29, 0.29, 0.29) * k, Color("66805f"), 14, 10, 0.05)
	for i in 20:
		var y := 0.95 - i * 0.055
		var ring := sqrt(maxf(0.0, 1.0 - y * y))
		var a := i * 2.4 + 0.8
		f.daisy(Vector3(0, 0.50, 0) + Vector3(cos(a) * ring, y, sin(a) * ring) * 0.42, 0.055, Color("fbf6ff"), Color("b79ad2"), 5)


## A low open bush, and where its flowers were, split brown husks with white coming out of them.
static func _cotton(g: MeshKit, f: MeshKit, k: float) -> void:
	for i in 7:
		var a := i * 2.4
		var r := 0.10 + 0.032 * i
		var top := Vector3(cos(a) * r, 0.72 - 0.050 * i, sin(a) * r)
		var bend := Vector3(cos(a) * r * 0.35, top.y * 0.5, sin(a) * r * 0.35)
		g.tube([Vector3.ZERO, bend * k, top * k], [0.022 * k, 0.017 * k, 0.010 * k], Color("8a5f48"), 5, 5)
		for j in 5:
			var b := a + (j - 2) * 1.15
			var at := bend.lerp(top, 0.18 * j) * k
			var c := g.vary(Color("6f9a50"), 0.05)
			for lobe in 3:  # A leaf like a hand with three fingers.
				var way := b + (lobe - 1) * 0.62
				g.blade(at, Vector3(cos(way), 0.34, sin(way)) * (0.21 if lobe == 1 else 0.16) * k, 0.052 * k, c, c.lerp(Color("cfdc94"), 0.5), 0.18, 0.02)
		for s in 4:
			var b := s * TAU / 4.0 + a
			f.blade(top - Vector3(0, 0.012, 0), Vector3(cos(b), 0.35, sin(b)) * 0.075, 0.030, Color("8f6545"), Color("b98a5e"), 0.1, 0.02)
			f.ball(top + Vector3(cos(b + 0.4) * 0.030, 0.040, sin(b + 0.4) * 0.030), Vector3(0.042, 0.040, 0.042), Color("fbf8ee"), 8, 5, 0.03)
		f.ball(top + Vector3(0, 0.068, 0), Vector3(0.036, 0.030, 0.036), Color("fffdf6"), 7, 4, 0.03)


## Thin thorny branches and limes like little pickles.
static func _finger_lime(g: MeshKit, f: MeshKit, k: float) -> void:
	g.tube([Vector3.ZERO, Vector3(0.03, 0.45, 0) * k, Vector3(-0.02, 1.0, 0.02) * k], [0.055 * k, 0.042 * k, 0.02 * k], Color("7f7458"), 7, 6)
	for i in 9:
		var a := i * 2.4
		var y := (0.38 + 0.09 * i) * k
		var tip := Vector3(cos(a) * (0.42 - 0.022 * i), y / k + 0.20, sin(a) * (0.42 - 0.022 * i)) * k
		var from := Vector3(0.01, y, 0.01)
		g.tube([from, from.lerp(tip, 0.5) + Vector3(0, 0.04, 0), tip], [0.018 * k, 0.014 * k, 0.007 * k], Color("7f7458"), 5, 5)
		for j in 8:
			var at := from.lerp(tip, 0.25 + 0.1 * j)
			g.ball(at + Vector3(sin(j * 2.4 + i) * 0.07, 0.05 + 0.03 * cos(j * 2.0), cos(j * 2.4 + i) * 0.07) * k, Vector3(0.058, 0.026, 0.046) * k, g.vary(Color("4f8a48"), 0.05), 7, 5)
	for i in 10:
		var a := i * 2.4 + 0.2
		var at := Vector3(cos(a) * (0.33 - 0.012 * i), 0.55 + 0.07 * i, sin(a) * (0.33 - 0.012 * i))
		var c: Color = [Color("a8c94a"), Color("d86a72"), Color("7faa3f")][i % 3]
		f.tube([at, at + Vector3(0.01, -0.08, 0), at + Vector3(0.025, -0.165, 0.01)], [0.018, 0.034, 0.012], c, 9, 9)


## A crooked trunk, saw-edged leaves, and flowers like bottle brushes that stand on it all year.
static func _banksia(g: MeshKit, f: MeshKit, k: float) -> void:
	g.tube([Vector3.ZERO, Vector3(0.10, 0.55, 0.02) * k, Vector3(-0.04, 1.05, 0) * k, Vector3(0.05, 1.5, 0.03) * k], [0.115 * k, 0.09 * k, 0.07 * k, 0.045 * k], Color("8f7a68"), 9, 12)
	var heads := []
	for i in 6:
		var a := i * 2.4
		var head := Vector3(cos(a) * (0.44 - 0.03 * i), 1.42 + 0.13 * i, sin(a) * (0.44 - 0.03 * i)) * k
		heads.append(head)
		g.tube([Vector3(0, 0.95 + 0.07 * i, 0) * k, head * Vector3(0.6, 0.93, 0.6), head], [0.045 * k, 0.034 * k, 0.020 * k], Color("8f7a68"), 6, 5)
		for j in 14:
			var b := j * 2.4
			var y := 0.15 + 0.06 * j
			var d := Vector3(cos(b), y - 0.2, sin(b)).normalized()
			g.blade(head - Vector3(0, 0.03, 0), d * 0.27 * k, 0.040 * k, g.vary(Color("66865a"), 0.05), Color("b9c79a"), 0.05, 0.03)
	for i in 5:
		var at: Vector3 = heads[i] / k
		f.ball(at + Vector3(0, 0.13, 0), Vector3(0.068, 0.135, 0.068), func(u: float, v: float, _p: Vector3) -> Color:
			return Color("f0b93a").lerp(Color("d9792b"), 0.5 + 0.5 * sin(v * 44.0) * cos(u * TAU * 10.0)), 20, 16, 0.02)


## A black trunk with a fountain of thin leaves, and once in a long while one tall spike.
static func _grass_tree(g: MeshKit, f: MeshKit, k: float) -> void:
	g.tube([Vector3.ZERO, Vector3(0.02, 0.30, 0) * k, Vector3(0, 0.56, 0) * k], [0.16 * k, 0.13 * k, 0.12 * k], func(_u: float, v: float, _p: Vector3) -> Color:
		return Color("3f3533").lerp(Color("6a5348"), 0.5 + 0.5 * sin(v * 50.0)), 11, 16)
	for i in int(110 * k):
		var a := i * 2.4
		var y := 0.95 - 1.05 * float(i) / (110.0 * k)
		var d := Vector3(cos(a) * sqrt(maxf(0.08, 1.0 - y * y)), y, sin(a) * sqrt(maxf(0.08, 1.0 - y * y)))
		g.blade(Vector3(0, 0.56, 0) * k, d * 0.60 * k, 0.012, g.vary(Color("6f9448")), Color("c3d68a"), 0.12, 0.05)
	f.tube([Vector3(0, 0.6, 0), Vector3(0.01, 1.1, 0), Vector3(0, 1.35, 0)], [0.026, 0.024, 0.024], Color("8a7a4a"), 7, 4)
	f.tube([Vector3(0, 1.28, 0), Vector3(0.01, 1.75, 0), Vector3(0.02, 2.18, 0)], [0.048, 0.056, 0.018], func(u: float, v: float, _p: Vector3) -> Color:
		return Color("fbf3d6").lerp(Color("b98f4a"), smoothstep(0.2, 0.9, sin(u * TAU * 6.0) * sin(v * 70.0))), 14, 34)
