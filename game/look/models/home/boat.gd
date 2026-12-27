extends RefCounted
## The sailing boat, drawn a stage at a time (core/stages.gd): a hull of five planks a side on its cradle, a mast with one
## striped sail, and a lantern on a crook at the stern. On the water it is drawn in pieces, without the cradle (`afloat`).
## Its bow is towards +x. What it does is in core/sail_boat.gd. See FurnitureModels for what these constants mean.

const HEIGHT := {"sail_boat": 2.72}
const RISES := {"sail_boat": [-1.52, 0.0, 0.0]}  ## The hull alone is lower.
const UNDER := {"sail_boat": [[0.0, 0.0, 1.30, 0.60, 0.80]]}
const TOUCH := {"sail_boat": [Vector3(-1.0, 0.65, 0.3), Vector3(-0.35, 0.6, 0.5), Vector3(0.35, 0.6, 0.5), Vector3(1.05, 0.8, 0.15), Vector3(-1.0, 0.65, -0.3), Vector3(-0.35, 0.6, -0.5), Vector3(0.35, 0.6, -0.5),
	Vector3(0, 0.25, 0.3), Vector3(0, 0.25, -0.3)]}
const PAINT := {"sail_boat": GLAZE}
const MATTER := {"sail_boat": "wood"}

const GLAZE := Color("2f7f88")
const SLIP := Color("f4e8cd")
const FOOT := Color("b9563c")
const TIMBER := Color("a4794d")
const PALE := Color("cfa673")
const COPPER := Color("b8754c")
const LONG := [-1.24, 1.26]  ## Where the stern and the bow are.
const KEEL := 0.30
const FLOOR := 0.45  ## How high up the boards lie that somebody's feet stand on.
const WATER := 0.40  ## How deep it lies in the sea.
const STRAKES := 5
const MAST := Vector3(0.40, 0.45, 0.0)
const HEAD := 2.42  ## Of the mast.
const LIGHT := Vector3(-1.345, 1.54, 0.0)  ## The lantern.
const STERN := Vector3(-0.66, FLOOR, 0.0)  ## Where somebody sits to steer and to fish,
const BENCH := Vector3(0.02, FLOOR, 0.0)  ## and to row.
const LOCK := Vector3(-0.30, 0.86, 0.50)  ## Where an oar turns.
const TACK := Vector3(0.84, 1.24, 0)  ## The corners of the sail: the lower ones,
const CLEW := Vector3(-0.92, 1.34, 0)
const THROAT := Vector3(0.88, 1.76, 0)  ## and those on the yard.
const PEAK := Vector3(-0.72, 2.66, 0)
const BANDS := 6

static var _made := {}


## What one stage adds.
static func _sail_boat_up(m: MeshKit, n: int, _of: int) -> void:
	match n:
		1:
			m.part(1, "set")
			_cradle(m)
			m.part(2, "lay")
			_hull(m)
			m.part(3, "lay")
			_rails(m)
			m.part(4, "lay")
			_inside(m)
			for side: float in [-1.0, 1.0]:
				m.part(5 if side < 0.0 else 6, "lay")
				_oar(m, Transform3D(Basis(Vector3.UP, side * 0.03) * Basis(Vector3.BACK, 0.02), Vector3(-0.72, 0.735, side * 0.20)))
			m.part(7, "rope")
			_coil(m)
		2:
			m.part(1, "post")
			_mast(m)
			m.part(2, "hang")
			_spars(m)
			m.part(3, "drape")
			_sail(m, SailBoat.USUAL)
			m.part(4, "rope")
			_ropes(m)
		3:
			m.part(1, "post")
			_crook(m)
			m.part(2, "hang")
			_lantern(m)
			m.part(3, "hang")
			_cap(m)
	m.stuff = ""
	m.glow = 0.0


# --- The hull ---------------------------------------------------------------------------------------------------------


## A point of the hull: `u` from the stern to the bow, `s` from -1 at one edge past 0 at the keel to 1 at the other.
static func _skin(u: float, s: float, off := 0.0) -> Vector3:
	var wide := 0.53 - 0.20 * pow(maxf(0.0, (0.42 - u) / 0.42), 2.0) if u < 0.42 else 0.53 * pow(maxf(0.0, 1.0 - pow((u - 0.42) / 0.58, 2.3)), 0.80) + 0.012
	var low := KEEL + 0.05 * pow(maxf(0.0, (0.35 - u) / 0.35), 2.0) + 0.24 * pow(maxf(0.0, (u - 0.62) / 0.38), 2.4)
	var high := edge(u)
	var a := absf(s) * PI * 0.5
	var x := lerpf(LONG[0], LONG[1], u) + 0.15 * absf(s) * smoothstep(0.75, 1.0, u) - 0.06 * absf(s) * smoothstep(0.2, 0.0, u)
	return Vector3(x, low + (high - low) * pow(1.0 - cos(a), 0.86) - off * cos(a), signf(s) * (wide * pow(sin(a), 0.74) + off * sin(a)))


## How high its edge is there.
static func edge(u: float) -> float:
	return 0.80 + 0.12 * pow(maxf(0.0, (0.4 - u) / 0.4), 2.0) + 0.27 * pow(maxf(0.0, (u - 0.4) / 0.6), 2.2)


static func _hull(m: MeshKit) -> void:
	m.stuff = "wood"
	var rows := STRAKES * 4 - 1  # Two for each plank, so that every one laps over the one below it.
	m.surf(rows, 14, func(v: float, u: float) -> Vector3:
		var j := roundi(v * rows)
		var plank := j / 2 - STRAKES
		var t := (plank + float(j % 2)) / STRAKES
		var low_edge := (t if plank >= 0 else -t) == (plank if plank >= 0 else -plank - 1) / float(STRAKES)
		return _skin(u, t, 0.020 if low_edge else 0.002),
		func(v: float, _u: float, p: Vector3) -> Color:
			var plank := roundi(v * rows) / 2 - STRAKES
			var up := plank if plank >= 0 else -plank - 1
			var c: Color = [FOOT, FOOT, SLIP, GLAZE, GLAZE][up]
			return c.darkened(0.05 + 0.05 * sin(p.x * 9.0 + up * 2.1)))
	for i in 5:  # The flat stern.
		var a := _skin(0.0, i / 5.0)
		var b := _skin(0.0, (i + 1) / 5.0)
		m.quad(a * Vector3(1, 1, -1), a, b, b * Vector3(1, 1, -1), GLAZE if i > 2 else SLIP if i > 1 else FOOT, Vector3(0.5, 0.6, 0))
		m.quad((a + Vector3(0.03, 0, 0)) * Vector3(1, 1, -1), a + Vector3(0.03, 0, 0), b + Vector3(0.03, 0, 0), (b + Vector3(0.03, 0, 0)) * Vector3(1, 1, -1), PALE.darkened(0.12), Vector3(-3, 0.6, 0))
	m.surf(12, 8, func(u: float, v: float) -> Vector3: return _skin(minf(u, 0.985), v * 2.0 - 1.0, -0.012),
		func(u: float, _v: float, p: Vector3) -> Color: return PALE.darkened(0.10 + 0.22 * smoothstep(0.8, 0.4, p.y) + 0.04 * sin(u * 40.0)), false, false)


static func _rails(m: MeshKit) -> void:
	m.stuff = "wood"
	for side: float in [-1.0, 1.0]:
		m.tube(range(9).map(func(i: int) -> Vector3: return _skin(i / 8.0, side, 0.012) + Vector3(0, 0.012, 0)), range(9).map(func(_i: int) -> float: return 0.030), TIMBER, 6, 12)
	m.tube([_skin(0.0, 1.0) + Vector3(0, 0.012, 0), _skin(0.0, -1.0) + Vector3(0, 0.012, 0)], [0.030, 0.030], TIMBER, 6, 1)
	# The keel, and the stem it runs up into.
	m.tube([_skin(0.0, 0.0) + Vector3(-0.02, -0.02, 0), _skin(0.4, 0.0) - Vector3(0, 0.03, 0), _skin(0.75, 0.0) - Vector3(0, 0.02, 0), _skin(0.95, 0.0) + Vector3(0.03, 0, 0), _skin(1.0, 0.55) * Vector3(1, 1, 0) + Vector3(0.02, 0, 0), _skin(1.0, 1.0) * Vector3(1, 1, 0) + Vector3(0.05, 0.10, 0)],
		[0.032, 0.034, 0.034, 0.034, 0.036, 0.040], TIMBER.darkened(0.12), 6, 14)
	m.ball(_skin(1.0, 1.0) * Vector3(1, 1, 0) + Vector3(0.05, 0.125, 0), 0.052, HomeKit.BRASS, 8, 6)
	m.stuff = "brass"
	for side: float in [-1.0, 1.0]:
		for i in 2:
			m.stick(LOCK * Vector3(1, 1, side) + Vector3((i - 0.5) * 0.09, -0.05, 0), LOCK * Vector3(1, 1, side) + Vector3((i - 0.5) * 0.11, 0.07, 0), 0.013, HomeKit.BRASS, 5)


## Half as wide as it is inside, at that height.
static func _room(x: float, y: float) -> float:
	var u := inverse_lerp(LONG[0], LONG[1], x)
	var out := 0.0
	for i in 13:
		var p := _skin(u, i / 12.0, -0.02)
		if p.y <= y:
			out = p.z
	return out


static func _inside(m: MeshKit) -> void:
	m.stuff = "wood"
	for i in 5:  # Loose boards over the bottom.
		var z := (i - 2) * 0.125
		var from := -1.10
		while _room(from, FLOOR - 0.02) < absf(z) + 0.065 and from < -0.2:
			from += 0.05
		var to := 0.86
		while _room(to, FLOOR - 0.02) < absf(z) + 0.065 and to > 0.2:
			to -= 0.05
		m.box(Vector3((from + to) * 0.5, FLOOR - 0.012, z), Vector3(to - from, 0.022, 0.115), m.vary(PALE, 0.05), Vector3.ZERO, 0.004)
	for at: Array in [[-0.84, 0.32], [-0.14, 0.24], [0.40, 0.22]]:
		var half := minf(_room(at[0] - at[1] * 0.5, 0.65), _room(at[0] + at[1] * 0.5, 0.65)) - 0.012
		m.box(Vector3(at[0], 0.670, 0), Vector3(at[1], 0.034, half * 2.0), m.vary(TIMBER.lightened(0.10), 0.03), Vector3.ZERO, 0.004)
	for x: float in [-0.5, 0.12, 0.74]:  # Ribs.
		var u := inverse_lerp(LONG[0], LONG[1], x)
		m.tube(range(7).map(func(i: int) -> Vector3: return _skin(u, lerpf(-0.96, 0.96, i / 6.0), -0.022)), [0.016, 0.016, 0.016, 0.016, 0.016, 0.016, 0.016], TIMBER, 4, 8)


## An oar, lying along x with its blade towards -x of `at`.
static func _oar(m: MeshKit, at: Transform3D) -> void:
	m.stuff = "wood"
	m.tube([at * Vector3(1.50, 0, 0), at * Vector3(0.7, 0, 0), at * Vector3(0.05, 0, 0)], [0.022, 0.026, 0.020], PALE, 6, 3)
	m.surf(8, 3, func(u: float, v: float) -> Vector3:
		var k: float = [0.02, 0.058, 0.066, 0.030][roundi(v * 3.0)]
		return at * Vector3(0.12 - 0.40 * v, sin(u * TAU) * 0.014, cos(u * TAU) * k),
		func(_u: float, v: float, _p: Vector3) -> Color: return GLAZE if v > 0.5 else SLIP, true)


static func _coil(m: MeshKit) -> void:
	m.stuff = "cloth"
	for i in 3:
		var r := 0.125 - 0.012 * i
		var ring := range(11).map(func(k: int) -> Vector3: return Vector3(0.80 + cos(k * TAU / 10.0) * r, 0.60 + i * 0.030, sin(k * TAU / 10.0) * r))
		m.tube(ring, ring.map(func(_p: Vector3) -> float: return 0.017), m.vary(HomeKit.ROPE, 0.04), 5, 10)
	m.tube([Vector3(0.92, 0.63, 0.0), Vector3(1.10, 0.92, 0.02), Vector3(1.30, 1.10, 0.03), Vector3(1.40, 1.12, 0.0)], [0.014, 0.014, 0.014, 0.014], HomeKit.ROPE, 5, 6)


static func _cradle(m: MeshKit) -> void:
	m.stuff = "wood"
	var wood := HomeKit.DARK_WOOD
	for side: float in [-1.0, 1.0]:
		m.box(Vector3(0.0, 0.055, side * 0.36), Vector3(1.86, 0.085, 0.105), m.vary(wood, 0.05), Vector3.ZERO, 0.006)
	for x: float in [-0.66, 0.62]:
		m.box(Vector3(x, 0.135, 0), Vector3(0.11, 0.085, 1.02), m.vary(wood.lightened(0.08), 0.05), Vector3.ZERO, 0.006)
		m.box(Vector3(x, 0.215, 0), Vector3(0.15, 0.075, 0.20), m.vary(wood, 0.05), Vector3.ZERO, 0.006)
		var u := inverse_lerp(LONG[0], LONG[1], x)
		for side: float in [-1.0, 1.0]:
			var to := _skin(u, side * 0.62, 0.035)
			HomeKit.plank(m, Vector3(x, 0.15, side * 0.47), to + Vector3(0, 0.06, side * 0.025), 0.10, 0.055, wood.lightened(0.05), Vector3(0, 0.4, side))
			m.ball(to + Vector3(0, 0.03, side * 0.012), Vector3(0.062, 0.055, 0.032), HomeKit.CORAL, 7, 5)


# --- The sail ---------------------------------------------------------------------------------------------------------


static func _mast(m: MeshKit) -> void:
	m.stuff = "wood"
	m.tube([MAST, Vector3(MAST.x, 1.4, 0), Vector3(MAST.x, HEAD, 0)], [0.045, 0.040, 0.027], TIMBER.lightened(0.06), 7, 3)
	m.ball(Vector3(MAST.x, HEAD + 0.03, 0), 0.046, HomeKit.BRASS, 8, 6)
	m.stuff = "cloth"
	HomeKit.binding(m, Vector3(MAST.x, 0.74, 0), 0.052, 0.09, 2)


## In the sail's own plane. On the water everything from here on swings about the mast.
static func _spars(m: MeshKit) -> void:
	m.stuff = "wood"
	var along := (PEAK - THROAT).normalized()
	m.stick(THROAT - along * 0.10 + Vector3(0, 0.035, 0.05), PEAK + along * 0.10 + Vector3(0, 0.035, 0.05), 0.026, TIMBER.lightened(0.06), 6)
	along = (CLEW - TACK).normalized()
	m.stick(TACK - along * 0.08 + Vector3(0, -0.035, 0.05), CLEW + along * 0.12 + Vector3(0, -0.035, 0.05), 0.026, TIMBER.lightened(0.06), 6)


static func _cloth(u: float, v: float, off := 0.0) -> Vector3:
	var p := THROAT.lerp(PEAK, u).lerp(TACK.lerp(CLEW, u), v)
	return p + Vector3(0, 0, 0.05 + off + 0.17 * sin(v * PI) * pow(sin(u * PI), 0.7))


## Bands of its colours, each from one row to the next with no blending between two.
static func _sail(m: MeshKit, colors: Array) -> void:
	m.stuff = "cloth"
	var across := 8
	for side: float in [1.0, -1.0]:
		var base := m.points.size()
		for row in BANDS * 2:
			var v := (row / 2 + row % 2) / float(BANDS)
			var c := Color(colors[(row / 2) % colors.size()])
			for i in across + 1:
				var u := i / float(across)
				var p := _cloth(u, v, 0.004 * side)
				var normal := (_cloth(minf(u + 0.02, 1.0), v) - _cloth(maxf(u - 0.02, 0.0), v)).cross(_cloth(u, minf(v + 0.02, 1.0)) - _cloth(u, maxf(v - 0.02, 0.0))).normalized()
				normal *= signf(normal.z) * side
				var seam := 0.07 * smoothstep(0.75, 1.0, absf(sin(u * PI * 3.0)))
				m._point(p, normal, c.darkened(seam + 0.05 * (1.0 - sin(v * PI))), 0.0)
		for row in BANDS * 2 - 1:
			for i in across:
				var a := base + row * (across + 1) + i
				var b := a + 1
				var c := a + across + 1
				var d := c + 1
				m.indices.append_array([a, b, c, b, d, c] if side > 0.0 else [a, c, b, b, c, d])
		m.by_hand(base, "cloth")


static func _ropes(m: MeshKit) -> void:
	m.stuff = "cloth"
	m.stick(Vector3(MAST.x, HEAD - 0.03, 0.02), THROAT.lerp(PEAK, 0.42) + Vector3(0, 0.05, 0.05), 0.010, HomeKit.ROPE, 4)
	m.tube([CLEW + Vector3(0.12, -0.05, 0.05), Vector3(-0.90, 1.10, 0.12), Vector3(-1.02, 0.92, 0.22)], [0.010, 0.010, 0.010], HomeKit.ROPE, 4, 4)
	m.stick(TACK + Vector3(0.03, -0.05, 0.05), Vector3(0.94, 0.96, 0.0), 0.010, HomeKit.ROPE, 4)
	var top := Vector3(MAST.x, HEAD - 0.02, 0)
	for side: float in [-1.0, 1.0]:  # A pennant that has seen a few summers.
		m.quad(top, top + Vector3(-0.24, -0.035, 0.05), top + Vector3(-0.24, -0.040, 0.05), top + Vector3(0, -0.085, 0), HomeKit.GOLD, top + Vector3(0, 0, side))


# --- The lantern ------------------------------------------------------------------------------------------------------


static func _crook(m: MeshKit) -> void:
	m.stuff = "brass"
	m.tube([Vector3(-1.26, 0.62, 0), Vector3(-1.23, 1.04, 0), Vector3(-1.13, 1.42, 0), Vector3(-1.15, 1.72, 0), Vector3(-1.24, 1.86, 0), Vector3(-1.33, 1.83, 0), LIGHT + Vector3(0, 0.17, 0)], [0.022, 0.021, 0.018, 0.017, 0.016, 0.015, 0.012], COPPER, 6, 14)
	for y: float in [0.70, 0.88]:
		m.tube([Vector3(-1.258, y - 0.022, 0), Vector3(-1.252, y + 0.022, 0)], [0.036, 0.036], HomeKit.BRASS, 7, 1)


## Paper on thin ribs, with the light in it.
## Its paper has the colours of the flowers in it, one panel after the other.
static func _lantern(m: MeshKit, tones := []) -> void:
	m.stuff = "smooth"
	m.glow = 0.95
	m.surf(12, 10, func(u: float, v: float) -> Vector3:
		var a := lerpf(0.30, PI - 0.30, v)
		var r := 0.150 * sin(a) * (1.0 if roundi(v * 10.0) % 2 == 0 else 0.955)
		return LIGHT + Vector3(cos(u * TAU) * r, cos(a) * 0.155, sin(u * TAU) * r),
		func(u: float, v: float, _p: Vector3) -> Color:
			var warm := Color("ffdc9a").lerp(Color("f5a55c"), smoothstep(0.35, 1.0, v))
			return warm if tones.is_empty() else warm.lerp(Color(tones[(floori(u * 6.0) % 6) % tones.size()]), 0.25 + 0.35 * absf(v - 0.5) * 2.0), true)
	m.glow = 0.0


static func _cap(m: MeshKit) -> void:
	m.stuff = "brass"
	for up: float in [1.0, -1.0]:
		m.tube([LIGHT + Vector3(0, up * 0.138, 0), LIGHT + Vector3(0, up * 0.170, 0)], [0.062, 0.050], COPPER, 9, 1)
	m.stuff = "cloth"
	m.stick(LIGHT - Vector3(0, 0.16, 0), LIGHT - Vector3(0, 0.27, 0), 0.016, HomeKit.CORAL, 5)


# --- One with a sail of its own, and on the water --------------------------------------------------------------------


static func own_look(thing: Dictionary) -> String:
	var colors := SailBoat.sail(thing)
	var light := SailBoat.light(thing) if SailBoat.built(thing) >= SailBoat.LANTERN else []
	return "" if colors == SailBoat.USUAL and light.is_empty() or SailBoat.built(thing) < SailBoat.SAIL else "%s|%s|%s" % [",".join(colors), str(thing.skin) if thing.get("skin") != null else "", ",".join(light)]


static func own_mesh(id: String, own: String) -> ArrayMesh:
	var n := id.get_slice("~", 1).to_int() if "~" in id else SailBoat.LANTERN
	var m := MeshKit.new(hash(SailBoat.ID))
	m.rng.seed = hash(SailBoat.ID) + 1
	_cradle(m)
	_whole_hull(m, n, own.get_slice("|", 2).split(",", false))
	for side: float in [-1.0, 1.0]:
		_oar(m, Transform3D(Basis(Vector3.UP, side * 0.03) * Basis(Vector3.BACK, 0.02), Vector3(-0.72, 0.735, side * 0.20)))
	if n >= SailBoat.SAIL:
		_spars(m)
		_sail(m, own.get_slice("|", 0).split(","))
		_ropes(m)
	m.stuff = ""
	var skin := own.get_slice("|", 1)
	return m.mesh() if skin == "" else ObjectModels._dyed(m.mesh(), SailBoat.ID, skin)


static func _whole_hull(m: MeshKit, n: int, light := []) -> void:
	_hull(m)
	_rails(m)
	_inside(m)
	_coil(m)
	if n >= SailBoat.SAIL:
		_mast(m)
	if n >= SailBoat.LANTERN:
		_crook(m)
		_lantern(m, light)
		_cap(m)


## One piece of it on the water: "hull" with whatever stands still on it, "sail" or "oar".
static func afloat(what: String, thing: Dictionary) -> ArrayMesh:
	var skin := str(thing.skin) if thing.get("skin") != null else ""
	var key := "%s:%d:%s:%s:%s" % [what, SailBoat.built(thing), ",".join(SailBoat.sail(thing)), skin, ",".join(SailBoat.light(thing))]
	if not _made.has(key):
		var m := MeshKit.new(hash(SailBoat.ID))
		match what:
			"hull": _whole_hull(m, SailBoat.built(thing), SailBoat.light(thing))
			"sail":
				_spars(m)
				_sail(m, SailBoat.sail(thing))
			"oar": _oar(m, Transform3D(Basis.IDENTITY, Vector3(-1.10, 0, 0)))  # It turns in its lock.
		_made[key] = m.mesh() if skin == "" else ObjectModels._dyed(m.mesh(), SailBoat.ID, skin)
	return _made[key]
