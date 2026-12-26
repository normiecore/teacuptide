class_name GlazeTiles
extends RefCounted
## The small tiles in the glaze book: one of each mixed glaze (core/glazes.gd), as a potter makes them to see what a fire
## will do. The glaze runs down and stops short of the foot, so the clay under it shows. A bare one is clay nobody has
## glazed yet. They stand upright, as large as on the wheel, with the foot at zero.

const WIDE := 0.27
const TALL := 0.30
const THICK := 0.034
const BARE := Color("ab9279")  ## Clay that has not been through a fire is greyer than any that has.
const HOLE := Color("3b2a22")

static var _made := {}


## The tile of a glaze by its id, or a bare one for "".
static func of(id: String) -> ArrayMesh:
	if not _made.has(id):
		_made[id] = _draw(Glazes.all()[id] if Glazes.is_one(id) else {})
	return _made[id]


## A white one, for the button of the book.
static func plain() -> ArrayMesh:
	return _draw(WareModels.about(Wares.PLAIN, Pottery.WHITE))


static func _draw(about: Dictionary) -> ArrayMesh:
	var m := MeshKit.new(7)
	m.stuff = "clay"
	m.glow = PotteryModels.DRY
	var body := BARE if about.is_empty() else Color(about.body)
	# How far up the glaze ends, from one side to the other.
	var stop := func(u: float) -> float: return 1.0 if about.is_empty() else about.stops[0] + 0.10 + about.stops[1] * (sin(u * 9.0 + 1.0) + 0.6 * sin(u * 21.0 + 2.0))
	m.surf(18, 3 if not about.is_empty() else 20, func(u: float, v: float) -> Vector3: return _face(u, v * stop.call(u), 0.0), func(u: float, v: float, _p: Vector3) -> Color:
		return body.darkened(0.16 * _edge(u, v * stop.call(u))))
	m.surf(14, 14, func(u: float, v: float) -> Vector3: return _face(1.0 - u, v, 0.0) * Vector3(1, 1, -1), body.darkened(0.2))
	if not about.is_empty():
		var coat := Color(about.coat)
		var deep := Color(about.deep)
		var thin := Color(about.thin)
		m.glow = WareModels.LIT
		m.stuff = about.stuff
		m.surf(18, 24, func(u: float, v: float) -> Vector3:
			var low: float = stop.call(u)
			return _face(u, lerpf(low, 1.0, v * v * 0.35 + v * 0.65), 0.0035 + 0.0035 * exp(-v * 16.0)), func(u: float, v: float, _p: Vector3) -> Color:
				var t := v * v * 0.35 + v * 0.65
				return coat.lerp(deep, minf(0.55 * pow(1.0 - t, 2.4) + 0.75 * exp(-t * 18.0), 0.9)).lerp(thin, 0.85 * _edge(u, lerpf(0.3, 1.0, t))))
	m.glow = PotteryModels.DRY
	m.stuff = "clay"
	m.ball(Vector3(0, TALL * 0.87, THICK * 0.5 + 0.004), Vector3(0.0155, 0.0155, 0.004), HOLE, 14, 6)
	return m.mesh()


## The front of it, rounded over at the sides and the top. `proud` is how much thicker it is with glaze on.
static func _face(u: float, v: float, proud: float) -> Vector3:
	var x := u * 2.0 - 1.0
	var y := v * 2.0 - 1.0
	var round_in := 1.0 - 0.10 * pow(absf(x * y), 7.0)  # The corners.
	var far := maxf(absf(x), absf(y))
	return Vector3(x * round_in * (WIDE * 0.5 + proud * 0.4), TALL * 0.5 + y * round_in * (TALL * 0.5 + proud * 0.4), (THICK * 0.5 + proud) * (1.0 - pow(far, 14.0)))


static func _edge(u: float, v: float) -> float:
	return smoothstep(0.86, 1.0, maxf(absf(u * 2.0 - 1.0), v * 2.0 - 1.0))
