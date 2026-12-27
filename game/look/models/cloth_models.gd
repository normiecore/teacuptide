class_name ClothModels
extends RefCounted
## Clothes of cloth somebody wove (core/tailoring.gd). A garment is drawn once in its own colour, like any other, and then
## everything of that colour is cut into bands in the colours of the cloth. The winter coat is mostly one colour with the others
## near its hem and its cuffs, and what it is lined and buttoned with is painted by two colours that nothing else has.

const COAT := "winter_coat"
const LINING := Color("7fb0ff")  ## Only while it is drawn: see paint().
const BUTTON := Color("a040ff")
const PLAIN := "=cloth:ginger,white;shells;moonflower"  ## A coat nobody has made yet, in pictures.
const STRAW := Color("dcc07c")
const BUTTONS := {"shells": ["f6ead9", "smooth"], "clay": ["8f4a32", "clay"]}
const WIDE := 0.056  ## How wide a band is, in metres on a person.
const BANDS := {"bow": 7, "bell_ribbon": 7, "neckerchief": 3, "shawl": 7, "night_cap": 8}  ## How many, where it is drawn in more than one size.
const ACROSS := ["bow", "bell_ribbon"]  ## A ribbon has its bands across it.
const WITH_CREAM := ["striped_shirt", "night_shirt", "shawl"]  ## The pattern these have in cream goes, and all of it is woven.
const HUNG_HAT := Vector3(0, 0.315, 0.949)  ## Which way is up in a hat that hangs by its brim, see ClothesModels._hung.


static func is_layered(id: String) -> bool:
	return id == COAT


## `up` is the way its bands go up.
static func paint(mesh: Mesh, id: String, code: String, up := Vector3.UP) -> Mesh:
	var it := Tailoring.read(code)
	var parts := Better.parts_of(mesh)
	var colors: PackedColorArray = parts[0][Mesh.ARRAY_COLOR]
	var points: PackedVector3Array = parts[0][Mesh.ARRAY_VERTEX]
	var made: PackedFloat32Array = parts[0][Mesh.ARRAY_CUSTOM0]
	var done := PackedFloat32Array()
	var shades := PackedFloat32Array()
	done.resize(colors.size())
	shades.resize(colors.size())
	var base := Color(Wardrobe.about(id).base)
	if id in ACROSS:
		up = Vector3.RIGHT
	var low := INF
	var high := -INF
	for i in colors.size():
		shades[i] = _is(colors[i], base) if id not in WITH_CREAM else _between(colors[i], base, ClothesModels.CREAM)
		done[i] = -1.0
		if shades[i] > 0.0:
			low = minf(low, points[i].dot(up))
			high = maxf(high, points[i].dot(up))
		elif is_layered(id):
			for part: Array in [[LINING, _lining(it.lining)], [BUTTON, BUTTONS[it.buttons]]]:
				var shade := _is(colors[i], part[0])
				if shade > 0.0:
					colors[i] = Color(Color(part[1][0]) * shade, colors[i].a)
					made[i * 2] = Stuffs.number(part[1][1])
	parts[0][Mesh.ARRAY_COLOR] = colors
	parts[0][Mesh.ARRAY_CUSTOM0] = made
	if low >= high:
		return mesh
	var runs := _runs(id, it.woven, high - low)
	for i in colors.size():
		if shades[i] > 0.0:
			done[i] = (points[i].dot(up) - low) / (high - low)
			colors[i] = Color(_at(runs, done[i]) * shades[i], colors[i].a)  # Seen only where it runs into another colour.
	parts[0][Mesh.ARRAY_COLOR] = colors
	var cut := KnittedModels.cut(parts, done, id, runs, false, shades)
	var out := Better.build(cut[0], cut[1])
	out.set_meta("simpler", cut[1])
	return out


## How light a colour is as a shade of another, or 0 if it isn't one.
static func _is(c: Color, of: Color) -> float:
	var top := maxf(c.r, maxf(c.g, c.b))
	var bright := maxf(of.r, maxf(of.g, of.b))
	if top <= 0.0 or (Vector3(c.r, c.g, c.b) / top).distance_to(Vector3(of.r, of.g, of.b) / bright) > 0.13:
		return 0.0
	return minf(top / bright, 1.2)


## The same for a colour anywhere between two others.
static func _between(c: Color, a: Color, b: Color) -> float:
	var bright := Vector3(maxf(c.r, maxf(c.g, c.b)), maxf(a.r, maxf(a.g, a.b)), maxf(b.r, maxf(b.g, b.b)))
	if bright.x <= 0.0:
		return 0.0
	var from := Vector3(a.r, a.g, a.b) / bright.y
	var way := Vector3(b.r, b.g, b.b) / bright.z - from
	var at := Vector3(c.r, c.g, c.b) / bright.x
	var t := clampf((at - from).dot(way) / way.length_squared(), 0.0, 1.0)
	return minf(bright.x / lerpf(bright.y, bright.z, t), 1.2) if at.distance_to(from + way * t) < 0.07 else 0.0


static func _lining(of: String) -> Array:
	return [STRAW, "straw"] if of == Tailoring.GRASS else [KnittingModels.colour(of), "alpaca_knit"]


## The bands from the bottom up, as [colour, how much of it]. One colour gets a pale thread beside it, or nobody would see that
## it is woven.
static func _runs(id: String, woven: Array, high: float) -> Array:
	var tones := woven.map(func(s: String) -> Color: return Pottery.colour(s))
	var pale: Color = (tones[0] as Color).lerp(HomeKit.CREAM, 0.62) if woven[0] != Pottery.WHITE else (tones[0] as Color).darkened(0.16)
	if is_layered(id):
		var others := tones.slice(1) if tones.size() > 1 else [pale, pale]
		if others.size() == 1:
			others.append(others[0])
		var out := [[tones[0], 13]]
		for tone: Color in others:
			out.append([tone, 7])
			out.append([tones[0], 4])
		out[-1][1] = 100 - out.slice(0, -1).reduce(func(sum: int, run: Array) -> int: return sum + int(run[1]), 0)
		return out
	var many: int = BANDS.get(id, maxi(3, roundi(high / WIDE)))
	if tones.size() == 1:
		tones.append(pale)
	return range(many).map(func(i: int) -> Array: return [tones[(many - 1 - i) % tones.size()], 1])


static func _at(runs: Array, up: float) -> Color:
	var all: float = runs.reduce(func(sum: float, run: Array) -> float: return sum + int(run[1]), 0.0)
	var so_far := 0.0
	for run: Array in runs:
		so_far += int(run[1])
		if up * all <= so_far:
			return run[0]
	return runs[-1][0]


# --- The winter coat --------------------------------------------------------------------------------------------------


## How far it stands out from the middle at each height, from the neck to the hem.
const CUT := [[0.990, 0.172], [0.940, 0.206], [0.860, 0.232], [0.760, 0.240], [0.680, 0.243], [0.600, 0.262], [0.500, 0.298], [0.360, 0.340]]


static func _out(y: float) -> float:
	for i in range(1, CUT.size()):
		if y >= CUT[i][0]:
			return lerpf(CUT[i][1], CUT[i - 1][1], clampf((y - CUT[i][0]) / (CUT[i - 1][0] - CUT[i][0]), 0.0, 1.0))
	return CUT[-1][1]


## A place on the coat: `a` is how far round from the front in radians, to the left of whoever wears it, and `off` how far out from the cloth.
static func _on(a: float, y: float, off := 0.0) -> Vector3:
	var r := _out(y) + off
	return Vector3(sin(a) * r, y, cos(a) * r * 0.86)


static func coat(m: MeshKit) -> void:
	var cloth := Color(Wardrobe.about(COAT).base)
	var deep := cloth.darkened(0.14)
	m.surf(25, 12, func(u: float, v: float) -> Vector3: return _on(u * TAU, lerpf(0.990, 0.360, v), 0.007 * v * cos(u * TAU * 5.0)), cloth, true)
	m.surf(25, 5, func(u: float, v: float) -> Vector3:  # The hem, turned up and sewn.
		var b := v * TAU
		return _on(u * TAU, 0.368 + 0.022 * sin(b), 0.007 * cos(u * TAU * 5.0) + 0.013 * cos(b)), deep, true)
	ClothesModels._hips(m, ClothesModels.DENIM)
	_strip(m, Vector2(-0.10, 0.17), Vector2(0.925, 0.372), 8, 0.016, cloth)  # One side over the other.
	for i in 4:
		_button(m, _on(0.055, 0.842 - i * 0.112, 0.019), 0.055)
	for s: float in [-1.0, 1.0]:  # A pocket, and its flap.
		_strip(m, Vector2(s * 0.80 - 0.23, s * 0.80 + 0.23), Vector2(0.575, 0.470), 4, 0.010, cloth)
		_strip(m, Vector2(s * 0.80 - 0.25, s * 0.80 + 0.25), Vector2(0.598, 0.556), 2, 0.019, deep)
	_strip(m, Vector2(PI - 0.62, PI + 0.62), Vector2(0.722, 0.676), 2, 0.013, deep)  # Half a belt, behind.
	for s: float in [-1.0, 1.0]:
		_button(m, _on(PI + s * 0.50, 0.699, 0.015), PI + s * 0.50)
	m.surf(26, 8, _collar, LINING, false)


## Something flat sewn on: from `round_.x` to `round_.y` radians round, and from `high.x` down to `high.y`. Its edges go into the cloth.
static func _strip(m: MeshKit, round_: Vector2, high: Vector2, rows: int, thick: float, color: Color) -> void:
	m.surf(6, rows + 2, func(u: float, v: float) -> Vector3:
		var edge := minf(1.0, minf(minf(u, 1.0 - u) * 6.0, minf(v, 1.0 - v) * (rows + 2)))
		var a := lerpf(round_.x, round_.y, 0.0 if u == 0.0 else 1.0 if u == 1.0 else clampf((u * 6.0 - 1.0) / 4.0, 0.004, 0.996))
		var y := lerpf(high.x, high.y, 0.0 if v == 0.0 else 1.0 if v == 1.0 else clampf((v * (rows + 2) - 1.0) / rows, 0.004, 0.996))
		return _on(a, y, thick if edge > 0.5 else -0.004), color, false)


static func _button(m: MeshKit, at: Vector3, a: float, size := 0.024) -> void:
	m.xf = Transform3D(Basis(Vector3.UP, a), at)
	m.surf(9, 5, func(u: float, v: float) -> Vector3:  # A rim, with a hollow in the middle.
		var r: float = [1.0, 1.05, 0.88, 0.58, 0.44, 0.0][roundi(v * 5)]
		var z: float = [-0.2, 0.18, 0.42, 0.36, 0.16, 0.14][roundi(v * 5)]
		return Vector3(cos(u * TAU) * r, sin(u * TAU) * r, z) * size, func(_u: float, v: float, _p: Vector3) -> Color: return BUTTON.darkened(0.34) if v > 0.75 else BUTTON, true)
	m.xf = Transform3D.IDENTITY


## The lining turned out at the neck: thick, laid down over the shoulders, and open in front.
static func _collar(u: float, v: float) -> Vector3:
	var a := lerpf(0.20, TAU - 0.20, u)
	var front := pow(absf(cos(a * 0.5)), 5.0)  # 1 where it opens.
	var end := smoothstep(0.0, 0.05, minf(u, 1.0 - u))
	var long := lerpf(0.060, 0.076, front) * lerpf(0.30, 1.0, end)
	var thick := 0.029 * lerpf(0.25, 1.0, end)
	var down := Vector2(0.60, -0.80)
	var b := v * TAU
	var c := Vector2(0.212 + 0.012 * front, 0.978 - 0.040 * front) + down * cos(b) * long + Vector2(0.80, 0.60) * sin(b) * thick
	return Vector3(sin(a) * c.x, c.y, 0.012 + cos(a) * c.x * 0.90)


## Turned back at the wrist, so that the lining shows.
static func sleeve(m: MeshKit, s: float) -> void:
	var cloth := Color(Wardrobe.about(COAT).base)
	m.tube([Vector3(0, 0.08, 0), Vector3(0, 0.068, 0), Vector3(0, 0.04, 0), Vector3(0, 0.0, 0), Vector3(s * 0.05, -0.10, 0.0), Vector3(s * 0.1, -0.2, 0.0), Vector3(s * 0.108, -0.28, 0.015), Vector3(s * 0.11, -0.35, 0.028)],
		[0.004, 0.050, 0.077, 0.087, 0.088, 0.086, 0.086, 0.088], cloth, 10, 13)
	m.surf(12, 6, func(u: float, v: float) -> Vector3:
		var b := v * TAU
		var r := 0.085 + 0.022 * cos(b)
		return Vector3(s * 0.1095 + cos(u * TAU) * r, -0.335 + 0.036 * sin(b), 0.025 + sin(u * TAU) * r), LINING, true)
	m.ball(Vector3(s * 0.11, -0.41, 0.03), Vector3(0.058, 0.068, 0.062), ClothesModels.SKIN, 9, 6)
	m.ball(Vector3(s * 0.075, -0.405, 0.070), Vector3(0.024, 0.034, 0.024), ClothesModels.SKIN, 7, 5)


## Pegged at the shoulders, facing +z.
static func coat_hung(m: MeshKit) -> void:
	var cloth := Color(Wardrobe.about(COAT).base)
	var deep := cloth.darkened(0.14)
	ClothesModels._top(m, 0.36, 0.66, cloth, cloth, 0.13)
	var front := func(x: float, y: float) -> Vector3:  # Where the sheet of it hangs, as ClothesModels._sheet bends it.
		var v := clampf((-y - 0.02) / 0.66, 0.0, 1.0)
		return Vector3(x, y, 0.03 * sin((x / (0.36 + 0.13 * v) + 0.5) * 7.0 + v * 2.0) * v)
	var sways := func(y: float) -> float: return 0.10 * pow(clampf((-y - 0.02) / 0.66, 0.0, 1.0), 2.0)
	var strip := func(x: Vector2, y: Vector2, rows: int, thick: float, color: Color) -> void:
		m.surf(8, rows, func(u: float, v: float) -> Vector3:  # All the way round, so that it is sure to face whoever looks.
			var side := cos(u * TAU)
			return front.call(lerpf(x.x, x.y, 0.5 + 0.5 * side), lerpf(y.x, y.y, v)) + Vector3(0, 0, thick * signf(sin(u * TAU)) * pow(absf(sin(u * TAU)), 0.6)), color, true, true,
			func(_u: float, v: float) -> float: return sways.call(lerpf(y.x, y.y, v)))
	strip.call(Vector2(-0.022, 0.040), Vector2(-0.10, -0.675), 10, 0.014, cloth)
	for s: float in [-1.0, 1.0]:
		strip.call(Vector2(s * 0.125 - 0.050, s * 0.125 + 0.050), Vector2(-0.455, -0.500), 2, 0.016, deep)
		m.sway = 0.088  # As much as the end of the sleeve.
		m.ball(Vector3(s * 0.264, -0.400, -0.008), Vector3(0.074, 0.034, 0.030), LINING, 10, 6)
		m.sway = 0.0
		m.tube([Vector3(s * 0.115, -0.022, 0.0), Vector3(s * 0.085, -0.050, 0.026), Vector3(s * 0.046, -0.095, 0.034), Vector3(s * 0.020, -0.135, 0.030)], [0.030, 0.038, 0.036, 0.018], LINING, 8, 8)
	for i in 4:
		m.sway = sways.call(-0.200 - i * 0.115)
		_button(m, front.call(0.009, -0.200 - i * 0.115) + Vector3(0, 0, 0.015), 0.0)
	m.sway = 0.0
	m.surf(8, 2, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 0.20, -0.012 - 0.04 * v - 0.02 * sin(u * PI), -0.014), LINING, false, false)  # The back of the collar.
