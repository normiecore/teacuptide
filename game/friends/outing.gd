class_name Outing
extends VisitPart
## Going somewhere together. Somebody picks an outing (core/outings.gd), everybody who is over is asked, and whoever says yes
## is taken there: the crab walks if it has to, they go down to the beach, and at the end the outing begins for them by
## itself. Nobody is moved who hasn't said yes, and nobody is waited for for ever. What happens there is the outing's own.
##
##   begin(ID)           I want to go, and ask whoever is here. Alone it only goes
##   still_coming(ID)    ids of friends who have said yes and aren't at it yet
##   stop()              I have thought better of it
##
## Only the host's crab can walk, so a guest who wants to go further asks, and goes when the host does.
## The ride there goes by at once when everybody who is going has touched Skip the walk. Nobody is hurried by somebody else.
## Said between phones: out_skip {}, I'd like to skip it; out_skipped {}, it has gone by; out_ask {i}, would you like to; out_yes {i}, I'm coming; out_no {i}, I'm not, or not any more.

const ASKS_FOR := 40.0  ## Seconds the question stays.
const PATIENCE := 150.0  ## And how long somebody on their way is waited for. The crab may have a long walk.
const TRIES := 1.0
const HOPES := 3600.0  ## Seconds that somebody who was asked from afar may take to come over.

var going := ""  ## The outing I am on my way to.
var _coming := {}  ## Friends on their way: id to {i, t}.
var _asked_by := {}  ## Who asked me, and for what.
var _by_crab := false  ## Host: the crab is on its way there, and then the last steps come by themselves.
var hopes_for := {}  ## What a friend at their own home was asked to: {i, t}. Once they are here it is offered again.
var pages: OutingPages
var _skips := {}  ## Who would like to skip this ride, me as "me".
var _look := 0.0
var _down := 0.0


func build() -> void:
	pages = OutingPages.new(self)


func began() -> void:
	_forget()


func ended() -> void:
	_forget()


func _forget() -> void:
	going = ""
	_coming.clear()
	_asked_by.clear()
	_skips.clear()
	_by_crab = false


func went(id: String) -> void:
	_coming.erase(id)
	_asked_by.erase(id)
	_skips.erase(id)
	_skip_now()


func _part(id: String) -> Pastime:
	return game.pastimes.named(Outings.part_of(id))


func _say(key: String, with := {}) -> String:
	return Friends.say_in("outing", key, with)


# --- Asking -----------------------------------------------------------------------------------------------------------


func begin(id: String) -> void:
	if Outings.about(id).is_empty():
		return
	var why := _part(id).can_go()
	if why != "":
		game.hud.say(why, 5.0)
		return
	if not visit.others().is_empty():
		visit.party.tell("out_ask", {"i": id})
		game.hud.say(_say("asked"), 3.5)
	_set_off(id)


func stop() -> void:
	if going != "" and visit.party:
		visit.party.tell("out_no", {"i": going})
	going = ""
	_by_crab = false


func still_coming(id: String) -> Array:
	return _coming.keys().filter(func(w: String) -> bool: return _coming[w].i == id and visit.alongside.who.get(w, "") != Outings.part_of(id))


func told(from: String, what: String, with: Dictionary) -> bool:
	if what == "out_skip":
		if not _skips.has(from) and _rides():
			_skips[from] = true
			if not _skips.has("me") and going != "":
				game.hud.say(_say("skips", {"name": visit.called(from)}), 4.0)
			_skip_now()
		return true
	if what == "out_skipped":
		if visit.away.on() and from == visit.party.host:
			game.view.blink()
		return true
	if what not in ["out_ask", "out_yes", "out_no"]:
		return false
	var id: String = with.i if with.get("i") is String and not Outings.about(with.i).is_empty() else ""
	if id == "":
		return true
	match what:
		"out_ask":
			if not _coming.has(from) or _coming[from].i != id:
				_coming[from] = {"i": id, "t": 0.0}
			_asked_by[from] = id
			if going == id:
				visit.party.tell("out_yes", {"i": id})
			else:
				_ask(from, id)
		"out_yes":
			if not _coming.has(from):
				game.hud.say(_say("yes", {"name": visit.called(from)}), 3.0)
			_coming[from] = {"i": id, "t": 0.0}
		"out_no":
			if _coming.get(from, {}).get("i", "") == id:
				_coming.erase(from)
				if going == id or _is_at(id):
					game.hud.say(_say("off", {"name": visit.called(from)}), 3.0)
			_asked_by.erase(from)
	return true


func _ask(from: String, id: String) -> void:
	var one := Outings.about(id)
	var far: bool = visit.hosting() and one.at != "home" and game.content.landing_of(one.at) != game.sim.state.crab.place
	var words := _say("asks_far" if far else "asks", {"name": visit.called(from), "ask": one.ask, "place": game.content.place_in(game.content.landing_of(one.at)) if far else ""})
	visit.answers.offer(from, words, _yes.bind(id), ASKS_FOR, true, func() -> bool: return _asked_by.get(from, "") == id and going == "" and not _is_at(id), true)


func _yes(id: String) -> void:
	visit.party.tell("out_yes", {"i": id})
	_set_off(id)


func _is_at(id: String) -> bool:
	return game.pastimes.is_on() and game.pastimes.now.id == Outings.part_of(id)


# --- Getting there ------------------------------------------------------------------------------------------------------


func _set_off(id: String) -> void:
	going = id
	_skips.clear()
	_look = 0.0
	_down = 0.0
	_by_crab = false
	var at: String = Outings.about(id).at
	if visit.away.on():
		if at != "home" and _landing(at) != visit.away.sim.state.crab.place and _coming.get(visit.party.host, {}).get("i", "") != id:  # Whoever said yes to them knows.
			game.hud.say(_say("host_first", {"name": visit.called(visit.party.host)}), 5.0)
	elif at != "home" and not _is_there(at):
		_by_crab = game.travel.go_to_place(at, func() -> void: _by_crab = false)
		if not _by_crab:
			game.hud.say(_say("cant", {"crab": game.sentence_name(), "place": game.content.place_in(at)}), 4.0)
			stop()


# --- The ride there --------------------------------------------------------------------------------------------------------


## Whether the crab here is on its way, with some way to go.
func _rides() -> bool:
	var sim: Sim = game.here_sim()
	return sim.is_walking() and sim.walk_progress(visit.away.now() if visit.away.on() else game.clock.now()) < 0.9


func may_skip() -> bool:
	return going != "" and not _skips.has("me") and _rides()


func skip() -> void:
	if not may_skip():
		return
	_skips["me"] = true
	visit.party.tell("out_skip", {})
	var still := _still_ride()
	if not still.is_empty():
		game.hud.say(_say("skips_too", {"names": Friends.listed(still.map(visit.called))}), 4.0)
	_skip_now()


## Those who are coming along and haven't touched it.
func _still_ride() -> Array:
	return _coming.keys().filter(func(w: String) -> bool: return not _skips.has(w))


## The crab is the host's.
func _skip_now() -> void:
	if _skips.is_empty() or visit.away.on() or visit.party == null or not _still_ride().is_empty() or going != "" and not _skips.has("me"):
		return
	_skips.clear()
	if _rides() and game.sim.skip_walk(game.clock.now()):
		visit.party.tell("out_skipped", {})
		game.view.blink()
		game.save()


func _landing(at: String) -> String:
	return game.content.landing_of(at)


## Whether I stand where it begins.
func _is_there(at: String) -> bool:
	if at == "home":
		return game.shore == null and not game.rooms.on() and visit.my_place() == 0
	return game.shore != null and game.shore.parts().any(func(part: Shore) -> bool: return part.place == at)


## Somebody has come over. If I had asked for company, this is when we can go.
func came(id: String) -> void:
	if hopes_for.is_empty():
		return
	var what: String = hopes_for.i
	hopes_for = {}
	visit.answers.offer(id, _say("now", {"name": visit.called(id), "what": Outings.about(what).name}), begin.bind(what), ASKS_FOR * 2.0, true, func() -> bool: return going == "" and not _is_at(what), true)


## Also for somebody who is alone: main.gd calls it every frame.
func step_always(dt: float) -> void:
	if not hopes_for.is_empty():
		hopes_for.t += dt
		if hopes_for.t > HOPES:
			hopes_for = {}
	for w: String in _coming.keys():
		_coming[w].t += dt
		if _coming[w].t > PATIENCE or visit.alongside.who.get(w, "") == Outings.part_of(_coming[w].i):
			_coming.erase(w)
	if going == "":
		return
	if _is_at(going):
		going = ""
		return
	_look -= dt
	if _look > 0.0 or not _is_free():
		return
	_look = TRIES
	var at: String = Outings.about(going).at
	if _is_there(at):
		if _part(going).may_join():
			var there: Array = visit.alongside.at(Outings.part_of(going))
			if there.is_empty():
				_part(going).go_to()
			else:
				_part(going).join(there[0])
			_down += 1.0
			if _down > 8.0:  # Something is in the way. They can touch it themselves.
				stop()
		return
	if visit.away.on():
		if at == "home":
			visit.away.go_up()
		elif game.shore == null and _landing(at) == visit.away.sim.state.crab.place and visit.away.sim.state.crab.get("state", "") != "walking":
			visit.away.go_down()
	elif at == "home" and game.shore != null:
		game.ashore.go_up()
	elif at != "home" and game.shore == null and _landing(at) == game.sim.state.crab.place and not game.sim.is_walking() and game.travel.going() == "":
		game.ashore.go_down()


func _is_free() -> bool:
	return (game.mode in [game.Mode.HOME, game.Mode.VISITING, game.Mode.SHORE] or game.mode == game.Mode.PROW and not game.travel.busy) and not game.pastimes.is_on() and not game.walker.is_walking() and not game.hud.is_open() and not visit.start.is_on() and not visit._turning
