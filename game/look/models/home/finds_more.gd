extends RefCounted
## More of what the sea brought: eleven of the finds in look/models/home/finds.gd, which calls draw() here for them, and the two
## small things a ferry crab has about: a ticket punch and a tin.
##
## `of` is {part: material}, "" for a part that is still missing. It may also hold "polish": "wax" for metal that was rubbed
## bright, "open": true for the find opened up so that its works are seen, and "still": false to leave out what moves at home,
## and "calm": true for a globe with no snow in the air.
## Those pieces are drawn round their own pivot by the functions named after them, and stand at the *_AT below.

const Kitchenware := preload("res://look/models/home/kitchen.gd")

const TALL := {"washed_bell": 0.34, "washed_trumpet": 0.39, "washed_board": 0.75, "washed_lamp": 0.55, "ticket_punch": 0.07, "tin_box": 0.12}
const FLOWER_AT := {"diver_boots": [Vector3(-0.081, 0.320, -0.030), Vector3(0.081, 0.320, -0.030)]}  ## Where a stem stands in each.
const HAND_AT := Vector3(0, 0.196, 0.0545)  ## The middle of the weather glass's face, which leans back by FACE_LEAN.
const FACE_LEAN := 0.22  ## Give the hand's node rotation Vector3(-FACE_LEAN, 0, turn).
const SAYS := {"storm": 1.15, "cloud": 0.0, "sun": -1.15}  ## How far the hand is turned to point at each.
const NEEDLE_AT := Vector3(0, 0.166, 0)  ## The needle lies flat and points away from the front. It turns about y.
const CRANK_AT := Vector3(0.163, 0.105, 0)  ## The handle turns about x. At rest it points up.

const RADIO_SIZE := 1.25  ## It is drawn as large as a real one, and that is hard to make out from where the player looks.
const LIGHT_AT := Vector3(0.082, 0.158, 0.0585) * RADIO_SIZE  ## The radio's light, on its front.

const BRASS := Color("d9a441")
const COPPER := Color("d0733c")
const DARK := Color("2a2730")
const SEA_GLASS := Color("8fd8c8")
const SHINE := Color("f4fffb")
const HONEY := Color("eda62f")
const PEARL := Color("fbe3d6")
const ROSE := Color("eaa79b")
const REED := Color("d79b35")
const ROPE := Color("eeddb6")
const GRASS := Color("7f9a3e")
const PLANK := Color("a5764a")
const DRIFT := Color("d3c4a8")
const CREAM := Color("f8ecd0")
const TEAL := Color("1f7480")


## Draws one of them into `m`.
static func draw(m: MeshKit, id: String, of: Dictionary) -> void:
	m.keep_shape = true
	m.part(1, "set")
	match id:
		"diver_boots": _boots(m, of)
		"sea_globe": _globe(m, of)
		"musical_box": _musical_box(m, of)
		"weather_glass": _weather_glass(m, of)
		"concertina": _concertina(m, of)
		"ship_compass": _compass(m, of)
		"washed_radio": _place(m, Transform3D(Basis.from_scale(Vector3.ONE * RADIO_SIZE), Vector3.ZERO), func() -> void: _radio(m, of))
		"washed_bell": _bell(m, of)
		"washed_trumpet": _trumpet(m, of)
		"washed_board": _board(m, of)
		"washed_lamp": _lamp(m, of)
		"ship_anchor": _anchor(m, of)
		"figurehead":  # As large as the ground it stands on lets it be, with both claws out.
			var was := m.xf
			m.xf = was.scaled_local(Vector3.ONE * 0.865)
			_figurehead(m, of)
			m.xf = was
		"ticket_punch": _punch(m, of)
		"tin_box": _tin(m, of)
	m.stuff = ""


# --- Small parts ------------------------------------------------------------------------------------------------------


## The colour of a metal, and sets the kit to it: a little tired as it came out of the sea, or rubbed bright.
static func _metal(m: MeshKit, color: Color, of: Dictionary) -> Color:
	if of.get("polish", "") == "wax":
		m.stuff = "eye"
		return color.lerp(Color(1.0, 0.86, 0.50) if color.g > 0.55 else Color(1.0, 0.62, 0.38), 0.42)
	m.stuff = "smooth"
	return color.lerp(Color("6f5a44"), 0.20)


## The same for something large: where the sea was longest it has gone green, unless it was rubbed bright.
static func _aged(m: MeshKit, color: Color, of: Dictionary, size := 26.0) -> Callable:
	var c := _metal(m, color, of)
	var bright: bool = of.get("polish", "") == "wax"
	return func(_u: float, _v: float, p: Vector3) -> Color:
		var spot := sin(p.x * size + 1.0) * sin(p.y * size * 0.8 + 2.0 * sin(p.z * size * 0.5)) + 0.5 * sin(p.z * size * 1.3 + p.x * size * 0.6)
		return c if bright else c.lerp(Color("7fa58a"), 0.50 * smoothstep(0.65, 1.25, spot))


static func _place(m: MeshKit, at: Transform3D, what: Callable) -> void:
	var was := m.xf
	m.xf = was * at
	what.call()
	m.xf = was


static func _line(m: MeshKit, path: Array, thick: float, color: Variant, sides := 6, along := 0) -> void:
	m.tube(path, path.map(func(_p: Vector3) -> float: return thick), color, sides, along)


static func _sides(n: Vector3) -> Array:
	var s := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.BACK).normalized()
	return [s, s.cross(n).normalized()]


static func _ring(m: MeshKit, at: Vector3, n: Vector3, r: float, thick: float, color: Variant, sides := 7, round_ := 28) -> void:
	var b := _sides(n)
	m.surf(sides, round_, func(u: float, v: float) -> Vector3:
		var out: Vector3 = b[0] * cos(v * TAU) + b[1] * sin(v * TAU)
		return at + out * (r + thick * cos(u * TAU)) + n * thick * sin(u * TAU), color, true)


## A line that goes once round something and meets itself. `on` gives where it is at each angle.
static func _loop(m: MeshKit, on: Callable, thick: float, color: Color, sides := 6, round_ := 22) -> void:
	var middle: Vector3 = (on.call(0.0) + on.call(PI * 0.5) + on.call(PI) + on.call(PI * 1.5)) * 0.25
	m.surf(sides, round_, func(u: float, v: float) -> Vector3:
		var a := fposmod(v, 1.0) * TAU
		var at: Vector3 = on.call(a)
		var d: Vector3 = (on.call(a + 0.05) - on.call(a - 0.05)).normalized()
		var out := (at - middle)
		out = (out - d * out.dot(d)).normalized()
		return at + (out * cos(u * TAU) + out.cross(d) * sin(u * TAU)) * thick, color, true)


## A round plate looking along `n`, a little higher in its middle.
static func _disc(m: MeshKit, at: Vector3, n: Vector3, r: float, dome: float, color: Variant, round_ := 24, rows := 3) -> void:
	var b := _sides(n)
	m.surf(round_, rows, func(u: float, v: float) -> Vector3: return at + (b[0] * cos(u * TAU) + b[1] * sin(u * TAU)) * r * (1.0 - v) + n * dome * (1.0 - pow(1.0 - v, 2.0)), color, true, true)


## A plate with teeth, flat on its back at the kit's own place and looking up.
static func _gear(m: MeshKit, at: Vector3, r: float, teeth: int, thick: float, color: Color) -> void:
	for row: Array in [[[r, 0.0], [r, thick]], [[r, thick], [r * 0.30, thick * 1.05]]]:  # In two, for a sharp edge.
		m.surf(teeth * 4, 1, func(u: float, v: float) -> Vector3:
			var i := roundi(u * teeth * 4)
			var p: Array = row[roundi(v)]
			var out: float = p[0] * (0.86 if i % 4 < 2 and p[0] == r else 1.0)
			return at + Vector3(cos(u * TAU) * out, p[1], sin(u * TAU) * out), color if row[0][1] == 0.0 else color.lightened(0.08), true)
	m.ball(at + Vector3(0, thick, 0), Vector3(r * 0.26, thick * 0.9, r * 0.26), color.lightened(0.22), 8, 4)


## What ties or carries: rope is thick and twisted, reeds lie flat and golden, long grass is a thin green plait, and copper is a bar.
static func _cord(m: MeshKit, path: Array, thick: float, what: String, of: Dictionary, out := Vector3.BACK, along := 16) -> void:
	match what:
		"rope", "fibre":
			m.stuff = "rope" if what == "rope" else "straw"
			var color: Color = ROPE if what == "rope" else GRASS
			var strands := 2
			var curve := _curve(path, along if thick < 0.0070 else roundi(along * 1.6))
			var turns := along * 0.42
			for k in strands:
				var way := []
				for i in curve.size():
					var d: Vector3 = (curve[mini(i + 1, curve.size() - 1)] - curve[maxi(i - 1, 0)]).normalized()
					var b := _sides(d)
					var a := float(i) / (curve.size() - 1) * turns * TAU + k * TAU / strands
					way.append(curve[i] + (b[0] * cos(a) + b[1] * sin(a)) * thick * (0.62 if what == "rope" else 0.55))
				_line(m, way, thick * (0.72 if what == "rope" else 0.62), color.darkened(0.16) if k == 0 else color.lightened(0.10 * k), 4 if thick < 0.0070 else 5, curve.size() - 1)
		"reeds":  # Three flat blades side by side.
			m.stuff = "straw"
			var curve := _curve(path, along)
			for k in 3:
				m.surf(4 if thick > 0.0070 else 3, curve.size() - 1, func(u: float, v: float) -> Vector3:
					var i := roundi(v * (curve.size() - 1))
					var d: Vector3 = (curve[mini(i + 1, curve.size() - 1)] - curve[maxi(i - 1, 0)]).normalized()
					var side := d.cross(out).normalized()
					var a := u * TAU
					return curve[i] + side * thick * ((k - 1) * 1.25 + cos(a) * 0.72) + side.cross(d) * thick * sin(a) * 0.55, [REED.darkened(0.14), REED.lightened(0.22), REED][k], true)
		_:
			_line(m, path, thick, _metal(m, COPPER, of).lightened(0.06), 7, along)
	m.stuff = ""


## Points along a path, evenly.
static func _curve(path: Array, count: int) -> Array:
	var m := path.size() - 1
	return range(count + 1).map(func(k: int) -> Vector3:
		var x := float(k) / count * m
		var i := mini(int(x), m - 1)
		var a: Vector3 = path[i]
		var b: Vector3 = path[i + 1]
		return a.cubic_interpolate(b, path[i - 1] if i > 0 else a * 2.0 - b, path[i + 2] if i + 2 <= m else b * 2.0 - a, x - i))


## Two slanting strokes of light on clear glass that lies on `at`, looking along its y.
static func _gleam(m: MeshKit, at: Transform3D, r: float, dome := 0.0) -> void:
	var was := m.stuff
	m.stuff = "eye"
	m.glow = -3.0  # As bright from every side.
	_place(m, at, func() -> void:
		var on := func(x: float, y: float, high: float) -> Vector3: return Vector3(x, high + dome * (1.0 - (x * x + y * y) / (r * r)), -y)
		Relief.stroke(m, Relief.arc(Vector2.ZERO, r * 0.80, 112, 166, 6), [0.02, 0.06, 0.075, 0.08, 0.075, 0.06, 0.02].map(func(w: float) -> float: return w * r), 0.0015, SHINE, on)
		Relief.stroke(m, Relief.arc(Vector2.ZERO, r * 0.80, 178, 188, 2), [0.03 * r, 0.05 * r, 0.03 * r], 0.0015, SHINE, on)
		Relief.stroke(m, Relief.arc(Vector2.ZERO, r * 0.82, -48, -18, 4), [0.01 * r, 0.03 * r, 0.035 * r, 0.03 * r, 0.01 * r], 0.0015, SEA_GLASS.lightened(0.45), on))
	m.glow = 0.0
	m.stuff = was


## A scallop lying on its back at the kit's own place, its hinge towards the front, bulging up.
static func _scallop(m: MeshKit, at: Transform3D, r: float, color := PEARL, line := ROSE, high := 0.35, ribs := 22) -> void:
	m.stuff = "smooth"
	_place(m, at, func() -> void:
		m.surf(ribs, 5, func(u: float, v: float) -> Vector3:
			var a := lerpf(-0.18, PI + 0.18, u)
			var rib := 1.0 if roundi(u * ribs) % 2 else 0.90
			var far := v * (rib if v > 0.9 else 1.0)
			return Vector3(cos(a) * r * far, r * high * sin(minf(v * 1.12, 1.0) * PI) * (1.0 if roundi(u * ribs) % 2 else 0.86) + 0.001, r * 0.55 - sin(a) * r * 1.25 * far),
			func(u: float, v: float, _p: Vector3) -> Color: return color.lerp(line, (0.75 if roundi(u * ribs) % 2 == 0 else 0.12) * smoothstep(0.05, 0.5, v) + (0.25 if v > 0.55 and v < 0.75 else 0.0)), false))


# --- A diver's boots --------------------------------------------------------------------------------------------------

## From the top of the leg down to the heel and out to the toe: height, how far forward, half its width, half its depth.
const BOOT := [[0.335, -0.030, 0.069, 0.069], [0.265, -0.030, 0.064, 0.064], [0.19, -0.032, 0.061, 0.064], [0.120, -0.014, 0.066, 0.074], [0.092, 0.048, 0.074, 0.061], [0.080, 0.108, 0.080, 0.054], [0.076, 0.152, 0.066, 0.043], [0.074, 0.176, 0.036, 0.024], [0.074, 0.181, 0.0, 0.0]]
const LEATHER := Color("a4603a")


## A point on it: `t` from 0 at the top to 1 at the toe, `a` round it with the front, or the top of the foot, at a quarter turn.
static func _on_boot(t: float, a: float, out := 1.0) -> Vector3:
	var x := clampf(t, 0.0, 1.0) * (BOOT.size() - 1)
	var i := mini(int(x), BOOT.size() - 2)
	var p := []
	for k in 4:
		p.append(cubic_interpolate(BOOT[i][k], BOOT[i + 1][k], BOOT[maxi(i - 1, 0)][k], BOOT[mini(i + 2, BOOT.size() - 1)][k], x - i))
	var before: Array = BOOT[maxi(i - (1 if x - i < 0.5 else 0), 0)]
	var after: Array = BOOT[mini(i + (2 if x - i >= 0.5 else 1), BOOT.size() - 1)]
	var d := Vector3(0, after[0] - before[0], after[1] - before[1]).normalized()
	var up := Vector3.RIGHT.cross(d)
	if up.z + up.y < 0.0:
		up = -up
	var at := Vector3(0, p[0], p[1]) + (Vector3.RIGHT * cos(a) * maxf(p[2], 0.0) + up * sin(a) * maxf(p[3], 0.0)) * out
	at.y = maxf(at.y, 0.040)
	return at


static func _boots(m: MeshKit, of: Dictionary) -> void:
	for s: float in [-1.0, 1.0]:
		_place(m, Transform3D(Basis(Vector3.UP, s * 0.17), Vector3(s * 0.086, 0, 0)), func() -> void: _boot(m, of, s))


static func _boot(m: MeshKit, of: Dictionary, s: float) -> void:
	var toes: String = of.get("toes", "")
	var laces: String = of.get("laces", "")
	m.stuff = "clay"
	m.surf(16, 14, func(u: float, v: float) -> Vector3: return _on_boot(v, u * TAU), func(_u: float, v: float, p: Vector3) -> Color:
		if toes == "" and v > 0.80:
			return DARK if v > 0.83 else Color("e0b184")
		return LEATHER.lerp(Color("6e3a27"), 0.55 * smoothstep(0.13, 0.05, p.y)).lerp(Color("c98250"), 0.5 * smoothstep(0.22, 0.32, p.y)), true)
	if toes == "":  # What is left of the edge.
		for i in 7:
			var a := 0.25 + i * 0.44
			_line(m, [_on_boot(0.79, a, 1.02), _on_boot(0.845 + 0.012 * (i % 3), a + 0.10, 1.03)], 0.0045, Color("e0b184"), 4, 1)
	m.stuff = "cloth"
	m.surf(18, 2, func(u: float, v: float) -> Vector3: return _on_boot(0.012, u * TAU, lerpf(0.93, 0.0, v)) - Vector3(0, 0.012 + 0.05 * v, 0), DARK, true)
	m.stuff = "clay"
	_loop(m, func(a: float) -> Vector3: return _on_boot(0.004, a, 0.99), 0.0085, Color("d9a266"), 6, 18)
	# The sole, as thick as a brick and shod with brass.
	var edge := func(a: float, out: float) -> Vector2:
		var z := 0.044 + sin(a) * 0.142
		var wide := 0.078 + 0.012 * sin(a) - 0.010 * smoothstep(0.35, 0.0, absf(sin(a) + 0.25))
		return Vector2(signf(cos(a)) * pow(absf(cos(a)), 0.75) * wide, z) * out + Vector2(0, 0.044 * (1.0 - out))
	m.stuff = "iron"
	for row: Array in [[[0.0, 0.0], [0.0, 0.97], [0.0, 1.0], [0.018, 1.0]], [[0.036, 1.0], [0.046, 0.97], [0.047, 0.0]]]:
		m.surf(22, row.size() - 1, func(u: float, v: float) -> Vector3:
			var r: Array = row[roundi(v * (row.size() - 1))]
			var p: Vector2 = edge.call(u * TAU, r[1])
			return Vector3(p.x, r[0], p.y), Color("5d5a66"), true)
	var brass := _metal(m, BRASS, of)
	m.surf(22, 3, func(u: float, v: float) -> Vector3:
		var p: Vector2 = edge.call(u * TAU, [1.0, 1.05, 1.05, 1.0][roundi(v * 3)])
		return Vector3(p.x, [0.016, 0.019, 0.034, 0.037][roundi(v * 3)], p.y), brass, true)
	# A strap round the ankle, with a buckle on the outside.
	m.stuff = "clay"
	for each: Array in [[0.335, 0.012]]:
		m.surf(16, 3, func(u: float, v: float) -> Vector3: return _on_boot(each[0] + [-0.020, -0.016, 0.016, 0.020][roundi(v * 3)], u * TAU, [1.0, 1.085, 1.085, 1.0][roundi(v * 3)]), Color("5b3226"), true)
	brass = _metal(m, BRASS, of)
	var b := _on_boot(0.335, 0.10 if s > 0.0 else PI - 0.10, 1.13)
	for y: float in [-0.012, 0.012]:
		m.stick(b + Vector3(0, y, -0.013), b + Vector3(0, y, 0.013), 0.0036, brass, 5)
	for z: float in [-0.013, 0.013]:
		m.stick(b + Vector3(0, -0.012, z), b + Vector3(0, 0.012, z), 0.0036, brass, 5)
	# The gap down the front, the holes on both sides of it, and what goes through them.
	m.stuff = "cloth"
	m.surf(4, 10, func(u: float, v: float) -> Vector3: return _on_boot(lerpf(0.02, 0.30, v), PI * 0.5 + (u - 0.5) * (0.62 if laces != "" else 1.0) * (1.0 - 0.45 * v), 1.022), Color("3a2520"), false, true)
	m.stuff = "eye"
	var rows := 4
	var hole := func(i: int, side: float) -> Vector3: return _on_boot(0.055 + 0.072 * i, PI * 0.5 + side * (0.50 if laces != "" else 0.66), 1.03)
	brass = _metal(m, BRASS, of)
	for i in rows:
		for side: float in [-1.0, 1.0]:
			m.ball(hole.call(i, side), Vector3(0.0085, 0.0085, 0.007), brass.lightened(0.1), 6, 3)
	if laces != "":
		m.part(2, "rope")
		var thick := 0.0062 if laces == "rope" else (0.0052 if laces == "fibre" else 0.0042)
		for i in rows:
			for side: float in [-1.0, 1.0] if i < rows - 1 else [1.0]:
				var a: Vector3 = hole.call(i, side)
				var c: Vector3 = hole.call(i + 1 if i < rows - 1 else i, -side)
				_cord(m, [a, (a + c) * 0.5 + Vector3(0, 0, 0.012 + 0.004 * side), c], thick, laces, of, Vector3.BACK, 3)
		var knot: Vector3 = _on_boot(0.055, PI * 0.5, 1.0) + Vector3(0, 0.004, 0.020)
		for side: float in [-1.0, 1.0]:  # A bow.
			_cord(m, [knot, knot + Vector3(side * 0.030, 0.020, 0.010), knot + Vector3(side * 0.050, 0.002, 0.012), knot + Vector3(side * 0.028, -0.010, 0.012), knot], thick, laces, of, Vector3.BACK, 5)
			_cord(m, [knot, knot + Vector3(side * 0.018, -0.026, 0.010), knot + Vector3(side * 0.026, -0.058, 0.004)], thick, laces, of, Vector3.BACK, 3)
	if toes == "copper":
		m.part(3, "set")
		var c := _metal(m, COPPER, of)
		m.surf(18, 7, func(u: float, v: float) -> Vector3: return _on_boot(lerpf(0.70, 1.0, v), u * TAU, 1.0 if v == 0.0 else 1.10) + Vector3(0, 0, 0.007 * v), c.lightened(0.05), true)
		for i in 6:
			m.ball(_on_boot(0.725, 0.45 + i * 0.45, 1.12), 0.0065, _metal(m, BRASS, of), 6, 4)
	elif toes == "shells":
		m.part(3, "set")
		m.stuff = "smooth"
		m.surf(30, 6, func(u: float, v: float) -> Vector3:
			var rib := roundi(u * 30) % 3 == 0
			return _on_boot(lerpf(0.69 if rib else 0.715, 1.0, v), u * TAU, 1.0 if v == 0.0 else (1.07 if rib else 1.16)) + Vector3(0, 0, 0.008 * v),
			func(u: float, v: float, _p: Vector3) -> Color: return PEARL.lerp(ROSE, 0.9 if roundi(u * 30) % 3 == 0 else (0.35 if roundi(v * 6) in [2, 4] else 0.0)), true)


# --- A globe with an island in it -------------------------------------------------------------------------------------

const GLOBE := Vector3(0, 0.190, 0)
const GLOBE_R := 0.126
const SEA_AT := 0.158  ## Where the water stands in it.


## The island in the globe: a beach, a green hill, a house with a red roof and a tree. It stands where the globe has it.
static func island(m: MeshKit) -> void:
	m.stuff = "smooth"
	var at := Vector3(0, SEA_AT, 0)
	m.ball(at + Vector3(0, -0.002, 0.004), Vector3(0.082, 0.014, 0.072), Color("f6e2ae"), 18, 6, 0.05)
	m.ball(at + Vector3(-0.008, 0.004, -0.010), Vector3(0.060, 0.034, 0.048), Color("5fa04c"), 16, 8, 0.05)
	m.ball(at + Vector3(-0.030, 0.012, -0.022), Vector3(0.034, 0.042, 0.028), Color("4a8b45"), 12, 8, 0.05)
	# The house.
	var h := at + Vector3(0.026, 0.026, 0.010)
	m.stuff = "plaster"
	Kitchenware.slab(m, h + Vector3(0, 0.012, 0), Vector3(0.034, 0.032, 0.028), Color("fff4dc"), 14.0, Vector3.ZERO, 12)
	m.stuff = "smooth"
	var red := Color("d8472f")
	var top := h + Vector3(0, 0.052, 0)
	for z: float in [-0.019, 0.019]:
		m.quad(top + Vector3(0, 0, z), h + Vector3(-0.023, 0.026, z), h + Vector3(0.023, 0.026, z), top + Vector3(0, 0, z), Color("fff4dc"), h)
	for x: float in [-1.0, 1.0]:
		m.quad(top + Vector3(0, 0, -0.022), top + Vector3(0, 0, 0.022), h + Vector3(x * 0.026, 0.024, 0.022), h + Vector3(x * 0.026, 0.024, -0.022), red if x > 0.0 else red.lightened(0.10), h)
	m.box(h + Vector3(0, 0.008, 0.0142), Vector3(0.009, 0.017, 0.003), Color("2e6f86"), Vector3.ZERO, 0.0)
	# The tree, with its top blown to one side.
	var t := at + Vector3(-0.030, 0.045, -0.006)
	_line(m, [t, t + Vector3(-0.004, 0.022, 0), t + Vector3(0.006, 0.044, 0)], 0.0036, Color("7a4f33"), 5, 4)
	for i in 4:
		m.ball(t + Vector3([0.010, -0.008, 0.024, 0.008][i], [0.056, 0.048, 0.050, 0.044][i], [0.0, 0.006, 0.0, 0.012][i]), [0.018, 0.014, 0.013, 0.013][i], [Color("2f7d4f"), Color("3b8f55"), Color("54a85c"), Color("6bbb63")][i], 9, 6)
	# A very small boat.
	var b := at + Vector3(0.066, 0.004, 0.062)
	m.ball(b, Vector3(0.012, 0.005, 0.006), Color("d8472f"), 8, 4)
	m.quad(b + Vector3(0.001, 0.024, 0), b + Vector3(0.001, 0.005, 0), b + Vector3(0.012, 0.006, 0), b + Vector3(0.001, 0.024, 0), Color("ffffff"), b - Vector3(0, 0, 1))


## Its weather: flakes in the air under the glass, round the globe's middle GLOBE, so that they can be turned about it.
static func snow(m: MeshKit) -> void:
	m.stuff = "smooth"
	m.glow = -3.0
	for i in 26:
		var a := i * 2.399
		var y := lerpf(0.0, 0.098, fposmod(i * 0.618, 1.0))
		var r := sqrt(maxf(0.0, pow(GLOBE_R * 0.88, 2.0) - y * y)) * lerpf(0.55, 1.0, fposmod(i * 0.37, 1.0))
		m.ball(Vector3(cos(a) * r, y, sin(a) * r), 0.0030 + 0.0014 * (i % 3), Color("ffffff"), 5, 3)
	m.glow = 0.0


static func _globe(m: MeshKit, of: Dictionary) -> void:
	var foot: String = of.get("foot", "")
	var dome: String = of.get("dome", "")
	# The sea in the lower half.
	m.stuff = "eye"
	var low := acos((GLOBE.y - SEA_AT) / GLOBE_R)  # From the bottom up to the water.
	m.surf(30, 8, func(u: float, v: float) -> Vector3:
		var a := low * v
		return GLOBE + Vector3(sin(a) * cos(u * TAU), -cos(a), sin(a) * sin(u * TAU)) * GLOBE_R,
		func(_u: float, v: float, _p: Vector3) -> Color: return Color("0f5670").lerp(Color("2f9fae"), smoothstep(0.25, 1.0, v)), true)
	var wide := sin(low) * GLOBE_R
	m.surf(30, 6, func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU), 0, sin(u * TAU)) * wide * 0.99 * v + Vector3(0, SEA_AT + 0.0016 * (roundi(v * 6) % 2), 0),
		func(u: float, v: float, _p: Vector3) -> Color: return Color("e4fbf3") if roundi(v * 6) == 4 else Color("49b9bd").lerp(Color("2b93a6"), v), true)
	if of.get("still", true):
		island(m)
	var brass := _metal(m, BRASS, of)
	if dome != "shells":
		_ring(m, Vector3(0, SEA_AT + 0.001, 0), Vector3.UP, wide + 0.001, 0.0062, brass, 6, 32)
	else:
		_ring(m, Vector3(0, SEA_AT + 0.001, 0), Vector3.UP, wide + 0.001, 0.0050, brass, 6, 32)
	m.part(2, "set")
	if dome == "glass":
		_glass_dome(m)
	elif dome == "wax":  # Combs grown up round it and joined at the top.
		m.stuff = "smooth"
		for i in 6:
			var a := (i + 0.5) * TAU / 6.0
			var path := range(9).map(func(k: int) -> Vector3:
				var up := lerpf(-0.22, PI * 0.5, k / 8.0)
				return GLOBE + Vector3(cos(up) * cos(a), sin(up), cos(up) * sin(a)) * GLOBE_R)
			m.tube(path, [0.015, 0.0105, 0.0085, 0.0075, 0.007, 0.007, 0.008, 0.010, 0.012], func(_u: float, v: float, _p: Vector3) -> Color: return HONEY.lerp(Color("ffd778"), 0.6 * sin(v * PI)), 7, 14)
			m.ball(GLOBE + Vector3(cos(a), -0.30, sin(a)) * GLOBE_R * 0.985, Vector3(0.011, 0.018, 0.011), HONEY.darkened(0.08), 7, 5)
		_ring(m, GLOBE + Vector3(0, 0.077, 0), Vector3.UP, 0.100, 0.0065, HONEY.lightened(0.12), 6, 30)
		m.ball(GLOBE + Vector3(0, GLOBE_R - 0.002, 0), Vector3(0.024, 0.013, 0.024), Color("ffc858"), 12, 6)
	elif dome == "shells":  # One great shell behind it, bending over.
		m.stuff = "smooth"
		m.surf(26, 9, func(u: float, v: float) -> Vector3:
			var rib := roundi(u * 26) % 2 == 1
			var a := lerpf(PI + 0.10, TAU - 0.10, u)
			var up := v * (1.62 if rib else 1.56) - 0.20
			var r := GLOBE_R * (1.045 if rib else 0.985)
			var way := Vector3(cos(a) * cos(up), sin(up), sin(a) * cos(up))
			return GLOBE + way * r,
			func(u: float, v: float, _p: Vector3) -> Color: return PEARL.lerp(ROSE, (0.85 if roundi(u * 26) % 2 == 0 else 0.10) * (1.0 - 0.6 * v) + (0.25 if roundi(v * 9) in [3, 6] else 0.0)), false, false)
		m.ball(Vector3(0, SEA_AT - 0.006, -wide - 0.004), Vector3(0.040, 0.014, 0.014), ROSE, 12, 6)
	if dome != "" and of.get("still", true) and not of.get("calm", false):
		_place(m, Transform3D(Basis.IDENTITY, GLOBE), func() -> void: snow(m))
	m.part(3, "set")
	match foot:
		"clay":
			m.stuff = "thrown"
			HomeKit.turned(m, Vector3.ZERO, [[0.0, 0.0], [0.0, 0.098], [0.012, 0.102], [0.020, 0.094], [0.030, 0.070], [0.046, 0.058], [0.066, 0.064], [0.092, 0.086], [0.100, 0.091], [0.101, 0.084], [0.086, 0.060]], func(_u: float, v: float, _p: Vector3) -> Color:
				return CREAM if v > 0.62 else Color("cf6a45"), 28)
		"planks":  # Sawn boards, one across the other.
			m.stuff = "wood"
			Kitchenware.slab(m, Vector3(0, 0.014, 0), Vector3(0.215, 0.028, 0.190), Kitchenware.grain(m, PLANK), 12.0, Vector3.ZERO, 20)
			Kitchenware.slab(m, Vector3(0, 0.041, 0), Vector3(0.150, 0.026, 0.150), Kitchenware.grain(m, PLANK.lightened(0.14), false), 12.0, Vector3.ZERO, 20)
			for i in 4:
				var a := (i + 0.5) * TAU / 4.0
				Kitchenware.slab(m, Vector3(cos(a) * 0.066, 0.072, sin(a) * 0.066), Vector3(0.030, 0.048, 0.030), PLANK.darkened(0.10), 9.0, Vector3(0, -a, 0), 12)
		"driftwood":  # Three bleached branches that hold it like fingers.
			m.stuff = "wood"
			for i in 4:
				var a := i * TAU / 4.0 + 0.55
				var out := Vector3(cos(a), 0, sin(a))
				var side := Vector3(-out.z, 0, out.x)
				m.tube([out * 0.118 - side * 0.040 + Vector3(0, 0.008, 0), out * 0.058 - side * 0.014 + Vector3(0, 0.044, 0), out * 0.082 + side * 0.014 + Vector3(0, 0.088, 0), out * 0.126 + side * 0.034 + Vector3(0, 0.142, 0), out * 0.142 + side * 0.040 + Vector3(0, 0.176, 0)], [0.013, 0.016, 0.013, 0.0095, 0.004], m.vary(DRIFT, 0.05), 7, 14)
			m.ball(Vector3(0, 0.040, 0), Vector3(0.062, 0.026, 0.062), DRIFT.darkened(0.12), 12, 6, 0.08)
		_:  # The end it was broken off at.
			m.stuff = "stone"
			m.surf(14, 3, func(u: float, v: float) -> Vector3:
				var r: float = [0.030, 0.026, 0.034, 0.050][roundi(v * 3)]
				return Vector3(cos(u * TAU) * r, [0.0, 0.020, 0.052, 0.078][roundi(v * 3)] + (0.008 * (roundi(u * 14) % 2) if v == 0.0 else 0.0), sin(u * TAU) * r), Color("8f8a80"), true)


## Glass over the island. Things in the game are solid or not there, so the far half of it is a pale sky, and the near half is
## only what one sees of clear glass: its edge and the light that lies on it.
static func _glass_dome(m: MeshKit) -> void:
	m.stuff = "eye"
	var low := -0.255
	m.surf(24, 10, func(u: float, v: float) -> Vector3:
		var a := lerpf(PI, TAU, u)
		var up := lerpf(low, PI * 0.5, v)
		return GLOBE + Vector3(cos(a) * cos(up), sin(up), sin(a) * cos(up)) * GLOBE_R,
		func(_u: float, v: float, _p: Vector3) -> Color: return Color("d9f4ea").lerp(Color("62b9d3"), smoothstep(0.10, 0.95, v)), false, false)
	_line(m, range(17).map(func(k: int) -> Vector3:
		var a := lerpf(low, PI - low, k / 16.0)
		return GLOBE + Vector3(cos(a), sin(a), 0) * GLOBE_R), 0.0036, Color("c9f3ea"), 6, 32)
	var on := func(x: float, y: float, high: float) -> Vector3: return GLOBE + Vector3(sin(x) * cos(y), sin(y), cos(x) * cos(y)) * (GLOBE_R + high)
	m.glow = -3.0
	Relief.stroke(m, range(9).map(func(k: int) -> Vector2: return Vector2(-1.12 + 0.06 * sin(k / 8.0 * PI), lerpf(0.16, 0.86, k / 8.0))), [0.010, 0.035, 0.055, 0.066, 0.070, 0.066, 0.055, 0.035, 0.010], 0.0014, SHINE, on)
	Relief.stroke(m, [Vector2(-1.13, -0.04), Vector2(-1.13, 0.03)], 0.035, 0.0014, SHINE, on)
	m.glow = 0.0


# --- A musical box ----------------------------------------------------------------------------------------------------

const BOX := Vector3(0.320, 0.150, 0.215)  ## Without its feet and its lid.
const RED := Color("a8323a")


static func _musical_box(m: MeshKit, of: Dictionary) -> void:
	var open: bool = of.get("open", false)
	var foot := 0.022
	var up := foot + BOX.y
	var half := BOX * 0.5
	var wall := 0.014
	m.stuff = "clay"
	if open:  # Four sides and a floor.
		for s: float in [-1.0, 1.0]:
			Kitchenware.slab(m, Vector3(0, foot + half.y, s * (half.z - wall * 0.5)), Vector3(BOX.x, BOX.y, wall), RED, 30.0, Vector3.ZERO, 12)
			Kitchenware.slab(m, Vector3(s * (half.x - wall * 0.5), foot + half.y, 0), Vector3(wall, BOX.y, BOX.z - 0.004), RED, 30.0, Vector3.ZERO, 12)
		m.stuff = "cloth"
		m.box(Vector3(0, foot + 0.040, 0), Vector3(BOX.x - wall, 0.07, BOX.z - wall), Color("24404e"), Vector3.ZERO, 0.0)
	else:
		Kitchenware.slab(m, Vector3(0, foot + half.y, 0), BOX, RED, 30.0, Vector3.ZERO, 20)
	var brass := _metal(m, BRASS, of)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			m.ball(Vector3(x * (half.x - 0.022), 0.013, z * (half.z - 0.022)), Vector3(0.018, 0.014, 0.018), brass, 9, 5)
			m.box(Vector3(x * (half.x - 0.008), foot + half.y, z * (half.z - 0.008)), Vector3(0.022, BOX.y + 0.002, 0.022), brass, Vector3.ZERO, 0.0)
	# On the front: a garland of three flowers, painted.
	m.stuff = "smooth"
	_place(m, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, foot + half.y, half.z)), func() -> void:
		var on := Relief.flat()
		Relief.stroke(m, Relief.arc(Vector2(0, 0.105), 0.135, 220, 320, 12), 0.0034, 0.0016, Color("f3d27c"), on)
		for i in 5:
			var p: Vector2 = Relief.arc(Vector2(0, 0.105), 0.135, 220, 320, 4)[i]
			var big: float = [0.012, 0.017, 0.024, 0.017, 0.012][i]
			for k in 6:
				Relief.disc(m, p + Vector2.from_angle(k * TAU / 6.0) * big * 0.62, big * 0.46, 0.003, [Color("8fd0d8"), CREAM, Color("f6b3a4"), CREAM, Color("8fd0d8")][i], on, 0.0, null, 8)
			Relief.disc(m, p, big * 0.42, 0.005, Color("f0b43c"), on, 0.0, null, 8))
	# The lid.
	var lid := func() -> void:
		m.stuff = "clay"
		m.surf(28, 5, func(u: float, v: float) -> Vector3:
			var a := (u + 0.5 / 28) * TAU
			var k := pow(pow(absf(cos(a)), 14.0) + pow(absf(sin(a)), 14.0), -1.0 / 14.0)
			var row: Array = [[0.0, 0.0], [1.0, 0.0], [1.0, 0.018], [0.92, 0.034], [0.55, 0.046], [0.0, 0.048]][roundi(v * 5)]
			return Vector3(cos(a) * k * (half.x + 0.006) * row[0], row[1], half.z + sin(a) * k * (half.z + 0.006) * row[0]), func(_u: float, v: float, _p: Vector3) -> Color: return Color("c2414a") if v > 0.5 else RED.lightened(0.05), true)
		m.stuff = "smooth"
		var top := func(x: float, y: float, high: float) -> Vector3: return Vector3(x, 0.047 - 0.9 * (x * x * 0.45 + y * y) + high, half.z - y)
		for i in 8:  # A sun shell, laid in.
			Relief.blob(m, Relief.arc(Vector2.from_angle(i * TAU / 8.0) * 0.032, Vector2(0.012, 0.012), 0, 360, 8).slice(0, -1), 0.003, CREAM if i % 2 else Color("f0b43c"), top, Vector2.from_angle(i * TAU / 8.0) * 0.032)
		Relief.disc(m, Vector2.ZERO, 0.017, 0.006, Color("f6b3a4"), top, 0.0, null, 12)
		_metal(m, BRASS, of)
		m.box(Vector3(0, 0.004, half.z * 2.0 + 0.009), Vector3(0.040, 0.022, 0.008), brass, Vector3.ZERO, 0.0)
		if open:
			m.stuff = "plaster"
			m.box(Vector3(0, -0.001, half.z), Vector3(BOX.x - 0.03, 0.004, BOX.z - 0.03), Color("f3dcae"), Vector3.ZERO, 0.0)
	_place(m, Transform3D(Basis(Vector3.RIGHT, -1.75 if open else 0.0), Vector3(0, up, -half.z)), lid)
	if open:
		_music_works(m, of)
	# The handle on its side.
	brass = _metal(m, BRASS, of)
	_disc(m, CRANK_AT + Vector3(-0.004, 0, 0), Vector3.RIGHT, 0.024, 0.005, brass, 16, 2)
	if of.get("crank", "") == "":
		m.stuff = "cloth"
		m.box(CRANK_AT + Vector3(0.001, 0, 0), Vector3(0.006, 0.020, 0.020), DARK, Vector3(PI * 0.25, 0, 0), 0.0)
	elif of.get("still", true):
		m.part(3, "set")
		_place(m, Transform3D(Basis(Vector3.RIGHT, 0.9), CRANK_AT), func() -> void: crank(m, of))


## The musical box's handle, turning about x round its own middle.
static func crank(m: MeshKit, of: Dictionary) -> void:
	var what: String = of.get("crank", "copper")
	match what:
		"copper":
			var c := _metal(m, COPPER, of).lightened(0.06)
			_line(m, [Vector3(0, 0, 0), Vector3(0.026, 0, 0)], 0.0075, c, 7, 1)
			_line(m, [Vector3(0.024, -0.010, 0), Vector3(0.028, 0.030, 0), Vector3(0.026, 0.066, 0)], 0.0072, c, 7, 6)
			_line(m, [Vector3(0.026, 0.064, 0), Vector3(0.050, 0.064, 0)], 0.0055, c, 7, 1)
			m.ball(Vector3(0.060, 0.064, 0), Vector3(0.018, 0.015, 0.015), CREAM, 10, 6)
		"reeds":  # Bent round and bound.
			_cord(m, [Vector3(0, 0, 0), Vector3(0.028, 0.004, 0), Vector3(0.030, 0.034, 0), Vector3(0.036, 0.066, 0), Vector3(0.070, 0.068, 0)], 0.0062, "reeds", of, Vector3.BACK, 12)
			m.stuff = "straw"
			for x: float in [0.042, 0.050, 0.058]:
				_ring(m, Vector3(x, 0.067, 0), Vector3.RIGHT, 0.0095, 0.0042, GRASS.lightened(0.1), 5, 10)
		"driftwood":
			m.stuff = "wood"
			m.tube([Vector3(0, 0, 0), Vector3(0.020, 0.002, 0), Vector3(0.034, 0.030, 0.004), Vector3(0.034, 0.060, -0.004), Vector3(0.058, 0.072, 0), Vector3(0.080, 0.066, 0.004)], [0.010, 0.012, 0.010, 0.012, 0.012, 0.007], DRIFT, 8, 14)
			m.ball(Vector3(0.036, 0.060, 0.004), 0.013, DRIFT.darkened(0.08), 7, 5)


## Under its lid: a drum with pins on it, and the row of notes that they pluck.
static func _music_works(m: MeshKit, of: Dictionary) -> void:
	var at := Vector3(0, 0.150, -0.038)
	var brass := _metal(m, BRASS, of)
	m.tube([at + Vector3(-0.108, 0, 0), at + Vector3(0.108, 0, 0)], [0.036, 0.036], brass, 18, 1)
	for s: float in [-1.0, 1.0]:
		m.box(at + Vector3(s * 0.118, -0.024, 0), Vector3(0.010, 0.064, 0.050), brass.darkened(0.12), Vector3.ZERO, 0.0)
	_place(m, Transform3D(Basis(Vector3.BACK, PI * 0.5), at + Vector3(-0.106, 0, 0)), func() -> void: _gear(m, Vector3.ZERO, 0.042, 12, 0.006, brass.darkened(0.08)))
	m.stuff = "eye"
	for i in 26:
		var a := -0.5 + 2.2 * fposmod(i * 0.618, 1.0)
		m.ball(at + Vector3(-0.092 + 0.0074 * i, sin(a) * 0.037, cos(a) * 0.037), 0.0040, Color("fff3c8"), 5, 3)
	var bed := Vector3(0, 0.130, 0.056)
	_metal(m, BRASS, of)
	Kitchenware.slab(m, bed, Vector3(0.226, 0.022, 0.046), brass.darkened(0.18), 14.0, Vector3.ZERO, 12)
	m.part(2, "set")
	match String(of.get("comb", "")):
		"copper":
			var c := _metal(m, COPPER, of).lightened(0.08)
			Kitchenware.slab(m, bed + Vector3(0, 0.017, 0.006), Vector3(0.214, 0.011, 0.034), c, 16.0, Vector3.ZERO, 12)
			for i in 14:
				var long := lerpf(0.052, 0.034, i / 13.0)
				m.box(bed + Vector3(-0.0975 + 0.015 * i, 0.020, -0.010 - long * 0.5), Vector3(0.0105, 0.005, long), c.lightened(0.10 if i % 2 else 0.0), Vector3.ZERO, 0.0)
			for x: float in [-0.07, 0.0, 0.07]:
				m.ball(bed + Vector3(x, 0.024, 0.008), Vector3(0.008, 0.005, 0.008), brass.lightened(0.2), 8, 4)
		"shells":
			for i in 7:
				_scallop(m, Transform3D(Basis(Vector3.RIGHT, 0.85), bed + Vector3(-0.093 + 0.031 * i, 0.026, 0.006)), 0.0205 - 0.0007 * i, PEARL if i % 2 else Color("fff4ea"), ROSE if i % 2 else Color("e8b98c"), 0.30, 16)
		_:
			m.stuff = "cloth"
			for x: float in [-0.07, 0.0, 0.07]:
				_disc(m, bed + Vector3(x, 0.0112, 0.004), Vector3.UP, 0.0085, 0.0008, DARK, 10, 1)
			_metal(m, COPPER, of)
			for i in 3:  # What is left of the notes there were.
				m.box(bed + Vector3(-0.095 + 0.016 * i, 0.014, -0.022), Vector3(0.009, 0.004, 0.034 - 0.010 * i), COPPER.darkened(0.35), Vector3.ZERO, 0.0)


# --- A radio ----------------------------------------------------------------------------------------------------------


static func _radio(m: MeshKit, of: Dictionary) -> void:
	var half := Vector3(0.140, 0.098, 0.052)
	var middle := Vector3(0, 0.120, 0)
	# Its case: glazed tin with round corners, and a cream rim before and behind.
	m.stuff = "eye" if of.get("polish", "") == "wax" else "smooth"
	var around := func(a: float, inset: float) -> Vector2:  # A square with its corners taken off.
		var c := cos(a)
		var s := sin(a)
		return Vector2(signf(c) * pow(absf(c), 0.42) * (half.x - inset), signf(s) * pow(absf(s), 0.42) * (half.y - inset))
	var shape := [[-half.z, half.y], [-half.z, 0.016], [-half.z + 0.010, 0.004], [-half.z + 0.018, 0.0], [half.z - 0.018, 0.0], [half.z - 0.010, 0.004], [half.z, 0.016], [half.z, half.y]]
	m.surf(44, shape.size() - 1, func(u: float, v: float) -> Vector3:
		var row: Array = shape[roundi(v * (shape.size() - 1))]
		var p: Vector2 = around.call(u * TAU, row[1])
		return middle + Vector3(p.x, p.y, row[0]), func(_u: float, _v: float, p: Vector3) -> Color:
			var spot := sin(p.x * 31.0 + 1.0) * sin(p.y * 40.0) + 0.5 * sin(p.z * 60.0 + p.x * 20.0)
			return TEAL.lightened(0.08) if of.get("polish", "") == "wax" else TEAL.lerp(Color("8a6a4a"), 0.45 * smoothstep(0.95, 1.35, spot)), true)
	m.stuff = "smooth"
	for s: float in [-1.0, 1.0]:
		_loop(m, func(a: float) -> Vector3:
			var p: Vector2 = around.call(a, 0.010)
			return middle + Vector3(p.x, p.y, s * (half.z - 0.004)), 0.0058, CREAM, 6, 44)
	m.stuff = "wood"  # Two feet.
	for s: float in [-1.0, 1.0]:
		Kitchenware.slab(m, Vector3(s * 0.080, 0.012, 0), Vector3(0.046, 0.026, 0.110), Kitchenware.grain(m, PLANK), 40.0, Vector3.ZERO, 8)
	# What it is carried by.
	var brass := _metal(m, BRASS, of)
	_line(m, [Vector3(-0.092, 0.205, 0), Vector3(-0.088, 0.240, 0), Vector3(-0.060, 0.252, 0), Vector3(0.040, 0.252, 0), Vector3(0.068, 0.240, 0), Vector3(0.072, 0.205, 0)], 0.0062, brass, 7, 18)
	# The round it speaks through, on the left.
	var mouth := Vector3(-0.052, 0.120, half.z)
	_ring(m, mouth + Vector3(0, 0, 0.001), Vector3.BACK, 0.068, 0.0060, brass, 7, 30)
	m.stuff = "cloth"
	_disc(m, mouth + Vector3(0, 0, 0.0012), Vector3.BACK, 0.065, 0.001, DARK, 26, 1)
	_radio_cover(m, of, mouth)
	var light_at := LIGHT_AT / RADIO_SIZE
	# On the right a light, the dial it is turned to a friend with, and two keys.
	brass = _metal(m, BRASS, of)
	_ring(m, Vector3(light_at.x, light_at.y, half.z + 0.001), Vector3.BACK, 0.0145, 0.0036, brass, 6, 18)
	m.stuff = "eye"
	m.ball(light_at - Vector3(0, 0, 0.004), Vector3(0.0125, 0.0125, 0.009), Color("8c4a3a"), 12, 6)
	var dial := Vector3(0.082, 0.104, half.z)
	m.stuff = "smooth"
	_disc(m, dial + Vector3(0, 0, 0.0010), Vector3.BACK, 0.036, 0.0010, Color("fdf3d8"), 24, 1)
	var on := func(x: float, y: float, high: float) -> Vector3: return dial + Vector3(x, y, high + 0.0020)
	for i in 9:
		var d := Vector2.from_angle(deg_to_rad(210.0 - i * 30.0))
		Relief.stroke(m, [d * 0.0275, d * 0.0325], 0.0018, 0.0010, Color("35505f") if i % 4 else Color("cf5540"), on)
	brass = _metal(m, BRASS, of)
	_place(m, Transform3D(Basis(Vector3.BACK, 0.55) * Basis(Vector3.RIGHT, PI * 0.5), dial), func() -> void:
		HomeKit.turned(m, Vector3.ZERO, [[0.001, 0.0215], [0.012, 0.0205], [0.015, 0.0175], [0.0155, 0.0]], brass, 18))
	m.stuff = "smooth"
	Relief.stroke(m, [Vector2.from_angle(2.1) * 0.006, Vector2.from_angle(2.1) * 0.017], 0.0022, 0.0165, CREAM, on)
	for x: float in [-0.016, 0.016]:
		m.box(Vector3(dial.x + x, 0.052, half.z + 0.002), Vector3(0.022, 0.012, 0.010), CREAM if x < 0.0 else Color("e0a53c"), Vector3.ZERO, 0.0)
	# Where the aerial goes.
	brass = _metal(m, BRASS, of)
	var root := Vector3(0.112, 0.207, -0.022)
	m.stick(root, root + Vector3(0, 0.020, 0), 0.0105, brass, 9)
	_aerial(m, of, root + Vector3(0, 0.014, 0))


static func _aerial(m: MeshKit, of: Dictionary, root: Vector3) -> void:
	var tip := root + Vector3(0.052, 0.185, -0.012)
	var at := func(t: float) -> Vector3: return root.lerp(tip, t)
	match String(of.get("aerial", "")):
		"copper":  # In three pieces, each drawn out of the last.
			var c := _metal(m, COPPER, of)
			for each: Array in [[0.0, 0.36, 0.0058], [0.34, 0.70, 0.0042], [0.68, 1.0, 0.0028]]:
				m.stick(at.call(each[0]), at.call(each[1]), each[2], c.lightened(0.08), 8)
			m.ball(tip, 0.0078, c.lightened(0.16), 10, 6)
		"reeds":
			m.stuff = "straw"
			m.tube([root, at.call(0.35) + Vector3(-0.004, 0, 0), at.call(0.7), tip + Vector3(0.012, -0.006, 0)], [0.0050, 0.0046, 0.0036, 0.0020], REED, 6, 10)
			for k in 7:
				var s := -1.0 if k % 2 else 1.0
				var p: Vector3 = at.call(0.80 + 0.03 * k) + Vector3(0.004 + 0.001 * k, 0, 0)
				m.stick(p, p + Vector3(s * 0.013, 0.012, 0), 0.0030, REED.lerp(Color("a55f28"), 0.35), 5)
		"driftwood":
			m.stuff = "wood"
			m.tube([root, at.call(0.3) + Vector3(0.008, 0, 0), at.call(0.62) + Vector3(-0.006, 0, 0), tip], [0.0085, 0.0078, 0.0062, 0.0030], DRIFT.darkened(0.10), 7, 12)
			m.stick(at.call(0.55) + Vector3(-0.003, 0, 0), at.call(0.72) + Vector3(-0.026, 0.008, 0), 0.0040, DRIFT.darkened(0.16), 5)
	m.stuff = ""


## What keeps the crumbs out of the round it speaks through.
static func _radio_cover(m: MeshKit, of: Dictionary, at: Vector3) -> void:
	match String(of.get("cover", "")):
		"copper":  # A plate with rows of holes.
			_disc(m, at + Vector3(0, 0, 0.002), Vector3.BACK, 0.063, 0.007, _metal(m, COPPER, of), 26, 3)
			m.stuff = "cloth"
			for ring_: Array in [[0.0, 1], [0.020, 6], [0.040, 12]]:
				for i: int in ring_[1]:
					var d: Vector2 = Vector2.from_angle(i * TAU / ring_[1]) * ring_[0]
					_disc(m, at + Vector3(d.x, d.y, 0.0098 - 0.0040 * pow(ring_[0] / 0.045, 2.0)), Vector3.BACK, 0.0052, 0.0004, DARK, 8, 1)
		"reeds":  # Laid across, with two to hold them.
			m.stuff = "straw"
			for i in 9:
				var y := (i - 4) * 0.0138
				var wide := sqrt(0.063 * 0.063 - y * y)
				m.stick(at + Vector3(-wide, y, 0.005), at + Vector3(wide, y, 0.005), 0.0048, REED.lightened(0.16) if i % 2 else REED, 6)
			for x: float in [-0.026, 0.026]:
				m.stick(at + Vector3(x, -0.056, 0.011), at + Vector3(x, 0.056, 0.011), 0.0036, Color("c8923a"), 6)
		"shells":
			_scallop(m, Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1, 1, 1.35)), at + Vector3(0, 0.002, 0.002)), 0.052, PEARL, ROSE, 0.24)
	m.stuff = ""


## The radio's light while something waits, round its own middle.
static func light(m: MeshKit) -> void:
	m.glow = 1.0
	m.ball(Vector3.ZERO, Vector3(0.0215, 0.0215, 0.0150) * RADIO_SIZE, Color("ffd27a"), 12, 7)
	m.glow = 0.0


# --- A weather glass --------------------------------------------------------------------------------------------------

const DIAL_R := 0.150


static func _weather_glass(m: MeshKit, of: Dictionary) -> void:
	var open: bool = of.get("open", false)
	var facing := Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - FACE_LEAN), HAND_AT)  # What lies flat and looks up faces the front.
	# A wooden cradle.
	m.stuff = "wood"
	Kitchenware.slab(m, Vector3(0, 0.017, 0), Vector3(0.230, 0.034, 0.135), Kitchenware.grain(m, Color("7c4a30")), 5.0, Vector3.ZERO, 20)
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(s * 0.070, 0.026, 0.026), Vector3(s * 0.092, 0.062, 0.040), Vector3(s * 0.118, 0.098, 0.034)], [0.018, 0.016, 0.011], Color("8a5535"), 8, 6)
	m.tube([Vector3(0, 0.03, -0.030), Vector3(0, 0.12, -0.044)], [0.026, 0.018], Color("7c4a30"), 8, 3)
	var brass := _metal(m, BRASS, of)
	_place(m, facing, func() -> void:
		HomeKit.turned(m, Vector3.ZERO, [[-0.062, 0.0], [-0.062, 0.110], [-0.050, 0.136], [-0.020, 0.146], [0.0, 0.150], [0.012, 0.158], [0.022, 0.152], [0.022, 0.142], [0.008, 0.134], [-0.002 if not open else -0.040, 0.132]], _aged(m, BRASS, of), 36)
		_ring(m, Vector3(0, 0.0, -0.166), Vector3.UP, 0.017, 0.0055, brass, 6, 14)
		if not open:
			_dial(m, of)
			return
		m.stuff = "smooth"
		_disc(m, Vector3(0, -0.041, 0), Vector3.UP, 0.134, 0.001, Color("2b3a46"), 28, 1)
		_weather_works(m, of))
	if open:  # Its face stands beside it.
		_place(m, Transform3D(Basis(Vector3.UP, -0.30) * Basis(Vector3.RIGHT, PI * 0.5 - 0.42), Vector3(0.285, 0.128, 0.060)), func() -> void:
			m.stuff = "smooth"
			_disc(m, Vector3(0, -0.006, 0), Vector3.DOWN, 0.134, 0.001, Color("c9b48c"), 28, 1)
			_dial(m, of, false))
	elif of.get("hand", "") != "" and of.get("still", true):
		m.part(3, "set")
		_place(m, Transform3D(Basis.from_euler(Vector3(-FACE_LEAN, 0, SAYS.sun * 0.62)), HAND_AT), func() -> void: hand(m, of))


## Its face, lying flat and looking up: a storm on the left, a cloud on top and the sun on the right.
static func _dial(m: MeshKit, of: Dictionary, glass := true) -> void:
	m.stuff = "smooth"
	_disc(m, Vector3(0, -0.006, 0), Vector3.UP, 0.134, 0.0015, Color("fdf3d8"), 32, 2)
	var on := func(x: float, y: float, high: float) -> Vector3: return Vector3(x, high - 0.0045, -y)
	for each: Array in [[118, 205, Color("33586f")], [62, 118, Color("93b9c4")], [-25, 62, Color("f3c04a")]]:
		Relief.stroke(m, Relief.arc(Vector2.ZERO, 0.123, each[0], each[1], 12), 0.0080, 0.0012, each[2], on)
	for i in 13:
		var d := Vector2.from_angle(deg_to_rad(-25 + i * 230.0 / 12.0))
		Relief.stroke(m, [d * 0.106, d * 0.112], 0.0014, 0.0012, Color("5a4334"), on)
	# The storm: a dark cloud, with lightning out of it.
	var p := Vector2(-0.072, 0.036)
	for k in 3:
		Relief.disc(m, p + [Vector2(-0.014, 0.0), Vector2(0.002, 0.008), Vector2(0.017, 0.0)][k], [0.013, 0.017, 0.012][k], 0.002, Color("42667c"), on, 0.0, null, 10)
	Relief.stroke(m, [p + Vector2(0.004, -0.010), p + Vector2(-0.004, -0.021), p + Vector2(0.004, -0.021), p + Vector2(-0.003, -0.034)], [0.0042, 0.0036, 0.0036, 0.0012], 0.0028, Color("f0a92c"), on)
	# The cloud, and three drops.
	p = Vector2(0.0, 0.082)
	for k in 3:
		Relief.disc(m, p + [Vector2(-0.015, 0.0), Vector2(0.001, 0.007), Vector2(0.016, 0.0)][k], [0.012, 0.016, 0.011][k], 0.002, Color("8fb7c6"), on, 0.0, null, 10)
	for x: float in [-0.012, 0.001, 0.014]:
		Relief.stroke(m, [p + Vector2(x, -0.016), p + Vector2(x - 0.003, -0.024)], [0.0016, 0.0026], 0.002, Color("3f88a8"), on)
	# The sun.
	p = Vector2(0.074, 0.030)
	for k in 8:
		var d := Vector2.from_angle(k * TAU / 8.0)
		Relief.stroke(m, [p + d * 0.017, p + d * 0.024], [0.0034, 0.0016], 0.002, Color("ee8f2e"), on)
	Relief.disc(m, p, 0.0145, 0.003, Color("f6b52e"), on, 0.0, null, 14)
	for w: Array in [["STORMY", Vector2(-0.052, -0.056), 0.082], ["FAIR", Vector2(0.060, -0.056), 0.046]]:
		CarvedLetters.write(m, w[0], Vector2(w[2], 0.030), 0.0014, Color("3b3140"), func(x: float, y: float, high: float) -> Vector3: return on.call(x + w[1].x, y + w[1].y, high))
	var brass := _metal(m, BRASS, of)
	m.ball(Vector3(0, -0.004, 0), Vector3(0.011, 0.005, 0.011), brass.darkened(0.1), 12, 4)
	if of.get("hand", "") == "" or not glass:
		m.stuff = "cloth"
		_disc(m, Vector3(0, 0.0008, 0), Vector3.UP, 0.0055, 0.0008, DARK, 10, 1)
	if glass:
		_gleam(m, Transform3D(Basis.IDENTITY, Vector3(0, 0.017, 0)), 0.136, 0.003)


## The weather glass's hand, pointing up and turning about z round its own middle.
static func hand(m: MeshKit, of: Dictionary) -> void:
	var on := func(x: float, y: float, high: float) -> Vector3: return Vector3(x, y, high + 0.004)
	match String(of.get("hand", "copper")):
		"copper":
			var c := _metal(m, COPPER, of)
			Relief.stroke(m, [Vector2(0, -0.040), Vector2(0, 0.060)], 0.0042, 0.004, c, on)
			Relief.blob(m, [Vector2(-0.017, 0.056), Vector2(0.0, 0.062), Vector2(0.017, 0.056), Vector2(0.0, 0.102)], 0.005, c.lightened(0.05), on, Vector2(0, 0.072))
			_ring(m, Vector3(0, -0.048, 0.006), Vector3.BACK, 0.011, 0.0036, c, 6, 14)
		"reeds":  # A blade of it, with a seed head to point with.
			m.stuff = "straw"
			Relief.stroke(m, [Vector2(-0.003, -0.054), Vector2(0.001, 0.0), Vector2(0, 0.064)], [0.0030, 0.0046, 0.0034], 0.004, REED, on)
			for k in 7:
				var s := -1.0 if k % 2 else 1.0
				Relief.stroke(m, [Vector2(s * 0.001, 0.052 + 0.006 * k), Vector2(s * (0.013 - 0.001 * k), 0.066 + 0.006 * k)], [0.0044, 0.0030], 0.005, REED.lightened(0.18 if k % 2 else 0.02).lerp(Color("a55f28"), 0.25), on)
		"driftwood":
			m.stuff = "wood"
			m.tube([Vector3(0.006, -0.056, 0.009), Vector3(-0.003, -0.02, 0.010), Vector3(0.004, 0.03, 0.010), Vector3(-0.002, 0.07, 0.010), Vector3(0.001, 0.104, 0.009)], [0.0065, 0.0085, 0.0075, 0.0055, 0.0016], DRIFT.darkened(0.12), 7, 12)
			m.stick(Vector3(0.002, 0.036, 0.010), Vector3(0.018, 0.060, 0.010), 0.0040, DRIFT.darkened(0.18), 5)
	m.ball(Vector3(0, 0, 0.009), Vector3(0.012, 0.012, 0.007), _metal(m, BRASS, of).lightened(0.08), 12, 5)


## In its case, lying flat and looking up.
static func _weather_works(m: MeshKit, of: Dictionary) -> void:
	var brass := _metal(m, BRASS, of)
	var low := -0.040
	m.part(2, "set")
	for p: Array in [[-0.052, -0.030], [0.040, 0.012], [-0.040, 0.066]]:
		m.stick(Vector3(p[0], low, p[1]), Vector3(p[0], low + 0.022, p[1]), 0.0055, brass, 7)
	match String(of.get("works", "")):
		"copper":
			var c := _metal(m, COPPER, of).lightened(0.05)
			_gear(m, Vector3(-0.052, low + 0.010, -0.030), 0.060, 14, 0.008, c)
			_gear(m, Vector3(0.040, low + 0.010, 0.012), 0.048, 11, 0.008, brass)
			_gear(m, Vector3(-0.040, low + 0.010, 0.066), 0.040, 10, 0.008, c.lightened(0.12))
			_line(m, range(30).map(func(i: int) -> Vector3: return Vector3(0.050 + cos(i * 0.62) * (0.006 + 0.0010 * i), low + 0.012, -0.072 + sin(i * 0.62) * (0.006 + 0.0010 * i))), 0.0026, c.lightened(0.2), 4, 40)
		"rope", "fibre":  # Wheels of wood, with it wound round them and across.
			var what: String = of.works
			var wheels := [[-0.052, -0.030, 0.044], [0.040, 0.012, 0.038], [-0.040, 0.066, 0.028]]
			for w: Array in wheels:
				var at := Vector3(w[0], low + 0.006, w[1])
				m.stuff = "wood"
				_disc(m, at + Vector3(0, 0.018, 0), Vector3.UP, w[2], 0.004, PLANK.lightened(0.12), 18, 2)
				m.stuff = "rope" if what == "rope" else "straw"
				for k in 3:
					_ring(m, at + Vector3(0, 0.003 + 0.0062 * k, 0), Vector3.UP, w[2], 0.0046, (ROPE if what == "rope" else GRASS).darkened(0.10 * (k % 2)), 5, 20)
				_metal(m, BRASS, of)
				m.ball(at + Vector3(0, 0.022, 0), Vector3(0.008, 0.005, 0.008), brass, 8, 4)
			for l: Array in [[Vector3(-0.030, low + 0.024, -0.072), Vector3(0.058, low + 0.024, -0.024)], [Vector3(0.050, low + 0.024, 0.052), Vector3(-0.030, low + 0.024, 0.096)]]:
				_cord(m, [l[0], (l[0] + l[1]) * 0.5, l[1]], 0.0050 if what == "rope" else 0.0042, what, of, Vector3.UP, 8)
	m.stuff = ""


# --- A concertina -----------------------------------------------------------------------------------------------------

const HEX := 0.148  ## From its middle to a corner.
const BEND := 0.62  ## How far round each end is turned towards the front.
const ARC := 0.215


## Where a slice of it stands, from -1 at one end of the bellows to 1 at the other. Its x points along the bellows.
static func _slice(t: float) -> Transform3D:
	var a := t * BEND
	return Transform3D(Basis(Vector3.UP, -a), Vector3(sin(a) * ARC, HEX * 0.866 + 0.004, (1.0 - cos(a)) * ARC - 0.03))


static func _corner(at: Transform3D, i: int, r: float, x := 0.0) -> Vector3:
	return at * Vector3(x, sin(i * TAU / 6.0) * r, cos(i * TAU / 6.0) * r)


static func _concertina(m: MeshKit, of: Dictionary) -> void:
	var bellows: String = of.get("bellows", "")
	var open: bool = of.get("open", false)
	var folds := 8
	var inside := func(k: int) -> Transform3D: return _slice(-1.0 + 2.0 * k / (folds * 2.0))
	if bellows != "":
		m.part(2, "shape")
		m.stuff = {"bark": "bark", "wax": "smooth", "fibre": "wicker"}[bellows]
		var skin: Color = {"bark": Color("ecd3b8"), "wax": HONEY, "fibre": GRASS.lightened(0.10)}[bellows]
		var fold: Color = {"bark": Color("b0714f"), "wax": Color("ffd982"), "fibre": Color("53702c")}[bellows]
		for k in folds * 2:
			var a: Transform3D = inside.call(k)
			var b: Transform3D = inside.call(k + 1)
			var ra := HEX * (0.80 if k % 2 == 0 else 0.97)
			var rb := HEX * (0.97 if k % 2 == 0 else 0.80)
			for i in 6:
				m.quad(_corner(a, i, ra), _corner(b, i, rb), _corner(b, i + 1, rb), _corner(a, i + 1, ra), skin if k % 2 == 0 else skin.lerp(fold, 0.55), (a.origin + b.origin) * 0.5)
			if k % 2 == 1 and bellows != "wax":  # Bound along every fold.
				_line(m, range(7).map(func(i: int) -> Vector3: return _corner(a, i, HEX * 0.965)), 0.0030, fold, 4, 6)
		if open:
			var last: Transform3D = inside.call(folds * 2)
			for i in 6:
				m.quad(last.origin - last.basis.x * 0.030, _corner(last, i, HEX * 0.74), _corner(last, i + 1, HEX * 0.74), last.origin - last.basis.x * 0.030, DARK, last.origin - last.basis.x)
				m.quad(_corner(last, i, HEX * 0.74), _corner(last, i + 1, HEX * 0.74), _corner(last, i + 1, HEX * 0.82, 0.002), _corner(last, i, HEX * 0.82, 0.002), fold, last.origin - last.basis.x)
	else:  # Only the bare frames that it went over, and a rag of what there was.
		m.stuff = "wood"
		for t: float in [-0.52, 0.0, 0.52]:
			_line(m, range(7).map(func(i: int) -> Vector3: return _corner(_slice(t), i, HEX * 0.80)), 0.0042, DRIFT.darkened(0.12), 4, 6)
		for i: int in [1, 2, 4, 5]:
			_line(m, range(5).map(func(k: int) -> Vector3: return _corner(_slice(-1.0 + k * 0.5), i, HEX * 0.80)), 0.0036, DRIFT.darkened(0.22), 4, 8)
	m.part(1, "set")
	for s: float in [-1.0, 1.0]:
		var at := _slice(s)
		if s < 0.0:
			at.basis = at.basis * Basis(Vector3.UP, PI)
		elif open:  # Off, and lying beside it on its back.
			at = Transform3D(Basis(Vector3.UP, 0.35) * Basis(Vector3.BACK, PI * 0.5), Vector3(0.275, 0.002, 0.150))
		_place(m, at, func() -> void: _concertina_end(m, of, bellows == ""))


## One end, looking along x: a wooden block with a cut-out star in it, six keys and a strap for a hand.
static func _concertina_end(m: MeshKit, of: Dictionary, bare: bool) -> void:
	var here := Transform3D.IDENTITY
	var wood := Color("8c2f3c")
	m.stuff = "clay"
	for row: Array in [[0.0, 1.0, 0.034, 1.0, wood], [0.034, 1.0, 0.040, 0.95, wood.lightened(0.12)]]:
		for i in 6:
			m.quad(_corner(here, i, HEX * row[1], row[0]), _corner(here, i + 1, HEX * row[1], row[0]), _corner(here, i + 1, HEX * row[3], row[2]), _corner(here, i, HEX * row[3], row[2]), row[4], Vector3(-0.01, 0, 0))
	for i in 6:
		m.quad(Vector3(0.040, 0, 0), _corner(here, i, HEX * 0.95, 0.040), _corner(here, i + 1, HEX * 0.95, 0.040), Vector3(0.040, 0, 0), wood.lightened(0.04), Vector3.ZERO)
		m.quad(Vector3.ZERO, _corner(here, i, HEX, 0.0), _corner(here, i + 1, HEX, 0.0), Vector3.ZERO, DARK if bare else wood.darkened(0.35), Vector3(0.02, 0, 0))
	var brass := _metal(m, BRASS, of)
	_line(m, range(7).map(func(i: int) -> Vector3: return _corner(here, i, HEX * 0.99, 0.036)), 0.0046, brass, 5, 6)
	# Holes for the sound, each a petal round the middle, and the keys.
	m.stuff = "smooth"
	_place(m, Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.040, 0, 0)), func() -> void:
		var on := Relief.flat()
		for i in 12:
			var d := Vector2.from_angle((i + 0.5) * TAU / 12.0)
			Relief.stroke(m, [d * 0.082, d * 0.106], [0.0040, 0.0072], 0.0010, Color("f3cf85") if i % 2 else DARK, on)
		for i in 6:
			var p := Vector2([-1, 0, 1][i % 3] * 0.024, 0.020 if i < 3 else -0.020) + Vector2(0.026, 0)
			Relief.disc(m, p, 0.0085, 0.011, CREAM, on, 0.0, null, 10))
	brass = _metal(m, BRASS, of)
	var ends := [Vector3(0.042, 0.094, 0.034), Vector3(0.042, -0.094, 0.034)]
	for e: Vector3 in ends:
		m.ball(e, Vector3(0.007, 0.011, 0.011), brass.lightened(0.12), 10, 5)
	var straps: String = of.get("straps", "")
	if straps != "":
		m.part(3, "rope")
		_cord(m, [ends[0], Vector3(0.066, 0.055, 0.037), Vector3(0.076, 0.0, 0.040), Vector3(0.066, -0.055, 0.037), ends[1]], 0.0090 if straps == "rope" else 0.0088, straps, of, Vector3.RIGHT, 12)
		m.part(1, "set")


# --- A ship's compass -------------------------------------------------------------------------------------------------

const CASE := 0.270


static func _compass(m: MeshKit, of: Dictionary) -> void:
	var open: bool = of.get("open", false)
	var wood := Color("7a452c")
	var half := CASE * 0.5
	m.stuff = "wood"
	for s: float in [-1.0, 1.0]:
		Kitchenware.slab(m, Vector3(0, 0.080, s * (half - 0.010)), Vector3(CASE, 0.150, 0.020), Kitchenware.grain(m, wood), 40.0, Vector3.ZERO, 12)
		Kitchenware.slab(m, Vector3(s * (half - 0.010), 0.080, 0), Vector3(0.020, 0.150, CASE - 0.004), Kitchenware.grain(m, wood, false), 40.0, Vector3.ZERO, 12)
	Kitchenware.slab(m, Vector3(0, 0.011, 0), Vector3(CASE + 0.026, 0.022, CASE + 0.026), Kitchenware.grain(m, wood.darkened(0.12)), 26.0, Vector3.ZERO, 20)
	m.stuff = "cloth"
	m.box(Vector3(0, 0.090, 0), Vector3(CASE - 0.03, 0.02, CASE - 0.03), DARK, Vector3.ZERO, 0.0)
	var brass := _metal(m, BRASS, of)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			for y: float in [0.036, 0.136]:
				m.box(Vector3(x * (half - 0.010), y, z * (half - 0.010)), Vector3(0.026, 0.024, 0.026), brass, Vector3.ZERO, 0.0)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * (half + 0.004), 0.110, 0), Vector3(0.007, 0.017, 0.017), brass, 10, 6)
		_line(m, [Vector3(s * (half + 0.008), 0.110, -0.030), Vector3(s * (half + 0.012), 0.076, -0.024), Vector3(s * (half + 0.012), 0.070, 0.0), Vector3(s * (half + 0.012), 0.076, 0.024), Vector3(s * (half + 0.008), 0.110, 0.030)], 0.0050, brass, 6, 12)
	m.stuff = "smooth"  # A star let into the front.
	_place(m, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.084, half)), func() -> void:
		var flat := Relief.flat()
		Relief.disc(m, Vector2.ZERO, 0.046, 0.0020, Color("1f6f86"), flat, 0.0, null, 24)
		Relief.blob(m, range(16).map(func(k: int) -> Vector2: return Vector2.from_angle(k * TAU / 16.0) * [0.040, 0.012, 0.026, 0.012][k % 4]), 0.0040, CREAM, flat, Vector2.ZERO, 0.0018))
	brass = _metal(m, BRASS, of)
	_ring(m, Vector3(0, 0.084, half), Vector3.BACK, 0.047, 0.0040, brass, 6, 24)
	# The bowl and the card with its star.
	var card := 0.158
	HomeKit.turned(m, Vector3.ZERO, [[0.095, 0.080], [0.140, 0.112], [0.170, 0.117], [0.174, 0.113], [0.172, 0.107], [card, 0.106]], _aged(m, BRASS, of), 32)
	m.stuff = "smooth"
	_disc(m, Vector3(0, card, 0), Vector3.UP, 0.107, 0.001, Color("fdf3d8"), 32, 2)
	var on := func(x: float, y: float, high: float) -> Vector3: return Vector3(x, card + 0.0008 + high, -y)
	for i in 24:
		var d := Vector2.from_angle(i * TAU / 24.0)
		Relief.stroke(m, [d * (0.092 if i % 6 else 0.086), d * 0.099], 0.0016 if i % 6 else 0.0034, 0.0010, Color("35505f"), on)
	for i: int in [1, 3, 5, 7, 0, 2, 4, 6]:  # Each point of the star is half dark and half light.
		var d := Vector2.from_angle(i * TAU / 8.0 + PI * 0.5)
		var long := 0.080 if i % 2 == 0 else 0.052
		var side := Vector2(-d.y, d.x)
		for s: float in [-1.0, 1.0]:
			var tint: Color = [[Color("1f6f86"), Color("8cc8cb")], [Color("d9a03c"), Color("f4d489")]][i % 2][0 if s > 0.0 else 1]
			var lift := 0.0016 + (0.0012 if i % 2 == 0 else 0.0)
			var a: Vector3 = on.call(0.0, 0.0, lift)
			var b: Vector3 = on.call(d.x * long, d.y * long, lift)
			var e: Vector2 = (d + side * s).normalized() * (0.024 if i % 2 == 0 else 0.018)
			m.quad(a, b, on.call(e.x, e.y, lift), a, tint, a - Vector3.UP)
	if of.get("needle", "") == "":
		_metal(m, BRASS, of)
		m.ball(Vector3(0, card + 0.002, 0), Vector3(0.008, 0.004, 0.008), brass, 10, 4)
		m.stuff = "cloth"
		_disc(m, Vector3(0, card + 0.0055, 0), Vector3.UP, 0.0045, 0.0008, DARK, 8, 1)
	elif of.get("still", true):
		m.part(2, "set")
		_place(m, Transform3D(Basis(Vector3.UP, 0.42), NEEDLE_AT), func() -> void: needle(m, of))
	# The top, with the glass in it. It lies against the side while the box is open.
	m.part(3, "set")
	_place(m, Transform3D(Basis(Vector3.UP, 0.18) * Basis(Vector3.BACK, 1.22), Vector3(half + 0.082, 0.140, 0.020)) if open else Transform3D(Basis.IDENTITY, Vector3(0, 0.163, 0)), func() -> void: _compass_top(m, of, wood))


## A square board with a round hole and what was put in the hole, lying flat.
static func _compass_top(m: MeshKit, of: Dictionary, wood: Color) -> void:
	m.stuff = "wood"
	var half := CASE * 0.5 + 0.008
	m.surf(40, 5, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var k := 1.0 / maxf(absf(cos(a)), absf(sin(a)))
		var row: Array = [[0.0, 0.0], [1.0, 0.0], [1.0, 0.014], [0.97, 0.018], [0.0, 0.018], [0.0, 0.0]][roundi(v * 5)]
		var out: float = lerpf(0.114, half * minf(k, 1.36), row[0])
		return Vector3(cos(a) * out, row[1], sin(a) * out), func(_u: float, v: float, p: Vector3) -> Color: return wood.lightened(0.10 + 0.05 * sin(p.x * 60.0 + 2.0 * sin(p.z * 14.0))) if v > 0.3 else wood, true)
	var brass := _metal(m, BRASS, of)
	_ring(m, Vector3(0, 0.020, 0), Vector3.UP, 0.114, 0.0085, brass, 7, 32)
	for i in 4:
		var a := (i + 0.5) * TAU / 4.0
		m.ball(Vector3(cos(a), 0, sin(a)) * 0.158 + Vector3(0, 0.018, 0), Vector3(0.008, 0.004, 0.008), brass, 8, 4)
	match String(of.get("pane", "")):
		"glass":
			m.stuff = "eye"
			_ring(m, Vector3(0, 0.024, 0), Vector3.UP, 0.1045, 0.0034, SEA_GLASS, 6, 30)
			_gleam(m, Transform3D(Basis.IDENTITY, Vector3(0, 0.023, 0)), 0.104, 0.012)
		"wax":  # Poured round the edge and run in towards the middle.
			m.stuff = "smooth"
			m.surf(48, 4, func(u: float, v: float) -> Vector3:
				var a := u * TAU
				var run := 0.018 + 0.010 * sin(a * 5.0) + 0.007 * sin(a * 8.0 + 1.0)
				var r := lerpf(0.110, 0.104 - run, [0.0, 0.25, 0.75, 1.0, 1.0][roundi(v * 4)])
				return Vector3(cos(a) * r, [0.020, 0.030, 0.029, 0.023, 0.018][roundi(v * 4)], sin(a) * r), func(_u: float, v: float, _p: Vector3) -> Color: return Color("ffcf68").lerp(HONEY, v), true)
			for i in 3:
				m.ball(Vector3(cos(i * 2.1 + 0.4) * 0.085, 0.027, sin(i * 2.1 + 0.4) * 0.085), Vector3(0.007, 0.004, 0.007), Color("ffe3a0"), 8, 4)
		"shells":  # Thin round ones set on edge all round it, like petals.
			for i in 10:
				var a := i * TAU / 10.0
				_scallop(m, Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.10), Vector3(sin(a), 0, cos(a)) * 0.090 + Vector3(0, 0.021, 0)), 0.0225, PEARL if i % 2 else Color("fff6ec"), ROSE, 0.22)
		_:  # Bare clips.
			for i in 4:
				var a := i * TAU / 4.0 + 0.3
				_metal(m, BRASS, of)
				m.box(Vector3(cos(a), 0, sin(a)) * 0.104 + Vector3(0, 0.024, 0), Vector3(0.020, 0.005, 0.013), brass.lightened(0.15), Vector3(0, -a, 0.3), 0.0)


## The compass's needle, lying flat round its own middle and pointing away from the front.
static func needle(m: MeshKit, of: Dictionary) -> void:
	var on := Relief.flat()
	if of.get("needle", "copper") == "shells":  # Two long thin ones, point to point, the dark one north.
		m.stuff = "smooth"
		for s: float in [-1.0, 1.0]:
			m.surf(8, 14, func(u: float, v: float) -> Vector3:
				var r := 0.0115 * (1.0 - v) * (1.10 if roundi(v * 14) % 2 else 0.82) + 0.0008
				return Vector3(cos(u * TAU) * r, 0.007 + sin(u * TAU) * r * 0.8, -s * lerpf(0.004, 0.084, v)), func(_u: float, v: float, _p: Vector3) -> Color:
					return (Color("9c4a63") if s > 0.0 else Color("fff3e8")).lerp(Color("5f2743") if s > 0.0 else ROSE, 0.6 if roundi(v * 14) % 2 == 0 else 0.0), true)
	else:
		var c := _metal(m, COPPER, of).lightened(0.04)
		Relief.blob(m, [Vector2(-0.013, 0.0), Vector2(0, -0.006), Vector2(0.013, 0.0), Vector2(0.0, 0.086)], 0.009, c, on, Vector2(0, 0.012))
		Relief.blob(m, [Vector2(-0.013, 0.0), Vector2(0, 0.006), Vector2(0.013, 0.0), Vector2(0.0, -0.076)], 0.009, Color("53646e"), on, Vector2(0, -0.012))
	m.ball(Vector3(0, 0.010, 0), Vector3(0.010, 0.007, 0.010), _metal(m, BRASS, of).lightened(0.15), 10, 5)


# --- Somebody's -------------------------------------------------------------------------------------------------------


## A shop bell on a curled bracket.
static func _bell(m: MeshKit, of: Dictionary) -> void:
	var bracket: String = of.get("bracket", "")
	var pull: String = of.get("pull", "")
	var top := Vector3(0.045, 0.258, 0) if bracket != "" else Vector3(0.0, 0.142, 0)  # Where the bell's loop is. Without a bracket it stands on the ground.
	if bracket == "copper":
		m.part(1, "post")
		var c := _metal(m, COPPER, of)
		Kitchenware.slab(m, Vector3(-0.128, 0.195, 0), Vector3(0.014, 0.250, 0.050), c.darkened(0.08), 5.0, Vector3.ZERO, 12)
		for y: float in [0.100, 0.290]:
			m.ball(Vector3(-0.120, y, 0), Vector3(0.006, 0.010, 0.010), _metal(m, BRASS, of).lightened(0.1), 9, 5)
		c = _metal(m, COPPER, of)
		_line(m, [Vector3(-0.124, 0.240, 0), Vector3(-0.075, 0.315, 0), Vector3(0.0, 0.330, 0), Vector3(0.075, 0.312, 0), Vector3(0.092, 0.268, 0), Vector3(0.060, 0.262, 0), Vector3(0.045, 0.276, 0), Vector3(0.060, 0.290, 0)], 0.0090, c.lightened(0.05), 8, 36)
		_line(m, [Vector3(-0.124, 0.140, 0), Vector3(-0.085, 0.165, 0), Vector3(-0.062, 0.220, 0), Vector3(-0.030, 0.262, 0), Vector3(-0.020, 0.300, 0), Vector3(-0.045, 0.302, 0), Vector3(-0.048, 0.280, 0)], 0.0062, c.lightened(0.12), 7, 28)
	elif bracket == "driftwood":
		m.part(1, "post")
		m.stuff = "wood"
		m.tube([Vector3(-0.128, 0.060, 0), Vector3(-0.120, 0.150, 0.004), Vector3(-0.128, 0.240, 0), Vector3(-0.120, 0.335, 0)], [0.017, 0.024, 0.020, 0.013], DRIFT, 9, 12)
		m.tube([Vector3(-0.120, 0.190, 0), Vector3(-0.078, 0.268, 0), Vector3(-0.010, 0.302, 0), Vector3(0.055, 0.292, 0), Vector3(0.100, 0.310, 0)], [0.020, 0.017, 0.015, 0.013, 0.006], DRIFT.lightened(0.05), 9, 16)
		m.tube([Vector3(-0.020, 0.300, 0), Vector3(0.010, 0.328, 0.010), Vector3(0.022, 0.340, 0.014)], [0.009, 0.007, 0.003], DRIFT.darkened(0.08), 6, 5)
		m.stuff = "rope"
		_ring(m, Vector3(0.045, 0.292, 0), Vector3.RIGHT, 0.018, 0.005, ROPE, 5, 14)
	m.part(1, "hang")
	var brass := _metal(m, BRASS, of)
	var aged := _aged(m, BRASS, of, 34.0)
	_ring(m, top + Vector3(0, 0.008, 0), Vector3.BACK, 0.013, 0.0045, brass, 6, 14)
	HomeKit.turned(m, top, [[-0.030, 0.0], [-0.128, 0.074], [-0.139, 0.090], [-0.141, 0.095], [-0.134, 0.097], [-0.112, 0.080], [-0.085, 0.066], [-0.060, 0.061], [-0.035, 0.055], [-0.016, 0.042], [-0.005, 0.020], [0.0, 0.0]], func(u: float, v: float, p: Vector3) -> Color:
		return DARK if v < 0.10 else (brass.lightened(0.18) if v > 0.60 and v < 0.67 else aged.call(u, v, p)), 28)
	_ring(m, top - Vector3(0, 0.104, 0), Vector3.UP, 0.0755, 0.0034, brass.darkened(0.15), 5, 28)
	if pull != "":
		m.part(2, "rope")
		m.stuff = "iron"
		m.ball(top - Vector3(0, 0.140, 0), 0.020, Color("6a6570"), 12, 7)
		var low := Vector3(top.x, 0.040, 0) if bracket != "" else top + Vector3(0.150, -0.130, 0.060)
		var from := top - Vector3(0, 0.150, 0) if bracket != "" else top + Vector3(0.090, -0.130, 0.060)
		_cord(m, [from, (from + low) * 0.5 + Vector3(0.004, 0, 0.004), low], 0.0066 if pull != "reeds" else 0.0052, pull, of, Vector3.BACK, 8)
		m.stuff = {"rope": "rope", "reeds": "straw", "fibre": "straw"}[pull]
		var tint: Color = {"rope": ROPE, "reeds": REED, "fibre": GRASS}[pull]
		if pull == "rope":
			m.ball(low, Vector3(0.017, 0.015, 0.017), tint.darkened(0.06), 9, 6, 0.08)
		else:
			_ring(m, low, Vector3.UP, 0.006, 0.0050, tint.darkened(0.2), 5, 10)
		for i in 7:  # Its frayed end.
			var a := i * TAU / 7.0
			m.stick(low - Vector3(0, 0.004, 0), low + Vector3(cos(a) * 0.017, -0.038, sin(a) * 0.017), 0.0040, m.vary(tint, 0.06), 4)


## How an ear trumpet runs, from the ear to the mouth: where, and how wide.
const HORN := [[Vector3(0.150, 0.262, 0.0), 0.010], [Vector3(0.147, 0.205, 0.0), 0.0125], [Vector3(0.132, 0.130, 0.002), 0.017], [Vector3(0.088, 0.066, 0.006), 0.024], [Vector3(0.022, 0.056, 0.012), 0.034], [Vector3(-0.034, 0.108, 0.022), 0.048], [Vector3(-0.066, 0.192, 0.040), 0.066], [Vector3(-0.090, 0.270, 0.066), 0.096], [Vector3(-0.100, 0.302, 0.080), 0.122]]


static func _on_horn(t: float, a: float, out := 0.0) -> Vector3:
	var path := HORN.map(func(h: Array) -> Vector3: return h[0])
	var n := HORN.size() - 1
	var at := func(x: float) -> Vector3:
		x = clampf(x, 0.0, 1.0) * n
		var i := mini(int(x), n - 1)
		return (path[i] as Vector3).cubic_interpolate(path[i + 1], path[i - 1] if i > 0 else path[0] * 2.0 - path[1], path[i + 2] if i + 2 <= n else path[n] * 2.0 - path[n - 1], x - i)
	var x := clampf(t, 0.0, 1.0) * n
	var i := mini(int(x), n - 1)
	var r: float = cubic_interpolate(HORN[i][1], HORN[i + 1][1], HORN[maxi(i - 1, 0)][1], HORN[mini(i + 2, n)][1], x - i) + out
	var d: Vector3 = (at.call(t + 0.02) - at.call(t - 0.02)).normalized()
	var side := d.cross(Vector3.BACK).normalized()  # A quarter turn round from it is the front.
	return at.call(t) + (side * cos(a) + side.cross(d) * sin(a)) * r


static func _trumpet(m: MeshKit, of: Dictionary) -> void:
	m.xf = m.xf * Transform3D(Basis.from_scale(Vector3.ONE * 1.13), Vector3(0, -0.028, 0))
	var c := _metal(m, Color("c0602f"), of)
	var aged := _aged(m, Color("c0602f"), of, 30.0)
	m.surf(22, 40, func(u: float, v: float) -> Vector3: return _on_horn(v, u * TAU), func(u: float, v: float, p: Vector3) -> Color:
		return (aged.call(u, v, p) as Color).lerp(c.lightened(0.18), 0.5 * smoothstep(0.70, 1.0, v)).darkened(0.14 * smoothstep(0.10, 0.03, p.y)), true, true)
	m.stuff = "smooth"
	m.surf(22, 5, func(u: float, v: float) -> Vector3: return _on_horn(lerpf(1.0, 0.66, v), u * TAU, lerpf(-0.003, -0.012, minf(v * 2.0, 1.0)) if v < 1.0 else -0.045), func(_u: float, v: float, _p: Vector3) -> Color: return Color("b56a45").lerp(Color("3a2023"), smoothstep(0.0, 0.8, v)), true)
	var brass := _metal(m, BRASS, of)
	_loop(m, func(a: float) -> Vector3: return _on_horn(1.0, a), 0.0075, brass, 7, 36)
	for t: float in [0.13, 0.36]:
		_loop(m, func(a: float) -> Vector3: return _on_horn(t, a), 0.0048, brass, 5, 20)
	m.stuff = "smooth"  # The end that goes in the ear.
	var ear := _on_horn(0.0, 0.0, -0.010)
	m.tube([ear - Vector3(0, 0.012, 0), ear + Vector3(0, 0.010, 0), ear + Vector3(0, 0.026, 0), ear + Vector3(0, 0.040, 0)], [0.013, 0.0155, 0.022, 0.015], CREAM, 14, 8)
	brass = _metal(m, BRASS, of)
	# The split down its front, from the mouth.
	var zig := range(12).map(func(i: int) -> Vector2: return Vector2(lerpf(0.985, 0.46, i / 11.0), PI * 0.5 - 0.10 + (0.10 if i % 2 else -0.10)))
	m.part(2, "set")
	match String(of.get("split", "")):
		"copper":  # A strip of new copper, riveted on.
			c = _metal(m, Color("ffb07a"), of).lightened(0.15)
			m.surf(6, 12, func(u: float, v: float) -> Vector3: return _on_horn(lerpf(0.985, 0.44, v), PI * 0.5 - 0.10 + (u - 0.5) * 0.74 * lerpf(1.0, 1.35, v), 0.0050 if u > 0.05 and u < 0.95 else 0.0), c, false, true)
			for i in 6:
				for s: float in [-1.0, 1.0]:
					var t := lerpf(0.94, 0.49, i / 5.0)
					m.ball(_on_horn(t, PI * 0.5 - 0.10 + s * 0.27 * lerpf(1.0, 1.35, i / 5.0), 0.006), 0.0052, brass.lightened(0.15), 6, 4)
		"wax":
			m.stuff = "smooth"
			m.tube(zig.map(func(p: Vector2) -> Vector3: return _on_horn(lerpf(0.46, 0.955, inverse_lerp(0.46, 0.985, p.x)), p.y, 0.001)), range(12).map(func(i: int) -> float: return lerpf(0.0135, 0.0060, i / 11.0)), HONEY.lightened(0.08), 8, 33)
			for i in 4:  # Where it ran before it set.
				var p: Vector2 = zig[1 + i * 2]
				var from := _on_horn(p.x, p.y, 0.004)
				var to := _on_horn(p.x - 0.045 - 0.012 * (i % 2), p.y + 0.16, 0.003)
				m.tube([from, (from + to) * 0.5, to], [0.0080, 0.0056, 0.0085], Color("ffc85e"), 7, 5)
		"shells":
			for i in 8:
				var t := lerpf(0.94, 0.48, i / 7.0)
				var a := PI * 0.5 - 0.10 + (0.05 if i % 2 else -0.05)
				var at := _on_horn(t, a, 0.001)
				var up := (_on_horn(t, a, 0.02) - at).normalized()
				var along := (_on_horn(t + 0.03, a) - at)
				along = (along - up * along.dot(up)).normalized()
				_scallop(m, Transform3D(Basis(along.cross(up) * -1.0, up, -along), at), lerpf(0.030, 0.0175, i / 7.0), PEARL if i % 2 else Color("fff6ec"), ROSE, 0.40)
		_:
			m.stuff = "cloth"
			var wide := func(v: float) -> float: return lerpf(0.20, 0.05, v)
			m.surf(2, 11, func(u: float, v: float) -> Vector3:
				var p: Vector2 = zig[roundi(v * 11)]
				return _on_horn(p.x, p.y + (u - 0.5) * wide.call(v) * 2.0, 0.0022), DARK, false, true)
			c = _metal(m, Color("e0905c"), of)
			for s: float in [-1.0, 1.0]:
				_line(m, range(12).map(func(i: int) -> Vector3: return _on_horn(zig[i].x, zig[i].y + s * wide.call(i / 11.0), 0.0022)), 0.0026, c, 4, 11)


## A small painted board on a post, for a line of one.
static func _board(m: MeshKit, of: Dictionary) -> void:
	var post: String = of.get("post", "")
	var tie: String = of.get("tie", "")
	var size := Vector3(0.460, 0.270, 0.026)
	var at := Vector3(0, 0.575, 0.034) if post != "" else Vector3(0, size.y * 0.5 + 0.030, 0.034)
	m.stuff = "wood"
	match post:
		"planks":
			m.part(1, "post")
			m.stuff = "wood"
			Kitchenware.slab(m, Vector3(0, 0.375, -0.004), Vector3(0.050, 0.750, 0.042), Kitchenware.grain(m, PLANK, false), 24.0, Vector3.ZERO, 12)
			Kitchenware.slab(m, Vector3(0, 0.014, 0), Vector3(0.300, 0.028, 0.055), Kitchenware.grain(m, PLANK.darkened(0.12)), 20.0, Vector3.ZERO, 12)
			Kitchenware.slab(m, Vector3(0, 0.040, 0), Vector3(0.055, 0.028, 0.240), Kitchenware.grain(m, PLANK.darkened(0.06), false), 20.0, Vector3.ZERO, 12)
		"driftwood":
			m.part(1, "post")
			m.stuff = "wood"
			m.tube([Vector3(0.022, 0.0, 0.0), Vector3(-0.014, 0.16, 0.004), Vector3(0.012, 0.34, -0.008), Vector3(0.0, 0.56, -0.006), Vector3(0.012, 0.75, -0.008)], [0.036, 0.029, 0.025, 0.025, 0.015], DRIFT, 9, 18)
			m.tube([Vector3(0.006, 0.300, -0.004), Vector3(0.058, 0.360, 0.004), Vector3(0.072, 0.405, 0.000)], [0.015, 0.011, 0.004], DRIFT.darkened(0.08), 7, 6)
			for i in 3:
				var a := i * TAU / 3.0 + 0.5
				m.tube([Vector3(0.012, 0.070, 0), Vector3(cos(a) * 0.065 + 0.012, 0.024, sin(a) * 0.055), Vector3(cos(a) * 0.125, 0.006, sin(a) * 0.105)], [0.020, 0.016, 0.006], DRIFT.darkened(0.05 * i), 7, 8)
		_:  # What is left of it, snapped off.
			m.tube([Vector3(0, 0.0, -0.004), Vector3(0, at.y + 0.12, -0.004)], [0.021, 0.021], Color("8b7a63"), 9, 3)
			for i in 5:
				var a := i * TAU / 5.0
				m.stick(Vector3(cos(a) * 0.012, at.y + 0.10, sin(a) * 0.012 - 0.004), Vector3(cos(a) * 0.015, at.y + 0.150 + 0.022 * (i % 3), sin(a) * 0.014 - 0.004), 0.0075, Color("c8a878"), 4)
			for s: float in [-1.0, 1.0]:  # It is propped against two stones.
				m.stuff = "stone"
				m.ball(Vector3(s * 0.150, 0.020, 0.034), Vector3(0.048, 0.026, 0.042), HomeKit.STONE, 10, 6, 0.06)
				m.stuff = "wood"
	m.part(2, "hang")
	var lean := -0.035 if tie != "" else -0.12
	_place(m, Transform3D(Basis(Vector3.BACK, lean), at), func() -> void:
		m.stuff = "smooth"
		var blue := Color("2d7f8e")
		Relief.slab(m, Vector3.ZERO, size, func(_u: float, _v: float, p: Vector3) -> Color:
			var worn := smoothstep(0.50, 0.95, sin(p.x * 17.0 + 1.3) * sin(p.y * 31.0 + p.x * 9.0)) * 0.35 + smoothstep(0.218, 0.232, absf(p.x)) * 0.5
			return blue.lerp(Color("cdb68c"), worn), 11.0, 40)
		m.stuff = "smooth"
		_place(m, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, size.z * 0.5)), func() -> void:
			var on := Relief.flat()
			var edge := [Vector2(-0.208, -0.112), Vector2(0.208, -0.112), Vector2(0.208, 0.112), Vector2(-0.208, 0.112)]
			for i in 4:
				Relief.stroke(m, [edge[i], edge[(i + 1) % 4]], 0.0034, 0.0022, CREAM, on)
			CarvedLetters.write(m, "QUEUE", Vector2(0.330, 0.096), 0.0042, CREAM, func(x: float, y: float, high: float) -> Vector3: return on.call(x, y + 0.046, high))
			CarvedLetters.write(m, "HERE", Vector2(0.200, 0.092), 0.0042, CREAM, func(x: float, y: float, high: float) -> Vector3: return on.call(x - 0.068, y - 0.052, high))
			var gold := Color("f6bd45")
			Relief.stroke(m, [Vector2(0.066, -0.052), Vector2(0.140, -0.052)], 0.0100, 0.0046, gold, on)
			Relief.blob(m, [Vector2(0.128, -0.052), Vector2(0.126, -0.084), Vector2(0.180, -0.052), Vector2(0.126, -0.020)], 0.0050, gold, on, Vector2(0.142, -0.052)))
		m.stuff = "cloth"
		for s: float in [-1.0, 1.0]:  # The two holes that something goes through.
			_disc(m, Vector3(s * 0.030, 0.1225, size.z * 0.5 + 0.0004), Vector3.BACK, 0.0078, 0.0008, DARK, 10, 1)
		if tie != "":
			m.part(3, "rope")
			var thick := 0.0082 if tie != "reeds" else 0.0062
			var z := size.z * 0.5 + 0.006
			for k in 2:
				var x := 0.030
				_cord(m, [Vector3(-x, 0.122, z - 0.004), Vector3(-x * 0.9, 0.142 + 0.004 * k, z - 0.004 * k), Vector3(-x * 0.9, 0.152 + 0.008 * k, -0.045), Vector3(x * 0.9, 0.152 + 0.008 * k, -0.045), Vector3(x * 0.9, 0.142 + 0.004 * k, z - 0.004 * k), Vector3(x, 0.122, z - 0.004)].slice(0, 6), thick, tie, of, Vector3.UP, 12)
			_cord(m, [Vector3(-0.030, 0.122, z), Vector3(0, 0.116, z + 0.007), Vector3(0.030, 0.122, z)], thick, tie, of, Vector3.BACK, 6)
			for s: float in [-1.0, 1.0]:
				_cord(m, [Vector3(0, 0.117, z + 0.008), Vector3(s * 0.020, 0.100, z + 0.010), Vector3(s * 0.034, 0.076, z + 0.004)], thick * 0.9, tie, of, Vector3.BACK, 5)
			m.stuff = "rope" if tie == "rope" else "straw"
			m.ball(Vector3(0, 0.117, z + 0.008), Vector3(0.014, 0.011, 0.010), {"rope": ROPE, "reeds": REED, "fibre": GRASS}[tie].darkened(0.08), 8, 5))


const BLUE := Color("1c5fd0")


## A lamp from a stage. It points one way, up over whoever is on.
static func _lamp(m: MeshKit, of: Dictionary) -> void:
	var pane: String = of.get("pane", "")
	var iron := Color("4c4a5a")
	m.stuff = "iron"
	# Its foot and the fork it hangs in.
	HomeKit.turned(m, Vector3.ZERO, [[0.0, 0.0], [0.0, 0.126], [0.012, 0.130], [0.024, 0.116], [0.034, 0.050], [0.060, 0.024], [0.080, 0.022]], iron, 24)
	var brass := _metal(m, BRASS, of)
	_line(m, [Vector3(-0.158, 0.300, 0), Vector3(-0.158, 0.170, 0), Vector3(-0.110, 0.098, 0), Vector3(0, 0.080, 0), Vector3(0.110, 0.098, 0), Vector3(0.158, 0.170, 0), Vector3(0.158, 0.300, 0)], 0.0115, brass, 8, 30)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.166, 0.300, 0), Vector3(0.016, 0.026, 0.026), brass.lightened(0.06), 12, 7)
	_place(m, Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.24), Vector3(0, 0.300, 0)), func() -> void:  # Flat and looking up, as it is drawn here, is the way it shines.
		m.stuff = "iron"
		HomeKit.turned(m, Vector3.ZERO, [[-0.150, 0.0], [-0.150, 0.046], [-0.140, 0.062], [-0.128, 0.068], [-0.110, 0.110], [-0.080, 0.132], [0.070, 0.138]], Color("3d5160"), 30)
		HomeKit.turned(m, Vector3.ZERO, [[0.062, 0.138], [0.066, 0.152], [0.086, 0.152], [0.092, 0.144], [0.086, 0.128], [0.040, 0.124]], _metal(m, BRASS, of), 32)
		m.stuff = "iron"
		for i in 5:  # Slots that the heat goes out of.
			var a := PI * 1.5 + (i - 2) * 0.34
			m.stuff = "cloth"
			m.box(Vector3(cos(a) * 0.1325, -0.045, sin(a) * 0.1325), Vector3(0.006, 0.050, 0.016), DARK, Vector3(0, -a, 0), 0.0)
		# Doors above and below, to keep the light in.
		m.stuff = "iron"
		for each: Array in [[-1.0, 0.95], [1.0, 1.05]]:
			_place(m, Transform3D(Basis(Vector3.RIGHT, each[0] * each[1]), Vector3(0, 0.084, each[0] * 0.138)), func() -> void:
				Kitchenware.slab(m, Vector3(0, 0.0, each[0] * 0.040), Vector3(0.200, 0.008, 0.084), Color("3d5160").lightened(0.10), 30.0, Vector3.ZERO, 12))
		m.stuff = "smooth"
		_disc(m, Vector3(0, 0.040, 0), Vector3.UP, 0.126, 0.001, DARK, 24, 1))
	_place(m, Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.24), Vector3(0, 0.300, 0)), func() -> void: _blue_pane(m, pane))
	# Something to turn it by.
	m.part(3, "hang")
	var spin := Transform3D(Basis(Vector3.RIGHT, -0.24), Vector3(0, 0.300, 0))
	var ends := [spin * Vector3(-0.078, 0.112, -0.030), spin * Vector3(0.078, 0.112, -0.030)]
	brass = _metal(m, BRASS, of)
	for e: Vector3 in ends:
		m.ball(e, Vector3(0.015, 0.015, 0.015), brass, 9, 6)
	var handle: String = of.get("handle", "")
	if handle != "":
		var y := 0.545
		if handle == "copper":
			_cord(m, [ends[0], Vector3(-0.076, y - 0.035, ends[0].z - 0.018), Vector3(-0.045, y - 0.010, ends[0].z - 0.022), Vector3(0.045, y - 0.010, ends[0].z - 0.022), Vector3(0.076, y - 0.035, ends[0].z - 0.018), ends[1]], 0.0095, handle, of, Vector3.BACK, 24)
		else:
			_cord(m, [ends[0], Vector3(-0.078, y - 0.050, ends[0].z - 0.014), Vector3(0, y - 0.012, ends[0].z - 0.020), Vector3(0.078, y - 0.050, ends[0].z - 0.014), ends[1]], 0.0115 if handle == "rope" else 0.0105, handle, of, Vector3.BACK, 18)


static func _blue_pane(m: MeshKit, pane: String) -> void:
	m.part(2, "set")
	match pane:
		"glass":  # Deep and clear, with light standing in it.
			m.stuff = "eye"
			_disc(m, Vector3(0, 0.060, 0), Vector3.UP, 0.130, 0.036, func(_u: float, v: float, p: Vector3) -> Color:
				return BLUE.lerp(Color("4fb2ff"), 0.75 * smoothstep(0.05, 0.12, Vector2(p.x, p.z - 0.05).length()) * smoothstep(0.0, 0.10, p.z)).lerp(Color("123a96"), 0.6 * smoothstep(0.35, 0.0, v)), 30, 8)
			_gleam(m, Transform3D(Basis.IDENTITY, Vector3(0, 0.061, 0)), 0.130, 0.036)
		"wax":  # Milky, and run a little at its lower edge.
			m.stuff = "plaster"
			_disc(m, Vector3(0, 0.060, 0), Vector3.UP, 0.130, 0.024, func(u: float, v: float, _p: Vector3) -> Color:
				return Color("7fa6df").lerp(Color("a9c6ee"), 0.5 + 0.5 * sin(u * TAU * 2.0 + v * 9.0)), 30, 7)
			m.stuff = "smooth"
			for i in 7:
				var a := PI * 0.5 + (i - 3) * 0.27
				m.ball(Vector3(cos(a) * 0.117, 0.068, sin(a) * 0.117), Vector3(0.021, 0.012 + 0.004 * (i % 2), 0.021), Color("8fb3e6"), 9, 5)
		"shells":  # Thin ones, laid like tiles.
			m.stuff = "smooth"
			_disc(m, Vector3(0, 0.056, 0), Vector3.UP, 0.130, 0.014, Color("2c53a5"), 28, 2)
			for ring: Array in [[8, 0.094, 0.040], [5, 0.050, 0.034]]:
				for i in ring[0]:
					var a: float = i * TAU / ring[0]
					_scallop(m, Transform3D(Basis(Vector3.UP, a + PI) * Basis(Vector3.RIGHT, 0.22), Vector3(sin(a), 0, cos(a)) * ring[1] + Vector3(0, 0.070 if ring[0] == 8 else 0.084, 0)), ring[2], Color("8fc0f0") if i % 2 else Color("6ea6e6"), Color("2c5fc0"), 0.20, 16)
			m.ball(Vector3(0, 0.098, 0), Vector3(0.018, 0.010, 0.018), Color("e8f3ff"), 10, 5)
		_:  # One corner of the old blue, and the crack that ran across it.
			m.stuff = "eye"
			for shard: Array in [[0.3, [Vector2(0.126, 0.0), Vector2(0.100, 0.070), Vector2(0.052, 0.050), Vector2(0.074, -0.010)]], [2.9, [Vector2(0.126, 0.0), Vector2(0.110, 0.052), Vector2(0.078, 0.020)]], [4.6, [Vector2(0.126, -0.02), Vector2(0.118, 0.042), Vector2(0.070, 0.022)]]]:
				var points: Array = shard[1].map(func(p: Vector2) -> Vector2: return p.rotated(shard[0]))
				var middle: Vector2 = points.reduce(func(sum: Vector2, p: Vector2) -> Vector2: return sum + p / points.size(), Vector2.ZERO)
				Relief.blob(m, points, 0.004, BLUE.lightened(0.10), Relief.flat(), middle, 0.062)


# --- Two that take both arms ------------------------------------------------------------------------------------------


## A ship's anchor, standing on its curve among some stones and leaning back a little.
static func _anchor(m: MeshKit, of: Dictionary) -> void:
	m.stuff = "stone"
	for each: Array in [[-0.135, 0.050, 0.055, 0.100], [0.140, 0.045, 0.045, 0.090], [0.020, 0.040, 0.130, 0.085], [-0.010, 0.060, -0.120, 0.120]]:
		m.ball(Vector3(each[0], each[1] * 0.8, each[2]), Vector3(each[3], each[1] * 1.25, each[3] * 0.82), m.vary([HomeKit.STONE, HomeKit.DARK_STONE][m.points.size() % 2], 0.04), 11, 7, 0.05)
	_place(m, Transform3D(Basis(Vector3.BACK, -0.07) * Basis(Vector3.RIGHT, -0.10), Vector3(0, 0.035, 0.015)), func() -> void: _anchor_itself(m, of))


static func _anchor_itself(m: MeshKit, of: Dictionary) -> void:
	var bright: bool = of.get("polish", "") == "wax"
	var iron := Color("36607c") if bright else Color("3f566a")
	var worn := func(_u: float, _v: float, p: Vector3) -> Color:
		var spot := sin(p.x * 13.0 + 1.0) * sin(p.y * 11.0 + 2.0 * sin(p.z * 9.0)) + 0.4 * sin(p.y * 27.0 + p.x * 17.0)
		return iron.lerp(Color("b4643a"), 0.0 if bright else 0.70 * smoothstep(0.55, 1.1, spot)).lightened(0.10 * smoothstep(0.3, 1.0, p.y))
	var metal := "eye" if bright else "smooth"
	m.stuff = metal
	# The shank, square with soft edges and thicker below.
	m.surf(20, 6, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var wide: float = [0.0, 0.050, 0.048, 0.040, 0.034, 0.034, 0.0][roundi(v * 6)]
		return Vector3(signf(cos(a)) * pow(absf(cos(a)), 0.45) * wide, [0.055, 0.055, 0.30, 0.60, 0.90, 0.935, 0.940][roundi(v * 6)], signf(sin(a)) * pow(absf(sin(a)), 0.45) * wide * 0.85), worn, true)
	# The arms, one bow from tip to tip, and a point below its middle.
	var on := func(a: float) -> Vector3: return Vector3(sin(a) * 0.365, 0.430 - cos(a) * 0.350, 0)
	m.tube(range(11).map(func(i: int) -> Vector3: return on.call(lerpf(-1.42, 1.42, i / 10.0))), range(11).map(func(i: int) -> float: return lerpf(0.058, 0.024, pow(absf(i - 5.0) / 5.0, 1.3))), worn, 12, 28)
	for s: float in [-1.0, 1.0]:  # A broad fluke at each end, like a spade.
		var tip: Vector3 = on.call(s * 1.62)
		var root: Vector3 = on.call(s * 1.04)
		var along := (tip - root).normalized()
		var side := Vector3(along.y, -along.x, 0) * s
		var long := root.distance_to(tip)
		for face: float in [-1.0, 1.0]:
			Relief.blob(m, [Vector2(0, 1.0), Vector2(0.34, 0.60), Vector2(0.58, 0.16), Vector2(0.50, 0.02), Vector2(0.20, 0.10), Vector2(0, 0.0), Vector2(-0.20, 0.10), Vector2(-0.50, 0.02), Vector2(-0.58, 0.16), Vector2(-0.34, 0.60)], 0.036, iron.lightened(0.10) if bright else iron.lerp(Color("b4643a"), 0.10).lightened(0.05),
				func(x: float, y: float, high: float) -> Vector3: return root + side * x * long * 0.92 + along * y * long * 1.12 + Vector3(0, 0, face * (high + 0.0005)), Vector2(0, 0.35))
	m.ball(Vector3(0, 0.080, 0), Vector3(0.074, 0.052, 0.062), iron.lightened(0.04), 14, 8)
	var brass := _metal(m, BRASS, of)
	for y: float in [0.300, 0.340]:
		Kitchenware.slab(m, Vector3(0, y, 0), Vector3(0.116, 0.020, 0.104), brass, 8.0, Vector3.ZERO, 20)
	# The eye at the top, and what goes through it.
	m.stuff = metal
	_ring(m, Vector3(0, 0.955, 0), Vector3.BACK, 0.034, 0.0165, iron.lightened(0.08), 9, 22)
	var ring: String = of.get("ring", "")
	if ring != "":
		m.part(2, "hang")
		var turn := Basis(Vector3.UP, 0.62)
		var middle := Vector3(0, 1.036, 0)
		if ring == "copper":
			_ring(m, middle, turn * Vector3.BACK, 0.079, 0.0145, _metal(m, COPPER, of).lightened(0.08), 10, 34)
		else:
			m.stuff = "rope" if ring == "rope" else "straw"
			var tint := ROPE if ring == "rope" else GRASS
			for k in 3:  # Three strands laid round each other, with no end.
				_loop(m, func(a: float) -> Vector3:
					var out := turn * Vector3(cos(a), sin(a), 0)
					var way := a * 7.0 + k * TAU / 3.0
					return middle + out * (0.079 + 0.0085 * cos(way)) + turn * Vector3.BACK * 0.0085 * sin(way), 0.0098, tint.darkened(0.14) if k == 0 else tint.lightened(0.08 * k), 5, 56)
			var knot := middle + turn * Vector3(0.056, 0.056, 0)
			for i in 3:  # Bound where the ends meet.
				_ring(m, knot + turn * Vector3(-0.010, 0.010, 0) * (i - 1.0), turn * Vector3(-1, 1, 0).normalized(), 0.0190, 0.0068, REED if ring == "fibre" else Color("c9744a"), 5, 14)
	# The bar across.
	var y := 0.800
	var stock: String = of.get("stock", "")
	m.part(3, "lay")
	match stock:
		"planks":
			m.stuff = "wood"
			for s: float in [-1.0, 1.0]:
				m.surf(20, 5, func(u: float, v: float) -> Vector3:
					var a := u * TAU
					var wide: float = [0.0, 0.050, 0.047, 0.036, 0.031, 0.0][roundi(v * 5)]
					return Vector3(s * [0.0, 0.0, 0.14, 0.385, 0.400, 0.402][roundi(v * 5)], y + signf(cos(a)) * pow(absf(cos(a)), 0.4) * wide, signf(sin(a)) * pow(absf(sin(a)), 0.4) * wide), func(_u: float, _v: float, p: Vector3) -> Color: return PLANK.lerp(Color("7c4f30"), 0.35 + 0.35 * sin(p.y * 190.0 + 1.5 * sin(p.x * 11.0))), true)
				_metal(m, BRASS, of)
				for x: float in [0.100, 0.330]:
					_place(m, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(s * x, y, 0)), func() -> void:
						var big := 0.105 if x < 0.2 else 0.084
						Kitchenware.slab(m, Vector3.ZERO, Vector3(big, 0.026, big), brass, 7.0, Vector3.ZERO, 20))
		"driftwood":  # As it was found, and tied on.
			m.stuff = "wood"
			m.tube([Vector3(-0.410, y - 0.030, 0.052), Vector3(-0.20, y + 0.022, 0.066), Vector3(0.02, y - 0.004, 0.070), Vector3(0.22, y + 0.020, 0.064), Vector3(0.400, y - 0.012, 0.050)], [0.022, 0.034, 0.038, 0.033, 0.017], func(_u: float, _v: float, p: Vector3) -> Color: return DRIFT.darkened(0.12 + 0.10 * sin(p.y * 160.0 + 3.0 * sin(p.x * 9.0))), 10, 22)
			m.tube([Vector3(0.250, y + 0.016, 0.064), Vector3(0.318, y + 0.075, 0.075), Vector3(0.345, y + 0.125, 0.070)], [0.019, 0.013, 0.005], DRIFT.darkened(0.08), 7, 6)
			m.tube([Vector3(-0.240, y + 0.010, 0.066), Vector3(-0.290, y - 0.055, 0.085)], [0.017, 0.007], DRIFT.darkened(0.14), 7, 3)
			for s: float in [-1.0, 1.0]:  # Crossed over in front and round the back.
				_cord(m, [Vector3(-s * 0.060, y - 0.062, 0.020), Vector3(-s * 0.034, y - 0.040, 0.094), Vector3(0, y, 0.120), Vector3(s * 0.034, y + 0.040, 0.094), Vector3(s * 0.060, y + 0.062, 0.020), Vector3(s * 0.030, y + 0.062, -0.048), Vector3(-s * 0.030, y + 0.062, -0.048)], 0.0125, "rope", of, Vector3.BACK, 12)
		_:  # Bare worn iron, with the hole that it went through.
			m.stuff = metal
			Kitchenware.slab(m, Vector3(0, y, 0), Vector3(0.106, 0.120, 0.090), iron.lightened(0.16), 7.0, Vector3.ZERO, 20)
			m.stuff = "smooth"
			_disc(m, Vector3(0, y, 0.0455), Vector3.BACK, 0.034, 0.0010, DARK, 18, 1)
			_ring(m, Vector3(0, y, 0.0455), Vector3.BACK, 0.036, 0.0060, Color("b4643a"), 6, 18)


## What a figurehead is painted in: its body, what is lighter in front, its shell, the stripes on that, and its trimming. The
## first is old bare wood, with a little of what it was in the cracks.
const PAINTED := {"": ["a08b70", "b8a78c", "94836c", "857560", "9c8a70"], "wax": ["d8402f", "ffd27a", "f6b638", "c93a2c", "2a8791"],
	"clay": ["cf6f45", "f6e3bd", "f3dfb8", "3f8a8c", "2f6f78"], "shells": ["ee9aa0", "fff0e4", "fbe6dc", "a78fc4", "7f6fb0"]}


## A ship's figurehead: a hermit crab of carved wood, leaning out over the sea that isn't there, with one claw up.
static func _figurehead(m: MeshKit, of: Dictionary) -> void:
	var paint: String = of.get("paint", "")
	var tints: Array = PAINTED.get(paint, PAINTED[""]).map(func(c: String) -> Color: return Color(c))
	var stuff := "wood" if paint == "" else "smooth"
	var gold := _metal(m, BRASS, of)
	if paint == "":
		gold = Color("a8946a")
	var body: Color = tints[0]
	var old := func(c: Color) -> Callable:  # Flakes of red and blue that are left on the bare wood.
		return func(_u: float, _v: float, p: Vector3) -> Color:
			if paint != "":
				return c.darkened(0.16 * smoothstep(0.75, 0.40, p.y))
			var spot := sin(p.x * 15.0 + 2.0) * sin(p.y * 13.0 + 1.5 * sin(p.z * 12.0)) + 0.45 * sin(p.y * 41.0 + p.x * 23.0)
			return c.darkened(0.10 * sin(p.y * 60.0 + 3.0 * sin(p.x * 9.0))).lerp(Color("b8564a") if p.z > -0.02 else Color("5d8a92"), 0.75 * smoothstep(0.78, 1.0, spot))
	# The post that it was put on.
	m.stuff = "wood"
	Kitchenware.slab(m, Vector3(0, 0.030, 0), Vector3(0.460, 0.060, 0.400), Kitchenware.grain(m, Color("7a5238")), 5.0, Vector3.ZERO, 20)
	Kitchenware.slab(m, Vector3(0, 0.078, 0), Vector3(0.320, 0.040, 0.280), Kitchenware.grain(m, Color("8c6044")), 5.0, Vector3.ZERO, 20)
	Kitchenware.slab(m, Vector3(0, 0.300, -0.030), Vector3(0.150, 0.460, 0.140), Kitchenware.grain(m, Color("8c6044"), false), 6.0, Vector3.ZERO, 20)
	# From a curl at its foot up through the belly to the neck.
	m.stuff = stuff
	m.tube([Vector3(0, 0.300, 0.205), Vector3(0, 0.250, 0.165), Vector3(0, 0.205, 0.205), Vector3(0, 0.230, 0.262), Vector3(0, 0.320, 0.262), Vector3(0, 0.420, 0.180), Vector3(0, 0.560, 0.090), Vector3(0, 0.740, 0.070), Vector3(0, 0.900, 0.110)], [0.026, 0.030, 0.036, 0.044, 0.060, 0.098, 0.150, 0.185, 0.150], old.call(body), 14, 22)
	for i in 5:  # Carved bands across its front.
		var y: float = [0.455, 0.545, 0.640, 0.735, 0.825][i]
		var z: float = [0.148, 0.102, 0.080, 0.070, 0.086][i]
		var r: float = [0.114, 0.146, 0.170, 0.186, 0.172][i]
		m.surf(10, 4, func(u: float, v: float) -> Vector3:
			var a := lerpf(-0.92, 0.92, u)
			var out: float = r + [0.0, 0.016, 0.022, 0.016, 0.0][roundi(v * 4)] * cos(a * 1.45)
			return Vector3(sin(a) * out, y - 0.020 * cos(a * 1.6) + (v - 0.5) * 0.078, z + cos(a) * out * 0.96 + 0.004), old.call(tints[1]), false, true)
	# Its shell, wound to a point behind its head.
	var axis := Transform3D(Basis(Vector3.RIGHT, -0.62), Vector3(0, 0.800, -0.110))
	_place(m, axis, func() -> void:
		var stripes: Callable = old.call(tints[3])
		var plain: Callable = old.call(tints[2])
		m.surf(22, 22, func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var turns := v * 4.2 + u
			var ridge := pow(absf(sin(turns * PI)), 0.55)
			var r := 0.300 * pow(1.0 - v, 0.80) * (0.84 + 0.18 * ridge) * smoothstep(-0.10, 0.10, v)
			return Vector3(cos(a) * r, lerpf(-0.080, 0.560, v), sin(a) * r), func(u: float, v: float, p: Vector3) -> Color:
				return stripes.call(u, v, p) if absf(fposmod(v * 4.2 + u, 1.0) - 0.5) < 0.17 else plain.call(u, v, p), true)
		m.stuff = "eye" if paint != "" else "wood"
		m.ball(Vector3(0, 0.565, 0), 0.026, gold, 10, 7))
	m.stuff = stuff
	# The rim of the shell, like a ruff.
	var neck := Transform3D(Basis(Vector3.RIGHT, 0.95), Vector3(0, 0.880, 0.020))
	_place(m, neck, func() -> void: _ring(m, Vector3.ZERO, Vector3.UP, 0.232, 0.038, old.call(tints[4]), 6, 24))
	_place(m, neck, func() -> void:
		for i in 9:
			var a := (i + 0.5) * TAU / 9.0
			m.ball(Vector3(cos(a) * 0.246, 0.030, sin(a) * 0.246), Vector3(0.017, 0.013, 0.017), gold, 6, 3))
	# The head.
	var head := Vector3(0, 1.010, 0.190)
	m.ball(head, Vector3(0.205, 0.150, 0.170), old.call(body), 20, 12)
	m.ball(head + Vector3(0, -0.062, 0.070), Vector3(0.140, 0.070, 0.096), old.call(tints[1]), 14, 6)
	for s: float in [-1.0, 1.0]:
		m.tube([head + Vector3(s * 0.070, 0.100, 0.030), head + Vector3(s * 0.088, 0.200, 0.045), head + Vector3(s * 0.096, 0.300, 0.050)], [0.036, 0.029, 0.036], old.call(body), 10, 6)
		var eye := head + Vector3(s * 0.098, 0.350, 0.055)
		m.stuff = "eye" if paint != "" else "wood"
		m.ball(eye, 0.074, Color("fff6e2") if paint != "" else Color("cbbba0"), 14, 9)
		m.stuff = "eye"
		m.ball(eye + Vector3(-s * 0.010, 0.004, 0.047), Vector3(0.036, 0.040, 0.032), Color("2a2730") if paint != "" else Color("6a5a4c"), 13, 6)
		m.ball(eye + Vector3(-s * 0.010 - 0.012, 0.022, 0.074), 0.0095, Color("ffffff") if paint != "" else Color("b8a78c"), 7, 5)
		m.stuff = stuff
		m.ball(eye + Vector3(0, 0.022, -0.012), Vector3(0.081, 0.064, 0.074), old.call(body), 14, 6)  # A lid, half up.
		m.ball(head + Vector3(s * 0.140, -0.020, 0.112), Vector3(0.034, 0.026, 0.020), body.lerp(Color("ff9f8a"), 0.6) if paint != "" else body.darkened(0.08), 8, 5)
		m.tube([head + Vector3(s * 0.145, 0.060, 0.085), head + Vector3(s * 0.225, 0.150, 0.130), head + Vector3(s * 0.300, 0.255, 0.120), head + Vector3(s * 0.300, 0.350, 0.060)], [0.013, 0.011, 0.009, 0.005], gold, 5, 10)
	# A smile, cut deep.
	m.stuff = "smooth"
	m.tube(range(9).map(func(i: int) -> Vector3:
		var x := lerpf(-0.082, 0.082, i / 8.0)
		return head + Vector3(x, -0.066 + 3.6 * x * x, 0.168 - 2.4 * x * x)), [0.005, 0.008, 0.010, 0.011, 0.011, 0.011, 0.010, 0.008, 0.005], Color("6e2a2a") if paint != "" else Color("5a4a3e"), 5, 10)
	# Two small legs on each side, folded round it.
	m.stuff = stuff
	for s: float in [-1.0, 1.0]:
		for i in 2:
			var y := 0.690 - 0.120 * i
			m.tube([Vector3(s * 0.130, y, 0.090), Vector3(s * 0.262 - s * 0.030 * i, y + 0.020, 0.140), Vector3(s * 0.250 - s * 0.040 * i, y - 0.090, 0.230), Vector3(s * 0.160 - s * 0.030 * i, y - 0.170, 0.262 + 0.010 * i)], [0.036, 0.036, 0.027, 0.008], old.call(body.lightened(0.06)), 6, 6)
	# One claw is its own, held up and hallooing. The other is what was missing.
	var arm := func(s: float) -> void:
		m.tube([Vector3(s * 0.150, 0.800, 0.150), Vector3(s * 0.310, 0.750, 0.205), Vector3(s * 0.385, 0.830, 0.230)], [0.052, 0.050, 0.044], old.call(body), 10, 7)
	arm.call(-1.0)
	_place(m, Transform3D(Basis(Vector3.BACK, 0.22), Vector3(-0.392, 0.865, 0.235)), func() -> void: _claw(m, old.call(body.lightened(0.04)), old.call(tints[1])))
	m.stuff = "eye" if paint != "" else "wood"
	_ring(m, Vector3(-0.390, 0.850, 0.233), Vector3(-0.25, 1, 0).normalized(), 0.047, 0.014, gold, 5, 14)
	m.stuff = stuff
	arm.call(1.0)
	var hand_: String = of.get("hand", "")
	m.part(2, "hang")
	var at := Transform3D(Basis(Vector3.BACK, -0.22), Vector3(0.392, 0.865, 0.235))
	match hand_:
		"planks":  # Sawn and pegged, and left as wood.
			_ring(m, Vector3(0.390, 0.850, 0.233), Vector3(0.25, 1, 0).normalized(), 0.047, 0.014, _metal(m, COPPER, of), 5, 14)
			m.stuff = "wood"
			var grain := func(_u: float, _v: float, p: Vector3) -> Color: return Color("c08a52").darkened(0.12 + 0.12 * sin(p.x * 120.0 + 2.0 * sin(p.y * 14.0)))
			_place(m, at * Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3.ZERO), func() -> void: _claw(m, grain, grain))
			for i in 2:
				m.ball(at * Vector3([-0.022, 0.026][i], 0.060 + 0.030 * i, 0.074), Vector3(0.010, 0.010, 0.007), Color("6e4428"), 8, 5)
		"driftwood":  # A forked branch, that had been a claw all along.
			m.stuff = "wood"
			var pale := func(_u: float, _v: float, p: Vector3) -> Color: return DRIFT.darkened(0.10 + 0.09 * sin(p.x * 150.0 + 2.5 * sin(p.y * 12.0)))
			_place(m, at, func() -> void:
				m.tube([Vector3(0, -0.050, 0), Vector3(0.004, 0.060, 0), Vector3(-0.050, 0.150, 0.006), Vector3(-0.076, 0.240, 0.010), Vector3(-0.030, 0.325, 0.016)], [0.040, 0.054, 0.045, 0.034, 0.009], pale, 9, 11)
				m.tube([Vector3(0.010, 0.050, 0), Vector3(0.070, 0.130, 0.010), Vector3(0.088, 0.200, 0.014), Vector3(0.052, 0.262, 0.018)], [0.044, 0.036, 0.024, 0.007], pale, 8, 8))
			for i in 3:
				m.stuff = "rope"
				_ring(m, Vector3(0.384 + 0.004 * i, 0.828 + 0.019 * i, 0.231), Vector3(0.25, 1, 0).normalized(), 0.050, 0.0115, ROPE.darkened(0.06 * i), 5, 18)
		_:  # Where it broke off: pale splinters.
			m.stuff = "wood"
			var end := Vector3(0.385, 0.836, 0.230)
			_place(m, Transform3D(Basis(Vector3.BACK, -0.25), end), func() -> void:
				m.ball(Vector3(0, 0.002, 0), Vector3(0.043, 0.016, 0.043), Color("e3bd84"), 12, 5)
				for i in 6:
					var a := i * TAU / 6.0
					m.tube([Vector3(cos(a) * 0.026, 0.0, sin(a) * 0.026), Vector3(cos(a) * 0.030, 0.034 + 0.013 * (i * 2 % 3), sin(a) * 0.030)], [0.012, 0.002], Color("edcb94"), 5, 1))


## A claw held up, its large finger to the outside, by the wrist.
static func _claw(m: MeshKit, color: Callable, inner: Callable) -> void:
	m.ball(Vector3(-0.004, 0.092, 0), Vector3(0.094, 0.098, 0.070), color, 14, 9)
	m.tube([Vector3(-0.040, 0.120, 0), Vector3(-0.094, 0.200, 0.004), Vector3(-0.084, 0.285, 0.008), Vector3(-0.014, 0.345, 0.012)], [0.056, 0.054, 0.040, 0.007], color, 9, 9)
	m.tube([Vector3(0.036, 0.128, 0.004), Vector3(0.078, 0.190, 0.008), Vector3(0.076, 0.246, 0.010), Vector3(0.034, 0.292, 0.012)], [0.042, 0.038, 0.026, 0.006], color, 8, 8)
	for i in 3:  # Teeth.
		m.ball(Vector3([-0.044, -0.046, -0.032][i], 0.200 + 0.036 * i, 0.010), 0.0135, inner, 6, 3)


# --- A ferry's ticket things ------------------------------------------------------------------------------------------


## A brass punch, lying on its side by a ticket that it has been at.
static func _punch(m: MeshKit, of: Dictionary) -> void:
	var brass := _metal(m, BRASS, of)
	for s: float in [-1.0, 1.0]:  # Two handles, crossed at a pin, and two short jaws.
		m.tube([Vector3(-0.105, 0.016, s * 0.050), Vector3(-0.070, 0.017, s * 0.046), Vector3(-0.020, 0.018, s * 0.020), Vector3(0.018, 0.018, -s * 0.004), Vector3(0.050, 0.018, -s * 0.020)], [0.0090, 0.0100, 0.0095, 0.0110, 0.0095], brass.darkened(0.10) if s > 0.0 else brass, 8, 16)
		Kitchenware.slab(m, Vector3(0.062, 0.018, -s * 0.019), Vector3(0.046, 0.022, 0.017), brass.lightened(0.06), 6.0, Vector3(0, s * 0.10, 0), 12)
		m.ball(Vector3(-0.108, 0.016, s * 0.051), 0.0130, brass, 9, 6)
	m.ball(Vector3(0.012, 0.028, 0), Vector3(0.013, 0.007, 0.013), brass.lightened(0.2), 12, 5)
	m.stick(Vector3(0.070, 0.018, 0.012), Vector3(0.070, 0.018, -0.012), 0.0065, brass.lightened(0.1), 7)
	m.stuff = "smooth"
	_place(m, Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.085, 0.004, 0.072)), func() -> void:
		Kitchenware.slab(m, Vector3.ZERO, Vector3(0.090, 0.005, 0.046), Color("f39a78"), 12.0, Vector3.ZERO, 12)
		var on := func(x: float, y: float, high: float) -> Vector3: return Vector3(x, high + 0.0026, -y)
		Relief.stroke(m, [Vector2(-0.034, 0.010), Vector2(0.006, 0.010)], 0.0022, 0.0008, CREAM, on)
		Relief.stroke(m, [Vector2(-0.034, 0.0), Vector2(-0.006, 0.0)], 0.0022, 0.0008, CREAM, on)
		Relief.disc(m, Vector2(0.026, 0.002), 0.0085, 0.0008, DARK, on, 0.0, null, 12))


## A small tin with a wave painted round it. With its lid up there are tickets in it.
static func _tin(m: MeshKit, of: Dictionary) -> void:
	var open: bool = of.get("open", false)
	var size := Vector3(0.180, 0.092, 0.120)
	var paint := Color("2b8a8f")
	var half := size * 0.5
	var bright := _metal(m, Color("c9c4b4"), of)
	var ring := func(k: float, y: float, u: float, corner: float) -> Vector3:
		var a := u * TAU
		return Vector3(signf(cos(a)) * pow(absf(cos(a)), 2.0 / corner) * half.x * k, y, signf(sin(a)) * pow(absf(sin(a)), 2.0 / corner) * half.z * k)
	m.stuff = "smooth"
	var rows := [[0.0, 0.0], [0.97, 0.0], [1.0, 0.006], [1.0, size.y], [0.94, size.y], [0.94, 0.030], [0.0, 0.030]]
	m.surf(32, 6, func(u: float, v: float) -> Vector3: return ring.call(rows[roundi(v * 6)][0], rows[roundi(v * 6)][1], u, 9.0), func(_u: float, v: float, _p: Vector3) -> Color: return paint if v < 0.55 else bright.darkened(0.30 if v > 0.75 else 0.1), true)
	for s: float in [-1.0, 1.0]:  # The wave.
		_place(m, Transform3D((Basis.IDENTITY if s > 0.0 else Basis(Vector3.UP, PI)) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.036, s * half.z)), func() -> void:
			Relief.stroke(m, range(29).map(func(i: int) -> Vector2: return Vector2(-0.070 + 0.005 * i, 0.007 * sin(i * PI * 0.25))), 0.0036, 0.0016, CREAM, Relief.flat()))
	_metal(m, BRASS, of)
	var brass := _metal(m, BRASS, of)
	if open:
		m.stuff = "cloth"
		for i in 4:
			Kitchenware.slab(m, Vector3(-0.034 + 0.022 * i, 0.066 + 0.003 * (i % 2), 0.0), Vector3(0.012, 0.064, 0.074), [Color("f39a78"), CREAM, Color("8fc9c4"), Color("f0c25c")][i], 14.0, Vector3(0, 0, 0.16), 12)
	_place(m, Transform3D(Basis(Vector3.RIGHT, -1.85 if open else 0.0), Vector3(0, size.y, -half.z)), func() -> void:
		m.stuff = "smooth"
		var top := [[0.95, 0.002], [1.03, -0.004], [1.03, 0.012], [0.96, 0.020], [0.0, 0.023]]
		m.surf(32, 4, func(u: float, v: float) -> Vector3: return ring.call(top[roundi(v * 4)][0], top[roundi(v * 4)][1], u, 9.0) + Vector3(0, 0, half.z), func(_u: float, v: float, _p: Vector3) -> Color: return paint.lightened(0.10), true)
		if open:
			m.stuff = "eye"
			m.surf(32, 1, func(u: float, v: float) -> Vector3: return ring.call(0.97 * (1.0 - v), 0.0005, u, 9.0) + Vector3(0, 0, half.z), bright, false, true)
			m.stuff = "smooth"
		var on := func(x: float, y: float, high: float) -> Vector3: return Vector3(x, high + 0.0205, half.z - y)
		Relief.disc(m, Vector2.ZERO, 0.036, 0.0040, CREAM, on, 0.0, null, 18)  # A ferry on it.
		Relief.blob(m, [Vector2(-0.024, -0.002), Vector2(0.024, -0.002), Vector2(0.016, -0.014), Vector2(-0.016, -0.014)], 0.0022, Color("d0452f"), on, Vector2(0, -0.007), 0.0036)
		Relief.stroke(m, [Vector2(-0.010, 0.005), Vector2(0.010, 0.005)], 0.0050, 0.0022, paint, on, 0.0036)
		Relief.stroke(m, [Vector2(0.004, 0.012), Vector2(0.004, 0.022)], 0.0034, 0.0022, Color("e9a33a"), on, 0.0036)
		_metal(m, BRASS, of)
		m.box(Vector3(0, -0.004, size.z + 0.004), Vector3(0.026, 0.022, 0.006), brass, Vector3.ZERO, 0.0))
