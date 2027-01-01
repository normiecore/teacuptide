class_name QuietViews
extends RefCounted
## Where the picture goes while somebody rests: low, with a horizon if there is one, never through a leg or a roof, and
## never twice the same in a row. Each view is a frame for View.frame(), plus:
##   at     what it looks at: a Callable, because crabs walk and people breathe
##   drift  how fast it wanders round, in radians a second. Under a degree, so that few pictures a second are enough.
##   far    less haze, for looking along the coast
##   near   close enough to where the garden is usually seen from to swing back there

const DRIFT := 0.009
const LAND := 190.0  ## Metres a look along the coast goes before it no longer matters what is there.

var quiet: Node
var _lately: Array[String] = []
var _boxes: Array[AABB] = []
var _into: Array[Transform3D] = []


func _init(of: Node) -> void:
	quiet = of


func focus(view: Dictionary) -> Vector3:
	return view.at.call() if view.at is Callable else view.at


## The one it sinks into first, close to where the view already is.
func first(place: String) -> Dictionary:
	_lately.clear()
	_measure()
	var game: Node = quiet.game
	var now: float = wrapf(game.view.global_rotation.y - _base(), -PI, PI)
	match place:
		"front": return _front(true)
		"crab": return _crab(clampf(now, -1.7, 0.2))
	return _person(now, true)


## Somewhere else, or nothing if there is nowhere better.
func another(place: String, now: Dictionary) -> Dictionary:
	_measure()
	_lately.append(now.get("id", ""))
	if _lately.size() > 3:
		_lately.pop_front()
	var game: Node = quiet.game
	var night: bool = game.light_now() == "night"
	var ways: Array[String] = ["person", "person"]
	match place:
		"seat": ways.append_array(["crab", "face", "water", "animal", "thing", "sky"] + (["sky"] if night else ["animal"]) as Array[String])
		"front": ways = ["front", "seated", "crab", "water", "face", "front"]
		"crab": ways = ["crab", "water", "face", "crab"]
		"shore": ways.append_array(["shoreface", "sky", "low", "animal"] as Array[String])
	ways = ways.filter(func(w: String) -> bool: return w not in _lately or w == "person" and _lately.back() != "person" or place == "crab" and w == "crab")
	ways.shuffle()
	for way in ways:
		var view := make(way)
		if not view.is_empty():
			return view
	return {}


## Whether something has walked into the picture since. Crabs shift their claws.
func is_spoilt(view: Dictionary) -> bool:
	if view.is_empty() or view.get("id", "") in ["crab", "water", "face", "front"]:  # In a full garden there may be nowhere to look from.
		return false
	_measure()
	var game: Node = quiet.game
	var eye: Vector3 = game.view.global_position
	var at := focus(view)
	return not _sees(at, eye, atan2(eye.x - at.x, eye.z - at.z) - _base())


func make(way: String) -> Dictionary:
	match way:
		"person": return _person(randf_range(-PI, PI), false)
		"crab": return _crab(randf_range(-1.6, -0.3))
		"face": return _face()
		"water": return _water()
		"animal": return _animal()
		"thing": return _thing()
		"sky": return _sky()
		"front": return _front(false)
		"seated": return _seated()
		"shoreface": return _shore_face()
		"low": return _low()
	return {}


## From beside the player towards something out there.
func towards(at: Vector3) -> Dictionary:
	_measure()
	var game: Node = quiet.game
	var from: Vector3 = _chest()
	var away := from - at
	var yaw := wrapf(atan2(away.x, away.z) - _base(), -PI, PI)
	if game.mode == game.Mode.LOOKING:
		return {"id": "watch", "at": _crab_middle, "yaw": yaw + 0.25, "pitch": 0.14, "distance": 46.0, "fov": 46.0, "lift": 5.0, "drift": 0.0, "far": true}
	for off: float in [0.35, -0.35, 0.7, -0.7, 0.0, 1.0, -1.0]:
		for pitch: float in [0.16, 0.28, 0.42]:
			if _clear(from, yaw + off, pitch, 9.0):
				return {"id": "watch", "at": _chest, "yaw": yaw + off * 0.8, "pitch": pitch, "distance": 9.0, "fov": 52.0, "lift": 1.6, "drift": 0.0, "far": true}
	return {"id": "watch", "at": _chest, "yaw": yaw, "pitch": 0.5, "distance": 14.0, "fov": 52.0, "lift": 2.0, "drift": 0.0, "far": true}


# --- The views --------------------------------------------------------------------------------------------------------


func _base() -> float:
	var game: Node = quiet.game
	return game.shore.rotation.y if game.shore else game.crab.yaw()


func _chest() -> Vector3:
	return quiet.game.person.global_position + Vector3(0, 0.75, 0)


func _crab_middle() -> Vector3:
	var at: Vector3 = quiet.game.crab.position
	return Vector3(at.x, 7.5, at.z)


func _way() -> float:
	return DRIFT if randf() < 0.5 else -DRIFT


## Low beside the player, with as much sky and distance behind them as there is to be had.
func _person(near_yaw: float, swings: bool) -> Dictionary:
	var game: Node = quiet.game
	var from := _chest()
	var best := {}
	var most := -INF
	for i in 24:
		var yaw := i * TAU / 24.0
		for pitch: float in [0.11, 0.18, 0.30]:
			for distance: float in [6.5, 9.0, 12.0]:
				if not (_clear(from, yaw, pitch, distance) and _clear(from, yaw + 0.22, pitch, distance) and _clear(from, yaw - 0.22, pitch, distance)):
					continue
				var score := minf(_open(from, yaw, pitch, distance), LAND) / LAND * 1.6 - pitch * 1.6 + distance * 0.03
				score += 1.2 * _shows_sun(yaw) - 1.2 * float(_eye_in_the_way(from, yaw, pitch, distance)) + 0.5 * float(_faces(yaw)) + randf() * (0.0 if swings else 1.1)
				score -= absf(wrapf(yaw - near_yaw, -PI, PI)) * (0.9 if swings else 0.15)
				if not swings and quiet._view.has("yaw") and absf(wrapf(yaw - quiet._view.yaw - game.view.turn, -PI, PI)) < 0.8:
					score -= 1.0
				if score > most:
					most = score
					best = {"id": "person", "at": _chest, "yaw": yaw, "pitch": pitch, "distance": distance, "fov": 46.0, "lift": 1.1 + distance * 0.06, "drift": _way(), "near": swings, "far": true}
	return best


## Whether one of the crab's big eyes would be cut off at the edge of the picture.
func _eye_in_the_way(from: Vector3, yaw: float, pitch: float, distance: float) -> bool:
	var game: Node = quiet.game
	var eye := _eye(from, yaw, pitch, distance)
	for i in 2:
		var to: Vector3 = game.crab.eye(i) - eye
		if to.length() < distance * 0.9 and to.normalized().dot((from - eye).normalized()) > 0.80:
			return true
	return false


## Whether the camera sees the player's face rather than their back.
func _faces(yaw: float) -> bool:
	return absf(wrapf(yaw + _base() - quiet.game.person.global_rotation.y, -PI, PI)) < 1.1


## How far into the picture the sun or moon stands, 0 to 1.
func _shows_sun(yaw: float) -> float:
	var game: Node = quiet.game
	var sun: float = game.look.sun_yaw
	return 1.0 - smoothstep(0.08, 0.34, absf(wrapf(yaw + _base() + PI - sun, -PI, PI)))


## All of it, small against the coast. When the sun is low it stands behind.
func _crab(yaw: float) -> Dictionary:
	var game: Node = quiet.game
	var low: bool = game.light_now() != "day"
	if low and randf() < 0.7:
		yaw = wrapf(game.look.sun_yaw - PI - _base() + randf_range(-0.12, 0.12), -PI, PI)
	return {"id": "crab", "at": _crab_middle, "yaw": yaw, "pitch": randf_range(0.08, 0.13), "distance": randf_range(62.0, 80.0), "fov": 48.0, "lift": 9.0 if low else 6.0, "drift": _way() * 0.6, "far": true}


## Its eyes, half shut, from a little below.
func _face() -> Dictionary:
	var game: Node = quiet.game
	return {"id": "face", "at": func() -> Vector3: return game.crab.eyes_position(), "yaw": randf_range(-0.75, 0.3), "pitch": 0.10, "distance": 19.0, "fov": 38.0, "lift": 1.2,
		"drift": _way() * 0.6, "far": true}


## Just over the water, looking up at all of it.
func _water() -> Dictionary:
	var game: Node = quiet.game
	return {"id": "water", "at": func() -> Vector3: return Vector3(game.crab.position.x, 1.7, game.crab.position.z), "yaw": randf_range(-1.25, -0.35), "pitch": 0.03, "distance": 44.0, "fov": 50.0, "lift": 9.0,
		"drift": _way() * 0.8, "far": true}


## Whoever else is at home, close to.
func _animal() -> Dictionary:
	var game: Node = quiet.game
	var ones: Array = game.wildlife.in_sight().map(func(n: Node3D) -> Callable: return _over.bind(n.get_instance_id(), 0.3))
	if game.shore == null:
		for id: String in game.home.animals:
			if game.home.animals[id].is_visible_in_tree():
				ones.append(func() -> Vector3: return game.home.animal_middle(id) if game.home.animals.has(id) else _chest())
	ones.shuffle()
	for at: Callable in ones:
		var yaw := _clear_side(at.call(), 0.2, 5.5)
		if yaw != INF:
			return {"id": "animal", "at": at, "yaw": yaw, "pitch": 0.20, "distance": 5.5, "fov": 36.0, "lift": 0.35, "drift": _way(), "far": true}
	return {}


## A little above something that may be gone by now.
func _over(id: int, high: float) -> Vector3:
	var node := instance_from_id(id) as Node3D
	return node.global_position + Vector3(0, high, 0) if node else _chest()


## Something in the garden: a flower, the washing, a lantern.
func _thing() -> Dictionary:
	var game: Node = quiet.game
	var things: Array = (game.sim.state.home.items + game.sim.state.home.plants).filter(func(t: Dictionary) -> bool:
		return not game.content.is_ground(t.id) and (Sizes.kind(t.id) in ["washing_line", "lantern", "fire_ring", "small_pond", "shell_chime", "water_bowl", "keepsake_shelf"] or t.has("stage") and game.content.plants.has(t.id) and int(t.stage) > 0))
	things.shuffle()
	for thing: Dictionary in things.slice(0, 5):
		var node: Node3D = game.home.things[int(thing.uid)]
		if not node.is_visible_in_tree():
			continue
		var high := 0.9 if Sizes.kind(thing.id) == "washing_line" else (PlantModels.height(thing.id, int(thing.stage)) * 0.6 if thing.has("stage") else 0.5)
		var uid := int(thing.uid)
		var at := func() -> Vector3: return game.home.things[uid].global_position + Vector3(0, high, 0) if game.home.things.has(uid) else _chest()  # What grows is made anew.
		var yaw := _clear_side(at.call(), 0.18, 6.0)
		if yaw != INF:
			return {"id": "thing", "at": at, "yaw": yaw, "pitch": 0.18, "distance": 6.0, "fov": 38.0, "lift": 0.5, "drift": _way(), "far": true}
	return {}


## Up past the player at whatever is overhead.
func _sky() -> Dictionary:
	var from := _chest()
	for i in 12:
		var yaw := randf_range(-PI, PI)
		if _clear(from, yaw, 0.04, 6.0) and _open(from + Vector3(0, 2, 0), yaw, -0.5, 1.0) > 60.0:
			return {"id": "sky", "at": _chest, "yaw": yaw, "pitch": 0.04, "distance": 6.0, "fov": 58.0, "lift": 3.0, "drift": _way(), "far": true}
	return {}


## Between the eyes, along the coast.
func _front(now: bool) -> Dictionary:
	var game: Node = quiet.game
	var where: String = game.travel.going() if game.travel.going() != "" else game.travel.wish()
	var yaw: float = game.view.turn if now else wrapf(game.travel.bearing(where) + randf_range(-0.2, 0.2), -PI, PI)
	var seat: Dictionary = View.SHOTS.prow
	return {"id": "front", "at": func() -> Vector3:
		var crab: CrabModel = game.crab
		return Transform3D(Basis(Vector3.UP, crab.yaw()), Vector3(crab.position.x, 0, crab.position.z)) * Vector3(0, Travel.SEAT.y + 1.08, 4.9),
		"yaw": PI + yaw, "pitch": seat.pitch, "distance": seat.distance, "fov": seat.fov, "lift": seat.lift, "drift": 0.0 if now else _way() * 0.6, "near": now, "far": true}


## Back at whoever sits there, small between two big eyes.
func _seated() -> Dictionary:
	var from := _chest()
	var best := {}
	var most := INF
	for i in 25:
		var yaw := (i - 12) * 0.08
		for distance: float in [8.0, 10.5, 13.0]:
			if absf(yaw) - distance * 0.03 < most and _clear(from, yaw - 0.05, 0.12, distance) and _clear(from, yaw + 0.05, 0.12, distance):
				most = absf(yaw) - distance * 0.03
				best = {"id": "seated", "at": _chest, "yaw": yaw, "pitch": 0.12, "distance": distance, "fov": 42.0, "lift": 1.0, "drift": 0.0, "far": true}
	return best


## The crab's face over the beach, from beside the player.
func _shore_face() -> Dictionary:
	var game: Node = quiet.game
	var to: Vector3 = game.crab.position - _chest()
	var yaw := atan2(-to.x, -to.z) - _base()
	for off: float in [0.35, -0.35, 0.6, -0.6]:
		if _clear(_chest(), yaw + off, 0.10, 6.0):
			return {"id": "shoreface", "at": _chest, "yaw": yaw + off, "pitch": 0.10, "distance": 6.0, "fov": 60.0, "lift": 2.4, "drift": _way() * 0.6, "far": true}
	return {}


## Along the edge of the water.
func _low() -> Dictionary:
	var from := _chest()
	for yaw: float in [1.5, -1.5, 1.2, -1.2, 1.9, -1.9]:
		if _clear(from, yaw, 0.09, 8.0) and _open(from, yaw, 0.09, 8.0) > 50.0:
			return {"id": "low", "at": _chest, "yaw": yaw, "pitch": 0.09, "distance": 8.0, "fov": 48.0, "lift": 1.2, "drift": _way(), "far": true}
	return {}


# --- What is in the way -------------------------------------------------------------------------------------------------


## Everything solid nearby: a box each, and the way into its own space, because a leg's box is only small along the leg.
func _measure() -> void:
	var game: Node = quiet.game
	_boxes.clear()
	_into.clear()
	for part: Array in game.crab.limbs():
		_add(part[0], part[1])
	for i in 2:
		_add(Transform3D(Basis.IDENTITY, game.crab.eye(i)), AABB(-Vector3.ONE, Vector3.ONE * 2.0))
	if game.shore:
		return
	for uid: int in game.here_home().things:
		var node: Node3D = game.here_home().things[uid]
		if not node.is_visible_in_tree():
			continue
		for part: Node in node.get_children():
			if part is MeshInstance3D and part.mesh and part.get_aabb().size.y > 0.25:
				_add(part.global_transform, part.get_aabb())
	for level: String in ["terrace_2", "terrace_3"] + game.here_home()._grounds.keys().filter(func(id: String) -> bool: return id in Grown.GROUND or Grown.is_later(id)):  # Garden or crust, both are solid.
		for part: Rect2i in Content.parts_of(level):
			var b := Home._in_metres(part)
			_add(game.here_home().global_transform, AABB(Vector3(b.position.x - 0.4, 5.0, b.position.y - 0.4), Vector3(b.size.x + 0.8, game.here_home().height_of(level) - 4.8, b.size.y + 0.4)))


func _add(where: Transform3D, box: AABB) -> void:
	_into.append(where.affine_inverse())
	_boxes.append(box)


func _direction(yaw: float, pitch: float) -> Vector3:
	var to := yaw + _base()
	return Vector3(sin(to) * cos(pitch), sin(pitch), cos(to) * cos(pitch))


## Where the camera ends up, which is never closer to the ground than a little over a metre.
func _eye(from: Vector3, yaw: float, pitch: float, distance: float) -> Vector3:
	var eye := from + _direction(yaw, pitch) * distance
	eye.y = maxf(eye.y, _ground(eye) + 1.2)
	return eye


## Whether a camera there sees this point and stands in nothing itself.
func _clear(from: Vector3, yaw: float, pitch: float, distance: float) -> bool:
	var eye := _eye(from, yaw, pitch, distance)
	if eye.y > from.y + sin(pitch) * distance + 1.1:  # Lifted over a slope it would look down on their hat.
		return false
	return _sees(from, eye, yaw)


func _sees(from: Vector3, eye: Vector3, yaw: float) -> bool:
	for i in _boxes.size():
		var box := _boxes[i]
		var a := _into[i] * from
		var b := _into[i] * eye
		if box.grow(0.35).has_point(b):
			return false
		if box.grow(0.3).has_point(a):  # What they sit in or on. It may only be looked at from its open side.
			if not _faces(yaw):
				return false
		elif box.intersects_segment(a, b):
			return false
	if quiet.game.shore:
		var crab: Vector3 = quiet.game.crab.position + Vector3(0, 6, 0)
		if eye.distance_to(crab) < 11.0:  # It shifts about, claws and all.
			return false
		for i in range(1, 9):
			var p := from.lerp(eye, i / 8.0)
			if p.y < _ground(p) + 0.25:
				return false
	return true


## How far a camera there can see past this point before hills or something in the garden end it.
func _open(from: Vector3, yaw: float, pitch: float, distance: float) -> float:
	var eye := _eye(from, yaw, pitch, distance)
	var out := -_direction(yaw, 0.0)
	var game: Node = quiet.game
	for i in _boxes.size():
		var box := _boxes[i]
		var into := _into[i]
		if not box.has_point(into * from) and box.size.length() > 1.6 and box.intersects_ray(into * eye, into.basis * out):
			return maxf(4.0, (into * eye).distance_to(box.get_center()))
	for i in range(1, 24):
		var p := eye + out * i * 8.0
		if game.island.height(p.x, p.z) > p.y + 6.0:
			return i * 8.0
	return LAND


func _ground(at: Vector3) -> float:
	var game: Node = quiet.game
	if game.shore:
		var p: Vector3 = game.shore.to_local(at)
		var h := Shore.tile_height(game.shore.place, Vector2i(roundi(p.x + 7.5), roundi(p.z + 7.5)))
		return maxf(h, 0.0) if h > -3.0 else maxf(0.0, game.island.height(at.x, at.z))
	return game.home.height_of("terrace_1") if game.home.to_local(at).length() < 13.0 and _over_home(at) else 0.0


func _over_home(at: Vector3) -> bool:
	var p: Vector3 = quiet.game.home.to_local(at)
	return absf(p.x) < 4.2 and p.z < 4.9 and p.z > -9.0


## A side it can be seen from with something far away behind it, or INF.
func _clear_side(at: Vector3, pitch: float, distance: float) -> float:
	var best := INF
	var most := 0.0
	for i in 16:
		var yaw := i * TAU / 16.0
		if _clear(at, yaw, pitch, distance) and _clear(at, yaw + 0.2, pitch, distance) and _clear(at, yaw - 0.2, pitch, distance):
			var score := _open(at, yaw, pitch, distance) / LAND + 0.6 * _shows_sun(yaw) + randf() * 0.5
			if score > most:
				most = score
				best = yaw
	return best
