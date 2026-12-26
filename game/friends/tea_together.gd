class_name TeaTogether
extends VisitPart
## Tea at the host's table with friends over. The host pours, and every phone shows its own pot going round. Whoever sits
## down there has a cup, and the others see them drink. The host's phone alone says that there is tea; what is left in a cup
## is only shown, so nothing is lost when two phones don't agree on it.
## Said between phones: tea {u, n, in, l, c}, from the host: table u has a pot of l ([[plant, dried]]), cold or not, in the
## place `in`; n is new for each pot, and u 0 is the end of it. sip {p} and more {p}, from anybody: I drink from the cup at
## that place, or the pot comes round to it again.

const Pouring := preload("res://play/home/kitchen.gd")
const DRINKS := 2.4  ## Seconds a cup is in somebody's hand.
const LOOKS_AGAIN := 1.5  ## Seconds before tea that has gone from this phone is laid again, if the host still says there is some.

var _poured := 0  ## Host: the pot the others have been told of.
var _tea := {}  ## Guest: what the host has said, tidied.
var _wait := 0.0
var _said := 0  ## The pot of which the player has read that there is a cup for them.
var _up := {}  ## Whose hand holds a cup, "me" for the player: {left, place, body}.
var _heard := false


func began() -> void:
	if not _heard:
		_heard = true
		game.tea.sipped.connect(func(place: int) -> void: _tell_of(place, "sip"))
		game.tea.topped.connect(func(place: int) -> void: _tell_of(place, "more"))
	_forget()


func ended() -> void:
	_forget()


func moved_place() -> void:
	_put_down("me")


func went(id: String) -> void:
	_put_down(id)


func came(_id: String) -> void:
	if visit.hosting():
		game.tea_guests.thank_all()  # They make room for company from further off.


## Host: somebody has my home up now, or has missed something.
func tell_to(id: String) -> void:
	if _poured > 0 and not game.tea.table().is_empty():
		visit.party.tell("tea", _about(), id)


func _forget() -> void:
	for who: String in _up.keys():
		_put_down(who)
	_poured = 0
	_tea = {}
	if game.tea and game.tea.is_visiting():
		game.tea.clear()


# --- The host's side --------------------------------------------------------------------------------------------------


func _about() -> Dictionary:
	var tea: TeaTable = game.tea
	return {"u": int(tea.table().uid), "n": tea.pots, "in": visit.my_place(), "l": tea.leaves.map(func(l: Dictionary) -> Array: return [l.id, l.get("dry", false)]), "c": tea.is_cold()}


func _host() -> void:
	var now: int = 0 if game.tea.table().is_empty() else game.tea.pots
	if now != _poured:
		_poured = now
		visit.party.tell("tea", _about() if now > 0 else {"u": 0})


func _tell_of(place: int, what: String) -> void:
	if visit.is_together() and visit.party and not visit.others().is_empty():
		visit.party.tell(what, {"p": place})


# --- The guest's side -------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	for who: String in _up.keys():
		_up[who].left -= dt
		if _up[who].left <= 0.0:
			_put_down(who)
	if visit.hosting():
		_host()
		return
	if not visit.away.on():
		return
	game.tea.step(dt)
	_wait -= dt
	if _tea.is_empty() or _wait > 0.0 or int(game.tea.table().get("uid", 0)) == _tea.u or _tea["in"] != visit.my_place():
		return
	_wait = LOOKS_AGAIN
	var table: Dictionary = game.here_sim().by_uid(_tea.u)
	if table.get("id", "") in Meals.TABLES and not Tea.pot_on(table).is_empty() and game.here_home().things.has(_tea.u):  # What was set down for it may still be on its way.
		game.tea.fill(table, _tea.leaves, _tea.cold)


## Anything may come from another phone.
static func tidy(with: Dictionary) -> Dictionary:
	var u := Friends.whole(with.get("u"))
	if u <= 0:
		return {}
	var leaves := []
	for l: Variant in with.l.slice(0, Tea.MOST) if with.get("l") is Array else []:
		if l is Array and l.size() == 2 and l[0] is String and Tea.can_go_in(l[0]):
			leaves.append({"id": l[0], "dry": Friends.yes(l[1])})
	return {"u": u, "n": Friends.whole(with.get("n")), "in": clampi(Friends.whole(with.get("in")), 0, 99), "leaves": leaves, "cold": Friends.yes(with.get("c"))}


func told(id: String, what: String, with: Dictionary) -> bool:
	match what:
		"tea":
			if visit.away.on() and visit.party and id == visit.party.host and visit.party.may(id, "tea", 4.0, 1.0):
				_tea = tidy(with)
				_wait = 0.0
				if game.tea.is_visiting():
					game.tea.clear()
		"sip", "more":
			var place := Friends.whole(with.get("p"), -1)
			if not visit.party.may(id, "sip", 4.0, 1.0) or visit.place_of(id) != visit.my_place() or not game.tea.cup_at(place) or game.shore:
				return true
			if what == "more":
				game.tea.top_up(place)
			elif not _is_in_hand(place):
				game.tea.sip(place)
				_take_up(id, place)
		_:
			return false
	return true


# --- Drinking ---------------------------------------------------------------------------------------------------------


func _is_in_hand(place: int) -> bool:
	return _up.values().any(func(cup: Dictionary) -> bool: return cup.place == place)


func _take_up(who: String, place: int) -> void:
	_put_down(who)
	var body := visit.company.body(who)
	body.hold_bowl(game.look, Pouring._cup_of(game.tea.color(), game.tea.is_cold()))
	body.sipping = true
	game.tea.lift(place, true)
	_up[who] = {"left": DRINKS, "place": place, "body": body}


func _put_down(who: String) -> void:
	if not _up.has(who):
		return
	var cup: Dictionary = _up[who]
	_up.erase(who)
	game.tea.lift(cup.place, false)
	if is_instance_valid(cup.body):
		cup.body.sipping = false
		cup.body.hold_bowl(game.look, null)


## A guest touches the table, or a chair at it. They sit down with a cup, and every touch after that is a sip.
func use(thing: Dictionary) -> bool:
	if not visit.away.on() or game.tea.table().is_empty():
		return false
	var sim: Sim = game.here_sim()
	var table: Dictionary = game.tea.table()
	var place := -1
	if thing.id in Meals.CHAIRS:
		var of := Meals.place_of(sim, thing)
		if of.is_empty() or int(of[0].uid) != int(table.uid):
			return false
		place = of[1]
	elif int(thing.uid) != int(table.uid):
		return false
	var mine := _my_place(table)
	if mine >= 0 and (place < 0 or place == mine):
		_drink(mine)
		return true
	if place < 0:
		place = _free_place(table)
	if place < 0:
		visit.say("tea_full", {}, 4.0)
		return true
	game.hands.touched(thing.id)
	var uid := int(table.uid)
	game.uses.sit(Meals.chair_at(sim, table, place), func() -> void:
		if int(game.tea.table().get("uid", -1)) == uid:
			_drink(place))
	return true


func _seat_at(table: Dictionary, place: int) -> Vector3:
	var chair := Meals.chair_at(game.here_sim(), table, place)
	return game.here_home().things[int(chair.uid)].position if not chair.is_empty() and game.here_home().things.has(int(chair.uid)) else Vector3.INF


## Where the player sits at this table, or -1.
func _my_place(table: Dictionary) -> int:
	if game.person.action != "sit":
		return -1
	for place: int in Holds.ROOM[table.id]:
		if game.person.position.distance_to(_seat_at(table, place)) < 0.6:
			return place
	return -1


## The nearest chair with nobody on it, one with a cup before it first, or -1.
func _free_place(table: Dictionary) -> int:
	var best := -1
	var least := INF
	for place: int in Holds.ROOM[table.id]:
		var at := _seat_at(table, place)
		if at == Vector3.INF or visit.company.people.values().any(func(g: Company.Guest) -> bool: return not g.down and g.stance.get("a", "") in Company.SITS and (g.stance.at as Vector3).distance_to(at) < 0.6):
			continue
		var gap: float = at.distance_to(game.person.position) + (0.0 if game.tea.cup_at(place) else 50.0)
		if gap < least:
			least = gap
			best = place
	return best


func _drink(place: int) -> void:
	if _up.has("me") or game.tea.is_pouring() and not game.tea.is_left(place):
		return
	if not game.tea.cup_at(place):  # There is a dish before them.
		return
	if not game.tea.is_left(place):
		game.tea.top_up(place)
		_tell_of(place, "more")
		return
	game.tea.sip(place)
	_take_up("me", place)
	_tell_of(place, "sip")
	Kitchen.drunk(game.sim, game.clock.now(), game.tea.is_cold())
	if _said != _tea.get("n", 0):
		_said = _tea.get("n", 0)
		visit.say("tea_cup", {"tea": Tea.name_of(game.tea.blend(), game.tea.is_cold())}, 4.0)
