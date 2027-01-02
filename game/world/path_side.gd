class_name PathSide
extends RefCounted
## What lies and stands along the coast path (world/coast_path.gd): worn sand, grass, low flowers a kind to each stretch,
## posts with painted shells, the flat stone to look out from, the log, and the small garden behind it. Only somebody on the
## path comes near enough to see any of it, so it is made when they set out and goes again after.
##
## The numbers are metres along the path. Anything new along it must keep off what is here already.

const PART := 18.0  ## Metres in one mesh, so that what is behind or far ahead isn't drawn.
const SEAT := 38.5  ## A flat stone on the sea side, with all of the bay before it.
const LOG := 81.0
const GARDEN := 87.0  ## The middle of it, on the side of the hill.
const DEEP := 4.4  ## And how far it lies from the path.
const TOP := 111.0  ## The highest point, with a heap of shells that everybody adds one to.
const WIDE := {SEAT: 1.5, LOG: 0.6, GARDEN: 3.6, TOP: 1.3}  ## How much of the edge each needs kept free.

const SAND := Color("dcc49a")
const WORN := Color("b9946a")
const TURF := Color("a3a45c")
const GREY := Color("93958b")
const WOOD := Color("9a7a58")
const CORAL := Color("e0664a")
const CREAM := Color("fff1d6")
const MAUVE := Color("a78be0")

## What grows where: up to how far, and the kinds, each {plant, how coarse, size}.
const GROWS := [[30.0, ["pigface", "sea_daisy", "sea_spinach"]], [62.0, ["sea_daisy", "paper_daisy", "coast_rosemary"]], [100.0, ["boronia", "paper_daisy", "sea_daisy"]], [200.0, ["coast_rosemary", "paper_daisy", "white_boronia"]]]
const COARSE := 0.026

static var _models := {}


## All of it, a piece at a time. Each puts one thing under `root`, which lies as the island does.
static func pieces(look: Look, root: Node3D, parts: Dictionary) -> Array[Callable]:
	var out: Array[Callable] = []
	for i in ceili(CoastPath.long() / PART):
		out.append(_ground.bind(look, root, i * PART, minf((i + 1) * PART, CoastPath.long())))
		out.append(_plants.bind(look, root, i * PART, minf((i + 1) * PART, CoastPath.long())))
	out.append(_places.bind(look, root))
	out.append(func() -> void: parts.log = _log(look, root))
	return out


static func _is_free(s: float, side := 0.0) -> bool:
	for one: Dictionary in CoastWalk.data.animals:  # Nothing stands before an animal.
		if absf(s - one.at) < 1.7 and (side == 0.0 or signf(one.side) == signf(side)):
			return false
	for at: float in WIDE:
		if absf(s - at) < WIDE[at] and (at == LOG or signf(side) == (-1.0 if at == GARDEN else 1.0) or side == 0.0):
			return false
	return true


static func _add(look: Look, root: Node3D, m: MeshKit, name_: String, shadow := false) -> MeshInstance3D:
	if m.points.is_empty():
		return null
	var node := look.put(m, root, Vector3.ZERO, shadow)
	node.name = name_
	return node


# --- Underfoot -----------------------------------------------------------------------------------------------------------


static func _half(s: float) -> float:
	return CoastPath.HALF + 0.14 * sin(s * 1.4) + 0.09 * sin(s * 3.8)


static func _ground(look: Look, root: Node3D, from: float, to: float) -> void:
	var m := MeshKit.new(5)
	m.stuff = "sand"
	var rows := roundi((to - from) / CoastPath.GAP)
	m.surf(12, rows, func(u: float, v: float) -> Vector3:
		var s := lerpf(from, to, v)
		var w := _half(s)
		var x := (u * 2.0 - 1.0) * (w + 0.8)
		var at := CoastPath.at(s, x)
		if absf(x) > w:
			at.y = CoastPath.ground(at) - 0.22
		return at, func(u: float, _v: float, p: Vector3) -> Color:
			var x := absf(u * 2.0 - 1.0)
			return SAND.lerp(WORN, 0.30 + 0.22 * sin(p.x * 1.3 + p.z * 0.8)).lerp(TURF, smoothstep(0.40, 0.66, x)), false, false)
	_add(look, root, m, "path_%d" % int(from))


# --- Beside it -----------------------------------------------------------------------------------------------------------


static func _plants(look: Look, root: Node3D, from: float, to: float) -> void:
	var m := MeshKit.new(12 + int(from))
	m.keep_shape = true
	var rng := m.rng
	var s := maxf(from, 2.0)
	while s < minf(to, CoastPath.long() - 2.0):
		for side: float in [-1.0, 1.0]:
			if not _is_free(s, side):
				continue
			for k in 2:
				if rng.randf() < 0.2:
					continue
				var p := CoastPath.beside(s + rng.randf_range(-0.4, 0.4), side * (CoastPath.HALF + rng.randf_range(0.25, 2.2)))
				if p.y > 0.4:
					m.tuft(p - Vector3(0, 0.05, 0), 6, rng.randf_range(0.30, 0.75), Color("7f8a4a"), Color("d5cd80"), 0.05, 0.6)
			if rng.randf() < 0.16:
				var p := CoastPath.beside(s, side * (CoastPath.HALF + rng.randf_range(0.2, 0.7)))
				m.stuff = "rock"
				var big := rng.randf_range(0.10, 0.26)
				m.ball(p + Vector3(0, big * 0.2, 0), Vector3(big, big * 0.7, big * 1.1), m.vary(GREY, 0.06), 7, 5, 0.18)
				m.stuff = ""
		s += 1.05
	var t := from + 5.0
	while t < to:  # A post with a painted shell on it every so often, so that nobody loses the way.
		if _is_free(t, 1.0) and not CoastWalk.data.animals.any(func(one: Dictionary) -> bool: return absf(t + 2.5 - one.at) < 3.5) and t > 4.0 and t < CoastPath.long() - 6.0:
			_post(m, CoastPath.beside(t, CoastPath.HALF + 0.42))
		t += PART
	_add(look, root, m, "beside_%d" % int(from))
	var things := []
	s = maxf(from, 3.0)
	while s < minf(to, CoastPath.long() - 3.0):
		for side: float in [-1.0, 1.0]:
			if rng.randf() < 0.42 or not _is_free(s, side):
				continue
			var kinds: Array = GROWS[GROWS.find_custom(func(g: Array) -> bool: return s < g[0])][1]
			var id: String = kinds[0] if rng.randf() < 0.5 else kinds[rng.randi() % kinds.size()]
			var far := CoastPath.HALF + (rng.randf_range(0.45, 1.0) if id not in ["boronia", "white_boronia", "coast_rosemary"] else rng.randf_range(1.2, 2.6))
			var p := CoastPath.beside(s + rng.randf_range(-0.5, 0.5), side * far)
			if p.y > 0.4:
				_plant(things, id, p, rng.randf_range(0.85, 1.35), rng.randf() * TAU)
		s += 1.5
	_lay(look, root, things, "flowers_%d" % int(from))


static func _lay(look: Look, root: Node3D, things: Array, name_: String) -> void:
	if things.is_empty():
		return
	var node := MeshInstance3D.new()
	node.name = name_
	node.mesh = Nature._join(things, false)
	node.material_override = look.paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)


static func _plant(to: Array, id: String, at: Vector3, size: float, turn: float) -> void:
	for flowers: bool in [false, true]:
		var key := "%s %s" % [id, flowers]
		if not _models.has(key):
			var mesh: Mesh = PlantModels.gift(id) if flowers else PlantModels.body(id, 2)
			var parts := Better.parts_of(Nature.simpler(mesh, COARSE)).slice(0, 2)
			_models[key] = parts if flowers else PlantModels.without_soil(parts)
		to.append([_models[key], Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), at - Vector3(0, 0.03, 0)), Color.WHITE])


static func _post(m: MeshKit, foot: Vector3) -> void:
	m.stuff = "wood"
	m.stick(foot + Vector3(0, -0.4, 0), foot + Vector3(0, 0.92, 0), 0.07, WOOD, 7)
	m.stuff = "clay"
	m.ball(foot + Vector3(0, 0.99, 0), Vector3(0.12, 0.10, 0.12), CREAM, 9, 6)
	m.stuff = "cloth"
	m.box(foot + Vector3(0, 0.70, 0), Vector3(0.155, 0.10, 0.155), CORAL, Vector3.ZERO, 0.01)
	m.stuff = ""


# --- The places to stop ---------------------------------------------------------------------------------------------------


## On the stone, looking out to sea: where somebody sits, and the same for each who comes with them.
static func seat(i: int) -> Transform3D:
	var s: float = SEAT + [-0.48, 0.48, -1.35, 1.35][i % 4]
	var out := CoastPath.across(SEAT)
	var p: Vector3 = CoastPath.beside(SEAT, CoastPath.HALF + 1.05) + CoastPath.ahead(SEAT) * (s - SEAT)
	return Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), p + Vector3(0, 0.40, 0))


static func garden() -> Vector3:
	var p := CoastPath.at(GARDEN, -(CoastPath.HALF + DEEP - 1.0))
	p.y = CoastPath.ground(p)
	return p


## Where each of the flowers that grow only here stands.
static func fans() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var middle := garden()
	for i in 9:
		var a := i * TAU / 9.0 + 0.2
		if absf(wrapf(a - atan2(CoastPath.across(GARDEN).x, CoastPath.across(GARDEN).z), -PI, PI)) < 0.62:  # The way in.
			continue
		var p := middle + Vector3(sin(a), 0, cos(a)) * (1.75 + 0.18 * (i % 3))
		p.y = CoastPath.ground(p)
		out.append(p)
	return out


static func heap() -> Vector3:
	return CoastPath.beside(TOP, CoastPath.HALF + 0.9)


static func _places(look: Look, root: Node3D) -> void:
	var m := MeshKit.new(31)
	m.stuff = "rock"
	var stone := seat(0).origin.lerp(seat(1).origin, 0.5)
	m.xf = Transform3D(seat(0).basis, stone)
	m.ball(Vector3(0, -0.24, 0), Vector3(1.75, 0.27, 0.52), func(_u: float, v: float, _p: Vector3) -> Color:
		return GREY.lightened(0.16).lerp(Color("6f7566"), smoothstep(0.35, 0.6, v)), 18, 8, 0.07)
	m.ball(Vector3(-1.9, -0.32, 0.25), Vector3(0.35, 0.25, 0.3), GREY, 9, 6, 0.15)
	m.xf = Transform3D.IDENTITY
	var middle := garden()
	for i in 13:  # A ring of stones, open to the path.
		var a := i * TAU / 13.0
		if absf(wrapf(a - atan2(CoastPath.across(GARDEN).x, CoastPath.across(GARDEN).z), -PI, PI)) < 0.5:
			continue
		var p := middle + Vector3(sin(a), 0, cos(a)) * 2.55
		p.y = CoastPath.ground(p)
		m.ball(p + Vector3(0, 0.08, 0), Vector3(0.38, 0.24 + 0.08 * (i % 3), 0.30), m.vary(GREY, 0.05), 9, 6, 0.16)
	# A stone with a hollow in it, full of rain, where small birds come.
	m.ball(middle + Vector3(0, 0.16, 0), Vector3(0.50, 0.34, 0.46), func(_u: float, v: float, _p: Vector3) -> Color:
		return GREY.lightened(0.10).lerp(Color("6c7a52"), smoothstep(0.42, 0.62, v)), 14, 9, 0.06)
	m.stuff = "smooth"
	m.ball(middle + Vector3(0, 0.47, 0), Vector3(0.30, 0.035, 0.27), Color("7fc4c9"), 14, 5)
	m.stuff = ""
	var top := heap()
	m.stuff = "rock"
	for i in 9:
		var a := i * 2.4
		m.ball(top + Vector3(cos(a) * (0.42 - 0.035 * i), 0.10 + 0.075 * i, sin(a) * (0.42 - 0.035 * i)), Vector3(0.24, 0.13, 0.20), m.vary(GREY, 0.06), 9, 6, 0.14)
	m.stuff = "clay"
	for i in 12:
		var a := i * 2.4 + 0.7
		m.ball(top + Vector3(cos(a) * (0.55 - 0.035 * i), 0.13 + 0.06 * i, sin(a) * (0.55 - 0.035 * i)), Vector3(0.075, 0.055, 0.075), [CREAM, Color("f0a98c"), Color("a9d3cc"), Color("f0c65a")][i % 4], 8, 5)
	m.stuff = ""
	_add(look, root, m, "places", true)
	var things := []
	for i in fans().size():
		_plant(things, "fan_flower", fans()[i], 1.15, i * 1.9)
	_lay(look, root, things, "garden")


## The log, as a node of its own, lying across the path. Its own space has it along x.
static func _log(look: Look, root: Node3D) -> Node3D:
	var node := Node3D.new()
	node.name = "log"
	root.add_child(node)
	var m := MeshKit.new(9)
	m.stuff = "wood"
	var bark := Color("8c7a64")
	m.tube([Vector3(-2.35, 0.02, 0), Vector3(-0.8, 0.03, 0.05), Vector3(0.9, 0, -0.04), Vector3(2.25, 0.02, 0.02)], [0.44, 0.42, 0.38, 0.35], func(u: float, v: float, _p: Vector3) -> Color:
		return bark.lerp(Color("5f5142"), 0.5 + 0.5 * sin(u * 44.0 + 3.0 * sin(v * 9.0))).lerp(Color("b6ad96"), 0.25), 13, 14)
	for e: Array in [[-2.37, 0.43], [2.27, 0.34]]:
		m.tube([Vector3(e[0], 0.02, 0), Vector3(e[0] + signf(e[0]) * 0.02, 0.02, 0)], [e[1], e[1] * 0.96], Color("d9bd8d"), 13, 1)
		m.ball(Vector3(e[0] + signf(e[0]) * 0.02, 0.02, 0), Vector3(0.015, e[1] * 0.96, e[1] * 0.96), Color("d9bd8d"), 8, 10)
	m.stick(Vector3(0.9, 0.2, 0.1), Vector3(1.25, 0.72, 0.30), 0.075, bark, 7)
	m.stick(Vector3(-1.1, 0.25, -0.1), Vector3(-1.35, 0.60, -0.28), 0.06, bark, 7)
	m.stuff = ""
	look.put(m, node)
	lay_log(node, 0.0)
	return node


## Across the path at 0, and rolled off to the side of the sea at 1.
static func lay_log(node: Node3D, gone: float) -> void:
	var ahead := CoastPath.ahead(LOG)
	var out := CoastPath.across(LOG)
	var turn := atan2(ahead.x, ahead.z)
	var k := smoothstep(0.0, 1.0, gone)
	var p := CoastPath.at(LOG) + out * (3.3 * k) + ahead * (0.5 * k)
	p.y = maxf(CoastPath.ground(p), lerpf(CoastPath.at(LOG).y, CoastPath.ground(p), k)) + 0.36
	# It turns until it lies along the path, and rolls as it goes.
	node.transform = Transform3D(Basis(Vector3.UP, turn + PI * 0.5 * k) * Basis(Vector3.RIGHT, -4.0 * k), p)


## The signpost at the beginning, in the space of a beach.
static func sign_post(m: MeshKit, foot: Vector3, faces: float) -> void:
	var was := m.xf
	m.xf = was * Transform3D(Basis(Vector3.UP, faces), foot)
	m.stuff = "wood"
	m.stick(Vector3(0, -0.3, 0), Vector3(0, 1.62, 0), 0.075, WOOD, 8)
	m.box(Vector3(0.20, 1.28, 0.07), Vector3(0.95, 0.27, 0.07), Color("c69a68"), Vector3(0, 0, 0.03), 0.012)
	m.box(Vector3(0.74, 1.30, 0.07), Vector3(0.20, 0.20, 0.068), Color("c69a68"), Vector3(0, 0, PI * 0.25), 0.01)
	m.stuff = "clay"
	m.ball(Vector3(0, 1.69, 0), Vector3(0.13, 0.11, 0.13), CREAM, 10, 7)
	m.stuff = "cloth"
	m.box(Vector3(0, 0.86, 0), Vector3(0.17, 0.12, 0.17), CORAL, Vector3.ZERO, 0.01)
	# Two pairs of footprints and a wave, painted on.
	m.stuff = ""
	for i in 3:
		m.ball(Vector3(-0.14 + 0.19 * i, 1.28 + 0.045 * (1 if i % 2 else -1), 0.115), Vector3(0.05, 0.030, 0.008), CREAM, 7, 5)
	m.xf = was
