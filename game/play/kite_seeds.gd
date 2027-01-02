class_name KiteSeeds
extends Node3D
## The seeds that drift past the kite (play/pastimes/kite.gd), in the space of its landing. A touch brings one into the basket
## on the swing, and what is in the basket belongs to everybody up there: each takes all of it home. Every few there is a whole
## seed head. One person's touch holds it, and it takes somebody else to shake it: then it flies apart into four.
## Nothing has to be caught. What isn't drifts on, more always come, and a head that somebody holds shakes itself in the end.
##
## Where each is follows from its number and how long they have been up, so phones only tell each other what was done:
## {c: caught}, {h: held}, {b: shaken}, each with the number. A head has a multiple of 5, and its four the numbers after it.

const Models := preload("res://look/models/kite_models.gd")
const Flight := preload("res://play/kite_flight.gd")
const FIRST := 15.0  ## Seconds after setting off.
const EVERY := 6.5
const CROSSES := 13.0  ## Seconds from one side of the view to the other.
const HEADS := 4  ## Every fourth is a head.
const MOST := 10  ## That fit in the basket.
const FLIES := 0.8  ## Seconds into the basket.
const HOLDS := 10.0  ## Until a head that is held shakes itself.
const BITS := 9.0  ## Seconds that its four are about.
const SHOWN := 24
const AT_HOLD := Vector3(1.5, -1.1, 3.0)
const BY_LAND := ["paper_daisy", "silver_grass", "coast_rosemary", "paper_daisy", "banksia"]
const BY_SEA := ["sea_daisy", "pigface", "beach_glory", "sea_daisy"]
const AT_NIGHT := ["moonflower", "silver_grass"]
const COLOURS := {"paper_daisy": "fff6dc", "silver_grass": "d5e4f0", "banksia": "ff9a4a", "coast_rosemary": "8fa8f0", "sea_daisy": "ffd83a", "pigface": "ff7ab8", "beach_glory": "a07ae8", "moonflower": "ffffff", "sky_daisy": "6fc4ff"}  ## Clear enough to be seen against land and sea.
const RARE := "sky_daisy"  ## Out of a head, once they have been up for a while.
const RARE_FROM := 11  ## The first number that may be one.

var basket := []  ## Ids of plants.
var _caught := {}  ## Number to when.
var _held := {}  ## Number to {t, by}.
var _shaken := {}  ## Number to {t, at}.
var _many: MultiMesh
var _t := 0.0
var _seed := 0
var _night := false
var _clock := 0.0


func _init(look: Look, seed_: int, night: bool) -> void:
	_seed = seed_
	_night = night
	_many = MultiMesh.new()
	_many.transform_format = MultiMesh.TRANSFORM_3D
	_many.use_colors = true
	_many.mesh = Models.seed_puff()
	_many.instance_count = SHOWN
	_many.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = _many
	node.material_override = look.paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-200, -20, -200), Vector3(400, 120, 400))
	add_child(node)


static func is_head(n: int) -> bool:
	return n % 5 == 0 and n / 5 % HEADS == HEADS - 1


func _chance(n: int, of: int) -> float:
	return (absi(hash("%d %d %d" % [_seed, n, of])) % 1000) / 1000.0


func _born(i: int) -> float:
	return FIRST + EVERY * i + 2.5 * _chance(i, 0)


## What grows from it. Over the sea they come from the beaches, and over land from the hills.
func plant_of(n: int) -> String:
	var i := n / 5
	if i >= RARE_FROM and is_head(i * 5) and n % 5 == 1:
		return RARE
	var all: Array = AT_NIGHT if _night and _chance(i, 1) < 0.5 else BY_LAND if cos(Flight.angle(_born(i))) > -0.1 else BY_SEA
	return all[int(_chance(i, 2) * all.size())]


## Sideways to the right of the view, up, and in towards the middle, to a place.
static func _near(t: float, off: Vector3) -> Vector3:
	var a := Flight.angle(t)
	return Flight.at(t) - Flight.outward(a + PI * 0.5) * off.x + Vector3(0, off.y, 0) - Flight.outward(a) * off.z


## Where one is before anybody catches it, or INF when it isn't there.
func at(n: int, t: float) -> Vector3:
	var i := n / 5
	if n % 5 == 0:
		if _shaken.has(n):
			return Vector3.INF
		var u := (t - _born(i)) / CROSSES
		var drifts := Vector3(lerpf(-5.2, 5.2, u), lerpf(-2.3, 0.7, _chance(i, 3)) + 0.8 * u + 0.25 * sin(t * 0.9 + i), lerpf(1.6, 4.2, _chance(i, 4)))
		if _held.has(n):
			return _near(t, drifts.lerp(AT_HOLD + Vector3(0.1 * sin(t * 1.3), 0.12 * sin(t * 1.9), 0), smoothstep(0.0, 1.2, t - _held[n].t)))
		return _near(t, drifts) if u > 0.0 and u < 1.0 else Vector3.INF
	var whole := i * 5
	if not _shaken.has(whole):
		return Vector3.INF
	var since: float = t - _shaken[whole].t
	if since < 0.0 or since > BITS:
		return Vector3.INF
	var way := TAU * (n % 5) / 4.0 + 0.6
	var bursts := 1.0 - exp(-since * 1.6)
	return _near(t, (_shaken[whole].off as Vector3) + Vector3(cos(way) * 1.25, sin(way) * 0.95, 0.3 * sin(way * 2.0)) * bursts + Vector3(0.28 * since, 0.1 * sin(since * 1.4 + n), 0))


## All that can be touched now.
func about(t: float) -> Array:
	var out := []
	var newest := int((t - FIRST) / EVERY) + 1
	for i in range(maxi(newest - 8, 0), maxi(newest, 0)):
		for n in range(i * 5, i * 5 + (5 if is_head(i * 5) else 1)):
			if not _caught.has(n) and at(n, t).is_finite():
				out.append(n)
	return out


func is_held(n: int) -> bool:
	return _held.has(n)


func holder(n: int) -> String:
	return _held[n].by if _held.has(n) else ""


## Something that the player or a friend did. Returns whether it could be done.
func do(what: String, n: int, by: String) -> bool:
	if n not in about(_t):
		return false
	match what:
		"h":
			if not is_head(n) or _held.has(n):
				return false
			_held[n] = {"t": _t, "by": by}
		"b":
			if not is_head(n) or not _held.has(n):
				return false
			_shaken[n] = {"t": _t, "off": AT_HOLD}
		"c":
			if is_head(n):
				return false
			_caught[n] = {"t": _t, "at": at(n, _t)}
			if basket.size() < MOST:
				basket.append(plant_of(n))
		_:
			return false
	return true


func is_full() -> bool:
	return basket.size() >= MOST


## `to` is the basket, in the same space. Returns the numbers of the heads that shook themselves.
func step(dt: float, t: float, to: Vector3, calm: bool) -> Array:
	_t = t
	_clock += dt
	var gave_up := []
	for n: int in _held:
		if not _shaken.has(n) and t - _held[n].t > HOLDS:
			gave_up.append(n)
	for n: int in gave_up:
		_shaken[n] = {"t": t, "off": AT_HOLD}
	var k := 0
	for n: int in about(t):
		if k < SHOWN:
			var size := 1.0
			if is_head(n):
				size = 2.3 + (0.1 * sin(_clock * 7.0) if _held.has(n) and not calm else 0.0)
			_lay(k, at(n, t), 1.5 * size * (0.6 + 0.4 * _fades(n, t)), n)
			k += 1
	for n: int in _caught.keys():
		var u: float = (t - _caught[n].t) / FLIES
		if u < 0.0 or u > 1.0:
			if u > 3.0 or u < -3.0:
				_caught[n].t = -1e6
			continue
		if k < SHOWN:
			var e := u * u * (3.0 - 2.0 * u)
			_lay(k, (_caught[n].at as Vector3).lerp(to, e) + Vector3(0, 0.9 * sin(PI * u), 0), lerpf(1.5, 0.5, u), n)
			k += 1
	_many.visible_instance_count = k
	return gave_up


func _fades(n: int, t: float) -> float:
	return smoothstep(0.0, 1.0, t - _born(n / 5)) if n % 5 == 0 else smoothstep(0.0, 0.3, t - _shaken[n / 5 * 5].t)


func _lay(k: int, where: Vector3, size: float, n: int) -> void:
	_many.set_instance_transform(k, Transform3D(Basis(Vector3.UP, _clock * 0.5 + n) * Basis(Vector3.BACK, 0.22 * sin(_clock * 1.1 + n)) * Basis.from_scale(Vector3.ONE * size), where))
	_many.set_instance_color(k, colour(plant_of(n)))


static func colour(id: String) -> Color:
	return Color(COLOURS.get(id, "fff6dc"))
