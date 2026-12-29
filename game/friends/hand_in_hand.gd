class_name HandInHand
extends RefCounted
## Two people who hold hands go through doors together: into a house, out of it, up the stairs and down again. Whoever goes
## first says where they are ("down", friends/together.gd), as always, and the phone of the other goes there by itself, by the
## same doors as a touch would. It doesn't matter who leads. friends/together.gd holds it.
## Whoever can't come stays where they are and lets go: with a page open for long, or if that room isn't on their phone.
## A hand that is let go, or a line that drops, leaves everybody where they are.

const PATIENCE := 20.0  ## Seconds to finish what is on the screen, and for the other to come.
const NO_ROOM := 6.0  ## Seconds for the room to reach this phone.
const JUST_NOW := 3.0  ## Seconds after going through a door in which whoever is led comes to me, and not I to them.

var together: Together
var joining := ""  ## Whom I have chosen to go after with one touch, without a hand, or "".
var going_after := ""  ## Whom I follow through a door just now, or "".
var _called_by := ""  ## Whoever I lead, who has gone through a door by themselves.
var _behind := 0.0  ## Seconds since we were parted.
var _waits_until := 0.0  ## I am led and have gone first. Until then they may still come.
var _was_at := 0  ## My place before this one.
var _went_at := -99.0  ## When I last went through a door that nobody had led me to.
var _to_a_door := 0.0  ## I am led and have touched a door. Until then I needn't have set out.
var game: Node:
	get: return together.game


func _init(of: Together) -> void:
	together = of


func _leader() -> String:
	return together.company.hands.get("me", "")


## Whether this is somebody whose hand I hold, whichever way round.
func holds(id: String) -> bool:
	return id != "" and (_leader() == id or together.company.hands.get(id, "") == "me")


# --- Going first --------------------------------------------------------------------------------------------------


## I am led, and touch a door: that is no letting go. The one who leads comes along.
func touches_a_way(at: Vector2) -> bool:
	if not _is_way(at):
		return false
	_to_a_door = together._time + 0.5
	return true


func _is_way(at: Vector2) -> bool:
	if game.shore:
		return false  # A touch on the crab is on no ground.
	var home: Home = game.here_home()
	if home is Room:
		return (home.door_points() + home.side_points() + home.stair_points()).any(func(p: Vector3) -> bool: return game.screen_gap(home.to_global(p), at) < 30.0)
	return Rooms.LEVELS.has(game.hands.thing_at(at).get("id", "")) or not game.stories.house_through(at, game.here_sim(), home).is_empty()


## Whether I am on my own way to a door, and not to be led back from it.
func goes_first() -> bool:
	if _to_a_door > 0.0 and together._time > _to_a_door and not game.walker.is_walking() and game.mode != game.Mode.MOVING:
		_to_a_door = 0.0
	return _to_a_door > 0.0


## I have gone through a door.
func went() -> void:
	var leader := _leader()
	if going_after == "":
		_went_at = together._time
	_waits_until = 0.0
	if leader != "" and going_after != leader and together.place_of(leader) == _was_at:
		_waits_until = together._time + PATIENCE
	_to_a_door = 0.0
	_behind = 0.0
	if going_after == "":
		_called_by = ""


# --- Coming along -------------------------------------------------------------------------------------------------


## Somebody has gone through a door. `after_me` if they only came along with me.
func heard(id: String, after_me: bool) -> void:
	if id == _leader():
		_waits_until = 0.0
	elif holds(id) and not after_me and together._time - _went_at > JUST_NOW:
		_called_by = id


## Whom I should be with and am not, or "".
func _whom() -> String:
	var leader := _leader()
	if leader != "" and _waits_until == 0.0 and _is_elsewhere(leader):
		return leader
	if holds(_called_by) and _is_elsewhere(_called_by):
		return _called_by
	if joining != "":
		if together.company.people.has(joining) and (_is_elsewhere(joining) or together.company.people[joining].between):
			return joining
		joining = ""
	_called_by = ""
	return ""


func _is_elsewhere(id: String) -> bool:
	return together.company.people.has(id) and not together.company.people[id].between and together.place_of(id) != together.my_place()


func step(dt: float) -> void:
	var leader := _leader()
	_was_at = together.my_place()
	if game.mode != game.Mode.MOVING:
		going_after = ""
	if _waits_until > 0.0:
		if leader == "" or not _is_elsewhere(leader):
			_waits_until = 0.0
		elif together._time > _waits_until:
			_part(leader)
			return
	var whom := _whom()
	if whom == "" or together.company.people[whom].between:
		_behind = 0.0
		return
	if together.party.is_away(whom) or together.party.has_slipped(whom):
		return  # Hands are let go when they are back. Until then nobody knows where they are.
	_behind += dt
	var to := together.place_of(whom)
	if to > 0 and to != Together.BEACH and together.my_place() != Together.BEACH and _house_of(to).is_empty():
		if _behind > NO_ROOM:
			_part(whom)
	elif _behind > PATIENCE and game.mode != game.Mode.MOVING:
		_part(whom)
	elif _is_free():
		_go(whom, to)


func _is_free() -> bool:
	return game.mode in [game.Mode.HOME, game.Mode.VISITING, game.Mode.SHORE] and not game.crabs.busy() and not together.start.is_on() and not game.close.is_on() and not together._turning and not game.hud.is_open() and not game.hud.cloth.open \
			and not game.hud.framing and not game.build.on and not game.hands.busy() and not game.postcards.is_open()


## The house in the garden that a room is in, if there is a way into that room on this phone.
func _house_of(n: int) -> Dictionary:
	var away: Away = together.away
	if away.on():
		if not away.rooms.has(n) or not away.rooms.has(Loft.below(n)):
			return {}
		return _in_garden(away.sim, func(i: Dictionary) -> bool: return int(i.uid) == int(away.rooms[n].house))
	if not Rooms.all(game.sim).has(str(n)):
		return {}
	return _in_garden(game.sim, func(i: Dictionary) -> bool: return int(i.get("room", 0)) == Loft.below(n))


func _in_garden(sim: Sim, is_it: Callable) -> Dictionary:
	for item: Dictionary in Rooms.garden(sim).items:
		if Rooms.LEVELS.has(item.id) and is_it.call(item):
			return item
	return {}


## One door or one flight of stairs nearer to them. Somebody two doors away is reached in two.
func _go(whom: String, to: int) -> void:
	var here := together.my_place()
	var doors: Node = together.away.indoors if together.away.on() else game.rooms
	going_after = whom
	if here == Together.BEACH:
		if together.away.on():
			together.away.go_up()
		else:
			game.ashore.go_up()
	elif here == 0 and to == Together.BEACH:
		if together.away.on():
			together.away.go_down()
		elif game.ashore.can_go():
			game.ashore.go_down()
	elif here == 0:
		var house := _house_of(to)
		doors.enter(house, game.stories.is_beside_door(game.here_sim(), house))
	elif to > 0 and to != Together.BEACH and Loft.below(to) == Loft.below(here):
		doors.climb()
	else:
		doors.leave(to == 0 and _left_by_side(whom))
	if game.mode != game.Mode.MOVING:  # The door didn't open after all.
		going_after = ""


## Whether they came out into the drawn room beside the house, and not at its front door.
func _left_by_side(whom: String) -> bool:
	var sim: Sim = game.here_sim()
	var house := _house_of(together.my_place())
	return together.in_garden(func() -> bool:
		var line: Array = House.plan(sim).joins.get(int(house.get("uid", -1)), [])
		var tile: Vector2i = together.company.people[whom].goal
		return not line.is_empty() and House.plan(sim).rooms.any(func(r: Array) -> bool: return line[0] in r and tile in r))


## We can't be together just now. I stay, and let go.
func _part(id: String) -> void:
	_called_by = ""
	_waits_until = 0.0
	_behind = 0.0
	joining = ""
	if holds(id):
		together._let_go(id)
	together.say("not_along", {"name": together.called(id)})
