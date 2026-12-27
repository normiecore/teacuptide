class_name Meeting
extends RefCounted
## Friends who are both playing find each other by themselves, once visits are on. Whoever is at home looks for friends who
## have the key to it, and whoever is in the kept copy of a friend's home looks for that friend. When the two are
## connected the copy becomes the home itself, where everybody stands. When the friend goes, it is a copy again, and the
## guest can stay. Nobody is asked anything, because they were let in long ago. friends/together.gd holds it.

const HEAR_FIRST := 4.0  ## Seconds a guest waits while I look for what they left by the door.
const ALONE := 2.0  ## Seconds after the last guest has gone before my home is my own again.
const OUT_FOR := 3600.0  ## Seconds before somebody I have sent home comes in by themselves again.
const KEY_CHANGES := 120.0  ## And before somebody does who is no friend any more. By then my home has another key, and if we make up they can come at once.
const DIFFERS_FOR := 1200.0  ## And before a friend and I try again after our games turned out to be of different versions. Neither can be together with the other until both are up to date, and then the game has been started afresh.
const SAY_AFTER := 3.0  ## Seconds somebody waits before I hear of it, when I am busy with something.

var together: Together
var pal := {}  ## The friend whose home I am in while they are there too, and {} otherwise. Out in their copy, it is Away.pal.
var _hold := HEAR_FIRST
var _asked := false  ## Whether I have looked by the door for those who wait now.
var _alone := 0.0
var _waited := 0.0
var _said := false  ## I heard that somebody waits for me.
var _said_up := false  ## I heard, down on a friend's beach, that they are home.
var _sent_away := {}  ## IDs of those I have sent home, and until when. They can still go to the copy.
var _differ := {}  ## IDs of those whose game is of another version than mine, and until when I leave them be.
var _told_differ := {}  ## IDs of those I have said that about.
var _host_differs := 0.0  ## The same for the friend in whose copy I am: until when.
var game: Node:
	get: return together.game


func _init(of: Together) -> void:
	together = of


## Whom to look for now, as Door.quietly takes it: [whether it is my home, the secret], or [].
func _wanted() -> Array:
	if not Friends.on() or not together.door.can() or not together.neighbours.is_open() or together.away.on() and _friend().is_empty():
		return []
	if together.away.on():
		if game.clock.now() < _host_differs:
			return []
		var theirs := Visits.live(_friend().get("key", ""))
		return [false, theirs] if theirs != "" else []
	var key: String = Visits.of(game.sim).key
	return [true, Visits.live(key)] if key != "" and not Visits.friends(game.sim).is_empty() else []


## The friend whose home I am in, whether they are there or not.
func _friend() -> Dictionary:
	return together.away.pal if not together.away.pal.is_empty() else pal


## Whether what goes on now came about by itself.
func is_on() -> bool:
	return together.door.quiet_for != ""


## Somebody I am looking for out here has let me in, or is about to.
func is_calling() -> bool:
	return is_on() and together.party == null and together.away.on()


func step(dt: float) -> void:
	if not together.away.on():
		pal = {}
		_host_differs = 0.0  # Whoever goes over again wants to know how it is now.
	else:
		_said = false
	if together._turning or game.mode in [game.Mode.LOADING, game.Mode.WAKING, game.Mode.NAMING]:
		return
	var door := together.door
	if together.party == null and not door.is_leaving():
		var to := _wanted()
		if to.is_empty():
			door.stop_quietly()
		elif door.quiet_for != Door.who_for(to[0], to[1]):
			door.quietly(to[0], to[1])
	if is_on() and not together.away.on():
		_let_in(dt)
		_end_alone(dt)


# --- At my own home -----------------------------------------------------------------------------------------------


## Whoever knocks knows my key, so they may come in. I finish what I am doing first.
func _let_in(dt: float) -> void:
	var gate := together.door.gate
	var waiting := together._knocks.filter(gate.is_waiting)
	for id: String in waiting.filter(func(w: String) -> bool: return _stays_out(w)):
		gate.turn_away(id)
		waiting.erase(id)
	together._knocks = waiting
	if waiting.is_empty():
		_asked = false
		_hold = HEAR_FIRST
		_waited = 0.0
		if _said and together.party == null:  # They went before I was back, and I would be looking for them.
			if not _is_free() or game.hud.toast_text() != "":
				return
			together.say("friend_went", {}, 5.0)
		_said = false
		return
	if not _asked:
		_asked = true
		together.neighbours.look_at_door()
	_hold = _hold - dt if together.neighbours.is_at_door() else 0.0
	if _hold > 0.0:
		return
	if together.party == null:
		_waited += dt
		if not _is_free():
			if _waited > SAY_AFTER and not _said and game.hud.toast_text() == "" and not game.hud.is_open():
				_said = true
				together.say("friend_waits", {}, 6.0)
			return
		together.begin_at_home()
		_alone = 0.0
	for id: String in waiting:
		_differ.erase(id)
		gate.open(id)


## I sent them home, or their game was of another version and still is, as far as I can tell.
func _stays_out(id: String) -> bool:
	var now: float = game.clock.now()
	return now < float(_sent_away.get(id, 0.0)) or now < float(_differ.get(id, 0.0)) and together.door.gate.people[id].game != Party.VERSION


func _is_free() -> bool:
	return game.mode in [game.Mode.HOME, game.Mode.PROW, game.Mode.LOOKING, game.Mode.SHORE] and not game.stories.is_showing() and not game.hud.is_open() \
			and not game.hud.cloth.open and not game.hands.busy() and not game.postcards.is_open() and not game.travel.busy and not game.build.on


## With nobody here any more everything is as it was before they came. Not while the next one is at the door, or they would
## be cut off and have to find us again.
func _end_alone(dt: float) -> void:
	_alone = _alone + dt if together.party and together.party.people.is_empty() and together._knocks.is_empty() else 0.0
	if _alone > ALONE:
		_alone = 0.0
		together.stop()


func sent_home(id: String, out_for := OUT_FOR) -> void:
	if is_on():
		_sent_away[id] = game.clock.now() + out_for


## Their game can't be together with mine. I hear of it once, and they stay outside, or my home would open and close for
## them over and over.
func guest_differs(id: String) -> void:
	if not together.hosting() or not together.party.people.has(id):
		return
	if not _told_differ.has(id):
		_told_differ[id] = true
		together.say("guest_differs", {}, 8.0)
	if is_on():
		_differ[id] = game.clock.now() + DIFFERS_FOR
		together.party.send_home(id)
		together.door.gate.send_home(id, false)


## Whether somebody would be here now if our games were of the same version. The Friends page says so.
func is_apart_by_version() -> bool:
	var now: float = game.clock.now()
	return now < _host_differs if together.away.on() else _differ.values().any(func(until: float) -> bool: return now < until)


# --- At a friend's ------------------------------------------------------------------------------------------------


## Their home is here as it is now. Whether the copy can give way to it at once.
func can_join() -> bool:
	return not together._turning and game.mode == game.Mode.VISITING and game.shore == null and not together.away.pal.is_empty() \
			and (_is_same_place(together._coming) or not game.hud.is_open() and not game.hud.cloth.open and not game.postcards.is_open())


## Whether the giant crab stands where it does in the copy. If not the page is turned, which would close whatever is open.
func _is_same_place(state: Dictionary) -> bool:
	var crab: Dictionary = together.away.sim.state.crab
	return state.crab.place == crab.place and state.crab.next_place == crab.next_place


## On their beach there is no company, so the player hears that somebody is up in the garden.
func call_up() -> void:
	if game.shore != null and not _said_up and game.hud.toast_text() == "" and not game.hud.is_open():
		_said_up = true
		together.say("friend_home_up", {"name": together.host_name()}, 6.0)


## They went out again before I was up there. Said only to somebody who heard that they were home.
func gone_again(name: String) -> void:
	if _said_up and game.shore != null:
		_said_up = false
		together.say("host_out", {"host": name}, 6.0)


## The friend whose copy I am in is home, and their game is of another version. I hear of it once and stay in the copy.
func host_differs() -> void:
	if _host_differs == 0.0:
		together.say("host_differs", {"name": together.host_name()}, 8.0)
	_host_differs = game.clock.now() + DIFFERS_FOR


## The copy becomes the home itself. Where the giant crab has gone elsewhere since, the page is turned.
func join(state: Dictionary) -> void:
	var away := together.away
	pal = away.pal
	pal.visited_utc = game.clock.now()
	_said_up = false
	var of := together.party
	if _is_same_place(state):
		away.join(state)
		return
	together._turning = true
	game.hud.close()
	await game._turn_page(func() -> void:
		if together.party == of and not away.pal.is_empty():  # Otherwise they have gone again, and it stays a copy.
			away.join(state)
		elif not away.pal.is_empty():
			pal = {})
	together._turning = false


## They have gone, and I am still in their garden.
func can_stay(why: String) -> bool:
	return is_on() and why != "sent" and not pal.is_empty() and together.away.on() and together.neighbours.is_open() and Visits.knows(game.sim, pal)


func stay() -> void:
	if together.away.room_number() > 0:  # A kept copy has no rooms.
		together.away.indoors.out_now()
	var whose := pal
	pal = {}
	together.away.keep(whose, together.neighbours.copies.get(int(whose.uid), {}))
