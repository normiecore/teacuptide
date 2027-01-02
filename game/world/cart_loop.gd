class_name CartLoop
extends RefCounted
## The sandy loop the crab carts go round, on the level ground past the left end of Long Sand. Where it runs, and how far
## along it anything is. Everything is in the island's own space, which is the world's. `s` is metres along it and goes round
## and round, and `u` metres from the middle, to the right of whoever drives above 0. What stands beside it is in
## world/cart_side.gd. The longer road there may be one day is another list of CORNERS.

const PLACE := "long_sand"
const STANDS := Vector3(-9.7, 0, 0.8)  ## Where the cart is on the beach, in the space of Long Sand: behind where an iceberg comes to lie (world/berg.gd).
const GAP := 0.5
const HALF := 1.9  ## Half as wide as it is.
const START := 53.0  ## Where the cart waits,
const STALL := 123.0  ## and where it is unloaded.
const COUNTER := 129.5  ## The stall itself, a little further on, so that it is in sight.
## In the space of Long Sand: across, and towards the sea.
const CORNERS := [[-15.6, -8.82], [-17.28, -14.14], [-22.04, -18.62], [-32.12, -20.3], [-42.62, -20.86], [-51.02, -22.82], [-58.72, -25.06], [-64.32, -24.5],
	[-67.12, -20.86], [-65.72, -16.66], [-60.96, -14.7], [-54.52, -15.26], [-47.52, -15.54], [-38.56, -13.02], [-30.16, -9.1], [-24.42, -4.48], [-19.8, -2.1], [-16.44, -4.06]]

static var _flat := PackedVector3Array()  ## Without heights, for whoever only asks what lies near it.
static var _line := PackedVector3Array()
static var _bends := PackedFloat32Array()
static var _land := {}


static func _course() -> PackedVector3Array:
	if not _flat.is_empty():
		return _flat
	var to := Island.landing(PLACE)
	var n := CORNERS.size()
	var fine := PackedVector3Array()
	for i in n:
		var near: Array = [posmod(i - 1, n), i, (i + 1) % n, (i + 2) % n].map(func(k: int) -> Vector3: return to * Vector3(CORNERS[k][0], 0, CORNERS[k][1]))
		for k in 40:
			fine.append((near[1] as Vector3).cubic_interpolate(near[2], near[0], near[3], k / 40.0))
	var all := 0.0
	for k in fine.size():
		all += fine[k].distance_to(fine[(k + 1) % fine.size()])
	var step := all / roundi(all / GAP)  # So that it closes.
	var left := 0.0
	for k in fine.size():
		var next := fine[(k + 1) % fine.size()]
		var d := fine[k].distance_to(next)
		while left < d and _flat.size() < roundi(all / GAP):
			_flat.append(fine[k].lerp(next, left / d))
			left += step
		left -= d
	return _flat


static func long() -> float:
	return _course().size() * GAP


## Once, before anything is laid along it.
static func read(island: Node3D) -> void:
	if not _line.is_empty():
		return
	_land = CoastPath.land_near(island, _course())
	_line = _course().duplicate()
	var n := _line.size()
	for i in n:
		var over := _level(i) * HALF
		_line[i].y = maxf(ground(_line[i]), maxf(ground(_line[i] + over), ground(_line[i] - over))) + 0.05
	for turn in 12:
		var was := _line.duplicate()
		for i in n:
			_line[i].y = maxf((was[posmod(i - 1, n)].y + was[i].y + was[(i + 1) % n].y) / 3.0, was[i].y - 0.02)
	_bends.resize(n)
	for i in n:
		_bends[i] = wrapf(way(i * GAP + 0.5) - way(i * GAP - 0.5), -PI, PI)


static func _level(i: int) -> Vector3:
	var n := _course().size()
	var d := _flat[(i + 1) % n] - _flat[posmod(i - 1, n)]
	return Vector3(-d.z, 0, d.x).normalized()


static func ground(p: Vector3) -> float:
	return CoastPath.ground_of(_land, p)


static func at(s: float, u := 0.0) -> Vector3:
	var points := _line if not _line.is_empty() else _course()
	var k := fposmod(s / GAP, points.size())
	var i := int(k)
	var p := points[i].lerp(points[(i + 1) % points.size()], k - i)
	return p + across(s) * u if u != 0.0 else p


## Level, and one long: the way it goes just there,
static func ahead(s: float) -> Vector3:
	var d := at(s + 0.75) - at(s - 0.75)
	return Vector3(d.x, 0, d.z).normalized()


## and to the right of it.
static func across(s: float) -> Vector3:
	var d := ahead(s)
	return Vector3(-d.z, 0, d.x)


## The foot of something beside it, on the ground.
static func beside(s: float, u: float) -> Vector3:
	var p := at(s, u)
	p.y = ground(p) if absf(u) > HALF else p.y
	return p


## The middle of so many metres of it.
static func about(s: float, wide: float) -> Vector3:
	var sum := Vector3.ZERO
	var n := int(wide / GAP)
	for k in range(-n, n + 1):
		sum += at(s + k * GAP)
	return sum / (n * 2 + 1)


## Which way it goes there, evened out over some metres. The view turns by this and by nothing else.
static func way(s: float) -> float:
	var d := about(s + 3.5, 4.5) - about(s - 3.5, 4.5)
	return atan2(d.x, d.z)


## How quickly it bends there, in radians a metre, towards the left above 0.
static func bend(s: float) -> float:
	var k := fposmod(s / GAP, _bends.size())
	return lerpf(_bends[int(k)], _bends[(int(k) + 1) % _bends.size()], k - int(k))


## Whether it comes within so many metres of this.
static func passes(p: Vector3, far: float) -> bool:
	var points := _course()
	var i := 0
	while i < points.size():
		var away := Vector2(points[i].x - p.x, points[i].z - p.z).length()
		if away < far:
			return true
		i += maxi(1, floori((away - far) / GAP))
	return false
