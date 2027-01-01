extends RefCounted
## The penguins of the ice and the cold islands: Adélie, chinstrap and gentoo, which sweep the ground with a long stiff tail, and a
## crested rockhopper and a tall king, which don't. They carry pebbles about. "swim" has the water's surface at y = 0.

const KINDS := [
	{"id": "adelie", "name": "Adélie", "tall": 1.0, "wide": 1.0, "back": "2f313c", "head": "26262e", "bill": "5a3630", "low": "6a4038", "eye": "33262a", "feet": "d8a79a", "tail": 0.150},
	{"id": "chinstrap", "name": "Chinstrap", "tall": 0.98, "wide": 0.94, "back": "3c404b", "head": "292a33", "bill": "2c2a30", "low": "2c2a30", "eye": "7d5434", "feet": "d9a596", "tail": 0.145},
	{"id": "gentoo", "name": "Gentoo", "tall": 1.09, "wide": 1.02, "back": "3a3c46", "head": "2b2b34", "bill": "d9743a", "low": "d9743a", "eye": "4a3428", "feet": "dd8a4c", "tail": 0.165},
	{"id": "rockhopper", "name": "Rockhopper", "tall": 0.83, "wide": 0.92, "back": "414652", "head": "2b2b33", "bill": "b5563a", "low": "b5563a", "eye": "8a463e", "feet": "d9a79c", "tail": 0.085},
	{"id": "king", "name": "King", "tall": 1.30, "wide": 1.10, "back": "7b8794", "head": "26252c", "bill": "2a282e", "low": "d98350", "eye": "4d3a2c", "feet": "37343a", "tail": 0.075},
]
const ABOUT := {"size": 0.62, "coat": "feather", "speed": 0.38, "stride": 0.20, "gait": "waddle", "reach": 0.5, "hidden": ["pebble", "stone"],
	"face": {"yaw": 0.76, "top": 0.12}}
const WHITE := Color("f4efe4")
const GOLD := Color("e6b84a")
const CALM := -2.51  ## For kit.glow: without the clay specks, which look like dirt on white.
const TOP := 0.455  ## Where the neck meets the head, before it is stretched.
const BOW := 1.42  ## How far over it goes to put a pebble down, and how much further its head does.
const NOD := 0.78


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var h: float = k.tall
	var w: float = k.wide
	var which: String = k.id
	var back := Color(k.back)
	var dark := Color(k.head)
	var feet := Color(k.feet)
	var m := a.kit
	m.glow = CALM
	var up := func(list: Array) -> Array: return list.map(func(p: Vector3) -> Vector3: return Vector3(p.x * w, p.y * h, p.z * w))
	var wide := func(list: Array) -> Array: return list.map(func(r: Variant) -> Variant: return r * w)
	# Upright, all chest and belly, and widest low down.
	a.joint("body", Vector3(0, 0.10 * h, 0))
	a.joint("head", Vector3(0, (TOP - 0.025) * h, 0), "body")
	a.share("body", "head", func(p: Vector3) -> float: return 0.92 * smoothstep(0.345, 0.480, p.y / h))
	var collar := {"adelie": 0.415, "gentoo": 0.440, "rockhopper": 0.425, "king": 0.455}
	var slim := 0.90 if which == "king" else 1.0
	a.loft(up.call([Vector3(0, 0.060, -0.045), Vector3(0, 0.125, -0.016), Vector3(0, 0.225, 0.006), Vector3(0, 0.335, 0.004), Vector3(0, 0.420, -0.010), Vector3(0, 0.505, -0.010)]),
			wide.call([Vector3(0.066, 0.052, 0.060), Vector3(0.108, 0.082, 0.098), Vector3(0.119 * slim, 0.094, 0.116), Vector3(0.102 * slim, 0.088, 0.100), Vector3(0.076, 0.071, 0.073), Vector3(0.062, 0.058, 0.058)]),
			func(u: float, v: float, p: Vector3) -> Color:
				var b := Figure.up_of(u)
				var y := p.y / h
				var c := WHITE.lerp(back, smoothstep(-0.16, 0.10, b))
				if which == "king":
					c = c.lerp(dark, smoothstep(0.17, 0.05, absf(b + 0.05)) * smoothstep(0.14, 0.22, y))
					c = c.lerp(GOLD.lerp(Color("e58a34"), smoothstep(0.38, 0.45, y)), smoothstep(0.34, 0.435, y) * smoothstep(-0.10, -0.45, b))
				else:
					c = c.lerp(dark, smoothstep(0.38, 0.46, y) * smoothstep(-0.12, 0.10, b))
				if collar.has(which):  # The black of the throat ends in a shallow point.
					c = c.lerp(dark, smoothstep(collar[which] - 0.014, collar[which] + 0.014, y + 0.030 * (1.0 + b) - 0.012))
				return c.darkened(0.05 * smoothstep(0.7, 1.0, b) + 0.03 * maxf(0.0, sin(v * 60.0)) * smoothstep(0.0, 0.4, b)), 16, 12)
	# Head.
	a.on("head")
	m.glow = Figure.FACE
	var big := 1.03 if which == "king" else (1.02 if which == "rockhopper" else 1.0)
	var at := func(x: float, y: float, z: float) -> Vector3: return Vector3(x * big, TOP * h + (y - TOP) * big, z * big)
	a.loft([at.call(0, 0.510, -0.034), at.call(0, 0.521, 0.000), at.call(0, 0.516, 0.046), at.call(0, 0.508, 0.076)],
			[Vector3(0.050, 0.047, 0.046) * big, Vector3(0.063, 0.058, 0.060) * big, Vector3(0.042, 0.036, 0.040) * big, Vector3(0.022, 0.017, 0.020) * big],
			func(u: float, v: float, p: Vector3) -> Color:
				var b := Figure.up_of(u)
				match which:
					"chinstrap":  # A black cap, down to just over the eye.
						return WHITE.lerp(dark, smoothstep(0.28, 0.52, b + 0.55 * smoothstep(0.35, 0.0, v) - 0.10 * smoothstep(0.5, 1.0, v)))
					"gentoo":  # White from eye to eye, over the top.
						var z := p.z / big
						return dark.lerp(WHITE, smoothstep(0.026, 0.012, absf(z - 0.014 + 0.016 * b)) * smoothstep(0.42, 0.60, b))
				return dark, 16, 11)
	var long: float = {"adelie": 0.122, "chinstrap": 0.130, "gentoo": 0.142, "rockhopper": 0.132, "king": 0.176}[which]
	var deep: float = {"adelie": 0.90, "chinstrap": 0.92, "gentoo": 0.90, "rockhopper": 1.25, "king": 0.78}[which]
	var droop := 0.016 if which == "king" else 0.008
	var bill := Color(k.bill)
	a.loft([at.call(0, 0.509, 0.064), at.call(0, 0.508, lerpf(0.064, long, 0.55)), at.call(0, 0.508 - droop, long)],
			[Vector3(0.0165, 0.0155, 0.004) * deep, Vector3(0.0120, 0.0110, 0.003) * deep, Vector3(0.0050, 0.0055, 0.003) * deep],
			func(u: float, v: float, _p: Vector3) -> Color: return bill.lerp(dark, 0.9 * smoothstep(0.55, 0.85, Figure.up_of(u)) * smoothstep(0.95, 0.7, v)) if which == "gentoo" else bill.lerp(dark, 0.7 * smoothstep(0.5, 0.0, v)) if which == "adelie" else bill, 8, 4)
	a.joint("jaw", at.call(0, 0.504, 0.050), "head")
	var low := Color(k.low)
	a.loft([at.call(0, 0.504, 0.060), at.call(0, 0.502, lerpf(0.064, long, 0.50)), at.call(0, 0.505 - droop, long * 0.955)],
			[Vector3(0.0150, 0.004, 0.0120) * deep, Vector3(0.0110, 0.003, 0.0080) * deep, Vector3(0.0040, 0.002, 0.0030) * deep],
			func(_u: float, v: float, _p: Vector3) -> Color: return low.lerp(dark, 0.9 * maxf(smoothstep(0.85, 0.95, v), smoothstep(0.12, 0.0, v))) if which == "king" else low, 6, 4)
	a.on("head")
	var eye: Vector3 = at.call(0.0445, 0.5310, 0.0255)
	for s: float in [-1.0, 1.0]:
		a.on("head")
		if which == "king":  # The gold patch behind the ear, narrowing as it runs down towards the chest.
			var patch := []
			for i in 5:
				var t := i / 4.0
				var angle := lerpf(1.88, 1.10, t)
				var y := lerpf(0.533, 0.447, t)
				var r: float = lerpf(0.0625, 0.0585, t) * (1.0 - 0.10 * smoothstep(0.55, 0.0, t))
				patch.append(at.call(s * sin(angle) * r, y, cos(angle) * r * 0.95 - 0.004))
			a.loft(patch, [0.009, 0.0165, 0.0140, 0.0100, 0.0070], func(_u: float, v: float, _p: Vector3) -> Color: return Color("e8953c").lerp(GOLD, v), 8, 8)
		elif which == "rockhopper":  # A yellow brow that ends in loose plumes behind the eye.
			var gold := Color("e2c552")
			m.tube([at.call(s * 0.022, 0.533, 0.068), at.call(s * 0.043, 0.5475, 0.036), at.call(s * 0.060, 0.5500, -0.002), at.call(s * 0.070, 0.5430, -0.034)], [0.0036, 0.0056, 0.0072, 0.0056], gold, 5, 5)
			for i in 2:
				m.tube([at.call(s * 0.058, 0.549 - 0.003 * i, 0.000), at.call(s * (0.078 + 0.009 * i), 0.548 - 0.010 * i, -0.030 + 0.006 * i), at.call(s * (0.094 + 0.006 * i), 0.518 - 0.020 * i, -0.056 + 0.016 * i)], [0.0062, 0.0062, 0.0016], gold.lightened(0.08 * i), 5, 3)
	if which == "chinstrap":  # The strap.
		var strap := []
		for i in 9:
			var angle := lerpf(-1.95, 1.95, i / 8.0)
			strap.append(at.call(sin(angle) * 0.0640, 0.468 + 0.037 * (1.0 - cos(angle)), -0.009 + 0.0580 * cos(angle)))
		m.tube(strap, [0.0024, 0.0028, 0.0030, 0.0030, 0.0030, 0.0030, 0.0030, 0.0028, 0.0024], dark, 5, 16)
	if which == "rockhopper":  # Black quills standing up on the crown.
		for i in 3:
			var x := (i - 1) * 0.020
			m.tube([at.call(x, 0.564 - absf(x) * 0.25, 0.012), at.call(x * 1.3, 0.590 - absf(x) * 0.6, -0.024), at.call(x * 1.5, 0.587 - absf(x) * 0.8, -0.056)], [0.0125, 0.0100, 0.0018], dark, 5, 3)
	# On two of them the lids are the white ring that they are known by.
	Face.eyes(a, eye, 0.0190 * big, {"lid": WHITE if which in ["adelie", "gentoo"] else dark.lightened(0.10), "iris": Color(k.eye), "yaw": ABOUT.face.yaw, "pupil": 0.62})
	m.glow = CALM
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		# Flippers: stiff narrow blades, dark outside and white within, with a white hind edge.
		var fin := up.call([Vector3(s * 0.082, 0.388, 0.000), Vector3(s * 0.119, 0.330, 0.000), Vector3(s * 0.142, 0.240, -0.006), Vector3(s * 0.150, 0.150, -0.022)]) as Array
		a.joint("fin_" + side, fin[0], "body")
		a.loft(fin, wide.call([Vector2(0.027, 0.018), Vector2(0.036, 0.0105), Vector2(0.032, 0.0080), Vector2(0.012, 0.0050)]),
				func(u: float, _v: float, _p: Vector3) -> Color:
					var outer := Figure.up_of(u) * -s
					var c := WHITE.lerp(back if which != "king" else dark.lerp(back, 0.35), smoothstep(-0.30, 0.10, outer))
					return c.lerp(WHITE, 0.85 * smoothstep(0.80, 0.95, -sin(u * TAU))), 9, 7, Vector3.BACK)
		# Short legs, set far back and under it, and broad webbed feet.
		var ankle := Vector3(s * 0.052 * w, 0.026, 0.004)
		a.joint("leg_" + side, Vector3(s * 0.050 * w, 0.100 * h, -0.006), "all")
		m.ball(Vector3(s * 0.050 * w, 0.074, -0.008), Vector3(0.036, 0.050, 0.043) * w, WHITE if which != "king" else WHITE.lerp(back, 0.2), 8, 5)
		var out := Vector3(s * 0.26, 0, 1).normalized()
		var across := Vector3(out.z, 0, -out.x)
		m.surf(12, 4, func(u: float, v: float) -> Vector3:
			var x := cos(u * TAU)
			var toe := absf(cos(x * PI))
			var reach := 0.098 * (0.94 - 0.10 * x * x) * lerpf(1.0, 0.84 + 0.16 * toe, v)
			var broad := lerpf(0.016, 0.043, sqrt(v))
			return ankle + (out * (v * reach - 0.026) + across * x * broad) * w + Vector3(0, -0.013 * v - 0.004 + sin(u * TAU) * lerpf(0.014, 0.006, v) * (0.02 if v > 0.99 or v < 0.01 else 1.0), 0),
			func(u: float, v: float, _p: Vector3) -> Color: return feet.darkened(0.12 * absf(sin(cos(u * TAU) * PI)) * v + 0.55 * smoothstep(0.85, 1.0, v) * smoothstep(0.75, 1.0, absf(cos(cos(u * TAU) * PI)))), true)
	# Tail.
	var root := Vector3(0, 0.082 * h, -0.070 * w)
	a.joint("tail", root, "body")
	var far: float = k.tail
	var tip := root + Vector3(0, -root.y + 0.012 + maxf(0.0, 0.11 - far) * 0.35, -far * 0.78)
	a.loft([root + Vector3(0, 0.012, 0.030), root.lerp(tip, 0.45), tip], [Vector2(0.040, 0.024), Vector2(0.034, 0.011), Vector2(0.016, 0.004)], back.lerp(dark, 0.5), 8, 4)
	# The pebble it carries, and the same one when it is down.
	var stone := Color("a79a90")
	var held: Vector3 = at.call(0, 0.500 - droop, long + 0.004)
	a.joint("pebble", held, "head")
	m.ball(held, Vector3(0.0175, 0.0140, 0.0160), stone, 7, 4, 0.06)
	# Where the bill comes to when it bows.
	var hinge := Vector3(0, (TOP - 0.025) * h, 0)
	var reach := (Basis(Vector3.RIGHT, BOW) * (hinge - Vector3(0, 0.10 * h, 0) + Basis(Vector3.RIGHT, NOD) * (held - hinge))).z
	a.joint("stone", Vector3(0, 0.0, reach), "all")
	m.ball(Vector3(0, 0.012, reach), Vector3(0.0175, 0.0140, 0.0160), stone, 7, 4, 0.06)


static func act(a: Animal, what: String, t: float) -> void:
	var h: float = KINDS[a.kind].tall
	match what:
		"go":  # Rolls from foot to foot with its flippers held out for balance.
			a.usual(what, t)
			var side := sin(a.way / ABOUT.stride * TAU)
			a.tilt("body", Vector3(0.07, 0.10 * side, 0))
			a.tilt("head", Vector3(0, -0.10 * side, -0.09 * side))
			_fins(a, 0.42 + 0.10 * side, 0.42 - 0.10 * side, -0.10)
		"run":  # On its belly over the ice, rowing with its flippers.
			_flat(a, 1.0, h)
			a.slide("all", Vector3(0, 0.004 * absf(sin(a.clock * 9.0)), 0))
			var row := sin(a.clock * 9.0)
			_fins(a, 0.75 + 0.18 * row, 0.75 + 0.18 * row, 0.35 * cos(a.clock * 9.0))
			for i in 2:
				a.tilt("leg_l" if i == 0 else "leg_r", Vector3(0.22 * sin(a.clock * 9.0 + i * PI), 0, 0))
		"swim":  # Low in the water, flying under it with its flippers.
			_flat(a, 1.0, h)
			a.slide("all", Vector3(0, -0.150 + 0.008 * sin(a.clock * 2.0), 0))
			var beat := sin(a.clock * 7.0)
			_fins(a, 0.95 + 0.40 * beat, 0.95 + 0.40 * beat, 0.0)
			a.glance("head", 0.2, 2.5, 0.0)
		"habit":  # Bows with a pebble, sets it down, considers it, and picks it up to put it down better.
			a.breathe()
			var s := fposmod(t, 6.0)
			var bow := Animal.during(s, 0.6, 2.2, 0.6) + Animal.during(s, 3.9, 5.3, 0.6)
			var down := s > 1.35 and s < 4.65
			_bow(a, bow)
			var muse := Animal.during(s, 2.2, 3.9, 0.3)
			a.tilt("head", Vector3(0.62, 0, 0.28 * signf(sin(s * 3.6)) * smoothstep(0.0, 0.5, absf(sin(s * 3.6)))) * muse)
			_fins(a, 0.12 + 0.3 * bow, 0.12 + 0.3 * bow, 0.0)
			if KINDS[a.kind].id == "king":  # It builds no nest, so it carries no pebble. It bows all the same.
				pass
			elif down:
				a.show_part("stone")
			else:
				a.show_part("pebble")
		"gentle":  # Walks up to you, bows, and leaves you the pebble.
			a.breathe()
			var come := smoothstep(0.0, 0.8, t) * smoothstep(3.8, 3.1, t)
			var step := sin(t * 15.0) * (Animal.during(t, 0.05, 0.85, 0.15) + Animal.during(t, 3.05, 3.8, 0.15))
			a.slide("all", Vector3(0, 0.004 * absf(step), 0.10 * come))
			a.tilt("all", Vector3(0, 0, 0.11 * step))
			a.slide("leg_l", Vector3(0, 0.014 * maxf(0.0, step), 0))
			a.slide("leg_r", Vector3(0, 0.014 * maxf(0.0, -step), 0))
			var bow := Animal.during(t, 0.85, 2.55, 0.6)
			_bow(a, bow)
			_fins(a, 0.12 + 0.35 * bow, 0.12 + 0.35 * bow, 0.0)
			a.watch("head", 0.8 * Animal.during(t, 2.4, 3.7, 0.4))
			if KINDS[a.kind].id == "king":
				pass
			elif t < 1.65:
				a.show_part("pebble")
			else:  # It stays where it was put while the bird steps back.
				a.show_part("stone")
				a.slide("stone", Vector3(0, 0, 0.10 * (1.0 - come)))
		"sleep":  # Flat on its belly, bill on the ice.
			a.shut = true
			_flat(a, 1.0, h)
			a.breathe("body", 0.022, 0.22)
			a.tilt("head", Vector3(0.62, 0.35, 0))
			_fins(a, 0.10, 0.10, 0.0)
		_:
			a.usual(what, t)
			var fuss := Animal.during(fposmod(a.clock, 7.3), 1.0, 2.0, 0.3)  # Every so often it lifts its flippers and lets them drop.
			_fins(a, 0.04 + 0.55 * fuss, 0.04 + 0.55 * fuss, 0.0)
			a.tilt("tail", Vector3(0, 0.25 * fuss * sin(a.clock * 22.0), 0))


## Flippers away from its sides, `l` and `r`, and swung forward.
static func _fins(a: Animal, l: float, r: float, forward: float) -> void:
	a.tilt("fin_l", Vector3(-forward, 0, -l))
	a.tilt("fin_r", Vector3(-forward, 0, r))


## Right down until the end of its bill is on the ground.
static func _bow(a: Animal, k: float) -> void:
	a.tilt("body", Vector3(BOW, 0, 0) * k)
	a.tilt("head", Vector3(NOD, 0, 0) * k)
	a.tilt("tail", Vector3(-0.55, 0, 0) * k)


## On its belly, head up and looking where it goes, feet out behind.
static func _flat(a: Animal, k: float, h: float) -> void:
	a.tilt("body", Vector3(1.42, 0, 0) * k)
	a.slide("body", Vector3(0, 0.116 - 0.10 * h, -0.12) * k)
	a.tilt("head", Vector3(-1.05, 0, 0) * k)
	a.tilt("tail", Vector3(-0.72, 0, 0) * k)
	for leg: String in ["leg_l", "leg_r"]:
		a.tilt(leg, Vector3(2.15, 0, 0) * k)
		a.slide(leg, Vector3(0, 0.056 - 0.10 * h, -0.075) * k)
