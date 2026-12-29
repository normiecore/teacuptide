extends RefCounted
## What the sea brought, rubbed clean and mended (core/sea_finds.gd). `look` on the thing says what each part of it is made
## of: {part: material}, "polish" when it was rubbed with beeswax, and what is done with it at home (SHOWS). See
## FurnitureModels for what these constants mean. The second half of them are drawn in finds_more.gd.

const More := preload("res://look/models/home/finds_more.gd")

const HEIGHT := {"washed_bottle": 0.34, "washed_jar": 0.26, "washed_tin": 0.24, "diver_helmet": 0.52, "copper_kettle": 0.36, "ship_lamp": 0.50, "clockwork_crab": 0.24,
	"diver_boots": 0.34, "sea_globe": 0.32, "musical_box": 0.24, "weather_glass": 0.36, "concertina": 0.28, "ship_compass": 0.22, "washed_radio": 0.51,
	"ship_anchor": 1.15, "figurehead": 1.25}  ## The last two are hauled home in both arms and stand by themselves.
const MATTER := {"washed_bottle": "stone", "washed_jar": "stone", "washed_tin": "stone", "diver_helmet": "stone", "copper_kettle": "stone", "ship_lamp": "stone", "clockwork_crab": "stone",
	"diver_boots": "stone", "sea_globe": "stone", "musical_box": "stone", "weather_glass": "stone", "concertina": "stone", "ship_compass": "stone", "washed_radio": "stone",
	"ship_anchor": "stone", "figurehead": "wood"}
const USUAL := {"washed_bottle": {"stopper": "wax"}, "washed_jar": {"cover": "reeds"}, "washed_tin": {"handle": "copper"}, "diver_helmet": {"window": "glass", "handle": "reeds"},
	"copper_kettle": {"handle": "reeds", "top": "copper"}, "ship_lamp": {"pane": "glass", "wick": "wax"}, "clockwork_crab": {"key": "copper", "leg": "copper"},
	"diver_boots": {"laces": "reeds", "toes": "copper"}, "sea_globe": {"dome": "glass", "foot": "clay"}, "musical_box": {"comb": "copper", "crank": "copper"}, "weather_glass": {"works": "copper", "hand": "copper"}, "concertina": {"bellows": "bark", "straps": "reeds"}, "ship_compass": {"needle": "copper", "pane": "glass"}, "washed_radio": {"aerial": "copper", "cover": "shells"},
	"ship_anchor": {"ring": "copper", "stock": "planks"}, "figurehead": {"hand": "planks", "paint": "wax"},
	"washed_bell": {"bracket": "copper", "pull": "rope"}, "washed_trumpet": {"split": "copper"}, "washed_board": {"post": "driftwood", "tie": "rope"}, "washed_lamp": {"pane": "glass", "handle": "copper"}}  ## The last four go back to somebody and never stand at home.
const SHOWS := ["polish", "lit", "water", "flower", "candle"]  ## What else in `look` changes the drawing, by being there. `water` stands the helmet's window open, `flower` and `candle` lay the top beside it.
const LAMPS := {"ship_lamp": [Vector3(0, 0.22, 0), 0.8]}
const STARTS_OFF := {"ship_lamp": true}
const FLOWER_AT := {"washed_bottle": Vector3(0, 0.285, 0)}  ## Where its stem goes in.
const CANDLE_AT := {"washed_jar": Vector3(0, 0.150, 0)}  ## What it stands on, a little way down inside.
const FROG_AT := {"diver_helmet": Vector3(0, 0.186, 0.075)}  ## On the water, in the open window.
const STEAM_AT := {"copper_kettle": Vector3(0.232, 0.205, 0)}  ## The end of the spout.
const THINGS_AT := {"washed_tin": Vector3(0, 0.150, 0)}  ## The top of the tin, under its handle.

const COPPER := Color("c9743c")
const BRASS := Color("e2b04a")
const DARK := Color("2b2a33")
const GREEN := Color("3c9168")
const TIN := Color("3f8790")
const CORAL := Color("cf5540")


static func own_look(thing: Dictionary) -> String:
	var look: Dictionary = thing.look if thing.get("look") is Dictionary else {}
	var out := {}
	for part: String in USUAL[thing.id]:
		out[part] = look.get(part, USUAL[thing.id][part])
	for also: String in SHOWS:
		if look.get(also):
			out[also] = "wax" if also == "polish" else true  # As finds_more.gd reads it.
	if thing.get("on", false) and STARTS_OFF.has(thing.id):
		out.lit = true
	if thing.get("on", false) and thing.id == "washed_jar":
		out.candle = true
	if Holds.count(thing) > 0:
		out.flower = true
	return JSON.stringify(out)


## The find with its parts, or without those that `own` has as "".
static func own_mesh(id: String, own: String) -> ArrayMesh:
	var made: Variant = JSON.parse_string(own)
	var of: Dictionary = USUAL[id].duplicate()
	if made is Dictionary:
		of.merge(made, true)
	var m := MeshKit.new(5)
	draw(m, id, of)
	return m.mesh()


## Draws a find into `m`. `of` is {part: material}, with "" for a part that is still missing, and whatever of SHOWS is so.
static func draw(m: MeshKit, id: String, of: Dictionary) -> void:
	m.keep_shape = true
	m.part(1, "set")
	match id:
		"washed_bottle": _bottle(m, of)
		"washed_jar": _jar(m, of)
		"washed_tin": _tin(m, of)
		"diver_helmet": _helmet(m, of)
		"copper_kettle": _kettle(m, of)
		"ship_lamp": _lamp(m, of)
		"clockwork_crab": _crab(m, of)
		_: More.draw(m, id, of)


static func _washed_bottle(m: MeshKit) -> void: draw(m, "washed_bottle", USUAL.washed_bottle)
static func _washed_jar(m: MeshKit) -> void: draw(m, "washed_jar", USUAL.washed_jar)
static func _washed_tin(m: MeshKit) -> void: draw(m, "washed_tin", USUAL.washed_tin)
static func _diver_helmet(m: MeshKit) -> void: draw(m, "diver_helmet", USUAL.diver_helmet)
static func _copper_kettle(m: MeshKit) -> void: draw(m, "copper_kettle", USUAL.copper_kettle)
static func _ship_lamp(m: MeshKit) -> void: draw(m, "ship_lamp", USUAL.ship_lamp)
static func _clockwork_crab(m: MeshKit) -> void: draw(m, "clockwork_crab", USUAL.clockwork_crab)
static func _diver_boots(m: MeshKit) -> void: draw(m, "diver_boots", USUAL.diver_boots)
static func _sea_globe(m: MeshKit) -> void: draw(m, "sea_globe", USUAL.sea_globe)
static func _musical_box(m: MeshKit) -> void: draw(m, "musical_box", USUAL.musical_box)
static func _weather_glass(m: MeshKit) -> void: draw(m, "weather_glass", USUAL.weather_glass)
static func _concertina(m: MeshKit) -> void: draw(m, "concertina", USUAL.concertina)
static func _ship_compass(m: MeshKit) -> void: draw(m, "ship_compass", USUAL.ship_compass)
static func _washed_radio(m: MeshKit) -> void: draw(m, "washed_radio", USUAL.washed_radio)
static func _ship_anchor(m: MeshKit) -> void: draw(m, "ship_anchor", USUAL.ship_anchor)
static func _figurehead(m: MeshKit) -> void: draw(m, "figurehead", USUAL.figurehead)


# --- Green bottle -----------------------------------------------------------------------------------------------------


static func _bottle(m: MeshKit, of: Dictionary) -> void:
	m.stuff = "eye"
	_turn(m, Vector3.ZERO, [[0.012, 0.0], [0.002, 0.045], [0.0, 0.066], [0.010, 0.077], [0.040, 0.080], [0.100, 0.080], [0.135, 0.077], [0.165, 0.063], [0.188, 0.042], [0.206, 0.030], [0.235, 0.026], [0.262, 0.026]],
			func(u: float, _v: float, p: Vector3) -> Color:  # Lighter where the light would come out again.
				return GREEN.darkened(0.30 * smoothstep(0.05, 0.0, p.y)).lerp(Color("8fd6a0"), 0.55 * smoothstep(0.03, 0.09, p.y) * smoothstep(0.15, 0.09, p.y) * smoothstep(-0.2, 0.9, sin(u * TAU + 0.6))).lerp(Color("1f5f4c"), 0.5 * smoothstep(0.17, 0.21, p.y)), 24)
	_turn(m, Vector3.ZERO, [[0.256, 0.026], [0.258, 0.035], [0.268, 0.037], [0.280, 0.036], [0.286, 0.031], [0.284, 0.024], [0.270, 0.021], [0.240, 0.019]], Color("4aa57a"), 18)
	_disc(m, Vector3(0, 0.242, 0), Vector3.UP, 0.020, Color("12302a"), 0.0, 12, 1)
	# A seal pressed into the glass, with a star on it.
	var out := Vector3(0, 0, 1)
	_ring(m, Vector3(0, 0.088, 0.079), out, 0.030, 0.0045, Color("57b386"), 20, 5)
	_disc(m, Vector3(0, 0.088, 0.0775), out, 0.029, Color("2f7d5c"), 0.003, 16, 2)
	_star(m, Vector3(0, 0.088, 0.0815), 0.020, Color("8fd6a0"))
	if of.stopper == "":
		return
	var was := m.xf
	if of.get("flower"):
		m.xf = was * Transform3D(Basis(Vector3(0, 0, 1), -1.72).rotated(Vector3.UP, -0.5), Vector3(0.118, 0.026, 0.070))
	else:
		m.xf = was * Transform3D(Basis(), Vector3(0, 0.284, 0))
	match of.stopper:
		"wax":
			m.stuff = "smooth"
			_turn(m, Vector3.ZERO, [[-0.022, 0.0], [-0.022, 0.016], [0.0, 0.019], [0.002, 0.030], [0.016, 0.031], [0.034, 0.026], [0.048, 0.015], [0.054, 0.0]], _of("wax"), 16)
			if not of.get("flower"):
				for i in 4:  # It ran down a little before it set.
					var a := i * 1.7 + 0.5
					var o := Vector3(cos(a), 0, sin(a))
					m.tube([o * 0.031 + Vector3(0, 0.008, 0), o * 0.040 + Vector3(0, -0.006, 0), o * 0.0400 + Vector3(0, -0.018 - 0.009 * (i % 3), 0)], [0.006, 0.006, 0.0075], _of("wax"), 6, 5)
		"clay":
			m.stuff = "thrown"
			_turn(m, Vector3.ZERO, [[-0.022, 0.0], [-0.022, 0.015], [0.0, 0.019], [0.003, 0.033], [0.012, 0.034], [0.018, 0.016], [0.026, 0.014], [0.034, 0.024], [0.046, 0.026], [0.056, 0.017], [0.060, 0.0]], _of("clay"), 18)
		"fibre":
			_wad(m, Vector3(0, 0.012, 0), 0.027, 0.045)


# --- Sea jar ----------------------------------------------------------------------------------------------------------


static func _jar(m: MeshKit, of: Dictionary) -> void:
	var glass := Color("8fcfd6")
	m.stuff = "eye"
	m.glow = 0.55 if of.get("candle") else 0.0
	_turn(m, Vector3.ZERO, [[0.010, 0.0], [0.0, 0.055], [0.002, 0.078], [0.016, 0.096], [0.050, 0.107], [0.100, 0.108], [0.140, 0.100], [0.166, 0.082], [0.176, 0.071], [0.182, 0.069]],
			func(u: float, _v: float, p: Vector3) -> Color:
				return glass.darkened(0.25 * smoothstep(0.04, 0.0, p.y)).lerp(Color("4d9fb0"), 0.6 * smoothstep(0.085, 0.045, p.y + 0.004 * sin(u * TAU * 2.0))).lerp(Color("d8f2ee"), 0.45 * smoothstep(0.12, 0.165, p.y)), 28)
	m.glow = 0.0
	_ring(m, Vector3(0, 0.184, 0), Vector3.UP, 0.070, 0.0065, Color("b9e4e4"), 26, 6)
	_turn(m, Vector3.ZERO, [[0.182, 0.069], [0.205, 0.069], [0.212, 0.072], [0.218, 0.071], [0.219, 0.066], [0.212, 0.061], [0.180, 0.060], [0.148, 0.074], [0.146, 0.0]],
			func(_u: float, v: float, _p: Vector3) -> Color: return Color("b9e4e4").lerp(Color("2f7484"), smoothstep(0.62, 0.90, v)), 24)
	# A wave runs round it, in the glass.
	var wave := []
	for i in 25:
		var a := i * TAU / 24.0
		wave.append(Vector3(cos(a) * 0.1075, 0.112 + 0.008 * sin(a * 6.0), sin(a) * 0.1075))
	m.tube(wave, _same(0.0042, 25), Color("d8f2ee"), 5, 48)
	if of.cover == "":
		return
	var was := m.xf
	if of.get("candle"):  # It leans against the jar.
		m.xf = was * Transform3D(Basis(Vector3(0, 0, 1), -1.22).rotated(Vector3.UP, -0.55), Vector3(0.128, 0.074, 0.085)) * Transform3D(Basis(), Vector3(0, -0.226, 0))
	match of.cover:
		"wax":
			m.stuff = "smooth"
			m.surf(28, 7, func(u: float, v: float) -> Vector3:
				var row := roundi(v * 7)
				var r: float = [0.0, 0.040, 0.066, 0.079, 0.0835, 0.082, 0.0775, 0.072][row]
				var y: float = [0.240, 0.238, 0.233, 0.225, 0.213, 0.201 - 0.010 * maxf(0.0, sin(u * TAU * 5.0)), 0.198 - 0.014 * maxf(0.0, sin(u * TAU * 5.0)), 0.204][row]
				return Vector3(cos(u * TAU) * r, y, sin(u * TAU) * r), _of("wax"), true)
			_star(m, Vector3(0, 0.2405, 0), 0.026, Color("c98f2c"), true)
		"reeds":
			m.stuff = "wicker"
			_turn(m, Vector3.ZERO, [[0.236, 0.0], [0.235, 0.040], [0.230, 0.076], [0.220, 0.086], [0.206, 0.086], [0.203, 0.078]], _of("reeds"), 24)
			m.stuff = "straw"
			_ring(m, Vector3(0, 0.222, 0), Vector3.UP, 0.085, 0.0075, Color("c8923a"), 26, 6)
			_ring(m, Vector3(0, 0.237, 0), Vector3.UP, 0.034, 0.005, Color("c8923a"), 16, 5)
			m.tube([Vector3(-0.024, 0.232, 0), Vector3(-0.015, 0.254, 0), Vector3(0.015, 0.254, 0), Vector3(0.024, 0.232, 0)], _same(0.006, 4), Color("c8923a"), 6, 9)
		"fibre":
			m.stuff = "cloth"
			var cloth := Color("c9cf8e")
			m.surf(42, 7, func(u: float, v: float) -> Vector3:
				var row := roundi(v * 7)
				var frill := sin(u * TAU * 10.5) * 0.5 + 0.5
				var r: float = [0.0, 0.040, 0.066, 0.076, 0.0755, 0.074, 0.088 + 0.006 * frill, 0.098 + 0.014 * frill][row]
				var y: float = [0.232, 0.231, 0.228, 0.219, 0.205, 0.194, 0.184, 0.166 + 0.010 * sin(u * TAU * 4.0)][row]
				return Vector3(cos(u * TAU) * r, y, sin(u * TAU) * r), func(u: float, v: float, _p: Vector3) -> Color:
					return cloth.lerp(Color("7f9a5a"), 0.75 if v > 0.92 or roundi(v * 7) == 2 else 0.0).darkened(0.12 * (0.5 - 0.5 * sin(u * TAU * 10.5)) * smoothstep(0.6, 1.0, v)), true)
			m.stuff = "rope"
			_ring(m, Vector3(0, 0.196, 0), Vector3.UP, 0.077, 0.0055, Color("9c7a3e"), 24, 5)
			for s: float in [-1.0, 1.0]:  # Its bow.
				m.tube([Vector3(0, 0.196, 0.080), Vector3(s * 0.020, 0.210, 0.092), Vector3(s * 0.034, 0.196, 0.096), Vector3(s * 0.018, 0.187, 0.092), Vector3(0, 0.196, 0.082)], _same(0.0042, 5), Color("9c7a3e"), 5, 10)
	m.xf = was


# --- Old tin ----------------------------------------------------------------------------------------------------------


static func _tin(m: MeshKit, of: Dictionary) -> void:
	var shiny: bool = of.has("polish")
	var paint := TIN if not shiny else Color("2f97a4")
	var edge := Color("d5b36a") if not shiny else Color("f7cf62")
	var half := Vector2(0.145, 0.090)
	m.stuff = "eye" if shiny else "smooth"
	_block(m, [[0.004, 0.94], [0.0, 0.985], [0.010, 1.0], [0.135, 1.0], [0.139, 0.98]], half, func(u: float, _v: float, p: Vector3) -> Color:
		var rust := 0.0 if shiny else smoothstep(0.030, 0.006, p.y + 0.010 * sin(u * 41.0) + 0.006 * sin(u * 97.0))
		return paint.darkened(0.18 * smoothstep(0.05, 0.0, p.y)).lerp(Color("8a4a2c"), 0.85 * rust))
	m.stuff = "brass"
	_block(m, [[0.012, 1.01], [0.016, 1.03], [0.021, 1.01]], half, edge)
	# The lid, with an edge that comes down over the rest.
	m.stuff = "eye" if shiny else "smooth"
	_block(m, [[0.126, 1.015], [0.124, 1.045], [0.146, 1.05], [0.154, 1.02], [0.158, 0.93], [0.158, 0.0]], half, func(_u: float, v: float, _p: Vector3) -> Color:
		return paint.lightened(0.10) if v > 0.7 else (paint.darkened(0.12) if v > 0.3 else edge))
	# A ship, with most of its sails.
	var z := half.y + 0.0006
	m.stuff = "smooth"
	_flat(m, _round_about(Vector3(0, 0.074, z), Vector2(0.098, 0.043)), Color("f0dfb8"), 0.0008)
	_ring(m, Vector3(0, 0.074, z), Vector3.BACK, 1.0, 0.03, edge, 30, 4, Vector3(0.098, 0.043, 0.075))
	z += 0.0022
	_flat(m, [Vector3(-0.052, 0.062, z), Vector3(0.056, 0.066, z), Vector3(0.042, 0.046, z), Vector3(-0.038, 0.046, z)], CORAL.darkened(0.12), 0.001)
	for x: float in [-0.022, 0.020]:
		_flat(m, [Vector3(x - 0.0016, 0.060, z), Vector3(x - 0.0016, 0.111, z), Vector3(x + 0.0016, 0.111, z), Vector3(x + 0.0016, 0.060, z)], Color("6d4a34"), 0.0006)
	_flat(m, [Vector3(-0.044, 0.069, z), Vector3(-0.038, 0.088, z), Vector3(-0.010, 0.088, z), Vector3(-0.004, 0.069, z)], Color("fffaf0"), 0.0022)
	_flat(m, [Vector3(-0.036, 0.091, z), Vector3(-0.032, 0.105, z), Vector3(-0.014, 0.105, z), Vector3(-0.009, 0.091, z)], Color("fffaf0"), 0.0022)
	_flat(m, [Vector3(0.001, 0.069, z), Vector3(0.006, 0.088, z), Vector3(0.033, 0.088, z), Vector3(0.040, 0.069, z)], Color("fffaf0"), 0.0022)
	_flat(m, [Vector3(0.020, 0.111, z), Vector3(0.020, 0.103, z), Vector3(0.036, 0.107, z)], CORAL, 0.001)
	var sea := []
	for i in 13:
		sea.append(Vector3(lerpf(-0.074, 0.074, i / 12.0), 0.0445 + 0.0024 * sin(i * 1.55), z + 0.001))
	m.tube(sea, _same(0.0028, 13), Color("3a79a8"), 4, 24)
	# What a handle goes through.
	m.stuff = "brass"
	for x: float in [-0.066, 0.066]:
		_ring(m, Vector3(x, 0.166, 0), Vector3(0, 0, 1), 0.011, 0.0040, edge, 14, 5)
	if of.handle != "":
		_carry(m, [Vector3(-0.066, 0.170, 0), Vector3(-0.060, 0.205, 0), Vector3(0, 0.226, 0), Vector3(0.060, 0.205, 0), Vector3(0.066, 0.170, 0)], of.handle, 0.0085, shiny)


# --- Diver's helmet ---------------------------------------------------------------------------------------------------


static func _helmet(m: MeshKit, of: Dictionary) -> void:
	var shiny: bool = of.has("polish")
	var copper := Color("e07c36") if shiny else COPPER
	var brass := Color("f7c74a") if shiny else BRASS
	var middle := Vector3(0, 0.265, 0)
	m.stuff = "eye" if shiny else "smooth"
	# The dome, with a round opening at the front.
	m.surf(30, 15, func(u: float, v: float) -> Vector3:
		var a := lerpf(0.40, PI - 0.52, v)
		var d := Vector3(sin(a) * cos(u * TAU), sin(a) * sin(u * TAU), cos(a)) if v < 0.999 else Vector3(0, 0, -1)
		var p := middle + d * Vector3(0.200, 0.205, 0.200)
		p.y = maxf(p.y, 0.085)
		return p, func(_u: float, _v: float, p: Vector3) -> Color:
			var c := copper.lerp(Color("8a4526"), (0.12 if shiny else 0.35) * smoothstep(0.22, 0.08, p.y)).lerp(Color("ffb878") if shiny else Color("eaa56b"), 0.30 * smoothstep(0.36, 0.47, p.y))
			return c if shiny else _sea_green(c, p), true)
	m.stuff = "cloth"
	m.surf(18, 6, func(u: float, v: float) -> Vector3:  # Its inside.
		var a := lerpf(0.42, PI, v)
		var p := middle + Vector3(sin(a) * cos(u * TAU), sin(a) * sin(u * TAU), cos(a)) * Vector3(0.190, 0.190, 0.186)
		p.y = maxf(p.y, 0.094)
		return p, DARK, true)
	m.stuff = "brass"
	_ring(m, Vector3(0, 0.095, 0), Vector3.UP, 0.158, 0.020, brass, 24, 5)
	_ring(m, Vector3(0, 0.068, 0), Vector3.UP, 0.170, 0.014, brass.darkened(0.12), 24, 5)
	m.stuff = "eye" if shiny else "smooth"
	m.surf(30, 5, func(u: float, v: float) -> Vector3:
		var r := lerpf(0.160, 0.262, pow(v, 0.75))
		return Vector3(cos(u * TAU) * r * 1.06, lerpf(0.074, 0.0, pow(v, 1.7)), sin(u * TAU) * r * 0.92), func(_u: float, _v: float, p: Vector3) -> Color:
			return copper.darkened(0.06) if shiny else _sea_green(copper.darkened(0.06), p), true)
	m.stuff = "brass"
	_ring(m, Vector3(0, 0.006, 0), Vector3.UP, 0.262, 0.013, brass, 30, 5, Vector3(1.06, 1, 0.92))
	for i in 10:
		var a := i * TAU / 10 + 0.31
		m.ball(Vector3(cos(a) * 0.222, 0.040, sin(a) * 0.196), 0.0145, brass, 6, 4)
	# The front window, and one at each side.
	var f := Vector3(0, 0.265, 0.183)
	_ring(m, f, Vector3.BACK, 0.083, 0.019, brass, 24, 6)
	for i in 8:
		var a := i * TAU / 8 + 0.2
		m.ball(f + Vector3(cos(a) * 0.083, sin(a) * 0.083, 0.018), 0.0085, brass.lightened(0.15), 6, 4)
	for s: float in [-1.0, 1.0]:
		var way := Vector3(s, 0.10, 0.28).normalized()
		var c := middle + way * 0.192
		m.stuff = "brass"
		_ring(m, c, way, 0.056, 0.014, brass, 18, 5)
		m.stuff = "eye"
		_disc(m, c + way * 0.002, way, 0.054, Color("5d8f98"), 0.010, 18, 3)
	m.stuff = "brass"
	m.tube([Vector3(0, 0.462, -0.015), Vector3(0, 0.496, -0.015)], [0.034, 0.028], brass, 12, 1)
	m.ball(Vector3(0, 0.502, -0.015), Vector3(0.028, 0.012, 0.028), brass, 12, 5)
	for s: float in [-1.0, 1.0]:  # Where something to carry it by goes on.
		_ring(m, Vector3(s * 0.156, 0.402, 0), Vector3(s * 0.5, 0.0, 0.85).normalized(), 0.017, 0.0055, brass, 14, 5)
	if of.get("water"):
		m.stuff = "eye"
		_disc(m, Vector3(0, 0.184, 0.0), Vector3.UP, 0.163, Color("4aa7b4"), 0.002, 26, 4)
		_ring(m, FROG_AT.diver_helmet - Vector3(0.0, 0.0005, 0), Vector3.UP, 0.055, 0.0022, Color("a5dbdd"), 20, 4)
	if of.window != "":
		var was := m.xf
		if of.get("water"):  # The window stands open on its hinge.
			m.xf = was * Transform3D(Basis(Vector3.UP, -1.95), Vector3(0.099, 0.265, 0.203))
			m.stuff = "brass"
			_ring(m, Vector3(-0.080, 0, 0), Vector3.BACK, 0.074, 0.012, brass, 24, 6)
			m.xf = m.xf * Transform3D(Basis(), Vector3(-0.080, 0, 0) - f + Vector3(0, 0, 0.002))
		_window(m, f - Vector3(0, 0, 0.002), of.window, 0.080 if not of.get("water") else 0.073)
		m.xf = was
	if of.handle != "":
		_carry(m, [Vector3(-0.160, 0.410, 0), Vector3(-0.128, 0.505, 0), Vector3(0, 0.560, 0), Vector3(0.128, 0.505, 0), Vector3(0.160, 0.410, 0)], of.handle, 0.0125, shiny)


## A round pane of something that lets the light through, looking along +z.
static func _window(m: MeshKit, at: Vector3, of: String, r: float) -> void:
	match of:
		"glass":
			m.stuff = "eye"
			m.surf(26, 5, func(u: float, v: float) -> Vector3: return at + Vector3(cos(u * TAU) * r * v, sin(u * TAU) * r * v, 0.020 * (1.0 - v * v)),
					func(_u: float, _v: float, p: Vector3) -> Color: return Color("5fb7bd").lerp(Color("c8f0ea"), 0.75 * smoothstep(0.010, 0.0, absf((p.x - at.x) * 0.7 + (p.y - at.y) * 0.7 - r * 0.35) - 0.006)), true)
		"wax":
			m.stuff = "smooth"
			_disc(m, at, Vector3.BACK, r, _of("wax"), 0.012, 26, 5)
			m.stuff = "straw"  # Comb, as the bees left it.
			for i in 7:
				var o := Vector3.ZERO if i == 0 else Vector3(cos(i * TAU / 6), sin(i * TAU / 6), 0) * r * 0.52
				_ring(m, at + o + Vector3(0, 0, 0.0125 * (1.0 - pow(o.length() / r, 2.0))), Vector3.BACK, r * 0.27, r * 0.035, Color("bf7f24"), 6, 4)
		"shells":
			m.stuff = "smooth"
			_disc(m, at - Vector3(0, 0, 0.004), Vector3.BACK, r, Color("e9b8ac"), 0.004, 22, 2)
			_scallop(m, at + Vector3(0, -r * 0.62, 0.002), Vector3.UP, Vector3.BACK, r * 1.46)


# --- Copper kettle ----------------------------------------------------------------------------------------------------


static func _kettle(m: MeshKit, of: Dictionary) -> void:
	var shiny: bool = of.has("polish")
	var copper := Color("ea8440") if shiny else COPPER
	var brass := Color("f7c74a") if shiny else BRASS
	var skin := func(_u: float, _v: float, p: Vector3) -> Color:
		var c := copper.darkened(0.22 * smoothstep(0.05, 0.0, p.y)).lerp(Color("ffbe88") if shiny else Color("e59a62"), 0.4 * smoothstep(0.13, 0.17, p.y))
		return c if shiny else _sea_green(c, p)
	m.stuff = "eye" if shiny else "smooth"
	var knee := Vector3(-0.055, 0.085, 0.118)
	var shape := [[0.008, 0.0], [0.004, 0.090], [0.0, 0.100], [0.008, 0.112], [0.030, 0.128], [0.065, 0.137], [0.100, 0.133], [0.130, 0.116], [0.155, 0.090], [0.170, 0.069], [0.174, 0.060], [0.182, 0.058], [0.184, 0.053], [0.176, 0.050], [0.150, 0.066], [0.130, 0.0]]
	m.surf(32, shape.size() - 1, func(u: float, v: float) -> Vector3:
		var row: Array = shape[roundi(v * (shape.size() - 1))]
		var p := Vector3(cos(u * TAU) * row[1], row[0], sin(u * TAU) * row[1])
		var off := p.distance_to(knee)  # The dent.
		return p - Vector3(p.x, 0, p.z).normalized() * 0.016 * smoothstep(0.050, 0.0, off), func(u: float, v: float, p: Vector3) -> Color:
			return DARK.lerp(copper, 0.25) if v > 0.86 else skin.call(u, v, p), true)
	m.tube([Vector3(0.105, 0.060, 0), Vector3(0.158, 0.082, 0), Vector3(0.186, 0.140, 0), Vector3(0.214, 0.190, 0), Vector3(0.234, 0.206, 0)], [0.036, 0.030, 0.020, 0.0165, 0.019], skin, 12, 14)
	m.stuff = "brass"
	_ring(m, Vector3(0.231, 0.2035, 0), Vector3(0.78, 0.62, 0).normalized(), 0.0165, 0.0045, brass, 14, 5)
	_disc(m, Vector3(0.2355, 0.2070, 0), Vector3(0.78, 0.62, 0).normalized(), 0.0145, DARK, 0.0, 12, 1)
	_ring(m, Vector3(0, 0.012, 0), Vector3.UP, 0.112, 0.006, brass, 28, 5)
	_ring(m, Vector3(0, 0.178, 0), Vector3.UP, 0.061, 0.0055, brass, 22, 5)
	for s: float in [-1.0, 1.0]:  # Ears for a handle, front and back of the lid.
		m.box(Vector3(s * 0.098, 0.158, 0), Vector3(0.012, 0.050, 0.030), brass, Vector3(0, 0, s * 0.35), 0.0)
		_ring(m, Vector3(s * 0.106, 0.186, 0), Vector3(0, 0, 1), 0.012, 0.0050, brass, 14, 5)
	if of.top != "":
		match of.top:
			"copper":
				m.stuff = "eye" if shiny else "smooth"
				_turn(m, Vector3.ZERO, [[0.180, 0.062], [0.188, 0.066], [0.193, 0.060], [0.206, 0.042], [0.213, 0.018], [0.214, 0.0]], copper.lerp(Color("ffb060"), 0.25), 22)
				m.stuff = "brass"
				_turn(m, Vector3.ZERO, [[0.212, 0.007], [0.222, 0.007], [0.228, 0.016], [0.238, 0.018], [0.246, 0.011], [0.249, 0.0]], brass, 12)
			"clay":
				m.stuff = "thrown"
				_turn(m, Vector3.ZERO, [[0.180, 0.064], [0.184, 0.070], [0.194, 0.070], [0.199, 0.060], [0.206, 0.034], [0.209, 0.014], [0.222, 0.012], [0.230, 0.022], [0.240, 0.022], [0.246, 0.012], [0.247, 0.0]],
						func(_u: float, v: float, _p: Vector3) -> Color: return Color("e9d3ae") if v > 0.14 and v < 0.34 else _of("clay"), 22)
			"shells":
				m.stuff = "smooth"
				_turn(m, Vector3.ZERO, [[0.182, 0.0], [0.182, 0.060], [0.187, 0.060], [0.188, 0.0]], Color("e9b8ac"), 18)
				m.surf(48, 6, func(u: float, v: float) -> Vector3:  # A limpet, with a pearl to lift it by.
					var rib := cos(u * TAU * 12.0)
					var far := 0.068 * v * (1.0 + 0.045 * rib * v)
					return Vector3(cos(u * TAU) * far, 0.224 - 0.036 * pow(v, 1.35) + 0.0022 * rib * v, sin(u * TAU) * far), func(u: float, v: float, _p: Vector3) -> Color:
						return Color("fff0e4").lerp(Color("e58f80"), 0.8 * (0.5 - 0.5 * cos(u * TAU * 12.0)) * smoothstep(0.05, 0.4, v)), true)
				m.ball(Vector3(0, 0.232, 0.0), 0.013, Color("fff6ea"), 10, 7)
	if of.handle != "":
		_carry(m, [Vector3(-0.106, 0.192, 0), Vector3(-0.104, 0.270, 0), Vector3(-0.052, 0.330, 0), Vector3(0.052, 0.330, 0), Vector3(0.104, 0.270, 0), Vector3(0.106, 0.192, 0)], of.handle, 0.0115, shiny)


# --- Ship's lamp ------------------------------------------------------------------------------------------------------


static func _lamp(m: MeshKit, of: Dictionary) -> void:
	var shiny: bool = of.has("polish")
	var brass := Color("f9c94c") if shiny else Color("cf9a3e")
	var iron := Color("2f5a74") if shiny else Color("3b5566")
	var body := func(_u: float, _v: float, p: Vector3) -> Color: return iron if shiny else _sea_green(iron, p, 0.4)
	m.stuff = "eye" if shiny else "smooth"
	_turn(m, Vector3.ZERO, [[0.004, 0.0], [0.0, 0.108], [0.010, 0.118], [0.026, 0.116], [0.038, 0.100], [0.060, 0.094], [0.078, 0.094], [0.086, 0.100], [0.092, 0.100], [0.094, 0.0]], body, 28)
	m.stuff = "brass"
	_ring(m, Vector3(0, 0.014, 0), Vector3.UP, 0.117, 0.007, brass, 28, 5)
	_ring(m, Vector3(0, 0.092, 0), Vector3.UP, 0.098, 0.007, brass, 28, 5)
	_ring(m, Vector3(0, 0.300, 0), Vector3.UP, 0.098, 0.007, brass, 28, 5)
	for i in 5:  # The bars, with the widest gap at the front.
		var a := PI * 0.5 + 0.70 + i * (TAU - 1.40) / 4.0
		var o := Vector3(cos(a), 0, sin(a)) * 0.101
		m.tube([o + Vector3(0, 0.088, 0), o + Vector3(0, 0.304, 0)], [0.0065, 0.0065], brass, 6, 1)
	# The burner.
	_turn(m, Vector3.ZERO, [[0.092, 0.044], [0.106, 0.042], [0.112, 0.026], [0.128, 0.022], [0.136, 0.026], [0.142, 0.022], [0.142, 0.011], [0.130, 0.010]], brass, 16)
	_disc(m, Vector3(0, 0.134, 0), Vector3.UP, 0.012, DARK, 0.0, 10, 1)
	m.stuff = "eye" if shiny else "smooth"  # The hood.
	_turn(m, Vector3.ZERO, [[0.298, 0.0], [0.298, 0.094], [0.306, 0.106], [0.316, 0.104], [0.340, 0.072], [0.352, 0.052], [0.356, 0.046], [0.380, 0.046], [0.384, 0.060], [0.392, 0.061], [0.412, 0.040], [0.422, 0.016], [0.424, 0.0]], body, 28)
	for i in 8:
		var a := i * TAU / 8 + 0.2
		m.ball(Vector3(cos(a) * 0.046, 0.368, sin(a) * 0.046), Vector3(0.0065, 0.0085, 0.0065), DARK, 6, 4)
	m.stuff = "brass"
	_ring(m, Vector3(0, 0.307, 0), Vector3.UP, 0.106, 0.0055, brass, 28, 5)
	m.tube([Vector3(0, 0.420, 0), Vector3(0, 0.438, 0)], [0.012, 0.010], brass, 8, 1)
	_ring(m, Vector3(0, 0.466, 0), Vector3(0, 0, 1), 0.027, 0.0065, brass, 22, 6)
	var lit: bool = of.has("lit") and of.wick != ""
	if of.wick != "":
		match of.wick:
			"wax":
				m.stuff = "smooth"
				_turn(m, Vector3.ZERO, [[0.136, 0.020], [0.176, 0.019], [0.180, 0.015], [0.177, 0.0]], Color("f3dc9a"), 12)
				m.tube([Vector3(0, 0.176, 0), Vector3(0.001, 0.190, 0)], [0.002, 0.002], DARK, 5, 1)
			"rope":
				m.stuff = "rope"
				m.tube([Vector3(0, 0.130, 0), Vector3(0, 0.165, 0), Vector3(0.003, 0.186, 0)], [0.0115, 0.0115, 0.010], Color("e4c48c"), 8, 5)
				m.ball(Vector3(0.003, 0.188, 0), Vector3(0.009, 0.004, 0.009), DARK, 7, 4)
			"fibre":
				m.stuff = "cloth"
				for i in 3:
					var a := i * TAU / 3
					m.tube([Vector3(cos(a) * 0.006, 0.132, sin(a) * 0.006), Vector3(-cos(a) * 0.004, 0.160, -sin(a) * 0.004), Vector3(cos(a) * 0.012, 0.188, sin(a) * 0.012)], [0.0055, 0.005, 0.0035], Color("a9b56a"), 5, 6)
	if lit:
		m.stuff = "smooth"
		HomeKit.flame(m, Vector3(0, 0.184, 0), 0.085)
	if of.pane != "":  # Bent round the back and the sides, so the flame can be got at from the front.
		m.glow = 0.55 if lit else 0.0
		var from := PI * 0.5 + 0.74
		var far := TAU - 1.48
		var round_ := func(u: float, y: float, r: float) -> Vector3: return Vector3(cos(from + far * u) * r, y, sin(from + far * u) * r)
		match of.pane:
			"glass":
				m.stuff = "eye"
				m.surf(28, 5, func(u: float, v: float) -> Vector3: return round_.call(u, lerpf(0.097, 0.294, v), 0.084 + 0.009 * sin(v * PI)),
						func(u: float, v: float, _p: Vector3) -> Color: return Color("6cc0c4").lerp(Color("c8f0ea"), 0.6 * smoothstep(0.35, 0.5, v) * smoothstep(0.65, 0.5, v) + 0.4 * smoothstep(0.96, 1.0, absf(u * 2.0 - 1.0))), false, false)
			"wax":
				m.stuff = "smooth"
				m.surf(28, 5, func(u: float, v: float) -> Vector3: return round_.call(u, lerpf(0.097, 0.294, v), 0.088 + 0.003 * sin(u * 40.0)), func(u: float, v: float, _p: Vector3) -> Color:
					return Color("f0c04c").lerp(Color("d08a2a"), 0.5 + 0.5 * sin(u * 23.0 + v * 7.0)), false, false)
			"shells":
				m.stuff = "smooth"
				m.surf(20, 2, func(u: float, v: float) -> Vector3: return round_.call(u, lerpf(0.097, 0.294, v), 0.0775), Color("e9b8ac"), false, false)
				for row in 2:
					for i in 6 - row:
						var a := from + far * (i + 0.5 + row * 0.5) / 6.0
						var o := Vector3(cos(a), 0, sin(a))
						_scallop(m, o * 0.0800 + Vector3(0, 0.200 - row * 0.094, 0), Vector3.UP, o, 0.088, 0.003, 15, 3)
		m.glow = 0.0


# --- Wind-up crab -----------------------------------------------------------------------------------------------------


static func _crab(m: MeshKit, of: Dictionary) -> void:
	var shiny: bool = of.has("polish")
	var red := Color("e2503a") if shiny else Color("c4573f")
	var brass := Color("f7c74a") if shiny else Color("cfa04a")
	var coat := "eye" if shiny else "smooth"
	var at := Vector3(0, 0.076, 0)
	m.stuff = coat
	var shell := func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r := sin(v * PI * 0.5)
		var wide := 0.128 * (1.0 - 0.10 * maxf(0.0, -sin(a)))
		return at + Vector3(cos(a) * r * wide, cos(v * PI * 0.5) * 0.084, sin(a) * r * 0.096)
	m.surf(30, 9, shell, func(u: float, v: float, p: Vector3) -> Color:  # Painted, and not by somebody who had seen many crabs.
		var c := red.lerp(Color("f08a5c"), 0.35 * smoothstep(0.7, 0.0, v))
		if v > 0.80:
			c = Color("f3dfb4")
		return c if shiny else _sea_green(c, p, 0.5) if v < 0.8 else c.darkened(0.06 * sin(u * 60.0)), true)
	for spot: Array in [[0.18, 0.55, 0.014], [0.32, 0.55, 0.014], [0.25, 0.74, 0.010], [0.05, 0.60, 0.010], [0.45, 0.60, 0.010], [0.62, 0.62, 0.012], [0.88, 0.62, 0.012]]:
		var p: Vector3 = shell.call(spot[0], spot[1])
		var n := ((p - at) / Vector3(0.128 * 0.128, 0.084 * 0.084, 0.096 * 0.096)).normalized()
		_disc(m, p - n * 0.001, n, spot[2], Color("f3dfb4"), 0.003, 12, 2)
	_turn(m, at, [[-0.030, 0.0], [-0.028, 0.070], [-0.012, 0.100], [0.0, 0.104]], red.darkened(0.25), 24, Vector3(1.2, 1, 0.86))
	m.stuff = "brass"
	_ring(m, at, Vector3.UP, 1.0, 0.045, brass, 32, 6, Vector3(0.127, 0.115, 0.091))
	for i in 10:
		var a := i * TAU / 10 + 0.2
		m.ball(at + Vector3(cos(a) * 0.132, 0.0, sin(a) * 0.095), 0.0055, brass.lightened(0.2), 6, 4)
	for s: float in [-1.0, 1.0]:
		# An eye, and a claw.
		m.stuff = "brass"
		m.tube([at + Vector3(s * 0.036, 0.040, 0.070), at + Vector3(s * 0.040, 0.074, 0.092)], [0.0055, 0.0055], brass, 6, 1)
		m.stuff = "eye"
		m.ball(at + Vector3(s * 0.041, 0.084, 0.094), 0.0195, Color("fff8ea"), 12, 8)
		m.ball(at + Vector3(s * 0.040, 0.086, 0.1065), 0.0105, DARK, 8, 6)
		m.stuff = "brass"
		m.tube([at + Vector3(s * 0.090, -0.004, 0.062), at + Vector3(s * 0.128, 0.004, 0.094), at + Vector3(s * 0.112, 0.012, 0.128)], [0.010, 0.0095, 0.009], brass, 7, 6)
		m.stuff = coat
		var claw := at + Vector3(s * 0.090, 0.020, 0.150)
		m.ball(claw, Vector3(0.036, 0.026, 0.032), red, 14, 9)
		m.tube([claw + Vector3(s * 0.020, 0.002, 0.014), claw + Vector3(s * 0.032, 0.005, 0.044), claw + Vector3(s * 0.006, 0.005, 0.074)], [0.018, 0.015, 0.003], red, 8, 7)
		m.tube([claw + Vector3(-s * 0.018, 0.0, 0.016), claw + Vector3(-s * 0.024, 0.002, 0.042), claw + Vector3(-s * 0.008, 0.002, 0.062)], [0.013, 0.010, 0.003], Color("f3dfb4"), 8, 7)
		for i in 4:
			var z := 0.040 - i * 0.034
			var root := at + Vector3(s * (0.112 - absf(z) * 0.25), -0.008, z)
			var knee := root + Vector3(s * 0.042, 0.026, -0.008 * i + 0.012)
			var foot := Vector3(root.x + s * 0.060, 0.004, z * 1.35 - 0.008 * i + 0.014)
			m.stuff = "brass"
			m.ball(root, 0.012, brass, 8, 5)
			if s > 0.0 and i == 1:  # This is the one that was lost.
				_disc(m, root + Vector3(0.0115, 0.002, 0), Vector3.RIGHT, 0.0065, DARK, 0.0, 8, 1)
				_leg(m, root, knee, foot, of.leg, shiny)
				continue
			m.stuff = coat
			m.tube([root, knee], [0.0095, 0.009], red, 7, 1)
			m.tube([knee, foot], [0.0100, 0.0035], red.darkened(0.10), 7, 1)
			m.stuff = "brass"
			m.ball(knee, 0.0112, brass, 7, 5)
	# Where the key goes, and the key. It stands up, and turns about its own middle.
	var top := at + Vector3(0, 0.081, -0.012)
	m.stuff = "brass"
	_ring(m, top, Vector3.UP, 0.0150, 0.0052, brass, 16, 6)
	_disc(m, top + Vector3(0, 0.0035, 0), Vector3.UP, 0.0125, DARK, 0.0, 10, 1)
	if of.key == "":
		return
	match of.key:
		"copper":
			var c := Color("ee8a44") if shiny else COPPER
			m.tube([top, top + Vector3(0, 0.040, 0)], [0.0072, 0.0072], c, 8, 1)
			for s: float in [-1.0, 1.0]:
				_ring(m, top + Vector3(s * 0.0235, 0.054, 0), Vector3(0, 0, 1), 0.0190, 0.0066, c, 18, 6)
			m.ball(top + Vector3(0, 0.047, 0), Vector3(0.013, 0.016, 0.0085), c, 8, 6)
		"shells":
			m.stuff = "smooth"
			m.tube([top, top + Vector3(0, 0.030, 0)], [0.0078, 0.0062], Color("f6dcd2"), 8, 1)
			_scallop(m, top + Vector3(0, 0.020, 0.001), Vector3.UP, Vector3.BACK, 0.066, 0.007, 14, 4)
			_scallop(m, top + Vector3(0, 0.020, -0.001), Vector3.UP, Vector3.FORWARD, 0.066, 0.007, 14, 4)
		"driftwood":
			m.stuff = "wood"
			m.tube([top, top + Vector3(0.002, 0.050, 0)], [0.0085, 0.0078], _of("driftwood"), 8, 2)
			m.tube([top + Vector3(-0.044, 0.052, 0.002), top + Vector3(-0.012, 0.060, 0), top + Vector3(0.018, 0.056, 0), top + Vector3(0.046, 0.062, -0.002)], [0.0085, 0.0115, 0.0105, 0.0075], _of("driftwood"), 8, 9)
			m.stuff = "rope"
			_ring(m, top + Vector3(0.002, 0.044, 0), Vector3.UP, 0.0085, 0.0035, Color("e2cfa4"), 10, 4)


static func _leg(m: MeshKit, root: Vector3, knee: Vector3, foot: Vector3, of: String, shiny: bool) -> void:
	match of:
		"copper":
			var c := Color("ee8a44") if shiny else COPPER
			m.stuff = "brass"
			m.tube([root, knee], [0.0085, 0.0085], c, 7, 1)
			m.tube([knee, foot], [0.0085, 0.0035], c, 7, 1)
			m.ball(knee, 0.0115, c.lightened(0.15), 8, 5)
		"reeds":
			m.stuff = "straw"
			for i in 3:
				var o := Vector3(0, cos(i * TAU / 3), sin(i * TAU / 3)) * 0.005
				m.tube([root + o, knee + o, foot + o * 0.5], [0.0045, 0.0045, 0.0030], _of("reeds"), 5, 8)
			m.stuff = "rope"
			_ring(m, knee, (foot - root).normalized(), 0.0095, 0.0035, Color("8a6a34"), 10, 4)
		"driftwood":
			m.stuff = "wood"
			m.tube([root, knee + Vector3(0, 0.004, 0), foot + (knee - foot) * 0.45 + Vector3(0.004, 0, 0), foot], [0.0085, 0.0115, 0.0095, 0.0050], _of("driftwood"), 7, 9)


# --- What parts are made of -------------------------------------------------------------------------------------------


## The colour of each material wherever it is used on a find.
static func _of(material: String) -> Color:
	return {"wax": Color("efbf4e"), "clay": Color("c9714f"), "fibre": Color("a9b56a"), "reeds": Color("e2b84e"), "rope": Color("ead2a0"), "copper": COPPER, "glass": Color("6cc0c4"),
		"shells": Color("f6dcd2"), "driftwood": Color("b9a586"), "planks": Color("c99a5c"), "bark": Color("7d553a")}[material]


## Something to carry it by, along `path`. A stick of copper, a rope with a knot at each end, reeds bound together, or cord
## that was twisted by hand. `r` is about half as thick as it is.
static func _carry(m: MeshKit, path: Array, of: String, r: float, shiny := false) -> void:
	var c := _of(of)
	var ends := [path[0], path[-1]]
	var long := path.size() * 4
	match of:
		"copper":
			if shiny:
				c = Color("f08c46")
			m.stuff = "brass"
			m.tube(path, _same(r * 0.80, path.size()), c, 8, long)
			for p: Vector3 in ends:
				m.ball(p, r * 1.45, c.lightened(0.12), 9, 6)
			var top: Vector3 = _along(path, 0.5)
			var side: Vector3 = (_along(path, 0.56) - _along(path, 0.44)).normalized()
			m.tube([top - side * r * 4.0, top, top + side * r * 4.0], [r * 0.85, r * 1.35, r * 0.85], c.lightened(0.08), 10, 6)
		"rope":
			m.stuff = "rope"
			m.tube(path, _same(r * 1.20, path.size()), c, 8, long)
			for p: Vector3 in ends:
				m.ball(p, Vector3(1.9, 1.7, 1.9) * r, c.darkened(0.06), 9, 6, 0.10)
				m.tube([p, p + Vector3(signf(p.x) * r * 1.2, -r * 2.2, r * 0.8), p + Vector3(signf(p.x) * r * 1.5, -r * 4.0, r * 1.2)], [r * 0.9, r * 0.9, r * 1.3], c.lightened(0.05), 6, 4)
		"reeds":
			m.stuff = "straw"
			for i in 4:
				var a := i * TAU / 4 + 0.4
				var shifted := path.map(func(p: Vector3) -> Vector3: return p + Vector3(0, cos(a), sin(a)) * r * 0.62)
				m.tube(shifted, _same(r * 0.60, path.size()), c.darkened(0.10 * (i % 2)), 5, long)
			m.stuff = "rope"
			for i in 5:
				var t := lerpf(0.08, 0.92, i / 4.0)
				var way: Vector3 = (_along(path, t + 0.03) - _along(path, t - 0.03)).normalized()
				_ring(m, _along(path, t), way, r * 1.15, r * 0.42, Color("8a6a34"), 12, 5)
		"fibre":
			m.stuff = "cloth"
			var steps := path.size() * 7
			for s: float in [0.0, 0.5]:
				var strand := []
				for i in steps + 1:
					var t := float(i) / steps
					var way: Vector3 = (_along(path, t + 0.02) - _along(path, t - 0.02)).normalized()
					var over := way.cross(Vector3.BACK).normalized()
					var a := (t * path.size() * 1.4 + s) * TAU
					strand.append(_along(path, t) + (over * cos(a) + Vector3.BACK * sin(a)) * r * 0.62)
				m.tube(strand, _same(r * 0.68, steps + 1), c if s == 0.0 else c.darkened(0.22), 5, steps)
			for p: Vector3 in ends:
				m.ball(p, r * 1.6, c.darkened(0.10), 8, 6, 0.12)


## A twist of fibre pushed into a hole, with its ends out at the top.
static func _wad(m: MeshKit, at: Vector3, r: float, tall: float) -> void:
	m.stuff = "cloth"
	var c := _of("fibre")
	m.surf(20, 8, func(u: float, v: float) -> Vector3:
		var row := roundi(v * 8)
		var wide: float = [0.0, 0.62, 0.70, 1.12, 1.22, 1.05, 0.55, 0.42, 0.0][row]
		var y: float = [-0.75, -0.72, -0.28, -0.20, 0.05, 0.32, 0.52, 0.66, 0.70][row]
		var k := 1.0 + 0.07 * sin(u * TAU * 7.0 + v * 9.0)
		return at + Vector3(cos(u * TAU) * r * wide * k, y * tall, sin(u * TAU) * r * wide * k),
		func(u: float, v: float, _p: Vector3) -> Color: return c.darkened(0.16 * (0.5 + 0.5 * sin(u * TAU * 7.0 + v * 9.0))), true)
	m.stuff = "rope"
	_ring(m, at + Vector3(0, tall * 0.58, 0), Vector3.UP, r * 0.50, r * 0.16, Color("8a6a34"), 12, 5)
	m.stuff = "cloth"
	for i in 6:
		var a := i * TAU / 6
		m.tube([at + Vector3(0, tall * 0.62, 0), at + Vector3(cos(a) * r * 0.45, tall * 0.95, sin(a) * r * 0.45), at + Vector3(cos(a) * r * 1.05, tall * (1.05 + 0.1 * (i % 2)), sin(a) * r * 1.05)], [r * 0.20, r * 0.17, r * 0.06], c.lightened(0.10 * (i % 2)), 5, 4)


## A scallop shell. `foot` is where its ribs meet, `up` the way it opens and `out` the way its back looks.
static func _scallop(m: MeshKit, foot: Vector3, up: Vector3, out: Vector3, tall: float, dome := 0.018, nu := 21, nv := 6) -> void:
	var side := up.cross(out).normalized()
	m.surf(nu, nv, func(u: float, v: float) -> Vector3:
		var a := lerpf(-1.12, 1.12, u)
		var far := tall * v * (0.80 + 0.20 * cos(a)) * (1.0 + 0.025 * cos(u * TAU * 5.0) * v)
		return foot + (up * cos(a) + side * sin(a) * 0.82) * far + out * (dome * sin(minf(v * 1.15, 1.0) * PI * 0.72) + tall * 0.022 * cos(u * TAU * 5.0) * v),
		func(u: float, v: float, _p: Vector3) -> Color:
			return Color("fff0e4").lerp(Color("e58f80"), 0.75 * (0.5 - 0.5 * cos(u * TAU * 5.0)) * smoothstep(0.1, 0.5, v)).lerp(Color("d9705f"), 0.45 * smoothstep(0.10, 0.0, absf(v - 0.72))), false, false)
	m.ball(foot + up * tall * 0.02 + out * dome * 0.3, (side.abs() * 0.17 + up.abs() * 0.06 + out.abs() * 0.05) * tall, Color("f3c6b6"), 8, 5)


## Where the sea has been at metal: a little green, in patches and low down.
static func _sea_green(c: Color, p: Vector3, much := 1.0) -> Color:
	var n := sin(p.x * 31.0 + 1.3) * sin(p.y * 37.0 + 0.4) + 0.6 * sin(p.z * 43.0 + p.x * 17.0)
	return c.lerp(Color("6fa08c"), 0.42 * much * smoothstep(0.70, 1.35, n))


# --- Shapes -----------------------------------------------------------------------------------------------------------


static func _same(r: float, many: int) -> Array:
	var out := []
	out.resize(many)
	out.fill(r)
	return out


## A point of a path, from 0 to 1 along it.
static func _along(path: Array, t: float) -> Vector3:
	var m := path.size() - 1
	var x := clampf(t, 0.0, 1.0) * m
	var i := mini(int(x), m - 1)
	var a: Vector3 = path[i]
	var b: Vector3 = path[i + 1]
	return a.cubic_interpolate(b, path[i - 1] if i > 0 else a * 2.0 - b, path[i + 2] if i + 2 <= m else b * 2.0 - a, x - i)


## Something turned on a wheel: `shape` is [[height, radius], ...] from the foot up.
static func _turn(m: MeshKit, at: Vector3, shape: Array, color: Variant, sides := 20, squash := Vector3.ONE) -> void:
	m.surf(sides, shape.size() - 1, func(u: float, v: float) -> Vector3:
		var row: Array = shape[roundi(v * (shape.size() - 1))]
		return at + Vector3(cos(u * TAU) * row[1], row[0], sin(u * TAU) * row[1]) * squash, color, true)


## The same with four sides and round corners. `half` is how far it goes across and to the front, and [height, how much of that].
static func _block(m: MeshKit, shape: Array, half: Vector2, color: Variant) -> void:
	m.surf(40, shape.size() - 1, func(u: float, v: float) -> Vector3:
		var row: Array = shape[roundi(v * (shape.size() - 1))]
		var a := u * TAU
		var k := pow(pow(absf(cos(a)), 9.0) + pow(absf(sin(a)), 9.0), -1.0 / 9.0)
		var less: float = (1.0 - row[1]) * half.y  # The same all the way round, however long the side.
		return Vector3(cos(a) * k * maxf(half.x - less, 0.0), row[0], sin(a) * k * maxf(half.y - less, 0.0)) if row[1] > 0.0 else Vector3(0, row[0], 0), color, true)


static func _side(n: Vector3) -> Array:
	var s := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	return [s, s.cross(n).normalized()]


static func _ring(m: MeshKit, at: Vector3, n: Vector3, r: float, thick: float, color: Color, nu := 28, sides := 6, squash := Vector3.ONE) -> void:
	var b := _side(n)
	m.surf(sides, nu, func(u: float, v: float) -> Vector3:
		var o: Vector3 = b[0] * cos(v * TAU) + b[1] * sin(v * TAU)
		return at + (o * (r + thick * cos(u * TAU)) + n * thick * sin(u * TAU)) * squash, color, true)


static func _disc(m: MeshKit, at: Vector3, n: Vector3, r: float, color: Color, dome := 0.010, nu := 24, nv := 4) -> void:
	var b := _side(n)
	m.surf(nu, nv, func(u: float, v: float) -> Vector3:
		return at + (b[0] * cos(u * TAU) + b[1] * sin(u * TAU)) * r * v + n * dome * (1.0 - v * v), color, true)


static func _round_about(at: Vector3, half: Vector2) -> Array:
	return range(24).map(func(i: int) -> Vector3: return at + Vector3(cos(i * TAU / 24) * half.x, sin(i * TAU / 24) * half.y, 0))


## A flat shape painted on something that looks along +z, thicker in the middle by `dome`.
static func _flat(m: MeshKit, corners: Array, color: Color, dome := 0.0) -> void:
	var middle: Vector3 = corners.reduce(func(sum: Vector3, p: Vector3) -> Vector3: return sum + p, Vector3.ZERO) / corners.size() + Vector3(0, 0, dome)
	m.surf(corners.size(), 1, func(u: float, v: float) -> Vector3: return middle.lerp(corners[roundi(u * corners.size()) % corners.size()], v), color, true)


static func _star(m: MeshKit, at: Vector3, r: float, color: Color, lying := false) -> void:
	m.surf(10, 1, func(u: float, v: float) -> Vector3:
		var i := roundi(u * 10) % 10
		var a := i * TAU / 10 + PI * 0.5
		var o := Vector3(cos(a), sin(a), 0) * r * (1.0 if i % 2 == 0 else 0.45) * v + Vector3(0, 0, r * 0.14 * (1.0 - v))
		return at + (Vector3(o.x, o.z, -o.y) if lying else o), color, true)
