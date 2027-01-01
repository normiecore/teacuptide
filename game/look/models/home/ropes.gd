extends RefCounted
## Ladders, and the posts of ziplines and rope baskets. What hangs between two posts is drawn by world/rope_ways.gd, from
## what is at the end of this file. See FurnitureModels for the constants.

const HEIGHT := {"ledge_ladder": 1.55, "zip_post": 3.42, "basket_post": 3.90}
const UNDER := {"ledge_ladder": [[0, -0.26, 0.34, 0.12, 0.5]], "zip_post": [[0, -0.40, 0.20, 0.16, 0.8]], "basket_post": [[0, -0.40, 0.22, 0.18, 0.8]]}
const TOUCH := {"ledge_ladder": [Vector3(0, 0.45, -0.28), Vector3(0, 1.0, -0.38)],
	"zip_post": [Vector3(0, 0.5, -0.41), Vector3(0, 1.3, -0.41), Vector3(0, 2.1, -0.41), Vector3(0, 2.9, -0.38), Vector3(0, 0.5, 0)],
	"basket_post": [Vector3(0, 0.5, -0.41), Vector3(0, 1.4, -0.41), Vector3(0, 2.3, -0.41), Vector3(0, 3.2, -0.38), Vector3(0, 0.35, 0)]}
const MATTER := {"ledge_ladder": "wood", "zip_post": "wood", "basket_post": "wood"}

const SEAT := 1.45  ## From the rope down to the plank of a zipline,
const SEAT_RESTS := 0.50  ## and how high that is when nobody is on it.
const BASKET := 1.85  ## From the rope down to the floor of the basket.
const POLE := 0.41  ## How far the pole stands from the middle of its square. The rope hangs over the middle.
const RIM := 0.375
const WOVEN := Color("c79a58")
const DARK_WOVEN := Color("a97b42")

const RAIL := 0.235  ## Half as wide as a ladder.
const FOOT := 0.20  ## How far from the ledge it stands below,
const HEAD := 0.03  ## and above.
const OVER := 0.55  ## How much longer it is than the ledge is high.
const FIRST := 0.17  ## The lowest rung, where a foot of whoever climbs is (PersonModel, "climb").

static var _ladders := {}  ## By centimetres.


static func drawn(thing: Dictionary, _sim: Sim) -> String:
	if not thing.has("tile"):
		return thing.id
	return "ledge_ladder~foot" if thing.id == Ladders.ID else thing.id + "~up"


static func state(thing: Dictionary, sim: Sim) -> String:
	return "" if not thing.has("tile") else " %.2f" % _rise(thing, sim) if thing.id == Ladders.ID else " %d" % RopePosts.side(sim, thing)


static func _rise(thing: Dictionary, sim: Sim) -> float:
	return clampf(Ladders.rise(sim, Sim.tile_of(thing), int(thing.turn)), Ladders.LOW, Ladders.HIGH)


static func dress(node: Node3D, thing: Dictionary, look: Look, sim: Sim) -> void:
	if thing.id == Ladders.ID:
		look.put_mesh(ladder(_rise(thing, sim)), node)


static func make_more() -> void:
	ObjectModels.get_mesh("ledge_ladder~foot")
	for id: String in RopePosts.IDS:
		ObjectModels.get_mesh(id + "~up")


# --- Ladders ----------------------------------------------------------------------------------------------------------


## For a ledge that is so high. Every rung is where a hand or a foot of whoever climbs it comes.
static func ladder(high: float) -> ArrayMesh:
	var cm := roundi(high * 100.0)
	if not _ladders.has(cm):
		var m := MeshKit.new(7)
		_rungs(m, cm / 100.0)
		_ladders[cm] = m.mesh()
	return _ladders[cm]


## Where a ladder is `up` metres above its foot, seen from the middle of the lower square, with the ledge at -z.
static func leans(high: float, up: float) -> float:
	return -0.5 + lerpf(FOOT, HEAD, up / high)


static func _rungs(m: MeshKit, high: float) -> void:
	m.stuff = "wood"
	var tall := high + OVER
	for s: float in [-1.0, 1.0]:
		m.tube(range(5).map(func(i: int) -> Vector3: return Vector3(s * (RAIL + 0.006 * sin(i * 2.0 + s)), tall * i / 4.0, leans(high, tall * i / 4.0))), [0.040, 0.037, 0.036, 0.034, 0.032], HomeKit.PALE_WOOD.darkened(0.06), 8, 8)
	var up := FIRST
	var n := 0
	while up < high + 0.06:
		var z := leans(high, up)
		m.stuff = "wood"
		m.stick(Vector3(-RAIL - 0.06, up, z + 0.02), Vector3(RAIL + 0.06, up + 0.008 * (n % 2), z + 0.02), 0.024, HomeKit.WOOD, 7)
		m.stuff = "rope"
		for s: float in [-1.0, 1.0]:
			HomeKit.binding(m, Vector3(s * RAIL, up, z), 0.046, 0.055, 2)
		up += Climbing.RUNG
		n += 1
	m.stuff = "smooth"
	for s: float in [-1.0, 1.0]:  # A glazed cap on each.
		m.ball(Vector3(s * RAIL, tall + 0.01, leans(high, tall)), Vector3(0.050, 0.042, 0.050), HomeKit.CORAL, 10, 6)
	m.stuff = ""


## As it is in the hand and in the satchel.
static func _ledge_ladder(m: MeshKit) -> void:
	_rungs(m, 1.0)


## Two flat stones it stands on.
static func _ledge_ladder_foot(m: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * RAIL, 0.012, -0.5 + FOOT), Vector3(0.105, 0.030, 0.090), HomeKit.STONE, 10, 5, 0.06)


# --- Posts ------------------------------------------------------------------------------------------------------------


static func _post(m: MeshKit, id: String) -> void:
	var top: float = RopePosts.TOP[id]
	var basket := id == RopePosts.BASKET
	var glaze := HomeKit.SEA if basket else HomeKit.GOLD
	var thick := 0.075 if basket else 0.065
	m.part(1, "post")
	m.stuff = "wood"
	m.tube([Vector3(0.0, 0.0, -POLE), Vector3(0.012, top * 0.45, -POLE), Vector3(0.0, top + 0.30, -POLE)], [thick, thick * 0.88, thick * 0.76], HomeKit.PALE_WOOD.darkened(0.04), 8, 4)
	for s: float in [-1.0, 1.0]:  # What it leans on.
		m.stick(Vector3(s * 0.34, 0.0, -POLE + 0.02), Vector3(0.0, 0.78, -POLE), 0.034, HomeKit.WOOD, 7)
	m.ball(Vector3(0.0, 0.02, -POLE), Vector3(0.14, 0.05, 0.088), HomeKit.STONE, 9, 4)
	m.part(2, "lay")
	m.stick(Vector3(0.0, top + 0.17, -POLE - 0.06), Vector3(0.0, top + 0.17, 0.12), 0.042, HomeKit.WOOD, 7)
	m.stick(Vector3(0.0, top - 0.24, -POLE), Vector3(0.0, top + 0.14, -0.10), 0.030, HomeKit.WOOD, 7)
	m.part(3, "rope")
	m.stuff = "rope"
	HomeKit.binding(m, Vector3(0.0, top + 0.16, -POLE), thick * 0.78 + 0.010, 0.16, 3)
	HomeKit.binding(m, Vector3(0.0, 0.76, -POLE), thick * 0.95 + 0.004, 0.08, 2)
	m.part(4, "hang")
	m.stuff = "smooth"
	m.ball(Vector3(0.0, top + 0.33, -POLE), Vector3(0.082, 0.070, 0.082), glaze, 10, 6)
	for y: float in [1.45, 1.57]:  # Two glazed rings.
		m.tube([Vector3(0.0, y - 0.035, -POLE), Vector3(0.0, y + 0.035, -POLE)], [thick + 0.008, thick + 0.008], glaze if y < 1.5 else HomeKit.CREAM, 9, 1)
	m.tube([Vector3(-0.032, top + 0.02, 0.0), Vector3(-0.012, top + 0.02, 0.0), Vector3(0.012, top + 0.02, 0.0), Vector3(0.032, top + 0.02, 0.0)], [0.088, 0.066, 0.066, 0.088], HomeKit.CLAY, 11, 3)  # The wheel the rope goes over.
	m.stuff = ""
	m.stick(Vector3(0.045, top + 0.17, 0.0), Vector3(0.045, top + 0.02, 0.0), 0.014, HomeKit.IRON, 6)
	m.stick(Vector3(-0.045, top + 0.17, 0.0), Vector3(-0.045, top + 0.02, 0.0), 0.014, HomeKit.IRON, 6)


static func _zip_post(m: MeshKit) -> void:
	_post(m, "zip_post")
	_seat(m, Vector3(0, SEAT_RESTS + SEAT, 0))
	m.stick(Vector3(0, SEAT_RESTS + SEAT, 0), Vector3(0, RopePosts.TOP.zip_post, 0), 0.014, HomeKit.ROPE, 5)


## Without what hangs on its rope, which goes from one post to the other. Home.rest_of turns it away from the rope.
static func _zip_post_up(m: MeshKit) -> void:
	_post(m, "zip_post")


static func _basket_post(m: MeshKit) -> void:
	_post(m, "basket_post")
	_basket(m, Vector3(0, BASKET + 0.03, 0))
	m.stick(Vector3(0, BASKET, 0), Vector3(0, RopePosts.TOP.basket_post, 0), 0.016, HomeKit.ROPE, 5)


## Without what hangs on its rope, which goes from one post to the other. Home.rest_of turns it away from the rope.
static func _basket_post_up(m: MeshKit) -> void:
	_post(m, "basket_post")


# --- What hangs on the rope -------------------------------------------------------------------------------------------


## What one rides in, hanging from nothing at all, for somebody who looks towards +z.
static func ride(id: String) -> ArrayMesh:
	var m := MeshKit.new(12)
	if id == RopePosts.BASKET:
		_basket(m, Vector3.ZERO)
	else:
		_seat(m, Vector3.ZERO)
	return m.mesh()


## The small wheel that runs along the rope.
static func runner() -> ArrayMesh:
	var m := MeshKit.new(3)
	m.stuff = "smooth"
	m.tube([Vector3(-0.030, 0.045, 0), Vector3(-0.010, 0.045, 0), Vector3(0.010, 0.045, 0), Vector3(0.030, 0.045, 0)], [0.062, 0.044, 0.044, 0.062], HomeKit.CLAY, 12, 3)
	m.stuff = ""
	for s: float in [-1.0, 1.0]:
		m.stick(Vector3(s * 0.040, 0.06, 0), Vector3(s * 0.012, -0.07, 0), 0.012, HomeKit.IRON, 5)
	return m.mesh()


## A plank on two ropes, under a yoke that keeps them apart.
static func _seat(m: MeshKit, at: Vector3) -> void:
	m.stuff = "wood"
	m.tube([at + Vector3(-0.44, -0.22, 0), at + Vector3(0, -0.17, 0), at + Vector3(0.44, -0.22, 0)], [0.030, 0.036, 0.030], HomeKit.WOOD, 8, 6)
	m.stuff = "rope"
	for s: float in [-1.0, 1.0]:
		m.stick(at + Vector3(s * 0.41, -0.20, 0), at + Vector3(s * 0.41, -SEAT - 0.03, 0), 0.017, HomeKit.ROPE, 6)
		m.ball(at + Vector3(s * 0.41, -SEAT - 0.05, 0), Vector3(0.036, 0.030, 0.036), HomeKit.ROPE.darkened(0.06), 7, 5)
		m.stick(at + Vector3(s * 0.38, -0.21, 0), at + Vector3(0, -0.02, 0), 0.012, HomeKit.ROPE, 5)
	m.stuff = "smooth"
	for s: float in [-1.0, 1.0]:
		m.ball(at + Vector3(s * 0.45, -0.22, 0), 0.040, HomeKit.GOLD, 7, 5)
	m.stuff = "wood"
	m.surf(16, 7, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var k := pow(pow(absf(cos(a)), 6.0) + pow(absf(sin(a)), 6.0), -1.0 / 6.0)
		var r: float = [0.0, 0.9, 0.99, 1.0, 1.0, 0.99, 0.9, 0.0][roundi(v * 7)]
		return at + Vector3(cos(a) * k * r * 0.47, -SEAT + [0.022, 0.022, 0.018, 0.010, -0.012, -0.018, -0.022, -0.022][roundi(v * 7)], sin(a) * k * r * 0.155), HomeKit.GOLD.lerp(HomeKit.WOOD, 0.35), true)
	m.stuff = ""


## A round basket under a bow that goes over from side to side, so that nothing is in front of whoever sits in it.
static func _basket(m: MeshKit, at: Vector3) -> void:
	var floor_ := at - Vector3(0, BASKET, 0)
	m.stuff = "wood"
	var bow := [Vector3(-RIM + 0.03, 0.26, 0), Vector3(-0.47, 0.72, 0), Vector3(-0.47, 1.12, 0), Vector3(-0.36, 1.46, 0), Vector3(0, 1.62, 0), Vector3(0.36, 1.46, 0), Vector3(0.47, 1.12, 0), Vector3(0.47, 0.72, 0), Vector3(RIM - 0.03, 0.26, 0)]
	m.tube(bow.map(func(p: Vector3) -> Vector3: return floor_ + p), [0.024, 0.024, 0.023, 0.023, 0.027, 0.023, 0.023, 0.024, 0.024], HomeKit.WOOD, 5, 16)
	m.stuff = "rope"
	m.stick(floor_ + Vector3(0, 1.60, 0), at, 0.016, HomeKit.ROPE, 6)
	HomeKit.binding(m, floor_ + Vector3(0, 1.63, 0), 0.040, 0.06, 2)
	m.stuff = ""
	m.surf(16, 4, func(u: float, v: float) -> Vector3:
		var r := 0.31 + (RIM - 0.32) * v
		return floor_ + Vector3(cos(u * TAU) * r, 0.37 * v, sin(u * TAU) * r),
		func(u: float, v: float, _p: Vector3) -> Color: return WOVEN if (int(u * 16.0) + int(v * 4.0)) % 2 == 0 else DARK_WOVEN, true)
	m.tube([floor_ - Vector3(0, 0.02, 0), floor_ + Vector3(0, 0.02, 0)], [0.30, 0.32], DARK_WOVEN, 11, 1)
	for i in 10:  # The rim, bound round and round.
		var a := i * TAU / 10.0
		var b := (i + 1) * TAU / 10.0
		m.stick(floor_ + Vector3(cos(a) * RIM, 0.38, sin(a) * RIM), floor_ + Vector3(cos(b) * RIM, 0.38, sin(b) * RIM), 0.026, HomeKit.SEA if i % 3 == 0 else WOVEN.darkened(0.05), 4)
	m.ball(floor_ + Vector3(0, 0.05, 0), Vector3(0.28, 0.07, 0.28), HomeKit.CORAL, 8, 4)  # A cushion.
