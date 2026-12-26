class_name TaughtModels
extends RefCounted
## The garments whose patterns a neighbour shows the player, as wool: see KnittedModels, which sends them here, and "by" in
## data/clothes.json. Each has a part that is knitted last, so that another ball at the end shows: the bobbles of the collar,
## the button of the cap, the pockets of the scarf, and the collar and belt of the robe.

const IDS := ["knit_collar", "knit_flat_cap", "knit_pockets", "knit_robe"]
const LAST := 0.97  ## What is knitted last.
const POINTS := 7  ## Of the collar, each with a bobble.
const HEM := 0.36  ## The hem of the robe on a person, and its shoulders.
const TOP := 0.99
const BELT := 0.635


static func _is(at: float) -> Callable:
	return func(_u: float, _v: float, _p: Vector3) -> Color: return KnittedModels.wool(at)


# --- A flat cap: a wide low crown leaning over its peak ---------------------------------------------------------------


static func cap(m: MeshKit) -> void:
	m.stuff = "knit"
	m.surf(28, 12, func(u: float, v: float) -> Vector3:
		var over := minf(v / 0.72, 1.0)
		var under := maxf(0.0, (v - 0.72) / 0.28)
		var r := 1.10 * pow(sin(over * PI * 0.5), 0.80) - 0.15 * under
		var z := sin(u * TAU) * r
		var y := 0.172 * pow(cos(over * PI * 0.5), 0.70) - 0.066 * z * (1.0 - under) + 0.074 * (1.0 - under)
		return Vector3(cos(u * TAU) * r * 0.372, y - 0.012 * under, -0.012 + z * 0.362),
		func(_u: float, v: float, _p: Vector3) -> Color: return KnittedModels.wool(lerpf(0.94, 0.26, v)), true)
	m.surf(26, 6, func(u: float, v: float) -> Vector3:  # The band it sits on.
		var a := v * TAU
		return Vector3(cos(u * TAU) * (0.350 + 0.022 * cos(a)), 0.028 + 0.050 * sin(a), -0.03 + sin(u * TAU) * (0.326 + 0.022 * cos(a))),
		func(_u: float, v: float, _p: Vector3) -> Color: return KnittedModels.wool(0.20 + 0.04 * sin(v * TAU), 0.93), true)
	m.surf(18, 10, func(u: float, v: float) -> Vector3:  # The peak: thick, and bent down at the front.
		var a := (u - 0.5) * 2.5
		var out := 0.5 + 0.5 * cos(v * TAU)
		var far := 0.185 * pow(maxf(0.0, cos(a * 1.22)), 0.6)
		var at := Vector3(sin(a) * (0.345 + far * out * 0.62), 0.040 - 0.052 * out * out - 0.030 * sin(a) * sin(a), -0.03 + cos(a) * 0.322 + far * out)
		return at + Vector3(0, 0.017 * sin(v * TAU), 0),
		func(_u: float, v: float, _p: Vector3) -> Color: return KnittedModels.wool(0.09 - 0.07 * cos(v * TAU), 0.97), true)
	m.ball(Vector3(0, 0.247, -0.012), Vector3(0.040, 0.020, 0.040), KnittedModels.wool(LAST), 10, 6)
	m.stuff = ""


# --- A collar with points and bobbles ---------------------------------------------------------------------------------


## How far out the edge is at this angle: 1 at a point, 0 between two.
static func _point(u: float) -> float:
	return 1.0 - absf(fposmod(u * POINTS + 0.25, 1.0) * 2.0 - 1.0)  # Two of them share the front, so that none is in the way of a chin or the ground.


static func _tip(i: int) -> float:
	return (i + 0.25) / POINTS


static func collar(m: MeshKit) -> void:
	m.stuff = "knit"
	var lie := func(u: float, v: float, up: float) -> Vector3:
		var back := pow(maxf(0.0, -sin(u * TAU)), 0.45)  # Close and low behind, for chairs and long hair.
		var edge := lerpf(0.250 - 0.015 * back, 0.366 - 0.036 * absf(cos(u * TAU)) - 0.105 * back, _point(u))
		var r := lerpf(0.180, edge, v)
		return Vector3(cos(u * TAU) * r, lerpf(0.995, 0.955, v) - 0.62 * pow(maxf(0.0, r - 0.215), 1.0) - 0.8 * pow(maxf(0.0, r - 0.30), 1.4) - 0.090 * back * v * (1.0 - cos(u * TAU) * cos(u * TAU)) + (0.044 - 0.040 * back) * pow(cos(u * TAU), 2.0) * sin(minf(1.0, v * 1.6) * PI * 0.5) + up, 0.012 + sin(u * TAU) * r * (0.90 - 0.06 * back))
	m.surf(POINTS * 6, 6, func(u: float, v: float) -> Vector3: return lie.call(u, v, 0.014), func(_u: float, v: float, _p: Vector3) -> Color: return KnittedModels.wool(0.80 * (1.0 - v)), true)
	m.surf(20, 7, func(u: float, v: float) -> Vector3:
		var a := v * TAU
		return Vector3(cos(u * TAU) * (0.182 + 0.040 * cos(a)), 0.995 + 0.044 * sin(a), 0.012 + sin(u * TAU) * (0.164 + 0.040 * cos(a))), KnittedModels.wool(0.86), true)
	for i in POINTS:
		m.ball(lie.call(_tip(i), 1.0, -0.016), 0.040, KnittedModels.wool(LAST), 9, 7, 0.08)
	m.stuff = ""


static func _collar_band(m: MeshKit) -> void:
	var lie := func(u: float, v: float) -> Vector3:
		var r := lerpf(0.95, lerpf(1.36, 1.92, _point(u)), v)
		return Vector3(cos(u * TAU) * r, 0.16 - 0.52 * maxf(0.0, r - 1.1), sin(u * TAU) * r)
	m.surf(POINTS * 4, 4, lie, func(_u: float, v: float, _p: Vector3) -> Color: return KnittedModels.wool(0.80 * (1.0 - v)), true)
	m.surf(16, 5, func(u: float, v: float) -> Vector3:
		var a := v * TAU
		return Vector3(cos(u * TAU) * (1.0 + 0.17 * cos(a)), 0.16 + 0.17 * sin(a), sin(u * TAU) * (1.0 + 0.17 * cos(a))), KnittedModels.wool(0.86), true)
	for i in POINTS:
		m.ball(lie.call(_tip(i), 1.0), 0.20, KnittedModels.wool(LAST), 7, 5, 0.08)


# --- A long scarf with a pocket at each end ---------------------------------------------------------------------------


static func pockets(m: MeshKit) -> void:
	m.stuff = "knit"
	m.surf(22, 8, func(u: float, v: float) -> Vector3:
		var a := v * TAU
		var back := 0.5 - 0.5 * sin(u * TAU)  # Wide behind, and narrower where it turns down.
		return Vector3(cos(u * TAU) * (0.212 + 0.052 * cos(a)), 0.970 + 0.018 * back + (0.062 + 0.014 * back) * sin(a), 0.022 + sin(u * TAU) * (0.192 + 0.052 * cos(a))),
		func(_u: float, v: float, _p: Vector3) -> Color: return KnittedModels.wool(0.83 + 0.04 * sin(v * TAU)), true)
	for s: float in [-1.0, 1.0]:
		var hang := func(v: float) -> Vector3: return Vector3(s * (0.118 + 0.022 * v), 0.965 - 0.455 * v, 0.236 + 0.056 * v)
		_strip(m, hang, 0.088, 0.021, 0.0, 1.0, func(v: float) -> float: return 0.84 * (1.0 - v), 12)
		_strip(m, func(v: float) -> Vector3: return hang.call(v) + Vector3(0, 0, 0.020), 0.093, 0.022, 0.62, 0.985, func(_v: float) -> float: return 0.93, 6)
		_strip(m, func(v: float) -> Vector3: return hang.call(v) + Vector3(0, 0, 0.028), 0.099, 0.024, 0.60, 0.68, func(_v: float) -> float: return LAST, 2)
		m.stuff = "wood"
		m.ball(hang.call(0.64) + Vector3(0, 0, 0.056), Vector3(0.019, 0.019, 0.010), Color("a9744a"), 8, 5)
		m.stuff = "knit"
	m.stuff = ""


## A flat piece of knitting that follows a line down, from one height on it to another, with round edges.
static func _strip(m: MeshKit, line: Callable, half: float, thick: float, from: float, to: float, done: Callable, nv: int, sways: Variant = null) -> void:
	m.surf(12, nv + 2, func(u: float, v: float) -> Vector3:
		var row := clampf((v * (nv + 2) - 1.0) / nv, 0.0, 1.0)
		var end := 0.0 if v <= 0.0 or v >= 1.0 else 1.0
		var a := u * TAU
		var x := signf(cos(a)) * pow(absf(cos(a)), 0.45)
		var z := signf(sin(a)) * pow(absf(sin(a)), 0.75)
		return line.call(lerpf(from, to, row)) + Vector3(x * half * end, 0, z * thick * end),
		func(_u: float, v: float, _p: Vector3) -> Color: return KnittedModels.wool(done.call(lerpf(from, to, clampf((v * (nv + 2) - 1.0) / nv, 0.0, 1.0)))), true, true, sways)


## The two ends on an animal, as Outfit.parts gives them. `seat` is the neck in Outfit.SEATS. They hang straight down in front of
## whoever stands up, and on either side of whoever goes on four feet, where the pockets can be got at.
static func ends(dye: String, seat: Array) -> Array:
	var one := ClothesModels.drawn("end:knit_pockets", "knit_pockets", dye, _end)
	var lean: float = seat[3]
	var wide: Vector2 = seat[2]
	var big := (wide.x + wide.y) * 0.5
	var out := []
	for s: float in [-1.0, 1.0]:
		var at := Transform3D.IDENTITY
		if seat.size() > 4:  # Low on the ground.
			var low: Array = seat[4]
			at = Transform3D(Basis(Vector3.RIGHT, low[3]) * Basis.from_scale(Vector3(1.0, 0.62, 1.0) * float(low[1]) * 0.95), low[0]) * Transform3D(Basis(Vector3.BACK, s * 0.46), Vector3(s * 0.26, 0.12, 0.02 + 0.03 * s))
		elif lean > 0.8 and lean < 2.0:
			at = Transform3D(Basis(Vector3.UP, s * 1.45) * Basis(Vector3.RIGHT, -0.16) * Basis.from_scale(Vector3.ONE * big * 0.84), seat[1] + Vector3(s * wide.x * 1.06, big * 0.10, 0.0))
		else:
			var way := Basis(Vector3.RIGHT, lean if lean > 2.0 else lean * 0.30 if lean > 0.2 else -0.30)  # Over a round belly.
			at = Transform3D(way * Basis.from_scale(Vector3.ONE * big), seat[1] + Basis(Vector3.RIGHT, lean) * Vector3(0, 0, wide.y)) * Transform3D(Basis.IDENTITY, Vector3(s * 0.45, 0, 0))
		out.append([one, seat[0], at])
	return out


## One of them, from the neck at nothing down, facing +z, for a neck that reaches 1.
static func _end(m: MeshKit) -> void:
	m.stuff = "knit"
	var hang := func(v: float) -> Vector3: return Vector3(0, 0.04 - 1.32 * v, 0.02 + 0.10 * sin(v * PI * 0.62))
	_strip(m, hang, 0.38, 0.10, 0.0, 1.0, func(v: float) -> float: return 0.84 * (1.0 - v), 6)
	_strip(m, func(v: float) -> Vector3: return hang.call(v) + Vector3(0, 0, 0.09), 0.41, 0.10, 0.56, 0.98, func(_v: float) -> float: return 0.93, 3)
	m.stuff = "wood"
	m.ball(hang.call(0.66) + Vector3(0, 0, 0.21), Vector3(0.10, 0.10, 0.045), Color("a9744a"), 7, 4)
	m.stuff = ""


# --- A robe with a wide collar and a belt -----------------------------------------------------------------------------


## A point on the front of the robe at a height, this far to the side and this far out of it.
static func _front(x: float, y: float, out: float) -> Vector3:
	var r := lerpf(0.185, 0.335, pow(clampf((TOP - y) / (TOP - HEM), 0.0, 1.0), 0.8)) + out
	return Vector3(x, y, 0.85 * sqrt(maxf(0.0, r * r - x * x)))


static func robe(m: MeshKit) -> void:
	m.stuff = "knit"
	var rows := func(_u: float, _v: float, p: Vector3) -> Color: return KnittedModels.wool(0.86 * (p.y - HEM) / (TOP - HEM))
	ClothesModels._cone(m, TOP, HEM, 0.185, 0.335, rows, 26, 16, 0.003)
	m.surf(26, 6, func(u: float, v: float) -> Vector3:  # The hem, turned up.
		var a := v * TAU
		return Vector3(cos(u * TAU) * (0.330 + 0.016 * cos(a)), HEM + 0.028 + 0.030 * sin(a), sin(u * TAU) * (0.281 + 0.016 * cos(a))), KnittedModels.wool(0.03), true)
	m.stuff = ""
	m.surf(8, 7, func(u: float, v: float) -> Vector3:  # What shows where it is open.
		return _front((u - 0.5) * 0.25 * pow(1.0 - v, 0.8), lerpf(0.985, 0.745, v), 0.008), ClothesModels.SKIN, false, false)
	m.stuff = "knit"
	for s: float in [-1.0, 1.0]:
		var way := [Vector3(-s * 0.02, 1.012, -0.166), Vector3(s * 0.135, 1.008, -0.105), Vector3(s * 0.182, 0.985, 0.015), _front(s * 0.142, 0.915, 0.014), _front(s * 0.070, 0.805, 0.016), _front(s * 0.004, 0.715, 0.018 + 0.010 * s), _front(-s * 0.022, 0.650, 0.012)]
		m.tube(way, [0.044, 0.050, 0.052, 0.052, 0.046, 0.038, 0.026], KnittedModels.wool(0.91), 9, 16)
	m.tube([_front(0.030, 0.62, 0.002), _front(0.036, 0.52, 0.002), _front(0.042, 0.385, 0.002)], [0.013, 0.013, 0.013], KnittedModels.wool(0.91, 0.94), 6, 8)
	m.surf(26, 7, func(u: float, v: float) -> Vector3:
		var a := v * TAU
		var r := 0.281 + 0.019 * cos(a)
		return Vector3(cos(u * TAU) * r, BELT + 0.036 * sin(a), sin(u * TAU) * r * 0.86), KnittedModels.wool(LAST), true)
	var knot := _front(0.055, BELT, 0.030)
	m.ball(knot, Vector3(0.038, 0.036, 0.026), KnittedModels.wool(LAST), 9, 6)
	for s: float in [-1.0, 1.0]:
		var low := 0.425 if s > 0.0 else 0.465
		m.tube([knot, _front(0.055 + s * 0.030, 0.565, 0.026), _front(0.055 + s * 0.046, low, 0.024)], [0.018, 0.018, 0.021], KnittedModels.wool(LAST), 7, 8)
		m.ball(_front(0.055 + s * 0.047, low - 0.012, 0.024), Vector3(0.026, 0.028, 0.022), KnittedModels.wool(LAST), 7, 5)
	m.stuff = ""


## A wide sleeve with a deep cuff.
static func robe_sleeve(m: MeshKit, s: float) -> void:
	var skin := ClothesModels.SKIN
	m.stuff = "knit"
	m.tube([Vector3(0, 0.08, 0), Vector3(0, 0.068, 0), Vector3(0, 0.04, 0), Vector3(0, 0.0, 0), Vector3(s * 0.05, -0.10, 0.0), Vector3(s * 0.1, -0.2, 0.0), Vector3(s * 0.108, -0.27, 0.013), Vector3(s * 0.11, -0.33, 0.025)],
		[0.004, 0.050, 0.076, 0.087, 0.088, 0.090, 0.093, 0.094], func(_u: float, _v: float, p: Vector3) -> Color: return KnittedModels.wool(0.86 * (p.y + 0.90 - HEM) / (TOP - HEM)), 11, 14)
	m.tube([Vector3(s * 0.108, -0.275, 0.014), Vector3(s * 0.109, -0.30, 0.018), Vector3(s * 0.111, -0.35, 0.027), Vector3(s * 0.112, -0.37, 0.031)], [0.092, 0.103, 0.104, 0.092], KnittedModels.wool(0.91), 11, 6)
	m.stuff = ""
	m.ball(Vector3(s * 0.11, -0.41, 0.03), Vector3(0.058, 0.068, 0.062), skin, 9, 6)
	m.ball(Vector3(s * 0.075, -0.405, 0.070), Vector3(0.024, 0.034, 0.024), skin, 7, 5)


# --- On an animal -----------------------------------------------------------------------------------------------------


## Round a neck that reaches 1 from its middle. See Outfit.band.
static func band(m: MeshKit, id: String) -> void:
	m.stuff = "knit"
	if id == "knit_collar":
		_collar_band(m)
	else:
		m.surf(18, 7, func(u: float, v: float) -> Vector3:
			var a := v * TAU
			return Vector3(cos(u * TAU) * (1.0 + 0.21 * cos(a)), 0.27 * sin(a), sin(u * TAU) * (1.0 + 0.21 * cos(a))), func(_u: float, v: float, _p: Vector3) -> Color: return KnittedModels.wool(0.83 + 0.04 * sin(v * TAU)), true)
	m.stuff = ""


## A robe reaches further than a jumper, and is thicker.
static func reach(how: Array, id: String) -> Array:
	return [how[0], maxf(0.06, float(how[1]) - (0.10 if how[0] == 1 else 0.04)), how[2], float(how[3]) * 1.3] if id == "knit_robe" else how


## Its collar and belt, which lie on the body of whoever has it on. `own` and `body` are as in KnittedModels.wrapped().
static func over(own: Array, body: int, how: Array, id: String, code: String) -> Mesh:
	if id != "knit_robe":
		return null
	var axis: int = how[0]
	var points: PackedVector3Array = own[0][Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = own[0][Mesh.ARRAY_BONES]
	var list: PackedInt32Array = own[0][Mesh.ARRAY_INDEX]
	var low := INF
	var high := -INF
	for i in points.size():
		if bones[i * 4] == body:
			low = minf(low, points[i][axis])
			high = maxf(high, points[i][axis])
	var at_height := func(part: float) -> float: return lerpf(low, high, lerpf(float(how[1]), float(how[2]), part))
	var thick := float(how[3])
	var m := MeshKit.new(9)
	m.usual = "cloth"
	m.stuff = "knit"
	var waist := _round(points, bones, list, body, axis, at_height.call(0.42))
	var size := 0.0
	for p: Vector3 in waist:
		size += p.distance_to(waist[0]) / waist.size()
	var fat := minf(size * 0.075, (high - low) * 0.062)  # Somebody as flat as a crab has less of a collar.
	_hoop(m, waist, axis, thick + fat * 0.35, Vector2(fat, fat * 1.5), LAST)
	var top := _round(points, bones, list, body, axis, at_height.call(0.93))
	if axis == 1:
		# From behind the neck down to the belt, as far apart as the head is wide, then one over the other.
		var steps := []
		var plump := 1.7 if size * 0.075 > fat else 1.0
		for i in 7:
			steps.append(_round(points, bones, list, body, axis, at_height.call(lerpf(0.93, 0.44, i / 6.0))))
		for s: float in [-1.0, 1.0]:
			var way := []
			var radii := []
			for i in 4:  # Round the back of the neck.
				way.append(_along(top, -PI * 0.5 + s * (i * 0.46 - 0.22), thick + fat * 0.2))
				radii.append(fat * 1.25 * plump)
			for i in 7:
				var a := lerpf(0.95, -0.10, pow(i / 6.0, 0.85))
				way.append(_along(steps[i], PI * 0.5 - s * a, thick + fat * (0.2 + 0.12 * s * float(i > 4))))
				radii.append(fat * lerpf(1.35 * plump, 0.8, i / 6.0))
			m.tube(way, radii, KnittedModels.wool(0.91), 7, 16)
		var knot := _along(waist, PI * 0.5 - 0.22, thick + fat * 1.2)
		m.ball(knot, Vector3(fat * 1.5, fat * 1.4, fat), KnittedModels.wool(LAST), 8, 5)
		var lower := _round(points, bones, list, body, axis, at_height.call(0.12))
		for s: float in [-1.0, 1.0]:
			var end := _along(lower, PI * 0.5 - 0.22 - s * 0.16, thick + fat * 0.9)
			end.y = lerpf(end.y, knot.y, 0.0 if s > 0.0 else 0.22)
			m.tube([knot, knot.lerp(end, 0.5) + Vector3(0, 0, fat * 0.7), end], [fat * 0.7, fat * 0.7, fat * 0.85], KnittedModels.wool(LAST), 6, 6)
	else:
		_hoop(m, top, axis, thick + fat * 0.3, Vector2(fat * 1.2, fat * 1.6), 0.91)
		var knot := _along(waist, 0.75, thick + fat * 0.9)
		m.ball(knot, Vector3(fat, fat, fat * 1.5), KnittedModels.wool(LAST), 8, 5)
		for s: float in [-1.0, 1.0]:
			m.ball(knot + Vector3(fat * 0.3, 0, s * fat * 1.9), Vector3(fat * 0.6, fat * 1.0, fat * 1.7), KnittedModels.wool(LAST), 8, 5)
	m.stuff = ""
	return KnittedModels.paint(m.mesh(), id, code if Knitted.is_code(code) else Knitted.PLAIN)


## The outline of a body cut across at a height: points all the way round, from +x on towards the front (or the top, for
## somebody who lies along).
static func _round(points: PackedVector3Array, bones: PackedInt32Array, list: PackedInt32Array, body: int, axis: int, at: float) -> Array:
	var cuts := []
	var middle := Vector2.ZERO
	var across := 2 if axis == 1 else 1
	for t in range(0, list.size(), 3):
		if bones[list[t] * 4] != body or bones[list[t + 1] * 4] != body or bones[list[t + 2] * 4] != body:
			continue
		var pair := []
		for e in 3:
			var p := points[list[t + e]]
			var q := points[list[t + (e + 1) % 3]]
			if (p[axis] - at) * (q[axis] - at) < 0.0:
				var x := p.lerp(q, (at - p[axis]) / (q[axis] - p[axis]))
				pair.append(Vector2(x.x, x[across]))
		if pair.size() == 2:
			cuts.append(pair)
			middle += pair[0] + pair[1]
	middle /= maxf(1.0, cuts.size() * 2.0)
	middle.x = 0.0
	const MANY := 24
	var far := PackedFloat32Array()
	far.resize(MANY)
	for i in MANY:
		var way := Vector2.from_angle(i * TAU / MANY)
		for c: Array in cuts:
			var hit: Variant = Geometry2D.segment_intersects_segment(middle, middle + way * 9.0, c[0], c[1])
			if hit != null:
				far[i] = maxf(far[i], (hit as Vector2).distance_to(middle))
	var out := []
	for i in MANY:
		var r := far[i]
		if r == 0.0:  # A gap in it. As far as its neighbours.
			r = maxf(far[(i + 1) % MANY], far[(i + MANY - 1) % MANY])
		var p := middle + Vector2.from_angle(i * TAU / MANY) * r
		out.append(Vector3(p.x, at, p.y) if axis == 1 else Vector3(p.x, p.y, at))
	out.append(Vector3(0, at, middle.y) if axis == 1 else Vector3(0, middle.y, at))  # Its middle comes last.
	return out


## A point on that outline, or this far out of it.
static func _along(line: Array, angle: float, out: float) -> Vector3:
	var many := line.size() - 1
	var at := fposmod(angle / TAU, 1.0) * many
	var i := int(at) % many
	var a: Vector3 = line[i]
	var b: Vector3 = line[(i + 1) % many]
	var middle: Vector3 = line[many]
	var p := a.lerp(b, at - floorf(at))
	return p + (p - middle).normalized() * out


static func _hoop(m: MeshKit, line: Array, axis: int, out: float, fat: Vector2, done: float) -> void:
	var up := Vector3.UP if axis == 1 else Vector3.BACK
	m.surf(24, 6, func(u: float, v: float) -> Vector3: return _along(line, u * TAU, out + fat.x * cos(v * TAU)) + up * fat.y * sin(v * TAU), KnittedModels.wool(done), true)


# --- On a line --------------------------------------------------------------------------------------------------------


const SWAYS := 0.10  ## What hangs at the bottom swings this much, as in ClothesModels._sheet.


## For what is sewn on a sheet from one height to another, or it would swing out from under it.
static func _swings(from: float, to: float) -> Callable:
	return func(_u: float, v: float) -> float: return SWAYS * pow(lerpf(from, to, v), 2.0)


static func hung(m: MeshKit, id: String) -> void:
	m.stuff = "knit"
	var pegs := 0.14
	match id:
		"knit_collar":
			pegs = 0.10
			var lie := func(u: float, v: float) -> Vector3:
				var a := PI + u * PI
				var r := lerpf(0.10, lerpf(0.21, 0.31, 1.0 - absf(fposmod(u * 5.0, 1.0) * 2.0 - 1.0)), v)
				return Vector3(cos(a) * r, -0.02 + sin(a) * r * 1.1, 0.012 * v)
			ClothesModels._sheet(m, 30, 6, lie, func(_u: float, v: float, _p: Vector3) -> Color: return KnittedModels.wool(0.80 * (1.0 - v)))
			m.sway = SWAYS
			for i in 5:
				m.ball(lie.call((i + 0.5) / 5.0, 1.0) + Vector3(0, 0, 0.02), 0.038, KnittedModels.wool(LAST), 8, 6, 0.08)
		"knit_pockets":
			pegs = 0.0
			for side: Array in [[-1.0, 0.0], [1.0, 0.02]]:
				ClothesModels._sheet(m, 4, 12, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 0.17 + side[0] * 0.095, 0.012 - (0.70 + side[1]) * v, 0.01), func(_u: float, v: float, _p: Vector3) -> Color: return KnittedModels.wool(0.84 * (1.0 - v)))
				var low := -0.66 - float(side[1])
				_strip(m, func(v: float) -> Vector3: return Vector3(side[0] * 0.095, low + 0.17 * (1.0 - v), 0.045), 0.088, 0.018, 0.0, 1.0, func(_v: float) -> float: return 0.93, 4, func(_u: float, v: float) -> float: return SWAYS * pow(lerpf(0.72, 0.96, v), 2.0))
				m.sway = SWAYS * 0.6
				m.stuff = "wood"
				m.ball(Vector3(side[0] * 0.095, low + 0.14, 0.068), Vector3(0.018, 0.018, 0.010), Color("a9744a"), 8, 5)
				m.stuff = "knit"
			for s: float in [-1.0, 1.0]:
				m.box(Vector3(s * 0.095, 0.02, 0), Vector3(0.03, 0.09, 0.05), Color("e2cfa4"))
		"knit_robe":
			var up := func(_u: float, v: float, _p: Vector3) -> Color: return KnittedModels.wool(0.86 * (1.0 - v))
			ClothesModels._sheet(m, 8, 14, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * (0.36 + 0.16 * v), -0.02 - 0.74 * v - 0.03 * sin(u * PI) * (1.0 - v), 0), up)
			for s: float in [-1.0, 1.0]:
				ClothesModels._sheet(m, 3, 5, func(u: float, v: float) -> Vector3: return Vector3(s * (0.17 + v * 0.11 + (u - 0.5) * 0.16), -0.04 - v * 0.34 + (u - 0.5) * -0.03 * s, -0.012),
					func(_u: float, v: float, _p: Vector3) -> Color: return KnittedModels.wool(0.91 if v > 0.75 else 0.86 * (1.0 - (0.04 + v * 0.34) / 0.76)))
				m.tube([Vector3(s * 0.11, -0.03, 0.012), Vector3(s * 0.075, -0.16, 0.022), Vector3(0.0, -0.33, 0.026), Vector3(-s * 0.012, -0.40, 0.024)], [0.030, 0.032, 0.028, 0.018], KnittedModels.wool(0.91), 7, 9, _swings(0.0, 0.52))
				m.tube([Vector3(0.02, -0.41, 0.036), Vector3(0.02 + s * 0.022, -0.50, 0.040), Vector3(0.02 + s * 0.030, -0.60 + s * 0.02, 0.040)], [0.014, 0.014, 0.017], KnittedModels.wool(LAST), 6, 6, _swings(0.52, 0.80))
			m.sway = SWAYS * 0.27
			m.tube([Vector3(-0.215, -0.405, 0.006), Vector3(0, -0.41, 0.036), Vector3(0.215, -0.405, 0.006)], [0.020, 0.022, 0.020], KnittedModels.wool(LAST), 7, 8)
	m.stuff = ""
	m.sway = 0.0
	if pegs > 0.0:
		for s: float in [-1.0, 1.0]:
			m.box(Vector3(s * pegs, 0.01, 0), Vector3(0.03, 0.09, 0.05), Color("e2cfa4"))
