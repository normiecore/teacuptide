class_name Showing
extends VisitPart
## Pointing something out: "Come and look at this", and the thing I touch next has a ring round it on every phone. The
## others can go and see. It also knows what a thing's story is: who put it there, when, and where it came from.
## Said between phones: look {u: which thing, c: true if it is a small crab}. Nothing at home changes, so nobody decides.

const ASKS := ["look_at", "crab"]  ## The phrases that point at something.
const FOR := 8.0  ## Seconds in which a touch is what I mean.
const LASTS := 12.0
const APART := 2.5  ## Seconds between one person's pointings. People are asked to leave 3, and a line can be uneven.
const PLAIN_GROUND := ["path", "steps"]  ## Walked on, never pointed out.
const MONTHS := ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]

var _pointing := 0.0
var _marks := {}  ## Who pointed ("me" is the player) to {u, c, left, ring}.
var _told := {}  ## How often each thing here has been told about.
var _told_at: Sim  ## Which home that was. Every home counts its things from one.
var _next_check := 0.0


# --- What the others may use --------------------------------------------------------------------------------------


## Whether they have pointed at something that is still here.
func has(id: String) -> bool:
	return _marks.has(id) and _is_here(_marks[id])


## Walks me to what somebody has pointed at. My view turns to it there, and its story is told.
func go(id: String) -> void:
	if not has(id) or game.shore != null or game.mode not in [game.Mode.HOME, game.Mode.VISITING]:
		return
	if visit.company.hands.has("me"):
		visit._let_go()
	_go_beside(_marks[id].duplicate(), 0)


## What there is to say about a thing at a friend's: its description and its story, taking turns.
func about(thing: Dictionary) -> String:
	var lines := [game.words.objects.get(thing.id, game.words.plants.get(thing.id, ""))] + story(thing)
	lines = lines.filter(func(line: String) -> bool: return line != "")
	var uid := int(thing.uid)
	_forget_other_homes()
	_told[uid] = int(_told.get(uid, -1)) + 1
	return lines[_told[uid] % lines.size()] if not lines.is_empty() else ""


## The same, but only the first time, for things that have better answers than words.
func tell_once(thing: Dictionary) -> void:
	_forget_other_homes()
	if thing.has("by"):
		visit.tell_builders(thing)
	elif not _told.has(int(thing.uid)) and not story(thing).is_empty():
		_told[int(thing.uid)] = 0
		game.hud.say(story(thing)[0], 4.5)


func _forget_other_homes() -> void:
	if _told_at != game.here_sim():
		_told_at = game.here_sim()
		_told.clear()


# --- Stories ------------------------------------------------------------------------------------------------------


## Whatever is known of where a thing came from, a sentence each. What is missing is left out.
func story(thing: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var whose := "_me" if not visit.away.on() else ""
	var host: String = visit._start_name(visit.host_name()) if visit.away.on() else ""
	if thing.get("memory") is String and thing.memory == "here_before":
		out.append(Friends.say_in("showing", "before" + whose, {"host": visit.host_name() if visit.away.on() else ""}))
		return out
	var content: Content = game.content
	var place := content.place_in(thing.from_place) if thing.get("from_place") is String and content.places.has(thing.from_place) else ""
	if thing.has("stage"):
		if content.plants.has(thing.id):
			_add_plant(out, content.name_of(thing.id), place, _day(thing.get("planted_utc")))
		return out
	if thing.id == Friends.PARCEL or not content.objects.has(thing.id):
		return out
	var day := _day(thing.get("placed_utc"))
	if day != "":
		out.append(Friends.say_in("showing", "put" + whose, {"host": host, "date": day}))
	var cost: Dictionary = content.objects[thing.id].get("cost", {})
	if place != "" and not cost.is_empty():
		out.append(Friends.say_in("showing", "from", {"what": str(cost.keys()[0]).capitalize(), "place": place}))
	return out


func _add_plant(out: Array[String], plant: String, place: String, day: String) -> void:
	var how := "plant" if place != "" and day != "" else ("plant_from" if place != "" else "plant_on")
	if place != "" or day != "":
		out.append(Friends.say_in("showing", how, {"plant": plant, "place": place, "date": day}))


func _day(at: Variant) -> String:
	if Friends.moment(at) < 1.0:
		return ""
	var day := Time.get_date_dict_from_unix_time(int(Friends.moment(at) + GameClock.zone()))
	return "%d %s" % [day.day, MONTHS[day.month - 1]]


## All of it at once, for somebody who has walked over to look.
func _whole_story(mark: Dictionary) -> String:
	if mark.c:
		var p := _pal(mark.u)
		var kind: Dictionary = game.sim.crabs.kinds[p.c.kind]
		var by: String = p.c.get("by", "")
		return Friends.say("crab_with", {"crab": kind.name, "name": by}) if by != "" else "%s. %s" % [kind.name.trim_suffix("."), kind.habit]
	var thing: Dictionary = game.here_sim().by_uid(mark.u)
	var lines := story(thing)
	return " ".join(lines) if not lines.is_empty() else about(thing)


# --- Pointing -----------------------------------------------------------------------------------------------------


func spoke(id: String, what: String) -> void:
	if id == "me":
		_pointing = FOR if what in ASKS else 0.0
		if _pointing > 0.0:
			game.hud.say(Friends.say_in("showing", "ask"), 5.0)


## While I am asked what I mean, a touch is that. On bare ground it only walks, as ever.
func tap(at: Vector2) -> bool:
	if _pointing <= 0.0:
		return false
	_pointing = 0.0
	if game.hud.toast_text() == Friends.say_in("showing", "ask"):
		game.hud.hush()
	var found := _under(at)
	if found.is_empty():
		return false
	game.sound.play("tap")
	if visit.party.may("me", "look", 1.0, 1.0 / 3.0):
		visit.party.tell("look", {"u": found.u, "c": true} if found.c else {"u": found.u})
		_mark("me", found.u, found.c)
	return true


func _under(at: Vector2) -> Dictionary:
	var thing: Dictionary = game.hands.thing_at(at)
	var gap: float = game.hands.gap_to_thing
	var near := minf(30.0, gap)
	var found := {}
	for p in _group().pals if _group() else []:
		var far: float = game.screen_gap(p.middle(), at)
		if far < near:
			near = far
			found = {"u": int(p.c.uid), "c": true}
	if not found.is_empty():
		return found
	if thing.is_empty() or thing.id in PLAIN_GROUND or gap == INF and visit.company.at(at) != "":
		return {}
	return {"u": int(thing.uid), "c": false}


func told(id: String, what: String, with: Dictionary) -> bool:
	if what != "look":
		return false
	var target := {"u": Friends.whole(with.get("u"), -1), "c": Friends.yes(with.get("c"))}
	if visit.company.people.has(id) and not visit.company.people[id].down and _is_here(target) and visit.party.may(id, "look", 1.0, 1.0 / APART):
		_mark(id, target.u, target.c)
		if game.shore == null:
			visit.answers.offer(id, Friends.say_in("showing", "go"), go.bind(id), LASTS, true, has.bind(id))
	return true


## A touched seat is sat on, and the first time its story is told on the way.
func use(thing: Dictionary) -> bool:
	if visit.away.on() and ObjectModels.is_seat(thing.id) and not thing.has("by"):
		tell_once(thing)
	return false


# --- The ring -----------------------------------------------------------------------------------------------------


func _group() -> SmallCrabs:
	var group: SmallCrabs = visit.away.pals if visit.away.on() else game.crabs.at_home
	if visit.my_place() != 0:  # They are out in the garden.
		return null
	return group if is_instance_valid(group) else null


func _pal(uid: int) -> SmallCrabs.Pal:
	return _group().find_pal(uid) if _group() else null


func _is_here(mark: Dictionary) -> bool:
	var home: Home = game.here_home()
	return _pal(mark.u) != null if mark.c else home != null and home.things.has(mark.u) and not game.here_sim().by_uid(mark.u).is_empty()


## Where it is, in the home's own space.
func _where(mark: Dictionary) -> Vector3:
	if mark.c:
		return _pal(mark.u).node.position
	var home: Home = game.here_home()
	var thing: Dictionary = game.here_sim().by_uid(mark.u)
	var at := home.rest_of(thing).origin
	at.y = home.tile_middle(Sim.tile_of(thing)).y  # What grows in a pot stands higher than the ground.
	return at


## Somebody means this. It gives a small hop, they turn to it and point, and a ring lies round it for a while.
func _mark(id: String, uid: int, crab: bool) -> void:
	_unmark(id)
	var mark := {"u": uid, "c": crab, "left": LASTS, "ring": null}
	for other: Dictionary in _marks.values():
		if other.u == uid and other.c == crab and is_instance_valid(other.ring):
			mark.ring = other.ring  # Two people mean the same thing, and one ring is enough.
			_fade(mark.ring, 1.0)
	if mark.ring == null:
		mark.ring = _draw_ring(mark)
	_marks[id] = mark
	if crab:
		var p := _pal(uid)
		p.squash = 1.0
		p.joy = maxf(p.joy, 0.8)
		if visit.hosting():  # It stays to be looked at.
			p.wait = maxf(p.wait, LASTS)
	else:
		game.here_home().pop(uid, 0.12)
	var person := visit.company.body(id)
	person.play("point")
	if person.action == "" and not (game.walker if id == "me" else visit.company.people[id].walker).is_walking():
		_face(person, _where(mark))


func _face(person: PersonModel, to: Vector3) -> void:
	var way := to - person.position
	if Vector2(way.x, way.z).length() > 0.05:
		person.rotation.y = atan2(way.x, way.z)


## Two triangles, whatever goes inside it.
func _draw_ring(mark: Dictionary) -> MeshInstance3D:
	var half := Vector2(0.36, 0.36)
	if not mark.c:
		var thing: Dictionary = game.here_sim().by_uid(mark.u)
		half = Vector2(game.content.size_of(thing.id, int(thing.get("turn", 0)))) * 0.5 + Vector2(0.10, 0.10) if not thing.has("stage") else Vector2(0.55, 0.55)
	var sheet := PlaneMesh.new()
	sheet.size = half * 2.0 + Vector2(0.4, 0.4)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://look/shaders/ring.gdshader")
	paint.set_shader_parameter("reach", half)
	paint.render_priority = 1  # Over the soft shadow the thing stands in.
	var ring := MeshInstance3D.new()
	ring.mesh = sheet
	ring.material_override = paint
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.here_home().add_child(ring)
	ring.position = _where(mark) + Vector3(0, 0.05, 0)
	_fade(ring, 1.0)
	return ring


func _fade(ring: MeshInstance3D, to: float) -> Tween:
	var paint: ShaderMaterial = ring.material_override
	var fade := ring.create_tween()
	fade.tween_method(func(k: float) -> void: paint.set_shader_parameter("shown", k), float(paint.get_shader_parameter("shown") if paint.get_shader_parameter("shown") != null else 0.0), to, 0.35)
	return fade


func _unmark(id: String) -> void:
	if not _marks.has(id):
		return
	var ring: Variant = _marks[id].ring
	_marks.erase(id)
	if is_instance_valid(ring) and not _marks.values().any(func(m: Dictionary) -> bool: return is_instance_valid(m.ring) and m.ring == ring):
		_fade(ring, 0.0).tween_callback(ring.queue_free)


func step(dt: float) -> void:
	_pointing = maxf(0.0, _pointing - dt)
	if _marks.is_empty():
		return
	_next_check -= dt
	var check := _next_check <= 0.0
	if check:
		_next_check = 0.25
	for id: String in _marks.keys():
		var mark: Dictionary = _marks[id]
		mark.left -= dt
		if mark.left <= 0.0 or (check or mark.c) and not _is_here(mark):
			_unmark(id)
		elif (check or mark.c) and is_instance_valid(mark.ring):  # A crab walks about, and a host can move a thing.
			mark.ring.position = _where(mark) + Vector3(0, 0.05, 0)


## What was meant is on the other side of the door.
func moved_place() -> void:
	for id: String in _marks.keys():
		_unmark(id)
	_pointing = 0.0


func went(id: String) -> void:
	_unmark(id)


func began() -> void:
	ended()


func ended() -> void:
	for id: String in _marks.keys():
		_unmark(id)
	_pointing = 0.0
	_told.clear()


# --- Going to see -------------------------------------------------------------------------------------------------


## Free ground round it where nobody stands or is going, the nearest ring of tiles that has any.
func _spots(mark: Dictionary) -> Array[Vector2i]:
	var sim: Sim = game.here_sim()
	var cells: Array[Vector2i] = []
	if mark.c:
		cells.append(_pal(mark.u).tile)
	else:
		var thing := sim.by_uid(mark.u)
		cells.append_array([Sim.tile_of(thing)] if thing.has("stage") else sim.cells(thing.id, Sim.tile_of(thing), int(thing.get("turn", 0))))
	var taken := visit.company.tiles()
	var out: Array[Vector2i] = []
	for far in [1, 2]:
		for cell in cells:
			for x in range(-far, far + 1):
				for y in range(-far, far + 1):
					var t := cell + Vector2i(x, y)
					if t not in cells and t not in out and not taken.has(t) and game.open_at_home(t) and sim.terrace_of(t) == sim.terrace_of(cell):
						out.append(t)
		if not out.is_empty():
			break
	return out


func _go_beside(mark: Dictionary, tries: int) -> void:
	var spots := _spots(mark)
	if spots.is_empty():  # Everybody is round it already. It can be seen from here.
		_look_at(mark)
		return
	if tries > 0:  # Whoever else was heading for the same tile is choosing again, too.
		spots = [spots.pick_random()]
	game.walker.go(spots, false, func() -> void: _is_beside(mark, tries))


func _is_beside(mark: Dictionary, tries: int) -> void:
	if visit.party == null or not _is_here(mark):
		return
	var tile: Vector2i = game.walker.tile
	var wandered: bool = mark.c and maxi(absi(_pal(mark.u).tile.x - tile.x), absi(_pal(mark.u).tile.y - tile.y)) > 2
	if tries < 3 and (wandered or visit.company.tiles().has(tile)):
		_go_beside(mark, tries + 1)
		return
	_look_at(mark)


func _look_at(mark: Dictionary) -> void:
	var at := _where(mark)
	if game.person.action == "":
		_face(game.person, at)
	_turn_view(mark, at)
	if not mark.c and not Friends._list(game.here_sim().by_uid(mark.u).get("by")).is_empty():
		visit.tell_builders(game.here_sim().by_uid(mark.u))
		return
	var words := _whole_story(mark)
	if words != "":
		game.hud.say(words, 6.0)


## Round to where it can be seen best: with nobody and nothing tall in front of it, and no further than need be.
func _turn_view(mark: Dictionary, at: Vector3) -> void:
	var view: View = game.view
	if not view.can_move():
		return
	var before := []  ## [where from it, how wide]: whatever would hide it from that side.
	for person: PersonModel in [game.person] + visit.company.people.keys().map(visit.company.body):
		if person.position.distance_to(at) < 3.0:
			before.append([person.position - at, 0.45])
	for thing: Dictionary in game.here_sim().state.home.items:
		var off: Vector3 = game.here_home().rest_of(thing).origin - at
		var high := ObjectModels.height(thing.id)
		if high > 0.8 and off.length() < high * 1.8 and (mark.c or int(thing.uid) != mark.u):
			before.append([off, 0.4 * game.content.size_of(thing.id, 0).x])
	var from: float = game.crab.yaw() + View.SHOTS[view.shot].yaw + view.turn - game.here_home().global_rotation.y
	var best := 0.0
	var most := -INF
	for i in 24:
		var way := wrapf(i * TAU / 24.0, -PI, PI)
		var clear := 0.5
		for each: Array in before:
			clear = minf(clear, absf(wrapf(atan2(each[0].x, each[0].z) - from - way, -PI, PI)) - atan2(each[1], each[0].length()))
		if clear - absf(way) * 0.08 > most:
			most = clear - absf(way) * 0.08
			best = way
	if absf(best) > 0.05:
		view.swing(view.turn + best, 0.9)
