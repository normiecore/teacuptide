class_name ShoreFolk
extends VisitPart
## Who is ashore at the host's, as guests down there see them. The host's phone decides where everybody is, as it does for the
## garden (friends/locals_away.gd), and says so while somebody is down there. A guest draws them, and a touch gets the few
## words they have for visitors. In a kept copy nobody is about: the beach belongs to somebody who isn't there.
## Said by the host: ashore {at, who, out}. `who` is [[id, place, x, y, z, yaw, act, mood]] and `out` is [[place, animal]],
## the plain animals that somebody with a name stands in for, or that aren't there. `lie` is what those who only stand about have
## put down: [[id, place, x, z, yaw]], in tiles.
## `left` is what scenes have left lying about: [[id, place]].
## And scene {id, step}: a small scene of play/scenes.gd has come to a step, or with -1 is over. Where its people go comes with
## the rest, so a guest only needs their words and what they do. Nothing of it is noted in the guest's own home.

const OFTEN := 0.5
const MOST := 40
const REACH := 30.0  ## Points from the finger.
const JUMPS := 9.0  ## Metres. Further than this nobody is seen to walk.
const CLOSE := 0.04
const HEARS := 17.0  ## Metres. Nobody hears a scene from further off.
const PATIENT := 5.0  ## Seconds that words wait for others to be read.
const LONGEST := 40.0  ## Seconds without a step until a scene counts as over.

var _told := 0  ## Host: a number for what was said last.
var _who := {}  ## Guest: {id: {place, at, yaw, act, mood}}, as the host said.
var _out := []
var _at := ""  ## The landing that is about.
var _spots := {}  ## Place to its NeighbourSpots.
var _people := {}  ## {id: PersonModel}
var _wait := 0.0
var _lie := []  ## Guest: as `lie` above, once it has been looked at.
var _left := []  ## Guest: as `left` above.
var _lies := {}  ## Place to [what lies about there, the drawing of it].
var _voices := {}  ## Whoever is only heard, such as an echo: {id: Node3D}.
var _laid := {}  ## Place to [what was put down there, the drawing of it].
var _scene := {}  ## Guest: the one that is on, or {}.
var _scene_left := 0.0
var _says := ""
var _next := []  ## Words that wait: [the step, seconds left], or [].
var _does := {}  ## {who: seconds left}
var _turn := 0  ## Which word about somebody comes next.


func build() -> void:
	game.scenes.stepped.connect(func(id: String, step: int) -> void:
		if visit.hosting() and game.shore:
			for each: String in _down_there():
				if step >= 0:
					visit.party.tell("ashore", scene(), each)
				visit.party.tell("scene", {"id": id, "step": step}, each))


func ended() -> void:
	_told = 0
	_who = {}
	_out = []
	_at = ""
	_lie = []
	_left = []
	_scene = {}
	_next = []
	_clear()


func moved_place() -> void:
	_clear()


func _clear() -> void:
	for place: String in _lies:
		_pick_up(place)
	for node: Variant in _spots.values() + _people.values() + _voices.values():
		if is_instance_valid(node):
			node.queue_free()
	_spots.clear()
	_people.clear()
	_laid.clear()
	_lies.clear()
	_voices.clear()
	_does.clear()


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
func _down_there() -> Array:
	return visit.others().filter(func(id: String) -> bool: return visit.place_of(id) == Together.BEACH)


func tell(to := "") -> void:
	var there := _down_there() if to == "" else [to]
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
	var lie := []
	var left := []
	for part: Shore in land.parts():
		for t: Dictionary in game.scenes.lying(part):
			left.append([t.id, part.place])
		var others: NeighbourSpots = game.scenes.bystanders(part)
		if others:
			for one: NeighbourSpots.One in others.ones.values():
				if is_instance_valid(one.node):
					who.append(_row(one.id, part, one.node, one.how if one.is_busy() else one.act, ""))
			for e: Dictionary in game.scenes.standing():
				lie.append([e.id, part.place, snappedf(float(e.at[0]), 0.05), snappedf(float(e.at[1]), 0.05), snappedf(float(e.get("yaw", 0.0)), 0.1)])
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
	return {"at": land.place, "who": who.slice(0, MOST), "out": out.slice(0, MOST), "lie": lie.slice(0, MOST), "left": left.slice(0, MOST)}


func _row(id: String, part: Shore, node: Node3D, act: String, mood: String) -> Array:
	var at := part.to_local(node.global_position)
	return [id, part.place, snappedf(at.x, 0.05), snappedf(at.y, 0.05), snappedf(at.z, 0.05), snappedf(wrapf(node.rotation.y, 0.0, TAU), 0.1), act, mood]


# --- A guest's side -----------------------------------------------------------------------------------------------


func told(id: String, what: String, with: Dictionary) -> bool:
	if what not in ["ashore", "scene"]:
		return false
	if visit.away.on() and visit.party and id == visit.party.host:
		if what == "ashore":
			hear(with)
		else:
			play_step(with)
	return true


## Anything at all may come from another phone.
func hear(with: Dictionary) -> void:
	_at = with.at if with.get("at") is String else ""
	_who = {}
	for row: Variant in Friends._list(with.get("who")).slice(0, MOST):
		if not row is Array or row.size() != 8 or not row[0] is String or not row[1] is String or not row[6] is String or not row[7] is String or not row.slice(2, 6).all(Friends.is_number):
			continue
		if row[0] in Locals.LEFT_OUT or not Folk.people().has(row[0]) and not (Named.all().has(row[0]) and NeighbourSpots.model(row[0]) != "") and Scenes.extra(row[1], row[0]).get("model", "") == "":
			continue
		_who[row[0]] = {"place": row[1], "at": Vector3(row[2], row[3], row[4]).clamp(Vector3(-20, -3, -60), Vector3(40, 20, 30)), "yaw": fposmod(row[5], TAU), "act": row[6].left(20), "mood": row[7] if Face.MOODS.has(row[7]) else ""}
	_out = Friends._list(with.get("out")).slice(0, MOST).filter(func(o: Variant) -> bool: return o is Array and o.size() == 2 and o[0] is String and o[1] is String)
	_lie = []
	for l: Variant in Friends._list(with.get("lie")).slice(0, MOST):
		if l is Array and l.size() == 5 and l[0] is String and l[1] is String and l.slice(2).all(Friends.is_number) and not Scenes.extra(l[1], l[0]).is_empty():
			_lie.append({"id": l[0], "place": l[1], "at": [clampf(l[2], -10, 40), clampf(l[3], -50, 40)], "yaw": fposmod(l[4], TAU), "has": Scenes.extra(l[1], l[0]).get("has", "")})
	_left = []
	for l: Variant in Friends._list(with.get("left")).slice(0, MOST):
		if l is Array and l.size() == 2 and l[0] is String and l[1] is String and not Scenes.thing(l[1], l[0]).is_empty() and l not in _left:
			_left.append(l)
	_wait = 0.0


## A scene has come to a step.
func play_step(with: Dictionary) -> void:
	var s := Scenes.by_id(with.id) if with.get("id") is String else {}
	var at := int(with.step) if Friends.is_number(with.get("step")) else -1
	if s.is_empty() or at < 0 or at >= s.steps.size() or game.shore == null or _at != game.shore.place:
		_end_scene()
		return
	_scene = s
	_scene_left = LONGEST
	var now: Dictionary = s.steps[at]
	var node := _node_of(now.get("who", ""))
	if node == null:
		return
	if now.has("does"):
		_do(now.who, node, now.does, float(now.get("for", 2.0)))
	elif now.has("says") and Scenes.tells_nothing(game.sim, s):
		_next = [now, PATIENT]
		_speak()


## Says the words that have come. While the player still reads others they wait a little.
func _speak() -> void:
	var now: Dictionary = _next[0]
	var node := _node_of(now.who)
	if node and _hears(node):
		_next = []
		_says = game.islanders.fill(now.says)
		var who: String = Folk.called(now.who, game.sim) if Folk.people().has(now.who) else str(Named.about(now.who).name) if Named.all().has(now.who) else str(Scenes.extra(_scene.place, now.who).get("name", ""))
		game.hud.say(_says, (1.5 + _says.length() * 0.055) * maxf(1.0, Paper.text), who, false, [], func() -> Vector2: return game.scenes.over(_node_of(now.who)))


## Not from afar, and not over a page, something being done or words that are still being read.
func _hears(node: Node3D) -> bool:
	return node.global_position.distance_to(game.person.global_position) < HEARS and not game.hud.is_open() and not game.close.is_on() and game.hud.toast_text() in ["", _says]


func _end_scene() -> void:
	_scene = {}
	_next = []
	if _says != "" and game.hud.toast_text() == _says:
		game.hud.hush()
	_says = ""


func _node_of(who: String) -> Node3D:
	if is_instance_valid(_people.get(who)):
		return _people[who]
	for spots: Variant in _spots.values():
		if is_instance_valid(spots) and spots.has(who):
			return spots.ones[who].node
	return _voices[who] if is_instance_valid(_voices.get(who)) else null


func _do(who: String, node: Node3D, what: String, seconds: float) -> void:
	if node is PersonModel:
		if what == "eat":
			(node as PersonModel).eating = 1.0
			_does[who] = seconds
		elif PersonModel.GESTURE_FOR.has(what):
			(node as PersonModel).play(what)
	elif what == "eat":
		(node as Animal).sip()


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
	for place: String in _spots:
		_lay_down(place, parts[place])
	for place: String in parts:
		_leave(place, parts[place])
	_hear_from(parts)


## What scenes have left lying about there.
func _leave(place: String, part: Shore) -> void:
	var want := _left.filter(func(l: Array) -> bool: return l[1] == place and _at == game.shore.place).map(func(l: Array) -> Dictionary: return Scenes.thing(place, l[0]))
	var had: Array = _lies.get(place, [[], null])
	if want == had[0] and (want.is_empty() or is_instance_valid(had[1]) and had[1].get_parent() == part):
		return
	_pick_up(place)
	_lies[place] = [want, null if want.is_empty() else ScenePlay.leave(game.look, want, part)]


func _pick_up(place: String) -> void:
	var node: Variant = _lies.get(place, [[], null])[1]
	if is_instance_valid(node):
		(node.get_parent() as Shore).laid = {}
		node.queue_free()


## Those without a body have a place that their words come from.
func _hear_from(parts: Dictionary) -> void:
	for id: String in _voices.keys():
		if not is_instance_valid(_voices[id]) or not _lie.any(func(e: Dictionary) -> bool: return e.id == id):
			if is_instance_valid(_voices[id]):
				_voices[id].queue_free()
			_voices.erase(id)
	for e: Dictionary in _lie:
		if Scenes.extra(e.place, e.id).model != "" or _voices.has(e.id) or not parts.has(e.place):
			continue
		var part: Shore = parts[e.place]
		var voice := Node3D.new()
		part.add_child(voice)
		var x := float(e.at[0]) - 7.5
		var z := float(e.at[1]) - 7.5
		voice.position = Vector3(x, part.floor_at(x, z) + 1.2, z)
		_voices[e.id] = voice


func _lay_down(place: String, part: Shore) -> void:
	var want := _lie.filter(func(e: Dictionary) -> bool: return e.place == place)
	var had: Array = _laid.get(place, [[], null])
	if want == had[0] and (want.is_empty() or is_instance_valid(had[1])):
		return
	if is_instance_valid(had[1]):
		had[1].queue_free()
	_laid[place] = [want, null if want.is_empty() else ScenePlay.lay_down(game.look, want, part, _spots[place])]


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
		var extra := Scenes.extra(to.place, id)
		if one == null and not extra.is_empty():
			var node := Regulars.make(game.look, extra.model, int(extra.kind))
			node.set_meta("no_shadow", true)
			spots.add_child(node)
			one = spots.put(id, to.at, to.yaw, node)
			one.mine = true
		else:
			one = spots.put(id, to.at, to.yaw)
	elif one.held:
		return
	elif (one.path[-1] if one.is_busy() and not one.path.is_empty() else one.node.position).distance_to(to.at) > CLOSE:
		spots.along(id, [to.at], "swim" if to.act == "swim" else "go")
	one.yaw = to.yaw
	one.act = to.act if to.act not in ["go", "swim"] and one.node.can(to.act) else ""
	one.mood = to.mood


func _live(dt: float) -> void:
	_scene_left -= dt
	if not _scene.is_empty() and _scene_left <= 0.0:
		_end_scene()
	if not _next.is_empty():
		_next[1] -= dt
		if _next[1] <= 0.0:
			_next = []
		else:
			_speak()
	for who: String in _does.keys():
		_does[who] -= dt
		if _does[who] <= 0.0:
			_does.erase(who)
			if is_instance_valid(_people.get(who)):
				_people[who].eating = 0.0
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
		elif not _scene.is_empty() and id in _scene.with:  # They turn to whoever they are looking at.
			p.rotation.y = lerp_angle(p.rotation.y, to.get("yaw", p.rotation.y), 1.0 - exp(-dt * 7.0))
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
	var about := {}
	for place: String in _lies:
		if is_instance_valid(_lies[place][1]):
			for t: Dictionary in _lies[place][0]:
				var part: Shore = _lies[place][1].get_parent()
				var x := float(t.at[0]) - 7.5
				var z := float(t.at[1]) - 7.5
				var gap: float = game.screen_gap(part.to_global(Vector3(x, part.floor_at(x, z) + 0.12, z)), at)
				if t.has("about") and part.is_visible_in_tree() and gap < near:
					near = gap
					about = t
	if not about.is_empty():
		game.sound.play("tap")
		game.hud.say((about.about[_turn % about.about.size()] as String).trim_prefix(Sayings.TOLD), 4.0)
		_turn += 1
		return true
	if best == "":
		return false
	var extra := Scenes.extra(node.get_parent().get_parent().place, best) if node is Animal else {}
	if not extra.is_empty():
		game.sound.answer(extra.model)
		game.hud.say((extra.about[_turn % extra.about.size()] as String).trim_prefix(Sayings.TOLD), 4.0)
		_turn += 1
		return true
	if not Folk.people().has(best):
		game.sound.answer(best)
	if Locals.data.who.has(best):
		visit.away.locals.talk(best, node)
	elif node is Animal:
		node.play("gentle", true)
	return true
