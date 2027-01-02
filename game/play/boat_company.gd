class_name BoatCompany
extends RefCounted
## Friends in the sailing boat (play/pastimes/sailing.gd). There is one boat with room for three, and everybody's phone has its
## own copy of it. Whoever got in first has the helm: their phone says where the boat is, ten times a second. Anybody may
## touch the water, and then asks the helm to go there. When the helm goes home, the next one has it, from where the boat is.
## Everybody has a line of their own. The boat lies still for as long as somebody's is out.
##   sure:    {g, l, z, f}    what I am at, my turn (a lower one got in before me), whether I have been still for long, and who is in my hands
##            {go: [round, off]}    please go there
##            {v, s}          the helm: this one comes up beside us, on that side
##            {t}             I touched whoever is beside us
##            {j}, {u}, {o}, {p}    what floats past (play/boat_finds.gd)
##   unsure:  {a, r, h, s, x, y}    the helm: where the boat is, which way it points, how fast, and where it goes

const MOST := 3
const TELLS := 0.1
const AGAIN := 1.5
const FAR := 7.0  ## Metres off from where it was: the view melts over there.

var game: Node
var boat: Pastime
var people := {}  ## id to {g, l, z, line, heard}.
var lot := 0.0
var placed := false  ## Whether the helm has said where the boat is.
var _at := {}
var _tell_in := 0.0
var _again_in := 0.0


func _init(of: Pastime) -> void:
	boat = of
	game = of.game


# --- Who sits where ---------------------------------------------------------------------------------------------------


## In the order they got in. "me" is the player.
func aboard() -> Array:
	var out := people.keys().filter(func(id: String) -> bool: return people[id].heard)
	if boat.on:
		out.append("me")
	out.sort_custom(func(a: String, b: String) -> bool: return _lot(a) < _lot(b) or _lot(a) == _lot(b) and a < b)
	return out


func _lot(id: String) -> float:
	return lot if id == "me" else float(people[id].l)


func helm() -> String:
	var all := aboard()
	return all[0] if not all.is_empty() else ""


func is_mine() -> bool:
	return helm() == "me"


## Which seat is somebody's: 0 is the helm's, and -1 is none.
func seat_of(id: String) -> int:
	var at := aboard().find(id)
	return at if at < MOST else -1


func has_room() -> bool:
	return people.size() + int(boat.on) < MOST


## I get in, behind whoever is there.
func get_in() -> void:
	lot = 0.0
	for id: String in people:
		lot = maxf(lot, floorf(people[id].l) + 1.0)
	lot += randf() * 0.9
	_again_in = 0.0


## Whoever has a line out and is still watching it, but for `but`, or "".
func fishes(but := "") -> String:
	for id: String in people:
		if id != but and people[id].g in [boat.CASTING, boat.OUT, boat.LANDING] and not people[id].z:
			return id
	return ""


func has_lines() -> bool:
	return people.values().any(func(f: Dictionary) -> bool: return f.g in [boat.CASTING, boat.OUT, boat.LANDING])


## Whoever has a great one at the side, for whom another pair of hands is welcome.
func wants_hands() -> String:
	for id: String in people:
		if people[id].line and people[id].line.is_great() and people[id].g == boat.HELD:
			return id
	return ""


# --- Said and heard ---------------------------------------------------------------------------------------------------


func tell() -> void:
	_again_in = AGAIN
	boat.share({"g": boat.stage, "l": snappedf(lot, 0.001), "z": boat._idle > boat.HANDS_OFF, "f": [boat.held.id, boat.held.cm] if not boat.held.is_empty() else []})


func tell_on(dt: float) -> void:
	_again_in -= dt
	_tell_in -= dt
	if _again_in <= 0.0:
		tell()
	if _tell_in <= 0.0 and is_mine():
		_tell_in = TELLS
		boat.share({"a": snappedf(boat._a, 0.0005), "r": snappedf(boat._r, 0.01), "h": snappedf(boat._heading, 0.01), "s": snappedf(boat._speed, 0.01), "x": snappedf(boat._to.x, 0.001), "y": snappedf(boat._to.y, 0.01)}, false)


func came(id: String) -> void:
	people[id] = {"g": boat.FREE, "l": 0.0, "z": false, "line": null, "heard": false}
	if boat.on:
		tell()


func went(id: String) -> void:
	if not people.has(id):
		return
	if people[id].line:
		people[id].line.queue_free()
	people.erase(id)
	if people.is_empty() and not boat.on:
		placed = false
		_at = {}
	if game.together.company.people.has(id):
		var guest: Company.Guest = game.together.company.people[id]
		guest.walker.strides = false
		if is_instance_valid(guest.person):
			guest.person.action = ""
			guest.person.basis = Basis(Vector3.UP, guest.person.rotation.y).scaled(Vector3.ONE * 0.95)


func heard(id: String, with: Dictionary) -> void:
	if not people.has(id):
		return
	var f: Dictionary = people[id]
	if with.has("go"):
		var to: Variant = with.go
		if to is Array and to.size() == 2 and is_mine() and Friends.is_number(to[0]) and Friends.is_number(to[1]):
			boat.asked_to_go(id, Friends.number(to[0]), Friends.number(to[1]))
	elif with.has("j"):
		if helm() == id and boat.finds and with.j is Array and with.j.size() == 4:
			var r := Friends.number(with.j[3])
			boat.finds.comes(clampi(Friends.whole(with.j[0]), 0, 100000), Friends.whole(with.j[1]), clampf(Friends.number(with.j[2]), -boat.ROUND, boat.ROUND), clampf(r, boat.NEAR - 2.0, boat.SAILS + 14.0))
	elif with.has("u") or with.has("o") or with.has("p"):
		var what := "u" if with.has("u") else "o" if with.has("o") else "p"
		boat.did(what, Friends.whole(with[what]), id)
	elif with.has("t"):
		if boat.visitors:
			boat.visitors.answer()
	elif with.has("v"):
		if helm() == id and with.v is String and boat.visitors:
			boat.visitors.come(with.v, 1.0 if Friends.number(with.get("s")) >= 0.0 else -1.0)
	elif with.has("a"):
		if helm() == id:
			_at = {"a": clampf(Friends.number(with.a), -boat.ROUND, boat.ROUND), "r": clampf(Friends.number(with.get("r")), boat.NEAR, boat.SAILS + 8.0), "h": wrapf(Friends.number(with.get("h")), -PI, PI), "s": clampf(Friends.number(with.get("s")), 0.0, boat.SAILING),
				"to": Vector2(clampf(Friends.number(with.get("x")), -boat.ROUND, boat.ROUND), clampf(Friends.number(with.get("y")), boat.NEAR, boat.SAILS + 8.0))}
	elif with.has("g"):
		f.g = clampi(Friends.whole(with.g), boat.FREE, boat.HELD)
		f.l = clampf(Friends.number(with.get("l")), 0.0, 1000.0)
		f.z = with.get("z") is bool and with.z
		f.heard = true
		var fish := {}
		var said: Variant = with.get("f")
		if f.g in [boat.LANDING, boat.HELD] and said is Array and said.size() == 2 and said[0] is String and said[0] in Fishing.all():
			fish = {"id": said[0], "cm": clampf(Friends.number(said[1]), 1.0, 1.3 * Fishing.longest(said[0]))}
		f.fish = fish


## Follows the helm. Returns false while nobody has said where the boat is.
func follow(dt: float) -> bool:
	if _at.is_empty():
		return placed
	var off: float = Vector2((_at.a - boat._a) * boat._r, _at.r - boat._r).length()
	if not placed or off > FAR:
		if placed and boat.on:
			game.view.blink()
		boat._a = _at.a
		boat._r = _at.r
		boat._heading = _at.h
		placed = true
	var k := 1.0 - exp(-dt * 8.0)
	boat._a = lerpf(boat._a, _at.a, k)
	boat._r = lerpf(boat._r, _at.r, k)
	boat._heading = lerp_angle(boat._heading, _at.h, k)
	boat._speed = lerpf(boat._speed, _at.s, k)
	boat._to = _at.to
	return true


## Where a friend sits and what they do, over what their figure would do by itself.
func beside(id: String, guest: Company.Guest, dt: float) -> void:
	if not people.has(id) or not placed or not is_instance_valid(boat._root):
		return
	var f: Dictionary = people[id]
	var seat := seat_of(id)
	if not f.heard or seat < 0:
		return
	if f.line == null:
		f.line = BoatLine.new(game.look)
		boat._root.add_child(f.line)
	f.line.catch_one(f.get("fish", {}))
	guest.walker.strides = false
	var busy: bool = f.g != boat.FREE
	var at: Vector3 = boat.seat_at(seat, busy)
	var turn: float = boat._way() if busy else boat.faces(seat)
	var person: PersonModel = guest.person
	var was: float = f.get("turn", turn)
	f.turn = lerp_angle(was, turn, 1.0 - exp(-dt * 6.0))
	f.at = (f.get("at", boat._boat.transform.affine_inverse() * at) as Vector3).lerp(boat._boat.transform.affine_inverse() * at, 1.0 - exp(-dt * 4.0))
	person.action = "sit"
	person.global_transform = Transform3D(Basis(Vector3.UP, f.turn).scaled(Vector3.ONE * 0.95), boat._boat.transform * f.at)
	var over: Vector3 = boat.float_by(seat)
	var lap: Vector3 = at + boat._towards(boat._way()) * 0.42 + Vector3(0, 0.74, 0)
	if f.line.is_great():
		lap = boat.here() + boat._towards(boat._way()) * (0.95 + float(f.line.fish.cm) * 0.0012) + Vector3(0, 0.05, 0)
	boat.pose(person, seat, f.g, f.line.is_great())
	f.line.draw(dt, f.g, person.hand(1.0), over, lap, boat._way(), boat._clock, game.view.still)
	if busy:
		person.look_at_point(f.line.sight(), 0.4)
