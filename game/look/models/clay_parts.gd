class_name ClayParts
extends RefCounted
## What a piece from the wheel has besides its clay: handles, spouts, lids, the foot of a fountain, and whatever somebody drew
## on it. Everything is worked out from the shape of the piece (core/pottery.gd), so it fits whatever a thumb made of it.
## The front of a piece, where a jug pours, is along x. Its handle is behind.

const LIP := 0.030  ## How far the rim of a jug is drawn out, in metres on the wheel.
const LINE := 0.0045  ## Half as wide as a line in the clay, and as one of wax.
const WAX := 0.0085
const STEP := 0.05  ## The longest straight piece of a line, as a part of the way round.
const WATER := Color("6fb3c4")


## All of it for one shape, in the size it stands in, or null when there is nothing.
static func on(makes: String, look: Dictionary, grows: float, flat := 1.0) -> Mesh:
	var parts := []
	if makes != "tiles" and (look.has("lines") or look.has("wax")):
		parts.append(drawn(look, grows, LIP if makes == "jug" else 0.0, flat if makes == "plate" else 0.0))
	if makes in ["cup", "jug", "jar", "teapot"]:
		var m := MeshKit.new(3)
		m.glow = WareModels.LIT
		m.stuff = "smooth"
		m.xf = Transform3D(Basis.from_scale(Vector3.ONE * grows), Vector3.ZERO)
		var line := Pottery.outline(look.rings, 32)
		var paint := colours_of(look)
		match makes:
			"cup": _handle(m, line, 0.24, 0.80, 0.075, 0.017, paint)
			"jug": _handle(m, line, 0.34, 0.92, 0.095, 0.018, paint)
			"jar": _lid(m, line, paint)
			"teapot":
				_handle(m, line, 0.22, 0.86, 0.105, 0.017, paint)
				_spout(m, line, paint)
				_lid(m, line, paint)
		parts.append(m.mesh())
	return null if parts.is_empty() else ClothesModels.joined(parts)


## The glaze at the top of a piece, which is what handles and lids are dipped in: {coat, deep, thin}.
static func colours_of(look: Dictionary) -> Dictionary:
	var about := WareModels.about(look.over, look.get("over_glaze", "")) if look.has("over") else WareModels.about(look.get("ware", Wares.PLAIN), look.glaze)
	return {"coat": Color(about.coat), "deep": Color(about.deep), "thin": Color(about.thin), "body": Color(about.body)}


static func _handle(m: MeshKit, line: PackedVector2Array, low: float, high: float, out: float, thick: float, paint: Dictionary) -> void:
	var tall := line[-1].y
	var from := Pottery.wide_at(line, tall * low) - 0.010
	var to := Pottery.wide_at(line, tall * high) - 0.010
	var far := maxf(from, to) + out
	m.tube([Vector3(-to, tall * high, 0), Vector3(-lerpf(to, far, 0.75), tall * (high + 0.02), 0), Vector3(-far, tall * lerpf(low, high, 0.58), 0),
		Vector3(-lerpf(from, far, 0.60), tall * lerpf(low, high, 0.16), 0), Vector3(-from, tall * low, 0)],
		[thick * 1.15, thick, thick * 0.92, thick * 0.92, thick], func(_u: float, v: float, p: Vector3) -> Color:
			return paint.coat.lerp(paint.thin, 0.35 * smoothstep(0.75, 1.0, p.y / (tall * high))).lerp(paint.deep, 0.35 * v), 7, 10)


## From low on the belly up to as high as the rim, or the tea would run out before the pot was full.
static func _spout(m: MeshKit, line: PackedVector2Array, paint: Dictionary) -> void:
	var tall := line[-1].y
	var wide := Pottery.wide_at(line, tall * 0.42)
	var out := wide + 0.125
	m.tube([Vector3(wide - 0.035, tall * 0.36, 0), Vector3(wide + 0.030, tall * 0.46, 0), Vector3(out - 0.030, tall * 0.82, 0), Vector3(out + 0.012, tall * 1.04, 0)],
		[0.052, 0.040, 0.024, 0.019], func(_u: float, v: float, _p: Vector3) -> Color: return paint.deep.lerp(paint.coat, smoothstep(0.0, 0.4, v)).lerp(paint.thin, smoothstep(0.9, 1.0, v)), 8, 10)
	m.ball(Vector3(out + 0.014, tall * 1.05, 0), Vector3(0.012, 0.004, 0.012), paint.deep.darkened(0.6), 8, 4)


static func _lid(m: MeshKit, line: PackedVector2Array, paint: Dictionary) -> void:
	var tall := line[-1].y
	var rim := line[-1].x
	var dome := rim * 0.30
	var shape := PackedVector2Array([Vector2(rim * 0.80, -0.004), Vector2(rim + 0.010, 0.002), Vector2(rim + 0.013, 0.010), Vector2(rim + 0.004, 0.018)])
	for k in range(1, 6):
		var a := k * PI / 12.0
		shape.append(Vector2((rim + 0.004) * cos(a), 0.018 + dome * sin(a)))
	shape.append(Vector2(0.014, 0.018 + dome))
	m.surf(20, shape.size() - 1, func(u: float, v: float) -> Vector3:
		var p := shape[mini(roundi(v * (shape.size() - 1)), shape.size() - 1)]
		return Vector3(cos(u * TAU) * p.x, tall + p.y, -sin(u * TAU) * p.x), func(_u: float, v: float, _p: Vector3) -> Color:
			return paint.thin.lerp(paint.coat, smoothstep(0.15, 0.45, v)).lerp(paint.deep, 0.35 * smoothstep(0.75, 1.0, v)), true)
	m.ball(Vector3(0, tall + 0.018 + dome + 0.016, 0), Vector3(0.027, 0.021, 0.027), paint.coat, 8, 6)


# --- Lines ------------------------------------------------------------------------------------------------------------


## What was drawn on a piece. A line in the clay is a groove that the glaze has filled, and where wax was the clay stays bare.
## On a plate it lies in the plate: `flat` is how much lower that is than its rings say, and 0 for anything else.
static func drawn(look: Dictionary, grows: float, lip := 0.0, flat := 0.0) -> ArrayMesh:
	var line := Pottery.outline(look.rings, 48)
	var paint := colours_of(look)
	var glazed: bool = look.has("ware") or look.glaze != ""
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var tris := PackedInt32Array()
	for how: String in ["lines", "wax"]:
		var color: Color = paint.deep.darkened(0.55) if how == "lines" else paint.body.lightened(0.06) if glazed else Color("f0e2c0")
		for stroke: String in look.get(how, []):
			_ribbon(smoothed(Pottery.points_of(stroke)), line, LINE if how == "lines" else WAX, color, grows, lip, flat, [points, normals, colors, tris])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var extras := PackedVector2Array()
	var stuff := PackedFloat32Array()
	var on := PackedVector2Array()
	extras.resize(points.size())
	extras.fill(Vector2(0, WareModels.LIT))
	on.resize(points.size())
	stuff.resize(points.size() * 2)
	for i in points.size():
		stuff[i * 2] = Stuffs.number("smooth")
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = on
	arrays[Mesh.ARRAY_TEX_UV2] = extras
	arrays[Mesh.ARRAY_CUSTOM0] = stuff
	arrays[Mesh.ARRAY_INDEX] = tris
	return Better.build(arrays, {})


## A finger's points as a line without corners, each step the short way round the piece. x may go below 0 or over 1.
static func smoothed(from: PackedVector2Array) -> PackedVector2Array:
	var on := PackedVector2Array([from[0]])
	for i in range(1, from.size()):
		var step := from[i] - from[i - 1]
		on.append(on[-1] + Vector2(wrapf(step.x, -0.5, 0.5), step.y))
	var out := PackedVector2Array()
	for i in on.size() - 1:
		var pieces := maxi(1, ceili(maxf(absf(on[i + 1].x - on[i].x), absf(on[i + 1].y - on[i].y) * 0.7) / STEP * 2.0))
		for k in pieces:
			out.append(on[i].cubic_interpolate(on[i + 1], on[maxi(i - 1, 0)], on[mini(i + 2, on.size() - 1)], float(k) / pieces))
	out.append(on[-1])
	return out


static func _ribbon(path: PackedVector2Array, line: PackedVector2Array, half: float, color: Color, grows: float, lip: float, flat: float, into: Array) -> void:
	var tall := line[-1].y
	var first: int = into[0].size()
	if flat > 0.0:
		_in_a_plate(path, line, half, color, grows, flat, into)
		return
	for i in path.size():
		var t := clampf(path[i].y, 0.02, 0.985)
		var r := Pottery.wide_at(line, t * tall)
		var slope := (Pottery.wide_at(line, minf(t * tall + 0.008, tall)) - Pottery.wide_at(line, maxf(t * tall - 0.008, 0.0))) / 0.016
		var a := path[i].x * TAU
		var faces := Vector3(cos(a), -slope, sin(a)).normalized()
		var goes := path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]
		var along := Vector2(goes.x * TAU * r, goes.y * tall).normalized()  # Along the piece: round it, and up it.
		var up := Vector3(cos(a) * slope, 1.0, sin(a) * slope).normalized()
		var side := Vector3(-sin(a), 0, cos(a)) * -along.y + up * along.x
		var at := Vector3(cos(a), 0, sin(a)) * (r + 0.0065 + lip * WareModels._lip(a, t)) + Vector3(0, t * tall, 0)
		var wide := half * (0.35 if i in [0, path.size() - 1] else 1.0)
		for s: float in [-1.0, 1.0]:
			into[0].append((at + side * wide * s) * grows)
			into[1].append(faces)
			into[2].append(color)
	_sides(path.size(), first, into[3])


static func _sides(many: int, first: int, tris: PackedInt32Array) -> void:
	for i in many - 1:
		var c := first + i * 2
		for corner: int in [0, 1, 2, 1, 3, 2]:
			tris.append(c + corner)


## Here a point is how far round and how far out, and the line goes down the side and over the floor.
static func _in_a_plate(path: PackedVector2Array, line: PackedVector2Array, half: float, color: Color, grows: float, flat: float, into: Array) -> void:
	var first: int = into[0].size()
	var edge := line[-1].x - Pottery.WALL
	var bottom := Pottery.wide_at(line, WareModels.PLATE_FLOOR * 0.6 / flat) - Pottery.WALL
	var on := PackedVector2Array()
	for p in path:
		on.append(Vector2.from_angle(p.x * TAU) * p.y * line[-1].x)
	for i in on.size():
		var goes := (on[mini(i + 1, on.size() - 1)] - on[maxi(i - 1, 0)]).normalized()
		var side := Vector2(goes.y, -goes.x) * half * (0.35 if i in [0, on.size() - 1] else 1.0)
		for s: float in [-1.0, 1.0]:
			var at := on[i] + side * s
			var up := WareModels.PLATE_FLOOR + maxf(0.0, line[-1].y * flat - WareModels.PLATE_FLOOR) * (1.0 - sin(acos(clampf((at.length() - bottom) / maxf(edge - bottom, 0.001), 0.0, 1.0))))
			into[0].append(Vector3(at.x, up + 0.0045, at.y) * grows)
			into[1].append(Vector3.UP)
			into[2].append(color)
	_sides(on.size(), first, into[3])


# --- Tiles and the fountain -------------------------------------------------------------------------------------------


## One square of floor: four small tiles, each a little different, as they come out of a fire. With two glazes they take turns.
static func tile(look: Dictionary) -> ArrayMesh:
	var m := MeshKit.new(11)
	m.glow = WareModels.LIT
	m.stuff = "smooth"
	var one := WareModels.about(look.get("ware", Wares.PLAIN), look.glaze)
	var two := WareModels.about(look.over, look.get("over_glaze", "")) if look.has("over") else one
	m.box(Vector3(0, 0.010, 0), Vector3(1.0, 0.020, 1.0), Color(one.body).darkened(0.25), Vector3.ZERO, 0.0)
	for i in 4:
		var about: Dictionary = one if i in [0, 3] else two
		var at := Vector3(i % 2 - 0.5, 0, i / 2 - 0.5) * 0.50
		var color := m.vary(Color(about.coat), 0.025)
		m.surf(6, 6, func(u: float, v: float) -> Vector3:
			var edge := maxf(absf(u - 0.5), absf(v - 0.5)) * 2.0
			return at + Vector3((u - 0.5) * 0.475, 0.040 - 0.020 * pow(edge, 9.0) + 0.002 * sin(u * 7.0 + i) * sin(v * 6.0), (v - 0.5) * 0.475), func(u: float, v: float, _p: Vector3) -> Color:
				var edge := maxf(absf(u - 0.5), absf(v - 0.5)) * 2.0
				return color.lerp(Color(about.deep), 0.45 * smoothstep(0.5, 0.92, edge)).lerp(Color(about.thin), 0.6 * smoothstep(0.96, 1.0, edge)))
	return m.mesh()


## Everything but the basin: a foot under it, a small bowl over it, and the water. Without `runs` nothing falls from the small
## bowl. At home what falls moves, see falling().
static func fountain(look: Dictionary, grows: float, runs := true) -> ArrayMesh:
	var m := MeshKit.new(12)
	m.glow = WareModels.LIT
	m.stuff = "smooth"
	m.xf = Transform3D(Basis.from_scale(Vector3.ONE * grows), Vector3.ZERO)
	var paint := colours_of(look)
	var line := Pottery.outline(look.rings, 32)
	var tall := line[-1].y
	var rim := line[-1].x
	m.tube([Vector3(0, 0.03, 0), Vector3(0, tall * 0.9, 0), Vector3(0, tall + 0.10, 0)], [0.050, 0.030, 0.024], func(_u: float, v: float, _p: Vector3) -> Color: return paint.deep.lerp(paint.coat, v), 10, 8)
	var top := tall + TOP_HIGH
	var small := PackedVector2Array([Vector2(0.018, -0.012), Vector2(0.060, 0.004), Vector2(0.092, 0.028), Vector2(0.106, 0.050), Vector2(0.100, 0.054), Vector2(0.084, 0.032), Vector2(0.010, 0.020)])
	m.surf(20, small.size() - 1, func(u: float, v: float) -> Vector3:
		var p := small[roundi(v * (small.size() - 1))]
		return Vector3(cos(u * TAU) * p.x, top + p.y, -sin(u * TAU) * p.x), func(_u: float, v: float, _p: Vector3) -> Color: return paint.deep.lerp(paint.coat, smoothstep(0.0, 0.5, v)).lerp(paint.thin, 0.7 * smoothstep(0.45, 0.6, v)), true)
	for pool: Array in [[rim - Pottery.WALL * 1.1, tall * 0.80], [0.093, top + 0.044]]:
		m.surf(20, 3, func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU) * pool[0] * (1.0 - v), pool[1] + 0.002 * sin(v * 9.0), -sin(u * TAU) * pool[0] * (1.0 - v)),
			func(_u: float, v: float, _p: Vector3) -> Color: return WATER.lerp(Color("c4ecee"), v), true)
	for i in 4 if runs else 0:  # It runs over in four places.
		var a := i * TAU / 4.0 + 0.4
		var way := Vector3(cos(a), 0, sin(a))
		m.tube([way * 0.098 + Vector3(0, top + 0.052, 0), way * 0.122 + Vector3(0, top + 0.030, 0), way * 0.132 + Vector3(0, tall * 0.78, 0)], [0.006, 0.0075, 0.010], Color("d6f2f2"), 5, 6)
	return m.mesh()


const TOP_WIDE := 0.106  ## The small bowl of a fountain, on the wheel, and how high it stands over the rim of the basin.
const TOP_HIGH := 0.10


## The water of a fountain that moves, for look/shaders/fountain.gdshader: red is how far it has fallen, or how far out a point
## of a pool is, green how far round, and blue 1 for a pool. One drawing.
static func falling(look: Dictionary, grows: float) -> ArrayMesh:
	var m := MeshKit.new(13)
	m.xf = Transform3D(Basis.from_scale(Vector3.ONE * grows), Vector3.ZERO)
	var line := Pottery.outline(look.rings, 32)
	var tall := line[-1].y
	var top := tall + TOP_HIGH
	var low := tall * 0.80 + 0.004
	for i in 8:
		var a := i * TAU / 8.0 + 0.4
		var way := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a)) * (0.017 if i % 2 == 0 else 0.010)
		m.surf(2, 10, func(u: float, v: float) -> Vector3:
			var out := TOP_WIDE - 0.012 + 0.034 * sqrt(v)
			return way * (out + 0.004 * sin(u * PI)) + side * (u * 2.0 - 1.0) * (1.0 - 0.35 * sin(v * PI)) + Vector3(0, lerpf(top + 0.053, low, v * v) + 0.006 * sin(minf(v * 5.0, 1.0) * PI), 0),
			func(u: float, v: float, _p: Vector3) -> Color: return Color(v, fposmod(u * 0.33 + i * 0.37, 1.0), 0.0))
	for pool: Array in [[line[-1].x - Pottery.WALL * 1.2, low], [0.092, top + 0.047]]:
		m.surf(24, 4, func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU) * pool[0] * (1.0 - v), pool[1], -sin(u * TAU) * pool[0] * (1.0 - v)),
			func(u: float, v: float, _p: Vector3) -> Color: return Color(1.0 - v, u, 1.0), true)
	return m.mesh()


# --- Where it pours ---------------------------------------------------------------------------------------------------


## The mouth of the spout of a teapot, or the lip of a jug, in the size it stands in: what leaves it leaves it here.
static func spout(makes: String, look: Dictionary, grows: float) -> Vector3:
	var line := Pottery.outline(look.rings, 32)
	if makes == "jug":
		return Vector3(line[-1].x + LIP, line[-1].y, 0) * grows
	return Vector3(Pottery.wide_at(line, line[-1].y * 0.42) + 0.139, line[-1].y * 1.05, 0) * grows


## What it turns about when it is tipped: where the hand is, in the handle behind.
static func turning(makes: String, look: Dictionary, grows: float) -> Vector3:
	var line := Pottery.outline(look.rings, 32)
	var high := 0.60 if makes == "jug" else 0.54
	return Vector3(-Pottery.wide_at(line, line[-1].y * high) - (0.095 if makes == "jug" else 0.105) * 0.8, line[-1].y * high, 0) * grows


## Only the lid.
static func lid(look: Dictionary, grows: float) -> ArrayMesh:
	var m := MeshKit.new(3)
	m.glow = WareModels.LIT
	m.stuff = "smooth"
	m.xf = Transform3D(Basis.from_scale(Vector3.ONE * grows), Vector3.ZERO)
	_lid(m, Pottery.outline(look.rings, 32), colours_of(look))
	return m.mesh()
