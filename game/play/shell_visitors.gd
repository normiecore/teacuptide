class_name ShellVisitors
extends RefCounted
## Wild animals that look in on the shell somebody raises at the bay, for what grows on it (core/raising.gd). They are the ones that
## come to a garden at home for the same plants, and are met and written down in the same way. Nobody moves in, and nobody is missed.

const EACH := 4  ## Grown plants for each kind that comes at once,
const MOST := 3  ## up to this many kinds.

var game: Node
var about: Critters
var _home: Home  ## The ground they are on.
var _key := ""


func _init(main: Node) -> void:
	game = main


## `n` is the shell that is raised, if it is in sight, or 0.
func step(dt: float, n: int, home: Home) -> void:
	if n == 0 or home != _home:
		_clear()
	if n == 0:
		return
	var light: String = game.light_now()
	var grown: Array = home.sim.state.home.plants.filter(func(p: Dictionary) -> bool: return int(p.stage) >= 2)
	var key := "%d %s %d" % [int(game.sim.state.visit.number), light, ceili(float(grown.size()) / EACH)]
	if key != _key:
		_key = key
		_call_them(home, grown, light, n)
	if about == null:
		return
	about.seats = about.seats.filter(func(s: Dictionary) -> bool: return Haunts.follow(s, home))
	for one in about.ones:
		if not one.flight.has("away") and not Haunts.follow(one.flight.get("seat", one.seat), home):
			about.lose_seat(one)
	about.step(dt, game.wildlife._now(home.to_local(game.person.global_position)))


func _call_them(home: Home, grown: Array, light: String, n: int) -> void:
	_clear()
	_key = "%d %s %d" % [int(game.sim.state.visit.number), light, ceili(float(grown.size()) / EACH)]
	_home = home
	if grown.is_empty():
		return
	about = Critters.new()
	home.add_child(about)
	about.build(game.look, home.tile_middle, func(t: Vector2i) -> bool: return Raising.has_ground(game.sim, n, t) and not Raising.plants(game.sim, n).has(Raising.square(t)))
	about.home = home
	about.noted = game.wildlife._noted
	about.befriended = game.wildlife._befriended
	about.called = game.wildlife._called
	about.seats = Haunts.home_seats(home, home.sim)
	about.apart = 2
	var likes := func(what: String) -> bool: return grown.any(func(p: Dictionary) -> bool: return p.id == what or what in game.content.plants.get(p.id, {}).get("tags", []))
	var who := Wildlife.about(game.sim, "home", light, game.wildlife.weather(), about.seat_count(), mini(MOST, ceili(float(grown.size()) / EACH)), likes)
	who = who.filter(func(a: Dictionary) -> bool: return _comes_for_plants(a.id, likes))
	if who.is_empty():  # What has come into flower there is an invitation, so somebody always comes for it.
		who = _somebody(light, about.seat_count(), likes)
	about.show_these(who, hash(_key), {}, Vector2i(2, 4), light, func(id: String) -> bool: return Wildlife.is_friendly(game.sim, id))


## One kind, as Wildlife.about() gives it: one that is known already, or the first of them to be met.
func _somebody(light: String, seats: Dictionary, likes: Callable) -> Array:
	var can := Wildlife.candidates("home", light, game.wildlife.weather(), seats, likes)
	var ids := can.keys().filter(func(id: String) -> bool: return _comes_for_plants(id, likes) and (Wildlife.has_met(game.sim, id) or Wildlife.all()[id].often == "common" and not Wildlife.is_held_back(game.sim, id)))
	var known := ids.filter(func(id: String) -> bool: return Wildlife.has_met(game.sim, id))
	if not known.is_empty():
		ids = known
	if ids.is_empty():
		return []
	var id: String = ids[absi(hash(_key)) % ids.size()]
	return [{"id": id, "kind": 0, "spot": can[id].spot, "on": "", "count": int(can[id].get("most", 1))}]


## Not those who are at home for other reasons, or for none.
func _comes_for_plants(id: String, likes: Callable) -> bool:
	return Wildlife.all()[id].where.any(func(w: Dictionary) -> bool: return w.place == "home" and w.get("likes", []).any(likes))


## Whether a touch is on one of them. Its name and a line about it are said.
func tap(at: Vector2) -> bool:
	var one: Critters.One = about.nearest(game.screen_gap.bind(at), game.REACH * 0.8) if is_instance_valid(about) else null
	if one == null:
		return false
	one.noted = true
	game.wildlife.tell(one.id, one.kind)
	return true


func _clear() -> void:
	if is_instance_valid(about):
		about.queue_free()
	about = null
	_home = null
	_key = ""
