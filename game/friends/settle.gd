class_name Settle
extends VisitPart
## Sitting down beside somebody, and the small crab that comes and finds you. Where people sit travels as any stance does,
## and where a crab goes as any walk of theirs. The host's phone alone sends the crabs, and tells each guest which is their
## own with `yours` {u}. Everybody wears just what they put on at home: an older game also says
## `scarves`, which were lent to people dressed alike. Then a friend was in another colour here than on their own phone.
## Nothing here is ever saved.

const NEXT_TO := 1.2  ## Metres to another seat that still counts as beside somebody.
const ON_GRASS := Vector3(0, -0.26, -0.12)  ## From the middle of a tile, low enough for a coat to rest on the ground.
const TURNED_IN := 0.22  ## On the grass one turns a little towards whoever one sits by.
const LAP := 0.45  ## Closer than this, two people are in one place.
const TRIES := 3

const HELLO := 3.0  ## Seconds after somebody comes before a crab goes up to them.
const NAP := 40.0

var mine := -1  ## A guest's own crab, as the host's phone numbers it.
var _second := 0.0
var _soon := 0.0
var _say_again := 0
var _shades := {}  ## The soft dark patch under each person on the grass. Their own has sunk into the ground with them.
var _squeezed := 0  ## Seconds until I find another place, when somebody sat down where I am at the same moment.
# Only on the host's phone:
var _new := {}  ## Who has just come: seconds until a crab goes to them.
var _greets := {}  ## A crab on its way to say hello.
var _since := {}  ## Who is sitting, and for how many seconds.
var _naps := {}  ## A crab asleep beside somebody: uid to {who, left}.
var _next_nap := 30.0
var _meeting := 0.0  ## Seconds that two crabs may still be playing, and should be left to it.
var _last_meeting := 0.0
var _told_yours := {}
var _ways: Walker  ## Finds ways through the garden, also while the player's own feet are on the beach.


func began() -> void:
	_next_nap = randf_range(25.0, 45.0)
	_last_meeting = visit._next_meeting


func ended() -> void:
	for uid: int in _naps:
		_wake(uid)
	for list: Dictionary in [_new, _greets, _since, _naps, _told_yours]:
		list.clear()
	for id: String in _shades.keys():
		_lift_shade(id)
	mine = -1
	_squeezed = 0
	_meeting = 0.0


func came(id: String) -> void:
	if visit.hosting():
		_new[id] = HELLO


## Seats are looked for afresh in there.
func moved_place() -> void:
	_squeezed = 0
	for id: String in _shades.keys():
		_lift_shade(id)


func went(id: String) -> void:
	_lift_shade(id)
	for list: Dictionary in [_new, _since, _told_yours]:
		list.erase(id)


func told(id: String, what: String, with: Dictionary) -> bool:
	match what:
		"hi":  # They have only now got the home up. What was said before may have been missed.
			_told_yours.erase(id)
			return false
		"yours":
			if visit.away.on() and id == visit.party.host:
				mine = Friends.whole(with.get("u"), -1)
			return true
		"scarves":
			return true
	return false


func step(dt: float) -> void:
	_soon -= dt
	if _soon <= 0.0:
		_soon = 0.15
		_shade_grass()
	_second -= dt
	if _second > 0.0:
		return
	_second = 1.0
	_say_again = (_say_again + 1) % 3
	if _say_again == 0 and _sits("me"):
		visit._stood = "again"  # Late word of an old step can get somebody up on another phone. Hearing it again sits them down. Not "", which would say that they stand already.
	_make_room()
	if visit.hosting():
		_tell_yours()
		if visit.garden_goes_on():
			_look_after_crabs()


# --- Beside somebody ----------------------------------------------------------------------------------------------


## A touch on somebody who sits, from somebody who doesn't. Once both sit it is a hand, as it always was.
func tap(at: Vector2) -> bool:
	if game.person.action in Company.SITS or game.shore:
		return false
	var id := visit.company.at(at)
	if id == "" or not _sits(id) or visit.company.partner("me") == id or visit._time < float(visit._offers.get(id, 0.0)):
		return false
	game.sound.play("tap")
	beside(id)
	return true


## Sits me down by somebody, as near as there is room: the same seat, then one close by, then the grass. They may still
## be on their feet, having only asked whether to sit.
func beside(id: String, tries := TRIES) -> void:
	if not visit.party or not visit.company.people.has(id) or visit.company.people[id].down or game.shore or game.travel.seated:
		return
	if game.person.action in Company.SITS and _where("me").distance_to(_where(id)) < 1.6:
		return  # Already there.
	var place := _seat_by(id)
	if place.is_empty():
		place = _grass_by(id)
	if place.is_empty():
		visit._walk_up(id, Callable())
		return
	var sat := _sits(id)
	var seat: Dictionary = game.here_sim().by_uid(place.uid).duplicate() if place.has("uid") else {}
	game.walker.go(place.from, false, func() -> void:
		if not visit.party or not visit.company.people.has(id) or visit.company.people[id].down or sat and _where(id).distance_to(place.at) > 4.0:
			return  # They have got up and gone.
		var now: Dictionary = game.here_sim().by_uid(place.uid) if place.has("uid") else {}
		var is_there: bool = seat.is_empty() or not now.is_empty() and Sim.tile_of(now) == Sim.tile_of(seat) and int(now.turn) == int(seat.turn)
		if not is_there or _is_taken(place):  # The seat has been moved, or somebody was quicker.
			if tries > 1:
				beside(id, tries - 1)
			return
		game.walker.take_seat(Transform3D(Basis(Vector3.UP, place.face), place.at), place.how)
		if not now.is_empty():
			visit.sat_on(now, true)
			game.here_home().pop(place.uid, 0.04, false))


func _sits(id: String) -> bool:
	if id == "me":
		return game.person.action in Company.SITS and game.shore == null and not game.travel.seated
	var g: Company.Guest = visit.company.people.get(id)
	return g != null and not g.down and g.stance.get("a", "") in Company.SITS


## Where somebody is, or will be once they have sat down, in the home's own space.
func _where(id: String) -> Vector3:
	if id != "me" and _sits(id):
		return visit.company.people[id].stance.at
	return visit.company.body(id).position


func _facing(id: String) -> float:
	return visit.company.people[id].stance.r if _sits(id) else visit.company.body(id).rotation.y


func _is_taken(place: Dictionary) -> bool:
	if place.has("cell") and (visit.company.tiles().has(place.cell) or not game.open_at_home(place.cell)):
		return true
	return visit.company.people.keys().any(func(id: String) -> bool: return _sits(id) and _where(id).distance_to(place.at) < 0.6)


## To sit on, for as long as one likes. A bed is for lying in, and the blanket has its own way (sewing.gd).
func _is_seat(id: String) -> bool:
	return Sizes.kind(id) == "rug" or id != Friends.BLANKET and ObjectModels.is_seat(id) and ObjectModels.seat(id)[2] != "lie"


## The best free place on a thing near somebody: {at, face, how, from, uid}, or {}.
func _seat_by(id: String) -> Dictionary:
	var where := _where(id)
	var best := {}
	var least := INF
	for item: Dictionary in game.here_sim().state.home.items:
		if not _is_seat(item.id) or not game.here_home().things.has(int(item.uid)):
			continue
		var places := _places_on(item, _facing(id))
		var same := _sits(id) and places.any(func(p: Dictionary) -> bool: return p.at.distance_to(where) < 0.35)
		for place: Dictionary in places:
			var gap: float = place.at.distance_to(where)
			if (same or gap < (NEXT_TO if _sits(id) else 2.5)) and gap - 100.0 * float(same) < least and not _is_taken(place):
				least = gap - 100.0 * float(same)
				best = place
	return best


## Every place on a thing, taken or not. `from` is where one steps up from.
func _places_on(item: Dictionary, facing: float) -> Array:
	var home: Home = game.here_home()
	var sim: Sim = game.here_sim()
	var cells := sim.cells(item.id, Sim.tile_of(item), int(item.turn))
	if game.uses._by_tile(item.id):
		var seat: Array = ObjectModels.SEATS["rug:sit"] if Sizes.kind(item.id) == "rug" else ObjectModels.seat(item.id)
		var out := []
		for t: Vector2i in cells:
			if game.open_at_home(t):
				out.append({"at": home.tile_middle(t) + seat[0], "face": facing, "how": seat[2], "from": [t] as Array[Vector2i], "cell": t, "uid": int(item.uid)})
		return out
	var node: Node3D = home.things[int(item.uid)]
	var turn := home.way_out(item)
	var step: Variant = FurnitureModels.fact("STEP", item.id)
	return ObjectModels.seats(item.id).map(func(seat: Array) -> Dictionary:
		var at: Vector3 = node.position + turn * (seat[0] as Vector3)
		var from: Array[Vector2i] = []
		var taken := visit.company.tiles()
		for t: Vector2i in cells:
			for d: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]:
				var reach := home.tile_middle(t + d) - at
				if t + d not in cells and game.open_at_home(t + d) and sim.terrace_of(t + d) == sim.terrace_of(t) and Vector2(reach.x, reach.z).length() < (1.3 if step == null else float(step)):
					from.append(t + d)
		var free := from.filter(func(t: Vector2i) -> bool: return not taken.has(t))
		return {"at": at, "face": (turn * Basis(Vector3.UP, seat[1])).get_euler().y, "how": seat[2], "from": free if not free.is_empty() else from, "uid": int(item.uid)}
	).filter(func(place: Dictionary) -> bool: return not place.from.is_empty())


## A patch of ground at somebody's side, looking the way they look: {at, face, how, from, cell}, or {}.
func _grass_by(id: String) -> Dictionary:
	var where := _where(id)
	var facing := _facing(id)
	var home: Home = game.here_home()
	var around := visit.company.tile_of(id)
	var level: float = home.tile_middle(around).y
	var taken := visit.company.tiles()
	var best := {}
	var least := INF
	for x in range(-3, 4):
		for y in range(-3, 4):
			var t := around + Vector2i(x, y)
			if taken.has(t) or not game.open_at_home(t) or absf(home.tile_middle(t).y - level) > 0.1:
				continue
			var at := home.tile_middle(t) + Vector3(0, ON_GRASS.y, 0) + Basis(Vector3.UP, facing) * Vector3(0, 0, ON_GRASS.z)
			var gap := Basis(Vector3.UP, -facing) * (at - where)  # Z is the way they look.
			var far := Vector2(gap.x, gap.z).length()
			var cost := absf(far - 0.95) + 0.6 * absf(gap.z) + (1.5 if far < 0.7 or gap.z > 0.6 else 0.0)
			var under: Dictionary = game.here_sim().item_at(t)
			cost += 0.0 if under.is_empty() else (3.0 if _is_seat(under.id) else 0.4)  # Grass is softer than paving.
			if cost < least:
				least = cost
				best = {"at": at, "face": facing, "how": "floor", "from": [t] as Array[Vector2i], "cell": t}
	if best.is_empty():
		return best
	var to_them := atan2(where.x - best.at.x, where.z - best.at.z)
	if visit.company.people[id].stance.get("a", "") == "lie":  # Nobody lies looking ahead, so look at them.
		best.face = to_them
	else:
		best.face = facing + clampf(angle_difference(facing, to_them), -TURNED_IN, TURNED_IN)
	return best


func _shade_grass() -> void:
	var home: Home = game.here_home()
	for id: String in ["me"] + visit.company.people.keys():
		var person := visit.company.body(id)
		var ground: float = home.tile_middle(visit.company.tile_of(id)).y if person.action == "floor" and _sits(id) else INF
		if absf(person.position.y - ON_GRASS.y - ground) > 0.02:
			_lift_shade(id)
		elif not is_instance_valid(_shades.get(id)):
			_shades[id] = Contact.under(home, Vector2(0.50, 0.60), 0.80)
			_shades[id].position = Vector3(person.position.x, ground, person.position.z) + person.basis.orthonormalized() * Vector3(0, 0, 0.10)
			_shades[id].rotation.y = person.rotation.y


func _lift_shade(id: String) -> void:
	if is_instance_valid(_shades.get(id)):
		_shades[id].queue_free()
	_shades.erase(id)


## Two people who sat down in one place at the same moment. The host stays, and a guest finds another. Two guests wait
## unequally long, so that only one of them moves.
func _make_room() -> void:
	var on_me := ""
	if visit.away.on() and _sits("me") and not game.walker.is_walking() and game.walker._hop.is_empty():
		for id: String in visit.company.people:
			if _sits(id) and _where(id).distance_to(game.person.position) < LAP:
				on_me = id
	if on_me == "":
		_squeezed = 0
	elif _squeezed == 0:
		_squeezed = 1 if on_me == visit.party.host else randi_range(1, 5)
	else:
		_squeezed -= 1
		if _squeezed == 0:
			game.walker.stop()
			beside(on_me)


# --- Small crabs, on the host's phone -----------------------------------------------------------------------------


func _look_after_crabs() -> void:
	var group: SmallCrabs = game.crabs.at_home
	if not is_instance_valid(group) or game.crabs._scene:
		return
	if _ways == null:
		_ways = Walker.new(game.person)
		_ways._open = game.open_at_home
	_ways._middle = game.home.tile_middle
	group._find = _ways.find_path  # The usual way asks the player's own feet, and those may be down on the beach.
	_time_sitters()
	_time_naps(group)
	_keep_off(group)
	if visit._next_meeting > _last_meeting:
		_meeting = 13.0
	_last_meeting = visit._next_meeting
	_meeting -= 1.0
	if _meeting > 0.0:
		return
	_greet(group)
	_next_nap -= 1.0
	if _next_nap <= 0.0:
		_next_nap = randf_range(25.0, 45.0) if _send_to_nap(group) else 5.0


func _time_sitters() -> void:
	for id: String in ["me"] + visit.company.people.keys():
		if visit.is_in_garden(id) and (_sits(id) if id == "me" else visit.company.people[id].stance.get("a", "") in Company.SITS):
			_since[id] = float(_since.get(id, 0.0)) + 1.0
		else:
			_since.erase(id)


func _time_naps(group: SmallCrabs) -> void:
	for uid: int in _naps.keys():
		_naps[uid].left -= 1.0
		if _naps[uid].left <= 0.0 or not _since.has(_naps[uid].who) or group.find_pal(uid) == null:
			_wake(uid)
			_naps.erase(uid)
			continue
		var p := group.find_pal(uid)
		if p.pose == "" and p.then.is_empty() and p.joy <= 0.0 and p.path.is_empty() and p.hop.is_empty() and not p.held:  # Something stopped it on its way.
			group.go(p, _spot_by(group, p, _naps[uid].who), {"pose": "nap", "for": NAP, "face": _where(_naps[uid].who)})


## It may do as it likes again.
func _wake(uid: int) -> void:
	var group: SmallCrabs = game.crabs.at_home
	var p := group.find_pal(uid) if is_instance_valid(group) else null
	if p:
		p.stay = false


## Nobody sits on a crab. The one at whose feet it was keeps it for company.
func _keep_off(group: SmallCrabs) -> void:
	for p in group.pals:
		for id: String in _since:
			if p.path.is_empty() and p.hop.is_empty() and p.perch.is_empty() and not p.held and p.node.position.distance_to(_where(id)) < 0.65:
				var spot := _spot_by(group, p, id)
				if spot != p.tile:
					group.go(p, spot, {"pose": p.pose if p.pose != "hide" else "", "for": maxf(p.wait, 4.0), "face": _where(id)})
				break


func _is_idle(p: SmallCrabs.Pal) -> bool:
	return p.path.is_empty() and p.hop.is_empty() and p.perch.is_empty() and not p.held and not p.stay and p.joy <= 0.0 and p.prop == null


## Somebody's own crab. If they brought none, or it is busy, one that lives here. Never another guest's.
func _crab_for(group: SmallCrabs, id: String) -> SmallCrabs.Pal:
	var own: SmallCrabs.Pal = group.find_pal(int(visit._visitors[id].uid)) if visit._visitors.has(id) else null
	if own and _is_idle(own):
		return own
	var best: SmallCrabs.Pal = null
	for p in group.pals:
		if not p.c.has("by") and _is_idle(p) and (best == null or p.node.position.distance_to(_where(id)) < best.node.position.distance_to(_where(id))):
			best = p
	return best


## Where everybody up in the garden stands, also while the player is down on the beach.
func _tiles_taken() -> Dictionary:
	var out := {}
	for id: String in ["me"] + visit.company.people.keys():
		if visit.is_in_garden(id):
			out[visit.company.tile_of(id)] = id
	return out


## A free tile close to somebody that it can walk to, sooner in front of them than behind their back. Its own if there is none.
func _spot_by(group: SmallCrabs, p: SmallCrabs.Pal, id: String) -> Vector2i:
	var where := _where(id)
	var ahead := Basis(Vector3.UP, visit.company.body(id).rotation.y) * Vector3(0, 0, 1)
	var around := visit.company.tile_of(id)
	var level: float = game.home.tile_middle(around).y
	var taken := _tiles_taken().merged(group.tiles(p)).merged(group._now.get("taken", {}))
	var spots := []
	for x in range(-2, 3):
		for y in range(-2, 3):
			var t := around + Vector2i(x, y)
			var gap: Vector3 = game.home.tile_middle(t) - where
			gap.y = 0.0
			if taken.has(t) or not game.open_at_home(t) or absf(game.home.tile_middle(t).y - level) > 0.1 or gap.length() < 0.7:
				continue
			if _since.keys().any(func(other: String) -> bool: return other != id and _where(other).distance_to(game.home.tile_middle(t)) < 0.7):
				continue
			spots.append([gap.length() - 0.2 * gap.normalized().dot(ahead), t])
	spots.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for spot: Array in spots:
		if spot[1] == p.tile or not _ways.find_path(p.tile, {spot[1]: true}, group._now.get("taken", {})).is_empty():
			return spot[1]
	return p.tile


## Whoever has just come is found by a crab.
func _greet(group: SmallCrabs) -> void:
	for uid: int in _greets.keys():
		var p := group.find_pal(uid)
		if p == null or not visit.is_in_garden(_greets[uid]):
			_greets.erase(uid)
		elif p.path.is_empty() and p.hop.is_empty():
			if p.node.position.distance_to(_where(_greets[uid])) < 2.5:
				group.face(p, _where(_greets[uid]))
				p.joy = 0.8
				visit.party.tell("joy", {"uids": [uid]})
			_greets.erase(uid)
	for id: String in _new.keys():
		if visit.company.people.has(id) and not visit.is_in_garden(id):
			continue  # They have gone straight into a house. The crab waits for them.
		_new[id] -= 1.0
		if _new[id] > 0.0 or not visit.company.people.has(id):
			continue
		var own: int = visit._visitors[id].uid if visit._visitors.has(id) else -1
		if own >= 0 and group.find_pal(own) == null and _new[id] > -5.0:
			continue  # It isn't out of its basket yet.
		var p := _crab_for(group, id)
		if p == null and _new[id] > -20.0:
			continue
		_new.erase(id)
		if p and group.go(p, _spot_by(group, p, id), {"pose": "", "for": 7.0, "face": _where(id)}):
			_greets[int(p.c.uid)] = id


## One crab lies down beside whoever has sat longest without one. Whether one did.
func _send_to_nap(group: SmallCrabs) -> bool:
	var kept := _naps.values().map(func(n: Dictionary) -> String: return n.who)
	var best := ""
	for id: String in _since:
		if id not in kept and _since[id] > 3.0 and (best == "" or _since[id] > _since[best]):
			best = id
	var p := _crab_for(group, best) if best != "" else null
	if p == null:
		return false
	var spot := _spot_by(group, p, best)
	if spot == p.tile and p.node.position.distance_to(_where(best)) > 2.2 or not group.go(p, spot, {"pose": "nap", "for": NAP, "face": _where(best)}):
		return false
	p.stay = true
	_naps[int(p.c.uid)] = {"who": best, "left": NAP}
	return true


func _tell_yours() -> void:
	for id: String in visit.others():
		var own: int = visit._visitors[id].uid if visit._visitors.has(id) else -1
		if _told_yours.get(id, -1) != own:
			_told_yours[id] = own
			visit.party.tell("yours", {"u": own}, id)
