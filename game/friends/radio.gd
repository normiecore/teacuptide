class_name Radio
extends Node
## A small radio, for friends who are each at their own home. When both are playing one calls the other and they write to
## and fro. Otherwise a line is left, and waits by the friend's door: core/radio_lines.gd.
##
## A call comes in the way a visit does. Every phone at home looks for friends who have its key (meeting.gd), and whoever
## calls looks for that one friend. They show at the gate that it is a call (gate.gd), so nobody appears in the garden and no
## home is sent. From then on it is a Party of its own, apart from Together.party, and both go on playing by themselves.
## Whoever was called is the host of it, and other friends of theirs can call and join, up to four.
## Somebody with visitors, at a friend's or on another call isn't rung. The caller hears no more than that there is no answer,
## which is also what they hear when they aren't wanted.
## Said on a call: line {t}, over {} for "come over to mine", coming {} for the yes to that.

const CALL_FOR := 90.0  ## Seconds before nobody answers.
const RING_EVERY := 5.0  ## Between two rings that can be heard.
const HOME_AFTER := 20.0  ## Two people who call each other would both be out looking. The one with the lower code goes home now and then,
const HOME_FOR := 12.0  ## for so long, and is found there.
const MOST_HEARD := 30  ## Lines of a call, to read again and to report.
const SILENT := 20.0  ## Seconds a call may take to begin once it was answered.
const REST := 0.6  ## Seconds between two lines of mine.
const SOON := 5.0  ## After something was read or left, before the next round.

var together: Together
var party: Party  ## The call, or null.
var calling := {}  ## The friend I am calling, or {}.
var ringing := {}  ## Who is calling me: ID to friend.
var with := {}  ## Who is on the call: ID to friend, or {} for a friend's friend.
var lines := []  ## {id, name, text, pal}. An `id` of "me" is the player.
var waiting := {}  ## What was left for me and I have read since the game opened, or not yet: a friend's number to [{n, at, text}].
var mine := {}  ## What I have left since then, by number. My home keeps only the locked text.
var pages: RadioPages
var cards: CardPost
var _names := {}  ## What each on the call is called, for when they have gone.
var _left := 0.0
var _home_in := 0.0  ## While I call: until I look the other way, and whether I am at home for it.
var _is_home := false
var _rings_in := 0.0
var _heard_ring := false  ## They have been asked whether they want to answer.
var _next := 0.0
var _time := 0.0
var _busy := false
var _alone := 0.0  ## Seconds a call has been open with nobody heard on it.
var _last: Party  ## The one that has ended may still be in the middle of telling so.
var game: Node:
	get: return together.game


func _init(of: Together) -> void:
	together = of


func build() -> void:
	pages = RadioPages.new(self)
	add_child(pages)
	pages.build()
	cards = CardPost.new(self)
	add_child(cards)
	together.door.unanswered.connect(_unanswered)


func words(what: String, fill := {}) -> String:
	return together._start_name(Friends.say_in("radio", what, fill))


func called(pal: Dictionary) -> String:
	return Visits.called(game.sim, pal)


# --- Who may ------------------------------------------------------------------------------------------------------


## Whether this phone lets the player write to others at all. Apple says so once somebody has signed in.
func is_allowed() -> bool:
	return Visits.on() and Sixteen.may() and together.chat.is_allowed()


func is_turned_on() -> bool:
	return is_allowed() and RadioLines.is_on(game.sim)


## Whether there is a radio. It washes up once somebody has a friend, and a friend who uses theirs brings one along.
func has_one() -> bool:
	return Visits.on() and SeaFinds.of(game.sim).made.has(SeaFinds.RADIO)


func turn_on() -> void:
	game.sim.state.friends.airs = true
	if together.chat.is_turned_on():
		game.sim.dirty = true
		game.save()
	else:
		together.chat.turn(true)
	together.neighbours.soon(1.0)  # Friends hear of it from my next note.


## Whether I want to read this friend.
func set_mute(pal: Dictionary, yes: bool) -> void:
	if yes:
		pal.mute = true
		waiting.erase(int(pal.uid))
	else:
		pal.erase("mute")
	RadioLines.take_words_back(game.sim)
	game.sim.dirty = true
	game.save()
	together.neighbours.soon(SOON)


## The friend that somebody on a visit is, as far as I can tell, or {}.
func pal_of(id: String) -> Dictionary:
	if with.has(id):
		return with[id]
	if together.hosting():
		return together.neighbours._who_is_here().get(id, {})
	return together.meeting.pal if together.party != null and id == together.party.host else {}


# --- Calls --------------------------------------------------------------------------------------------------------


func is_on_call() -> bool:
	return party != null


## Whether the way out to Apple is mine for now, so that meeting.gd leaves it alone.
func has_door() -> bool:
	return not calling.is_empty() and not _is_home or party != null and not party.hosting


## Whether I am still looking for whoever I call, or have lost them.
func is_lost() -> bool:
	return has_door() and (party == null or party.host == "" or party.has_slipped(party.host))


func is_full() -> bool:
	return party != null and party.people.size() >= Party.MOST - 1


## Whether they have been asked, as far as I know.
func is_heard() -> bool:
	return not calling.is_empty() and together.door.gate.is_expected()


## Why nobody can be called just now, as a line of data/friends.json, or "".
func why_not() -> String:
	if together.party != null and not together.others().is_empty() or together.away.on():
		return "busy"
	return "no_line" if not together.door.can() or not Visits.friends(game.sim).any(func(p: Dictionary) -> bool: return p.get("key", "") != "") else ""


func call_friend(pal: Dictionary) -> void:
	if why_not() != "" or pal.get("key", "") == "" or party != null:
		return
	if together.party != null:  # A home that is open with nobody in it.
		together.stop()
	calling = pal
	_left = CALL_FOR
	_go_out()
	together.neighbours.bells.aired(pal)
	pages.open_call()


func _go_out() -> void:
	_is_home = false
	_home_in = HOME_AFTER
	together.door.call_quietly(Visits.live(calling.key), Visits.of(game.sim).code)


## No more calling. `why` is a line of data/friends.json that says how it went.
func stop_calling(why := "") -> void:
	if calling.is_empty():
		return
	var pal := calling
	calling = {}
	if not _is_home:
		together.door.stop_quietly()
	_is_home = false
	pages.call_ended(pal, why)


func _unanswered(why: String) -> void:
	if party == null:
		stop_calling("differs" if why == "version" else "no_answer")


## Those at my door who are only calling, and not coming over. Returns the others.
func sort_out(knocks: Array) -> Array:
	var gate := together.door.gate
	for id: String in knocks:
		if gate.people[id].radio == "" or ringing.has(id):
			continue
		var pal := RadioLines.caller(game.sim, gate.code, gate.people[id].radio, gate.people[id].mine)
		if pal.is_empty() or is_same(pal.get("mute"), true) or not is_allowed() or together.party != null or together.away.on() or is_full() or gate.people[id].game != Party.VERSION:
			gate.turn_away(id)
			continue
		ringing[id] = pal
		if is_same(calling, pal):  # We had the same thought.
			answer(id)
		else:
			_rings_in = 0.0
			_heard_ring = false
	return knocks.filter(func(id: String) -> bool: return gate.people[id].radio == "")


func answer(id: String) -> void:
	if not together.door.gate.is_waiting(id):
		return
	if party == null:
		calling = {}
		_is_home = false
		_begin(true)
	give(called(ringing[id]))
	with[id] = ringing[id]
	ringing.erase(id)
	together.door.gate.open(id)


func turn_away(id: String) -> void:
	ringing.erase(id)
	together.door.gate.turn_away(id)


func _begin(host: bool) -> void:
	party = Party.new()
	party.radio = true
	party.hosting = host
	party.post = together.door.send
	party.me = {"name": Friends.shown(game.sim)}
	party.person_came.connect(_person_came)
	party.person_went.connect(_person_went)
	party.told.connect(_told)
	var of := party
	party.over.connect(func(why: String) -> void: (func() -> void:
		if party == of:
			_end(why)).call_deferred())
	_alone = 0.0
	lines.clear()
	with.clear()
	_names.clear()


## Together sends on whatever Apple says while a call is on or being made.
func takes_news() -> bool:
	return party != null or has_door()


func came(id: String, name: String) -> void:
	if party == null:
		if calling.is_empty():
			return
		_begin(false)
	if together.door.gate.people[id].host and not calling.is_empty():
		with[id] = calling
	party.met(id, name)


func went(id: String, for_good: bool) -> void:
	if party and for_good:
		party.lost(id, "left")
	elif party:
		party.slip(id)


func heard(from: String, text: String) -> void:
	if party and together.door.gate.knows(from):
		party.hear(from, text)


func name_of(id: String) -> String:
	var pal: Dictionary = with.get(id, {})
	if not pal.is_empty():
		return called(pal)
	var card: Dictionary = Friends.tidy_card(party.people[id].me, game.sim) if party and party.people.has(id) else {}
	return Friends.name_of(Friends.known_name(card.name)) if card.has("name") else str(_names.get(id, "your friend"))


func others() -> Array:
	return party.people.keys().filter(func(id: String) -> bool: return party.people[id].greeted) if party else []


func _person_came(id: String) -> void:
	calling = {}
	_names[id] = name_of(id)
	game.crabs.tune([4, 7, 12], 0.12, 0.4)
	pages.open_call()


func _person_went(id: String, why: String) -> void:
	if party == null or party.is_over() or why == "again":
		return
	var name := name_of(id)
	if party.hosting:
		together.door.gate.send_home(id, false)  # So that they come as whoever they are the next time, a visitor or a caller.
	with.erase(id)
	if party.hosting and others().is_empty():
		_end("left" if why == "left" else "dropped", name)
	else:
		game.hud.say(words("one_left", {"name": name}), 4.0)
		pages.look_again()


func hang_up() -> void:
	stop_calling()
	if party:
		_end("")


## `why` is "" when it was me.
func _end(why: String, name := "") -> void:
	if party == null:
		return
	if name == "":
		name = name_of(party.host) if party.host != "" else str(_names.values()[0]) if not _names.is_empty() else "your friend"
	if not party.is_over():
		party.leave()
	_last = party
	party = null
	calling = {}
	with.clear()
	together.door.leave()
	pages.over(words({"": "hung_up", "left": "they_hung_up", "full": "full"}.get(why, "lost"), {"name": name}))


## Something else takes the way out to Apple, and has cut the call already.
func cut() -> void:
	calling = {}
	_is_home = false
	ringing.clear()
	if party:
		party.leave()
		_last = party
		party = null
		with.clear()
		pages.over("")


# --- What is said on a call -----------------------------------------------------------------------------------------


## Says it to everybody on the call. Returns why it can't be, or "".
func write(text: String) -> String:
	var said := FitName.tidy_line(text)
	if said == "" or _time < _next:
		return "nothing"
	if not FitName.can_be_said(said):
		return "unfit"
	var to := others().filter(func(id: String) -> bool: return not party.is_away(id) and not party.has_slipped(id) and not is_unread(id))
	if to.is_empty() or not is_turned_on():
		return "nobody"
	_next = _time + REST
	for id: String in to:
		party.tell("line", {"t": said}, id)
	_keep("me", said)
	return ""


func is_unread(id: String) -> bool:
	return together.chat.is_unread(id)


func _keep(id: String, text: String) -> void:
	lines.append({"id": id, "name": "" if id == "me" else name_of(id), "text": text, "pal": with.get(id, {})})
	while lines.size() > MOST_HEARD:
		lines.pop_front()


func _told(id: String, what: String, about: Dictionary) -> void:
	match what:
		"line":
			var said := FitName.tidy_line(about.get("t"))
			if is_unread(id) or not is_turned_on() or not party.may(id, "line", 6.0, 0.7) or not FitName.can_be_said(said):
				return
			_keep(id, said)
			game.sound.effect("tap", 1.3, 0.35)
			pages.heard(lines[-1])
		"over":
			if not with.get(id, {}).is_empty() and party.may(id, "over", 2.0, 0.1):
				pages.asked_over(with[id])
		"coming":
			if not with.get(id, {}).is_empty() and party.may(id, "over", 2.0, 0.1):
				game.hud.say(words("coming", {"name": name_of(id)}), 5.0)


## Those on the call whom I can ask over: they are friends of mine.
func can_come() -> Array:
	return others().filter(func(id: String) -> bool: return not with.get(id, {}).is_empty())


func ask_over() -> void:
	for id: String in can_come():
		party.tell("over", {}, id)
	game.hud.say(words("asked", {"names": Friends.listed(can_come().map(name_of))}), 4.0)


func go_over(pal: Dictionary) -> void:
	for id: String in with:
		if is_same(with[id], pal) and party:
			party.tell("coming", {}, id)
	hang_up()
	together.neighbours.go(pal)


# --- What is left for later ---------------------------------------------------------------------------------------


## Something stands by my door. What is in it for the radio stays in mind and is never saved.
func found(text: String) -> void:
	var sim: Sim = game.sim
	var note := RadioLines.in_note(sim, text)
	if note.is_empty():
		return
	var pal: Dictionary = note.pal
	if note.air == "":
		RadioLines.lose_air(sim, pal)
	elif RadioLines.needs_air(pal, note.air):
		var word := await together.neighbours.letters.unlock(note.air, Visits.of(sim).lock.get("open", ""))
		if sim != game.sim or not Visits.knows(sim, pal):
			return
		RadioLines.take_air(sim, pal, note.air, word)
	var uid := int(pal.uid)
	if not RadioLines.hears(sim, pal):
		waiting.erase(uid)
		return
	var had: Array = waiting.get(uid, [])
	var there: Array = note.lines.map(func(l: Dictionary) -> int: return l.n)
	var all := had.filter(func(l: Dictionary) -> bool: return l.n in there or l.n <= int(pal.get("heard", 0)))  # Any other they have taken back.
	var is_new := false
	for l: Dictionary in note.lines:
		if all.any(func(k: Dictionary) -> bool: return k.n == l.n):
			continue
		var plain := await together.neighbours.letters.unlock(l.x, Visits.of(sim).lock.get("open", ""))
		if sim != game.sim or not Visits.knows(sim, pal):
			return
		var line := RadioLines.opened(sim, pal, l.n, plain, game.clock.now())
		if line.is_empty():
			continue
		all.append(line)
		is_new = true
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.n < b.n)
	waiting[uid] = all.slice(-MOST_HEARD)
	if is_new and is_allowed():
		give(called(pal))
		if not pages.is_with(pal):
			game.nipper.later(words("left_you", {"name": called(pal)}))
	pages.look_again()


func unread(pal: Dictionary) -> Array:
	if not is_turned_on():
		return []
	return waiting.get(int(pal.uid), []).filter(func(l: Dictionary) -> bool: return l.n > int(pal.get("heard", 0)))


## Whether the little light is on.
func is_lit() -> bool:
	return not ringing.is_empty() or Visits.friends(game.sim).any(func(p: Dictionary) -> bool: return not unread(p).is_empty())


func mark_read(pal: Dictionary) -> void:
	var new := unread(pal)
	if new.is_empty():
		return
	RadioLines.read_to(game.sim, pal, new[-1].n)
	game.save()
	together.neighbours.soon(SOON)


## Leaves a line at a friend's door. Returns why it can't be, or "".
func leave(pal: Dictionary, text: String) -> String:
	var said := FitName.tidy_line(text)
	if said == "" or _busy:
		return "nothing"
	if not FitName.can_be_said(said):
		return "unfit"
	if not is_turned_on() or not RadioLines.can_leave(pal):
		return "not_now"
	var sim: Sim = game.sim
	_busy = true
	var now: float = game.clock.now()
	var n := Visits._next_n(pal, now)
	var locked := await together.neighbours.letters.lock(RadioLines.to_lock(pal, n, said, now), pal.shut)
	_busy = false
	if sim != game.sim or not Visits.knows(sim, pal) or not RadioLines.leave(sim, pal, n, locked, now):
		return "not_now"
	mine[n] = said
	game.save()
	together.neighbours.soon(1.0)
	return ""


func take_back(pal: Dictionary, n: int) -> void:
	RadioLines.take_back(game.sim, pal, n)
	mine.erase(n)
	game.save()
	together.neighbours.soon(1.0)


## My word for each friend who may write to me, before the notes go.
func lock_words() -> void:
	var sim: Sim = game.sim
	RadioLines.end_old(sim, game.clock.now())
	GivenCards.end_old(sim, game.clock.now())
	if together.door.may_know() and not together.chat.is_allowed():  # Apple doesn't let this player write any more.
		sim.state.friends.erase("airs")
	RadioLines.take_words_back(sim)
	for pal: Dictionary in RadioLines.without_word(sim):
		var text := await together.neighbours.letters.lock(RadioLines.word_for(sim, pal), pal.shut)
		if sim != game.sim or not Visits.knows(sim, pal):
			return
		if text != "" and RadioLines.hears(sim, pal):
			RadioLines.give_word(sim, pal, text)


## A friend has used theirs, so the player has one too, as good as new.
func give(name: String) -> void:
	if not has_one():
		SeaFinds.bring_whole(game.sim, SeaFinds.RADIO, game.clock.now())
		game.save()
		game.nipper.later(words("given", {"name": name}))


func moved_in() -> void:
	waiting.clear()
	mine.clear()
	cards.moved_in()
	hang_up()
	ringing.clear()


# --- Every frame ----------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	_time += dt
	if not Visits.on():
		return
	_step_ringing(dt)
	if not calling.is_empty() and party == null:
		_left -= dt
		if _left <= 0.0 or not Visits.knows(game.sim, calling):
			stop_calling("no_answer")
		else:
			_step_calling(dt)
	_alone = _alone + dt if party and others().is_empty() else 0.0
	if _alone > SILENT:
		_end("dropped")
	if party:
		for id: String in others():
			_names[id] = name_of(id)
		party.step(dt)
	pages.step(dt)


func _step_calling(dt: float) -> void:
	if Visits.of(game.sim).code >= calling.code or is_heard():
		return
	_home_in -= dt
	if _home_in > 0.0:
		return
	if _is_home:
		_go_out()
	else:
		_is_home = true  # meeting.gd takes me home.
		_home_in = HOME_FOR


func _step_ringing(dt: float) -> void:
	for id: String in ringing.keys():
		if not together.door.gate.is_waiting(id):  # They have given up.
			var name := called(ringing[id])
			ringing.erase(id)
			pages.stopped_ringing(id, name)
	if ringing.is_empty():
		return
	_rings_in -= dt
	if _rings_in <= 0.0:
		_rings_in = RING_EVERY
		if party == null:
			game.crabs.tune([12, 7, 12, 7], 0.12, 0.45)
	if not _heard_ring and (together.meeting._is_free() or pages.is_idle()):
		_heard_ring = true
		pages.open_ring(ringing.keys()[0])


func slept() -> void:
	stop_calling()  # Nobody would hear of an answer.
	if party:
		party.go_away()


func woke(after: float) -> void:
	if party:
		party.woke(after)
