class_name ShoreFolk
extends VisitPart
## Who is ashore at the host's, as guests down there see them. The host's phone decides where everybody is, as it does for the
## garden (friends/locals_away.gd), and says so while somebody is down there. A guest draws them, and a touch gets the few
## words they have for visitors. In a kept copy nobody is about: the beach belongs to somebody who isn't there.
## Said by the host: ashore {at, who, out}. `who` is [[id, place, x, y, z, yaw, act, mood]] and `out` is [[place, animal]],
## the plain animals that somebody with a name stands in for, or that aren't there.

const OFTEN := 0.5
const MOST := 40
const REACH := 30.0  ## Points from the finger.
const JUMPS := 9.0  ## Metres. Further than this nobody is seen to walk.
const CLOSE := 0.04

var _told := 0  ## Host: a number for what was said last.
var _who := {}  ## Guest: {id: {place, at, yaw, act, mood}}, as the host said.
var _out := []
var _at := ""  ## The landing that is about.
var _spots := {}  ## Place to its NeighbourSpots.
var _people := {}  ## {id: PersonModel}
var _wait := 0.0


func ended() -> void:
	_told = 0
	_who = {}
	_out = []
	_at = ""
	_clear()


func moved_place() -> void:
	_clear()


func _clear() -> void:
	for node: Variant in _spots.values() + _people.values():
		if is_instance_valid(node):
			node.queue_free()
	_spots.clear()
	_people.clear()


func step(dt: float) -> void:
	_wait -= dt
	if visit.hosting():
		if _wait <= 0.0:
			_wait = OFTEN
			tell()
	elif game.shore and visit.away.on() and visit.away.pal.is_empty():
		if _wait <= 0.0:
			_wait = OFTEN
			_put_out()
		_live(dt)


# --- The host's side ----------------------------------------------------------------------------------------------


## Whoever is down there, and with `to` somebody who has just come and may know nothing yet.
func tell(to := "") -> void:
	var there := visit.others().filter(func(id: String) -> bool: return visit.place_of(id) == Together.BEACH) if to == "" else [to]
	if there.is_empty() or game.ashore.land() == null:
		_told = 0 if to == "" else _told
		return
	var now := scene()
	if to == "" and now.hash() == _told:
		return
	if to == "":
		_told = now.hash()
	for id: String in there:
		visit.party.tell("ashore", now, id)


func scene() -> Dictionary:
	var land: Shore = game.ashore.land()
	var who := []
	var out := []
	for part: Shore in land.parts():
		for id: String in part.people:
			var p: PersonModel = part.people[id]
			if p.visible and id not in Locals.LEFT_OUT:
				who.append(_row(id, part, p, p.action, ""))
		var spots: Variant = game.whereabouts.spots.get(part.place)
		var used := []
		if is_instance_valid(spots) and spots.get_parent() == part:
			for one: NeighbourSpots.One in spots.ones.values():
				if not is_instance_valid(one.node) or not one.node.visible:
					continue
				used.append(one.node)
				if one.id not in Locals.LEFT_OUT:
					who.append(_row(one.id, part, one.node, one.how if one.is_busy() else one.act, one.mood))
		for called: String in part.animals:
			var node: Variant = part.animals[called]
			if node is Animal and (node in used or not node.visible):
				out.append([part.place, called])
	return {"at": land.place, "who": who.slice(0, MOST), "out": out.slice(0, MOST)}


func _row(id: String, part: Shore, node: Node3D, act: String, mood: String) -> Array:
	var at := part.to_local(node.global_position)
	return [id, part.place, snappedf(at.x, 0.05), snappedf(at.y, 0.05), snappedf(at.z, 0.05), snappedf(wrapf(node.rotation.y, 0.0, TAU), 0.1), act, mood]


# --- A guest's side -----------------------------------------------------------------------------------------------


func told(id: String, what: String, with: Dictionary) -> bool:
	if what != "ashore":
		return false
	if visit.away.on() and visit.party and id == visit.party.host:
		hear(with)
	return true


## Anything at all may come from another phone.
func hear(with: Dictionary) -> void:
	_at = with.at if with.get("at") is String else ""
	_who = {}
	for row: Variant in Friends._list(with.get("who")).slice(0, MOST):
		if not row is Array or row.size() != 8 or not row[0] is String or not row[1] is String or not row[6] is String or not row[7] is String or not row.slice(2, 6).all(Friends.is_number):
			continue
		if row[0] in Locals.LEFT_OUT or not Folk.people().has(row[0]) and not (Named.all().has(row[0]) and NeighbourSpots.model(row[0]) != ""):
			continue
		_who[row[0]] = {"place": row[1], "at": Vector3(row[2], row[3], row[4]).clamp(Vector3(-20, -3, -60), Vector3(40, 20, 30)), "yaw": fposmod(row[5], TAU), "act": row[6].left(20), "mood": row[7] if Face.MOODS.has(row[7]) else ""}
	_out = Friends._list(with.get("out")).slice(0, MOST).filter(func(o: Variant) -> bool: return o is Array and o.size() == 2 and o[0] is String and o[1] is String)
	_wait = 0.0


func _parts() -> Dictionary:
	var out := {}
	for part: Shore in game.shore.parts():
		out[part.place] = part
	return out


func _put_out() -> void:
	var parts := _parts()
	var here := _who if _at == game.shore.place else {}
	for part: Shore in parts.values():
		for called: String in part.animals:
			if part.animals[called] is Animal and _at == game.shore.place:
				part.animals[called].visible = not _out.any(func(o: Array) -> bool: return o[0] == part.place and o[1] == called)
	for id: String in _people.keys():
		if not here.has(id) or not is_instance_valid(_people[id]) or _people[id].get_parent() != parts.get(here[id].place):
			if is_instance_valid(_people[id]):
				_people[id].queue_free()
			_people.erase(id)
	for place: String in _spots.keys():
		if not is_instance_valid(_spots[place]) or _spots[place].get_parent() != parts.get(place):
			_spots.erase(place)
			continue
		for id: String in _spots[place].ones.keys():
			if not here.has(id) or here[id].place != place:
				_spots[place].take_away(id)
	for id: String in here:
		var to: Dictionary = here[id]
		if not parts.has(to.place):
			continue
		if Folk.people().has(id):
			_put_person(id, to, parts[to.place])
		else:
			_put_animal(id, to, parts[to.place])


func _put_person(id: String, to: Dictionary, part: Shore) -> void:
	if not _people.has(id):
		var p := FolkModels.make(game.look, id)  # As anybody knows them. How they look today tells of a story.
		part.add_child(p)
		p.position = to.at
		p.rotation.y = to.yaw
		_people[id] = p
	_people[id].action = to.act if to.act in Company.DOES else ""


func _put_animal(id: String, to: Dictionary, part: Shore) -> void:
	if not _spots.has(to.place):
		var fresh := NeighbourSpots.new()
		part.add_child(fresh)
		fresh.build(game.look, part.at, part.can_walk)
		_spots[to.place] = fresh
	var spots: NeighbourSpots = _spots[to.place]
	var one: NeighbourSpots.One = spots.ones.get(id)
	if one == null or not spots.has(id) or one.node.position.distance_to(to.at) > JUMPS:
		one = spots.put(id, to.at, to.yaw)
	elif one.held:
		return
	elif (one.path[-1] if one.is_busy() and not one.path.is_empty() else one.node.position).distance_to(to.at) > CLOSE:
		spots.along(id, [to.at], "swim" if to.act == "swim" else "go")
	one.yaw = to.yaw
	one.act = to.act if to.act not in ["go", "swim"] and one.node.can(to.act) else ""
	one.mood = to.mood


func _live(dt: float) -> void:
	for id: String in _people:
		var p: PersonModel = _people[id]
		if not is_instance_valid(p):
			continue
		var to: Dictionary = _who.get(id, {})
		var gap: Vector3 = to.at - p.position if not to.is_empty() else Vector3.ZERO
		var walks := gap.length() > CLOSE
		if gap.length() > JUMPS:
			p.position = to.at
		elif walks:
			p.position = p.position.move_toward(to.at, dt * 1.6)
			p.rotation.y = lerp_angle(p.rotation.y, atan2(gap.x, gap.z), 1.0 - exp(-dt * 7.0))
		else:
			FolkHabits.live(p, id, game.time(), dt, game.person.global_position)
		p.step(dt, walks)
	for place: String in _spots:
		var spots: NeighbourSpots = _spots[place]
		if is_instance_valid(spots) and spots.is_inside_tree():
			spots.visible = not game.ashore.is_hidden(spots.get_parent())
			spots.step(dt, spots.to_local(game.person.global_position))


## A touch down there. True if it was for one of them. together.away asks, before anything else on the beach.
func touch(at: Vector2) -> bool:
	var best := ""
	var near := REACH
	var node: Node3D
	for id: String in _people:
		if is_instance_valid(_people[id]) and _people[id].is_visible_in_tree():
			var gap: float = game.screen_gap(_people[id].global_position + Vector3(0, 0.8, 0), at)
			if gap < near:
				near = gap
				best = id
				node = _people[id]
	for spots: Variant in _spots.values():
		if not is_instance_valid(spots) or not spots.is_visible_in_tree():
			continue
		var id: String = spots.nearest(game.screen_gap.bind(at), near)
		if id != "":
			near = game.screen_gap(spots.middle_of(id), at)
			best = id
			node = spots.ones[id].node
	if best == "":
		return false
	if not Folk.people().has(best):
		game.sound.answer(best)
	if Locals.data.who.has(best):
		visit.away.locals.talk(best, node)
	elif node is Animal:
		node.play("gentle", true)
	return true
