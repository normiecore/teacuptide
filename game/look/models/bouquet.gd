class_name BouquetModels
extends RefCounted
## A bouquet: its stems, the paper round them and the bow, from what is saved with it (core/bouquets.gd). It stands on the ends
## of its stems, and its front is where the paper is lowest.

const TIED := 0.15  ## How high up it is tied, before it is drawn GROWS times as large.
const GROWS := 1.22
const PAPER := {"bark": [Color("c69a6c"), Color("8d6242")], "reeds": [Color("cdd3a0"), Color("9aa667")], "fibre": [Color("efdfb0"), Color("d0b169")]}
const GRASS := Color("d9b65f")
const SOME := {"stems": [{"id": "sea_daisy", "turn": 2.4, "lean": 0.35, "long": 0.30, "bend": 0.1}, {"id": "pigface", "turn": 0.7, "lean": 0.65, "long": 0.20, "bend": 0.2}], "paper": "fibre", "bow": "pigface"}  ## The one in its picture.

static var _made := {}


static func mesh(look: Dictionary) -> ArrayMesh:
	var key := JSON.stringify(look)
	if not _made.has(key):
		if _made.size() > 60:
			_made.clear()
		var stems := ArrangementModels.stems(Bouquets.RIM, Arranging.tidy(look.get("stems")), true)
		_made[key] = ArrangementModels.together([wrapping(look), stems]) if stems != null else wrapping(look)
	return _made[key]


## The paper and what ties it, without the flowers.
static func wrapping(look: Dictionary) -> ArrayMesh:
	var m := MeshKit.new(5)
	m.xf = Transform3D(Basis.from_scale(Vector3.ONE * GROWS), Vector3.ZERO)
	var is_tied := Bouquets.tidy(look)
	if is_tied.has("paper"):
		_paper(m, PAPER[is_tied.paper])
	var color := GRASS
	if is_tied.has("bow") and is_tied.bow != Bouquets.PLAIN:
		color = Color(Wardrobe.dyes()[is_tied.bow])
	var wide := 0.052 if is_tied.has("paper") else 0.034
	for k in 3:  # Round it three times.
		var y := TIED - 0.010 + 0.010 * k
		m.surf(8, 2, func(u: float, v: float) -> Vector3:
			return Vector3(sin(u * TAU) * (wide + 0.005 * sin(v * PI)), y + (v - 0.5) * 0.011, cos(u * TAU) * (wide + 0.005 * sin(v * PI))), func(_u: float, v: float, _p: Vector3) -> Color: return color.darkened(0.18 * absf(v - 0.5) * 2.0), true)
	if is_tied.has("bow"):
		_bow(m, Vector3(0, TIED, wide + 0.006), color)
	return m.mesh()


static func _paper(m: MeshKit, colors: Array) -> void:
	for side: float in [1.0, -1.0]:  # Outside, and inside.
		m.surf(26, 5, func(u: float, v: float) -> Vector3:
			var round_ := (u if side > 0.0 else 1.0 - u) * 1.16
			var a := (round_ + 0.06) * TAU  # From just beside the front all the way round and over itself.
			var back := 0.5 - 0.5 * cos(a)
			var top := 0.37 + 0.13 * back + 0.012 * sin(a * 5.0) - 0.10 * smoothstep(1.0, 1.16, round_)
			var y := lerpf(0.035, top, v)
			var r := 0.046 + 0.022 * smoothstep(TIED, 0.03, y) + 0.40 * maxf(0.0, y - TIED) + 0.25 * maxf(0.0, y - 0.34)
			r += 0.007 * round_ + 0.007 * sin(a * 6.0) * smoothstep(0.02, 0.12, absf(y - TIED)) + (0.0 if side > 0.0 else -0.003)
			return Vector3(sin(a) * r, y, cos(a) * r), func(u: float, v: float, _p: Vector3) -> Color:
				var streak := 0.5 + 0.5 * sin(u * 190.0 + 3.0 * sin(v * 5.0))
				return (colors[0] as Color).lerp(colors[1], 0.10 + 0.20 * streak * streak + 0.35 * (1.0 - smoothstep(0.0, 0.10, absf(v - 0.28)))).lightened(0.12 if side < 0.0 else 0.18 * smoothstep(0.95, 1.0, v)), false, false)


## Two loops, two ends and the knot.
static func _bow(m: MeshKit, at: Vector3, color: Color) -> void:
	var across := Vector3(0, 0.86, 0.50)
	for s: float in [-1.0, 1.0]:
		for front: float in [1.0, -1.0]:
			_ribbon(m, func(t: float) -> Vector3: return at + Vector3(s * 0.128 * pow(sin(t * PI), 0.75), 0.020 * sin(t * TAU) + 0.030 * sin(t * PI), 0.016 + 0.020 * cos(t * PI) + 0.012 * sin(t * PI)), across, 0.030, s * front, color, 9)
			_ribbon(m, func(t: float) -> Vector3: return at + Vector3(s * (0.010 + 0.062 * t + 0.012 * sin(t * 5.0)), -0.140 * t, 0.014 + 0.026 * sin(t * PI)), Vector3(1, 0.3 * s, 0.1).normalized(), 0.018, front, color, 5)
	m.ball(at + Vector3(0, 0.002, 0.014), Vector3(0.021, 0.022, 0.018), color.darkened(0.10), 6, 4)


static func _ribbon(m: MeshKit, way: Callable, across: Vector3, half: float, side: float, color: Color, steps: int) -> void:
	m.surf(2, steps, func(u: float, v: float) -> Vector3:
		return way.call(v) + across * half * (u * 2.0 - 1.0) * side * (0.42 + 0.58 * sin(minf(v * 1.15, 1.0) * PI * 0.85)), func(u: float, v: float, _p: Vector3) -> Color:
			return color.lightened(0.14 * sin(v * PI)).darkened(0.16 * absf(u * 2.0 - 1.0)), false, false)
