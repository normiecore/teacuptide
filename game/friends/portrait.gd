class_name Portrait
extends VisitPart
## A picture of everybody. Whoever takes out the camera in company asks the others in. Those who step in turn to the camera
## and wave. When it is taken, the phone of everybody who is in it draws the same view for itself, whether they stepped in or
## were caught at something else, so no picture is ever sent.
## What the phones tell each other:
##   picture  {on, eye, to}      I am framing one, seen from here in the garden, and looking there. Or no longer.
##   pose     {on, eye}          I am in one, looking there. Or no longer.
##   snap     {at, q, high, off} It is taken: where the camera was, which way it looked and how much it saw.
## All of these are measured from the ground everybody stands on, and say as `in` which place that is.
##   leans    {by, up}           Host: how far the crab has turned towards what it wants, and how high its eyes are.

const SEE_FOR := 60.0  ## Seconds the words "See the picture" wait.
const WAVES_FOR := 20.0  ## Nobody waves for ever.
const FAR := 120.0  ## Metres from the garden a camera can be.
const TURNED := 1.5  ## Metres the camera goes before the others hear of it again,
const ROUND := 0.5  ## or radians it turns.
const HELD := 0.75  ## Metres from somebody's head that a camera is in their own hands.
const AHEAD := 3.2  ## Metres before such a camera that the others stand,
const WITHIN := 0.25  ## Radians to either side of the middle of the picture where all of somebody is in it, with the lens it opens with.
const ROOMY := 3  ## and how many tiles round there are looked at.
const HEAD := Vector3(0, 1.2, 0)

var lean := 0.0  ## Guest: the host's crab turns, and the garden and everything behind it with it. See away.gd.
var _up := 0.8
var _leans := []  ## Host: what the others were last told of that.
var _framers := {}  ## Who else is framing a picture.
var _eyes := {}  ## Everybody else who faces a camera, and where it is, measured from the ground.
var _looks := {}  ## Where the cameras of the others look, as far off as people stand before them.
var _since := {}  ## When each of them, or "me", began to wave.
var _in := ""  ## Whose picture I am in, or "".
var _spot := Vector2i.ZERO  ## Where I stand for it.
var _told_eye: Variant = null  ## Where the others think my camera is, or null when I have none out.
var _told_to := Vector3.ZERO  ## And where it looks.
var _next_eye := 0.0
var _time := 0.0
var _drawing := false
var _mine := {}  ## The picture I am in and have not looked at yet. It is kept on this phone already.
var _mine_until := 0.0


# --- What the camera asks -----------------------------------------------------------------------------------------


## Whether a picture taken here would have friends in it.
func in_company() -> bool:
	return visit.party != null and (visit.hosting() or visit.away.on()) and visit.others().any(_is_here)


## Whether somebody is where I am. Those in another room, or left behind in the garden, are in no picture of mine.
func _is_here(id: String) -> bool:
	return visit.company.people.has(id) and not visit.company.people[id].down


## What everybody here stands on, and what is told of places is measured from: the garden, or a landing with all behind it.
func _ground() -> Node3D:
	return game.shore if game.shore else game.here_home()


func _place() -> String:
	return game.shore.place if game.shore else "home"


func _middle(tile: Vector2i) -> Vector3:
	return game.shore.at(tile) if game.shore else game.here_home().tile_middle(tile)


func _is_free(tile: Vector2i) -> bool:
	return game.shore.can_walk(tile) if game.shore else game.open_at_home(tile)


## What a card says from here, or [] for the usual words.
func lines() -> Array:
	if in_company():
		return _lines("us", {})
	return _lines("at", {"host": visit._start_name(visit.host_name())}) if _visiting() else []


## At a friend's, whether they are in or out. Not once the visit has ended and the page is about to turn.
func _visiting() -> bool:
	return visit.away.on() and (visit.party != null or not visit.away.pal.is_empty())


func _lines(kind: String, with: Dictionary) -> Array:
	return range(1, 5).map(func(i: int) -> String: return Friends.say_in("portrait", "%s_%d" % [kind, i], with))


## Who is in the picture, from left to right, and when. "" at the player's own home with nobody there.
func under(date: String, lens: Dictionary) -> String:
	if in_company():
		var names := _names_in(lens)
		if not names.is_empty():
			return Friends.listed(names) + "\n" + date
	if not _visiting():
		return ""
	return Friends.say_in("portrait", "home", {"host": visit._start_name(visit.host_name())}) + "\n" + date


## Everybody else in the picture, for the side of the pictures that is about friends.
func friends_in(lens: Dictionary) -> Array:
	return _names_in(lens, false) if in_company() else []


func whose_home() -> String:
	return visit._start_name(visit.host_name()) if _visiting() else ""


func _names_in(lens: Dictionary, me := true) -> Array:
	var found := []
	var bodies := {"me": game.person} if me else {}
	for id: String in visit.others():
		if visit.company.people.has(id) and not visit.company.people[id].down:
			bodies[id] = visit.company.body(id)
	for id: String in bodies:
		if holds_it(lens, bodies[id]):
			continue
		var at := _across(lens, bodies[id].global_transform * HEAD)
		if at.x == clampf(at.x, 0.0, 1.0) and at.y == clampf(at.y, 0.0, 1.0):
			var name: String = str(visit.party.me.get("name", "")) if id == "me" else visit._card(id).name
			found.append([at.x, Friends.name_of(name)])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return found.map(func(f: Array) -> String: return f[1])


## Whether somebody has the camera at their own eyes, and so isn't in the picture.
static func holds_it(lens: Dictionary, person: Node3D) -> bool:
	return (lens.from as Transform3D).origin.distance_to(person.global_transform * HEAD) < HELD


## Where in a picture something is, from 0 to 1 each way. Outside that it isn't in it.
static func _across(lens: Dictionary, world: Vector3) -> Vector2:
	var p: Vector3 = (lens.from as Transform3D).affine_inverse() * world
	if p.z > -0.1:
		return Vector2(-1, -1)
	var high: float = lens.high
	var wide := high * Postcard.WINDOW.size.x / Postcard.WINDOW.size.y
	return (Vector2(p.x, p.y) / -p.z - lens.off) / Vector2(wide, high) + Vector2(0.5, 0.5)


func _am_in(lens: Dictionary) -> bool:
	return Rect2(0, 0, 1, 1).has_point(_across(lens, game.person.global_transform * HEAD))


## Mine has just been taken.
func taken(lens: Dictionary) -> void:
	if not in_company():
		return
	var from: Transform3D = _ground().global_transform.affine_inverse() * lens.from
	var q := from.basis.orthonormalized().get_rotation_quaternion()
	visit.party.tell("snap", {"in": _place(), "at": _short(from.origin), "q": [snappedf(q.x, 0.0001), snappedf(q.y, 0.0001), snappedf(q.z, 0.0001), snappedf(q.w, 0.0001)],
		"high": snappedf(lens.high, 0.0001), "off": [snappedf(lens.off.x, 0.0001), snappedf(lens.off.y, 0.0001)]})


## The first line under the speech button: the same things as the words by the satchel, for whenever they are wanted.
func answers() -> Array:
	var hud: Hud = game.hud
	var out := []
	if not _mine.is_empty():
		out.append(hud._answer(Friends.say_in("portrait", "see"), see))
	for id: String in _framers.keys().filter(_is_here):
		out.append(hud._answer(Friends.say_in("portrait", "in"), join.bind(id)))
		return out
	out.append(hud._answer(Friends.say_in("portrait", "page"), game.postcards.open.bind(true)))
	return out


# --- The visit ----------------------------------------------------------------------------------------------------


func began() -> void:
	lean = 0.0
	_up = 0.8
	_leans = []


func ended() -> void:
	var cards: Postcards = game.postcards
	var goes: bool = (visit.away.on() or visit._turning) and not visit.is_staying()
	if cards.framing and goes:
		cards.close()
	cards.stays = cards.is_open() and goes
	_framers.clear()
	_eyes.clear()
	_looks.clear()
	_since.clear()
	_in = ""
	_told_eye = null
	_forget()


## Through a door, and out of the picture.
func moved_place() -> void:
	_leave_picture()
	_since.clear()


func went(id: String) -> void:
	_framers.erase(id)
	_eyes.erase(id)
	_looks.erase(id)
	_since.erase(id)
	if _in == id:
		_leave_picture()


func step(dt: float) -> void:
	_time += dt
	if not _mine.is_empty() and _time > _mine_until + SEE_FOR:  # Long enough to come across it on the page of words.
		_forget()
	_same_garden()
	_tell_of_mine(dt)
	if _in != "":
		_stay_in()
	for id: String in _eyes:
		if _is_here(id):
			var g: Company.Guest = visit.company.people[id]
			_face(id, g.person, g.walker, _eyes[id], dt)
	if _in != "" and _eyes.has(_in):
		_face("me", game.person, game.walker, _eyes[_in], dt)
	elif _told_eye != null and game.postcards.eyes.before:  # Whoever stands before their own camera is in it, too, and waves again when touched. See Postcards.wave.
		_face("me", game.person, game.walker, _told_eye, dt)


## The same picture on every phone needs the same coast behind the garden, and the crab's eyes in the same place.
func _same_garden() -> void:
	var crab: CrabModel = game.crab
	if not visit.hosting():
		crab.peek = _up
		crab.stare = 0.55
		return
	var now := [snappedf(crab.lean, 0.02), snappedf(crab.peek, 0.1)]
	if now != _leans and game.mode == game.Mode.HOME:
		_leans = now
		visit.party.tell("leans", {"by": now[0], "up": now[1]})


## The others hear when I begin to frame a picture, when I am done, and when I have gone round to the other side.
func _tell_of_mine(dt: float) -> void:
	_next_eye -= dt
	if not game.postcards.framing or not in_company():
		if _told_eye != null:
			_told_eye = null
			_since.erase("me")
			visit.party.tell("picture", {"on": false})
		return
	var eye := _eye()
	var to := eye + _ground().global_basis.inverse() * (game.postcards.eyes.way() as Vector3) * AHEAD
	if _told_eye == null or _next_eye <= 0.0 and (eye.distance_to(_told_eye) > TURNED or (to - eye).angle_to(_told_to - (_told_eye as Vector3)) > ROUND):
		_next_eye = 1.0
		_told_eye = eye
		_told_to = to
		_leave_picture()
		visit.party.tell("picture", {"on": true, "in": _place(), "eye": _short(eye), "to": _short(to)})
		visit._stood = "again"  # They think I face where I faced before.


func _eye() -> Vector3:
	return _ground().global_transform.affine_inverse() * game.view.global_position


static func _short(p: Vector3) -> Array:
	return [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)]


## Somebody in a picture faces the camera and waves, sitting or standing. Every phone does this for everybody it shows.
func _face(id: String, person: PersonModel, walker: Walker, eye: Vector3, dt: float) -> void:
	if not _turn(person, walker, eye, dt):
		return
	var since: float = _since.get_or_add(id, _time)
	if person.gesture == "" and _time - since < WAVES_FOR:
		person.play("wave")


## True once they stand, or sit, where they can wave.
func _turn(person: PersonModel, walker: Walker, eye: Vector3, dt: float) -> bool:
	if walker.is_walking() or not walker._hop.is_empty():
		return false
	if person.action in Company.SITS:
		return true
	if person.action not in ["", "wave"]:
		return false
	var d := eye - person.position
	person.rotation.y = lerp_angle(person.rotation.y, atan2(d.x, d.z), 1.0 - exp(-dt * 7.0))
	return true


# --- What the others say ------------------------------------------------------------------------------------------


func told(id: String, what: String, with: Dictionary) -> bool:
	if what in ["picture", "pose", "snap"] and with.has("in") and not (with["in"] is String and with["in"] == _place()):
		with = {}  # They are somewhere else, and so have put theirs away for whoever is here.
	match what:
		"hi":  # Somebody new, or back after a moment out of reach, hears whether I frame a picture or am in one. The rest is said by together.gd.
			if visit.hosting() and not _leans.is_empty():
				visit.party.tell("leans", {"by": _leans[0], "up": _leans[1]}, id)
			visit.party.tell("picture", {"on": true, "in": _place(), "eye": _short(_told_eye), "to": _short(_told_to)} if _told_eye != null else {"on": false}, id)
			visit.party.tell("pose", {"on": true, "in": _place(), "eye": _short(_eyes[_in])} if _in != "" else {"on": false}, id)
			return false
		"picture":
			_picture(id, with)
		"pose":
			if not Friends.yes(with.get("on")):
				if not _framers.has(id):
					_stop_facing(id)
			elif visit.party.may(id, "pose", 6.0, 1.0) and _point(with.get("eye")) != null:
				_eyes[id] = _point(with.eye)
		"snap":
			var lens := _lens(with)
			if not lens.is_empty() and _is_here(id) and (id == _in or _am_in(lens)) and visit.party.may(id, "snap", 2.0, 0.1):
				_draw_mine(id, lens)
		"leans":
			if id == visit.party.host:
				lean = clampf(Friends.number(with.get("by")), -0.5, 0.5)
				_up = clampf(Friends.number(with.get("up")), 0.0, 1.0)
		_:
			return false
	return true


func _picture(id: String, with: Dictionary) -> void:
	var eye: Variant = _point(with.get("eye"))
	if not Friends.yes(with.get("on")) or eye == null:
		_framers.erase(id)
		_stop_facing(id)
		if _in == id:
			_leave_picture()
		return
	var fresh := not _framers.has(id)
	if not visit.party.may(id, "picture", 6.0, 1.0):
		return
	_framers[id] = true
	_eyes[id] = eye
	_looks[id] = _point(with.get("to"))
	if _in == id:
		visit.party.tell("pose", {"on": true, "in": _place(), "eye": _short(eye)})
	if not fresh or not _is_here(id) or not visit.party.may(id, "asks us in", 3.0, 0.1):
		return
	var name := visit.called(id)
	if visit.hosting() and not game.sim.seen("friends_picture"):
		game.sim.mark_seen("friends_picture")
		game.hud.say(Friends.say_in("portrait", "may_keep"), 5.0)
	else:
		game.hud.say(visit._start_name(Friends.say_in("portrait", "taking", {"name": name})), 4.0)
	if _can_join():
		visit.answers.offer(id, Friends.say_in("portrait", "in"), join.bind(id), 20.0, true, func() -> bool: return _framers.has(id) and _is_here(id) and _can_join())


func _stop_facing(id: String) -> void:
	_eyes.erase(id)
	_since.erase(id)


## A place measured from the ground, or null.
static func _point(value: Variant) -> Variant:
	if not value is Array or value.size() != 3 or not value.all(Friends.is_number):
		return null
	return Vector3(clampf(value[0], -FAR, FAR), clampf(value[1], -FAR, FAR), clampf(value[2], -FAR, FAR))


## The camera another phone took it with, in this phone's world, or {} if it makes no sense.
func _lens(with: Dictionary) -> Dictionary:
	var at: Variant = _point(with.get("at"))
	var q: Variant = with.get("q")
	var off: Variant = with.get("off")
	if at == null or not q is Array or q.size() != 4 or not q.all(Friends.is_number) or not off is Array or off.size() != 2 or not off.all(Friends.is_number):
		return {}
	var turn := Quaternion(clampf(q[0], -1, 1), clampf(q[1], -1, 1), clampf(q[2], -1, 1), clampf(q[3], -1, 1))
	if turn.length() < 0.5:
		return {}
	return {"from": (_ground().global_transform * Transform3D(Basis(turn.normalized()), at)).orthonormalized(), "high": clampf(Friends.number(with.get("high"), 0.6), 0.05, 3.0),
		"off": Vector2(clampf(off[0], -2, 2), clampf(off[1], -2, 2))}


# --- Being in one -------------------------------------------------------------------------------------------------


func _can_join() -> bool:
	return in_company() and game.mode in [game.Mode.HOME, game.Mode.VISITING, game.Mode.SHORE] and not visit._turning and not game.postcards.is_open()


## Over to whoever is taking it. Somebody sitting or lying down stays comfortable.
func join(id: String) -> void:
	game.hud.close()
	if not _can_join():
		return
	if not _framers.has(id) or not _is_here(id):
		game.hud.say(visit._start_name(Friends.say_in("portrait", "gone", {"name": visit.called(id)})), 3.0)
		return
	_in = id
	_since.erase("me")
	_spot = game.walker.tile
	if game.person.action not in Company.SITS:
		_spot = _place_by(id)
		if _spot != game.walker.tile:
			game.walker.go([_spot] as Array[Vector2i], false)
		else:
			game.walker.stop()  # Whatever they were doing is put down.
	visit.party.tell("pose", {"on": true, "in": _place(), "eye": _short(_eyes[id])})


func _leave_picture() -> void:
	if _in == "":
		return
	_in = ""
	_since.erase("me")
	if visit.party:
		visit.party.tell("pose", {"on": false})


## Anybody can walk away, and then they aren't in it. A step to one side doesn't count.
func _stay_in() -> void:
	var at := visit.company.tile_of("me")
	if maxi(absi(at.x - _spot.x), absi(at.y - _spot.y)) > 2 or not _is_here(_in) or not _can_join():
		_leave_picture()


## A free tile beside whoever takes it, or before them when the camera is in their own hands, where nobody hides anybody from it and
## nothing tall is in the way.
func _place_by(id: String) -> Vector2i:
	var eye: Vector3 = _eyes[id]
	var by := visit.company.tile_of(id)
	var theirs := by
	var ahead := Vector3.ZERO
	if _looks.get(id) != null and Vector2(eye.x - _middle(by).x, eye.z - _middle(by).z).length() < HELD:
		ahead = _looks[id] - eye
		by = _tile_near(_middle(by) + Vector3(ahead.x, 0, ahead.z).normalized() * AHEAD)
	var taken := visit.company.tiles()
	var best := game.walker.tile as Vector2i
	var least := INF
	for x in range(-ROOMY, ROOMY + 1):
		for y in range(-ROOMY, ROOMY + 1):
			var tile := by + Vector2i(x, y)
			if tile == theirs or taken.has(tile) or not _is_free(tile):
				continue
			var here := _middle(tile)
			var cost := here.distance_to(_middle(by)) * (1.0 if by == theirs else 2.0) + 0.05 * here.distance_to(game.person.position)
			for other: Vector2i in taken:
				cost += 6.0 * clampf(1.0 - _beside(here, _middle(other), eye) / 0.9, 0.0, 1.0)
			cost += 3.0 * _hidden(here, eye, tile)
			if by != theirs:  # In the picture as it is, or nobody would see them without turning round.
				cost += 8.0 * maxf(absf(Vector2(ahead.x, ahead.z).angle_to(Vector2(here.x - eye.x, here.z - eye.z))) / WITHIN - 1.0, 0.0)
			if cost < least:
				least = cost
				best = tile
	return best


func _tile_near(at: Vector3) -> Vector2i:
	return Vector2i(roundi(at.x + 7.5), roundi(at.z + 7.5)) if game.shore else game.here_home().tile_at(at)


## How far one person stands to the side of another, as the camera sees them.
static func _beside(a: Vector3, b: Vector3, eye: Vector3) -> float:
	var way := Vector2(eye.x - b.x, eye.z - b.z).normalized()
	return absf(Vector2(a.x - b.x, a.z - b.z).cross(way))


## How many things stand on the few tiles between somebody and the camera.
func _hidden(from: Vector3, eye: Vector3, tile: Vector2i) -> int:
	if game.shore:
		return 0
	var home: Home = game.here_home()
	var sim: Sim = game.here_sim()
	var way := Vector2(eye.x - from.x, eye.z - from.z).normalized()
	var many := 0
	for x in range(-2, 3):
		for y in range(-2, 3):
			var near := tile + Vector2i(x, y)
			var thing := sim.item_at(near)
			if near == tile or sim.terrace_of(near) == "" or sim.plant_at(near).is_empty() and (thing.is_empty() or game.content.is_ground(thing.id)):
				continue
			var d := home.tile_middle(near) - from
			if Vector2(d.x, d.z).dot(way) > 0.3 and absf(Vector2(d.x, d.z).cross(way)) < 0.6:
				many += 1
	return many


# --- My own copy --------------------------------------------------------------------------------------------------


func _draw_mine(id: String, lens: Dictionary) -> void:
	if _drawing or not in_company() or visit._turning:
		return
	_drawing = true
	var about := {"t": game.clock.now(), "place": _place(), "under": under(Postcards._date(game.clock.now()), lens), "lines": _lines("us", {}), "with": friends_in(lens), "home": whose_home(), "again": DrawnAgain.line(game, lens)}
	var holder: Company.Guest = visit.company.people.get(id)
	if holder and holds_it(lens, holder.person):
		holder.unseen = true
		holder.person.visible = false
	var image: Image = await game.postcards.photograph(lens)
	_drawing = false
	if holder:
		holder.unseen = false
	var mine: Dictionary = game.pictures.keep(image, about)
	if visit.party == null or mine.is_empty():
		return
	_mine = mine
	_mine_until = _time + SEE_FOR
	game.sound.effect("knock", 1.5, 0.35)
	game.hud.say(Friends.say_in("portrait", "ready"), 4.0)
	visit.answers.offer(id, Friends.say_in("portrait", "see"), see, SEE_FOR, true)


## Opens it among all the others, to send, to make a card of or to delete.
func see() -> void:
	game.hud.close()
	if _mine.is_empty() or game.postcards.is_open() or game.mode not in [game.Mode.HOME, game.Mode.SHORE, game.Mode.VISITING]:
		return
	var mine := _mine
	_leave_picture()
	_forget()
	if mine in game.pictures.all():
		game.pictures.open_page(Callable(), mine)


func _forget() -> void:
	_mine = {}
